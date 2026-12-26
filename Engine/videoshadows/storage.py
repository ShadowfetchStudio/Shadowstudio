"""Durable job states. SQLite transactions prevent two runners claiming one job."""

import errno
import hashlib
import json
import os
import sqlite3
import sys
import time
import uuid

import psutil
from pathlib import Path

from .library import bundle_folders, bundle_unchanged, published_bundle
from .models import OUTPUT_KEYS, Candidate, Options, normalize_url, output_identity, source_identity
from .publication import new_database
from .runtime import discard_staging, redact


def explicit_home():
    """An application-data folder chosen through the environment, or None.

    ``VIDEOBOT_HOME`` is still honoured so scripts written for VideoBot keep using the folder they name.
    """
    for key in ("VIDEOSHADOWS_HOME", "VIDEOBOT_HOME"):
        if os.environ.get(key):
            return Path(os.environ[key]).expanduser()
    return None


def platform_data_dir(name="VideoShadows") -> Path:
    """Per-user application-data folder for an app name, ignoring environment overrides."""
    if sys.platform == "win32":
        return Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / name
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / name
    return Path(os.environ.get("XDG_DATA_HOME", str(Path.home() / ".local/share"))) / name.lower()


def data_dir() -> Path:
    return explicit_home() or platform_data_dir("VideoShadows")


_LEGACY_IDENTITY_KEYS = [
    k for k in OUTPUT_KEYS if k not in ("audio_format", "audio_bitrate", "accurate_range", "project")
]


def _stored_destination(options):
    try:
        destination = json.loads(options).get("destination")
    except (TypeError, ValueError, AttributeError):
        return None
    return destination if isinstance(destination, str) and destination else None


SCHEMA = 27


DAMAGED = (
    "Your Import library is damaged. Restore a backup, or start with an empty library if you have none. "
    "The damaged library is kept."
)


class DamagedLibrary(Exception):
    """The library failed SQLite's check. Nothing in it is changed; the person chooses what to do."""

    def __init__(self):
        super().__init__(DAMAGED)


def _code(exc):
    return (getattr(exc, "sqlite_errorcode", None) or 0) & 0xFF


def is_damage(exc):
    """Whether SQLite found the open library damaged, rather than busy, full or out of reach."""
    return isinstance(exc, DamagedLibrary) or (
        isinstance(exc, sqlite3.DatabaseError) and _code(exc) in (sqlite3.SQLITE_CORRUPT, sqlite3.SQLITE_NOTADB)
    )


def problem_text(exc):
    """What an error means for the person. SQLite's own words never reach them."""
    if is_damage(exc):
        return DAMAGED
    if not isinstance(exc, sqlite3.Error):
        return redact(exc)
    code = _code(exc)
    if code == sqlite3.SQLITE_FULL:
        return "The disk is full. Free some space, then try again."
    if code in (sqlite3.SQLITE_BUSY, sqlite3.SQLITE_LOCKED):
        return "Your Import library is in use. Try again in a moment."
    if code == sqlite3.SQLITE_IOERR:
        return "The disk reported a problem. Check the disk, then try again."
    if code in (sqlite3.SQLITE_CANTOPEN, sqlite3.SQLITE_READONLY, sqlite3.SQLITE_PERM):
        return (
            "Shadow Studio can’t write to your Import library. "
            "Check that its disk is connected and not read-only, then try again."
        )
    return "Your Import library could not do this. Try again."


def _erase_problem(exc=None):
    code = _code(exc) or sqlite3.SQLITE_BUSY
    if code == sqlite3.SQLITE_FULL:
        return "the disk is full. Free up disk space, then choose Erase Removed Items again."
    if code in (sqlite3.SQLITE_BUSY, sqlite3.SQLITE_LOCKED):
        return "the library is in use. Choose Erase Removed Items again when downloads have finished."
    if code == sqlite3.SQLITE_IOERR:
        return "the disk reported a problem. Check the disk, then choose Erase Removed Items again."
    return "the library could not be changed. Choose Erase Removed Items again."


