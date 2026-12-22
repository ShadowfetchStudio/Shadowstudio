"""Explicit maintenance, scoped to known jobs and never to completed media."""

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


def restore_backup(source, target):
    """Restore to a NEW database; never overwrite a running application's queue."""
    source, target = Path(source).resolve(), Path(target).resolve()
    if not source.is_file() or source == target or target.exists():
        raise ValueError("Choose an existing backup and a new destination database.")
    created = False
    try:
        incoming = sqlite3.connect(source.as_uri() + "?mode=ro", uri=True)
        try:
            check_library(incoming)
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
        if isinstance(exc, sqlite3.DatabaseError):
            raise ValueError("This backup is damaged or is not an Import library. Choose another backup.") from exc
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
    except BaseException:
        for suffix in ("-wal", "-shm", "-journal", ""):
            Path(str(incoming) + suffix).unlink(missing_ok=True)
        raise
    earlier = prepared(live)
    os.replace(incoming, live.with_name(f"{live.name}.restore-{stamp}"))
    _sync(live.parent)
    for path in earlier:
        path.unlink()


def finish_library(live):
    """Put a prepared library into place. Returns the folder that keeps the replaced one, or None."""
    live = Path(live).resolve()
    if not (ready := prepared(live)):
        return None
    ready = ready[-1]
    kept = live.with_name("Replaced Library " + ready.name.partition(".restore-")[2])
    parts = [(Path(str(live) + suffix), kept / (live.name + suffix)) for suffix in ("-wal", "-shm", "")]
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
        if kept.is_dir():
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
