"""Each script that starts a test build removes that run's settings files. A stand-in app and a made-up account are used."""
import os
from pathlib import Path
import plistlib
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest

from scripts import leftovers

ROOT = Path(__file__).resolve().parents[2]
STREAM = "studio.preview.5C1F0D2E-0000-4000-8000-000000000001"
# Python loads this in every script a test starts. The account's folder is the test's own, and waiting is short.
ACCOUNT = """
import os, pwd, time
record, pause = pwd.getpwuid, time.sleep
pwd.getpwuid = lambda user: pwd.struct_passwd([*record(user)[:5], os.environ["MADE_UP_ACCOUNT"], record(user)[6]])
time.sleep = lambda seconds: pause(seconds / 40)
"""
# Leaves the two files where macOS would, names Stream's as the probe does, and ends as the test says.
APP = f"""#!{sys.executable} -B
import os, sys, time
sys.path.insert(0, {str(ROOT / "scripts")!r})
import leftovers
folder = os.environ["MADE_UP_ACCOUNT"] + "/Library/Preferences/"
for name in (leftovers.wire_settings(os.environ["WIRESHADOWS_HOME"]), {STREAM!r}):
    open(folder + name + ".plist", "w").close()
print("PROBE settings {STREAM}", flush=True)
while os.environ["ENDS"] == "never":
    time.sleep(1)
"""


class NameTests(unittest.TestCase):
    def test_wire_is_named_as_the_app_names_it(self):
        # Both answers came from Swift, running the expression in Paths.swift.
        self.assertEqual(leftovers.wire_settings("/tmp/Studio Test/wire"), "ai.shadowfetch.wireshadows.test.2868f8d4e96d56a6")
        self.assertEqual(leftovers.wire_settings("/tmp/été/wire"), "ai.shadowfetch.wireshadows.test.c86611c0b81438b8")
        source = (ROOT / "Sources/WireShadows/Paths.swift").read_text()
        self.assertIn('"ai.shadowfetch.wireshadows.test." + String(home.utf8.reduce(UInt64(14695981039346656037)) '
                      "{ ($0 ^ UInt64($1)) &* 1099511628211 }, radix: 16)", source)
        preview = (ROOT / "Sources/StreamShadows/ViewModels/StreamViewModel.swift").read_text()
        self.assertIn('UserDefaults(suiteName: StudioCopy.preferences("studio.preview." + UUID().uuidString))', preview)

    def test_no_other_settings_can_be_removed(self):
        self.assertTrue(leftovers.removable(STREAM))
        for name in ("studio.shadowfetch.shadowstudio", "studio.shadowfetch.shadowstudio.test", "ai.shadowfetch.wireshadows",
                     "ai.shadowfetch.wireshadows.test.", "studio.preview.", "studio.preview.a/../../b", "studio.preview.*",
                     "com.apple.finder", "x" + STREAM, STREAM + "\n", ""):
            self.assertFalse(leftovers.removable(name), name)


class ScriptTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp()).resolve()
        self.addCleanup(shutil.rmtree, self.root)
        self.preferences = self.root / "account/Library/Preferences"
        self.preferences.mkdir(parents=True)
        # The installed app, a test build and another run that may still be going.
        self.others = {f"{name}.plist" for name in (
            "studio.shadowfetch.shadowstudio", "studio.shadowfetch.shadowstudio.test",
            "ai.shadowfetch.wireshadows.test.1a2b", "studio.preview.5C1F0D2E-0000-4000-8000-000000000002")}
        for name in self.others:
            (self.preferences / name).touch()
        (self.root / "python").mkdir()
        (self.root / "python/sitecustomize.py").write_text(ACCOUNT)
        self.program("tools/ffmpeg", '#!/bin/bash\ntouch "${@: -1}"\n')
        self.program("tools/sleep", "#!/bin/bash\nexec /bin/sleep 0.02\n")
        self.app = self.root / "Test.app"
        # If a script leaves the stand-in open, this test fails, but it must still end it.
        self.addCleanup(subprocess.run, ["pkill", "-KILL", "-f", str(self.app)])
        self.program("Test.app/Contents/MacOS/Shadowstudio", APP)
        self.program("Test.app/Contents/Resources/engine/videoshadows-engine", "")
        shutil.copy(ROOT / "Sources/ClipShadows/TitleBackground.mov", self.app / "Contents/Resources")
        (self.app / "Contents/Info.plist").write_bytes(plistlib.dumps({
            "CFBundleIdentifier": "studio.shadowfetch.shadowstudio.test",
            "StudioSyntheticPreview": True, "StudioSyntheticVoice": True}))
        self.scratch = self.root / "scratch"
        self.scratch.mkdir()

    def program(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        path.chmod(0o755)

    def start(self, *command, ends="at once", **extra):
        """Run one of the scripts. Returns when the stand-in app has left its files, or the script has ended."""
        environment = {**os.environ, "PATH": f"{self.root / 'tools'}:{os.environ['PATH']}", "ENDS": ends,
                       "PYTHONPATH": str(self.root / "python"), "MADE_UP_ACCOUNT": str(self.root / "account"), **extra}
        # These stand-ins model old builds that wrote to the simulated account.
        environment.pop("STUDIO_PREFERENCES_ROOT", None)
        script = subprocess.Popen([str(part) for part in command], env=environment, text=True,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        self.addCleanup(script.stdout.close)
        self.addCleanup(script.kill)
        return script

    def left(self):
        return {path.name for path in self.preferences.iterdir()} - self.others

    def assert_clean(self, script):
        output = script.communicate(timeout=60)[0]
        self.assertNotEqual(script.returncode, 0, output)
        self.assertEqual({path.name for path in self.preferences.iterdir()}, self.others, output)
        self.assertNotIn(str(self.app), subprocess.run(["ps", "-axo", "command"], capture_output=True, text=True).stdout)
        return output

    def stop_when_open(self, script):
        deadline = time.monotonic() + 30
        while len(self.left()) < 2 and time.monotonic() < deadline:
            time.sleep(0.02)
        self.assertEqual(len(self.left()), 2)
        time.sleep(0.2)
        script.send_signal(signal.SIGTERM)

    def test_a_probe_that_fails(self):
        output = self.assert_clean(self.start("/bin/bash", ROOT / "scripts/probe.sh", self.app, self.scratch))
        self.assertIn("Removed 2 settings files", output)

    def test_a_probe_that_is_stopped(self):
        script = self.start("/bin/bash", ROOT / "scripts/probe.sh", self.app, self.scratch, ends="never")
        self.stop_when_open(script)
        self.assert_clean(script)

    def test_a_probe_that_leaves_its_app_open_says_what_to_remove_later(self):
        script = self.start("/bin/bash", ROOT / "scripts/probe.sh", self.app, self.scratch, ends="never")
        output = script.communicate(timeout=60)[0]
        self.assertEqual(script.returncode, 1, output)
        os.kill(int(output.split("Inspect debug PID ")[1].split()[0]), signal.SIGKILL)
        self.assertEqual(len(self.left()), 2, output)
        command = output.rstrip().rsplit("\n", 1)[1]
        self.assertIn("scripts/leftovers.py", command)
        self.assertEqual(self.start("bash", "-c", command).wait(timeout=60), 0)
        self.assertEqual(self.left(), set())

    def test_a_quit_check_that_fails(self):
        self.assert_clean(self.start("python3", "-B", ROOT / "scripts/quit-stress.py", self.app, self.scratch))

    def test_a_quit_check_that_is_stopped(self):
        script = self.start("python3", "-B", ROOT / "scripts/quit-stress.py", self.app, self.scratch, ends="never")
        self.stop_when_open(script)
        self.assert_clean(script)

    def test_handoffs_that_fail_between_the_two_phases(self):
        # The tests remove their own files. Wire's stays for the second phase, which never comes here.
        self.program("tools/swift", APP + "sys.exit(1)\n")
        (self.preferences / f"{STREAM}.plist").touch()
        self.others.add(f"{STREAM}.plist")
        # With an engine named, the script leaves PYTHONPATH as this test set it.
        self.assert_clean(self.start("/bin/bash", ROOT / "scripts/workflows.sh", self.scratch, VIDEOSHADOWS_ENGINE="unused"))

    def test_a_file_that_macos_writes_late_is_removed_again(self):
        name = leftovers.wire_settings(str(self.scratch))
        writer = subprocess.Popen(["bash", "-c", 'for i in 1 2 3; do touch "$0"; /bin/sleep 0.06; done',
                                   str(self.preferences / f"{name}.plist")])
        script = self.start("python3", "-B", ROOT / "scripts/leftovers.py", self.scratch, "--expect", "1")
        output = script.communicate(timeout=60)[0]
        writer.wait()
        self.assertEqual((script.returncode, self.left()), (0, set()), output)
        # The next run finds nothing. A run that must have opened both rooms fails then.
        self.assertEqual(self.start("python3", "-B", ROOT / "scripts/leftovers.py", self.scratch, "--expect", "1").wait(60), 1)


if __name__ == "__main__":
    unittest.main()
