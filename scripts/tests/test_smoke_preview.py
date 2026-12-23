"""The release launch check stops before it can touch this account's settings. No release app is started here."""
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
CHECK = ROOT / "scripts/fixtures/SmokePreview.swift"
ID = "studio.example.smoke-stand-in"
# Runs the real check with a made-up identifier and a temporary Preferences folder.
HARNESS = """
import Foundation

@main struct Harness {
    static func main() async {
        let given = Array(CommandLine.arguments.dropFirst())
        do {
            try await SmokePreview.run(Array(given.dropFirst(2)), id: given[0], preferences: URL(fileURLWithPath: given[1]))
        } catch { print(error) }
    }
}
"""


class SmokePreviewTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tools = Path(tempfile.mkdtemp())
        cls.addClassCleanup(shutil.rmtree, cls.tools)
        (cls.tools / "Harness.swift").write_text(HARNESS)
        cls.compile("harness", "-D", "SMOKE_PREVIEW_TESTS", CHECK, cls.tools / "Harness.swift")

    @classmethod
    def compile(cls, name, *arguments):
        subprocess.run(["swiftc", "-parse-as-library", *map(str, arguments), "-o", str(cls.tools / name)], check=True)

    def setUp(self):
        self.root = Path(tempfile.mkdtemp()).resolve()
        self.addCleanup(shutil.rmtree, self.root)
        self.preferences, self.scratch = self.root / "Preferences", self.root / "scratch"
        self.preferences.mkdir()
        self.scratch.mkdir()
        # Says that it was started, then ends. The check reports that as a failed launch.
        self.started = self.root / "started"
        program = self.root / "Example.app/Contents/MacOS/Example"
        program.parent.mkdir(parents=True)
        program.write_text(f"#!/bin/bash\ntouch '{self.started}'\n")
        program.chmod(0o755)
        (program.parents[1] / "Info.plist").write_bytes(plistlib.dumps({
            "CFBundleIdentifier": ID, "CFBundleExecutable": "Example", "CFBundleVersion": "1", "CFBundlePackageType": "APPL"}))

    def check(self, *options, preferences=None):
        return subprocess.run([self.tools / "harness", ID, preferences or self.preferences, self.root / "Example.app",
                               self.scratch, *options], capture_output=True, text=True, timeout=60).stdout

    def test_an_account_with_settings_stops_the_check_before_the_app_starts(self):
        settings = self.preferences / f"{ID}.plist"
        settings.write_text("not read")
        settings.chmod(0)  # Reading it would fail. Its name is enough.
        output = self.check()
        self.assertIn("already has Shadow Studio settings", output)
        self.assertIn("--use-real-settings", output)
        self.assertFalse(self.started.exists())
        self.assertEqual(list(self.scratch.iterdir()), [])

    def test_a_person_can_tell_it_to_go_on(self):
        (self.preferences / f"{ID}.plist").touch()
        self.assertIn("Going on with this account's real Shadow Studio settings", self.check("--use-real-settings"))
        self.assertTrue(self.started.exists())

    def test_an_account_without_settings_goes_on(self):
        (self.preferences / f"{ID}.test.plist").touch()
        self.assertIn("did not finish launching", self.check())
        self.assertTrue(self.started.exists())

    def test_a_folder_it_cannot_look_into_also_stops_it(self):
        file = self.root / "file"
        file.touch()
        self.assertIn("Could not tell", self.check(preferences=file))
        self.assertFalse(self.started.exists())

    def test_the_command_in_the_readme_still_builds_it(self):
        self.assertIn("swiftc -parse-as-library scripts/fixtures/SmokePreview.swift -o", (ROOT / "README.md").read_text())
        self.compile("SmokePreview", CHECK)
        # Without an app to start, it must only say what it needs.
        result = subprocess.run([self.tools / "SmokePreview"], capture_output=True, text=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn("Pass the release application", result.stdout)

    def test_the_readme_names_the_settings_and_the_option(self):
        text = next(line for line in (ROOT / "README.md").read_text().splitlines() if "SmokePreview.swift" in line)
        for part in ("this account's real Shadow Studio settings", "--use-real-settings"):
            self.assertIn(part, text)


if __name__ == "__main__":
    unittest.main()
