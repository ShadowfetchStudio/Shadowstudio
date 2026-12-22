"""Messages and new files use the names customers know. Identifiers and existing folders keep theirs."""

import ast
import unittest
from pathlib import Path

from videoshadows.engine import run_queue
from videoshadows.library import bundle_folders, export_library
from videoshadows.media_tools import create_clip, save_transcript
from videoshadows.models import Candidate, Options
from videoshadows.recovery import export_collection
from videoshadows.runtime import Cancellation

from .support import ENGINE, Site, TempCase, needs_ffmpeg, silent, video

OLD = ("VideoShadows", "WireShadows", "ClipShadows", "SnapShadows", "VoiceShadows", "StreamShadows")


def messages(path):
    tree = ast.parse(path.read_text(encoding="utf-8"))
    documentation = {
        id(node.body[0].value)
        for node in ast.walk(tree)
        if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef)) and ast.get_docstring(node) is not None
    }
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and id(node) not in documentation:
            if " " in node.value:
                yield node.lineno, node.value


class NameTests(unittest.TestCase):
    def test_messages_use_current_names(self):
        found = [
            f"{path.name}:{line}: {text}"
            for path in sorted((ENGINE / "videoshadows").glob("*.py"))
            for line, text in messages(path)
            if any(name in text for name in OLD)
        ]
        self.assertEqual(found, [])

    def test_a_blocked_import_names_the_app_to_reopen(self):
        import tempfile

        from videoshadows.migration import migrate_data

        with tempfile.TemporaryDirectory() as folder:
            source = Path(folder) / "VideoBot"
            source.mkdir()
            result = migrate_data(source, Path(folder) / "VideoShadows", legacy_running=lambda: True)
        self.assertEqual(result.status, "blocked")
        self.assertIn("Shadow Studio", result.message)
        self.assertNotIn("VideoShadows", result.message)

    def test_new_downloads_use_the_studio_folder(self):
        self.assertEqual(Path(Options().destination), Path.home() / "Downloads" / "Shadow Studio")


@needs_ffmpeg
class WrittenNameTests(TempCase):
    """SS-048. What a person sees in Finder after a download, a clip, a transcript and the exports."""

    def test_new_files_and_folders_use_the_current_name(self):
        site = Site(self, {"/harbor.mp4": (200, {"Content-Type": "video/mp4"}, video())})
        store = self.store()
        job_id, _ = store.add(Candidate(site.url("/harbor.mp4"), title="Harbor", direct=True), self.options())
        self.assertEqual(run_queue(store.path, Cancellation(), silent), "completed")
        job = store.rows()[0]
        clip = create_clip(store, job_id, 0.2, 0.7, self.tmp / "clips", Cancellation(), silent)
        lines = [{"start": 0.1, "end": 0.5, "text": "Harbor"}]
        save_transcript(store, job, lines, "tiny", "en", "abc", Cancellation())
        export_collection(store, [job_id], self.tmp / "collection", Cancellation(), silent)
        export_library([job], self.tmp / "library.csv")
        store.backup(self.tmp / "library.backup")
        self.assertEqual(Path(job["output"]).name, "Shadow Studio " + job_id)
        self.assertEqual(Path(clip["output"]).name, "Shadow Studio " + clip["job_id"])
        names = [str(path.relative_to(self.tmp)) for path in self.tmp.rglob("*")]
        self.assertGreater(len(names), 12)
        shown = [name for name in names if not any(part.startswith(".") for part in Path(name).parts)]
        old = [name for name in shown if any(word.lower() in name.lower() for word in (*OLD, "VideoBot"))]
        self.assertEqual(old, [])

    def test_folders_from_every_earlier_version_are_found(self):
        for name in (
            "Shadow Studio job",
            "VideoShadows-job",
            "VideoBot-job",
            "Shadow Studio job-r2",
            "VideoShadows-job-r2",
        ):
            with self.subTest(name):
                root = self.tmp / name.replace(" ", "-") / "media"
                (root / name).mkdir(parents=True)
                (root / "VideoShadows-other").mkdir()
                revision = 2 if name.endswith("-r2") else 0
                self.assertEqual(bundle_folders(root, "job", revision), [root / name])


if __name__ == "__main__":
    unittest.main()
