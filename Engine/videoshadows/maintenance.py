"""Explicit maintenance, scoped to known jobs and never to completed media."""

import errno
import fcntl
import glob
import os
import re
import shutil
import sqlite3
import time
import uuid
from pathlib import Path

from .runtime import staging_folders
from .storage import Store, refuse_newer


def staging(store, ids, delete=False):
    result = []
    # Hold the writer lock through deletion so a runner cannot claim an idle job.
    with store.db:
        store.db.execute("BEGIN IMMEDIATE")
        for job in store.rows(include_removed=True):
            if job["id"] not in ids:
                continue
            if job["status"] == "running":
                raise ValueError("Stop the running job before cleaning its partial files.")
            if not re.fullmatch(r"[a-zA-Z0-9_-]{1,64}", job["id"]):
                raise ValueError("Invalid job identifier.")
            # Includes partials left in the VideoBot-era staging folder name.
            for folder in staging_folders(Path(job["options"]["destination"]), job["id"]):
                if folder.parent.is_symlink() or folder.is_symlink():
                    raise ValueError("Refusing to clean a symlinked staging folder.")
                if not folder.exists():
                    continue
                total = sum(p.stat().st_size for p in folder.rglob("*") if p.is_file() and not p.is_symlink())
                result.append({"id": job["id"], "path": str(folder), "bytes": total})
                if delete:
                    shutil.rmtree(folder)
    return result


def erase_removed(store):
    """Erase removed items. Their partial files go first, because nothing could find those afterwards."""
    for job in store.rows(include_removed=True):
        if job["removed"] and job["status"] != "running" and job["options"].get("destination"):
            try:
                staging(store, [job["id"]], delete=True)
            except (OSError, ValueError):
                pass  # An unusual folder is left alone. It must not keep the history from being erased.
    return store.erase_removed()


def _beside(source):
    return [path for suffix in ("-wal", "-journal") if (path := Path(str(source) + suffix)).exists()]


def _has_log(source):
    return any(path.stat().st_size for path in _beside(source))


def _open_backup(source):
    """Open a backup for reading, without needing to write beside it."""
    # With nothing beside it the file is complete. SQLite would still try to create files next to a backup in
    # write-ahead mode, which a read-only disk refuses. "immutable" tells it not to.
    alone = not _beside(source) or not (_has_log(source) or os.access(source.parent, os.W_OK))
    return sqlite3.connect(source.as_uri() + ("?immutable=1" if alone else "?mode=ro"), uri=True)


_NO_SPACE = "There isn’t enough free space to restore this. Free some space, then try again. Your backup is unchanged."
_CANNOT_WRITE = (
    "Shadow Studio can’t write to the folder for the restored library. Check that the disk isn’t read-only and "
    "that you have permission, then try again. Your backup is unchanged."
)


def _restore_problem(exc, source=None):
    """Say what stopped a restore. Only a failed check of its content means that a backup is damaged.

    ``source`` is the backup while it is being opened and checked. After that, a refusal is about the new copy.
    """
    if isinstance(exc, OSError):
        if exc.errno in (errno.ENOSPC, errno.EDQUOT):
            return ValueError(_NO_SPACE)
        return ValueError(_CANNOT_WRITE) if exc.errno in (errno.EROFS, errno.EACCES, errno.EPERM) else exc
    if not isinstance(exc, sqlite3.DatabaseError):
        return exc
    code = (getattr(exc, "sqlite_errorcode", None) or 0) & 0xFF
    if code == sqlite3.SQLITE_FULL:
        return ValueError(_NO_SPACE)
    if code in (sqlite3.SQLITE_CANTOPEN, sqlite3.SQLITE_READONLY, sqlite3.SQLITE_PERM):
        if source is None:
            return ValueError(_CANNOT_WRITE)
        if not os.access(source, os.R_OK):
            return ValueError("You don’t have permission to read this backup. Change that in Finder, then try again.")
        extra = " Also copy the files beside it that end in -wal or -journal." if _has_log(source) else ""
        return ValueError("This backup can’t be opened from here. Copy it to your Mac, then choose the copy." + extra)
    if code == sqlite3.SQLITE_IOERR:
        return ValueError("The disk reported a problem during the restore. Check the disk, then try again.")
    if code in (sqlite3.SQLITE_BUSY, sqlite3.SQLITE_LOCKED):
        return ValueError("Another app is using this backup. Close it, then try again.")
    return ValueError("This backup is damaged or is not an Import library. Choose another backup.")


def restore_backup(source, target):
    """Restore to a NEW database; never overwrite a running application's queue."""
    source, target = Path(source).resolve(), Path(target).resolve()
    if not source.is_file() or source == target or target.exists():
        raise ValueError("Choose an existing backup and a new destination database.")
    created = checked = False
    try:
        incoming = _open_backup(source)
        try:
            check_library(incoming)
            checked = True
            os.close(os.open(target, os.O_CREAT | os.O_EXCL | os.O_RDWR, 0o600))
            created = True
            output = sqlite3.connect(target)
            try:
                incoming.backup(output)
            finally:
                output.close()
        finally:
            incoming.close()
        restored = Store(target)
        try:
            with restored.db:
                restored.db.execute(
                    "UPDATE jobs SET status='cancelled',pid=0,owner='',error='Restored backup: retry to resume.' WHERE status='running'"
                )
            # One self-contained file, so it can be moved without a write-ahead log.
            restored.db.execute("PRAGMA journal_mode=DELETE")
        finally:
            restored.close()
    except BaseException as exc:
        if created:
            for suffix in ("-wal", "-shm", "-journal", ""):
                Path(str(target) + suffix).unlink(missing_ok=True)
        if (problem := _restore_problem(exc, None if checked else source)) is not exc:
            raise problem from exc
        raise
    return str(target)


