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
                 "removePersistentDomain(forName: testApp)", 'if let scenario = env["STUDIO_QUIT_STRESS"]']
        run = source[source.index("static func run(_ workspace: Workspace)"):]
        places = [run.index(step) for step in steps]
        self.assertEqual(places, sorted(places))
        self.assertEqual(source.count("removePersistentDomain"), 1)


if __name__ == "__main__":
    unittest.main()
