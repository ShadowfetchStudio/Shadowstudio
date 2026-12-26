"""Finding media on pages."""

import json
import socket
import unittest
from unittest.mock import patch

from yt_dlp import YoutubeDL

from videoshadows.discovery import SCAN, Discovery, is_local, is_native, origin_key
from videoshadows.runtime import Cancellation

from .support import Site, TempCase, make, needs_browser, needs_ffmpeg, page, silent, video


class AddressTests(unittest.TestCase):
    def test_an_origin_includes_scheme_and_port(self):
        self.assertEqual(origin_key("https://example.com/a"), origin_key("https://example.com:443/b"))
        self.assertNotEqual(origin_key("https://example.com/a"), origin_key("http://example.com/a"))
        self.assertNotEqual(origin_key("http://example.com:443/a"), origin_key("https://example.com/a"))
        self.assertNotEqual(origin_key("https://example.com:444/a"), origin_key("https://example.com/a"))
        self.assertTrue(is_native("https://www.youtube.com/embed/abcdefghijk"))

    def test_local_network_addresses_are_recognised(self):
        for host in (
            "localhost",
            "app.localhost",
            "127.0.0.1",
            "10.1.2.3",
            "172.16.0.9",
            "192.168.1.5:8080",
            "169.254.169.254",
            "100.64.0.1",
            "0.0.0.0",
            "2130706433",
            "0x7f.1",
            "[::1]",
            "[fd00::1]",
            "[fe80::1]",
            "[::ffff:192.168.1.5]",
            "nas",
            "nas.local",
            "NAS.LOCAL.",
            "router.lan",
            "box.home.arpa",
            "wiki.internal",
        ):
            self.assertTrue(is_local(f"http://{host}/a.mp4"), host)
        for host in ("example.com", "8.8.8.8", "[2606:4700::1111]", "local.example.com", "10.example.com"):
            self.assertFalse(is_local(f"https://{host}/a.mp4"), host)


@needs_browser
class ScanTests(unittest.TestCase):
    """The page scan in a browser that answers every request here, so nothing reaches a network."""

    def scan(self, html):
        from playwright.sync_api import sync_playwright

        with sync_playwright() as playwright:
            browser = playwright.chromium.launch()
            try:
                tab = browser.new_page()
                tab.route("**/*", lambda route: route.fulfill(content_type="text/html", body=html))
                tab.goto("https://example.com/start")
                return tab.evaluate(SCAN)
            finally:
                browser.close()

    def test_metadata_and_embeds_are_found(self):
        nested = json.dumps({"@graph": [{"@type": ["VideoObject"], "contentUrl": "/nested.mp4"}]})
        found = self.scan(
            '<meta property="og:video" content="/lexicon.mp4">'
            f'<script type="application/ld+json">{nested}</script>'
            '<iframe src="https://www.youtube.com/embed/example"></iframe>'
        )
        self.assertEqual(
            set(found["media"]),
            {
                "https://example.com/lexicon.mp4",
                "https://example.com/nested.mp4",
                "https://www.youtube.com/embed/example",
            },
        )

    def test_a_large_listing_leaves_out_other_sites_and_sign_in(self):
        html = '<a href="https://ads.invalid"><img></a><a href="/login"><img></a><a href="#top"><img></a>'
        html += "".join(f'<div class="card"><a href="/watch/{i}">Item{i}</a></div>' for i in range(205))
        items = self.scan(html)["items"]
        self.assertEqual(len(items), 205)
        self.assertTrue(all("/watch/" in item["url"] for item in items))


