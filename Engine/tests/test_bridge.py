"""The engine process and the messages it exchanges with the app."""

import hashlib
import json
import os
import signal
import subprocess
import sys
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

import psutil

from videoshadows import bridge as bridge_module
from videoshadows import library, runtime
from videoshadows.models import Candidate
from videoshadows.runtime import Cancellation

from .support import ENGINE, Bridge, Site, TempCase, needs_browser, needs_ffmpeg, page, video


class InProcess:
    """The same request handler without a process, for tests that must replace part of it."""

    def __init__(self, case, db):
        self.lines, self.count = [], 0
        self.bridge = bridge_module.Bridge(self, db=db)
        case.addCleanup(self.bridge.shutdown)

    def write(self, text):
        self.lines += [json.loads(line) for line in text.splitlines()]

    def flush(self):
        pass

    def send(self, method, **params):
        self.count += 1
        request = {"v": 1, "id": f"r{self.count}", "method": method, "params": params}
        self.bridge.handle_line(json.dumps(request))
        return next(m for m in self.lines if m.get("id") == request["id"])

    def ok(self, method, **params):
        reply = self.send(method, **params)
        assert reply["ok"], reply
        return reply["result"]


def settle(condition, timeout=30):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if condition():
            return True
        time.sleep(0.05)
    return False


def insert(store, rows):
    """Queued rows exactly as given: (id, candidate text, options text)."""
    with store.db:
        store.db.executemany(
            "INSERT INTO jobs(id,identity,candidate,options,status,created,updated) VALUES (?,?,?,?,'queued',?,?)",
            [(job, job, candidate, options, i, i) for i, (job, candidate, options) in enumerate(rows)],
        )


class RequestTests(TempCase):
    def setUp(self):
        super().setUp()
        self.bridge = Bridge(self, "--db", self.tmp / "queue.sqlite3")

    def test_every_request_is_checked(self):
        self.assertEqual(self.bridge.error("jobs.list")["code"], "not_ready")
        hello = self.bridge.ok("hello")
        self.assertEqual((hello["protocol"], hello["ready"]), (1, True))
        self.assertEqual(hello["database"], str(self.tmp / "queue.sqlite3"))
        self.assertEqual(self.bridge.error("no.such")["code"], "unknown_method")
        for method, params in (
            ("jobs.retry", {"ids": "abc"}),
            ("jobs.retry", {"ids": ["../etc"]}),
            ("jobs.organize", {"ids": ["a"], "priority": True}),
            ("library.export", {"path": "relative.json"}),
            ("settings.set", {"key": "evil", "value": 1}),
            ("settings.set", {"key": "options", "value": {"quality": "999"}}),
            ("inspect", {"urls": ["file:///etc/passwd"]}),
            ("jobs.add", {"refs": ["nope"], "options": {}}),
            ("watches.add", {"url": "https://example.com/x", "minutes": 1, "options": {}}),
        ):
            with self.subTest(method, **params):
                self.assertEqual(self.bridge.error(method, **params)["code"], "invalid")

    def test_unreadable_lines_do_not_stop_the_engine(self):
        for line in ("not json", '{"id": "x y z"}', '{"v": 2, "id": "old", "method": "ping"}'):
            self.bridge.process.stdin.write(line + "\n")
        self.assertTrue(self.bridge.ok("hello")["ready"])
        errors = [m["error"]["code"] for m in self.bridge.events if "error" in m]
        self.assertEqual(errors, ["invalid", "invalid", "protocol"])

    def test_saved_addresses_lose_their_credentials(self):
        store = self.store()
        job = self.add(store, "https://example.com/v.mp4?token=demo-value-only")
        self.bridge.ok("hello")
        reply = self.bridge.ok("jobs.list")
        self.assertEqual([item["id"] for item in reply["jobs"]], [job])
        self.assertNotIn("demo-value-only", json.dumps([reply, self.bridge.events]))
        self.assertNotIn("cookie_file", reply["jobs"][0]["options"])

    def test_queue_settings_presets_and_watches(self):
        job = self.add(self.store())
        self.bridge.ok("hello")
        later = time.time() + 3600
        self.bridge.ok("jobs.organize", ids=[job], priority=7, not_before=later)
        listed = self.bridge.ok("jobs.list")["jobs"][0]
        self.assertEqual((listed["priority"], listed["not_before"]), (7, later))
        self.bridge.ok("jobs.remove", ids=[job])
        self.assertEqual(self.bridge.ok("jobs.list")["jobs"], [])
        self.assertTrue(self.bridge.ok("jobs.list", include_removed=True)["jobs"][0]["removed"])
        self.bridge.ok("jobs.restore", ids=[job])
        self.bridge.ok("jobs.edit", id=job, options={"destination": str(self.tmp), "quality": "720"})
        self.assertEqual(self.bridge.ok("jobs.list")["jobs"][0]["options"]["quality"], "720")
        self.bridge.ok("settings.set", key="notifications", value=False)
        self.assertIs(self.bridge.ok("settings.get", keys=["notifications"])["values"]["notifications"], False)
        self.assertIn("Editing H.264", self.bridge.ok("profiles.list")["profiles"])
        self.bridge.ok("profiles.save", name="Mine", options={"destination": str(self.tmp), "audio_only": True})
        profiles = self.bridge.ok("profiles.list")["profiles"]
        self.assertTrue("Editing H.264" in profiles and profiles["Mine"]["audio_only"])
        self.bridge.ok("profiles.delete", name="Mine")
        self.assertNotIn("Mine", self.bridge.ok("profiles.list")["profiles"])
        channel = "https://example.com/channel"
        self.assertEqual(
            self.bridge.ok("watches.add", url=channel, minutes=60, options={})["watches"][0]["url"], channel
        )
        self.assertEqual(self.bridge.ok("watches.remove", url=channel)["watches"], [])


