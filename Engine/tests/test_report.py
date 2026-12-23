"""Redaction at log and export boundaries, and the support report."""

import json
import stat
import time
import unittest
from unittest.mock import patch
from urllib.parse import quote

from videoshadows.discovery import Discovery
from videoshadows.models import Candidate, Options, normalize_url
from videoshadows.runtime import Cancellation, _last_part, diagnostics, public_data, redact, redact_address, report_data

from .support import Bridge, Site, TempCase, needs_browser, page, silent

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
# Characters that may appear in an address and have ended one too early, or look as if they do.
MARKS = [
    *"'\"()[]{}|,;:!*$@~^`\\<>&=+#%",
    "\u2019",
    "\u00e9",
    "\u6620\u753b",
    "%27",
    "%22",
    "%2C",
    "'s_",
    "',",
    "'}",
    "')",
    "),(",
    "''",
]
# How messages quote an address. ``json`` and ``repr`` quote it themselves.
WRAPPERS = {
    "plain": lambda a: f"Inspecting {a} failed",
    "joined": lambda a: f"url={a}",
    "after a letter": lambda a: f"\u53c2\u7167{a}",
    "colon": lambda a: f"{a}: HTTP Error 404",
    "apostrophes": lambda a: f"Unable to open '{a}' now",
    "quotes": lambda a: f'navigating to "{a}", waiting until "load"',
    "brackets": lambda a: f"[{a}] ({a}) <{a}> {{{a}}}",
    "several": lambda a: f"{a} {a},{a}|{a};{a}",
    "json": lambda a: json.dumps({"url": a, "error": "not found"}),
    "compact json": lambda a: json.dumps({"url": a, "error": "not found"}, separators=(",", ":")),
    "json in json": lambda a: json.dumps({"body": json.dumps({"url": a})}),
    "escaped slashes": lambda a: json.dumps({"url": a}).replace("/", "\\/"),
    "script escapes": lambda a: json.dumps({"url": a}).replace("/", "\\u002F").replace("?", "\\u003f"),
    "repr": lambda a: repr({"url": a, "error": "not found"}),
    "encoded": lambda a: "next=" + quote(a, safe=""),
    "encoded twice": lambda a: "next=" + quote(quote(a, safe=""), safe=""),
    "request error": lambda a: "Max retries exceeded with url: " + a.partition(".example")[2] + " (Caused by timeout)",
}


