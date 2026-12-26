"""Explicit maintenance, scoped to known jobs and never to completed media."""

from contextlib import closing
from datetime import datetime
import errno
import fcntl
import glob
import hashlib
import json
import os
import re
import shutil
import sqlite3
import stat
import time
import uuid
from pathlib import Path

from .publication import _rename_new, new_database
from .runtime import staging_folders
from .storage import SCHEMA, NewerLibrary, Store, is_damage, problem_text, refuse_newer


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
    """Restore to a NEW database. Never expose a partially restored queue."""
    source, target = Path(source).resolve(), Path(target).absolute()
    if not source.is_file():
        raise ValueError("Choose an existing backup and a new destination database.")
    _make_library(source, target)
    return str(target)


def _make_library(source, target, *, pending=False, retire_legacy=()):
    reading = None
    try:
        with new_database(target) as partial:
            if source is not None:
                reading = Path(source).resolve()
                incoming = _open_backup(reading)
                try:
                    check_library(incoming, before_migration=True)
                    reading = None
                    output = sqlite3.connect(partial)
                    try:
                        incoming.backup(output)
                    finally:
                        output.close()
                finally:
                    incoming.close()
            restored = Store(partial)
            try:
                if source is not None:
                    with restored.db:
                        restored.db.execute(
                            "UPDATE jobs SET status='cancelled',pid=0,owner='',error='Restored backup: retry to resume.' WHERE status='running'"
                        )
                # One self-contained file, so it can be moved without a write-ahead log.
                restored.db.execute("PRAGMA journal_mode=DELETE")
                check_library(restored.db)
            finally:
                restored.close()
            _sync(partial)
            if pending:
                # The receipt must be durable before the name becomes eligible for startup.
                _write_record(_receipt(target), _digest(partial))
                # Unlike a modern selection, a withdrawn legacy file leaves no receipt.
                # Retire it before publishing the successor, even if startup is interrupted.
                for path, digest in retire_legacy:
                    _retire(path, digest, archive=True)
    except FileExistsError as exc:
        raise ValueError("Choose an existing backup and a new destination database.") from exc
    except BaseException as exc:
        if (problem := _restore_problem(exc, reading)) is not exc:
            raise problem from exc
        raise


class _InvalidLibrary(ValueError):
    """A failed content check. A storage failure is never evidence of bad content."""


# The first twelve job fields predate Store's migrations. A very early queue can lack settings.
_BASE_JOBS = "id identity candidate options status created updated attempts error output owner pid".split()
# Store.add relies on these literal defaults in both the original schema and migrations.
# An expression can evaluate to NULL or silently hide a newly inserted row.
_JOB_DEFAULTS = {
    **dict.fromkeys(("attempts", "pid", "process_created", "priority", "not_before", "removed", "revision"), "0"),
    **dict.fromkeys(("error", "output", "owner"), "''"),
}
_TABLES = {
    "jobs": (_BASE_JOBS + "process_created priority not_before removed revision".split(), ["id"]),
    "settings": (["key", "value"], ["key"]),
    "transcripts": ("job_id data folder model language updated".split(), ["job_id"]),
    "transcript_segments": ("job_id ordinal start end text".split(), ["job_id", "ordinal"]),
    "transcript_words": ("job_id ordinal text".split(), []),
}