class SnapshotTests(TempCase):
    """The queue is sent in pages. A damaged row must never hide the others."""

    def setUp(self):
        super().setUp()
        self.app = InProcess(self, self.tmp / "queue.sqlite3")
        self.app.ok("hello")
        self.db = self.app.bridge.require_store()

    def test_pages_are_complete_and_bounded_while_the_queue_changes(self):
        title = json.dumps({"title": "例" * 100})
        insert(self.db, [(str(i), title, "{}") for i in range(600)])
        seen, cursor = [], None
        while True:
            reply = self.app.ok("jobs.list", paged=True, cursor=cursor)
            self.assertLess(len(json.dumps(reply)), 8 * 1024 * 1024)
            self.assertTrue(0 < len(reply["jobs"]) <= 256)
            seen += [job["id"] for job in reply["jobs"]]
            if cursor is None:
                self.db.remove(["400"])
            cursor = reply.get("next")
            if not cursor:
                break
        self.assertEqual(seen, [str(i) for i in range(600)])
        self.assertEqual(len(self.app.ok("jobs.list")["jobs"]), 599)

    def test_an_old_page_marker_is_refused(self):
        insert(self.db, [(str(i), "{}", "{}") for i in range(300)])
        old = self.app.ok("jobs.list", paged=True)["next"]
        new = self.app.ok("jobs.list", paged=True)["next"]
        self.assertEqual(self.app.send("jobs.list", paged=True, cursor=old)["error"]["code"], "invalid")
        self.assertEqual(len(self.app.ok("jobs.list", paged=True, cursor=new)["jobs"]), 44)
        self.assertEqual(self.app.send("jobs.list", paged=True, cursor=new)["error"]["code"], "invalid")

    def test_malformed_settings_are_left_out_and_kept_on_disk(self):
        bad = {"tags": ["🎬" * 3600] * 100, "project": "kept", "quality": {}, "max_items": 2**80, "retries": True}
        shown = '{"title":"ok","duration":"unknown"}'
        insert(self.db, [("0", shown, "{}"), ("1", shown, json.dumps(bad)), ("2", shown, "{}")])
        for paged in (True, False):
            jobs = self.app.ok("jobs.list", paged=paged)["jobs"]
            self.assertEqual([job["id"] for job in jobs], ["0", "1", "2"])
            self.assertEqual((jobs[1]["options"], jobs[1]["duration"]), ({"project": "kept"}, None))
        self.assertEqual(list(self.db.rows())[1]["options"], bad)

    def test_a_long_damaged_start_never_blocks_a_good_item(self):
        damaged = [("{bad", "{}"), ("[1]", "{}"), ('{"title":"ok"}', "{bad"), ("[" * 5000, "{}")]
        insert(self.db, [(f"d{i}", *damaged[i % 4]) for i in range(2000)] + [("ok", '{"title":"ok"}', "{}")])
        with self.db.db:
            self.db.db.execute("UPDATE jobs SET priority=9 WHERE id<>'ok'")
        before = self.db.db.execute("SELECT id,candidate,options FROM jobs ORDER BY id").fetchall()
        self.assertEqual(self.db.claim("owner")["id"], "ok")
        self.assertIsNone(self.db.claim("owner"))
        self.assertEqual(self.db.db.execute("SELECT id,candidate,options FROM jobs ORDER BY id").fetchall(), before)
        jobs = self.app.ok("jobs.list")["jobs"]
        self.assertEqual((len(jobs), sum(job["status"] == "failed" for job in jobs)), (2001, 2000))