# An address as people type it, and as some messages give it.
BARE = [
    *(
        name + host + rest
        for name in ("", "demo:x" + PRIVATE + "@", "demo:" + PRIVATE + "/x@", "demo%40x.example:" + PRIVATE + "@")
        for host in (
            "media.example",
            "MEDIA.Example.",
            "cdn-1.my_media.example:8443",
            "127.0.0.1",
            "127.0.0.1:8080",
            "[2001:db8::1]",
            "[::1]:8080",
            "localhost:3000",
            "nas:8080",
            "m\u00fcnchen.example",
            "mu\u0308nchen.example",
            "xn--mnchen-3ya.example",
            "\u6620\u753b.\u4e2d\u56fd",
            "\u6620\u753b\u3002example",
        )
        for rest in (f"/{PRIVATE}", f"/a/{PRIVATE}/b?key={PRIVATE}", f"?key={PRIVATE}", f"#{PRIVATE}", f"/?{PRIVATE}")
    ),
    f"demo:{PRIVATE}@media.example",
    f"demo:{PRIVATE}@nas",
    f"demo@media.example/{PRIVATE}",
    f"//media.example/{PRIVATE}",
    f"https:/media.example/{PRIVATE}",
    f"Opening...media.example/{PRIVATE}",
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
        self.assertEqual(public_data(value), {"items": [{"url": "https://example.org/?[redacted]"}], "count": 2})

    def test_no_character_in_an_address_ends_it_early(self):
        for mark in MARKS:
            shapes = (
                f"https://media.example/a{mark}b?key={PRIVATE}",
                f"https://media.example/a?name=x{mark}y&key={PRIVATE}",
                f"https://media.example/a?{mark}{PRIVATE}",
                f"https://media.example/a?name=x{mark}{PRIVATE}&X-Sig-Expires=60&X-Sig={PRIVATE}",
                f"HTTPS://media.example:8443/a?x{mark}={PRIVATE}#{PRIVATE}",
            )
            for shape in shapes:
                for name, wrap in WRAPPERS.items():
                    with self.subTest(address=shape, wrapper=name):
                        self.assertNotIn(PRIVATE, redact(wrap(shape)))
                        self.assertNotIn(PRIVATE, report_data(wrap(shape)))
            for name, wrap in WRAPPERS.items():
                line = wrap(f"https://media.example/a{mark}{PRIVATE}/b")
                with self.subTest(path=line):
                    self.assertNotIn(PRIVATE, report_data(line))

    def test_a_name_and_password_in_an_address_are_removed(self):
        for scheme in ("https", "rtmp", "ftp"):
            for mark in ("", "'", '"', ",", "|", "(", "%40", "@"):
                address = f"{scheme}://demo:x{mark}{PRIVATE}@media.example/a"
                for name, wrap in WRAPPERS.items():
                    with self.subTest(address=address, wrapper=name):
                        self.assertNotIn(PRIVATE, redact(wrap(address)))
                        self.assertNotIn(PRIVATE, report_data(wrap(address)))

    def test_the_words_around_an_address_survive(self):
        address = f"https://media.example/it's here,ok?key={PRIVATE}".replace(" ", "_")
        shown = "https://media.example/it's_here,ok?[redacted]"
        for name, words in {
            "plain": (f"Inspecting {shown} failed",),
            "colon": (f"{shown}: HTTP Error 404",),
            "quotes": (f'navigating to "{shown}", waiting until "load"',),
            "json": (f'{{"url": "{shown}", "error": "not found"}}',),
            "compact json": (f'{{"url":"{shown}","error":"not found"}}',),
            "repr": (f"""{{'url': "{shown}", 'error': 'not found'}}""",),
            "several": (shown,),
        }.items():
            for word in words:
                with self.subTest(name):
                    self.assertIn(word, redact(WRAPPERS[name](address)))
                    if name != "several":
                        self.assertIn(
                            word.replace(shown, "https://media.example"), report_data(WRAPPERS[name](address))
                        )
        for line in ("Done: 3 of 4? yes", "/Users/demo/Movies/It's here.mp4", "a 'quoted' word", "ratio 16:9"):
            self.assertEqual((redact(line), report_data(line)), (line, line))

    def test_cleaning_twice_changes_nothing(self):
        for name, wrap in WRAPPERS.items():
            once = redact(wrap(f"https://media.example/it's?key={PRIVATE}"))
            self.assertEqual(redact(once), once, name)

    def test_typed_addresses_with_spaces_or_without_a_scheme(self):
        address = f"https://media.example/My Film?key=a {PRIVATE}"
        self.assertNotIn(PRIVATE, redact("Inspecting " + normalize_url(address)))
        self.assertNotIn("Film", report_data("Inspecting " + normalize_url(address)))
        for typed in (
            address,
            f"media.example/film?key={PRIVATE}",
            f"demo:{PRIVATE}@media.example/film",
            f"https://demo:pass {PRIVATE}@media.example/film",
        ):
            with self.subTest(typed):
                self.assertNotIn(PRIVATE, redact_address(typed))
        self.assertEqual(redact_address("not an address"), "not an address")
        self.assertEqual(redact_address("https://media.example/a.mp4?x=1."), "https://media.example/a.mp4?[redacted]")

    def test_a_typed_address_keeps_only_its_host_in_the_report(self):
        for typed in BARE:
            shown = f"{redact_address(typed)}: Enter an HTTP(S) URL without embedded credentials."
            with self.subTest(typed):
                self.assertNotIn(PRIVATE, report_data(shown))
                self.assertNotIn(PRIVATE, report_data(redact(shown)))

    def test_an_address_without_a_scheme_keeps_only_its_host_in_the_report(self):
        for address in BARE:
            for name, wrap in WRAPPERS.items():
                if name == "request error":
                    continue
                with self.subTest(address=address, wrapper=name):
                    cleaned = report_data(wrap(address))
                    self.assertNotIn(PRIVATE, cleaned)
                    self.assertEqual(report_data(cleaned), cleaned)
        for name, words in {
            "plain": "Inspecting media.example/[redacted] failed",
            "colon": "media.example/[redacted]: HTTP Error 404",
            "quotes": 'navigating to "media.example/[redacted]", waiting until "load"',
        }.items():
            self.assertEqual(report_data(WRAPPERS[name](f"demo:x@media.example/{PRIVATE}?a=b")), words)

    def test_a_name_and_password_without_a_scheme_are_never_shown(self):
        for host in ("media.example/a", "media.example", "media.example:8443/a", "127.0.0.1/a", "[::1]/a", "nas/a"):
            for line in ("proxy demo:{}@{} failed", "'demo:{}@{}'", "url=demo:{}@{}", "(demo:{}@{})"):
                with self.subTest(host=host, line=line):
                    self.assertEqual(redact(line.format(PRIVATE, host)), line.replace("demo:{}@{}", host))

    def test_ordinary_words_with_a_slash_or_a_sign_survive(self):
        for line in (
            "audio and/or video, TCP/IP, N/A, km/h, 50/100, 9:16/16:9, progress:50/100",
            "text/html; charset=utf-8, audio/mp4, H.264/AAC, mp4a.40.2/avc1.640028, Mozilla/5.0, Node.js/Deno",
            "videoshadows/runtime.py:206 and runtime.py:206, version 3.0.0/arm64, 5.00MiB at 3.00MiB/s in 00:01",
            "/opt/homebrew/opt/python@3.12/bin/python3 icon@2x.png ffmpeg:/opt/ffmpeg@7/bin",
            "/Applications/Shadow Studio.app/Contents/Resources/ffmpeg",
            "/Users/demo/Movies/media.example/clip.mp4",
            "Talk 12:30@Stage, write to help@media.example.",
            "media.example is up, media.example. Done... e.g. this/that etc./more",
        ):
            with self.subTest(line):
                self.assertEqual((redact(line), report_data(line)), (line, line))
        self.assertEqual(redact("Meet:Greet@Berlin"), "Meet:Greet@Berlin")

    def test_the_time_to_clean_a_text_grows_with_its_length_only(self):
        # Start, repeated part and end. Each makes one part of a pattern begin again and again, or look far ahead.
        shapes = [
            ("", part, end)
            for part in (
                "@", "a@", "a:", "a:@", "@a:", "a:,", "/@", "1", "@1", "1:", "-.", "a-.", "a.", "a.b", "\u00e9\u3002",
                "[::]/", "\\", "\\u", "/", "?", "?a", "url:/", "url: /", "%", "%25", "%2f", "%E9", "token", "--token", '"',
                '"\\', 'a:",', "https://", "www.a",
            )
            for end in ("", " ", "/", "@")
        ]  # fmt: skip
        shapes += [
            ("a:@[", ":", ""),
            ("a:@", "a.", "1"),
            ("a:@", "1", ""),
            ("https://media.example/", "%2f", ""),
            ("https://media.example/", "//", ""),
            ("https://media.example/", "\\", ""),
            ("https://media.example/", "\\u00", ""),
            ("https%", "25", "3a%2f%2fmedia.example"),
            ('"https://media.example/', "]", ""),
            ('"https://media.example/', '"', ""),
            ("", "[:]/", "a"),
        ]

        def seconds(clean, text):
            taken = []
            for _ in range(3):
                begun = time.process_time()
                clean(text)
                taken.append(time.process_time() - begun)
            return min(taken)

        for start, part, end in shapes:
            for clean in (redact, report_data):
                with self.subTest(clean.__name__, start=start, part=part, end=end):
                    short, long = (seconds(clean, start + part * (n // len(part)) + end) for n in (8000, 32000))
                    # Four times the length: about 4 times as long, or 16 times when time grows with the square.
                    self.assertLess(long, max(0.05, 9 * short))

    def test_many_addresses_without_a_space_take_no_longer_each(self):
        part = '"https://m.example/a","n":'
        for clean in (redact, report_data):
            taken = []
            for count in (2500, 10000):
                begun = time.process_time()
                clean(part * count)
                taken.append(time.process_time() - begun)
            with self.subTest(clean.__name__):
                self.assertLess(taken[1], max(0.3, 9 * taken[0]))

    def test_an_address_that_begins_inside_another_find_is_cleaned(self):
        # "t:1" looks like a name whose find runs over the second address, but it belongs to the first address.
        for first in ("media.example/a;t:1", "media.example/@user:1"):
            text = '{"address":"' + first + '","next":"demo%3ASECRETxyz%40media.example%2Fb"}'
            for cleaned in (report_data(redact(text)), report_data(text)):
                self.assertNotIn("SECRETxyz", cleaned)
                self.assertNotIn("demo", cleaned)

    def test_no_length_makes_a_name_or_password_visible(self):
        for length in (10, 299, 300, 301, 5000):
            for fill in ("x", "@", "x@", "\u00e9\u3002", "-.", "x:"):
                secret = PRIVATE + fill * (length // len(fill)) + PRIVATE
                for typed in (
                    f"{secret}:demo@media.example",
                    f"demo:{secret}@media.example",
                    f"/@{secret}:{secret}@media.example",
                    f"https://{secret}:{secret}@media.example",
                ):
                    for name in ("plain", "apostrophes", "quotes", "json", "compact json"):
                        with self.subTest(length=length, fill=fill, wrapper=name, typed=typed[:30]):
                            self.assertNotIn(PRIVATE, redact(WRAPPERS[name](typed)))
                            self.assertNotIn(PRIVATE, report_data(WRAPPERS[name](typed + "/a")))
        chain = "a\u3002" + "a.-." * 5000 + "example/" + PRIVATE
        self.assertNotIn(PRIVATE, report_data("Inspecting " + chain))
        self.assertNotIn(PRIVATE, redact("https" + "%25" * 5000 + "3a%2f%2fdemo:" + PRIVATE + "@media.example"))
        self.assertNotIn(PRIVATE, redact("https%" + "25" * 5000 + "3a%2f%2fdemo:" + PRIVATE + "@media.example"))

    def test_a_very_long_title_is_shortened_without_showing_part_of_a_password(self):
        discovery = Discovery(Options(), Cancellation(), silent)
        titles = ["A plain title", "Long " * 20000, "x" * 990 + f" demo:{PRIVATE * 20}@media.example", None]
        for number, title in enumerate(titles):
            discovery.add(Candidate(f"https://media.example/{number}", title=title))
        stored = [item.title for item in discovery.items]
        self.assertEqual(stored[0], titles[0])
        self.assertEqual(stored[1], titles[1][:1000])
        self.assertTrue(stored[2].startswith("x" * 990))
        self.assertNotIn("demo", stored[2])
        self.assertLessEqual(max(len(title or "") for title in stored), 1000)

    def test_a_shortened_message_does_not_begin_inside_an_address(self):
        text = f"start https://media.example/{'a' * 1990}{PRIVATE} failed" + "."
        self.assertEqual(_last_part(text), "failed.")
        self.assertEqual(_last_part("short message"), "short message")

    def test_failed_inspections_do_not_store_a_private_address(self):
        discovery = Discovery(Options(), Cancellation(), silent)
        with patch.object(Discovery, "_browser", side_effect=RuntimeError("No connection")):
            discovery.inspect([f"media.example/film?key={PRIVATE}", f"demo:{PRIVATE}@media.example/film"])
        self.assertEqual(len(discovery.errors), 2)
        self.assertNotIn(PRIVATE, json.dumps(discovery.errors))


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

    @needs_browser
    def test_a_real_inspection_does_not_reach_the_report_or_the_log(self):
        site = Site(self, {"/Demo's_List_" + PRIVATE: page("<title>Nothing</title>")})
        bridge = Bridge(self, "--db", self.tmp / "queue.sqlite3")
        bridge.ok("hello")
        bridge.ok("inspect", urls=[site.url(f"/Demo's_List_{PRIVATE}?key={PRIVATE}-query")])
        while bridge.ok("tasks.list")["tasks"]:
            time.sleep(0.1)
        events = json.dumps(bridge.events)
        self.assertIn("Inspecting http://127.0.0.1", events)
        self.assertNotIn(PRIVATE + "-query", events)
        lines = [event["data"].get("message") or "" for event in bridge.events]
        self.assertNotIn(PRIVATE, self.report("\n".join(lines)))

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