def check_library(db, *, before_migration=False):
    """Check legacy inputs before copying, then require a usable current schema on the private output."""
    refuse_newer(db)
    if db.execute("PRAGMA quick_check").fetchone()[0] != "ok":
        raise _InvalidLibrary("This backup is damaged. Choose another backup.")
    version = db.execute("PRAGMA user_version").fetchone()[0]
    legacy = before_migration and 0 <= version < SCHEMA
    invalid = "This file is not a compatible Import library backup."
    if not legacy and version != SCHEMA:
        raise _InvalidLibrary(invalid)
    tables = {r[0] for r in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
    for name, (columns, primary) in _TABLES.items():
        if legacy and name != "jobs" and name not in tables:
            continue
        if name not in tables:
            raise _InvalidLibrary(invalid)
        info = db.execute(f"PRAGMA table_xinfo({name})").fetchall()
        # The search index has private virtual-table fields. Ordinary writable
        # columns must not be hidden or generated, including in settings.
        if name == "transcript_words":
            info = [row for row in info if row[6] != 1]
        if any(row[6] for row in info):
            raise _InvalidLibrary(invalid)
        fields = [row[1] for row in info]
        keys = [row[1] for row in sorted(info, key=lambda row: row[5]) if row[5]]
        # Job columns can be reordered, but unknown or generated fields can break Store.add.
        # Legacy queues may lack only the columns Store adds during migration.
        if name == "jobs":
            matches = set(_BASE_JOBS if legacy else columns) <= set(fields) <= set(columns)
            matches = matches and all(
                row[4] == _JOB_DEFAULTS[row[1]] for row in info if row[1] in _JOB_DEFAULTS
            )
        else:
            matches = fields == columns
        if not matches or keys != primary:
            raise _InvalidLibrary(invalid)
        # A valid identity index is not enough. A second unique constraint
        # can forbid legitimate jobs, settings or transcript segments.
        allowed = {tuple(primary)} if primary else set()
        if name == "jobs":
            allowed.add(("identity",))
        found = set()
        for index in db.execute("SELECT name, \"unique\", partial FROM pragma_index_list(?)", (name,)):
            if not index[1]:
                continue
            parts = db.execute(
                'SELECT name, coll FROM pragma_index_xinfo(?) WHERE "key"=1 ORDER BY seqno', (index[0],)
            ).fetchall()
            key = tuple(row[0] for row in parts)
            if index[2] or key not in allowed or any(row[1] != "BINARY" for row in parts):
                raise _InvalidLibrary(invalid)
            found.add(key)
        if found != allowed:
            raise _InvalidLibrary(invalid)
    # No supported queue or settings schema has custom write constraints.
    # table_xinfo does not describe CHECK clauses or triggers, and a valid
    # empty database can still refuse every subsequent insert.
    for kind, sql in db.execute(
        "SELECT type, sql FROM sqlite_master WHERE tbl_name IN ('jobs','settings') AND type IN ('trigger','table')"
    ):
        if kind == "trigger" or re.search(r"\bCHECK\b", sql or "", re.IGNORECASE):
            raise _InvalidLibrary(invalid)
    if legacy:
        return
    triggers = {
        r[0]
        for r in db.execute("SELECT name FROM sqlite_master WHERE type='trigger' AND tbl_name='transcript_segments'")
    }
    if not {"transcript_words_insert", "transcript_words_delete"} <= triggers:
        raise _InvalidLibrary(invalid)
    # Exercise queue ordering, settings and full-text search without loading a whole library.
    db.execute("SELECT * FROM jobs WHERE removed=0 ORDER BY priority DESC,created LIMIT 1").fetchone()
    try:
        for row in db.execute("SELECT value FROM settings WHERE key IN ('queue_paused','tool_path')"):
            json.loads(row[0])
    except (ValueError, TypeError, RecursionError) as exc:
        raise _InvalidLibrary(invalid) from exc
    db.execute("SELECT job_id FROM transcript_words WHERE transcript_words MATCH 'test' LIMIT 1").fetchone()


# Every new selection gets a receipt. Legacy releases produced the same self-contained SQLite
# files without one. A separate durable move record is created under the exclusive library lease
# before the first live file moves. Recovery never guesses which generation a sidecar belongs to.
LEASE_WAIT = 5.0
_SIDECARS = ("-wal", "-shm", "-journal")
_PARTS = (*_SIDECARS, "")
_STAMP = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}\.[0-9]{2}\.[0-9]{2} [a-f0-9]{4}a*")
_CONFLICT = "The library files changed during a restore. Keep all copies and check the recovery folder before retrying."


def _receipt(ready):
    return ready.with_name("." + ready.name + ".selection")


def _journal(live):
    return live.with_name("." + live.name + ".switch")


def _write_record(path, value):
    # The same private staging and no-replacement publication as the library itself.
    with new_database(path) as partial:
        partial.write_text(json.dumps(value), encoding="ascii")
        _sync(partial)
    _sync(path.parent)


def _identity(path):
    try:
        info = path.lstat()
    except FileNotFoundError:
        return None
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise ValueError(_CONFLICT)
    return [info.st_ino, info.st_size, info.st_mtime_ns]


def _read_only(name, flags):
    return os.open(name, flags | os.O_NOFOLLOW | os.O_NONBLOCK)


def _read_record(path):
    identity = _identity(path)
    if identity is None:
        return None
    if identity[1] > 4096:
        raise ValueError(_CONFLICT)
    with open(path, "rb", opener=_read_only) as stream:
        try:
            record = json.loads(stream.read(4097))
        except (ValueError, RecursionError) as exc:
            raise ValueError(_CONFLICT) from exc
    if record is None or identity != _identity(path):
        raise ValueError(_CONFLICT)
    return record


