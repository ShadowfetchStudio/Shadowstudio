"""Copying a VideoBot library. Every folder is temporary and the preferences tool is always replaced."""

import contextlib
import hashlib
import io
import json
import os
import plistlib
import shutil
import sqlite3
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

from videoshadows import background, bridge, cli, migration
from videoshadows.models import Candidate
from videoshadows.storage import Store, data_dir

from .support import TempCase


def snapshot(root):
    return {
        str(path.relative_to(root)): (hashlib.sha256(path.read_bytes()).hexdigest(), path.stat().st_mtime_ns)
        for path in sorted(root.rglob("*"))
        if path.is_file()
    }


class Preferences:
    """Stands in for the preferences tool."""

    def __init__(self, **domains):
        self.domains = domains
        self.calls = []

    def __call__(self, command, input=None, **_kwargs):
        self.calls.append(command)
        if command[1] == "import":
            self.domains[command[2]] = plistlib.loads(input)
            return SimpleNamespace(returncode=0, stdout=b"", stderr=b"")
        return SimpleNamespace(returncode=0, stdout=plistlib.dumps(self.domains.get(command[2], {})), stderr=b"")


class MigrationTests(TempCase):
    def setUp(self):
        super().setUp()
        self.support = self.tmp / "home/Library/Application Support"
        self.old, self.new = self.support / "VideoBot", self.support / "VideoShadows"
        self.environment(
            HOME=self.tmp / "home",
            VIDEOSHADOWS_HOME=None,
            VIDEOBOT_HOME=None,
            VIDEOSHADOWS_SKIP_MIGRATION=None,
            VIDEOSHADOWS_SKIP_PREFERENCES_MIGRATION=None,
        )
        guard = mock.patch.object(migration, "_default_runner", side_effect=AssertionError("real preferences tool"))
        guard.start()
        self.addCleanup(guard.stop)

    def library(self):
        self.old.mkdir(parents=True)
        store = Store(self.old / "queue.sqlite3")
        for index in range(3):
            store.add(Candidate(f"https://example.com/{index}.mp4", title=f"Video {index}"), self.options())
        store.set_setting("theme", "Dark")
        store.close()
        (self.old / "speech-models").mkdir()
        (self.old / "speech-models/model.bin").write_bytes(bytes(range(256)) * 16)
        (self.old / "background.log").write_text("old log\n")
        return snapshot(self.old)

    def migrate(self, running=False):
        return migration.migrate_data(self.old, self.new, legacy_running=lambda: running)

    def assertNothingLeft(self):
        self.assertEqual([path.name for path in self.support.iterdir()], ["VideoBot"])

    def test_the_copy_is_complete_private_and_leaves_the_original_alone(self):
        before = self.library()
        result = self.migrate()
        self.assertEqual((result.status, result.files, result.databases), ("migrated", len(before), ["queue.sqlite3"]))
        self.assertEqual(snapshot(self.old), before)
        self.assertEqual(self.new.stat().st_mode & 0o777, 0o700)
        self.assertEqual(json.loads((self.new / migration.MARKER).read_text())["source"], str(self.old))
        store = Store(self.new / "queue.sqlite3")
        self.addCleanup(store.close)
        self.assertEqual((len(store.rows()), store.setting("theme")), (3, "Dark"))

    def test_changes_still_in_the_journal_are_copied(self):
        live = self.tmp / "live"
        live.mkdir()
        db = sqlite3.connect(live / "queue.sqlite3")
        db.execute("PRAGMA journal_mode=WAL")
        db.execute("PRAGMA wal_autocheckpoint=0")
        db.execute("CREATE TABLE t (v TEXT)")
        db.executemany("INSERT INTO t VALUES (?)", [("row",)] * 50)
        db.commit()
        self.support.mkdir(parents=True)
        shutil.copytree(live, self.old)
        db.close()
        before = snapshot(self.old)
        self.assertEqual(self.migrate().status, "migrated")
        self.assertEqual(snapshot(self.old), before)
        with contextlib.closing(sqlite3.connect(self.new / "queue.sqlite3")) as copy:
            self.assertEqual(copy.execute("SELECT count(*) FROM t").fetchone()[0], 50)

    def test_an_existing_library_is_never_replaced(self):
        self.library()
        self.new.mkdir()
        (self.new / "queue.sqlite3").write_bytes(b"")
        self.assertEqual(self.migrate().status, "already-present")
        self.assertEqual([path.name for path in self.new.iterdir()], ["queue.sqlite3"])

    def test_nothing_is_made_without_an_old_library_or_while_it_is_in_use(self):
        self.assertEqual(self.migrate().status, "not-needed")
        self.library()
        blocked = self.migrate(running=True)
        self.assertEqual((blocked.status, blocked.ok), ("blocked", False))
        self.assertNothingLeft()

    def test_a_damaged_library_is_not_copied(self):
        self.library()
        path = self.old / "queue.sqlite3"
        data = bytearray(path.read_bytes())
        data[4096:8192] = b"\xff" * 4096
        path.write_bytes(data)
        before = snapshot(self.old)
        self.assertEqual(self.migrate().status, "failed")
        self.assertEqual(snapshot(self.old), before)
        self.assertNothingLeft()

    def test_a_library_that_changes_during_the_copy_is_not_used(self):
        self.library()
        copytree = shutil.copytree

        def copy_then_write(source, target, *args, **kwargs):
            result = copytree(source, target, *args, **kwargs)
            (self.old / "background.log").write_text("a new line\n")
            return result

        with mock.patch.object(migration.shutil, "copytree", copy_then_write):
            result = self.migrate()
        self.assertEqual(result.status, "failed")
        self.assertIn("changed while it was being copied", result.message)
        self.assertNothingLeft()

    def test_first_launch_also_copies_preferences_once(self):
        self.library()
        saved = {"Panel": "{880, 448}", "Blob": b"\x00\x01"}
        preferences = Preferences(**{migration.LEGACY_DOMAIN: saved})
        first = migration.migrate_on_launch(runner=preferences, legacy_running=lambda: False)
        self.assertEqual((first.status, first.preferences), ("migrated", "migrated"))
        self.assertEqual(preferences.domains[migration.NEW_DOMAIN], saved)
        self.assertEqual(data_dir(), self.new)
        preferences.calls.clear()
        second = migration.migrate_on_launch(runner=preferences, legacy_running=lambda: False)
        self.assertEqual((second.status, preferences.calls), ("already-present", []))

    def test_existing_preferences_are_kept(self):
        preferences = Preferences(**{migration.LEGACY_DOMAIN: {"a": 1}, migration.NEW_DOMAIN: {"a": 2}})
        self.assertEqual(migration.migrate_preferences(runner=preferences), "already-present")
        self.assertEqual(preferences.domains[migration.NEW_DOMAIN], {"a": 2})

    def test_a_chosen_folder_or_the_skip_switch_turns_the_copy_off(self):
        self.library()
        launch = {"runner": Preferences(), "legacy_running": lambda: False}
        for name in ("VIDEOBOT_HOME", "VIDEOSHADOWS_HOME"):
            self.environment(**{name: self.tmp / name})
            self.assertEqual(data_dir(), self.tmp / name)
            self.assertEqual(migration.migrate_on_launch(**launch).status, "explicit-home")
        self.environment(VIDEOBOT_HOME=None, VIDEOSHADOWS_HOME=None, VIDEOSHADOWS_SKIP_MIGRATION="1")
        self.assertEqual(migration.migrate_on_launch(**launch).status, "skipped")
        self.assertNothingLeft()

    def test_commands_do_not_start_an_empty_library_while_videobot_is_open(self):
        self.library()
        errors = io.StringIO()
        with (
            mock.patch.object(migration, "legacy_app_running", return_value=True),
            contextlib.redirect_stderr(errors),
        ):
            self.assertEqual(cli.main(["list"]), 2)
        self.assertIn("Quit VideoBot", errors.getvalue())
        self.assertNothingLeft()


