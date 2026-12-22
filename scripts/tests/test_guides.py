"""Run the commands printed in the bundled guides against made-up libraries."""
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile
import unittest

from . import wire_library as wire

ROOT = Path(__file__).resolve().parents[2]
RESOURCES = ROOT / "Resources"
INSTALLED = "/Applications/Shadow Studio.app/Contents/Resources"
DOMAIN = "studio.shadowfetch.shadowstudio"


def snippets(name):
    return re.findall(r"^```sh\n(.*?)^```$", (RESOURCES / name).read_text(), re.M | re.S)


class GuideCommands(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.home = Path(folder.name).resolve() / "home"
        support = self.home / "Library/Application Support"
        # Someone who used the separate app still has its library beside Studio's.
        self.old = wire.make(support / "WireShadows", "old-app-story")
        self.studio = wire.make(support / "Shadowstudio/Wire", "studio-story")
        exports = self.studio / "Exports"
        exports.mkdir(mode=0o700)
        (exports / "latest.json").write_text("{}")
        self.bin = self.home / "bin"
        self.bin.mkdir()
        (self.bin / "python3").symlink_to(sys.executable)
        # `defaults` always reads the signed-in account, so stand in for it here.
        stub = self.bin / "defaults"
        stub.write_text(f"""#!{sys.executable}
import plistlib, sys
assert sys.argv[1] == "export", sys.argv
with open(sys.argv[3], "xb") as file:
    plistlib.dump({{"domain": sys.argv[2]}}, file)
""")
        stub.chmod(0o755)

    def run_shell(self, text, shell="/bin/sh", **variables):
        self.assertNotIn("WireShadows.app", text)
        text = text.replace(INSTALLED, str(RESOURCES))
        self.assertNotIn("/Applications/", text)
        env = {"HOME": str(self.home), "PATH": f"{self.bin}:/usr/bin:/bin", "TMPDIR": str(self.home),
               "PYTHONDONTWRITEBYTECODE": "1", **variables}
        return subprocess.run([shell, "-c", text], env=env, cwd=self.home, capture_output=True, text=True)

    def one(self, pattern):
        found = list(self.home.glob(pattern))
        self.assertEqual(len(found), 1, f"{pattern}: {found}")
        return found[0]

    def test_application_backup_saves_the_studio_library(self):
        for shell in ("/bin/sh", "/bin/zsh"):
            with self.subTest(shell):
                before = set(self.home.glob("*/archive"))
                backup = self.run_shell(snippets("APPLICATION_RECOVERY.md")[0], shell)
                self.assertEqual(backup.returncode, 0, backup.stderr)
                archive, = set(self.home.glob("*/archive")) - before
                self.assertEqual(wire.stories(archive / "research"), ["studio-story"])
                saved = plistlib.loads((archive / "configuration/settings.plist").read_bytes())
                self.assertEqual(saved["domain"], DOMAIN)
                self.assertTrue((archive / "exports/snapshots/latest.json").is_file())

    def test_application_backup_without_exports_and_separate_restore(self):
        (self.studio / "Exports/latest.json").unlink()
        (self.studio / "Exports").rmdir()
        backup, restore = snippets("APPLICATION_RECOVERY.md")
        done = self.run_shell(backup)
        self.assertEqual(done.returncode, 0, done.stderr)
        target = self.home / "inspection"
        done = self.run_shell(restore, resources=str(RESOURCES), archive=str(self.one("*/archive")),
                              new_inspection_folder=str(target))
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(wire.stories(target / "home"), ["studio-story"])

    def test_application_backup_without_a_library_says_so_and_leaves_nothing(self):
        self.studio.rename(self.home / "moved")
        before = set(self.home.iterdir())
        done = self.run_shell(snippets("APPLICATION_RECOVERY.md")[0])
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("There is no library in", done.stderr)
        self.assertEqual(set(self.home.iterdir()), before, "No private copy of the preferences may stay behind")

    def test_research_backup_saves_the_studio_library(self):
        backup, restore = snippets("RESEARCH_RECOVERY.md")
        done = self.run_shell(backup)
        self.assertEqual(done.returncode, 0, done.stderr)
        archive = self.one("*/archive")
        self.assertEqual(wire.stories(archive), ["studio-story"])
        target = self.home / "inspection"
        done = self.run_shell(restore, helper=str(RESOURCES / "recovery.py"), archive=str(archive),
                              new_inspection_folder=str(target))
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(wire.stories(target), ["studio-story"])

    def test_retention_only_touches_the_studio_library(self):
        preview, prune = snippets("HISTORY_RETENTION.md")
        done = self.run_shell("set -e\n" + preview)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(wire.events(self.studio), [1, 2, 3, 4, 5], "A preview must not delete anything")
        work = self.one("*/archive").parent
        plan = json.loads((work / "plan.json").read_text())
        self.assertEqual([e["story_id"] for e in plan["selection"]["entries"]], ["studio-story"] * 3)
        settings = dict(resources=str(RESOURCES), profile=str(self.studio), work=str(work))
        done = self.run_shell(prune, **settings)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(wire.events(self.studio), [4, 5])
        self.assertEqual(wire.events(self.old), [1, 2, 3, 4, 5])

    def test_prune_without_a_preview_stops(self):
        done = self.run_shell(snippets("HISTORY_RETENTION.md")[1])
        self.assertNotEqual(done.returncode, 0)
        self.assertNotIn("Traceback", done.stderr)

    def test_prune_refuses_a_library_from_another_app(self):
        """Everything else about the request is valid: a matching plan and a verified backup."""
        def helper(name, *arguments):
            return subprocess.run([sys.executable, "-I", "-B", "-S", str(RESOURCES / name), *map(str, arguments)],
                                  capture_output=True, text=True)
        work = self.home / "old"
        work.mkdir()
        alias = self.home / "Shadowstudio"
        alias.symlink_to(self.old.parent)
        agent = wire.make(self.old.parent / "AgentNewsBot", "agent-story")
        for home in (self.old, agent):
            plan, archive = work / f"{home.name}.json", work / home.name
            done = helper("maintenance.py", "retention-plan", "--home", home, "--before", "2026-10-01T00:00:00Z",
                          "--output", plan)
            self.assertEqual(done.returncode, 0, done.stderr)
            done = helper("recovery.py", "backup", "--home", home, "--destination", archive)
            self.assertEqual(done.returncode, 0, done.stderr)
            for path in (home, alias / home.name, f"{self.studio}/../../{home.name}"):
                done = helper("maintenance.py", "prune-history", "--home", path, "--plan", plan, "--backup", archive)
                self.assertEqual(done.returncode, 1, done.stdout)
                self.assertIn("Shadow Studio", done.stderr)
            self.assertEqual(wire.events(home), [1, 2, 3, 4, 5])

    def test_guides_name_the_studio_library(self):
        """Old names stay only where they identify a file, a format or the separate app."""
        allowed = re.compile(r"WireShadows-Library\.id|WireShadows-Import|\| The separate WireShadows app \|.*|separate WireShadows app"
                             r"|skills/wireshadows|`wireshadows` descriptors|original WireShadows")
        for path in sorted(RESOURCES.glob("*.md")):
            if path.name == "SKILL.md":  # The app replaces these exact strings when it installs the skill.
                continue
            for number, line in enumerate(path.read_text().splitlines(), 1):
                self.assertNotIn("wireshadows", allowed.sub("", line).lower(), f"{path.name}:{number}")


if __name__ == "__main__":
    unittest.main()
