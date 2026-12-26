"""Downloads: limits, failures, recovery and the files that reach the customer's folder."""

import json
import os
import signal
import subprocess
import sys
import unittest
from pathlib import Path
from unittest import mock

import requests
import yt_dlp

from videoshadows.discovery import Discovery
from videoshadows.downloader import Downloader, format_selector
from videoshadows.engine import run_queue
from videoshadows.library import verify
from videoshadows.models import Candidate, Options, normalize_url
from videoshadows.runtime import Cancellation, Cancelled, media_probe

from .support import ENGINE, Site, TempCase, make, needs_ffmpeg, silent, video


def response(chunks, status=200, headers=None):
    fake = mock.MagicMock()
    fake.status_code, fake.headers = status, headers or {}
    fake.iter_content.return_value = chunks
    fake.__enter__.return_value = fake
    return fake


class OptionTests(TempCase):
    def test_addresses_are_normalized_and_unsafe_ones_refused(self):
        self.assertEqual(normalize_url("HTTPS://EXAMPLE.com/a?x=1#top"), "https://example.com/a?x=1")
        for url in ("file:///tmp/a", "https://name:word@example.com/a"):
            with self.subTest(url), self.assertRaises(ValueError):
                normalize_url(url)

    def test_invalid_options_are_refused(self):
        nan, inf = float("nan"), float("inf")
        for changes in (
            {"max_pages": 0},
            {"cooldown": 0},
            {"segment_start": 10, "segment_end": 5},
            {"container": "exe"},
            {"cooldown": nan},
            {"segment_start": 0, "segment_end": inf},
            {"rate_limit": nan},
        ):
            with self.subTest(changes), self.assertRaises(ValueError):
                self.options(**changes).validate()

    def test_quality_never_exceeds_the_ceiling(self):
        only = {
            "format_id": "1080",
            "url": "https://example.com/video.mp4",
            "height": 1080,
            "width": 1920,
            "ext": "mp4",
            "vcodec": "avc1",
            "acodec": "mp4a",
            "protocol": "https",
        }
        for container in ("mp4", "webm", "native"):
            selector = format_selector(self.options(quality="720", container=container))
            info = {"id": "fixture", "title": "Fixture", "extractor": "fixture", "formats": [dict(only)]}
            with self.subTest(container), yt_dlp.YoutubeDL({"quiet": True, "format": selector}) as ydl:
                with self.assertRaises((yt_dlp.utils.DownloadError, yt_dlp.utils.ExtractorError)):
                    ydl.process_ie_result(info, download=False)

    def test_webm_is_merged_as_webm(self):
        downloader = Downloader(self.options(container="webm"), Cancellation(), silent)
        with mock.patch("yt_dlp.YoutubeDL") as made:
            made.return_value.__enter__.return_value.extract_info.return_value = {}
            with self.assertRaises(ValueError):
                downloader._ytdlp_inline(Candidate("https://example.com/video"), self.tmp)
        self.assertEqual(made.call_args.args[0]["merge_output_format"], "webm")


class FailureTests(TempCase):
    """No network: every response is made here."""

    def download(self, job, replies=(), cancel=None, **changes):
        with mock.patch("requests.Session.get", side_effect=list(replies)) as self.get:
            return Downloader(self.options(**changes), cancel or Cancellation(), silent).download(
                job, Candidate("https://example.com/a.mp4", direct=True)
            )

    def test_a_web_page_is_not_saved_as_video(self):
        with self.assertRaises((ValueError, RuntimeError)):
            self.download("page", [response(iter([b"<html>Bad</html>" * 10000]))])
        self.assertFalse((self.tmp / "media/Shadow Studio page").exists())

    def test_a_lost_connection_leaves_only_a_partial(self):
        def cut_off():
            yield b"x" * 131072
            raise requests.ConnectionError("Disconnected")

        with self.assertRaises(requests.ConnectionError):
            self.download("cut", [response(cut_off())])
        self.assertFalse((self.tmp / "media/Shadow Studio cut").exists())
        self.assertTrue((self.tmp / "media/.videoshadows-staging/cut/work/direct.part").exists())

    def test_a_stopped_job_sends_nothing(self):
        cancel = Cancellation()
        cancel.event.set()
        with self.assertRaises(Cancelled):
            self.download("stopped", cancel=cancel)
        self.get.assert_not_called()
        self.assertFalse((self.tmp / "media/Shadow Studio stopped").exists())

    def test_low_space_sends_nothing(self):
        free = mock.Mock(free=10)
        with mock.patch("shutil.disk_usage", return_value=free), self.assertRaisesRegex(OSError, "Free space"):
            self.download("space", min_free_bytes=100)
        self.get.assert_not_called()

    @needs_ffmpeg
    def test_a_busy_server_is_retried_when_it_asks(self):
        busy, good = response(iter([]), 429, {"Retry-After": "7"}), response(iter([video()]))
        cancel = Cancellation()
        with mock.patch.object(cancel, "wait") as wait:
            self.assertTrue(Path(self.download("busy", [busy, good], cancel, retries=1)).is_dir())
        wait.assert_called_once_with(7)
        busy.__exit__.assert_called_once()

    def test_the_queue_reports_a_failure(self):
        store = self.store()
        self.add(store)
        events = []
        with (
            mock.patch("videoshadows.engine.Downloader.download", side_effect=ValueError("fixture")),
            mock.patch.object(Cancellation, "wait"),
        ):
            status = run_queue(store.path, Cancellation(), lambda kind, **data: events.append((kind, data)))
        self.assertEqual((status, events[-1][1]["status"], store.rows()[0]["status"]), ("failed",) * 3)


