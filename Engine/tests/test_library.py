"""Saved items: verification, clips, transcripts, relinking, collections and cleanup of partial files."""

import json
import shutil
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from videoshadows.library import bundle_files, export_library, read_safe_json, verify
from videoshadows.maintenance import staging
from videoshadows.media_tools import clip_progress, create_clip, file_record, relink, save_transcript, transcribe
from videoshadows.models import Candidate
from videoshadows.recovery import export_collection, import_bundles
from videoshadows.runtime import Cancellation, Cancelled, job_staging

from .support import TempCase, needs_ffmpeg, silent, video


class FileTests(TempCase):
    def test_links_and_oversized_records_are_refused(self):
        target = self.tmp / "real.json"
        target.write_text('{"job_id":"abc","files":[]}')
        link = self.tmp / "manifest.json"
        link.symlink_to(target)
        with self.assertRaisesRegex(ValueError, "Unsafe"):
            read_safe_json(link, 1024)
        with self.assertRaisesRegex(ValueError, "Unsafe"):
            bundle_files({"id": "abc", "output": str(self.tmp)})
        target.write_text("x" * 2048)
        with self.assertRaisesRegex(ValueError, "Unsafe"):
            read_safe_json(target, 1024)

    def test_clip_progress(self):
        progress = self.tmp / "progress"
        self.assertIsNone(clip_progress(progress, 10))
        progress.write_text("out_time_us=2500000\nprogress=continue\nout_time_us=5000000\n")
        self.assertEqual(clip_progress(progress, 10), 50)
        progress.write_text("out_time_us=N/A\n")
        self.assertIsNone(clip_progress(progress, 10))

    def test_cleanup_removes_only_this_job_s_partials(self):
        store = self.store()
        job = self.add(store)
        media = self.tmp / "media"
        partial, other = media / ".videoshadows-staging" / job, media / ".videoshadows-staging/other"
        done = media / ("VideoShadows-" + job)
        for folder in (partial, other, done):
            folder.mkdir(parents=True)
            (folder / "file").write_bytes(b"123")
        self.assertEqual(staging(store, [job])[0]["bytes"], 3)
        self.assertTrue(partial.exists())
        store.claim("worker")
        with self.assertRaises(ValueError):
            staging(store, [job], delete=True)
        self.assertTrue(partial.exists())
        store.interrupt_owner("worker")
        staging(store, [job], delete=True)
        self.assertFalse(partial.exists())
        self.assertTrue((other / "file").exists() and (done / "file").exists())

    def test_videobot_partials_are_resumed_and_cleaned(self):
        store = self.store()
        job = self.add(store)
        media = self.tmp / "media"
        old = media / ".videobot-staging" / job
        old.mkdir(parents=True)
        (old / "x.part").write_bytes(b"y" * 10)
        self.assertEqual(job_staging(media, job), old)
        self.assertEqual(job_staging(media, "new"), media / ".videoshadows-staging/new")
        self.assertEqual([item["bytes"] for item in staging(store, [job])], [10])
        staging(store, [job], delete=True)
        self.assertFalse(old.exists())


