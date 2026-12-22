"""Finding media on pages."""

import json
import unittest

from videoshadows.discovery import SCAN, Discovery, is_native, origin_key
from videoshadows.runtime import Cancellation

from .support import Site, TempCase, make, needs_browser, needs_ffmpeg, page, silent, video


class AddressTests(unittest.TestCase):
    def test_an_origin_includes_scheme_and_port(self):
        self.assertEqual(origin_key("https://example.com/a"), origin_key("https://example.com:443/b"))
        self.assertNotEqual(origin_key("https://example.com/a"), origin_key("http://example.com/a"))
        self.assertNotEqual(origin_key("http://example.com:443/a"), origin_key("https://example.com/a"))
        self.assertNotEqual(origin_key("https://example.com:444/a"), origin_key("https://example.com/a"))
        self.assertTrue(is_native("https://www.youtube.com/embed/abcdefghijk"))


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

    def inspect(self, *paths, emit=silent, **changes):
        self.discovery = Discovery(self.options(**changes), Cancellation(), emit)
        return self.discovery.inspect([self.site.url(path) for path in paths])

    def test_a_page_and_its_gallery_lead_to_the_same_file(self):
        for path in ("/single.html", "/gallery.html"):
            with self.subTest(path):
                (item,) = self.inspect(path, max_pages=5)
                self.assertEqual((item.url, item.direct), (self.site.url("/tiny.mp4"), True))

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

    def test_audio_links_are_found_on_a_page(self):
        for kind in ("flac", "aac"):
            data = make(self.tmp / ("audio." + kind), "-f", "lavfi", "-i", "sine=duration=0.3")
            self.routes["/audio." + kind] = (200, {}, data)
        self.routes["/audio.html"] = page('<a href="/audio.flac">FLAC</a><a href="/audio.aac">AAC</a>')
        found = {item.url for item in self.inspect("/audio.html", audio_only=True)}
        self.assertEqual(found, {self.site.url("/audio.flac"), self.site.url("/audio.aac")})


if __name__ == "__main__":
    unittest.main()
