"""The queue database: schema rules, claims, recovery, removal and backup."""

import json
import os
import sqlite3
import stat
import time
import unittest
from unittest.mock import patch

import psutil

from videoshadows.models import Candidate, Options
from videoshadows.runtime import Cancellation
from videoshadows.storage import SCHEMA, Store

from .support import Bridge, TempCase


class SchemaTests(TempCase):
    def newer(self):
        path = self.tmp / "queue.sqlite3"
        store = Store(path)
        self.add(store)
        store.close()
        db = sqlite3.connect(path)
        db.execute("ALTER TABLE jobs ADD COLUMN future TEXT DEFAULT 'kept'")
        db.execute("PRAGMA user_version=99")
        db.commit()
        db.close()
        path.chmod(0o644)
        return path

    def test_a_newer_library_is_refused_and_not_written(self):
        path = self.newer()
        before = path.read_bytes()
        with self.assertRaisesRegex(ValueError, "newer version of Shadow Studio"):
            Store(path)
        self.assertEqual(path.read_bytes(), before)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o644)

    def test_a_newer_library_with_uncheckpointed_changes_keeps_them(self):
        path = self.newer()
        writer = sqlite3.connect(path)
        self.addCleanup(writer.close)
        writer.execute("PRAGMA wal_autocheckpoint=0")
        writer.execute("UPDATE jobs SET future='pending'")
        writer.commit()
        copy = self.tmp / "copy.sqlite3"
        for suffix in ("", "-wal"):
            (self.tmp / ("copy.sqlite3" + suffix)).write_bytes((self.tmp / ("queue.sqlite3" + suffix)).read_bytes())
        before = copy.read_bytes(), (self.tmp / "copy.sqlite3-wal").read_bytes()
        with self.assertRaisesRegex(ValueError, "newer version"):
            Store(copy)
        self.assertEqual((copy.read_bytes(), (self.tmp / "copy.sqlite3-wal").read_bytes()), before)

    def test_the_engine_reports_a_newer_library_plainly(self):
        path = self.newer()
        before = path.read_bytes()
        bridge = Bridge(self, "--db", path)
        reply = bridge.send("hello")
        text = json.dumps(reply)
        self.assertIn("newer version of Shadow Studio", text)
        bridge.close()
        self.assertEqual(path.read_bytes(), before)

    def test_current_and_older_libraries_open(self):
        path = self.tmp / "queue.sqlite3"
        db = sqlite3.connect(path)
        db.executescript(
            "CREATE TABLE jobs(id TEXT PRIMARY KEY, identity TEXT UNIQUE NOT NULL, candidate TEXT NOT NULL,"
            "options TEXT NOT NULL, status TEXT NOT NULL, created REAL NOT NULL, updated REAL NOT NULL,"
            "attempts INTEGER DEFAULT 0, error TEXT DEFAULT '', output TEXT DEFAULT '', owner TEXT DEFAULT '',"
            "pid INTEGER DEFAULT 0);"
        )
        row = (
            json.dumps(Candidate("https://example.org/old", title="Old").to_dict()),
            json.dumps(Options().public_dict()),
        )
        db.execute(
            "INSERT INTO jobs(id,identity,candidate,options,status,created,updated) VALUES('old','x',?,?,'queued',1,1)",
            row,
        )
        db.commit()
        db.close()
        for _ in range(2):
            store = Store(path)
            self.assertEqual(store.db.execute("PRAGMA user_version").fetchone()[0], SCHEMA)
            self.assertEqual([(job["id"], job["priority"]) for job in store.rows()], [("old", 0)])
            store.close()

    def test_database_and_sidecars_are_private(self):
        store = self.store()
        self.add(store)
        for suffix in ("", "-wal", "-shm"):
            self.assertEqual(stat.S_IMODE((self.tmp / ("queue.sqlite3" + suffix)).stat().st_mode), 0o600)


