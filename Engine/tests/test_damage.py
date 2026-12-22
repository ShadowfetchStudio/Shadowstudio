"""SRE-S7: a library whose pages are damaged can open. Whatever meets the damage says so, and nobody sees SQLite's words."""

import contextlib
import io
import json
import os
import sqlite3
import time
import unittest
from unittest.mock import patch

from videoshadows import bridge as engine_bridge
from videoshadows import cli
from videoshadows.storage import Store

from .support import Bridge, TempCase

RAW = ("malformed", "sqlite", "database", "errno", "injected", ".partial", "constraint")
CHOICES = ("damaged", "Restore a backup", "empty library")


def failure(code, kind=sqlite3.OperationalError):
    error = kind("injected")
    error.sqlite_errorcode = code
    return error


class DamageCase(TempCase):
    def setUp(self):
        super().setUp()
        self.new_home("home")

    def new_home(self, name):
        self.home = self.tmp / name
        self.home.mkdir()
        self.live = self.home / "queue.sqlite3"

    def library(self, *parts, transcripts=8, jobs=20, removed=5):
        """A library with some of its pages overwritten, each part a place between the start and end of the file."""
        store = Store(self.live)
        ids = [self.add(store, f"https://example.org/{n}", "completed") for n in range(jobs)]
        for job in ids[:transcripts]:
            with store.db:
                store.db.execute("INSERT INTO transcripts VALUES(?,?,?,?,?,1)", (job, "{}", "", "tiny", "en"))
                store.db.executemany(
                    "INSERT INTO transcript_segments VALUES(?,?,?,?,?)",
                    [(job, n, n, n + 1, f"harbor line {n} " + "x" * 80) for n in range(200)],
                )
        store.remove(ids[:removed])
        store.close()
        data = bytearray(self.live.read_bytes())
        for part in parts:
            at = int(len(data) * part) // 4096 * 4096
            data[at : at + 40960] = b"\xff" * 40960
        self.live.write_bytes(data)
        return bytes(data)

    def bridge(self, ready=True):
        bridge = Bridge(self, home=self.home)
        self.assertEqual(bridge.ok("hello")["ready"], ready)
        return bridge

    def assertPlain(self, message):
        for word in RAW:
            self.assertNotIn(word, message.lower().replace("queue.sqlite3", ""), message)

    def assertDamaged(self, bridge, error):
        self.assertEqual(error["code"], "library_damaged", error)
        self.assertPlain(error["message"])
        for words in CHOICES:
            self.assertIn(words, error["message"])
        # From here the library is closed in the same way as one that could not be opened.
        self.assertEqual(bridge.error("jobs.list")["code"], "library_damaged")
        hello = bridge.ok("hello")
        self.assertEqual((hello["ready"], hello["library_error"]["code"]), (False, "library_damaged"))
        problems = [event["data"] for event in bridge.events if event.get("event") == "library.problem"]
        self.assertEqual(problems, [hello["library_error"]])


class DamagedLibraryTests(DamageCase):
    def test_backup_names_the_damage_and_leaves_no_file(self):
        for part in (0.25, 0.5, 0.75):
            with self.subTest(part):
                self.new_home(f"backup {part}")
                damaged = self.library(part)
                bridge = self.bridge()
                target = self.tmp / "Backup.sqlite3"
                self.assertDamaged(bridge, bridge.error("backup.create", path=str(target)))
                bridge.close()
                self.assertEqual([path.name for path in self.tmp.iterdir() if path.is_file()], [])
                self.assertEqual(self.live.read_bytes(), damaged)

    def test_erase_names_the_damage(self):
        for part in (0.25, 0.5, 0.75):
            with self.subTest(part):
                self.new_home(f"erase {part}")
                self.library(part)
                bridge = self.bridge()
                self.assertDamaged(bridge, bridge.error("jobs.erase"))
                bridge.close()

    def test_the_damaged_library_can_be_replaced_and_is_kept(self):
        damaged = self.library(0.5)
        bridge = self.bridge()
        self.assertIn("damaged library", bridge.error("library.start_empty")["message"])
        bridge.error("backup.create", path=str(self.tmp / "Backup.sqlite3"))
        bridge.ok("library.start_empty")
        bridge.close()
        bridge = self.bridge()
        self.assertEqual(bridge.ok("jobs.list")["jobs"], [])
        [kept] = self.home.glob("Replaced Library */queue.sqlite3")
        self.assertEqual(kept.read_bytes(), damaged)

    def test_the_command_line_uses_the_same_words(self):
        self.library(0.5)
        said = io.StringIO()
        with contextlib.redirect_stderr(said), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(cli.main(["--db", str(self.live), "backup", str(self.tmp / "Backup.sqlite3")]), 1)
        self.assertPlain(said.getvalue())
        self.assertIn("damaged", said.getvalue())

    def test_an_intact_library_is_not_called_damaged(self):
        self.library()
        broken = self.tmp / "broken.sqlite3"
        broken.write_bytes(b"not a backup" * 900)
        bridge = self.bridge()
        for method in ("backup.use", "backup.restore"):
            error = bridge.error(method, source=str(broken), target=str(self.tmp / "new.sqlite3"))
            self.assertNotEqual(error["code"], "library_damaged")
            self.assertPlain(error["message"])
        self.assertTrue(bridge.ok("hello")["ready"])
        self.assertEqual(len(bridge.ok("jobs.list")["jobs"]), 15)


