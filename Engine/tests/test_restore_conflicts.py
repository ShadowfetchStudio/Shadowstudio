"""Arrivals at the last rename, including real SQLite rollback journals and WAL frames."""

from contextlib import closing
import json
import os
from pathlib import Path
import sqlite3
import tempfile
import unittest
from unittest.mock import patch

from videoshadows import maintenance
from videoshadows.storage import Store

from .test_restore_safety import digest, label


def intercept(callback):
    # Run the same adversarial schedule on the old and corrected publication primitives.
    owner, name = (maintenance, "_rename_new") if hasattr(maintenance, "_rename_new") else (os, "replace")
    move = getattr(owner, name)

    def injected(source, target):
        return callback(move, source, target)

    return patch.object(owner, name, side_effect=injected)


class RestoreCollisionTests(unittest.TestCase):
    def setUp(self):
        area = tempfile.TemporaryDirectory()
        self.addCleanup(area.cleanup)
        self.root = Path(area.name).resolve()
        self.live = self.root / "queue.sqlite3"
        self.backup = self.root / "backup.sqlite3"
        with closing(Store(self.live)) as db:
            db.set_setting("label", "current")
        with closing(Store(self.root / "source.sqlite3")) as db:
            db.set_setting("label", "source")
            db.backup(self.backup)
        self.current, self.saved = digest(self.live), digest(self.backup)
        maintenance.prepare_library(self.backup, self.live)
        [self.ready] = maintenance.prepared(self.live)
        self.selected = digest(self.ready)
        self.kept = self.root / ("Replaced Library " + self.ready.name.rpartition(".restore-")[2])
        self.old = self.kept / self.live.name

    def collide(self, before, destination):
        other = b"saved at the last instruction"
        injected = []

        def race(move, source, target):
            if source == before:
                self.assertEqual(target, destination)
                with target.open("xb") as stream:
                    stream.write(other)
                injected.append(target)
            return move(source, target)

        with intercept(race):
            try:
                maintenance.finish_library(self.live)
            except (ValueError, OSError):
                pass
        self.assertEqual(injected, [destination])
        self.assertEqual(destination.read_bytes(), other)
        self.assertTrue(before.is_file())
        self.assertEqual(digest(self.backup), self.saved)

    def test_existing_library_archive_does_not_overwrite_a_late_file(self):
        self.collide(self.live, self.old)
        self.assertEqual(digest(self.live), self.current)
        self.assertEqual(digest(self.ready), self.selected)
        self.old.rename(self.root / "retained")
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")
        self.assertEqual(digest(self.old), self.current)

    def test_promotion_does_not_overwrite_a_late_database(self):
        self.collide(self.ready, self.live)
        self.assertEqual(digest(self.old), self.current)
        self.assertEqual(digest(self.ready), self.selected)
        self.live.rename(self.root / "retained")
        maintenance.finish_library(self.live)
        self.assertEqual(label(self.live), "source")

    def test_rollback_does_not_overwrite_a_late_database(self):
        def cut(move, source, target):
            if source == self.ready:
                raise KeyboardInterrupt
            return move(source, target)

        with intercept(cut), self.assertRaises(KeyboardInterrupt):
            maintenance.finish_library(self.live)
        self.ready.write_bytes(b"damaged")
        self.collide(self.old, self.live)
        self.assertEqual(digest(self.old), self.current)
        self.live.rename(self.root / "retained")
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assertEqual(digest(self.live), self.current)

    def test_superseded_selection_does_not_overwrite_a_late_file(self):
        maintenance.prepare_library(None, self.live)
        older, latest = maintenance.prepared(self.live)
        folder = self.root / ("Replaced Library " + latest.name.rpartition(".restore-")[2])
        self.collide(older, folder / older.name)
        self.assertEqual(digest(older), self.selected)
        self.assertEqual(digest(self.live), self.current)
        self.assertTrue(latest.exists())

    def test_quarantine_does_not_overwrite_a_late_file(self):
        self.ready.write_bytes(b"unusable")
        self.collide(self.ready, self.ready.with_name(self.ready.name + ".rejected"))
        self.assertEqual(self.ready.read_bytes(), b"unusable")
        self.assertEqual(digest(self.live), self.current)

    def foreign_log(self, suffix):
        # Changing a clone gives the log page numbers compatible with this exact selection.
        donor = self.root / "unrelated.sqlite3"
        donor.write_bytes(self.ready.read_bytes())
        with closing(sqlite3.connect(donor)) as db:
            db.execute("PRAGMA journal_mode=WAL" if suffix == "-wal" else "PRAGMA journal_mode=DELETE")
            db.execute("PRAGMA synchronous=FULL")
            db.execute("PRAGMA wal_autocheckpoint=0")
            db.execute("UPDATE settings SET value=? WHERE key='label'", (json.dumps("foreign"),))
            db.commit()
            if suffix == "-journal":
                # Force the old settings page into a synced journal before rolling back the donor.
                db.execute("PRAGMA cache_size=1")
                db.execute("PRAGMA cache_spill=ON")
                db.execute("BEGIN IMMEDIATE")
                db.execute("UPDATE settings SET value=? WHERE key='label'", (json.dumps("working"),))
                db.execute("INSERT INTO transcripts VALUES('id', ?, 'folder', 'model', 'en', 1)", ("x" * 160000,))
            data = Path(str(donor) + suffix).read_bytes()
        control = self.root / "control.sqlite3"
        control.write_bytes(self.ready.read_bytes())
        Path(str(control) + suffix).write_bytes(data)
        with closing(Store(control)) as restored:
            self.assertEqual(restored.setting("label"), "foreign")
        return data

    def late_log(self, suffix, interrupted=False):
        data = self.foreign_log(suffix)
        log = Path(str(self.live) + suffix)

        def arrive(move, source, target):
            move(source, target)
            if source == self.ready:
                log.write_bytes(data)
                if interrupted:
                    raise KeyboardInterrupt

        with intercept(arrive), self.assertRaises(KeyboardInterrupt if interrupted else ValueError):
            maintenance.finish_library(self.live)
        with self.assertRaises(ValueError), closing(maintenance.open_library(self.live)):
            pass
        self.assertEqual(log.read_bytes(), data)
        self.assertEqual(digest(self.live), self.selected)
        self.assertEqual(digest(self.old), self.current)
        self.assertEqual(digest(self.backup), self.saved)
        log.rename(self.root / "foreign-log")
        with closing(maintenance.open_library(self.live)) as lease, closing(Store(self.live)) as db:
            self.assertEqual(lease.replaced, self.kept)
            self.assertEqual(db.setting("label"), "source")

    def test_wal_after_promotion_cannot_change_the_selected_value(self):
        self.late_log("-wal")

    def test_hot_journal_after_promotion_cannot_change_the_selected_value(self):
        self.late_log("-journal")

    def test_restart_rechecks_a_wal_after_the_final_rename(self):
        self.late_log("-wal", interrupted=True)

    def test_recovery_group_must_still_match_before_completing(self):
        moved = self.root / "displaced"

        def change(move, source, target):
            move(source, target)
            if source == self.ready:
                self.old.rename(moved)
                self.old.write_bytes(b"different recovery file")

        with intercept(change), self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        with self.assertRaises(ValueError), closing(maintenance.open_library(self.live)):
            pass
        self.assertEqual(digest(self.live), self.selected)
        self.assertEqual(digest(moved), self.current)
        self.assertEqual(self.old.read_bytes(), b"different recovery file")
        self.old.rename(self.root / "retained")
        moved.rename(self.old)
        self.assertEqual(maintenance.finish_library(self.live), self.kept)
        self.assertEqual(label(self.live), "source")

    def test_same_size_same_timestamp_recovery_edit_does_not_retire_the_record(self):
        log = Path(str(self.live) + "-journal")
        log.write_bytes(b"original")
        kept_log = self.kept / log.name

        def change(move, source, target):
            move(source, target)
            if source == self.ready:
                before = kept_log.stat()
                kept_log.write_bytes(b"modified")
                os.utime(kept_log, ns=(before.st_atime_ns, before.st_mtime_ns))

        with intercept(change), self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        with self.assertRaises(ValueError), closing(maintenance.open_library(self.live)):
            pass
        self.assertEqual(kept_log.read_bytes(), b"modified")
        self.assertEqual(digest(self.old), self.current)
        self.assertEqual(digest(self.live), self.selected)