class QueueTests(TempCase):
    def test_claim_dedupe_retry_and_sign_in_details(self):
        cookies = self.tmp / "cookies.txt"
        cookies.write_text("# Netscape HTTP Cookie File\n")
        store = self.store()
        options = self.options(cookie_file=str(cookies))
        first, added = store.add(Candidate("https://example.org/a?signed=1"), options)
        again, added_again = store.add(Candidate("https://example.org/a?signed=1"), options)
        self.assertEqual((first, added, added_again), (again, True, False))
        self.assertNotIn("cookies.txt", store.db.execute("SELECT options FROM jobs").fetchone()[0])
        job = store.claim("one")
        self.assertEqual((job["id"], job["attempts"]), (first, 1))
        self.assertIsNone(store.claim("two"))
        store.finish(first, "two", "completed")
        self.assertEqual(store.rows()[0]["status"], "running")
        store.finish(first, "one", "failed", "Stopped")
        store.retry([first])
        self.assertEqual(store.rows()[0]["status"], "queued")

    def test_schedule_priority_edit_and_undoable_removal(self):
        store = self.store()
        low, high, later = (self.add(store, f"https://example.org/{n}") for n in ("low", "high", "later"))
        store.organize([high], 10)
        store.organize([later], 50, time.time() + 3600)
        self.assertEqual(store.claim("one")["id"], high)
        store.edit(low, self.options(quality="720"))
        self.assertEqual(next(j for j in store.rows() if j["id"] == low)["revision"], 1)
        with self.assertRaises(ValueError):
            store.edit(high, self.options(quality="720"))
        store.remove([low, high])
        self.assertEqual({job["id"] for job in store.rows()}, {high, later})
        store.restore([low])
        self.assertEqual({job["id"] for job in store.rows()}, {low, high, later})

    def test_recovery_only_touches_jobs_of_dead_processes(self):
        store = self.store()
        dead, alive, reused = (self.add(store, f"https://example.org/{n}") for n in ("dead", "alive", "reused"))
        me = psutil.Process()
        with store.db:
            for job, pid, created in (
                (dead, 0, 0),
                (alive, me.pid, me.create_time()),
                (reused, me.pid, me.create_time() - 100),
            ):
                store.db.execute(
                    "UPDATE jobs SET status='running',owner='x',pid=?,process_created=? WHERE id=?", (pid, created, job)
                )
        self.assertEqual(store.recover(cancel=Cancellation()), 2)
        self.assertEqual(
            {job["id"]: job["status"] for job in store.rows()},
            {dead: "cancelled", alive: "running", reused: "cancelled"},
        )

    def test_damaged_rows_stay_visible_and_are_never_claimed(self):
        store = self.store()
        bad, good = self.add(store, "https://example.org/bad"), self.add(store, "https://example.org/good")
        with store.db:
            store.db.execute("UPDATE jobs SET options='{' WHERE id=?", (bad,))
        self.assertTrue(next(job for job in store.rows() if job["id"] == bad)["unreadable"])
        self.assertEqual(store.claim("one")["id"], good)
        self.assertIsNone(store.claim("one"))

    def test_a_failed_backup_leaves_nothing_under_the_chosen_name(self):
        class Failing(sqlite3.Connection):
            """Copies something, then stops as SQLite does on a full disk."""

            stop = sqlite3.SQLITE_FULL

            def backup(self, target, **options):
                super().backup(target, **options)
                if self.stop is None:  # The copy itself is bad.
                    target.execute("DROP TABLE jobs")
                    return target.commit()
                error = sqlite3.OperationalError("database or disk is full")
                error.sqlite_errorcode = self.stop
                raise error

        real = sqlite3.connect
        with patch.object(sqlite3, "connect", lambda *a, **k: real(*a, factory=Failing, **k)):
            store = self.store("source.sqlite3")
        self.add(store)
        folder = self.tmp / "Backups"
        folder.mkdir()
        earlier = folder / "Earlier.sqlite3"
        earlier.write_bytes(b"an earlier backup")
        for stop, expected in ((sqlite3.SQLITE_FULL, "enough free space"), (None, "was not saved")):
            Failing.stop = stop
            with self.subTest(stop), self.assertRaisesRegex(ValueError, expected):
                store.backup(folder / "Import Backup.sqlite3")
            self.assertEqual([p.name for p in folder.iterdir()], [earlier.name])
            with self.assertRaises(ValueError):
                store.backup(earlier)
        # Something else took the name while the copy was being made.
        Failing.stop = None
        target = folder / "Import Backup.sqlite3"
        real_backup = sqlite3.Connection.backup
        with patch.object(
            Failing, "backup", lambda db, other, **k: (real_backup(db, other), target.write_text("mine"))
        ):
            with self.assertRaises(ValueError):
                store.backup(target)
        self.assertEqual(target.read_text(), "mine")
        self.assertEqual(earlier.read_bytes(), b"an earlier backup")
        self.assertEqual(len(list(folder.iterdir())), 2)

    def test_backup_is_private_and_never_overwrites(self):
        store = self.store()
        job = self.add(store)
        target = self.tmp / "backup.sqlite3"
        store.backup(target)
        self.assertEqual(stat.S_IMODE(os.stat(target).st_mode), 0o600)
        with self.assertRaises(ValueError):
            store.backup(target)
        copy = Store(target)
        self.assertEqual([row["id"] for row in copy.rows()], [job])
        copy.close()


if __name__ == "__main__":
    unittest.main()