def _backup_problem(exc):
    code, number = _code(exc), getattr(exc, "errno", None)
    if code == sqlite3.SQLITE_FULL or number in (errno.ENOSPC, errno.EDQUOT):
        return "There isn’t enough free space for this backup, so it was not saved. Free some space, then try again."
    if number == errno.ENOENT:
        reason = "that folder no longer exists. Choose another folder."
    elif code in (sqlite3.SQLITE_CANTOPEN, sqlite3.SQLITE_READONLY, sqlite3.SQLITE_PERM) or number in (
        errno.EACCES,
        errno.EPERM,
        errno.EROFS,
    ):
        reason = "Shadow Studio can’t write to that folder. Choose another folder."
    elif code in (sqlite3.SQLITE_BUSY, sqlite3.SQLITE_LOCKED):
        reason = "the library is in use. Try again in a moment."
    elif code == sqlite3.SQLITE_IOERR or isinstance(exc, OSError):
        reason = "the disk reported a problem. Check the disk, then try again."
    else:
        reason = "the copy did not pass its check. Try again."
    return "The backup was not saved, because " + reason


class NewerLibrary(ValueError):
    """The database was written by a later version, whose rules this build cannot know."""


def refuse_newer(db):
    if db.execute("PRAGMA user_version").fetchone()[0] > SCHEMA:
        raise NewerLibrary(
            "This Import library was made by a newer version of Shadow Studio. Update Shadow Studio to open it."
        )