class RecoveryTests(TempCase):
    """Checking a large interrupted download must not hold up the window."""

    def interrupted(self):
        store = self.store()
        job = self.add(store)
        bundle = self.tmp / "media" / ("VideoShadows-" + job)
        bundle.mkdir(parents=True)
        (bundle / "a.mp4").write_bytes(b"media")
        record = {"name": "a.mp4", "sha256": hashlib.sha256(b"media").hexdigest(), "bytes": 5}
        (bundle / "manifest.json").write_text(json.dumps({"job_id": job, "files": [record]}))
        with store.db:
            store.db.execute("UPDATE jobs SET status='running',owner='gone',pid=999999,process_created=1")
        return store, job, bundle

    def patch(self, target, name, value):
        patcher = mock.patch.object(target, name, value)
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_the_first_page_does_not_wait_for_checksums(self):
        store, job, bundle = self.interrupted()
        hashing, release, real = threading.Event(), threading.Event(), library.sha256_file
        self.addCleanup(release.set)

        def slow(path, cancel=None):
            hashing.set()
            self.assertTrue(release.wait(20))
            return real(path, cancel)

        self.patch(library, "sha256_file", slow)
        app = InProcess(self, store.path)
        app.ok("hello")
        (shown,) = app.ok("jobs.list", paged=True)["jobs"]
        self.assertTrue(hashing.wait(5))
        self.assertEqual((shown["status"], shown["output"]), ("running", ""))
        release.set()
        self.assertTrue(settle(lambda: store.rows()[0]["status"] == "completed"))
        self.assertEqual(store.rows()[0]["output"], str(bundle))
        self.assertTrue(settle(lambda: any(m.get("event") == "jobs.changed" for m in app.lines)))

    def test_quitting_stops_the_check_and_the_item_is_recovered_next_time(self):
        store, job, bundle = self.interrupted()
        hashing = threading.Event()

        def blocked(path, cancel=None):
            hashing.set()
            while True:
                cancel.check()
                time.sleep(0.01)

        with mock.patch.object(library, "sha256_file", blocked):
            app = InProcess(self, store.path)
            app.ok("hello")
            self.assertTrue(hashing.wait(5))
            app.bridge.shutdown(timeout=5)
        self.assertFalse(any(t.name == "recover-bundles" and t.is_alive() for t in threading.enumerate()))
        self.assertEqual(store.rows()[0]["status"], "running")
        self.assertEqual(store.recover(), 1)
        self.assertEqual(store.rows()[0]["output"], str(bundle))


