"""What downloads send to other hosts, on loopback servers."""

import unittest
from http.cookiejar import Cookie, CookieJar
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from videoshadows.downloader import Downloader
from videoshadows.models import Candidate
from videoshadows.runtime import Cancellation, load_cookie_jar, playwright_cookies

from .support import Site, TempCase, needs_ffmpeg, silent, video

MARKER = "private-marker"


def cookie(name, *, http_only, secure=False):
    rest = {"HttpOnly": None} if http_only else {}
    where = ("site.example", True, False, "/area", True)
    return Cookie(0, name, "value", None, False, *where, secure, None, True, None, None, rest)


class CookieTests(TempCase):
    def test_http_only_is_kept_with_domain_path_and_secure(self):
        jar = CookieJar()
        jar.set_cookie(cookie("closed", http_only=True, secure=True))
        jar.set_cookie(cookie("open", http_only=False))
        found = {item["name"]: item for item in playwright_cookies(jar)}
        self.assertIs(found["closed"]["httpOnly"], True)
        self.assertIs(found["open"]["httpOnly"], False)
        for name, secure in (("closed", True), ("open", False)):
            item = found[name]
            self.assertEqual((item["domain"], item["path"], item["secure"]), ("site.example", "/area", secure))

    def test_a_cookie_file_keeps_its_http_only_lines(self):
        path = self.tmp / "cookies.txt"
        path.write_text(
            "# Netscape HTTP Cookie File\n"
            "#HttpOnly_.site.example\tTRUE\t/\tTRUE\t4102444800\tclosed\tone\n"
            ".site.example\tTRUE\t/\tFALSE\t4102444800\topen\ttwo\n"
            ".site.example\tTRUE\t/other\tFALSE\t4102444800\tclosed\tthree\n"
        )
        options = self.options(cookie_file=str(path))
        for source in (options, load_cookie_jar(options)):
            found = {(c["name"], c["path"]): (c["value"], c["httpOnly"]) for c in playwright_cookies(source)}
            self.assertEqual(
                found,
                {("closed", "/"): ("one", True), ("open", "/"): ("two", False), ("closed", "/other"): ("three", False)},
            )


class FakeBrowser:
    """Stands in for the page visit that refreshes cookies, and records which page was opened."""

    def __init__(self, cookies=()):
        self.opened, self.cookies = [], list(cookies)

    def __call__(self):
        return self

    def __enter__(self):
        return SimpleNamespace(chromium=SimpleNamespace(launch=lambda **_: self))

    def __exit__(self, *_):
        pass

    def new_context(self):
        page = SimpleNamespace(goto=lambda url, **_: self.opened.append(url), evaluate=lambda _: "Test Browser")
        return SimpleNamespace(new_page=lambda: page, cookies=lambda: self.cookies, add_cookies=silent)

    def close(self):
        pass


@needs_ffmpeg
class ReferrerTests(TempCase):
    def setUp(self):
        super().setUp()
        clip = (200, {"Content-Type": "video/mp4"}, video())
        self.media = Site(self, {"/clip.mp4": clip})
        self.redirect = Site(self, {"/go.mp4": (302, {"Location": self.media.url("/clip.mp4", "localhost")}, b"")})

    def fetch(self, page, *, direct, browser=None):
        url = self.redirect.url("/go.mp4")
        candidate = Candidate(url, title="Clip", referer=page, direct=direct)
        browser = browser or FakeBrowser()
        work = self.tmp / f"work-{direct}-{len(self.media.requests)}"
        work.mkdir()
        downloader = Downloader(self.options(), Cancellation(), silent)
        with patch("playwright.sync_api.sync_playwright", browser):
            path = downloader._direct(candidate, work) if direct else downloader._ytdlp_inline(candidate, work)[0]
        self.assertTrue(Path(path).stat().st_size)
        self.assertEqual(candidate.referer, page)
        seen = self.redirect.requests + self.media.requests
        self.assertTrue(self.media.requests)
        self.assertNotIn(MARKER, repr(seen))
        return [headers.get("Referer") for _, headers in seen], browser

    def test_only_the_origin_reaches_the_media_host(self):
        page = f"http://page.example:8080/{MARKER}/watch?key={MARKER}"
        for direct in (True, False):
            with self.subTest(direct=direct):
                sent, browser = self.fetch(page, direct=direct)
                self.assertEqual(set(sent), {"http://page.example:8080/"})
                # Fresh cookies still come from the complete page address.
                self.assertEqual(browser.opened, [page] if direct else [])

    def test_nothing_is_sent_from_a_secure_page_to_an_insecure_host(self):
        for direct in (True, False):
            with self.subTest(direct=direct):
                sent, _ = self.fetch(f"https://page.example/?key={MARKER}", direct=direct)
                self.assertFalse([value for value in sent if value and "page.example" in value])

    def test_refreshed_cookies_reach_only_their_host(self):
        fresh = {"name": "sid", "value": "synthetic", "path": "/", "secure": False, "httpOnly": True, "expires": -1}
        browser = FakeBrowser([{**fresh, "domain": "127.0.0.1"}])
        self.fetch("http://page.example/", direct=True, browser=browser)
        self.assertEqual(self.redirect.headers("/go.mp4")[0].get("Cookie"), "sid=synthetic")
        self.assertIsNone(self.media.headers("/clip.mp4")[0].get("Cookie"))


class ReferrerRuleTests(unittest.TestCase):
    def test_origin_rule(self):
        from videoshadows.downloader import origin_referrer

        for page, media, expected in (
            ("https://a.example/x?y=1#z", "https://b.example/v", "https://a.example/"),
            ("https://a.example:8443/x", "https://a.example:8443/v", "https://a.example:8443/"),
            ("http://a.example/x", "https://b.example/v", "http://a.example/"),
            ("http://[::1]:90/x", "http://b.example/v", "http://[::1]:90/"),
            ("https://a.example/x", "http://a.example/v", ""),
            ("", "https://b.example/v", ""),
        ):
            self.assertEqual(origin_referrer(page, media), expected)

    def test_a_redirect_to_an_insecure_host_drops_the_referrer(self):
        from videoshadows.downloader import MediaSession

        request = SimpleNamespace(headers={"Referer": "https://a.example/"}, url="http://b.example/v")
        response = SimpleNamespace(request=SimpleNamespace(url="https://b.example/v"))
        with MediaSession() as session:
            session.trust_env = False
            session.rebuild_auth(request, response)
        self.assertNotIn("Referer", request.headers)


if __name__ == "__main__":
    unittest.main()