def check_library(db):
    refuse_newer(db)
    if db.execute("PRAGMA quick_check").fetchone()[0] != "ok":
        raise ValueError("This backup is damaged. Choose another backup.")
    names = {r[0] for r in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
    if not {"jobs", "settings"} <= names:
        raise ValueError("This file is not an Import library backup.")


# Switching libraries has two steps. While the app is open, prepare_library() writes and checks a complete
# copy beside the live library. The next process to open the library calls open_library(), which moves the
# live files into a "Replaced Library" folder and renames the copy into place before SQLite opens anything.
# Every step is one rename, and the prepared copy stays until the last one, so any interruption is finished
# at the next start.
LEASE_WAIT = 5.0


def prepared(live):
    live = Path(live)
    return sorted(live.parent.glob(glob.escape(live.name) + ".restore-*"))


def prepare_library(source, live):
    """Prepare a backup as the next library, or an empty library when there is no source."""
    live = Path(live).resolve()
    live.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    for abandoned in live.parent.glob(glob.escape(live.name) + ".incoming-*"):
        abandoned.unlink()
    stamp = time.strftime("%Y-%m-%d %H.%M.%S ") + uuid.uuid4().hex[:4]
    earlier = prepared(live)
    if earlier and stamp <= (last := earlier[-1].name.partition(".restore-")[2]):
        stamp = last + "a"  # Names decide which copy is the latest, even within a second or after a clock change.
    incoming = live.with_name(f"{live.name}.incoming-{stamp}")
    try:
        if source is None:
            empty = Store(incoming)
            try:
                empty.db.execute("PRAGMA journal_mode=DELETE")
            finally:
                empty.close()
        else:
            restore_backup(source, incoming)
        _sync(incoming)
    except BaseException as exc:
        for suffix in ("-wal", "-shm", "-journal", ""):
            Path(str(incoming) + suffix).unlink(missing_ok=True)
        if (problem := _restore_problem(exc)) is not exc:
            raise problem from exc
        raise
    os.replace(incoming, live.with_name(f"{live.name}.restore-{stamp}"))
    _sync(live.parent)
    for path in earlier:
        path.unlink()


def finish_library(live):
    """Put a prepared library into place. Returns the folder that keeps the replaced one, or None."""
    live = Path(live).resolve()
    if not (ready := prepared(live)):
        return None
    *earlier, ready = ready
    kept = live.with_name("Replaced Library " + ready.name.partition(".restore-")[2])
    parts = [(Path(str(live) + suffix), kept / (live.name + suffix)) for suffix in ("-wal", "-shm", "")]
    # Copies from restores that a later one replaced. Set aside first, so none can become the library later.
    for path in earlier:
        kept.mkdir(mode=0o700, exist_ok=True)
        os.replace(path, kept / path.name)
    try:
        db = sqlite3.connect(ready.as_uri() + "?mode=ro", uri=True)
        try:
            check_library(db)
        finally:
            db.close()
    except (sqlite3.DatabaseError, ValueError) as exc:
        for current, old in parts:
            if old.exists() and not current.exists():
                os.replace(old, current)
        if kept.is_dir() and not any(kept.iterdir()):
            kept.rmdir()
        ready.unlink()
        raise ValueError(
            "The restored copy could not be read, so your current library was left in place. Restore the backup again."
        ) from exc
    for current, old in parts:
        if current.exists():
            kept.mkdir(mode=0o700, exist_ok=True)
            while old.exists():  # An older build may have made a new library after an interrupted switch.
                old = old.with_name(old.name + "-later")
            os.replace(current, old)
    if kept.is_dir():
        _sync(kept)
    os.replace(ready, live)
    _sync(live.parent)
    return kept if kept.is_dir() else None


def _sync(path):
    fd = os.open(path, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


class Lease:
    """Held by every process that uses a library, so its files are never moved from under one."""

    def __init__(self, fd, replaced=None):
        self.fd, self.replaced = fd, replaced

    def close(self):
        if self.fd is not None:
            os.close(self.fd)
            self.fd = None


def open_library(live, finish=True):
    """Finish a prepared switch, then hold the library until the lease is closed."""
    live = Path(live).resolve()
    live.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    lease = Lease(os.open(live.with_name("." + live.name + ".lock"), os.O_CREAT | os.O_RDWR, 0o600))
    try:
        if finish and prepared(live):
            deadline = time.monotonic() + LEASE_WAIT
            while True:
                try:
                    fcntl.flock(lease.fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except BlockingIOError:
                    if time.monotonic() >= deadline:
                        raise ValueError(
                            "The background queue is still using your current library. "
                            "Wait for it to finish, then try again to switch to the restored one."
                        ) from None
                    time.sleep(0.1)
            lease.replaced = finish_library(live)
        fcntl.flock(lease.fd, fcntl.LOCK_SH)
    except BaseException:
        lease.close()
        raise
    return lease
