"""Messages from the engine use the names customers know. Identifiers and existing folders keep theirs."""

import ast
import unittest
from pathlib import Path

from videoshadows.models import Options

from .support import ENGINE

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


if __name__ == "__main__":
    unittest.main()