class Store:
    def __init__(self, path=None):
        self.path = Path(path) if path else data_dir() / "queue.sqlite3"
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        # Restrict the database before SQLite creates WAL/SHM from its mode.
        # On POSIX, closing *any* descriptor for an existing database drops
        # this process's SQLite locks, including locks held by other connections.
        # Only open a raw descriptor when we create a brand-new file.
        try:
            fd = os.open(self.path, os.O_CREAT | os.O_EXCL | os.O_RDWR, 0o600)
        except FileExistsError:
            self._check_version()
        else:
            os.close(fd)
        if os.name != "nt":
            self.path.chmod(0o600)
            for suffix in ("-wal", "-shm"):
                auxiliary = Path(str(self.path) + suffix)
                if auxiliary.exists():
                    auxiliary.chmod(0o600)
        self.db = sqlite3.connect(self.path, timeout=30)
        try:
            self.db.row_factory = sqlite3.Row
            refuse_newer(self.db)
            self.db.execute("PRAGMA journal_mode=WAL")
            self.db.execute("PRAGMA synchronous=NORMAL")
            if self.db.execute("PRAGMA user_version").fetchone()[0] < SCHEMA:
                self._init_schema()
        except BaseException:
            self.db.close()
            raise
        try:
            self.path.chmod(0o600)
        except OSError:
            pass

    def _check_version(self):
        """Read the version without write access, so a newer library keeps every byte and its write-ahead log."""
        try:
            db = sqlite3.connect(self.path.resolve().as_uri() + "?mode=ro", uri=True, timeout=30)
        except sqlite3.OperationalError:
            return  # The normal open below reports a file that cannot be read at all.
        try:
            refuse_newer(db)
        except sqlite3.OperationalError:
            pass
        finally:
            db.close()

    def _init_schema(self):
        self.db.executescript("""
        CREATE TABLE IF NOT EXISTS jobs (
            id TEXT PRIMARY KEY, identity TEXT UNIQUE NOT NULL,
            candidate TEXT NOT NULL, options TEXT NOT NULL, status TEXT NOT NULL,
            created REAL NOT NULL, updated REAL NOT NULL, attempts INTEGER DEFAULT 0,
            error TEXT DEFAULT '', output TEXT DEFAULT '', owner TEXT DEFAULT '', pid INTEGER DEFAULT 0
        );
        CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS transcripts (
            job_id TEXT PRIMARY KEY, data TEXT NOT NULL, folder TEXT NOT NULL,
            model TEXT NOT NULL, language TEXT NOT NULL, updated REAL NOT NULL
        );
        CREATE TABLE IF NOT EXISTS transcript_segments (
            job_id TEXT NOT NULL, ordinal INTEGER NOT NULL, start REAL NOT NULL,
            end REAL NOT NULL, text TEXT NOT NULL, PRIMARY KEY(job_id,ordinal)
        );
        """)
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            columns = {r[1] for r in self.db.execute("PRAGMA table_info(jobs)")}
            for name, declaration in {
                "process_created": "REAL DEFAULT 0",
                "priority": "INTEGER DEFAULT 0",
                "not_before": "REAL DEFAULT 0",
                "removed": "INTEGER DEFAULT 0",
                "revision": "INTEGER DEFAULT 0",
            }.items():
                if name not in columns:
                    self.db.execute(f"ALTER TABLE jobs ADD COLUMN {name} {declaration}")
        if not self.setting("generic_identity_v23", False):
            with self.db:
                for row in self.db.execute(
                    "SELECT id,candidate,options FROM jobs WHERE identity NOT LIKE 'clip:%'"
                ).fetchall():
                    try:
                        candidate = Candidate(**json.loads(row["candidate"]))
                        if not isinstance(candidate.extractor, str):
                            continue
                        if candidate.extractor.lower().startswith("generic"):
                            identity = output_identity(candidate, Options(**json.loads(row["options"])))
                        else:
                            continue
                    except (ValueError, TypeError, RecursionError):
                        continue
                    self.db.execute("UPDATE OR IGNORE jobs SET identity=? WHERE id=?", (identity, row["id"]))
            self.set_setting("generic_identity_v23", True)
        self.db.executescript("""
        CREATE VIRTUAL TABLE IF NOT EXISTS transcript_words USING fts5(job_id UNINDEXED, ordinal UNINDEXED, text);
        CREATE TRIGGER IF NOT EXISTS transcript_words_insert AFTER INSERT ON transcript_segments BEGIN
          INSERT INTO transcript_words(job_id,ordinal,text) VALUES(new.job_id,new.ordinal,new.text);
        END;
        CREATE TRIGGER IF NOT EXISTS transcript_words_delete AFTER DELETE ON transcript_segments BEGIN
          DELETE FROM transcript_words WHERE job_id=old.job_id AND ordinal=old.ordinal;
        END;
        """)
        if not self.setting("fts_initialized", False):
            with self.db:
                self.db.execute("DELETE FROM transcript_words")
                self.db.execute("INSERT INTO transcript_words SELECT job_id,ordinal,text FROM transcript_segments")
            self.set_setting("fts_initialized", True)
        self.db.executescript("""
        CREATE INDEX IF NOT EXISTS idx_jobs_active_order ON jobs(removed, priority DESC, created);
        CREATE INDEX IF NOT EXISTS idx_jobs_claim ON jobs(status, removed, not_before);
        """)
        self.db.execute(f"PRAGMA user_version={SCHEMA}")

    def jobs_fingerprint(self):
        dv = self.db.execute("PRAGMA data_version").fetchone()[0]
        row = self.db.execute(
            "SELECT COUNT(*), COALESCE(MAX(updated), 0), COALESCE(SUM(removed), 0) FROM jobs"
        ).fetchone()
        return (dv, row[0], row[1], row[2])

    def close(self):
        self.db.close()

    def add(self, candidate: Candidate, options: Options):
        options.validate()
        candidate.url = normalize_url(candidate.url)
        identity = output_identity(candidate, options)
        identities = [identity]
        # Recognize 2.0 identities without scanning or rewriting the entire library.
        defaults = Options()
        added_keys = ("audio_format", "audio_bitrate", "accurate_range", "project")
        if all(getattr(options, k) == getattr(defaults, k) for k in added_keys):
            pub = options.public_dict()
            identities.append(
                hashlib.sha256(
                    json.dumps(
                        [source_identity(candidate), {k: pub[k] for k in _LEGACY_IDENTITY_KEYS}], sort_keys=True
                    ).encode()
                ).hexdigest()
            )
        found = self.db.execute(
            "SELECT id,removed FROM jobs WHERE identity IN (" + ",".join("?" for _ in identities) + ")", identities
        ).fetchone()
        if found:
            if found["removed"]:
                self.restore([found["id"]])
            return found["id"], False
        job_id, now = uuid.uuid4().hex, time.time()
        with self.db:
            self.db.execute(
                "INSERT INTO jobs(id,identity,candidate,options,status,created,updated) VALUES(?,?,?,?,?,?,?) "
                "ON CONFLICT(identity) DO NOTHING",
                (
                    job_id,
                    identity,
                    json.dumps(candidate.to_dict()),
                    json.dumps(options.public_dict()),
                    "queued",
                    now,
                    now,
                ),
            )
            row = self.db.execute("SELECT id FROM jobs WHERE identity=?", (identity,)).fetchone()
            if row is None:
                raise sqlite3.IntegrityError("The job was not saved.")
        return row["id"], row["id"] == job_id

    def rows(self, include_removed=False):
        where = "" if include_removed else " WHERE removed=0"
        return [
            self._queue_row(r)
            for r in self.db.execute("SELECT * FROM jobs" + where + " ORDER BY priority DESC, created")
        ]

    def edit(self, job_id, options):
        """Explicitly update an idle job; invalidate partials only when output policy changes."""
        options.validate()
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            row = self.db.execute("SELECT * FROM jobs WHERE id=? AND removed=0", (job_id,)).fetchone()
            if not row or row["status"] not in ("queued", "failed", "cancelled"):
                raise ValueError("Only queued, failed or cancelled jobs can be edited.")
            job = self._decode(row)
            candidate = Candidate(**job["candidate"])
            identity = output_identity(candidate, options)
            changed = identity != output_identity(candidate, Options(**job["options"]))
            try:
                self.db.execute(
                    "UPDATE jobs SET options=?,identity=?,revision=revision+?,updated=? WHERE id=?",
                    (json.dumps(options.public_dict()), identity, int(changed), time.time(), job_id),
                )
            except sqlite3.IntegrityError as exc:
                raise ValueError("Another job already uses this source and output policy.") from exc

    def organize(self, ids, priority=None, not_before=None):
        if priority is not None and not -100 <= priority <= 100:
            raise ValueError("Priority must be between -100 and 100.")
        if not_before is not None and not 0 <= not_before < 32503680000:
            raise ValueError("Invalid scheduled time.")
        with self.db:
            now = time.time()
            if priority is not None:
                self.db.executemany(
                    "UPDATE jobs SET priority=?,updated=? WHERE id=? AND status!='running'",
                    [(priority, now, j) for j in ids],
                )
            if not_before is not None:
                self.db.executemany(
                    "UPDATE jobs SET not_before=?,updated=? WHERE id=? AND status IN ('queued','failed','cancelled')",
                    [(not_before, now, j) for j in ids],
                )

    def backup(self, target):
        target = Path(target).expanduser().absolute()
        if target.resolve() == self.path.resolve():
            raise ValueError("Choose a new backup filename.")
        from .maintenance import check_library

        try:
            with new_database(target) as partial:
                destination = sqlite3.connect(partial)
                try:
                    self.db.backup(destination)
                    # One complete file that can be opened from a read-only disk.
                    destination.execute("PRAGMA journal_mode=DELETE")
                    check_library(destination)
                finally:
                    destination.close()
                with partial.open("rb") as completed:
                    os.fsync(completed.fileno())
        except FileExistsError as exc:
            raise ValueError("Choose a new backup filename.") from exc
        except (sqlite3.DatabaseError, OSError, ValueError) as exc:
            # A bad copy comes from a bad disk or from a damaged library. Only the second is worth a slow check here.
            if (is_damage(exc) or isinstance(exc, ValueError)) and self._is_damaged():
                raise DamagedLibrary() from exc
            raise ValueError(_backup_problem(exc)) from exc
        return str(target)

    def _is_damaged(self):
        try:
            return self.db.execute("PRAGMA quick_check(1)").fetchone()[0] != "ok"
        except sqlite3.DatabaseError as exc:
            return is_damage(exc)

    @staticmethod
    def _decode(row):
        row = dict(row)
        row["candidate"] = json.loads(row["candidate"])
        row["options"] = json.loads(row["options"])
        return row

    @classmethod
    def _queue_row(cls, row):
        try:
            job = cls._decode(row)
            if isinstance(job["candidate"], dict) and isinstance(job["options"], dict):
                return job
        except (ValueError, TypeError, RecursionError):
            pass
        # Keep the original bytes available to backup and repair. Never run
        # a job with missing settings or substitute a default output folder.
        return dict(
            row,
            candidate={"title": "Unreadable job"},
            options={},
            status="failed",
            error="Stored job data is damaged. Restore a backup or remove this job and add it again.",
            unreadable=True,
        )

    def paused(self):
        """Whether the person paused the queue. Only items they choose by hand start until they resume it."""
        return bool(self.setting("queue_paused", False))

    def chosen(self, ids):
        """The state of the items the person chose, for ``claim``."""
        rows = self.db.execute("SELECT id,status,not_before FROM jobs WHERE id IN (" + ",".join("?" for _ in ids) + ")", list(ids))
        return {row["id"]: (row["status"], row["not_before"]) for row in rows}

    def claim(self, owner, chosen=None):
        """Take the next item for this runner. ``chosen`` holds the items the person chose, as they were then. Those
        start even if they had failed, were cancelled or are scheduled for later, unless that has changed since. A
        runner names each of them once, so that one which fails again is not tried forever."""
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            if chosen is None and self.paused():
                return None
            if chosen is None:
                sql, args = "SELECT * FROM jobs WHERE status='queued' AND removed=0 AND not_before<=?", [time.time()]
            elif not chosen:
                return None
            else:
                sql = "SELECT * FROM jobs WHERE status IN ('queued','failed','cancelled') AND removed=0"
                sql, args = sql + " AND id IN (" + ",".join("?" for _ in chosen) + ")", list(chosen)
            candidates = self.db.execute(sql + " ORDER BY priority DESC, created", args)
            now = time.time()
            row = next(
                (
                    r
                    for r in candidates
                    if (r["status"] == "queued" and r["not_before"] <= now or chosen[r["id"]] == (r["status"], r["not_before"]))
                    and not self._queue_row(r).get("unreadable")
                ),
                None,
            )
            candidates.close()
            if row is None:
                return None
            self.db.execute(
                "UPDATE jobs SET status='running',owner=?,pid=?,process_created=?,attempts=attempts+1,updated=?,error='',"
                "not_before=0 WHERE id=?",
                (owner, os.getpid(), psutil.Process().create_time(), time.time(), row["id"]),
            )
        return self._decode(self.db.execute("SELECT * FROM jobs WHERE id=?", (row["id"],)).fetchone())

    def finish(self, job_id, owner, status, error="", output=""):
        if status not in ("completed", "failed", "cancelled", "skipped"):
            raise ValueError("Invalid terminal status")
        with self.db:
            self.db.execute(
                "UPDATE jobs SET status=?,error=?,output=?,updated=?,pid=0 WHERE id=? AND owner=? AND status='running'",
                (status, error, output, time.time(), job_id, owner),
            )

    def interrupt_owner(self, owner, error="Stopped; retry to resume retained partials.", paused=False):
        # An item stopped by a pause goes on waiting, so that resuming the queue continues it. ``paused`` says that a
        # pause was the reason, because the person can resume before the download has stopped.
        status, error = ("queued", "") if paused or self.paused() else ("cancelled", error)
        with self.db:
            self.db.execute(
                "UPDATE jobs SET status=?,error=?,pid=0,updated=? WHERE owner=? AND status='running'",
                (status, error, time.time(), owner),
            )

    def recover(self, defer_bundles=False, cancel=None):
        """Only recover jobs whose owning OS process demonstrably no longer exists.

        A runner can die after publishing its verified bundle but before recording completion.
        Such a job is completed with that bundle instead of being offered for another download.

        Verifying a bundle hashes every file in it. With ``defer_bundles`` a job that has a bundle
        folder is left exactly as it is, still owned by its dead process, so a later full
        ``recover()`` (for example on another thread) can verify it without delaying the caller.
        Returns the number of jobs changed, plus with ``defer_bundles`` the number left for later.
        """
        count = deferred = 0
        for r in self.db.execute(
            "SELECT id,owner,pid,process_created,options,revision,candidate FROM jobs WHERE status='running'"
        ).fetchall():
            try:
                p = psutil.Process(r["pid"]) if r["pid"] else None
                if (
                    not p
                    or (r["process_created"] and abs(p.create_time() - r["process_created"]) > 0.01)
                    or not p.is_running()
                    or p.status() == psutil.STATUS_ZOMBIE
                ):
                    raise ProcessLookupError()
            except (ProcessLookupError, psutil.NoSuchProcess):
                destination = _stored_destination(r["options"])
                revision = r["revision"] or 0
                if defer_bundles and destination and bundle_folders(destination, r["id"], revision):
                    deferred += 1
                    continue
                bundle = None
                versions = {}
                if destination:
                    try:
                        candidate = Candidate(**json.loads(r["candidate"]))
                        options = Options(**json.loads(r["options"]))
                    except (ValueError, TypeError, RecursionError):
                        pass  # Keep malformed queue data intact and never infer a successful transfer.
                    else:
                        bundle = published_bundle(
                            destination, r["id"], revision, cancel,
                            candidate=candidate, options=options, versions=versions,
                        )

                def record(output):
                    if output:
                        status, error = "completed", ""
                    elif self.paused():
                        status, error = "queued", ""
                    else:
                        status, error = "cancelled", "Interrupted by shutdown; retry to resume."
                    return self.db.execute(
                        "UPDATE jobs SET status=?,pid=0,error=?,output=COALESCE(?,output),updated=? "
                        "WHERE id=? AND status='running' AND owner=? AND pid=? AND process_created=? "
                        "AND revision IS ? AND options IS ? AND candidate IS ?",
                        (
                            status,
                            error,
                            str(output) if output else None,
                            time.time(),
                            r["id"],
                            r["owner"],
                            r["pid"],
                            r["process_created"],
                            r["revision"],
                            r["options"],
                            r["candidate"],
                        ),
                    ).rowcount

                with self.db:
                    # UPDATE can wait for another writer. Check the exact files
                    # again before committing and preserve any prior output on refusal.
                    self.db.execute("SAVEPOINT recover_job")
                    changed = record(bundle)
                    if changed and bundle and not bundle_unchanged(bundle, versions):
                        self.db.execute("ROLLBACK TO recover_job")
                        bundle = None
                        changed = record(None)
                count += changed
                if bundle and changed:
                    discard_staging(destination, r["id"])
            except (PermissionError, psutil.AccessDenied):
                pass
        return (count, deferred) if defer_bundles else count

    def retry(self, ids):
        now = time.time()
        with self.db:
            self.db.executemany(
                "UPDATE jobs SET status='queued',error='',updated=? WHERE id=? AND status IN ('failed','cancelled')",
                [(now, job_id) for job_id in ids],
            )

    def remove(self, ids):
        # Removes records only. Never removes downloaded user files.
        now = time.time()
        with self.db:
            self.db.executemany(
                "UPDATE jobs SET removed=1,updated=? WHERE id=? AND status!='running'",
                [(now, job_id) for job_id in ids],
            )

    def restore(self, ids):
        now = time.time()
        with self.db:
            self.db.executemany("UPDATE jobs SET removed=0,updated=? WHERE id=?", [(now, job_id) for job_id in ids])

    def erase_removed(self):
        """Delete removed items for good, with their transcripts, markers and excerpts. Never media files."""
        try:
            ids = self._delete_removed()
        except sqlite3.OperationalError as exc:
            raise ValueError("Nothing was erased from your history, because " + _erase_problem(exc)) from exc
        # Deleted rows stay readable in free pages and the write-ahead log until both are rewritten.
        problem = None
        try:
            self.db.execute("VACUUM")
            if self.db.execute("PRAGMA wal_checkpoint(TRUNCATE)").fetchone()[0]:
                problem = _erase_problem()
            else:
                with self.db:
                    self.db.execute("DELETE FROM settings WHERE key='erase_unfinished'")
        except sqlite3.OperationalError as exc:
            problem = _erase_problem(exc)
        if problem:
            raise ValueError("The removed items were deleted, but traces may remain, because " + problem)
        return len(ids)

    def _delete_removed(self):
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            ids = self.db.execute("SELECT id FROM jobs WHERE removed=1 AND status!='running'").fetchall()
            ids = [(row["id"],) for row in ids]
            # The delete trigger searches the whole word index once per segment. Clear that index per item instead.
            trigger = self.db.execute("SELECT sql FROM sqlite_master WHERE name='transcript_words_delete'").fetchone()[
                0
            ]
            self.db.execute("DROP TRIGGER transcript_words_delete")
            for table, column in (
                ("transcript_words", "job_id"),
                ("transcript_segments", "job_id"),
                ("transcripts", "job_id"),
                ("jobs", "id"),
            ):
                self.db.executemany(f"DELETE FROM {table} WHERE {column}=?", ids)
            self.db.execute(trigger)
            for name in ("markers:", "excerpts:"):
                self.db.executemany("DELETE FROM settings WHERE key=?", [(name + job_id,) for (job_id,) in ids])
            self.db.execute("INSERT INTO transcript_words(transcript_words) VALUES('optimize')")
            # Until the file is rewritten too, the app offers to finish this erase, though no removed item is left.
            self.db.execute("INSERT OR REPLACE INTO settings VALUES('erase_unfinished','true')")
        return ids

    def setting(self, key, default=None):
        row = self.db.execute("SELECT value FROM settings WHERE key=?", (key,)).fetchone()
        return json.loads(row[0]) if row else default

    def set_setting(self, key, value):
        with self.db:
            self.db.execute("INSERT OR REPLACE INTO settings VALUES(?,?)", (key, json.dumps(value)))

    def transcript(self, job_id):
        row = self.db.execute("SELECT data,folder FROM transcripts WHERE job_id=?", (job_id,)).fetchone()
        return {**json.loads(row[0]), "folder": row[1]} if row else None

    def search_transcripts(self, query, job_id=None, limit=200, words=False):
        if not query.strip():
            return []
        self.db.create_function("casefold", 1, str.casefold)
        sql = "SELECT s.*,j.candidate,j.output FROM transcript_segments s JOIN jobs j ON j.id=s.job_id WHERE j.removed=0 AND j.status='completed' AND instr(casefold(s.text),?)>0"
        args = [query.strip().casefold()]
        if words:
            sql = "SELECT s.*,j.candidate,j.output FROM transcript_words f JOIN transcript_segments s ON s.job_id=f.job_id AND s.ordinal=f.ordinal JOIN jobs j ON j.id=s.job_id WHERE j.removed=0 AND j.status='completed' AND transcript_words MATCH ?"
            args = ['"' + query.strip().replace('"', '""') + '"']
        if job_id:
            sql += " AND s.job_id=?"
            args.append(job_id)
        sql += " ORDER BY j.created,s.ordinal LIMIT ?"
        args.append(max(1, min(1000, limit)))
        return [
            {**{k: r[k] for k in r.keys() if k != "candidate"}, "title": json.loads(r["candidate"])["title"]}
            for r in self.db.execute(sql, args)
        ]
