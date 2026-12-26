"""Data preservation when switching libraries, saving backups, and replaying direct downloads."""

import errno
import hashlib
import os
from pathlib import Path
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import requests

from videoshadows import maintenance
from videoshadows.downloader import Downloader
from videoshadows.models import Candidate, Options
from videoshadows.runtime import Cancellation, Cancelled
from videoshadows.storage import Store


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class PersistenceTests(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory(prefix="continuity-")
        self.addCleanup(root.cleanup)
        self.root = Path(root.name).resolve()
        self.home = self.root / "Import"
        self.home.mkdir()
        self.live = self.home / "queue.sqlite3"
        self.backup = self.root / "Copy.sqlite3"
        source = Store(self.root / "Original.sqlite3")
        try:
            source.set_setting("saved", "source")
            source.backup(self.backup)
        finally:
            source.close()
        self.saved = digest(self.backup)
        active = Store(self.live)
        try:
            active.set_setting("saved", "current")
        finally:
            active.close()
        self.current = digest(self.live)

    def read(self, path):
        db = sqlite3.connect(path.as_uri() + "?immutable=1", uri=True)
        try:
            self.assertEqual(db.execute("PRAGMA quick_check").fetchone()[0], "ok")
            return db.execute("SELECT value FROM settings WHERE key='saved'").fetchone()[0]
        finally:
            db.close()

    def test_prepare_keeps_unrelated_incoming_and_restored_files(self):
        names = ["queue.sqlite3.incoming-notes", "queue.sqlite3.restore-manual", "queue.sqlite3.restore-notes.sqlite3"]
        kept = {self.home / name: name.encode() for name in names}
        for path, content in kept.items():
            path.write_bytes(content)
        maintenance.prepare_library(self.backup, self.live)
        self.assertEqual({p: p.read_bytes() for p in kept if p.exists()}, kept)
        folder = maintenance.finish_library(self.live)
        self.assertEqual({p: p.read_bytes() for p in kept if p.exists()}, kept)
        self.assertEqual(digest(folder / self.live.name), self.current)
        self.assertEqual(digest(self.backup), self.saved)
        self.assertEqual(self.read(self.live), '"source"')

    def test_launch_ignores_manual_backup_and_link_with_similar_names(self):
        manual = self.home / "queue.sqlite3.restore-last-working"
        shutil.copyfile(self.backup, manual)
        alias = self.home / "queue.sqlite3.restore-2026-01-01 00.00.00 abcd"
        alias.symlink_to(manual)
        lease = maintenance.open_library(self.live)
        try:
            self.assertIsNone(lease.replaced)
            self.assertEqual(self.read(self.live), '"current"')
            self.assertEqual(digest(manual), self.saved)
            self.assertTrue(alias.is_symlink())
        finally:
            lease.close()

    def test_switch_keeps_rollback_journal_with_its_database(self):
        journal = self.home / (self.live.name + "-journal")
        journal.write_bytes(b"rollback journal belongs to current")
        maintenance.prepare_library(self.backup, self.live)
        folder = maintenance.finish_library(self.live)
        self.assertFalse(journal.exists())
        self.assertEqual((folder / journal.name).read_bytes(), b"rollback journal belongs to current")
        self.assertEqual(digest(folder / self.live.name), self.current)
        self.assertEqual(self.read(self.live), '"source"')
        self.assertEqual(digest(self.backup), self.saved)

    def test_failed_backup_keeps_a_colliding_partial_and_its_log(self):
        target = self.root / "Backup.sqlite3"
        partial = self.root / ".Backup.sqlite3.12345678.partial"
        journal = self.root / (partial.name + "-journal")
        partial.write_bytes(b"unrelated partial")
        journal.write_bytes(b"unrelated journal")
        db = Store(self.live)
        try:
            with mock.patch("videoshadows.storage.uuid.uuid4") as unique:
                unique.return_value.hex = "12345678" + "a" * 24
                try:
                    db.backup(target)
                except ValueError:
                    self.assertFalse(target.exists())
                else:
                    self.assertEqual(self.read(target), '"current"')
        finally:
            db.close()
        self.assertTrue(partial.is_file())
        self.assertEqual(partial.read_bytes(), b"unrelated partial")
        self.assertEqual(journal.read_bytes(), b"unrelated journal")

    def test_orphaned_database_sidecars_block_restore_and_backup(self):
        db = Store(self.live)
        self.addCleanup(db.close)
        for label, action in (("restore", lambda path: maintenance.restore_backup(self.backup, path)), ("copy", db.backup)):
            for suffix in ("-wal", "-shm", "-journal"):
                with self.subTest(action=label, suffix=suffix):
                    target = self.root / f"{label}{suffix}.sqlite3"
                    sidecar = self.root / (target.name + suffix)
                    sidecar.write_bytes(b"belongs to a different file")
                    with self.assertRaises(ValueError):
                        action(target)
                    self.assertFalse(target.exists())
                    self.assertEqual(sidecar.read_bytes(), b"belongs to a different file")
        self.assertEqual(digest(self.backup), self.saved)

    def test_dangling_name_does_not_redirect_a_backup_or_a_restore(self):
        db = Store(self.live)
        self.addCleanup(db.close)
        for label, action in (("restore", lambda path: maintenance.restore_backup(self.backup, path)), ("copy", db.backup)):
            with self.subTest(action=label):
                target = self.root / (label + "-chosen.sqlite3")
                other = self.root / (label + "-different.sqlite3")
                target.symlink_to(other)
                with self.assertRaises(ValueError):
                    action(target)
                self.assertTrue(target.is_symlink())
                self.assertFalse(other.exists())

    def test_interrupted_restore_never_exposes_the_chosen_name_before_validation(self):
        target = self.root / "Restored.sqlite3"
        observations = []

        def interrupted(*args):
            observations.append(target.exists())
            raise OSError(errno.ENOSPC, "synthetic disk full")

        with mock.patch.object(maintenance, "Store", side_effect=interrupted), self.assertRaisesRegex(ValueError, "space"):
            maintenance.restore_backup(self.backup, target)
        self.assertEqual(observations, [False])
        self.assertFalse(target.exists())
        self.assertEqual(digest(self.backup), self.saved)
        maintenance.restore_backup(self.backup, target)
        self.assertEqual(self.read(target), '"source"')

    def test_no_link_volume_cannot_replace_late_arrival(self):
        target = self.root / "Race.sqlite3"
        db = Store(self.live)
        self.addCleanup(db.close)
        original_rename = os.rename

        def racing_rename(source, destination):
            target.write_bytes(b"saved by another window")
            original_rename(source, destination)

        with mock.patch.object(os, "link", side_effect=OSError(errno.ENOTSUP, "links unsupported")):
            with mock.patch.object(os, "rename", side_effect=racing_rename) as renamed:
                db.backup(target)
        if renamed.called:
            self.assertEqual(target.read_bytes(), b"saved by another window")
        else:
            self.assertEqual(self.read(target), '"current"')

    def test_process_loss_during_restore_leaves_no_visible_output_and_the_next_try_succeeds(self):
        # Exit after copying the source, before normalizing running jobs or validating the copy.
        target = self.root / "Interrupted.sqlite3"
        child = """
import os, sys
sys.path.insert(0, sys.argv[1])
import videoshadows
videoshadows.__path__.insert(0, sys.argv[2])
from videoshadows import maintenance
def exit_during_validation(*_args):
    os._exit(74)
maintenance.Store = exit_during_validation
maintenance.restore_backup(sys.argv[3], sys.argv[4])
"""
        import videoshadows

        module = str(Path(maintenance.__file__).parent)
        engine = str(Path(videoshadows.__file__).parent.parent)
        result = subprocess.run(
            [sys.executable, "-I", "-B", "-c", child, engine, module, self.backup, target],
            cwd=self.root,
            stdin=subprocess.DEVNULL,
            timeout=20,
        )
        self.assertEqual(result.returncode, 74)
        self.assertFalse(target.exists())
        self.assertEqual(digest(self.backup), self.saved)
        maintenance.restore_backup(self.backup, target)
        self.assertEqual(self.read(target), '"source"')
        self.assertEqual(digest(self.backup), self.saved)
        self.assertEqual(digest(self.live), self.current)

    def test_interrupted_switch_then_damaged_copy_returns_the_original_and_its_journal(self):
        archive = self.home / (self.live.name + "-journal")
        archive.write_bytes(b"current journal")
        maintenance.prepare_library(self.backup, self.live)
        [ready] = maintenance.prepared(self.live)
        replace = maintenance._rename_new

        def interrupt_before_promotion(source, target):
            if source == ready:
                raise KeyboardInterrupt
            return replace(source, target)

        with mock.patch.object(maintenance, "_rename_new", side_effect=interrupt_before_promotion), self.assertRaises(KeyboardInterrupt):
            maintenance.finish_library(self.live)
        self.assertFalse(self.live.exists())
        self.assertFalse(archive.exists())
        ready.write_bytes(b"unreadable pending restore")
        with self.assertRaisesRegex(ValueError, "current library"):
            maintenance.finish_library(self.live)
        self.assertEqual(digest(self.live), self.current)
        self.assertEqual(archive.read_bytes(), b"current journal")
        self.assertEqual(self.read(self.live), '"current"')
        self.assertEqual(digest(self.backup), self.saved)

    def test_linked_recovery_folder_does_not_redirect_the_old_library(self):
        maintenance.prepare_library(self.backup, self.live)
        [ready] = maintenance.prepared(self.live)
        kept = self.home / ("Replaced Library " + ready.name.rpartition(".restore-")[2])
        unrelated = self.root / "Other"
        unrelated.mkdir()
        kept.symlink_to(unrelated)
        with self.assertRaises(ValueError):
            maintenance.finish_library(self.live)
        self.assertFalse(list(unrelated.iterdir()))
        self.assertEqual(digest(self.live), self.current)
        self.assertTrue(ready.exists())
        kept.unlink()
        folder = maintenance.finish_library(self.live)
        self.assertEqual(digest(folder / self.live.name), self.current)
        self.assertEqual(self.read(self.live), '"source"')

    def test_linkless_volume_refuses_a_name_taken_while_publishing(self):
        db = Store(self.live)
        self.addCleanup(db.close)
        target = self.root / "Elsewhere.sqlite3"

        def interrupted_link(source, dest):
            target.write_bytes(b"another copy")
            raise OSError(errno.ENOTSUP, "link unavailable")

        with mock.patch.object(os, "link", side_effect=interrupted_link), self.assertRaises(ValueError):
            db.backup(target)
        self.assertEqual(target.read_bytes(), b"another copy")
        self.assertEqual(digest(self.backup), self.saved)

    def test_linkless_volume_can_publish_a_new_backup(self):
        db = Store(self.live)
        self.addCleanup(db.close)
        target = self.root / "New.sqlite3"
        with mock.patch.object(os, "link", side_effect=OSError(errno.ENOTSUP, "link unavailable")):
            db.backup(target)
        self.assertEqual(self.read(target), '"current"')
        self.assertEqual(digest(self.backup), self.saved)


class DirectTransferTests(unittest.TestCase):
    """No I/O outside the fixture. Only HTTP responses and media metadata are stand-ins."""

    def setUp(self):
        root = tempfile.TemporaryDirectory(prefix="download-")
        self.addCleanup(root.cleanup)
        self.root = Path(root.name).resolve()
        self.cancel = Cancellation()
        self.body = b"synthetic media " * 40
        self.stage = self.root / ".videoshadows-staging/job/work"
        self.final = self.root / "Shadow Studio job"
        self.options = Options(destination=str(self.root), min_free_bytes=100, retries=0, embed_metadata=False)
        self.item = Candidate("https://media.example.invalid/clip.mp4", direct=True, title="Clip")

    def run_download(self, status=200, headers=None, parts=None):
        response = mock.MagicMock()
        response.status_code = status
        response.headers = headers or {}
        response.iter_content.return_value = parts if parts is not None else [self.body]
        response.__enter__.return_value = response
        probe = {"format": {"format_name": "mp4"}, "streams": [{"codec_type": "video", "height": 480}]}
        with (
            mock.patch("requests.Session.get", return_value=response),
            mock.patch("videoshadows.downloader.media_probe", return_value=probe),
            mock.patch("shutil.which", return_value="unused"),
        ):
            return Downloader(self.options, self.cancel, lambda *a, **kw: None).download("job", self.item)

    def test_unrequested_partial_response_cannot_be_published_as_complete(self):
        size = len(self.body)
        headers = {"Content-Length": str(size), "Content-Range": f"bytes 0-{size - 1}/{size * 10}"}
        with self.assertRaises((requests.RequestException, ValueError)):
            self.run_download(status=206, headers=headers)
        self.assertFalse(self.final.exists())
        self.run_download(headers={"Content-Length": str(size)})
        self.assertEqual((self.final / "Clip.mp4").read_bytes(), self.body)

    def test_partial_file_cannot_overwrite_its_other_name_on_retry(self):
        self.stage.mkdir(parents=True)
        other = self.root / "Preserve"
        other.write_bytes(b"different content")
        os.link(other, self.stage / "direct.part")
        self.run_download()
        self.assertEqual(other.read_bytes(), b"different content")
        self.assertEqual((self.final / "Clip.mp4").read_bytes(), self.body)

    def test_redirection_in_a_resumed_job_cannot_take_ownership_of_another_folder(self):
        other = self.root / "Another folder"
        other.mkdir()
        before = other / "ready"
        before.mkdir()
        saved = before / "keep.txt"
        saved.write_bytes(b"safe")
        self.stage.parent.parent.mkdir()
        self.stage.parent.symlink_to(other)
        with self.assertRaises((OSError, ValueError)):
            self.run_download()
        self.assertEqual(saved.read_bytes(), b"safe")
        self.assertFalse(self.final.exists())

    def test_cancel_then_retry_restarts_instead_of_appending(self):
        def chunks():
            yield b"incomplete"
            self.cancel.event.set()
            yield b"canceled"

        with self.assertRaises(Cancelled):
            self.run_download(parts=chunks())
        self.assertFalse(self.final.exists())
        self.assertEqual((self.stage / "direct.part").read_bytes(), b"incomplete")
        self.cancel = Cancellation()
        self.run_download()
        self.assertEqual((self.final / "Clip.mp4").read_bytes(), self.body)
        self.assertFalse(self.stage.exists())

    def test_full_disk_before_second_block_does_not_publish_and_keeps_prior_file(self):
        prior = self.root / "Existing.mp4"
        prior.write_bytes(b"mine")
        samples = [mock.Mock(free=n) for n in [10000, 10000, 10]]
        with mock.patch("shutil.disk_usage", side_effect=samples), self.assertRaisesRegex(OSError, "Free space"):
            self.run_download(parts=[b"first", b"last"])
        self.assertFalse(self.final.exists())
        self.assertEqual(prior.read_bytes(), b"mine")
        self.assertEqual((self.stage / "direct.part").read_bytes(), b"first")

    def test_complete_range_counts_actual_bytes_before_publication(self):
        size = len(self.body)
        headers = {"Content-Range": f"bytes 0-{size-1}/{size}"}
        with self.assertRaises((requests.RequestException, ValueError)):
            self.run_download(status=206, headers=headers, parts=[self.body[:-1]])
        self.assertFalse(self.final.exists())
        self.run_download(status=206, headers=headers)
        self.assertEqual((self.final / "Clip.mp4").read_bytes(), self.body)

    def test_existing_download_survives_a_second_stage_without_being_reopened(self):
        self.run_download()
        movie = self.final / "Clip.mp4"
        original = digest(movie)
        saved = {p.name: digest(p) for p in self.final.iterdir()}
        self.body = b"changed on a subsequent attempt"
        self.run_download()
        self.assertEqual(digest(movie), original)
        self.assertEqual({p.name: digest(p) for p in self.final.iterdir()}, saved)
