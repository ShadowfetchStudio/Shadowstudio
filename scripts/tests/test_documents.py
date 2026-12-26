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

    def test_ffmpeg_setup_names_the_browser_action_and_manual_path(self):
        sidebar = (ROOT / "Sources/StreamShadows/UI/Components/InspectorSidebar.swift").read_text()
        title = "Open FFmpeg Downloads…"
        self.assertIn(f'Button("{title}")', sidebar)
        for name in ("README.md", "docs/Guide.md"):
            text = (ROOT / name).read_text()
            for phrase in (f"Stream → Output → {title}", "Browse…", "ffprobe", "brew install ffmpeg"):
                self.assertIn(phrase, text, name)
            self.assertNotIn("install ffmpeg on demand", text.lower(), name)

    def test_voice_recovery_names_what_the_app_offers(self):
        guide = (ROOT / "docs/Guide.md").read_text()
        for text in ("**Open Previous Version**", "`library-unreadable.json`", "newer version", "Recovered Take"):
            self.assertIn(text, guide)

    def test_the_readme_says_what_the_app_is_first(self):
        text = (ROOT / "README.md").read_text()
        opening = text.split("\n## ", 1)[0]
        for room in self.ROOMS:
            self.assertIn(f"| {room} |", opening)
        first = next(line for line in text.splitlines()[1:] if line.strip())
        self.assertRegex(first, r"^Shadow Studio (is|combines) ")

    def test_privacy_says_import_can_run_while_closed(self):
        row = re.search(r"(?m)^\| Import \|.*$", (RESOURCES / "PRIVACY.md").read_text()).group()
        for text in ("background queue", "watched sources", "waiting and scheduled downloads", "closed", "paused"):
            self.assertIn(text, row)

    def test_removal_names_every_private_leftover(self):
        guide = (ROOT / "docs/Guide.md").read_text().split("## Remove Shadow Studio", 1)[1].split("\n## ", 1)[0]
        # Folders a stopped import or a Terminal backup can leave behind.
        made = set(re.findall(r'"(\.WireShadows-[A-Z][a-z]+-)"', (ROOT / "Sources/WireShadows/MigrationCoordinator.swift").read_text()))
        for path in RESOURCES.glob("*.md"):
            made |= set(re.findall(r"\$HOME/(ShadowStudio-Wire-[A-Z][a-z]+)", path.read_text()))
        self.assertGreater(len(made), 3)
        for name in made:
            self.assertIn(name.rstrip("-"), guide)

    def test_inspector_shortcut_lists_every_room_that_has_one(self):
        folders = {"ClipShadows": "Edit", "VideoShadowsUI": "Import", "WireShadows": "Wire", "VoiceShadows": "Voice",
                   "StreamShadows": "Stream", "SnapShadows": "Capture"}
        shortcut = re.compile(r'keyboardShortcut\("i", modifiers: \[(\.command, \.option|\.option, \.command)\]\)')
        rooms = {folders[path.relative_to(ROOT / "Sources").parts[0]] for path in (ROOT / "Sources").rglob("*.swift")
                 if shortcut.search(path.read_text())}
        row = next(line for line in (ROOT / "docs/Guide.md").read_text().splitlines() if "| ⌥⌘I |" in line)
        self.assertEqual({room for room in self.ROOMS if room in row.split("|")[1]}, rooms)

    def test_stream_message_about_unreadable_scenes_is_explained(self):
        source = (ROOT / "Sources/StreamShadows/ViewModels/StreamViewModel.swift").read_text()
        guide = (ROOT / "docs/Guide.md").read_text()
        self.assertIn("could not be read, so they are not shown", source)
        self.assertIn("could not be read", guide)
        self.assertIn('key + ".unreadable"', source)
        for name in ("scenePresets.unreadable", "profiles.unreadable", "studio.shadowfetch.shadowstudio"):
            self.assertIn(name, guide)

    def test_going_live_is_only_described_in_stream(self):
        self.assertNotIn("Go Live opens", (ROOT / "README.md").read_text())

    def test_a_maintainer_can_find_the_release_steps(self):
        text = (ROOT / "README.md").read_text()
        self.assertIn("`shadowfetch-release`", text)
        self.assertIn("raise `CFBundleVersion`", text)
        self.assertNotRegex(text, r"/Users/|/Volumes/")

    def test_security_reports_have_a_private_route(self):
        text = (ROOT / "SECURITY.md").read_text()
        project = "https://github.com/ShadowfetchStudio/Shadowstudio/"
        form = text.index(project + "security/advisories/new")
        self.assertNotIn("/issues/new", text)
        # GitHub's form is off until the owner turns it on, so the route that always works comes first.
        warning = text.index("Never put details of a security problem in a public issue")
        self.assertLess(warning, text.index(project + "issues)"))
        self.assertLess(text.index(project + "issues)"), form)
        self.assertIn("Never put details of a security problem in a public issue",
                      (ROOT / "docs/Guide.md").read_text())


if __name__ == "__main__":
    unittest.main()
