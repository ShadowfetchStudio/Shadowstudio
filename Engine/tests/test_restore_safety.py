"""Synthetic interrupted switches. Check both database contents and the exact files left behind."""

from contextlib import closing
import hashlib
import json
import os
from pathlib import Path
import sqlite3
import tempfile
import unittest
from unittest.mock import patch

from videoshadows import maintenance
from videoshadows.models import Candidate, Options
from videoshadows.storage import SCHEMA, Store


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def label(path):
    with closing(sqlite3.connect(path.as_uri() + "?immutable=1", uri=True)) as db:
        return json.loads(db.execute("SELECT value FROM settings WHERE key='label'").fetchone()[0])


class RestoreSafetyTests(unittest.TestCase):
    def setUp(self):
        area = tempfile.TemporaryDirectory()
        self.addCleanup(area.cleanup)
        self.root = Path(area.name).resolve()
        self.live = self.root / "queue.sqlite3"
        self.backup = self.root / "backup.sqlite3"
        with closing(Store(self.live)) as store:
            store.set_setting("label", "current")
        with closing(Store(self.root / "source.sqlite3")) as store:
            store.set_setting("label", "source")
            store.backup(self.backup)
        self.current = digest(self.live)
        self.saved = digest(self.backup)

    def assert_current(self):
        self.assertEqual(label(self.live), "current")
        self.assertEqual(digest(self.live), self.current)
        self.assertEqual(digest(self.backup), self.saved)

    def prepare(self):
        maintenance.prepare_library(self.backup, self.live)
        [ready] = maintenance.prepared(self.live)
        self.assertEqual(label(ready), "source")
        return ready

    def interrupt(self, ready, before):
        replace = maintenance._rename_new

        def cut(source, target, *args, **kwargs):
            if Path(source) == before:
                raise KeyboardInterrupt
            return replace(source, target, *args, **kwargs)

        with patch.object(maintenance, "_rename_new", side_effect=cut), self.assertRaises(KeyboardInterrupt):
            maintenance.finish_library(self.live)
        self.assertTrue(ready.exists())

    def test_rollback_recovers_the_right_generation_and_all_of_its_sidecars(self):
        journal = ("-wal", "-shm", "-journal")
        for suffix in journal:
            Path(str(self.live) + suffix).write_bytes(("current" + suffix).encode())
        ready = self.prepare()
        kept = self.root / ("Replaced Library " + ready.name.rpartition(".restore-")[2])
        kept.mkdir()
        with closing(Store(kept / self.live.name)) as old:
            old.set_setting("label", "older")
        for suffix in journal:
            (kept / (self.live.name + suffix)).write_bytes(("older" + suffix).encode())
        (kept / (self.live.name + "-wal-later")).write_bytes(b"different generation")
        previous = {path: digest(path) for path in kept.iterdir()}
        self.interrupt(ready, ready)
        ready.write_bytes(b"damaged pending copy")
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assert_current()
        for suffix in journal:
            self.assertEqual(Path(str(self.live) + suffix).read_bytes(), ("current" + suffix).encode())
        self.assertEqual({p: digest(p) for p in previous}, previous)
        self.assertEqual(label(kept / self.live.name), "older")
        self.assertFalse(maintenance.prepared(self.live))

    def test_a_partial_move_does_not_attach_an_unrelated_log_on_rollback(self):
        ready = self.prepare()
        kept = self.root / ("Replaced Library " + ready.name.rpartition(".restore-")[2])
        kept.mkdir()
        foreign = kept / (self.live.name + "-journal")
        foreign.write_bytes(b"unrelated")
        log = Path(str(self.live) + "-wal")
        log.write_bytes(b"original")
        self.interrupt(ready, self.live)
        ready.write_bytes(b"damaged")
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertEqual(log.read_bytes(), b"original")
        self.assertFalse(Path(str(self.live) + "-journal").exists())
        self.assertEqual(foreign.read_bytes(), b"unrelated")

    def test_pending_hard_link_never_becomes_the_library(self):
        path = self.root / (self.live.name + ".restore-2026-01-01 00.00.00 1234")
        os.link(self.backup, path)
        self.assertNotIn(path, maintenance.prepared(self.live))
        with closing(maintenance.open_library(self.live)) as lease:
            self.assertIsNone(lease.replaced)
        self.assert_current()
        self.assertTrue(path.samefile(self.backup))

    def test_link_added_while_checking_the_pending_database_stops_promotion(self):
        ready = self.prepare()
        saved = self.root / "keep"
        check = maintenance.check_library

        def link(*args, **kwargs):
            check(*args, **kwargs)
            os.link(ready, saved)

        with patch.object(maintenance, "check_library", side_effect=link), self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertEqual(label(saved), "source")
        self.assertTrue(saved.samefile(ready))

    def test_pending_sidecars_block_promotion_and_stay_untouched(self):
        ready = self.prepare()
        for suffix in ("-wal", "-shm", "-journal"):
            with self.subTest(suffix):
                sidecar = Path(str(ready) + suffix)
                sidecar.write_bytes(b"unrelated")
                with self.assertRaises(ValueError):
                    maintenance.finish_library(self.live)
                self.assert_current()
                self.assertEqual(sidecar.read_bytes(), b"unrelated")
                sidecar.unlink()
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")

    def test_preparing_keeps_unrecognized_and_impossible_dates(self):
        stamps = ("2026-02-29 12.13.14 abcd", "2026-12-25 24.61.20 ffff", "9999-99-98 98.77.66 beefaaaaa")
        files = [self.root / (self.live.name + ".restore-" + item) for item in stamps]
        for path in files:
            path.write_bytes(b"independent")
        self.prepare()
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")
        for path in files:
            self.assertEqual(path.read_bytes(), b"independent")

    def test_an_older_name_alone_does_not_authorize_deletion(self):
        unknown = self.root / (self.live.name + ".restore-2024-02-29 23.59.59 beefaa")
        unknown.write_bytes(b"independent")
        maintenance.prepare_library(self.backup, self.live)
        self.assertEqual(unknown.read_bytes(), b"independent")
        self.assert_current()

    def test_an_existing_complete_pending_database_from_an_older_build_still_opens(self):
        legacy = self.root / (self.live.name + ".restore-2024-02-29 23.59.59 beefaa")
        legacy.write_bytes(self.backup.read_bytes())
        self.assertEqual(maintenance.prepared(self.live), [legacy])
        kept = maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")
        self.assertEqual(digest(kept / self.live.name), self.current)
        self.assertEqual(digest(self.backup), self.saved)

    def test_incomplete_current_schemas_never_replace_or_publish(self):
        changes = (
            "DROP TABLE jobs; CREATE TABLE jobs(status TEXT, pid INT, owner TEXT, error TEXT);",
            "ALTER TABLE jobs ADD COLUMN obsolete TEXT NOT NULL",
            "ALTER TABLE jobs DROP COLUMN attempts",
            "CREATE UNIQUE INDEX one_per_candidate ON jobs(candidate)",
            "CREATE UNIQUE INDEX queue_only ON jobs(status) WHERE removed=0",
            "CREATE UNIQUE INDEX distinct_job_length ON jobs(length(candidate))",
            "DELETE FROM settings; CREATE UNIQUE INDEX one_value ON settings(value)",
            "CREATE UNIQUE INDEX one_title ON transcripts(model)",
            "DROP TABLE settings; CREATE TABLE settings(key TEXT, value TEXT)",
            "DROP TABLE transcripts",
            "DROP TABLE transcript_words",
            "DROP TRIGGER transcript_words_delete",
            "INSERT INTO settings(key,value) VALUES ('queue_paused', 'not valid JSON')",
        )
        for number, sql in enumerate(changes):
            with self.subTest(sql):
                bad = self.root / f"bad-{number}.sqlite3"
                bad.write_bytes(self.backup.read_bytes())
                with closing(sqlite3.connect(bad)) as db:
                    db.executescript(sql)
                    self.assertEqual(db.execute("PRAGMA user_version").fetchone()[0], SCHEMA)
                before = digest(bad)
                target = self.root / f"restored-{number}.sqlite3"
                with self.assertRaises(ValueError):
                    maintenance.restore_backup(bad, target)
                self.assertFalse(target.exists())
                with self.assertRaises(ValueError):
                    maintenance.prepare_library(bad, self.live)
                self.assertEqual(maintenance.prepared(self.live), [])
                self.assertEqual(digest(bad), before)
                self.assert_current()

    def test_changed_pending_schema_is_checked_again_before_switching(self):
        ready = self.prepare()
        with closing(sqlite3.connect(ready)) as db:
            db.execute("ALTER TABLE jobs DROP COLUMN attempts")
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertFalse(maintenance.prepared(self.live))

    def test_jobs_without_required_defaults_cannot_be_restored(self):
        for version, column, definition in (
            (SCHEMA, "attempts", "INTEGER NOT NULL"),
            (SCHEMA, "revision", "INTEGER NOT NULL DEFAULT NULL"),
            (SCHEMA, "priority", "INTEGER NOT NULL DEFAULT (abs(NULL))"),
            (SCHEMA, "removed", "INTEGER DEFAULT 1"),
            (SCHEMA, "pid", "INTEGER DEFAULT 0 CHECK(pid > 0)"),
            (20, "owner", "TEXT NOT NULL"),
        ):
            with self.subTest(version=version, column=column):
                bad = self.root / f"{column}.sqlite3"
                bad.write_bytes(self.backup.read_bytes())
                with closing(sqlite3.connect(bad)) as db:
                    db.executescript(f"""
                        DROP INDEX IF EXISTS idx_jobs_active_order;
                        DROP INDEX IF EXISTS idx_jobs_claim;
                        ALTER TABLE jobs DROP COLUMN {column};
                        ALTER TABLE jobs ADD COLUMN {column} {definition};
                        CREATE INDEX idx_jobs_active_order ON jobs(removed, priority DESC, created);
                        CREATE INDEX idx_jobs_claim ON jobs(status, removed, not_before);
                        PRAGMA user_version={version};
                    """)
                    self.assertEqual(db.execute("PRAGMA quick_check").fetchone(), ("ok",))
                original = digest(bad)
                target = self.root / f"restored-{column}.sqlite3"
                with self.assertRaises(ValueError):
                    maintenance.restore_backup(bad, target)
                self.assertFalse(target.exists())
                with self.assertRaises(ValueError):
                    maintenance.prepare_library(bad, self.live)
                self.assertFalse(maintenance.prepared(self.live))
                self.assertEqual(digest(bad), original)
                self.assert_current()

    def test_a_generated_requirement_cannot_disable_settings_after_restore(self):
        bad = self.root / "generated.sqlite3"
        bad.write_bytes(self.backup.read_bytes())
        with closing(sqlite3.connect(bad)) as db, db:
            db.execute("DELETE FROM settings")
            db.execute("ALTER TABLE settings ADD COLUMN hidden TEXT AS (NULL) VIRTUAL NOT NULL")
            self.assertEqual(db.execute("PRAGMA quick_check").fetchone(), ("ok",))
        with closing(sqlite3.connect(bad)) as db:
            self.assertEqual(db.execute("PRAGMA table_xinfo(settings)").fetchall()[-1][6], 2)
            with self.assertRaises(sqlite3.IntegrityError):
                db.execute("INSERT INTO settings(key, value) VALUES('label','1')")
        before = digest(bad)
        with self.assertRaises(ValueError):
            maintenance.prepare_library(bad, self.live)
        self.assertEqual(digest(bad), before)
        self.assertFalse(maintenance.prepared(self.live))
        self.assert_current()

    def test_an_existing_unwritable_queue_reports_the_insert_failure(self):
        with closing(Store(self.live)) as store:
            store.db.executescript("""
                ALTER TABLE jobs DROP COLUMN attempts;
                ALTER TABLE jobs ADD COLUMN attempts INTEGER NOT NULL;
            """)
            with self.assertRaises(sqlite3.IntegrityError):
                store.add(Candidate("https://fixture.invalid/test"), Options(destination=str(self.root)))
            self.assertEqual(store.rows(), [])

    def test_a_staged_queue_must_allow_two_qualities_of_the_same_source(self):
        old = self.legacy_selection()
        item = Candidate("https://fixture.invalid/multi")
        with closing(Store(old)) as store:
            first, created = store.add(item, Options(destination=str(self.root), quality="1080"))
            self.assertTrue(created)
            store.db.execute("PRAGMA journal_mode=DELETE")
        control = self.root / "control.sqlite3"
        control.write_bytes(old.read_bytes())
        with closing(Store(control)) as store:
            second, created = store.add(item, Options(destination=str(self.root), quality="720"))
            self.assertTrue(created)
            self.assertNotEqual(first, second)
            self.assertEqual(len(store.rows()), 2)
        with closing(sqlite3.connect(old)) as db:
            db.execute("CREATE UNIQUE INDEX one_per_candidate ON jobs(candidate)")
            self.assertEqual(db.execute("PRAGMA quick_check").fetchone(), ("ok",))
        original = digest(old)
        with self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertEqual(digest(old.with_name(old.name + ".rejected")), original)

    def test_a_staged_old_queue_with_missing_defaults_is_preserved_and_rejected(self):
        old = self.legacy_selection()
        with closing(sqlite3.connect(old)) as db:
            db.executescript("""
                PRAGMA user_version=20;
                ALTER TABLE jobs DROP COLUMN attempts;
                ALTER TABLE jobs ADD COLUMN attempts INTEGER NOT NULL;
            """)
        original = digest(old)
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertEqual(digest(old.with_name(old.name + ".rejected")), original)

    def test_old_queue_is_migrated_only_in_a_private_copy(self):
        source = self.root / "old.sqlite3"
        with closing(sqlite3.connect(source)) as db:
            db.executescript("""
                CREATE TABLE jobs(id TEXT PRIMARY KEY, identity TEXT UNIQUE NOT NULL, candidate TEXT NOT NULL,
                    options TEXT NOT NULL, status TEXT NOT NULL, created REAL NOT NULL, updated REAL NOT NULL,
                    attempts INTEGER DEFAULT 0, error TEXT DEFAULT '', output TEXT DEFAULT '', owner TEXT DEFAULT '',
                    pid INTEGER DEFAULT 0);
                INSERT INTO jobs(id, identity, candidate, options, status, created, updated)
                    VALUES ('old', 'stable', '{}', '{}', 'running', 1, 2);
            """)
        previous = digest(source)
        maintenance.prepare_library(source, self.live)
        self.assert_current()
        maintenance.finish_library(self.live)
        self.assertEqual(digest(source), previous)
        with closing(Store(self.live)) as restored:
            [item] = restored.rows()
            self.assertEqual((item["id"], item["status"], item["priority"]), ("old", "cancelled", 0))
            self.assertEqual(restored.db.execute("PRAGMA user_version").fetchone()[0], SCHEMA)

    def test_transient_validation_failures_preserve_the_exact_copy_for_retry(self):
        ready = self.prepare()
        expected = digest(ready)
        for code in (
            sqlite3.SQLITE_IOERR | 10 << 8,
            sqlite3.SQLITE_BUSY,
            sqlite3.SQLITE_READONLY,
            sqlite3.SQLITE_FULL,
            sqlite3.SQLITE_CANTOPEN,
            sqlite3.SQLITE_LOCKED,
            None,
        ):
            with self.subTest(code):
                failure = sqlite3.OperationalError("synthetic")
                failure.sqlite_errorcode = code
                with patch.object(sqlite3, "connect", side_effect=failure), self.assertRaises(ValueError) as caught:
                    maintenance.finish_library(self.live)
                self.assertNotIn("damaged", str(caught.exception))
                self.assert_current()
                self.assertEqual(digest(ready), expected)
        self.assert_current()
        kept = maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")
        self.assertEqual(digest(kept / self.live.name), self.current)

    def test_transient_failure_after_interruption_can_still_finish(self):
        ready = self.prepare()
        expected = digest(ready)
        self.interrupt(ready, ready)
        failure = sqlite3.OperationalError("synthetic")
        failure.sqlite_errorcode = sqlite3.SQLITE_IOERR
        with patch.object(sqlite3, "connect", side_effect=failure), self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assertEqual(digest(ready), expected)
        self.assert_current()
        kept = maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")
        self.assertEqual(digest(kept / self.live.name), self.current)

    def test_interruption_after_promotion_does_not_replay_the_switch(self):
        ready = self.prepare()
        replace = maintenance._rename_new

        def stop_after(source, target, *args, **kwargs):
            replace(source, target, *args, **kwargs)
            if source == ready:
                raise KeyboardInterrupt

        with patch.object(maintenance, "_rename_new", side_effect=stop_after), self.assertRaises(KeyboardInterrupt):
            maintenance.finish_library(self.live)
        promoted = digest(self.live)
        with closing(maintenance.open_library(self.live)):
            self.assertEqual(label(self.live), "source")
            self.assertEqual(digest(self.live), promoted)
        [old] = self.root.glob("Replaced Library */queue.sqlite3")
        self.assertEqual(digest(old), self.current)
        self.assertEqual(digest(self.backup), self.saved)
        self.assertIsNone(maintenance.finish_library(self.live))

    def test_a_different_but_valid_pending_database_is_not_the_selected_copy(self):
        ready = self.prepare()
        with closing(Store(self.root / "unrelated.sqlite3")) as other:
            other.set_setting("label", "different")
            other.backup(self.root / "unrelated-backup.sqlite3")
        ready.write_bytes((self.root / "unrelated-backup.sqlite3").read_bytes())
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertIsNone(maintenance.finish_library(self.live))

    def test_late_hard_link_while_files_are_being_moved_rolls_back_current(self):
        ready = self.prepare()
        saved = self.root / "keep"
        replace = maintenance._rename_new

        def link_after_move(source, target, *args, **kwargs):
            replace(source, target, *args, **kwargs)
            if source == self.live:
                os.link(ready, saved)

        with patch.object(maintenance, "_rename_new", side_effect=link_after_move), self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertTrue(saved.samefile(ready))
        saved.unlink()
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")

    def test_missing_latest_selection_never_promotes_a_superseded_library(self):
        older = self.prepare()
        maintenance.prepare_library(None, self.live)
        [latest] = [p for p in maintenance.prepared(self.live) if p != older]
        held = self.root / "held.sqlite3"
        latest.rename(held)
        for _ in range(2):
            try:
                with closing(maintenance.open_library(self.live)):
                    pass
            except ValueError:
                pass  # A reported conflict or continuing with the existing library is safe.
            self.assert_current()
        held.rename(latest)
        with closing(maintenance.open_library(self.live)), closing(Store(self.live)) as restored:
            self.assertIsNone(restored.setting("label"))
        self.assertEqual(digest(self.backup), self.saved)

    def test_the_newest_linked_selection_does_not_activate_an_earlier_restore(self):
        older = self.prepare()
        maintenance.prepare_library(None, self.live)
        [latest] = [p for p in maintenance.prepared(self.live) if p != older]
        link = self.root / "additional-name"
        os.link(latest, link)
        with self.assertRaises(ValueError), closing(maintenance.open_library(self.live)):
            pass
        self.assert_current()
        self.assertTrue(latest.samefile(link))
        link.unlink()
        with closing(maintenance.open_library(self.live)), closing(Store(self.live)) as restored:
            self.assertIsNone(restored.setting("label"))
        self.assertFalse(maintenance.prepared(self.live))

    def test_malformed_legacy_queue_cannot_bypass_post_migration_check(self):
        old = self.root / "old.sqlite3"
        old.write_bytes(self.backup.read_bytes())
        with closing(sqlite3.connect(old)) as source:
            source.execute("PRAGMA user_version=20")
            source.execute("ALTER TABLE jobs DROP COLUMN attempts")
        original = digest(old)
        with self.assertRaises(ValueError):
            maintenance.prepare_library(old, self.live)
        self.assertEqual(digest(old), original)
        self.assert_current()
        self.assertFalse(maintenance.prepared(self.live))

    def test_rollback_refuses_an_unrelated_database_substituted_in_the_recovery_folder(self):
        ready = self.prepare()
        self.interrupt(ready, ready)
        [original] = self.root.glob("Replaced Library */queue.sqlite3")
        self.assertEqual(digest(original), self.current)
        earlier = self.root / "earlier.sqlite3"
        original.rename(earlier)
        original.write_bytes(self.backup.read_bytes())
        ready.write_bytes(b"damaged")
        with self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assertFalse(self.live.exists())
        self.assertEqual(digest(earlier), self.current)
        self.assertEqual(digest(original), self.saved)

    def test_unmarked_newer_database_does_not_override_an_explicit_selection(self):
        ready = self.prepare()
        other = self.root / (self.live.name + ".restore-9999-01-01 00.00.00 ffff")
        other.write_bytes(self.live.read_bytes())
        with self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assert_current()
        self.assertEqual(label(ready), "source")
        self.assertEqual(digest(other), self.current)
        other.rename(self.root / "manually-saved.sqlite3")
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")

    def test_an_older_pending_copy_is_migrated_without_rewriting_its_original_bytes(self):
        old = self.root / (self.live.name + ".restore-2020-03-01 01.23.45 abcd")
        old.write_bytes(self.backup.read_bytes())
        with closing(sqlite3.connect(old)) as db:
            db.execute("PRAGMA user_version=20")
            db.execute("ALTER TABLE jobs DROP COLUMN revision")
        original = digest(old)
        kept = maintenance.finish_library(self.live)
        self.assertEqual(digest(kept / old.name), original)
        self.assertEqual(digest(kept / self.live.name), self.current)
        with closing(sqlite3.connect(self.live.as_uri() + "?immutable=1", uri=True)) as db:
            self.assertEqual(db.execute("PRAGMA user_version").fetchone()[0], SCHEMA)
            self.assertIn("revision", {row[1] for row in db.execute("PRAGMA table_info(jobs)")})
        self.assertEqual(label(self.live), "source")

    def withdrawn_then_superseded(self, damaged):
        first = self.prepare()
        with closing(Store(self.root / "second.sqlite3")) as second:
            second.set_setting("label", "withdrawn")
        maintenance.prepare_library(self.root / "second.sqlite3", self.live)
        older, pending = maintenance.prepared(self.live)
        self.assertEqual(older, first)
        held = pending.rename(self.root / "held.sqlite3")
        saved = digest(held)
        with patch.object(maintenance.time, "strftime", return_value="2020-01-01 00.00.00 "):
            maintenance.prepare_library(None, self.live)
        latest = maintenance.prepared(self.live)[-1]
        self.assertGreater(latest, pending)
        if damaged:
            latest.write_bytes(b"synthetic interruption")
            with self.assertRaisesRegex(ValueError, "current library"):
                maintenance.finish_library(self.live)
            self.assert_current()
        else:
            maintenance.finish_library(self.live)
        previous = digest(self.live)
        held.rename(pending)
        for _ in range(2):
            with closing(maintenance.open_library(self.live)) as lease:
                self.assertIsNone(lease.replaced)
                self.assertEqual(digest(self.live), previous)
                with closing(sqlite3.connect(self.live.as_uri() + "?immutable=1", uri=True)) as db:
                    row = db.execute("SELECT value FROM settings WHERE key='label'").fetchone()
                    self.assertEqual(row, ('"current"',) if damaged else None)
            self.assertEqual(digest(pending), saved)
            self.assertEqual(digest(self.backup), self.saved)

    def test_withdrawn_copy_cannot_return_after_a_newer_restore(self):
        self.withdrawn_then_superseded(damaged=False)

    def test_withdrawn_copy_cannot_return_after_a_newer_restore_is_rejected(self):
        self.withdrawn_then_superseded(damaged=True)

    def test_unsafe_receipt_cannot_hide_a_withdrawn_selection(self):
        first = self.prepare()
        maintenance.prepare_library(None, self.live)
        latest = maintenance.prepared(self.live)[-1]
        held = latest.rename(self.root / "held.sqlite3")
        record = maintenance._receipt(latest)
        saved = record.rename(self.root / "saved-record")
        before = digest(saved)
        for kind in ("hardlink", "symlink", "malformed"):
            with self.subTest(kind):
                if kind == "hardlink":
                    os.link(saved, record)
                elif kind == "symlink":
                    record.symlink_to(saved)
                else:
                    record.write_bytes(b"unrelated")
                original = record.lstat().st_ino
                with self.assertRaises(ValueError):
                    maintenance.finish_library(self.live)
                self.assert_current()
                self.assertEqual(record.lstat().st_ino, original)
                self.assertEqual(digest(saved), before)
                self.assertEqual(label(first), "source")
                record.unlink()
        saved.rename(record)
        held.rename(latest)
        with closing(maintenance.open_library(self.live)), closing(Store(self.live)) as db:
            self.assertIsNone(db.setting("label"))

    def test_an_earlier_copy_that_disappears_before_archival_cannot_replace_the_winner(self):
        first = self.prepare()
        maintenance.prepare_library(None, self.live)
        held = first.rename(self.root / "held.sqlite3")
        before = digest(held)
        maintenance.finish_library(self.live)
        chosen = digest(self.live)
        held.rename(first)
        for _ in range(2):
            with closing(maintenance.open_library(self.live)) as lease:
                self.assertIsNone(lease.replaced)
                self.assertEqual(digest(self.live), chosen)
        self.assertEqual(digest(first), before)
        self.assertEqual(digest(self.backup), self.saved)

    def test_returning_two_withdrawn_copies_keeps_the_latest_choice(self):
        first = self.prepare()
        maintenance.prepare_library(None, self.live)
        second = maintenance.prepared(self.live)[-1]
        held = [(path.rename(self.root / f"held-{i}"), path) for i, path in enumerate((first, second))]
        before = [digest(path) for path, _ in held]
        source = self.root / "third.sqlite3"
        with closing(Store(source)) as db:
            db.set_setting("label", "third")
        maintenance.prepare_library(source, self.live)
        maintenance.finish_library(self.live)
        for path, pending in held:
            path.rename(pending)
        for _ in range(2):
            with closing(maintenance.open_library(self.live)) as lease:
                self.assertIsNone(lease.replaced)
                self.assertEqual(label(self.live), "third")
        self.assertEqual([digest(path) for _, path in held], before)
        self.assertEqual(digest(self.backup), self.saved)

    def test_retired_receipts_do_not_block_a_later_legacy_selection(self):
        self.prepare().rename(self.root / "withdrawn.sqlite3")
        maintenance.prepare_library(None, self.live)
        maintenance.finish_library(self.live)
        legacy = self.root / (self.live.name + ".restore-2099-01-01 00.00.00 1234")
        legacy.write_bytes(self.backup.read_bytes())
        for _ in range(2):
            with closing(maintenance.open_library(self.live)):
                self.assertEqual(label(self.live), "source")
        self.assertEqual(digest(self.backup), self.saved)

    def legacy_selection(self):
        path = self.root / (self.live.name + ".restore-2023-01-01 00.00.00 1234")
        path.write_bytes(self.backup.read_bytes())
        self.assertEqual(maintenance.prepared(self.live), [path])
        return path

    def check_returned_legacy(self, old, *, damaged=False):
        first, latest = maintenance.prepared(self.live)
        self.assertEqual(first, old)
        held = old.rename(self.root / "held")
        expected = self.current if damaged else digest(latest)
        if damaged:
            latest.write_bytes(b"unreadable")
            with self.assertRaisesRegex(ValueError, "current library"):
                maintenance.finish_library(self.live)
        else:
            with closing(maintenance.open_library(self.live)) as lease:
                self.assertEqual(digest(lease.replaced / self.live.name), self.current)
        self.assertEqual(digest(self.live), expected)
        held.rename(old)
        for _ in range(2):
            with closing(maintenance.open_library(self.live)) as lease:
                self.assertIsNone(lease.replaced)
                self.assertEqual(digest(self.live), expected)
            self.assertEqual(digest(old), self.saved)
            self.assertEqual(digest(self.backup), self.saved)

    def test_a_withdrawn_legacy_selection_cannot_replace_the_winner(self):
        old = self.legacy_selection()
        maintenance.prepare_library(None, self.live)
        self.check_returned_legacy(old)

    def test_a_withdrawn_legacy_selection_cannot_return_after_rejection(self):
        old = self.legacy_selection()
        maintenance.prepare_library(None, self.live)
        self.check_returned_legacy(old, damaged=True)

    def test_a_changed_legacy_file_is_never_archived_as_the_old_choice(self):
        old = self.legacy_selection()
        maintenance.prepare_library(None, self.live)
        old.write_bytes(self.live.read_bytes())
        with closing(maintenance.open_library(self.live)) as lease:
            self.assertEqual(digest(lease.replaced / self.live.name), self.current)
            self.assertFalse((lease.replaced / old.name).exists())
        self.assertEqual(digest(old), self.current)
        self.assertEqual(digest(self.backup), self.saved)

    def test_legacy_retirement_survives_interruption_at_publication(self):
        old = self.legacy_selection()
        make = maintenance._make_library

        def interrupt(*args, **kwargs):
            make(*args, **kwargs)
            raise KeyboardInterrupt

        with patch.object(maintenance, "_make_library", side_effect=interrupt), self.assertRaises(KeyboardInterrupt):
            maintenance.prepare_library(None, self.live)
        self.check_returned_legacy(old)

    def test_unsuccessful_preparation_keeps_the_legacy_choice(self):
        old = self.legacy_selection()
        bad = self.root / "damaged"
        bad.write_bytes(b"unreadable")
        with self.assertRaises(ValueError):
            maintenance.prepare_library(bad, self.live)
        self.assert_current()
        self.assertEqual(digest(old), self.saved)
        self.assertEqual(maintenance.prepared(self.live), [old])
        maintenance.finish_library(self.live)
        self.assertEqual(digest(self.live), self.saved)