def _digest(path):
    with open(path, "rb", opener=_read_only) as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def _fingerprint(path):
    # These files can survive a rename or a power loss. Neither their current name
    # nor mtime alone identifies the recovery bytes that we promised to preserve.
    identity = _identity(path)
    if identity is None:
        return None
    before = path.lstat().st_ctime_ns
    value = _digest(path)
    if _identity(path) != identity or path.lstat().st_ctime_ns != before:
        raise ValueError(_CONFLICT)
    return [*identity, value]


def _valid_stamp(stamp):
    if not _STAMP.fullmatch(stamp):
        return False
    try:
        datetime.fromisoformat(stamp[:19].replace(".", ":"))
    except ValueError:
        return False
    return True


def _selection_digest(ready):
    expected = _read_record(_receipt(ready))
    if expected is not None and (not isinstance(expected, str) or not re.fullmatch("[a-f0-9]{64}", expected)):
        raise ValueError(_CONFLICT)
    return expected


def _selections(live):
    # A receipt is published first and can outlive a missing or withdrawn database.
    # Keep its place in the selection order even when no candidate bears its name.
    prefix = "." + live.name + ".restore-"
    selections = {}
    latest = ""
    for record in live.parent.iterdir():
        if not record.name.startswith(prefix) or record.suffix not in (".selection", ".retired"):
            continue
        stamp = record.stem.removeprefix(prefix)
        if not _valid_stamp(stamp):
            continue
        latest = max(latest, stamp)
        if record.suffix == ".selection":
            ready = live.with_name(live.name + ".restore-" + stamp)
            digest = _selection_digest(ready)
            if digest is None:
                raise ValueError(_CONFLICT)
            if not _retired(ready):
                selections[ready] = digest
    return latest, selections


def _retirement(ready):
    return _receipt(ready).with_suffix(".retired")


def _retire(ready, digest, *, archive):
    _write_record(_retirement(ready), {"pending": ready.name, "digest": digest, "archive": archive})


def _retired(ready):
    record = _read_record(_retirement(ready))
    if record is None:
        return None
    digest = record.get("digest") if isinstance(record, dict) else None
    if (
        not isinstance(digest, str) or not re.fullmatch("[a-f0-9]{64}", digest)
        or record.get("pending") != ready.name or not isinstance(record.get("archive"), bool)
        or _selection_digest(ready) not in (None, digest)
    ):
        raise ValueError(_CONFLICT)
    return record


def _candidate(path, prefix):
    if not _valid_stamp(path.name.removeprefix(prefix)):
        return False
    if (retired := _retired(path)) and not retired["archive"]:
        return False
    try:
        info = path.lstat()
        if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
            if os.path.lexists(_receipt(path)):
                raise ValueError(_CONFLICT)  # Never fall back to a previously superseded selection.
            return False
        if os.path.lexists(_receipt(path)):
            return True
        # A timestamp alone does not identify a file from an earlier version.
        with open(path, "rb", opener=_read_only) as stream:
            return stream.read(16) == b"SQLite format 3\0"
    except FileNotFoundError:
        return False


def prepared(live):
    live = Path(live)
    prefix = live.name + ".restore-"
    candidates = sorted(p for p in live.parent.glob(glob.escape(prefix) + "*") if _candidate(p, prefix))
    # Older copies are kept for archival, never as a fallback selection.
    if candidates and _retired(candidates[-1]) and not _selections(live)[1]:
        return []
    return candidates


def prepare_library(source, live):
    """Prepare a backup as the next library, or an empty library when there is no source."""
    live = Path(live).resolve()
    live.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    if os.path.lexists(_journal(live)):
        raise ValueError("Finish the interrupted library switch before choosing another backup.")
    stamp = time.strftime("%Y-%m-%d %H.%M.%S ") + uuid.uuid4().hex[:4]
    earlier = prepared(live)
    latest, selections = _selections(live)
    if earlier:
        latest = max(latest, earlier[-1].name.rpartition(".restore-")[2])
    if stamp <= latest:
        stamp = latest + "a"  # Preserve the selection order across clock changes.
    legacy = []
    for path in earlier:
        if path not in selections and not _retired(path):
            fingerprint = _fingerprint(path)
            if fingerprint is None:
                raise ValueError(_CONFLICT)
            legacy.append((path, fingerprint[-1]))
    target = live.with_name(f"{live.name}.restore-{stamp}")
    _make_library(source, target, pending=True, retire_legacy=legacy)
    _sync(live.parent)
    # Retire only our previous selection receipts. Keep the database bytes for recovery.
    for path in earlier:
        expected = selections.get(path)
        if expected is not None and expected == _digest(path):
            # The file might disappear before archival and return on a later start.
            _retire(path, expected, archive=True)
            if _selection_digest(path) != expected:
                raise ValueError(_CONFLICT)
            _receipt(path).unlink()