PUBLISH_THEN_DIE = """
import os, signal, sys
from pathlib import Path
from videoshadows import publication
from videoshadows.engine import run_queue
from videoshadows.runtime import BUNDLE_PREFIX, Cancellation

def publish_then_die(rename):
    def commit(source, target, **kwargs):
        rename(source, target, **kwargs)
        if Path(target).name.startswith(BUNDLE_PREFIX):
            os.kill(os.getpid(), signal.SIGKILL)
    return commit


os.rename = publish_then_die(os.rename)
publication._rename_new = publish_then_die(publication._rename_new)
run_queue(sys.argv[1], Cancellation(), lambda *a, **k: None)
"""


@needs_ffmpeg
class MediaTests(TempCase):
    def setUp(self):
        super().setUp()
        self.routes = {"/tiny.mp4": (200, {"Content-Type": "video/mp4"}, video())}
        self.site = Site(self, self.routes)
        self.folder = self.tmp / "media"

    def serve(self, name, *arguments):
        self.routes["/" + name] = (200, {}, make(self.tmp / name, *arguments))
        return name

    def fetch(self, job, name="tiny.mp4", emit=silent, title="", **changes):
        candidate = Candidate(self.site.url("/" + name), title=title, direct=True)
        return Path(Downloader(self.options(**changes), Cancellation(), emit).download(job, candidate))

    def manifest(self, bundle):
        return json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))

    def test_a_direct_file_is_saved_unchanged_and_only_once(self):
        kinds = []
        bundle = self.fetch("once", emit=lambda kind, **data: kinds.append(kind))
        self.assertEqual((bundle / self.manifest(bundle)["files"][0]["name"]).read_bytes(), video())
        self.assertIn("progress", kinds)
        self.assertEqual(self.fetch("once"), bundle)
        self.assertEqual(len(list(self.folder.glob("Shadow Studio *"))), 1)

    def test_a_direct_link_keeps_the_name_of_its_file(self):
        names = {
            "Harbor.mp4": ("Harbor", "Harbor.mp4"),
            "My%20Trip.MP4": ("My Trip", "My Trip.mp4"),
            "caf%C3%A9.v2.mp4": ("caf\u00e9.v2", "caf\u00e9.v2.mp4"),
            "..%2F..%2FUp%00Here.mp4": ("../../Up\0Here", "_.._Up_Here.mp4"),
            "CON.mp4": ("CON", "media-CON.mp4"),
            ".mp4": ("", "media.mp4"),
        }
        for number, (link, (title, saved)) in enumerate(names.items()):
            with self.subTest(link):
                self.routes["/films/" + link] = self.routes["/tiny.mp4"]
                discovery = Discovery(self.options(), Cancellation(), silent)
                [found] = discovery.inspect([self.site.url("/films/" + link)])
                self.assertEqual((found.title, found.direct), (title, True))
                bundle = Path(Downloader(self.options(), Cancellation(), silent).download(f"name{number}", found))
                self.assertEqual(bundle.parent, self.folder)
                self.assertEqual({path.name for path in bundle.iterdir()}, {saved, "manifest.json"})

    def test_an_unknown_folder_is_never_replaced(self):
        existing = self.folder / "Shadow Studio job"
        existing.mkdir(parents=True)
        (existing / "keep.txt").write_text("keep")
        with self.assertRaises(FileExistsError):
            self.fetch("job")
        self.assertEqual((existing / "keep.txt").read_text(), "keep")

    def test_a_file_over_the_limit_is_not_kept(self):
        with self.assertRaises(ValueError):
            self.fetch("large", max_bytes=10)
        self.assertFalse((self.folder / "Shadow Studio large").exists())

    def test_a_still_image_is_not_a_video(self):
        image = self.tmp / "fake.mp4"
        picture = ["-f", "lavfi", "-i", "color=c=red:s=32x32", "-frames:v", "1", "-c:v", "png", "-f", "image2"]
        make(image, *picture)
        with self.assertRaisesRegex(ValueError, "still image"):
            media_probe(image, Cancellation())

    def test_audio_formats_and_exact_ranges(self):
        self.serve("tone.wav", "-f", "lavfi", "-i", "sine=duration=2")
        for kind in ("mp3", "m4a", "flac", "wav", "opus"):
            with self.subTest(kind):
                bundle = self.fetch(
                    kind,
                    "tone.wav",
                    audio_only=True,
                    audio_format=kind,
                    segment_start=0.3,
                    segment_end=1.3,
                    accurate_range=True,
                )
                manifest = self.manifest(bundle)
                self.assertTrue(manifest["files"][0]["name"].endswith("." + kind))
                self.assertAlmostEqual(float(manifest["duration"]), 1, delta=0.15)

    def test_webm_and_quicktime_keep_their_type(self):
        self.serve("video.webm", "-f", "lavfi", "-i", "color=c=blue:s=64x64:d=1", "-c:v", "libvpx-vp9")
        self.serve("clip.mov", "-f", "lavfi", "-i", "color=c=blue:s=64x64:d=1", "-c:v", "qtrle")
        webm = self.fetch("webm", "video.webm", container="webm")
        name = self.manifest(webm)["files"][0]["name"]
        self.assertTrue(name.endswith(".webm"))
        self.assertEqual(media_probe(webm / name, Cancellation())["streams"][0]["codec_name"], "vp9")
        movie = self.fetch("mov", "clip.mov", title="QuickTime sample")
        self.assertEqual(self.manifest(movie)["files"][0]["name"], "QuickTime sample.mov")

    def test_the_editing_preset_makes_h264_and_keeps_the_title(self):
        bundle = self.fetch("edit", title="日本語 🎬", editing_compatible=True)
        manifest = self.manifest(bundle)
        stream = media_probe(bundle / manifest["files"][0]["name"], Cancellation())["streams"][0]
        self.assertEqual((stream["codec_name"], stream["pix_fmt"]), ("h264", "yuv420p"))
        self.assertEqual(manifest["title"], "日本語 🎬")

    def test_a_published_download_survives_a_kill_without_a_second_transfer(self):
        store = self.store()
        job_id, _ = store.add(Candidate(self.site.url("/tiny.mp4"), direct=True), self.options())
        env = {**os.environ, "PYTHONPATH": str(ENGINE)}
        command = [sys.executable, "-B", "-c", PUBLISH_THEN_DIE, str(store.path)]
        killed = subprocess.run(command, env=env, capture_output=True, timeout=120)
        self.assertEqual(killed.returncode, -signal.SIGKILL, killed.stderr.decode()[-2000:])
        del self.routes["/tiny.mp4"]
        with mock.patch.object(Cancellation, "wait"):
            self.assertEqual(run_queue(store.path, Cancellation(), silent), "completed")
        job = store.rows()[0]
        self.assertEqual((job["status"], job["output"]), ("completed", str(self.folder / ("Shadow Studio " + job_id))))
        self.assertTrue(verify(job, Cancellation())["ok"])
        self.assertFalse((self.folder / ".videoshadows-staging" / job_id).exists())

    def test_a_changed_download_is_not_adopted_and_partials_stay(self):
        store = self.store()
        job_id, _ = store.add(Candidate(self.site.url("/tiny.mp4"), direct=True), self.options())
        self.assertEqual(store.claim("old")["id"], job_id)
        bundle = self.fetch(job_id)
        partial = self.folder / ".videoshadows-staging" / job_id / "work/direct.part"
        partial.parent.mkdir(parents=True)
        partial.write_bytes(b"partial")
        media = next(bundle.glob("*.mp4"))
        media.write_bytes(media.read_bytes() + b"x")
        with mock.patch("videoshadows.storage.psutil.Process", side_effect=ProcessLookupError):
            self.assertEqual(store.recover(), 1)
        job = store.rows()[0]
        self.assertEqual((job["status"], job["output"]), ("cancelled", ""))
        self.assertTrue(partial.exists() and media.exists())

    def test_a_verified_download_from_an_earlier_version_is_reused(self):
        for index, prefix in enumerate(("VideoShadows-", "VideoBot-")):
            with self.subTest(prefix):
                job = f"old{index}"
                first = self.fetch(job)
                renamed = first.with_name(prefix + job)
                first.rename(renamed)
                self.assertEqual(self.fetch(job), renamed)
                self.assertFalse(first.exists())


class DefaultTests(unittest.TestCase):
    def test_sign_in_choices_are_not_part_of_saved_options(self):
        saved = Options(cookie_browser="firefox", cookie_file="/tmp/cookies.txt").public_dict()
        self.assertFalse({"cookie_browser", "cookie_file"} & saved.keys())


if __name__ == "__main__":
    unittest.main()