@needs_ffmpeg
class SavedTests(TempCase):
    def setUp(self):
        super().setUp()
        self.db = self.store()
        self.id = self.add(self.db)
        self.db.claim("fixture")
        # A folder from an earlier version: everything below must keep working with it.
        self.bundle = self.tmp / "media" / ("VideoShadows-" + self.id)
        self.bundle.mkdir(parents=True)
        (self.bundle / "fixture.mp4").write_bytes(video())
        self.record = file_record(self.bundle / "fixture.mp4", Cancellation())
        manifest = {
            "schema": 1,
            "job_id": self.id,
            "options": self.options().public_dict(),
            "files": [self.record],
            "source_url": "https://example.org/video",
            "title": "=Formula",
        }
        (self.bundle / "manifest.json").write_text(json.dumps(manifest))
        self.db.finish(self.id, "fixture", "completed", output=str(self.bundle))
        self.job = self.row(self.id)

    def row(self, job_id, store=None):
        return next(row for row in (store or self.db).rows() if row["id"] == job_id)

    def transcript(self, text, cancel=None, digest="abc", **changes):
        lines = [{"start": 0.1, "end": 0.5, "text": text}]
        return save_transcript(self.db, self.job, lines, "tiny", "en", digest, cancel or Cancellation(), **changes)

    def clip(self, start, end, cancel=None):
        return create_clip(self.db, self.id, start, end, self.tmp / "clips", cancel or Cancellation(), silent)

    def relink(self, root):
        return relink(self.db, [self.id], root, Cancellation(), silent)[0]

    def test_a_changed_file_fails_verification_and_exports_are_safe_to_open(self):
        self.assertTrue(verify(self.job, Cancellation())["ok"])
        export_library([self.job], self.tmp / "library.csv")
        self.assertIn("'=Formula", (self.tmp / "library.csv").read_text())
        (self.bundle / "fixture.mp4").write_bytes(b"changed")
        self.assertFalse(verify(self.job, Cancellation())["ok"])

    def test_a_clip_is_a_new_verified_item(self):
        clip = self.row(self.clip(0.2, 0.7)["job_id"])
        self.assertTrue(verify(clip, Cancellation())["ok"])
        manifest = json.loads((Path(clip["output"]) / "manifest.json").read_text())
        self.assertEqual(manifest["derived_from"]["job_id"], self.id)
        self.assertAlmostEqual(manifest["duration"], 0.5)
        self.assertEqual((self.bundle / "fixture.mp4").read_bytes(), video())
        for start, end in ((1, 0), (0, 10), (float("nan"), 1)):
            with self.subTest(start=start, end=end), self.assertRaises(ValueError):
                self.clip(start, end)
        self.assertEqual(len(self.db.rows()), 2)

    def test_stopped_work_leaves_nothing(self):
        cancel = Cancellation()
        cancel.event.set()
        with self.assertRaises(Cancelled):
            self.clip(0, 0.5, cancel)
        with self.assertRaises(Cancelled):
            self.transcript("Do not index", cancel)
        self.assertIsNone(self.db.transcript(self.id))
        self.assertEqual(list(self.bundle.glob("*transcript*")), [])
        self.assertEqual(len(self.db.rows()), 1)

    def test_transcripts_are_replaced_searched_and_follow_removal(self):
        first, second = self.transcript("old phrase"), self.transcript("new 100% Straße")
        self.assertTrue(Path(first).is_dir() and Path(second).is_dir())
        self.assertFalse(self.db.search_transcripts("old"))
        self.assertEqual(self.db.search_transcripts("100%")[0]["start"], 0.1)
        self.assertTrue(self.db.search_transcripts("STRASSE"))
        self.assertTrue(self.db.search_transcripts("new", words=True))
        self.assertFalse(self.db.search_transcripts("ne", words=True))
        self.assertFalse(self.db.search_transcripts("' OR 1=1 --"))
        self.db.remove([self.id])
        self.assertFalse(self.db.search_transcripts("new"))
        self.db.restore([self.id])
        self.assertEqual(len(self.db.search_transcripts("new")), 1)

    def test_transcription_reserves_pcm_space_before_and_during_decode(self):
        enough = SimpleNamespace(free=2048 * 1024**2)
        low = SimpleNamespace(free=620 * 1024**2)
        nearly_full = SimpleNamespace(free=511 * 1024**2)

        def decode(*args, guard, **kwargs):
            guard()

        for download, readings, calls in [
            (False, [low], 0), (True, [low], 0), (True, [enough, low], 0),
            (False, [enough, enough, nearly_full], 1)
        ]:
            with (
                self.subTest(download=download, free=[r.free for r in readings]),
                mock.patch("videoshadows.media_tools.media_probe", return_value={"format": {"duration": "3600"}}),
                mock.patch("videoshadows.media_tools.shutil.disk_usage", side_effect=readings),
                mock.patch("videoshadows.media_tools.speech_model_class"),
                mock.patch("videoshadows.media_tools.run_checked", side_effect=decode) as run,
            ):
                with self.assertRaisesRegex(OSError, "512 MiB"):
                    transcribe(self.db, self.id, "tiny", download, Cancellation(), silent)
                self.assertEqual(run.call_count, calls)
                self.assertFalse(list(self.db.path.parent.glob(".speech-pcm-*")))
                self.assertIsNone(self.db.transcript(self.id))

    def test_transcription_refuses_unbounded_duration(self):
        for duration in ("nan", "inf", "-1", "0"):
            with mock.patch("videoshadows.media_tools.media_probe", return_value={"format": {"duration": duration}}):
                with self.assertRaisesRegex(ValueError, "duration"):
                    transcribe(self.db, self.id, "tiny", False, Cancellation(), silent)

    def test_transcription_stays_offline_unless_allowed_and_failure_keeps_the_old_text(self):
        spoken = SimpleNamespace(start=0, end=0.5, text="spoken words")
        engine = SimpleNamespace(
            transcribe=lambda *a, **k: (iter([spoken]), SimpleNamespace(duration=1, language="en"))
        )
        model = mock.Mock(return_value=engine)
        with (
            mock.patch("videoshadows.media_tools.media_probe", return_value={"format": {"duration": "1"}}),
            mock.patch.dict(sys.modules, {"faster_whisper": SimpleNamespace(WhisperModel=model)}),
        ):
            result = transcribe(self.db, self.id, "tiny", False, Cancellation(), silent)
            self.assertEqual(result["segments"], 1)
            self.assertIs(model.call_args.kwargs["local_files_only"], True)
            before = self.db.transcript(self.id)
            model.side_effect = RuntimeError("no model")
            with self.assertRaises(RuntimeError):
                transcribe(self.db, self.id, "tiny", False, Cancellation(), silent)
        self.assertEqual(self.db.transcript(self.id), before)

    def test_a_moved_item_is_found_beside_damaged_records(self):
        transcript = self.transcript("Earth")
        for index, damaged in enumerate(('{"job_id":[]}', '{"job_id":{}}', "[" * 5000 + "]" * 5000)):
            with self.subTest(index):
                root = self.tmp / f"drive-{index}"
                (root / "unrelated").mkdir(parents=True)
                (root / "unrelated/manifest.json").write_text(damaged)
                moved = root / "renamed"
                shutil.move(self.row(self.id)["output"], moved)
                self.assertTrue(self.relink(root)["ok"])
                self.assertEqual(self.row(self.id)["output"], str(moved))
                self.assertTrue(verify(self.row(self.id), Cancellation())["ok"])
                self.assertTrue((moved / Path(transcript).name / "transcript.vtt").is_file())
                self.assertEqual((root / "unrelated/manifest.json").read_text(), damaged)

    def test_unsafe_relinks_change_nothing(self):
        copies = self.tmp / "copies"
        for name in ("one", "two"):
            shutil.copytree(self.bundle, copies / name)
        self.assertFalse(self.relink(copies)["ok"], "two copies are ambiguous")
        self.transcript("Review")
        self.assertIn("transcript", self.relink(copies / "one")["error"])
        (copies / "one/fixture.mp4").write_bytes(b"corrupt")
        self.assertFalse(self.relink(copies / "one")["ok"])
        path = copies / "two/manifest.json"
        manifest = json.loads(path.read_text())
        manifest["options"]["quality"] = "720"
        path.write_text(json.dumps(manifest))
        self.assertFalse(self.relink(copies / "two")["ok"])
        self.assertEqual(self.row(self.id)["output"], str(self.bundle))

    def test_a_collection_moves_to_another_library(self):
        self.transcript("Reviewed quotation", digest=self.record["sha256"], machine_generated=False)
        self.db.set_setting("excerpts:" + self.id, [{"name": "Quote", "start": 0.1, "end": 0.4}])
        export_collection(self.db, [self.id], self.tmp / "collection", Cancellation(), silent)
        other = self.store("other.sqlite3")
        for _ in range(2):
            results = import_bundles(other, self.tmp / "collection", Cancellation(), silent)
            self.assertTrue(results and all(item["ok"] for item in results))
        self.assertEqual(len(other.rows()), 1)
        self.assertIs(other.transcript(self.id)["machine_generated"], False)
        self.assertEqual(other.setting("excerpts:" + self.id)[0]["name"], "Quote")

    def test_a_clip_that_could_not_be_recorded_can_be_imported(self):
        with self.db.db:
            self.db.db.execute(
                "CREATE TRIGGER fail_clip BEFORE INSERT ON jobs WHEN NEW.identity LIKE 'clip:%' "
                "BEGIN SELECT RAISE(ABORT, 'test'); END"
            )
        with self.assertRaisesRegex(RuntimeError, "retained"):
            self.clip(0.1, 0.5)
        with self.db.db:
            self.db.db.execute("DROP TRIGGER fail_clip")
        self.assertTrue(all(r["ok"] for r in import_bundles(self.db, self.tmp / "clips", Cancellation(), silent)))
        self.assertEqual(len(self.db.rows()), 2)

    def test_a_wrong_transcript_is_not_imported(self):
        path = Path(self.transcript("Test", digest=self.record["sha256"])) / "transcript.json"
        original = json.loads(path.read_text())
        other = self.store("import.sqlite3")
        for wrong in ({"media_sha256": "wrong"}, {"segments": [{"start": -1, "end": 2, "text": "Bad"}]}):
            path.write_text(json.dumps({**original, **wrong}))
            with self.subTest(wrong):
                self.assertFalse(import_bundles(other, self.bundle, Cancellation(), silent)[0]["ok"])
                self.assertFalse(list(other.rows()))
        path.write_text(json.dumps(original))
        self.assertTrue(import_bundles(other, self.bundle, Cancellation(), silent)[0]["ok"])


class IdentityTests(TempCase):
    def test_the_same_file_name_on_two_pages_is_two_items(self):
        store = self.store()
        first, second = (
            Candidate(f"https://example.org/{page}/master.m3u8", extractor="Generic", media_id="master")
            for page in "ab"
        )
        self.assertTrue(store.add(first, self.options())[1])
        self.assertTrue(store.add(second, self.options())[1])
        self.assertFalse(store.add(first, self.options())[1])


if __name__ == "__main__":
    unittest.main()
