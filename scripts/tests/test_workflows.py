"""Hosted checks must run the same tools each time."""
from pathlib import Path
import re
import unittest

FOLDER = Path(__file__).resolve().parents[2] / ".github/workflows"


class WorkflowTests(unittest.TestCase):
    def test_actions_are_pinned_to_a_commit(self):
        files = sorted([*FOLDER.glob("*.yml"), *FOLDER.glob("*.yaml")])
        self.assertTrue(files)
        for path in files:
            used = re.findall(r"^\s*(?:- )?uses:\s*(.+)$", path.read_text(), re.M)
            self.assertTrue(used, path.name)
            for action in used:
                self.assertRegex(action, r"^[\w.-]+/[\w./-]+@[0-9a-f]{40} # v\d", f"{path.name} uses a moving tag")

    def test_the_media_tool_version_is_recorded(self):
        text = (FOLDER / "checks.yml").read_text()
        self.assertIn("ffmpeg -version", text)
        self.assertIn("GITHUB_STEP_SUMMARY", text)
