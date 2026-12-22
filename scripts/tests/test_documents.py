"""Check what the shipped and repository documents promise."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[2]
RESOURCES = ROOT / "Resources"


class Documents(unittest.TestCase):
    ROOMS = ["Capture", "Import", "Voice", "Edit", "Stream", "Wire"]

    def test_bundled_links_open_beside_the_document(self):
        names = {path.name for path in RESOURCES.glob("*.md")}
        for path in RESOURCES.glob("*.md"):
            for link in re.findall(r"\]\(([^)]+)\)", path.read_text()):
                if not re.match(r"[a-z-]+:|#", link):
                    self.assertIn(link.split("#")[0], names, f"{path.name} links to {link}")

    def test_repository_links_open(self):
        for name in ("README.md", "SECURITY.md", "docs/Guide.md"):
            path = ROOT / name
            for link in re.findall(r"\]\(([^)]+)\)", path.read_text()):
                if re.match(r"[a-z-]+:", link):
                    continue
                target, _, anchor = link.partition("#")
                file = (path.parent / target) if target else path
                self.assertTrue(file.exists(), f"{name} links to {link}")
                if anchor:
                    headings = re.findall(r"^#+ (.+)$", file.read_text(), re.M)
                    slugs = {re.sub(r"[^\w -]", "", h.lower()).replace(" ", "-") for h in headings}
                    self.assertIn(anchor, slugs, f"{name} links to {link}")

    def test_privacy_covers_every_room(self):
        text = (RESOURCES / "PRIVACY.md").read_text()
        for room in self.ROOMS:
            self.assertRegex(text, rf"(?m)^## {room}$")
            self.assertRegex(text, rf"(?m)^\| {room} \| [^|]+ \|")
        self.assertIn("Application Support/Shadowstudio/Wire`", text)

    def test_import_does_not_speak_for_the_whole_app(self):
        for path in (ROOT / "Sources").rglob("*.swift"):
            self.assertNotIn("Shadow Studio contacts only", path.read_text(), path.name)
        text = (ROOT / "Sources/VideoShadowsUI/SettingsView.swift").read_text()
        self.assertIn("Import contacts the sites you inspect", text)

    def test_guide_lists_the_tools_that_settings_ask_for(self):
        guide = (ROOT / "docs/Guide.md").read_text()
        table = guide.split("### Tools and downloads", 1)[1].split("\n## ", 1)[0]
        for tool in ("FFmpeg", "ffprobe", "Deno", "Node", "uv", "Terminal", "Python 3.10", "5 GB"):
            self.assertIn(tool, table)

    def test_voice_recovery_names_what_the_app_offers(self):
        guide = (ROOT / "docs/Guide.md").read_text()
        for text in ("**Open Previous Version**", "`library-unreadable.json`", "newer version", "Recovered Take"):
            self.assertIn(text, guide)

    def test_going_live_is_only_described_in_stream(self):
        self.assertNotIn("Go Live opens", (ROOT / "README.md").read_text())

    def test_security_reports_have_a_private_route(self):
        text = (ROOT / "SECURITY.md").read_text()
        self.assertIn("https://github.com/ShadowfetchStudio/Shadowstudio/security/advisories/new", text)
        self.assertNotIn("/issues/new", text)


if __name__ == "__main__":
    unittest.main()
