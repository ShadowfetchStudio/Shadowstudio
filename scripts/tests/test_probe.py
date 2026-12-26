"""What the probe does before anything else. scripts/probe.sh checks the result in the running app, on a desktop."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class ProbeTests(unittest.TestCase):
    def test_the_probe_clears_only_the_test_builds_settings_and_does_it_first(self):
        source = (ROOT / "Sources/Shadowstudio/StudioProbe.swift").read_text()
        self.assertTrue(source.startswith("#if DEBUG\n"))
        self.assertIn('let testApp = "studio.shadowfetch.shadowstudio.test"\n', source)
        steps = ["guard !started, Bundle.main.bundleIdentifier == testApp,", "else { return }",
                 'let privateName = StudioCopy.preferences("studio-synthetic")',
                 'let domain = privateName.hasPrefix("/") ? privateName : testApp',
                 "removePersistentDomain(forName: domain)", 'if let scenario = env["STUDIO_QUIT_STRESS"]']
        run = source[source.index("static func run(_ workspace: Workspace)"):]
        places = [run.index(step) for step in steps]
        self.assertEqual(places, sorted(places))
        self.assertEqual(source.count("removePersistentDomain"), 1)

    def test_probe_timeout_is_configurable_and_validated(self):
        script = (ROOT / "scripts/probe.sh").read_text()
        workflow = (ROOT / ".github/workflows/checks.yml").read_text()
        self.assertIn("STUDIO_PROBE_TIMEOUT", script)
        self.assertNotIn("for ((i=0; i<90; i++))", script)
        self.assertIn("STUDIO_PROBE_TIMEOUT", workflow)


if __name__ == "__main__":
    unittest.main()