def _available(path):
    while os.path.lexists(path):
        path = path.with_name(path.name + "-later")
    return path


def _pending_identity(ready):
    if any(os.path.lexists(str(ready) + suffix) for suffix in _SIDECARS):
        raise ValueError(_CONFLICT)
    if (identity := _identity(ready)) is None:
        raise ValueError(_CONFLICT)
    return identity, ready.lstat().st_ctime_ns


def _move_plan(live, kept, ready):
    # Select a common base name. A preserved WAL must still open with its own database.
    base = live.name
    while any(os.path.lexists(kept / (base + suffix)) for suffix in _PARTS):
        base += "-later"
    parts = {suffix: _fingerprint(Path(str(live) + suffix)) for suffix in _PARTS}
    plan = {"pending": ready.name, "selected": _fingerprint(ready), "base": base, "parts": parts}
    _write_record(_journal(live), plan)
    return plan


def _resume(live, plan):
    # The journal is data, not a source of arbitrary paths.
    if (
        not isinstance(plan, dict)
        or not isinstance(plan.get("pending"), str)
        or not plan["pending"].startswith(live.name + ".restore-")
        or not _STAMP.fullmatch(plan["pending"].removeprefix(live.name + ".restore-"))
        or not isinstance(plan.get("base"), str)
        or not re.fullmatch(re.escape(live.name) + r"(?:-later)*", plan["base"])
        or not isinstance(plan.get("parts"), dict)
        or set(plan["parts"]) != set(_PARTS)
        or not isinstance(plan.get("selected"), list)
        or len(plan["selected"]) != 4
        or not all(
            isinstance(value, list)
            and len(value) == 4
            and all(type(number) is int for number in value[:3])
            and isinstance(value[3], str)
            and re.fullmatch("[a-f0-9]{64}", value[3])
            for value in (plan["selected"], *plan["parts"].values())
            if value is not None
        )
    ):
        raise ValueError(_CONFLICT)
    return live.with_name(plan["pending"])


def _moves(live, kept, plan, *, rollback=False):
    # Preflight the whole family. Each recorded inode must be in exactly one expected location.
    moves = []
    for suffix in _PARTS:
        current = Path(str(live) + suffix)
        old = kept / (plan["base"] + suffix)
        identity = plan["parts"][suffix]
        here, there = _fingerprint(current), _fingerprint(old)
        if identity is None and here is None and there is None:
            continue
        if identity is None or (here, there) not in ((identity, None), (None, identity)):
            raise ValueError(_CONFLICT)
        if rollback and there:
            moves.append((old, current, identity))
        if not rollback and here:
            moves.append((current, old, identity))
    for source, destination, identity in moves:
        if kept.is_symlink() or _fingerprint(source) != identity or os.path.lexists(destination):
            raise ValueError(_CONFLICT)
        _rename_new(source, destination)
    if kept.is_dir():
        _sync(kept)
    _sync(live.parent)


def _check_family(live, kept, plan, *, promoted):
    # Never open SQLite to perform this check. Doing so could apply a new WAL or
    # rollback journal to a database that was validated as a standalone copy.
    if kept.is_symlink() or _read_record(_journal(live)) != plan:
        raise ValueError(_CONFLICT)
    for suffix, original in plan["parts"].items():
        archived = kept / (plan["base"] + suffix)
        current = Path(str(live) + suffix)
        here = (plan["selected"] if not suffix else None) if promoted else original
        if _fingerprint(archived) != (original if promoted else None) or _fingerprint(current) != here:
            raise ValueError(_CONFLICT)


def _rollback(live, kept, plan):
    if plan is not None:
        _moves(live, kept, plan, rollback=True)
        _check_family(live, kept, plan, promoted=False)
        _journal(live).unlink()
        _sync(live.parent)


