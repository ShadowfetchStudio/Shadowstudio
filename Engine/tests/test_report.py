"""Redaction at log and export boundaries, and the support report."""

import json
import stat
import unittest
from unittest.mock import patch

from videoshadows.runtime import diagnostics, public_data, redact

from .support import Bridge, TempCase

# Made-up values. None has the shape of a real credential.
PRIVATE = "demo-value-only"
LINES = [
    "Inspecting https://media.example/private-folder/item-" + PRIVATE,
    "Inspecting https://media.example/watch?v=" + PRIVATE,
    "https://demo:" + PRIVATE + "@media.example:8443/a#" + PRIVATE,
    "Opening HTTPS://MEDIA.EXAMPLE/" + PRIVATE,
    "ws://media.example/" + PRIVATE + " and rtmp://media.example/live/" + PRIVATE,
    'body {"url":"https:\\/\\/media.example\\/' + PRIVATE + '"}',
    "next=https%3A%2F%2Fmedia.example%2F" + PRIVATE,
    "www.media.example/" + PRIVATE,
    "access_token=" + PRIVATE,
    "refreshToken: " + PRIVATE,
    '{"access_token": "' + PRIVATE + '", "ok": true}',
    '{\\"access_token\\": \\"' + PRIVATE + '\\"}',
    "{'client_secret': '" + PRIVATE + "'}",
    '"password" : "' + PRIVATE + ' with spaces"',
    "X-Api-Key: " + PRIVATE,
    "session_id=" + PRIVATE,
    "Authorization: Bearer " + PRIVATE,
    "sent header Bearer " + PRIVATE,
    "Set-Cookie: sid=" + PRIVATE + "; Path=/",
    "tool --video-password " + PRIVATE,
]


class RedactionTests(unittest.TestCase):
    def test_whole_credential_lines_are_removed(self):
        for line in (
            "Authorization: Bearer " + PRIVATE,
            "Proxy-Authorization: Basic " + PRIVATE,
            f"Cookie: session={PRIVATE}; second={PRIVATE}",
            f'password="{PRIVATE} with spaces"',
        ):
            cleaned = redact(line + "\nnext diagnostic line")
            self.assertNotIn(PRIVATE, cleaned)
            self.assertTrue(cleaned.endswith("next diagnostic line"))

    def test_addresses_on_screen_keep_their_path_and_lose_the_query(self):
        self.assertEqual(
            redact("See https://user:pw@example.org:81/a/b?key=1#part"), "See https://example.org:81/a/b?[redacted]"
        )

    def test_nested_values_and_sign_in_choices(self):
        value = {"cookie_file": "/private", "items": [{"url": "https://example.org/?a=" + PRIVATE}], "count": 2}
        self.assertEqual(
            public_data(value), {"items": [{"url": "https://example.org/?[redacted]"}], "count": 2}
        )


class DiagnosticsTests(unittest.TestCase):
    def test_only_shipped_packages_are_reported(self):
        with patch("playwright.sync_api.sync_playwright", side_effect=RuntimeError):
            report = diagnostics()
        self.assertEqual(set(report["packages"]), {"yt-dlp", "yt-dlp-ejs", "playwright"})
        self.assertTrue(all(report["packages"].values()))
        self.assertIs(report["chromium"], False)


class SupportReportTests(TempCase):
    def report(self, activity, diagnostics=None, path=None):
        bridge = Bridge(self, "--db", self.tmp / "queue.sqlite3")
        bridge.ok("hello")
        path = path or self.tmp / "report.json"
        preview = bridge.ok("support.export", activity=activity, diagnostics=diagnostics or {})
        saved = bridge.ok("support.export", path=str(path), activity=activity, diagnostics=diagnostics or {})
        text = path.read_text()
        self.assertEqual(preview["report"], text)
        self.assertEqual(saved["report"], text)
        return text

    def test_no_private_value_survives(self):
        text = self.report("\n".join(LINES), {"error": LINES[0], "access_token": PRIVATE, "nested": [LINES[10]]})
        self.assertNotIn(PRIVATE, text)
        self.assertNotIn("private-folder", text)
        self.assertIn("https://media.example", text)

    def test_useful_details_survive(self):
        lines = ["12:00 [info] Queue completed.", "ffmpeg exited with status 1: no space left"]
        tools = {"ffmpeg": "/opt/homebrew/bin/ffmpeg", "node": None}
        report = json.loads(self.report("\n".join(lines), {"tools": tools, "chromium": True}))
        self.assertEqual(report["activity"], lines)
        self.assertEqual(report["diagnostics"], {"tools": tools, "chromium": True})

    def test_a_long_log_is_not_cut_short(self):
        lines = [f"line {number} " + "x" * 200 for number in range(500)]
        self.assertEqual(json.loads(self.report("\n".join(lines)))["activity"], lines)

    def test_the_file_is_private_even_when_replacing_one(self):
        path = self.tmp / "report.json"
        path.write_text("old")
        path.chmod(0o644)
        self.report("ready", path=path)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
        self.assertEqual([p.name for p in self.tmp.glob("*report*")], ["report.json"])

    def test_a_report_can_be_saved_without_a_library(self):
        (self.tmp / "queue.sqlite3").write_bytes(b"damaged " * 900)
        self.assertIn("Library unavailable", self.report("Library unavailable"))


if __name__ == "__main__":
    unittest.main()