@needs_browser
@needs_ffmpeg
class InspectionTests(TempCase):
    def setUp(self):
        super().setUp()
        self.routes = {
            "/tiny.mp4": (200, {"Content-Type": "video/mp4"}, video()),
            "/single.html": page('<title>Small but valid</title><video src="/tiny.mp4"></video>'),
            "/gallery.html": page('<div class="card"><a href="/single.html">A video</a></div>'),
        }
        self.site = Site(self, self.routes)
        self.keep_browsers_on_this_mac()

    def keep_browsers_on_this_mac(self):
        """A page asks for its videos as soon as it opens. Every browser in these tests finds this Mac and nothing
        else, by name or by number. "public.example" is this test's own server."""
        from playwright.sync_api import BrowserType

        rules = f"MAP public.example 127.0.0.1:{self.site.port}, MAP * ~NOTFOUND, EXCLUDE 127.0.0.1"
        launch = BrowserType.launch

        def mapped(browser, **options):
            return launch(browser, args=["--host-resolver-rules=" + rules], **options)

        patcher = patch.object(BrowserType, "launch", mapped)
        patcher.start()
        self.addCleanup(patcher.stop)

    def inspect(self, *paths, emit=silent, **changes):
        self.discovery = Discovery(self.options(**changes), Cancellation(), emit)
        return self.discovery.inspect([self.site.url(path) for path in paths])

    def test_a_page_and_its_gallery_lead_to_the_same_file(self):
        for path in ("/single.html", "/gallery.html"):
            with self.subTest(path):
                (item,) = self.inspect(path, max_pages=5)
                self.assertEqual((item.url, item.direct), (self.site.url("/tiny.mp4"), True))

    def test_listing_a_video_never_starts_a_media_transfer(self):
        # Inspection should collect the URL even when a page asks to play it automatically.
        self.routes["/autoplay.html"] = page(
            '<title>Browse</title><video muted autoplay preload="auto" src="/tiny.mp4"></video>'
        )
        found = self.inspect("/autoplay.html")
        self.assertEqual([item.url for item in found], [self.site.url("/tiny.mp4")])
        self.assertEqual(self.discovery.errors, [])
        self.assertTrue(any(path == "/autoplay.html" for path, _ in self.site.requests))
        self.assertFalse(any(path == "/tiny.mp4" for path, _ in self.site.requests))

    def test_pages_that_link_to_each_other_end(self):
        self.routes["/a.html"] = page('<a rel="next" href="/b.html">Next</a>')
        self.routes["/b.html"] = page('<a rel="next" href="/a.html">Next</a>')
        lines = []
        self.assertEqual(self.inspect("/a.html", max_pages=10, emit=lambda k, **v: lines.append(v.get("message"))), [])
        self.assertEqual(sum(str(line).startswith("Inspecting") for line in lines), 2)

    def test_load_more_buttons_are_followed(self):
        self.routes["/more.html"] = page(
            '<div id="items"></div><button onclick="document.querySelector(\'#items\').innerHTML='
            "'<video src=/tiny.mp4></video>';this.remove()\">Load more</button>"
        )
        self.assertEqual([item.url for item in self.inspect("/more.html")], [self.site.url("/tiny.mp4")])

    def test_a_broken_link_does_not_hide_the_others(self):
        self.routes["/mixed.html"] = page(
            '<div class="card"><a href="/missing.html">Broken</a><a href="/single.html">Valid</a></div>'
        )
        self.assertEqual(len(self.inspect("/mixed.html")), 1)
        self.assertEqual(len(self.discovery.errors), 1)

    def test_pages_in_these_tests_reach_no_other_address(self):
        """The next test names a device on a home network. ::1 stands in for it here, because it can tell."""
        with socket.create_server(("::1", 0), family=socket.AF_INET6) as device:
            device.setblocking(False)  # accept() now fails unless somebody has connected.
            address = f"http://[::1]:{device.getsockname()[1]}/cam.mp4"
            self.routes["/page.html"] = page(f'<video src="{address}"></video>')
            self.assertEqual([item.url for item in self.inspect("/page.html")], [address])
            with self.assertRaises(BlockingIOError, msg="The browser asked another address for the video."):
                device.accept()

    def test_a_public_page_cannot_add_links_to_the_local_network(self):
        local = self.site.url("/tiny.mp4")
        listing = page(
            f'<video src="{local}"></video><video src="http://192.168.77.5/cam.mp4?key=demo-value-only"></video>'
            '<video src="http://media.example/open.mp4"></video>'
        )
        self.routes["/listing.html"] = listing
        self.discovery = Discovery(self.options(), Cancellation(), silent)
        found = self.discovery.inspect(["http://public.example/listing.html"])
        self.assertEqual([item.url for item in found], ["http://media.example/open.mp4"])
        self.assertEqual({error["url"] for error in self.discovery.errors}, {"http://public.example/listing.html"})
        messages = " ".join(error["message"] for error in self.discovery.errors)
        self.assertIn("127.0.0.1", messages)
        self.assertIn("192.168.77.5", messages)
        self.assertNotIn("demo-value-only", messages)
        # The same links are fine when the person typed a local address: the page's, or the file's own.
        self.assertEqual(len(self.inspect("/listing.html")), 3)
        self.assertEqual(self.discovery.errors, [])
        self.assertEqual([item.url for item in self.inspect("/tiny.mp4")], [local])

    def test_a_public_playlist_cannot_add_links_to_the_local_network(self):
        discovery = Discovery(self.options(), Cancellation(), silent)
        entries = [{"url": "http://192.168.77.5/a"}, {"url": "https://media.example/b"}]
        with patch.object(YoutubeDL, "extract_info", return_value={"entries": entries}):
            found = discovery.inspect(["https://public.example/list.m3u8"])
            self.assertEqual([item.url for item in found], ["https://media.example/b"])
            self.assertEqual(len(discovery.errors), 1)
            self.assertEqual(len(self.inspect("/list.m3u8")), 2)

    def test_a_link_with_a_password_does_not_hide_the_others(self):
        closed = "http://demo:demo-value-only@127.0.0.1:{port}"
        links = [
            f'<div class="card"><a href="{closed}/watch/closed">Closed</a></div>',
            '<div class="card"><a href="/watch/open">Open</a></div>',
            f'<a class="next" href="{closed}/more">Next</a>',
        ]
        clips = [f'<a href="{name}.mp4">{name}</a>' for name in ("/first", closed + "/one", closed + "/two", "/last")]
        self.routes["/links"] = lambda request: page("".join(links).replace("{port}", str(self.site.port)))
        self.routes["/clips"] = lambda request: page("".join(clips).replace("{port}", str(self.site.port)))
        self.routes["/watch/open"] = page('<video src="/open.mp4"></video>')
        items = self.inspect("/links", "/clips")
        errors = self.discovery.errors
        self.assertEqual([item.url.rpartition("/")[2] for item in items], ["open.mp4", "first.mp4", "last.mp4"])
        self.assertEqual([error["url"].rpartition("/")[2] for error in errors], ["links", "clips"], errors)
        for error in errors:
            self.assertIn("link with a name or password in it (127.0.0.1)", error["message"])
        self.assertNotIn("demo-value-only", json.dumps(errors))

    def test_a_refused_playlist_entry_does_not_hide_the_others(self):
        entries = [
            {"url": "https://media.example/one"},
            {"url": "https://demo:demo-value-only@media.example/two"},
            {"url": "https://[media.example/three"},
            {"url": "https://media.example/four"},
        ]
        discovery = Discovery(self.options(), Cancellation(), silent)
        with patch.object(YoutubeDL, "extract_info", return_value={"entries": entries}):
            items = discovery.inspect(["https://media.example/list.m3u8"])
        self.assertEqual([item.url for item in items], ["https://media.example/one", "https://media.example/four"])
        messages = [error["message"] for error in discovery.errors]
        self.assertEqual(len(messages), 2, messages)
        self.assertIn("name or password", messages[0])
        self.assertIn("cannot open", messages[1])

    def test_audio_links_are_found_on_a_page(self):
        for kind in ("flac", "aac"):
            data = make(self.tmp / ("audio." + kind), "-f", "lavfi", "-i", "sine=duration=0.3")
            self.routes["/audio." + kind] = (200, {}, data)
        self.routes["/audio.html"] = page('<a href="/audio.flac">FLAC</a><a href="/audio.aac">AAC</a>')
        found = {item.url for item in self.inspect("/audio.html", audio_only=True)}
        self.assertEqual(found, {self.site.url("/audio.flac"), self.site.url("/audio.aac")})


if __name__ == "__main__":
    unittest.main()
