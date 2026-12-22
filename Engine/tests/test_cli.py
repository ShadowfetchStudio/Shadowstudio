"""The command line, which also runs every job the app starts."""

import contextlib
import io
import json
import sys
import unittest
from pathlib import Path
from unittest import mock

from videoshadows import cli
from videoshadows.models import Candidate
from videoshadows.runtime import Cancellation

from .support import Site, TempCase, needs_ffmpeg, video


class CommandTests(TempCase):
    def run_cli(self, *arguments):
        output = io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(io.StringIO()):
            code = cli.main(["--db", str(self.tmp / "queue.sqlite3"), *map(str, arguments)])
        return code, output.getvalue()

    def test_a_listing_hides_credentials_in_every_field(self):
        candidate = Candidate(
            "https://example.org/",
            thumbnail="https://example.org/image?token=demo-value-only",
            formats=[{"url": "https://example.org/video?key=demo-value-only"}],
        )
        self.store().add(candidate, self.options())
        code, output = self.run_cli("list")
        self.assertEqual(code, 0)
        self.assertIn("example.org", output)
        self.assertNotIn("demo-value-only", output)

    def test_presets_hold_no_sign_in_details(self):
        names = json.loads(self.run_cli("profiles", "list")[1])
        self.assertLessEqual({"Source archive", "Editing H.264", "Audio MP3"}, set(names))
        preset = json.loads(self.run_cli("profiles", "show", "Editing H.264")[1])
        self.assertTrue(preset["editing_compatible"])
        self.assertFalse({"cookie_file", "cookie_browser"} & preset.keys())

    def test_only_the_chosen_item_runs(self):
        store = self.store()
        first, second = self.add(store, "https://example.org/a"), self.add(store, "https://example.org/b")
        changes = self.tmp / "changes.json"
        changes.write_text('{"max_bytes": 100000}')
        self.assertEqual(self.run_cli("edit", first, changes)[0], 0)
        with (
            mock.patch("videoshadows.engine.Downloader.download", return_value=str(self.tmp)),
            mock.patch.object(Cancellation, "wait"),
        ):
            self.assertEqual(self.run_cli("run", "--ids", first)[0], 0)
        rows = {row["id"]: row for row in store.rows()}
        self.assertEqual((rows[first]["status"], rows[first]["options"]["max_bytes"]), ("completed", 100000))
        self.assertEqual(rows[second]["status"], "queued")

    def test_a_worker_without_output_streams_writes_its_events(self):
        events = self.tmp / "events.jsonl"
        request = {"action": "run", "db": str(self.tmp / "queue.sqlite3"), "event_path": str(events)}
        with mock.patch.object(sys, "stdout", None), mock.patch.object(sys, "stderr", None):
            self.assertEqual(cli.task(request), 0)
            sys.stdout.close()
        self.assertEqual(json.loads(events.read_text())["status"], "completed")

    @needs_ffmpeg
    def test_a_pipeline_downloads_once_and_exports(self):
        site = Site(self, {"/tiny.mp4": (200, {"Content-Type": "video/mp4"}, video())})
        address, table = site.url("/tiny.mp4"), self.tmp / "library.csv"
        code, output = self.run_cli(
            "pipeline", address, address, "--destination", self.tmp / "media", "--export-csv", table, "--json"
        )
        summary = json.loads(output)
        self.assertEqual((code, summary["status"], summary["completed"]), (0, "completed", 1))
        self.assertTrue(Path(summary["items"][0]["manifest"]).is_file() and table.is_file())

    def test_an_address_with_a_password_is_refused(self):
        self.assertEqual(self.run_cli("pipeline", "http://user:word@127.0.0.1/tiny.mp4", "--json")[0], 1)


if __name__ == "__main__":
    unittest.main()