class ProcessTests(TempCase):
    def setUp(self):
        super().setUp()
        self.release = threading.Event()

        def slow(request):
            request.send_response(200)
            request.send_header("Content-Length", "10000000")
            request.end_headers()
            try:
                while not self.release.wait(0.1):
                    request.wfile.write(b"\0" * 1000)
                    request.wfile.flush()
            except OSError:
                pass
            return 200, {}, b""

        self.site = Site(self, {"/slow.mp4": slow})
        self.addCleanup(self.release.set)

    def running(self):
        """A bridge with one download in progress, and its worker processes."""
        store = self.store()
        self.job, _ = store.add(Candidate(self.site.url("/slow.mp4"), direct=True), self.options())
        self.db = store
        bridge = Bridge(self, "--db", store.path)
        bridge.ok("hello")
        self.task = bridge.ok("queue.run")["task"]
        self.assertTrue(settle(lambda: self.site.requests))
        workers = psutil.Process(bridge.process.pid).children(recursive=True)
        self.assertTrue(workers)
        return bridge, workers

    def assertGone(self, workers):
        _, alive = psutil.wait_procs(workers, timeout=45)
        self.assertEqual(alive, [])

    def test_the_engine_ends_when_the_app_does(self):
        bridge = Bridge(self, "--db", self.tmp / "queue.sqlite3")
        bridge.ok("hello")
        bridge.process.stdin.close()
        self.assertEqual(bridge.process.wait(timeout=20), 0)

    def test_stop_ends_a_slow_download(self):
        bridge, workers = self.running()
        self.assertTrue(bridge.ok("task.cancel", task=self.task)["cancelled"])
        self.assertGone(workers)
        self.assertTrue(settle(lambda: self.db.rows()[0]["status"] == "cancelled"))
        bridge.ok("jobs.list")
        done = [m["data"]["status"] for m in bridge.events if m.get("event") == "task.finished"]
        self.assertEqual(done, ["cancelled"])

    def test_a_killed_engine_leaves_no_worker_and_keeps_the_item(self):
        bridge, workers = self.running()
        bridge.process.send_signal(signal.SIGKILL)
        bridge.process.wait(timeout=10)
        self.assertGone(workers)
        for expected in ("cancelled", "queued"):
            self.db.recover()
            self.assertEqual(self.db.recover(), 0)
            (job,) = self.db.rows()
            self.assertEqual((job["id"], job["status"], job["output"]), (self.job, expected, ""))
            self.db.retry([self.job])

    def test_a_terminated_engine_ends_cleanly(self):
        bridge, workers = self.running()
        bridge.process.send_signal(signal.SIGTERM)
        self.assertEqual(bridge.process.wait(timeout=20), 0)
        self.assertGone(workers)

    def test_a_child_that_ignores_requests_is_still_ended(self):
        marker = self.tmp / "pid"
        child = "import signal,time;signal.signal(signal.SIGTERM,signal.SIG_IGN);time.sleep(60)"
        parent = (
            "import subprocess,sys,time;from pathlib import Path;"
            "p=subprocess.Popen([sys.executable,'-c',sys.argv[2]]);Path(sys.argv[1]).write_text(str(p.pid));time.sleep(60)"
        )
        process = subprocess.Popen([sys.executable, "-c", parent, str(marker), child], start_new_session=True)
        try:
            self.assertTrue(settle(lambda: marker.exists() and marker.read_text(), 10))
            stubborn = psutil.Process(int(marker.read_text()))
        finally:
            runtime.terminate_process_tree(process)
            process.wait(timeout=10)
        self.assertGone([stubborn])

    def test_a_worker_stops_when_its_parent_is_gone(self):
        self.environment(**{runtime.PARENT_ENV: "999999"})
        with mock.patch.object(runtime, "_watched_parent", None):
            runtime.watch_parent()
            self.assertEqual(os.environ[runtime.PARENT_ENV], str(os.getpid()))
            self.assertTrue(Cancellation().cancelled())
        self.assertFalse(Cancellation().cancelled())

    def test_the_shipped_entry_point_runs_commands(self):
        command = [sys.executable, "-B", "-m", "videoshadows.enginehost", "--db", str(self.tmp / "q.sqlite3"), "list"]
        env = {**os.environ, "PYTHONPATH": str(ENGINE)}
        done = subprocess.run(command, env=env, capture_output=True, text=True, timeout=60)
        self.assertEqual(done.returncode, 0, done.stderr)


@needs_browser
@needs_ffmpeg
class WholeJobTests(TempCase):
    def finish(self, bridge, task):
        def done():
            bridge.ok("ping")
            return [m for m in bridge.events if m.get("event") == "task.finished" and m.get("task") == task]

        self.assertTrue(settle(done, 120), "the task did not finish")
        return done()[0]["data"]["status"], [m["data"] for m in bridge.events if m.get("task") == task]

    def test_inspect_download_clip_and_verify(self):
        site = Site(
            self,
            {
                "/tiny.mp4": (200, {"Content-Type": "video/mp4"}, video()),
                "/single.html": page('<title>Clip</title><video src="/tiny.mp4"></video>'),
            },
        )
        bridge = Bridge(self, "--db", self.tmp / "queue.sqlite3")
        bridge.ok("hello")
        options = {"destination": str(self.tmp / "media"), "min_free_bytes": 0, "retries": 0}
        task = bridge.ok("inspect", urls=[site.url("/single.html")], options=options)["task"]
        status, events = self.finish(bridge, task)
        self.assertEqual(status, "completed")
        refs = [event["candidate"]["ref"] for event in events if event.get("type") == "candidate"]
        ids = bridge.ok("jobs.add", refs=refs, options=options)["ids"]
        self.assertEqual(len(ids), 1)
        run = bridge.ok("queue.run", ids=ids)["task"]
        self.assertEqual(bridge.error("queue.run")["code"], "busy")
        self.assertEqual(self.finish(bridge, run)[0], "completed")
        info = bridge.ok("media.info", id=ids[0])
        self.assertTrue(Path(info["media"]).is_file() and info["files"][0]["sha256"])
        clips = str(self.tmp / "clips")
        clip = bridge.ok("media.clip", id=ids[0], start=0.1, end=0.6, destination=clips)["task"]
        self.assertEqual(self.finish(bridge, clip)[0], "completed")
        self.assertEqual(sorted(job["is_clip"] for job in bridge.ok("jobs.list")["jobs"]), [False, True])
        check = bridge.ok("library.verify", ids=ids)["task"]
        status, events = self.finish(bridge, check)
        self.assertEqual(status, "completed")
        self.assertTrue(any(event.get("type") == "verification" and event["ok"] for event in events))


if __name__ == "__main__":
    unittest.main()