class BackgroundTests(TempCase):
    def test_the_old_background_task_is_turned_off_and_its_file_kept(self):
        self.environment(VIDEOSHADOWS_LAUNCH_JOBS="1")
        plist = background.legacy_agent_path(self.tmp)
        plist.parent.mkdir(parents=True)
        plist.write_bytes(plistlib.dumps({"Label": background.LEGACY_LABEL}))
        calls = []

        def launchctl(command, **_kwargs):
            calls.append(command[1])
            return SimpleNamespace(returncode=113 if "bootout" in calls else 0, stdout="", stderr="")

        self.assertTrue(background.legacy_agent_active(home=self.tmp, runner=launchctl))
        with contextlib.suppress(ValueError):
            background.disable_legacy_agent(runner=launchctl)
        self.assertIn("bootout", calls)
        self.assertFalse(background.legacy_agent_active(home=self.tmp, runner=launchctl))
        self.assertTrue(plist.exists())

    def test_two_background_tasks_never_run_together(self):
        self.environment(HOME=self.tmp, VIDEOSHADOWS_LAUNCH_JOBS="1")
        app = "/Applications/Shadow Studio.app/Contents/MacOS/engine"
        with (
            mock.patch.object(sys, "frozen", True, create=True),
            mock.patch.object(sys, "executable", app),
            mock.patch.object(background, "legacy_agent_active", return_value=True),
            mock.patch.object(background.subprocess, "run", side_effect=AssertionError("launchctl")),
            self.assertRaisesRegex(ValueError, "VideoBot’s|VideoBot's"),
        ):
            background.install(self.tmp / "queue.sqlite3")
        self.assertFalse((self.tmp / "Library/LaunchAgents").exists())

    def launch_jobs(self, shipped):
        """A home with both launch jobs installed. Every launchctl call is answered and recorded here."""
        self.environment(HOME=self.tmp, VIDEOSHADOWS_LAUNCH_JOBS="1" if shipped else None)
        jobs = [background.legacy_agent_path(self.tmp), self.tmp / f"Library/LaunchAgents/{background.LABEL}.plist"]
        jobs[0].parent.mkdir(parents=True)
        for job in jobs:
            job.write_bytes(b"job")
        calls, stopped = [], set()

        def launchctl(command, **_kwargs):
            calls.append(command[1:])
            name = command[-1].rpartition("/")[2].removesuffix(".plist")
            if command[1] == "bootout":
                stopped.add(name)
            return SimpleNamespace(returncode=113 if command[1] == "print" and name in stopped else 0, stdout="", stderr="")

        for name, stand_in in (
            ("subprocess", SimpleNamespace(run=launchctl, CalledProcessError=background.subprocess.CalledProcessError)),
            ("_launchctl", lambda *arguments, runner=None: launchctl(["launchctl", *arguments])),
        ):
            patcher = mock.patch.object(background, name, stand_in)
            patcher.start()
            self.addCleanup(patcher.stop)
        return jobs, calls

    def test_a_test_copy_never_manages_the_launch_jobs(self):
        """SS-110. They belong to the person's account, so a copy built for tests would stop the installed app's."""
        (legacy, job), calls = self.launch_jobs(shipped=False)
        status = bridge.m_background_status(None, {})
        library = SimpleNamespace(require_store=lambda: SimpleNamespace(path=self.tmp / "queue.sqlite3"))
        app = "/Applications/Shadow Studio.app/Contents/MacOS/engine"
        with mock.patch.object(sys, "frozen", True, create=True), mock.patch.object(sys, "executable", app):
            for request in (
                lambda: bridge.m_background_set(library, {"enabled": False}),
                lambda: bridge.m_background_set(library, {"enabled": True}),
                lambda: bridge.m_background_disable_legacy(library, {}),
            ):
                with self.assertRaisesRegex(ValueError, "test copy"):
                    request()
        self.assertEqual(calls, [])
        self.assertEqual([legacy.read_bytes(), job.read_bytes()], [b"job", b"job"])
        self.assertEqual((status["available"], status["enabled"], status["legacy_active"]), (False, False, False))

    def test_the_shipped_app_can_turn_its_launch_jobs_off_from_any_folder(self):
        """Someone may turn the queue on and then move the app out of Applications."""
        (legacy, job), calls = self.launch_jobs(shipped=True)
        library = SimpleNamespace(require_store=lambda: SimpleNamespace(path=self.tmp / "queue.sqlite3"))
        app = "/Users/someone/Desktop/Shadow Studio.app/Contents/MacOS/engine"
        with mock.patch.object(sys, "frozen", True, create=True), mock.patch.object(sys, "executable", app):
            status = bridge.m_background_status(None, {})
            self.assertEqual((status["available"], status["enabled"], status["legacy_active"]), (True, True, True))
            self.assertFalse(bridge.m_background_disable_legacy(library, {})["legacy_active"])
            self.assertFalse(bridge.m_background_set(library, {"enabled": False})["enabled"])
            with self.assertRaisesRegex(ValueError, "Applications"):
                bridge.m_background_set(library, {"enabled": True})
        self.assertIn(["bootout", f"gui/{os.getuid()}", str(job)], calls)
        self.assertFalse(job.exists())
        self.assertTrue(legacy.exists())

    def test_the_background_task_carries_no_sign_in_details(self):
        config = background.agent_config("/Applications/Engine", "/tmp/queue with spaces.sqlite3", self.tmp)
        self.assertEqual(config["ProgramArguments"][2], "/tmp/queue with spaces.sqlite3")
        self.assertNotIn("cookie", json.dumps(config))


if __name__ == "__main__":
    unittest.main()
