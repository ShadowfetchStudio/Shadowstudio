"""Shared fixtures: temporary folders, a real bridge process, loopback servers and generated media."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from unittest import mock

from videoshadows.models import Candidate, Options
from videoshadows.storage import Store

ENGINE = Path(__file__).resolve().parent.parent
HAS_FFMPEG = bool(shutil.which("ffmpeg") and shutil.which("ffprobe"))
needs_ffmpeg = unittest.skipUnless(HAS_FFMPEG, "FFmpeg and ffprobe are required")


def _has_browser():
    try:
        from playwright.sync_api import sync_playwright

        with sync_playwright() as playwright:
            playwright.chromium.launch().close()
        return True
    except Exception:
        return False


HAS_BROWSER = _has_browser()
needs_browser = unittest.skipUnless(HAS_BROWSER, "Playwright's Chromium is required")


def silent(*_args, **_kwargs):
    pass


class TempCase(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="case-")).resolve()
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def options(self, **changes):
        return Options(**{"destination": str(self.tmp / "media"), "min_free_bytes": 0, "retries": 0, **changes})

    def environment(self, **values):
        """Set environment values for this test. None removes one."""
        patcher = mock.patch.dict(os.environ, {k: str(v) for k, v in values.items() if v is not None})
        patcher.start()
        self.addCleanup(patcher.stop)
        for key in [k for k, v in values.items() if v is None]:
            os.environ.pop(key, None)

    def store(self, name="queue.sqlite3"):
        store = Store(self.tmp / name)
        self.addCleanup(store.close)
        return store

    def add(self, store, url="https://example.org/video", status=None, **changes):
        job_id, _ = store.add(Candidate(url, title="Synthetic"), self.options(**changes))
        if status:
            with store.db:
                store.db.execute("UPDATE jobs SET status=? WHERE id=?", (status, job_id))
        return job_id


class Bridge:
    """The engine process the app talks to, over its real standard input and output."""

    def __init__(self, case, *arguments, home=None, env=None):
        environment = {**os.environ, "PYTHONPATH": str(ENGINE), "PYTHONUNBUFFERED": "1", **(env or {})}
        if home:
            environment["VIDEOSHADOWS_HOME"] = str(home)
        self.process = subprocess.Popen(
            [sys.executable, "-B", "-m", "videoshadows.bridge", *map(str, arguments)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            encoding="utf-8",
            env=environment,
        )
        self.count = 0
        self.events = []
        case.addCleanup(self.close)

    def send(self, method, **params):
        self.count += 1
        line = json.dumps({"v": 1, "id": f"r{self.count}", "method": method, "params": params})
        self.process.stdin.write(line + "\n")
        self.process.stdin.flush()
        for reply in self.process.stdout:
            message = json.loads(reply)
            if message.get("id") == f"r{self.count}":
                return message
            self.events.append(message)
        raise AssertionError("The engine exited without answering " + method)

    def ok(self, method, **params):
        reply = self.send(method, **params)
        if not reply["ok"]:
            raise AssertionError(f"{method}: {reply['error']}")
        return reply["result"]

    def error(self, method, **params):
        reply = self.send(method, **params)
        if reply["ok"]:
            raise AssertionError(f"{method} unexpectedly succeeded")
        return reply["error"]

    def close(self):
        if self.process.poll() is None:
            self.process.stdin.close()
            try:
                self.process.wait(timeout=15)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        self.process.stdout.close()
        if not self.process.stdin.closed:
            self.process.stdin.close()


class Site:
    """A loopback server. ``routes`` maps a path to (status, headers, body) or a callable taking the request."""

    def __init__(self, case, routes):
        self.requests = []
        site = self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_GET(self):
                site.requests.append((self.path, dict(self.headers)))
                route = routes.get(self.path.split("?")[0], (404, {}, b""))
                status, headers, body = route(self) if callable(route) else route
                self.send_response(status)
                for name, value in headers.items():
                    self.send_header(name, value)
                self.send_header("Content-Length", str(len(body)))
                try:
                    self.end_headers()
                    self.wfile.write(body)
                except (BrokenPipeError, ConnectionResetError):
                    pass

            do_HEAD = do_GET

        self.server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.server.daemon_threads = True
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        case.addCleanup(self.server.server_close)
        case.addCleanup(self.server.shutdown)
        self.port = self.server.server_port

    def url(self, path="/", host="127.0.0.1"):
        return f"http://{host}:{self.port}{path}"

    def headers(self, path):
        return [headers for seen, headers in self.requests if seen.split("?")[0] == path]


_video = {}


def video(kind="mp4"):
    """A one-second generated clip, made once per run."""
    if kind not in _video:
        with tempfile.TemporaryDirectory() as folder:
            target = Path(folder) / ("clip." + kind)
            source = ["-f", "lavfi", "-i", "color=c=blue:s=160x120:d=1", "-f", "lavfi", "-i", "sine=duration=1"]
            codec = ["-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", "-shortest"]
            subprocess.run(["ffmpeg", "-v", "error", *source, *codec, str(target)], check=True)
            _video[kind] = target.read_bytes()
    return _video[kind]


def make(target, *arguments):
    """Write one generated media file with FFmpeg."""
    subprocess.run(["ffmpeg", "-v", "error", *arguments, str(target)], check=True)
    return Path(target).read_bytes()


def page(html):
    return 200, {"Content-Type": "text/html"}, html.encode()
