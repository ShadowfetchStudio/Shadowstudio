"""Erasing removed history, checked in the bytes of the library files."""

import time
import unittest

from videoshadows.runtime import STAGING_DIR
from videoshadows.storage import Store

from .support import Bridge, Site, TempCase

MARKER = "erasemarker"


class EraseTests(TempCase):
    def setUp(self):
        super().setUp()
        self.path = self.tmp / "queue.sqlite3"
        store = Store(self.path)
        self.gone = self.add(store, f"https://example.org/{MARKER}?key={MARKER}", "completed")
        self.kept = self.add(store, "https://example.org/kept", "completed")
        for job, word in ((self.gone, MARKER), (self.kept, "harbor")):
            with store.db:
                store.db.execute(
                    "INSERT INTO transcripts VALUES(?,?,?,?,?,1)", (job, '{"text":"%s"}' % word, word, "tiny", "en")
                )
                store.db.executemany(
                    "INSERT INTO transcript_segments VALUES(?,?,?,?,?)",
                    [(job, n, n, n + 1, f"{word} line {n}") for n in range(300)],
                )
            store.set_setting("markers:" + job, [0, 1])
            store.set_setting("excerpts:" + job, [{"name": word, "start": 0, "end": 1}])
        store.close()
        self.media = self.tmp / "media"
        self.partial = self.media / STAGING_DIR / self.gone
        self.partial.mkdir(parents=True)
        (self.partial / "direct.part").write_bytes(b"x")
        self.finished = self.media / ("VideoShadows-" + self.gone)
        self.finished.mkdir()
        (self.finished / "clip.mp4").write_bytes(b"media")

    def found(self):
        return [p.name for p in self.tmp.glob("queue.sqlite3*") if MARKER.encode() in p.read_bytes()]

    def test_erase_leaves_no_trace_of_removed_items_only(self):
        self.assertEqual(self.found(), ["queue.sqlite3"])
        bridge = Bridge(self, "--db", self.path)
        bridge.ok("hello")
        self.assertEqual(bridge.ok("jobs.erase")["count"], 0)
        bridge.ok("jobs.remove", ids=[self.gone])
        bridge.ok("jobs.restore", ids=[self.gone])
        self.assertEqual(len(bridge.ok("transcripts.search", query=MARKER)["results"]), 200)
        bridge.ok("jobs.remove", ids=[self.gone])
        self.assertTrue(self.found())
        self.assertEqual(bridge.ok("jobs.erase")["count"], 1)
        self.assertEqual(self.found(), [])
        jobs = bridge.ok("jobs.list", include_removed=True)["jobs"]
        self.assertEqual([job["id"] for job in jobs], [self.kept])
        self.assertEqual(len(bridge.ok("transcripts.search", query="harbor", words=True)["results"]), 200)
        self.assertEqual(bridge.ok("media.info", id=self.kept)["markers"], [0, 1])
        backup = self.tmp / "after.backup"
        bridge.ok("backup.create", path=str(backup))
        bridge.close()
        self.assertEqual(self.found(), [])
        self.assertNotIn(MARKER.encode(), backup.read_bytes())
        store = Store(self.path)
        self.addCleanup(store.close)
        self.assertEqual(store.setting("excerpts:" + self.gone, "none"), "none")
        self.assertFalse(self.partial.exists())
        self.assertTrue((self.finished / "clip.mp4").exists())

    def test_erase_waits_until_nothing_is_running(self):
        def slow(_request):
            time.sleep(3)
            return 200, {}, b""

        site = Site(self, {"/page": slow})
        bridge = Bridge(self, "--db", self.path)
        bridge.ok("hello")
        bridge.ok("jobs.remove", ids=[self.gone])
        bridge.ok("inspect", urls=[site.url("/page")])
        self.assertEqual(bridge.error("jobs.erase")["code"], "busy")
        self.assertEqual(len(bridge.ok("jobs.list", include_removed=True)["jobs"]), 2)

    def test_an_item_running_elsewhere_is_not_erased(self):
        store = Store(self.path)
        self.addCleanup(store.close)
        store.remove([self.gone])
        with store.db:
            store.db.execute("UPDATE jobs SET status='running' WHERE id=?", (self.gone,))
        self.assertEqual(store.erase_removed(), 0)
        self.assertEqual(len(store.rows(include_removed=True)), 2)


if __name__ == "__main__":
    unittest.main()
