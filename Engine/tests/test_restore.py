"""Backup, restore and switching libraries, through the engine process the app starts."""

import errno
import os
import sqlite3
import subprocess
import sys
import unittest
from unittest.mock import patch

from videoshadows import maintenance
from videoshadows.storage import Store

from .support import ENGINE, Bridge, TempCase


class LibrarySwitchTests(TempCase):
    def setUp(self):
        super().setUp()
        self.home = self.tmp / "home"
        self.live = self.home / "queue.sqlite3"
        self.backup = self.tmp / "Import Backup.sqlite3"
        source = Store(self.tmp / "made" / "queue.sqlite3")
        self.saved = self.add(source, "https://example.org/kept")
        source.set_setting("theme", "dark")
        source.backup(self.backup)
        source.close()
        self.original = self.backup.read_bytes()

    def bridge(self):
        return Bridge(self, home=self.home)

    def titles(self, bridge):
        return [job["url"] for job in bridge.ok("jobs.list")["jobs"]]

    def assert_restored(self, hello, bridge):
        self.assertTrue(hello["ready"], hello)
        self.assertEqual([job["id"] for job in bridge.ok("jobs.list")["jobs"]], [self.saved])
        self.assertEqual(bridge.ok("settings.get", keys=["theme"])["values"]["theme"], "dark")
        self.assertEqual(self.backup.read_bytes(), self.original)
        self.assertEqual(self.live.stat().st_mode & 0o777, 0o600)

    def kept(self):
        return sorted(self.home.glob("Replaced Library *"))

    def test_intact_library_is_kept_and_the_backup_becomes_the_library(self):
        self.home.mkdir()
        current = Store(self.live)
        self.add(current, "https://example.org/current")
        current.close()
        first = self.bridge()
        self.assertTrue(first.ok("hello")["ready"])
        first.ok("backup.use", source=str(self.backup))
        self.assertEqual(self.titles(first), ["https://example.org/current"])
        first.close()
        second = self.bridge()
        hello = second.ok("hello")
        self.assert_restored(hello, second)
        [folder] = self.kept()
        self.assertEqual(hello["replaced_library"], str(folder))
        second.close()
        old = Store(folder / "queue.sqlite3")
        self.assertEqual([job["candidate"]["url"] for job in old.rows()], ["https://example.org/current"])
        old.close()
        third = self.bridge()
        hello = third.ok("hello")
        self.assert_restored(hello, third)
        self.assertEqual(hello["replaced_library"], "")

    def test_damaged_library_can_be_restored(self):
        self.home.mkdir()
        damage = b"This is not a database. " * 400
        self.live.write_bytes(damage)
        (self.home / "queue.sqlite3-wal").write_bytes(b"left over")
        first = self.bridge()
        hello = first.ok("hello")
        self.assertFalse(hello["ready"])
        self.assertEqual(hello["library_error"]["code"], "library_damaged")
        self.assertEqual(self.live.read_bytes(), damage)
        self.assertEqual(first.error("jobs.list")["code"], "library_damaged")
        copy = self.tmp / "Copy.sqlite3"
        first.ok("backup.restore", source=str(self.backup), target=str(copy))
        self.assertTrue(copy.is_file())
        first.ok("backup.use", source=str(self.backup))
        self.assertEqual(self.live.read_bytes(), damage)
        first.close()
        second = self.bridge()
        self.assert_restored(second.ok("hello"), second)
        [folder] = self.kept()
        self.assertEqual((folder / "queue.sqlite3").read_bytes(), damage)
        self.assertEqual((folder / "queue.sqlite3-wal").read_bytes(), b"left over")

    def test_library_damaged_past_its_header_can_be_restored(self):
        self.home.mkdir()
        store = Store(self.live)
        self.add(store)
        store.close()
        content = bytearray(self.live.read_bytes())
        content[4096:] = b"\xff" * (len(content) - 4096)
        self.live.write_bytes(content)
        first = self.bridge()
        self.assertFalse(first.ok("hello")["ready"])
        first.ok("backup.use", source=str(self.backup))
        first.close()
        second = self.bridge()
        self.assert_restored(second.ok("hello"), second)

    def test_missing_library_can_be_restored(self):
        first = self.bridge()
        self.assertTrue(first.ok("hello")["ready"])
        first.close()
        self.live.unlink()
        second = self.bridge()
        self.assertTrue(second.ok("hello")["ready"])
        self.assertEqual(self.titles(second), [])
        second.ok("backup.use", source=str(self.backup))
        second.close()
        self.live.unlink()
        third = self.bridge()
        self.assert_restored(third.ok("hello"), third)

    def test_a_bad_backup_changes_nothing(self):
        self.home.mkdir()
        current = Store(self.live)
        self.add(current, "https://example.org/current")
        current.close()
        bad = self.tmp / "bad.sqlite3"
        other = self.tmp / "other.sqlite3"
        db = sqlite3.connect(other)
        db.execute("CREATE TABLE notes(text)")
        db.commit()
        db.close()
        newer = self.tmp / "newer.sqlite3"
        newer.write_bytes(self.original)
        db = sqlite3.connect(newer)
        db.execute("PRAGMA user_version=99")
        db.close()
        torn = bytearray(self.original)
        torn[4096:] = b"\xff" * (len(torn) - 4096)
        for content in (b"", b"not a database " * 300, bytes(torn), other.read_bytes(), newer.read_bytes()):
            bad.write_bytes(content)
            bridge = self.bridge()
            bridge.ok("hello")
            self.assertEqual(bridge.error("backup.use", source=str(bad))["code"], "failed")
            bridge.close()
            self.assertEqual([p.name for p in self.home.iterdir() if "restore" in p.name or "incoming" in p.name], [])
            again = self.bridge()
            again.ok("hello")
            self.assertEqual(self.titles(again), ["https://example.org/current"])
            again.close()

    def test_a_damaged_library_without_a_backup_can_be_replaced_by_an_empty_one(self):
        self.home.mkdir()
        damage = b"This is not a database. " * 400
        self.live.write_bytes(damage)
        first = self.bridge()
        self.assertEqual(first.ok("hello")["library_error"]["code"], "library_damaged")
        first.ok("library.start_empty")
        self.assertEqual(self.live.read_bytes(), damage)
        first.close()
        second = self.bridge()
        hello = second.ok("hello")
        self.assertTrue(hello["ready"], hello)
        self.assertEqual(self.titles(second), [])
        [folder] = self.kept()
        self.assertEqual(hello["replaced_library"], str(folder))
        self.assertEqual((folder / "queue.sqlite3").read_bytes(), damage)
        self.assertEqual(self.live.stat().st_mode & 0o777, 0o600)
        # A backup found later still works.
        second.ok("backup.use", source=str(self.backup))
        second.close()
        third = self.bridge()
        self.assert_restored(third.ok("hello"), third)
        self.assertEqual(len(self.kept()), 2)

    def test_a_library_that_is_not_damaged_is_never_replaced_by_an_empty_one(self):
        self.home.mkdir()
        store = Store(self.live)
        self.add(store, "https://example.org/current")
        store.close()
        first = self.bridge()
        first.ok("hello")
        self.assertEqual(first.error("library.start_empty")["code"], "invalid")
        first.close()
        db = sqlite3.connect(self.live)
        db.execute("PRAGMA user_version=99")
        db.close()
        newer = self.bridge()
        self.assertEqual(newer.ok("hello")["library_error"]["code"], "library_newer")
        self.assertEqual(newer.error("library.start_empty")["code"], "invalid")
        self.assertEqual(maintenance.prepared(self.live), [])

    def test_an_interrupted_empty_start_is_finished_and_leaves_no_partial_file(self):
        self.home.mkdir()
        self.live.write_bytes(b"damaged " * 900)
        with patch.object(maintenance, "_sync", side_effect=OSError("disk full")), self.assertRaises(OSError):
            maintenance.prepare_library(None, self.live)
        self.assertEqual([p.name for p in self.home.iterdir()], ["queue.sqlite3"])
        maintenance.prepare_library(None, self.live)
        bridge = self.bridge()
        self.assertTrue(bridge.ok("hello")["ready"])
        self.assertEqual(len(self.kept()), 1)

    def test_an_interrupted_switch_is_finished_at_the_next_start(self):
        # Stop after every rename in turn. The next start must always end with the backup in use
        # and the complete damaged library kept in one folder.
        real = maintenance._rename_new
        for stop_after in range(4):
            with self.subTest(stop_after=stop_after):
                for item in self.home.glob("*") if self.home.exists() else ():
                    if item.is_dir():
                        for child in item.iterdir():
                            child.unlink()
                        item.rmdir()
                    else:
                        item.unlink()
                self.home.mkdir(exist_ok=True)
                parts = {"queue.sqlite3": b"damaged " * 900, "queue.sqlite3-wal": b"wal", "queue.sqlite3-shm": b"shm"}
                for name, content in parts.items():
                    (self.home / name).write_bytes(content)
                maintenance.prepare_library(self.backup, self.live)
                moves = 0

                def replace(source, target):
                    nonlocal moves
                    if moves == stop_after:
                        raise KeyboardInterrupt
                    moves += 1
                    real(source, target)

                with patch.object(maintenance, "_rename_new", replace), self.assertRaises(KeyboardInterrupt):
                    maintenance.finish_library(self.live)
                bridge = self.bridge()
                self.assert_restored(bridge.ok("hello"), bridge)
                bridge.close()
                [folder] = self.kept()
                self.assertEqual({p.name: p.read_bytes() for p in folder.iterdir()}, parts)

    def test_a_library_made_between_an_interruption_and_the_next_start_is_also_kept(self):
        self.home.mkdir()
        self.live.write_bytes(b"damaged " * 900)
        maintenance.prepare_library(self.backup, self.live)
        [ready] = maintenance.prepared(self.live)
        kept = self.home / ("Replaced Library " + ready.name.partition(".restore-")[2])
        kept.mkdir()
        os.replace(self.live, kept / "queue.sqlite3")
        self.live.write_bytes(b"made by an older build")
        maintenance.finish_library(self.live)
        self.assertEqual((kept / "queue.sqlite3").read_bytes(), b"damaged " * 900)
        self.assertEqual((kept / "queue.sqlite3-later").read_bytes(), b"made by an older build")

    def test_an_unreadable_prepared_copy_leaves_the_library_in_place(self):
        self.home.mkdir()
        current = Store(self.live)
        self.add(current, "https://example.org/current")
        current.close()
        maintenance.prepare_library(self.backup, self.live)
        [ready] = maintenance.prepared(self.live)
        ready.write_bytes(b"damaged later " * 500)
        first = self.bridge()
        hello = first.ok("hello")
        self.assertFalse(hello["ready"])
        self.assertIn("current library", hello["library_error"]["message"])
        first.close()
        second = self.bridge()
        self.assertTrue(second.ok("hello")["ready"])
        self.assertEqual(self.titles(second), ["https://example.org/current"])
        self.assertEqual(self.kept(), [])

    def test_the_library_is_not_switched_while_another_process_uses_it(self):
        self.home.mkdir()
        Store(self.live).close()
        holder = subprocess.Popen(
            [
                sys.executable,
                "-B",
                "-c",
                "import sys\nfrom videoshadows.maintenance import open_library\n"
                "lease = open_library(sys.argv[1])\nprint('ready', flush=True)\nsys.stdin.read()",
                str(self.live),
            ],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            text=True,
            env={**os.environ, "PYTHONPATH": str(ENGINE)},
        )
        self.addCleanup(holder.stdout.close)
        self.assertEqual(holder.stdout.readline().strip(), "ready")
        maintenance.prepare_library(self.backup, self.live)
        with patch.object(maintenance, "LEASE_WAIT", 0.2):
            with self.assertRaisesRegex(ValueError, "still using"):
                maintenance.open_library(self.live)
        self.assertEqual(self.kept(), [])
        holder.stdin.close()
        holder.wait(timeout=10)
        lease = maintenance.open_library(self.live)
        self.assertTrue(lease.replaced)
        lease.close()

    def test_background_queue_opens_the_restored_library(self):
        from videoshadows import background

        self.home.mkdir()
        Store(self.live).close()
        maintenance.prepare_library(self.backup, self.live)
        with patch("videoshadows.engine.run_queue") as run:
            background.run(self.live)
        self.assertEqual(run.call_count, 1)
        self.assertEqual(len(self.kept()), 1)
        store = self.store_at(self.live)
        self.assertEqual([job["id"] for job in store.rows()], [self.saved])

    def store_at(self, path):
        store = Store(path)
        self.addCleanup(store.close)
        return store

    def test_running_jobs_are_not_resumed_by_a_restore(self):
        source = Store(self.tmp / "running.sqlite3")
        job = self.add(source, status="running")
        backup = self.tmp / "running-backup.sqlite3"
        source.backup(backup)
        source.close()
        target = self.tmp / "restored.sqlite3"
        maintenance.restore_backup(backup, target)
        [row] = self.store_at(target).rows()
        self.assertEqual((row["id"], row["status"]), (job, "cancelled"))

    def test_a_failed_restore_leaves_no_partial_file(self):
        target = self.tmp / "restored.sqlite3"
        with patch.object(maintenance, "Store", side_effect=sqlite3.DatabaseError("stop")):
            with self.assertRaises(ValueError):
                maintenance.restore_backup(self.backup, target)
        self.assertFalse(target.exists())
        target.write_text("mine")
        with self.assertRaises(ValueError):
            maintenance.restore_backup(self.backup, target)
        self.assertEqual(target.read_text(), "mine")

    def failing(self, code, message):
        """A connection class whose copy step fails the way SQLite reports it. Nothing fills a real disk."""

        class Failing(sqlite3.Connection):
            def backup(self, *args, **kwargs):
                error = sqlite3.OperationalError(message)
                error.sqlite_errorcode = code
                raise error

        real = sqlite3.connect
        return patch.object(maintenance.sqlite3, "connect", lambda *a, **k: real(*a, factory=Failing, **k))

    def old_style(self):
        """A backup in write-ahead mode, as earlier versions saved them."""
        db = sqlite3.connect(self.backup)
        db.execute("PRAGMA journal_mode=WAL")
        db.close()
        self.original = self.backup.read_bytes()
        self.assertEqual(self.original[18:20], b"\x02\x02")

    def lock_folder(self, folder, mode=0o500):
        folder.chmod(mode)
        self.addCleanup(folder.chmod, 0o700)

    def test_a_backup_is_one_file_that_needs_nothing_beside_it(self):
        self.assertEqual(self.original[18:20], b"\x01\x01")
        self.assertEqual([p.name for p in self.tmp.glob("Import Backup*")], [self.backup.name])

    def test_a_backup_on_read_only_media_can_be_restored(self):
        for old in (False, True):
            with self.subTest(old_style=old):
                if old:
                    self.old_style()
                media = self.tmp / f"media-{old}"
                media.mkdir()
                backup = media / "Import Backup.sqlite3"
                backup.write_bytes(self.original)
                self.lock_folder(media)
                maintenance.restore_backup(backup, self.tmp / f"restored-{old}.sqlite3")
                [row] = self.store_at(self.tmp / f"restored-{old}.sqlite3").rows()
                self.assertEqual(row["id"], self.saved)
                self.assertEqual([p.name for p in media.iterdir()], [backup.name])

    def test_restoring_leaves_no_files_beside_an_older_backup(self):
        self.old_style()
        maintenance.restore_backup(self.backup, self.tmp / "restored.sqlite3")
        self.assertEqual([p.name for p in self.tmp.glob("Import Backup*")], [self.backup.name])
        self.assertEqual(self.backup.read_bytes(), self.original)

    def test_changes_still_in_a_log_beside_the_backup_are_not_lost(self):
        self.old_style()
        db = sqlite3.connect(self.backup)
        self.addCleanup(db.close)
        db.execute("PRAGMA wal_autocheckpoint=0")
        db.execute("UPDATE settings SET value='\"light\"' WHERE key='theme'")
        db.commit()
        maintenance.restore_backup(self.backup, self.tmp / "restored.sqlite3")
        self.assertEqual(self.store_at(self.tmp / "restored.sqlite3").setting("theme"), "light")
        media = self.tmp / "media"
        media.mkdir()
        for path in self.tmp.glob("Import Backup*[3l]"):
            (media / path.name).write_bytes(path.read_bytes())
        self.lock_folder(media)
        with self.assertRaisesRegex(ValueError, "Copy it to your Mac.*-wal"):
            maintenance.restore_backup(media / self.backup.name, self.tmp / "second.sqlite3")

    def test_a_good_backup_is_not_called_damaged(self):
        cases = (
            (sqlite3.SQLITE_FULL, "database or disk is full", "enough free space"),
            (sqlite3.SQLITE_READONLY, "attempt to write a readonly database", "can.t write"),
            (sqlite3.SQLITE_IOERR | 10 << 8, "disk I/O error", "disk reported a problem"),
        )
        for code, message, expected in cases:
            with self.subTest(message), self.failing(code, message):
                with self.assertRaisesRegex(ValueError, expected) as caught:
                    maintenance.prepare_library(self.backup, self.live)
                self.assertNotIn("damaged", str(caught.exception))
                self.assertEqual(list(self.home.iterdir()), [])
        for code, expected in ((errno.ENOSPC, "enough free space"), (errno.EROFS, "can.t write")):
            with self.subTest(code), patch.object(maintenance, "_sync", side_effect=OSError(code, os.strerror(code))):
                with self.assertRaisesRegex(ValueError, expected):
                    maintenance.prepare_library(self.backup, self.live)
                self.assertEqual(list(self.home.iterdir()), [])
        with self.failing(sqlite3.SQLITE_CORRUPT, "database disk image is malformed"):
            with self.assertRaisesRegex(ValueError, "is damaged"):
                maintenance.prepare_library(self.backup, self.live)

    def test_places_without_permission_are_named(self):
        self.lock_folder(self.backup, 0o000)
        with self.assertRaisesRegex(ValueError, "permission to read this backup"):
            maintenance.prepare_library(self.backup, self.live)
        self.backup.chmod(0o600)
        locked = self.tmp / "locked"
        locked.mkdir()
        self.lock_folder(locked)
        with self.assertRaisesRegex(ValueError, "can.t write"):
            maintenance.restore_backup(self.backup, locked / "restored.sqlite3")

    def second_backup(self):
        source = Store(self.tmp / "second" / "queue.sqlite3")
        self.add(source, "https://example.org/second")
        path = self.tmp / "Second Backup.sqlite3"
        source.backup(path)
        source.close()
        return path

    def test_the_latest_restore_wins_after_an_interruption(self):
        self.home.mkdir()
        current = Store(self.live)
        self.add(current, "https://example.org/current")
        current.close()
        second = self.second_backup()
        # The same clock second, an earlier random part, and a clock that was set back.
        for clock in ("2026-01-02 03.04.05 ", "2026-01-02 03.04.05 ", "2025-01-02 03.04.05 "):
            with patch.object(maintenance.time, "strftime", return_value=clock):
                with patch.object(maintenance.uuid, "uuid4") as unique:
                    unique.return_value.hex = "0000" if maintenance.prepared(self.live) else "ffff"
                    with patch.object(maintenance.Path, "unlink", side_effect=KeyboardInterrupt):
                        try:
                            waiting = maintenance.prepared(self.live)
                            maintenance.prepare_library(second if waiting else self.backup, self.live)
                        except KeyboardInterrupt:
                            pass
        self.assertEqual(len(maintenance.prepared(self.live)), 3)
        contents = {p.read_bytes() for p in maintenance.prepared(self.live)}
        for _ in range(3):
            bridge = self.bridge()
            self.assertTrue(bridge.ok("hello")["ready"])
            self.assertEqual(self.titles(bridge), ["https://example.org/second"])
            bridge.close()
        self.assertEqual(maintenance.prepared(self.live), [])
        [folder] = self.kept()
        # The library in use, the replaced one and both older copies all still exist.
        self.assertEqual(len(contents), 2)
        self.assertEqual(len([p for p in folder.iterdir() if ".restore-" in p.name]), 2)
        self.assertEqual(
            [j["candidate"]["url"] for j in self.store_at(folder / "queue.sqlite3").rows()],
            ["https://example.org/current"],
        )

    def test_an_older_restore_does_not_return_when_the_latest_is_unreadable(self):
        self.home.mkdir()
        current = Store(self.live)
        self.add(current, "https://example.org/current")
        current.close()
        maintenance.prepare_library(self.backup, self.live)
        with patch.object(maintenance.Path, "unlink", side_effect=KeyboardInterrupt):
            with self.assertRaises(KeyboardInterrupt):
                maintenance.prepare_library(self.second_backup(), self.live)
        maintenance.prepared(self.live)[-1].write_bytes(b"damaged later " * 500)
        first = self.bridge()
        self.assertFalse(first.ok("hello")["ready"])
        first.close()
        second = self.bridge()
        self.assertTrue(second.ok("hello")["ready"])
        self.assertEqual(self.titles(second), ["https://example.org/current"])


if __name__ == "__main__":
    unittest.main()
