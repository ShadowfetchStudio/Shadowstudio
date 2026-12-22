"""SS-065. Preview images reach the app whole. Text stays limited."""

import base64
import os
import unittest

from videoshadows.models import Candidate
from videoshadows.runtime import redact

from .support import Bridge, Site, TempCase


class PreviewTests(TempCase):
    def setUp(self):
        super().setUp()
        self.image = os.urandom(300_000)
        limit = 2 * 1024 * 1024
        kind = {"Content-Type": "image/jpeg; note=" + "x" * 9000}
        site = Site(
            self,
            {
                "/a.jpg": (200, kind, self.image),
                "/most.jpg": (200, {"Content-Type": "image/jpeg"}, bytes(limit)),
                "/more.jpg": (200, {"Content-Type": "image/jpeg"}, bytes(limit + 1)),
            },
        )
        store = self.store()
        self.jobs = {}
        for name in ("a", "most", "more"):
            candidate = Candidate(
                "https://example.org/" + name,
                title="t" * 9000,
                thumbnail=site.url(f"/{name}.jpg?token=demo-value-only"),
            )
            self.jobs[name], _ = store.add(candidate, self.options())
        self.bridge = Bridge(self, "--db", store.path)
        self.bridge.ok("hello")

    def preview(self, name):
        return self.bridge.ok("thumbnail", ref=self.jobs[name])

    def test_a_large_image_arrives_whole(self):
        reply = self.preview("a")
        self.assertEqual(base64.b64decode(reply["data"]), self.image)
        self.assertLessEqual(len(reply["type"]), 100)

    def test_an_image_has_its_own_limit(self):
        self.assertEqual(len(base64.b64decode(self.preview("most")["data"])), 2 * 1024 * 1024)
        self.assertEqual(self.preview("more")["data"], "")

    def test_text_stays_limited(self):
        self.assertEqual(len(redact("x" * 9000)), 4000)
        for job in self.bridge.ok("jobs.list")["jobs"]:
            self.assertLessEqual(len(job["title"]), 4000)


if __name__ == "__main__":
    unittest.main()