class PlainWordsTests(DamageCase):
    """Errors put into the engine, as SQLite and the disk report them."""

    def setUp(self):
        super().setUp()
        self.library()
        self.out = io.StringIO()
        self.engine = engine_bridge.Bridge(out=self.out, db=self.live)
        self.addCleanup(self.engine.shutdown)
        self.assertTrue(self.engine.hello({})["ready"])

    def ask(self, method, **params):
        self.engine.handle_line(json.dumps({"v": 1, "id": "r1", "method": method, "params": params}))
        return next(m for line in self.out.getvalue().splitlines()[::-1] if (m := json.loads(line)).get("id") == "r1")

    def test_a_busy_or_full_disk_is_not_damage(self):
        for code, words in {
            sqlite3.SQLITE_FULL: "disk is full",
            sqlite3.SQLITE_BUSY: "in use",
            sqlite3.SQLITE_IOERR | 10 << 8: "disk reported a problem",
            sqlite3.SQLITE_READONLY: "can’t write",
            sqlite3.SQLITE_ERROR: "try again",
        }.items():
            for method, name in (("jobs.retry", "retry"), ("transcripts.search", "search_transcripts")):
                with self.subTest(code=code, method=method), patch.object(Store, name, side_effect=failure(code)):
                    error = self.ask(method, ids=["a"], query="harbor")["error"]
                    self.assertPlain(error["message"])
                    self.assertIn(words, error["message"].lower())
                self.assertTrue(self.ask("jobs.list")["ok"])

    def test_damage_in_a_search_is_named(self):
        damage = failure(sqlite3.SQLITE_CORRUPT | 1 << 8, sqlite3.DatabaseError)
        with patch.object(Store, "search_transcripts", side_effect=damage):
            error = self.ask("transcripts.search", query="harbor")["error"]
        self.assertEqual(error["code"], "library_damaged")

    def test_a_worker_that_meets_damage_closes_the_library(self):
        damage = failure(sqlite3.SQLITE_CORRUPT, sqlite3.DatabaseError)
        events = self.tmp / "events.jsonl"
        said = io.StringIO()
        with patch.object(cli, "run_queue", side_effect=damage), contextlib.redirect_stdout(said):
            self.assertEqual(cli.task({"action": "run", "db": str(self.live), "event_path": str(events)}), 1)
        [event] = [json.loads(line) for line in said.getvalue().splitlines()]
        self.assertEqual((event["type"], event["code"]), ("error", "library_damaged"))
        self.assertPlain(event["message"])

        def worker(request, on_event, **options):
            on_event(event)
            return 1

        with patch.object(engine_bridge, "run_task_subprocess", worker):
            task = self.engine.start_task("run", {"action": "run", "db": str(self.live)})["task"]
            end = time.monotonic() + 10
            while task in self.engine.tasks and time.monotonic() < end:
                time.sleep(0.02)
        self.assertEqual(self.ask("jobs.list")["error"]["code"], "library_damaged")

    def test_damage_is_noticed_without_an_action(self):
        self.engine.shutdown()
        self.out.truncate(0)
        self.engine = engine_bridge.Bridge(out=self.out, db=self.live)
        damage = failure(sqlite3.SQLITE_CORRUPT, sqlite3.DatabaseError)
        with patch.object(Store, "jobs_fingerprint", side_effect=[(1, 1), damage]):
            self.assertTrue(self.engine.hello({})["ready"])
            self.engine.watcher.join(10)
        self.assertEqual(self.ask("jobs.list")["error"]["code"], "library_damaged")
        self.assertIn('"event":"library.problem"', self.out.getvalue())
        self.assertPlain(self.out.getvalue())

    def test_a_library_that_cannot_be_opened_is_explained(self):
        for exc in (
            failure(sqlite3.SQLITE_CANTOPEN),
            failure(sqlite3.SQLITE_BUSY),
            PermissionError(13, "injected", "/x"),
        ):
            problem = engine_bridge._library_error(exc)
            self.assertEqual(problem["code"], "library_unavailable")
            self.assertPlain(problem["message"])

    @unittest.skipIf(os.geteuid() == 0, "Needs a folder this user cannot write to")
    def test_a_backup_that_cannot_be_written_says_why(self):
        locked = self.tmp / "locked"
        locked.mkdir(mode=0o500)
        self.addCleanup(locked.chmod, 0o700)
        for folder, words in ((locked, "can’t write"), (self.tmp / "gone", "no longer exists")):
            error = self.ask("backup.create", path=str(folder / "Backup.sqlite3"))["error"]
            self.assertPlain(error["message"])
            self.assertIn(words, error["message"])
        self.assertEqual(list(locked.iterdir()), [])
        self.assertTrue(self.ask("jobs.list")["ok"])


if __name__ == "__main__":
    unittest.main()