def _complete(live, ready, kept, plan):
    _check_family(live, kept, plan, promoted=True)
    if os.path.lexists(ready) or _read_record(_receipt(ready)) not in (None, plan["selected"][-1]):
        raise ValueError(_CONFLICT)
    _receipt(ready).unlink(missing_ok=True)
    _journal(live).unlink()
    _sync(live.parent)


def _check_pending(ready):
    expected = _selection_digest(ready)
    # All pending copies are standalone. Leave the selected backup's own WAL handling to _open_backup.
    with closing(sqlite3.connect(ready.as_uri() + "?immutable=1", uri=True)) as db:
        check_library(db, before_migration=True)
        legacy = db.execute("PRAGMA user_version").fetchone()[0] < SCHEMA
    if expected is not None and expected != _digest(ready):
        raise _InvalidLibrary("The prepared library has changed.")
    return legacy


def finish_library(live):
    """Switch at startup. A failed validation cannot consume a retryable copy."""
    live = Path(live).resolve()
    plan = _read_record(_journal(live))
    if plan is None:
        if not (candidates := prepared(live)):
            return None
        *earlier, ready = candidates
        _, selections = _selections(live)
        if _retired(ready) or (selections and max(selections) != ready):
            raise ValueError(_CONFLICT)  # Neither a superseded copy nor an unmarked one may override a selection.
        # A withdrawn copy cannot be archived. Mark its receipt before switching so
        # returning that file later cannot undo this choice, even after a rejection.
        for previous in selections.keys() - {ready}:
            _retire(previous, selections[previous], archive=previous in earlier)
    else:
        earlier, ready = [], _resume(live, plan)
    kept = live.with_name("Replaced Library " + ready.name.rpartition(".restore-")[2])
    if kept.is_symlink() or (kept.exists() and not kept.is_dir()):
        raise ValueError("Move the conflicting recovery folder or link aside before restoring the library.")
    if plan is not None and not os.path.lexists(ready) and _fingerprint(live) == plan["selected"]:
        # Promotion committed. Only housekeeping was interrupted.
        _complete(live, ready, kept, plan)
        return kept if kept.is_dir() else None
    # Archive superseded copies first so a later rejection cannot bring one back.
    for path in earlier:
        _pending_identity(path)
        retired = _retired(path)
        if retired and retired["digest"] != _digest(path):
            continue  # Unrelated bytes at a retired name are never ours to archive.
        kept.mkdir(mode=0o700, exist_ok=True)
        _rename_new(path, _available(kept / path.name))
    identity = None
    try:
        identity = _pending_identity(ready)
        legacy = _check_pending(ready)
        if plan is not None and (_fingerprint(ready) != plan["selected"] or legacy):
            raise _InvalidLibrary("The prepared library has changed.")
        if _pending_identity(ready) != identity:
            raise ValueError(_CONFLICT)
    except (sqlite3.DatabaseError, ValueError, OSError) as exc:
        _rollback(live, kept, plan)
        if isinstance(exc, sqlite3.DatabaseError) and not is_damage(exc):
            raise ValueError(problem_text(exc) + " The prepared copy was kept.") from exc
        if not (is_damage(exc) or isinstance(exc, (_InvalidLibrary, NewerLibrary))):
            raise
        if _pending_identity(ready) != identity or (plan is None and not live.exists() and kept.exists()):
            raise ValueError(_CONFLICT) from exc
        # Preserve even an unreadable file under a non-candidate name.
        _rename_new(ready, _available(ready.with_name(ready.name + ".rejected")))
        _receipt(ready).unlink(missing_ok=True)
        _sync(live.parent)
        raise ValueError(
            "The restored copy could not be read. Your current library was preserved. Restore the backup again."
        ) from exc
    if legacy:
        # Migrate into a new private file. Never upgrade an interrupted older selection in place.
        prepare_library(ready, live)
        return finish_library(live)
    if plan is None:
        if any(os.path.lexists(str(live) + suffix) for suffix in _PARTS):
            kept.mkdir(mode=0o700, exist_ok=True)
        plan = _move_plan(live, kept, ready)
    _moves(live, kept, plan)
    try:
        if _pending_identity(ready) != identity or any(os.path.lexists(str(live) + suffix) for suffix in _PARTS):
            raise ValueError(_CONFLICT)
    except (OSError, ValueError):
        _rollback(live, kept, plan)
        raise
    _rename_new(ready, live)
    _sync(live.parent)
    _complete(live, ready, kept, plan)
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
        if finish and (os.path.lexists(_journal(live)) or prepared(live)):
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
