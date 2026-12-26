"""CPO-S9: a paused queue starts nothing, in the app, after a relaunch or in the background, until it is resumed."""

import contextlib
import io
import sqlite3
import threading
import time
from dataclasses import asdict
from unittest import mock

from tests.support import Bridge, Site, TempCase, silent
from videoshadows import background, cli, discovery, engine
from videoshadows.models import Candidate
from videoshadows.runtime import Cancellation, Cancelled


def settle(condition, seconds=20):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if condition():
            return True
        time.sleep(0.05)
    return False


class QueueCase(TempCase):
    def setUp(self):
        super().setUp()
        self.db = self.store()

    def queue(self, *names, site="https://example.org"):
        return [
            self.db.add(Candidate(f"{site}/{name}.mp4", title=name, direct=True), self.options())[0] for name in names
        ]

    def states(self):
        return {row["candidate"]["title"]: row["status"] for row in self.db.rows()}


class PausedQueue(QueueCase):
    def setUp(self):
        super().setUp()
        self.started, self.during = [], lambda cancel: None
        case = self

        class Downloader:
            def __init__(self, options, cancel, event):
                self.cancel = cancel

            def download(self, job_id, candidate, revision=None):
                case.started.append(candidate.title)
                case.during(self.cancel)
                return str(case.tmp)

        # The five seconds between two downloads only check for a stop here.
        for target, name, value in (
            (engine, "Downloader", Downloader),
            (Cancellation, "wait", lambda cancel, seconds: cancel.check()),
        ):
            patcher = mock.patch.object(target, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def run_queue(self, ids=None, cancel=None):
        return engine.run_queue(self.db.path, cancel or Cancellation(), silent, ids=ids)

    def pause(self):
        self.db.set_setting("queue_paused", True)

    def test_a_rejected_resume_keeps_the_queue_paused(self):
        from videoshadows import bridge

        app = bridge.Bridge(io.StringIO(), self.db.path)
        app.store = self.db
        for code in ("invalid", "busy"):
            with self.subTest(code=code), mock.patch.object(threading.Thread, "start") as start:
                self.pause()
                params = {"resume": True}
                if code == "invalid":
                    params["auth"] = {"cookie_browser": "not-a-browser"}
                else:
                    app.tasks["existing"] = mock.Mock(kind="quick_download")
                with self.assertRaises(bridge.BridgeError) as error:
                    bridge.m_queue_run(app, params)
                self.assertEqual(error.exception.code, code)
                start.assert_not_called()
                self.assertTrue(self.db.paused())

    def test_failure_to_start_a_worker_does_not_publish_a_resume(self):
        from videoshadows import bridge

        app = bridge.Bridge(io.StringIO(), self.db.path)
        app.store = self.db
        self.pause()
        with mock.patch.object(threading.Thread, "start", side_effect=RuntimeError("start failed")):
            with self.assertRaisesRegex(RuntimeError, "start failed"):
                bridge.m_queue_run(app, {"resume": True})
        self.assertTrue(self.db.paused())
        self.assertFalse(app.tasks)
        self.assertFalse(app.out.getvalue())

    def test_a_resume_that_cannot_be_saved_never_starts_the_download(self):
        from videoshadows import bridge

        app = bridge.Bridge(io.StringIO(), self.db.path)
        app.store = self.db
        self.pause()
        with mock.patch.object(bridge, "run_task_subprocess") as run:
            with mock.patch.object(self.db, "set_setting", side_effect=sqlite3.OperationalError("disk full")):
                with self.assertRaisesRegex(sqlite3.OperationalError, "disk full"):
                    bridge.m_queue_run(app, {"resume": True})
            for thread in threading.enumerate():
                if thread.name.startswith("task-"):
                    thread.join(2)
                    self.assertFalse(thread.is_alive())
            run.assert_not_called()
        self.assertTrue(self.db.paused())
        self.assertFalse(app.tasks)
        self.assertFalse(app.out.getvalue())

    def test_the_background_queue_starts_nothing_while_paused(self):
        _, past, later = self.queue("plain", "past", "later")
        self.db.organize([past], not_before=time.time() - 60)
        self.db.organize([later], not_before=time.time() + 86400)
        watch = {"url": "https://example.org/feed", "minutes": 360, "options": asdict(self.options())}
        self.db.set_setting("watched_sources", [watch])
        self.pause()
        found = [Candidate("https://example.org/new.mp4", title="new", direct=True)]
        with mock.patch.object(discovery.Discovery, "inspect", return_value=found) as inspect:
            background.run(self.db.path)
            self.assertEqual(self.started, [])
            self.assertEqual(inspect.call_count, 1, "a paused queue still collects from watched sources")
            self.assertEqual(self.states(), dict.fromkeys(("plain", "past", "later", "new"), "queued"))
            self.db.set_setting("queue_paused", False)
            background.run(self.db.path)
        self.assertEqual(sorted(self.started), ["new", "past", "plain"])
        self.assertEqual(self.states()["later"], "queued")

    def test_a_background_download_stops_and_waits_when_the_app_pauses(self):
        self.queue("one", "two")

        def during(cancel):
            self.pause()
            settle(cancel.cancelled)
            cancel.check()

        self.during = during
        begun = time.monotonic()
        background.run(self.db.path)
        self.assertLess(time.monotonic() - begun, 10)
        self.assertEqual(self.started, ["one"])
        self.assertEqual(self.states(), {"one": "queued", "two": "queued"})

    def test_resuming_while_a_background_download_still_stops_keeps_it_waiting(self):
        for ending in (Cancelled("stopped"), OSError("closed while stopping")):
            with self.subTest(ending=ending):
                self.queue("one", "two")
                self.started.clear()

                def during(cancel):
                    self.pause()
                    self.assertTrue(settle(cancel.cancelled))
                    self.db.set_setting("queue_paused", False)
                    raise ending

                self.during = during
                background.run(self.db.path)
                self.assertEqual(self.started, ["one"])
                self.assertEqual(self.states(), {"one": "queued", "two": "queued"})
                self.assertEqual([row["error"] for row in self.db.rows()], ["", ""])

    def test_pausing_as_a_download_finishes_starts_no_other(self):
        self.queue("one", "two")
        self.during = lambda cancel: self.pause()
        self.run_queue()
        self.assertEqual(self.started, ["one"])
        self.assertEqual(self.states(), {"one": "completed", "two": "queued"})

    def test_a_pause_keeps_the_stopped_item_waiting(self):
        self.queue("one", "two")

        def during(cancel):
            self.pause()
            raise Cancelled("stopped")

        self.during = during
        self.run_queue()
        self.assertEqual(self.states(), {"one": "queued", "two": "queued"})
        self.assertEqual([row["error"] for row in self.db.rows()], ["", ""])
        self.db.set_setting("queue_paused", False)
        self.during = lambda cancel: None
        self.run_queue()
        self.assertEqual(self.started, ["one", "one", "two"])

    def test_a_stop_without_a_pause_is_still_a_stop(self):
        self.queue("one")

        def during(cancel):
            raise Cancelled("stopped")

        self.during = during
        self.run_queue()
        self.assertEqual(self.states(), {"one": "cancelled"})

    def test_chosen_items_download_and_the_rest_stay_paused(self):
        one, _, three = self.queue("one", "two", "three")
        self.pause()
        self.run_queue(ids=[one, three])
        self.assertEqual(self.started, ["one", "three"])
        self.assertEqual(self.states()["two"], "queued")
        self.assertTrue(self.db.setting("queue_paused"))

    def mark(self, job_id, status):
        with self.db.db:
            self.db.db.execute("UPDATE jobs SET status=?,error='earlier' WHERE id=?", (status, job_id))

    def test_chosen_items_start_whatever_kept_them_from_starting(self):
        names = ("scheduled", "failed", "cancelled", "done", "removed", "other failed", "other later")
        ids = dict(zip(names, self.queue(*names)))
        later = time.time() + 86400
        self.db.organize([ids["scheduled"], ids["other later"]], not_before=later)
        for name, status in (("failed", "failed"), ("cancelled", "cancelled"), ("done", "completed")):
            self.mark(ids[name], status)
        self.mark(ids["other failed"], "failed")
        self.mark(ids["removed"], "failed")
        self.db.remove([ids["removed"]])
        self.assertEqual(self.run_queue(ids=[ids[name] for name in names[:5]]), "completed")
        self.assertEqual(self.started, ["scheduled", "failed", "cancelled"])
        rows = {row["candidate"]["title"]: row for row in self.db.rows(include_removed=True)}
        for name in ("scheduled", "failed", "cancelled"):
            self.assertEqual((rows[name]["status"], rows[name]["error"]), ("completed", ""))
        for name in ("removed", "other failed"):
            self.assertEqual((rows[name]["status"], rows[name]["error"]), ("failed", "earlier"))
        self.assertEqual((rows["other later"]["status"], rows["other later"]["not_before"]), ("queued", later))

    def test_a_chosen_item_that_fails_again_is_tried_once(self):
        one, two = self.queue("one", "two")
        self.mark(one, "failed")

        def during(cancel):
            if self.started[-1] == "one":
                raise ValueError("no such file")

        self.during = during
        self.assertEqual(self.run_queue(ids=[one, two, one]), "partial")
        self.assertEqual(self.started, ["one", "two"])
        self.assertEqual(self.states(), {"one": "failed", "two": "completed"})

    def test_a_chosen_item_that_is_downloading_already_is_not_started_again(self):
        [one] = self.queue("one")
        self.db.claim("another runner")
        self.run_queue(ids=[one])
        self.assertEqual(self.started, [])
        self.assertEqual(self.states(), {"one": "running"})

    def test_stopping_leaves_the_chosen_items_that_did_not_start_as_they_were(self):
        one, two = self.queue("one", "two")
        later = time.time() + 86400
        self.db.organize([one, two], not_before=later)

        def during(cancel):
            self.pause()
            raise Cancelled("stopped")

        self.during = during
        self.run_queue(ids=[one, two])
        self.assertEqual(self.started, ["one"])
        # The one that had started goes on when the queue is resumed, not at its old time.
        self.assertEqual([(r["status"], r["not_before"]) for r in self.db.rows()], [("queued", 0), ("queued", later)])

    def test_what_the_person_does_after_choosing_an_item_wins(self):
        names = ("first", "scheduled since", "cancelled since", "new time", "failed before")
        ids = dict(zip(names, self.queue(*names)))
        later = time.time() + 86400
        self.db.organize([ids["new time"]], not_before=later)
        self.mark(ids["failed before"], "failed")

        def during(cancel):
            if self.started == ["first"]:
                self.db.organize([ids["scheduled since"]], not_before=later)
                self.db.organize([ids["new time"]], not_before=later + 60)
                self.mark(ids["cancelled since"], "cancelled")

        self.during = during
        self.run_queue(ids=list(ids.values()))
        self.assertEqual(self.started, ["first", "failed before"])
        rows = {row["candidate"]["title"]: (row["status"], row["not_before"]) for row in self.db.rows()}
        self.assertEqual(rows["scheduled since"], ("queued", later))
        self.assertEqual(rows["new time"], ("queued", later + 60))
        self.assertEqual(rows["cancelled since"][0], "cancelled")

    def test_without_a_choice_only_waiting_items_start(self):
        ids = self.queue("plain", "scheduled", "failed", "cancelled")
        self.db.organize([ids[1]], not_before=time.time() + 86400)
        self.mark(ids[2], "failed")
        self.mark(ids[3], "cancelled")
        self.run_queue()
        self.assertEqual(self.started, ["plain"])

    def test_a_download_that_died_while_paused_waits_again(self):
        [one] = self.queue("one")
        self.db.claim("gone")
        self.pause()
        with self.db.db:
            self.db.db.execute("UPDATE jobs SET pid=0")
        self.db.recover()
        self.assertEqual(self.states(), {"one": "queued"})

    def test_the_command_line_says_the_queue_is_paused(self):
        one, _ = self.queue("one", "two")
        self.pause()
        said = io.StringIO()
        with contextlib.redirect_stderr(said), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(cli.main(["--db", str(self.db.path), "run"]), 1)
            self.assertEqual(self.started, [])
            self.assertEqual(cli.main(["--db", str(self.db.path), "run", "--ids", one]), 0)
        self.assertIn("paused", said.getvalue())
        self.assertEqual(self.started, ["one"])


class PausedBridge(QueueCase):
    """The same through the real engine process, with a server on this Mac that never finishes a file."""

    def setUp(self):
        super().setUp()
        release = threading.Event()
        self.addCleanup(release.set)

        def slow(request):
            request.send_response(200)
            request.send_header("Content-Type", "video/mp4")
            request.send_header("Content-Length", "1000000")
            request.end_headers()
            if request.command == "GET":
                with contextlib.suppress(OSError):
                    while not release.wait(0.1):
                        request.wfile.write(b"\0" * 64)
            raise ConnectionResetError

        names = ("one", "two", "three")
        self.site = Site(self, {f"/{name}.mp4": slow for name in names})
        self.site.server.handle_error = silent
        self.queue(*names, site=self.site.url("").rstrip("/"))

    def bridge(self):
        bridge = Bridge(self, "--db", self.db.path, home=self.tmp / "home")
        self.assertTrue(bridge.ok("hello")["ready"])
        return bridge

    def running(self):
        return [title for title, status in self.states().items() if status == "running"]

    def test_pause_holds_through_a_relaunch_and_resume_goes_on(self):
        bridge = self.bridge()
        self.assertTrue(bridge.ok("queue.run")["task"])
        self.assertTrue(settle(lambda: self.running() == ["one"]))
        bridge.ok("queue.pause")
        self.assertTrue(settle(lambda: not bridge.ok("tasks.list")["tasks"]))
        waiting = dict.fromkeys(("one", "two", "three"), "queued")
        self.assertEqual(self.states(), waiting)
        self.assertNotIn("task", bridge.ok("queue.run"), "an automatic start does nothing")
        bridge.close()

        bridge = self.bridge()
        self.assertTrue(bridge.ok("settings.get", keys=["queue_paused"])["values"]["queue_paused"])
        self.assertNotIn("task", bridge.ok("queue.run"))
        self.assertEqual(self.states(), waiting)
        self.assertTrue(bridge.ok("queue.run", resume=True)["task"])
        self.assertTrue(settle(lambda: self.running() == ["one"]))
        self.assertFalse(bridge.ok("settings.get", keys=["queue_paused"])["values"]["queue_paused"])
        bridge.close()

    def test_pause_stops_the_download_even_when_it_cannot_be_saved(self):
        bridge = self.bridge()
        bridge.ok("queue.run")
        self.assertTrue(settle(lambda: self.running() == ["one"]))
        with contextlib.closing(sqlite3.connect(self.db.path)) as db, db:
            db.execute(
                "CREATE TRIGGER stop BEFORE INSERT ON settings WHEN NEW.key='queue_paused' "
                "BEGIN SELECT RAISE(ABORT, 'no'); END"
            )
        bridge.error("queue.pause")
        self.assertTrue(settle(lambda: not bridge.ok("tasks.list")["tasks"]))
        bridge.close()


if __name__ == "__main__":
    import unittest

    unittest.main()
