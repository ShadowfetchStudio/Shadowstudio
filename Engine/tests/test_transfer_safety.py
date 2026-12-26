"""Offline transfer boundaries. Every response, worker and media probe below is synthetic."""

import hashlib
import json
import os
from contextlib import ExitStack, contextmanager
from pathlib import Path
import tempfile
import unittest
from unittest import mock

from videoshadows import downloader, publication
from videoshadows.library import verify
from videoshadows.models import Candidate, Options
from videoshadows.runtime import Cancellation, Cancelled, discard_staging


def inventory(folder):
    def entry(path):
        if path.is_symlink():
            return ("link", os.readlink(path))
        if path.is_dir():
            return ("directory", path.stat().st_ino)
        return ("file", path.stat().st_ino, hashlib.sha256(path.read_bytes()).hexdigest())

    return {str(p.relative_to(folder)): entry(p) for p in folder.rglob("*")}


class TransferSafetyTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="studio-transfer-")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.stage = self.root / ".videoshadows-staging/job"
        self.work = self.stage / "work"
        self.work.mkdir(parents=True)
        self.final = self.root / "Shadow Studio job"
        self.other = self.root / "Sibling"
        (self.other / "ready").mkdir(parents=True)
        (self.other / "ready/keep.txt").write_bytes(b"an unrelated note")
        (self.other / "work").mkdir()
        self.prior = inventory(self.other)
        self.body = b"eight 01"
        self.options = Options(destination=str(self.root), min_free_bytes=1, retries=0, embed_metadata=False)
        self.item = Candidate("https://example.invalid/file", title="Report", direct=True)
        self.probe = {"format": {"format_name": "mp4"}, "streams": [{"codec_type": "video", "height": 240}]}
        self.cancel = Cancellation()
        self.response = mock.MagicMock()
        self.response.__enter__.return_value = self.response
        self.response.status_code = 200
        self.response.headers = {"Content-Length": str(len(self.body))}
        self.response.iter_content.return_value = [self.body]
        self.enterContext(mock.patch("shutil.which", return_value="unused"))
        self.get = self.enterContext(mock.patch("requests.Session.get", return_value=self.response))
        self.enterContext(mock.patch.object(downloader, "media_probe", return_value=self.probe))
        self.enterContext(mock.patch.object(downloader, "run_checked", side_effect=AssertionError("unexpected tool")))
        self.worker = self.enterContext(
            mock.patch.object(downloader, "run_task_subprocess", side_effect=AssertionError("unexpected worker"))
        )

    def transfer(self, emit=lambda *a, **kw: None, revision=0):
        return Path(downloader.Downloader(self.options, self.cancel, emit).download("job", self.item, revision))

    @contextmanager
    def intercept_publication(self, *, before=None, after=None):
        def hook(rename):
            def commit(source, target, **kwargs):
                publishing = Path(target).name == self.final.name
                if publishing and before:
                    before()
                result = rename(source, target, **kwargs)
                if publishing and after:
                    after()
                return result

            return commit

        # Retain the original publication boundary so the same case also exercises older transfers.
        with ExitStack() as stack:
            for module, name in ((os, "rename"), (publication, "_rename_new")):
                stack.enter_context(mock.patch.object(module, name, side_effect=hook(getattr(module, name))))
            yield

    def check_bundle(self, final, expected):
        self.assertEqual({p.name for p in final.iterdir()}, {"manifest.json", *expected})
        manifest = json.loads((final / "manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(sorted(f["name"] for f in manifest["files"]), sorted(expected))
        self.assertEqual({p: (final / p).read_bytes() for p in expected}, expected)
        self.assertTrue(verify({"id": "job", "output": str(final)}, self.cancel)["ok"])

    def test_job_linked_to_sibling_after_preflight_is_refused(self):
        def rotate(kind, **data):
            if kind == "phase" and data.get("phase") == "downloading":
                self.stage.rename(self.stage.with_name("moved"))
                self.stage.symlink_to(self.other)

        with self.assertRaises((OSError, ValueError)):
            self.transfer(rotate)
        self.assertEqual(inventory(self.other), self.prior)
        self.assertFalse(self.final.exists())

    def test_directory_replaced_by_real_directory_during_validation(self):
        def rotate(kind, **data):
            if data.get("phase") == "validating":
                self.stage.rename(self.stage.with_name("in-progress"))
                self.other.rename(self.stage)
                (self.stage / "work/media.mp4").write_bytes(b"wrong movie")

        with self.assertRaises((OSError, ValueError)):
            self.transfer(rotate)
        self.assertFalse(self.final.exists())
        self.assertEqual((self.stage / "work/media.mp4").read_bytes(), b"wrong movie")
        self.assertEqual((self.stage / "ready/keep.txt").read_bytes(), b"an unrelated note")

    def test_work_changed_during_stream_does_not_move_a_strangers_partial(self):
        saved = self.other / "direct.part"
        saved.write_bytes(b"another transfer")
        prior = inventory(self.other)

        def stream():
            yield self.body[:4]
            self.work.rename(self.stage / "moved")
            self.work.symlink_to(self.other)
            yield self.body[4:]

        self.response.iter_content.return_value = stream()
        with self.assertRaises((OSError, ValueError)):
            self.transfer()
        self.assertEqual(inventory(self.other), prior)
        self.assertFalse(self.final.exists())

    def test_partial_exchanged_during_stream_is_not_adopted(self):
        def stream():
            yield self.body[:4]
            partial = self.work / "direct.part"
            partial.rename(self.work / "retained")
            partial.write_bytes(b"switched")
            yield self.body[4:]

        self.response.iter_content.return_value = stream()
        with self.assertRaises((OSError, ValueError)):
            self.transfer()
        self.assertEqual((self.work / "direct.part").read_bytes(), b"switched")
        self.assertFalse(self.final.exists())

    def test_direct_ignores_unrelated_sidecars_including_links(self):
        self.options.subtitles, self.options.thumbnail = "en", True
        note = self.other / "ready/keep.txt"
        (self.work / "leftover.vtt").symlink_to(note)
        (self.work / "media.en.vtt").write_bytes(b"not from this job")
        os.link(note, self.work / "media.jpg")
        prior = inventory(self.work)
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertEqual(inventory(self.work), prior)
        self.assertEqual(inventory(self.other), self.prior)

    def test_reused_ready_work_and_legacy_sibling_are_not_disposable(self):
        legacy = self.root / ".videobot-staging/job"
        legacy.mkdir(parents=True)
        (legacy / "manual.txt").write_bytes(b"legacy")
        (self.stage / "ready").mkdir()
        (self.stage / "ready/keep").write_bytes(b"ready")
        for name in ("direct.part", "media.mp4", "tagged.mp4", "notes.txt"):
            (self.work / name).write_bytes(b"do not replace")
        prior = inventory(self.stage), inventory(legacy)
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertEqual((inventory(self.stage), inventory(legacy)), prior)

    def test_a_reused_revision_cannot_satisfy_a_different_output_policy(self):
        self.options.quality = "720"
        published = self.transfer(revision=1)
        original = inventory(published)
        self.assertEqual(self.transfer(revision=1), published)
        self.options.audio_only = True
        with self.assertRaises((FileExistsError, ValueError)):
            self.transfer(revision=1)
        self.assertEqual(inventory(published), original)
        self.get.assert_called_once()

    def test_receipt_is_required_and_only_transport_settings_can_change(self):
        self.item.url += "?signed=private-fixture"
        published = self.transfer(revision=3)
        path = published / "manifest.json"
        record = json.loads(path.read_text())
        self.assertNotIn("private-fixture", path.read_text())
        self.assertEqual(record["revision"], 3)
        self.assertEqual(len(record["request_sha256"]), 64)
        self.options.retries += 1
        self.assertEqual(self.transfer(revision=3), published)
        self.item.url += "-changed"
        with self.assertRaises(FileExistsError):
            self.transfer(revision=3)
        self.item.url = self.item.url.removesuffix("-changed")
        for bad in (
            {**record, "request_sha256": "0" * 64},
            {**record, "revision": True},
            {**record, "schema": 1},
            {**record, "options": {**record["options"], "audio_only": True}},
            {k: v for k, v in record.items() if k != "request_sha256"},
        ):
            with self.subTest(fields=list(bad)):
                path.write_text(json.dumps(bad))
                before = inventory(published)
                with self.assertRaises(FileExistsError):
                    self.transfer(revision=3)
                self.assertEqual(inventory(published), before)
        self.get.assert_called_once()

    def test_legacy_publication_requires_matching_unedited_settings(self):
        published = self.transfer()
        path = published / "manifest.json"
        old = json.loads(path.read_text())
        old["schema"] = 1
        del old["request_sha256"], old["revision"]
        path.write_text(json.dumps(old))
        self.assertEqual(self.transfer(), published)
        self.options.audio_only = True
        with self.assertRaises(FileExistsError):
            self.transfer()
        self.get.assert_called_once()

    def test_restored_queue_does_not_complete_audio_with_an_old_video_revision(self):
        from contextlib import closing
        from videoshadows import maintenance
        from videoshadows.storage import Store

        live = self.root / "queue.sqlite3"
        backup = self.root / "before-edit.sqlite3"
        with closing(Store(live)) as db:
            job, _ = db.add(self.item, self.options)
            db.backup(backup)
            self.options.quality = "720"
            db.edit(job, self.options)
            self.assertEqual(db.rows()[0]["revision"], 1)
        engine = downloader.Downloader(self.options, self.cancel, lambda *a, **kw: None)
        published = Path(engine.download(job, self.item, 1))
        original = inventory(published)
        maintenance.prepare_library(backup, live)
        with closing(maintenance.open_library(live)), closing(Store(live)) as db:
            self.assertEqual(db.rows()[0]["revision"], 0)
            self.options.audio_only = True
            db.edit(job, self.options)
            self.assertEqual(db.rows()[0]["revision"], 1)
            with db.db:
                db.db.execute("UPDATE jobs SET status='running',pid=0")
            self.assertEqual(db.recover(), 1)
            self.assertNotEqual(db.rows()[0]["status"], "completed")
        self.assertEqual(inventory(published), original)
        self.get.assert_called_once()

    def test_recovery_rejects_bundle_changes_during_verification(self):
        from contextlib import closing
        from videoshadows.storage import Store

        for target in ("manifest", "media", "previous", "late-manifest", "late-media", "untouched"):
            with self.subTest(target=target), closing(Store(self.root / (target + ".sqlite3"))) as db:
                job, _ = db.add(self.item, self.options)
                with db.db:
                    db.db.execute("UPDATE jobs SET status='running',pid=0")
                published = Path(downloader.Downloader(self.options, self.cancel, lambda *a, **kw: None)
                                 .download(job, self.item))
                manifest = published / "manifest.json"
                receipt = json.loads(manifest.read_text())
                media = published / receipt["files"][0]["name"]
                second = published / "second.mp4"
                second.write_bytes(self.body)
                receipt["files"].append({**receipt["files"][0], "name": second.name})
                manifest.write_text(json.dumps(receipt))
                incoming = self.root / "incoming"
                if target.endswith("manifest"):
                    incoming.write_text(json.dumps({**receipt, "request_sha256": "0" * 64}))
                else:
                    incoming.write_bytes(b"changed!")
                before = incoming.read_bytes()
                calls = 0

                def interleave():
                    nonlocal calls
                    calls += 1
                    if calls == 1 and target in ("manifest", "media"):
                        incoming.replace(manifest if target == "manifest" else media)
                    if calls == 2 and target == "previous":
                        media.write_bytes(before)

                hook = mock.Mock()
                hook.check.side_effect = interleave
                def after_hash(sql):
                    if target.startswith("late-") and sql.startswith("UPDATE jobs SET") and incoming.exists():
                        incoming.replace(manifest if target.endswith("manifest") else media)

                db.db.set_trace_callback(after_hash)
                try:
                    self.assertEqual(db.recover(cancel=hook), 1)
                finally:
                    db.db.set_trace_callback(None)
                if target.startswith("late-"):
                    self.assertFalse(incoming.exists())
                    self.assertFalse(db.rows()[0]["output"])
                self.assertGreaterEqual(calls, 2 if target == "previous" else 1)
                self.assertEqual(db.rows()[0]["status"] == "completed", target == "untouched")
                if target != "untouched":
                    self.assertEqual((manifest if target.endswith("manifest") else media).read_bytes(), before)

    def test_verified_recovery_does_not_purge_unrelated_contents(self):
        self.transfer()
        self.work.mkdir(parents=True, exist_ok=True)
        (self.work / "direct.part").write_bytes(b"separate transfer")
        (self.stage / "later.txt").write_bytes(b"saved later")
        prior = inventory(self.stage)
        self.assertEqual(self.transfer(), self.final)
        discard_staging(self.root, "job")  # Store.recover also performs this cleanup after a crash.
        self.assertEqual(inventory(self.stage), prior)
        self.get.assert_called_once()

    def test_competing_empty_directory_at_publication_is_preserved(self):
        winner = []

        def compete():
            self.final.mkdir()
            winner.append(self.final.stat().st_ino)

        with self.intercept_publication(before=compete), self.assertRaises(FileExistsError):
            self.transfer()
        self.assertEqual(winner, [self.final.stat().st_ino])
        self.assertEqual(list(self.final.iterdir()), [])

    def test_cleanup_does_not_follow_an_exchanged_job_after_publication(self):
        changed = []

        def rotate():
            self.stage.rename(self.stage.with_name("moved"))
            self.other.rename(self.stage)
            changed.append(True)

        with self.intercept_publication(after=rotate):
            self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertTrue(changed)
        self.assertEqual(inventory(self.stage), self.prior)

    def test_recover_after_commit_without_another_transfer(self):
        def interrupt():
            raise InterruptedError("synthetic interruption at commit")

        with self.intercept_publication(after=interrupt), self.assertRaises(InterruptedError):
            self.transfer()
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertFalse(self.stage.exists())
        self.get.assert_called_once()

    def test_a_stray_file_in_the_prepared_directory_blocks_publication(self):
        injected = []

        def check():
            folders = [p for p in self.stage.iterdir() if "ready" in p.name and (p / "manifest.json").is_file()]
            if folders and not injected:
                path = folders[0] / "unexpected.txt"
                path.write_bytes(b"private")
                injected.append(path)

        with mock.patch.object(self.cancel, "check", side_effect=check), self.assertRaises((OSError, ValueError)):
            self.transfer()
        self.assertTrue(injected)
        self.assertEqual(injected[0].read_bytes(), b"private")
        self.assertFalse(self.final.exists())

    def test_metadata_and_conversion_outputs_do_not_replace_a_competing_file(self):
        self.options.embed_metadata = True
        other = self.work / "tagged.mp4"

        def compete(kind, **data):
            if data.get("phase") == "validating":
                other.write_bytes(b"prior")

        with self.assertRaises(FileExistsError):
            self.transfer(compete)
        self.assertEqual(other.read_bytes(), b"prior")
        self.assertFalse(self.final.exists())

    def test_ordinary_transform_publishes_only_the_result_and_retires_its_own_inputs(self):
        self.options.editing_compatible = self.options.embed_metadata = True

        def convert(command, cancel, timeout, guard, *, cwd=None):
            guard()
            if cwd is not None:
                self.assertIn("-n", command)
                self.assertEqual(cwd, self.work)
            else:
                cwd = self.work
            source = cwd / command[command.index("-i") + 1]
            with (cwd / command[-1]).open("xb") as out:
                out.write(source.read_bytes() + b"+")
            guard()

        with mock.patch.object(downloader, "run_checked", side_effect=convert):
            self.check_bundle(self.transfer(), {"Report.mp4": self.body + b"++"})
        self.assertFalse(self.stage.exists())

    def test_retry_at_download_limit_excludes_retained_interrupted_bytes(self):
        def interrupted():
            yield self.body[:4]
            self.cancel.event.set()
            yield self.body[4:]

        self.options.max_bytes = len(self.body)
        self.response.iter_content.return_value = interrupted()
        with self.assertRaises(Cancelled):
            self.transfer()
        self.assertEqual((self.work / "direct.part").read_bytes(), self.body[:4])
        self.cancel = Cancellation()
        self.response.iter_content.return_value = [self.body]
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertFalse(self.stage.exists())

    def test_retained_partial_cannot_hide_excess_output_or_insufficient_free_space(self):
        def interrupted():
            yield self.body[:4]
            self.cancel.event.set()
            yield self.body[4:]

        self.options.max_bytes = len(self.body)
        self.response.iter_content.return_value = interrupted()
        with self.assertRaises(Cancelled):
            self.transfer()
        prior = inventory(self.stage)
        self.cancel = Cancellation()
        with mock.patch.object(downloader.shutil, "disk_usage", return_value=mock.Mock(free=0)):
            with self.assertRaisesRegex(OSError, "reserve"):
                self.transfer()
        self.assertEqual(inventory(self.stage), prior)
        self.response.headers = {}
        self.response.iter_content.return_value = [self.body + b"x"]
        with self.assertRaisesRegex(ValueError, "size budget"):
            self.transfer()
        self.assertEqual((self.work / "direct.part").read_bytes(), self.body[:4])
        self.assertFalse(self.final.exists())

    def test_two_interruptions_preserve_both_partials_until_a_successful_retry(self):
        for content in (b"first", b"next"):
            def parts():
                yield content
                self.cancel.event.set()
                yield b"interrupted"

            self.cancel = Cancellation()
            self.response.iter_content.return_value = parts()
            with self.assertRaises(Cancelled):
                self.transfer()
        self.assertEqual(sorted(p.read_bytes() for p in self.work.glob("*.part")), [b"first", b"next"])
        self.cancel = Cancellation()
        self.response.iter_content.return_value = [self.body]
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertFalse(self.stage.exists())

    def test_a_changed_interrupted_partial_is_preserved_during_retry(self):
        def response():
            yield b"first"
            self.cancel.event.set()
            yield b"interrupted"

        self.response.iter_content.return_value = response()
        with self.assertRaises(Cancelled):
            self.transfer()
        partial = self.work / "direct.part"
        partial.write_bytes(b"later")
        prior = inventory(self.work)
        self.cancel = Cancellation()
        self.response.iter_content.return_value = [self.body]
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertEqual(inventory(self.work), prior)

    def simulate_worker(self, produce):
        """Run the actual extraction hooks against synthetic metadata. No child or service is involved."""
        self.item.direct = False
        self.options.subtitles, self.options.thumbnail = "en", True

        def worker(request, on_event, **_):
            work = Path(request["work"])

            def events(kind, **details):
                on_event({"type": kind, **details})

            with mock.patch("yt_dlp.YoutubeDL") as ydl:
                def extract(*args, **kwargs):
                    media = work / "media.mp4"
                    media.write_bytes(self.body)
                    ydl.call_args.args[0]["post_hooks"][0](str(media))
                    return produce(work)

                ydl.return_value.__enter__.return_value.extract_info.side_effect = extract
                child = downloader.Downloader(self.options, self.cancel, events)
                media, info = child._ytdlp_inline(self.item, work)
            events("transfer_complete", path=str(media), info={"title": info.get("title")})
            return 0

        self.worker.side_effect = worker

    def test_only_reported_subtitle_and_thumbnail_reach_bundle(self):
        def produce(work):
            caption, image = work / "media.en.vtt", work / "media.jpg"
            caption.write_bytes(b"caption")
            image.write_bytes(b"cover")
            (work / "media.es.srt").write_bytes(b"not reported")
            return {
                "requested_subtitles": {"en": {"filepath": str(caption)}},
                "thumbnails": [{"filepath": str(image)}],
            }

        self.simulate_worker(produce)
        self.check_bundle(
            self.transfer(), {"Report.mp4": self.body, "media.en.vtt": b"caption", "media.jpg": b"cover"}
        )

    def test_reported_link_is_not_a_caption(self):
        def produce(work):
            caption = work / "media.en.vtt"
            caption.symlink_to(self.other / "ready/keep.txt")
            return {"requested_subtitles": {"en": {"filepath": str(caption)}}}

        self.simulate_worker(produce)
        with self.assertRaises((OSError, ValueError)):
            self.transfer()
        self.assertEqual(inventory(self.other), self.prior)
        self.assertFalse(self.final.exists())

    def test_late_caption_change_is_not_published(self):
        def produce(work):
            caption = work / "media.en.vtt"
            caption.write_bytes(b"caption")
            return {"requested_subtitles": {"en": {"filepath": str(caption)}}}

        def replace(kind, **details):
            if details.get("phase") == "validating":
                (self.work / "media.en.vtt").write_bytes(b"changed")

        self.simulate_worker(produce)
        with self.assertRaises((OSError, ValueError)):
            self.transfer(replace)
        self.assertEqual((self.work / "media.en.vtt").read_bytes(), b"changed")
        self.assertFalse(self.final.exists())

    def test_a_late_existing_sidecar_is_not_adopted_by_the_worker(self):
        caption = self.work / "media.en.vtt"

        def place(kind, **details):
            if details.get("phase") == "downloading":
                caption.write_bytes(b"already present")

        self.simulate_worker(lambda work: {"requested_subtitles": {"en": {"filepath": str(caption)}}})
        with self.assertRaises((OSError, ValueError)):
            self.transfer(place)
        self.assertEqual(caption.read_bytes(), b"already present")
        self.assertFalse(self.final.exists())

    def test_a_reported_hard_link_is_refused(self):
        def produce(work):
            image = work / "media.jpg"
            os.link(self.other / "ready/keep.txt", image)
            return {"thumbnails": [{"filepath": str(image)}]}

        self.simulate_worker(produce)
        with self.assertRaises((OSError, ValueError)):
            self.transfer()
        self.assertEqual(inventory(self.other), self.prior)
        self.assertFalse(self.final.exists())

    def test_legacy_regular_fragment_is_available_to_resuming_worker(self):
        self.stage.parent.rename(self.root / ".videobot-staging")
        work = self.root / ".videobot-staging/job/work"
        (work / "media.mp4.part").write_bytes(b"fragment")

        def produce(work):
            self.assertEqual((work / "media.mp4.part").read_bytes(), b"fragment")
            return {"title": "Report"}

        self.simulate_worker(produce)
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})

    def test_resume_with_stale_thumbnail_keeps_only_safe_fragments_in_the_new_attempt(self):
        (self.work / "media.mp4.part").write_bytes(b"fragment")
        (self.work / "media.mp4.ytdl").write_bytes(b"index")
        (self.work / "media.jpg").write_bytes(b"stale")
        (self.work / "media.mp3.part").symlink_to(self.other / "ready/keep.txt")
        prior = inventory(self.work)

        def produce(work):
            self.assertNotEqual(work, self.work)
            self.assertEqual((work / "media.mp4.part").read_bytes(), b"fragment")
            self.assertEqual((work / "media.mp4.ytdl").read_bytes(), b"index")
            self.assertFalse((work / "media.mp3.part").exists())
            self.assertFalse((work / "media.jpg").exists())
            return {"title": "Report"}

        self.simulate_worker(produce)
        self.check_bundle(self.transfer(), {"Report.mp4": self.body})
        self.assertEqual(inventory(self.work), prior)

    def test_revision_stays_separate_from_an_earlier_partial(self):
        (self.work / "direct.part").write_bytes(b"retained r0")
        self.assertEqual(self.transfer(revision=2), self.root / "Shadow Studio job-r2")
        self.assertTrue((self.work / "direct.part").is_file())
        self.assertEqual((self.work / "direct.part").read_bytes(), b"retained r0")
