"""The Edit speed check, fed measured timings through a stand-in for the app."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "edit-return.sh"
APP = """#!/bin/bash
[[ "$STUDIO_QUIT_STRESS" == editloop:21 ]] || exit 3
count=$(ls "$STUDIO_PROBE" | grep -c '^edit-return-')
set -- $TIMINGS
[[ "${!count}" == none ]] || echo "PROBE editloop median_us=${!count}000 max_us=999999 n=21"
"""


class EditReturnTests(unittest.TestCase):
    def check_timings(self, timings, **more):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            program = root / "Test.app/Contents/MacOS/Shadowstudio"
            program.parent.mkdir(parents=True)
            program.write_text(APP)
            program.chmod(0o755)
            return subprocess.run(["bash", str(SCRIPT), str(root / "Test.app")], capture_output=True, text=True,
                                  env={**os.environ, "STUDIO_PROBE": folder, "TIMINGS": timings, **more})

    def test_current_timings_pass_even_on_a_busy_mac(self):
        for timing in ("89", "139", "166"):
            result = self.check_timings(timing)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertRegex(result.stdout, rf"median {timing} ms, limit 300 ms, load \d")
            self.assertNotIn("once more", result.stdout)

    def test_the_old_timings_fail_after_a_second_measurement(self):
        for timings in ("540 540", "554 610"):
            result = self.check_timings(timings)
            self.assertEqual(result.returncode, 1)
            self.assertEqual(result.stdout.count("median"), 2)
            self.assertIn("too slow", result.stderr)

    def test_one_slow_measurement_is_forgiven(self):
        result = self.check_timings("420 120")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("once more", result.stdout)

    def test_a_missing_measurement_fails(self):
        self.assertEqual(self.check_timings("none").returncode, 1)

    def test_a_slower_machine_has_its_own_limit_which_must_be_a_number(self):
        self.assertEqual(self.check_timings("377", STUDIO_RETURN_LIMIT="900").returncode, 0)
        for limit in ("off", "0", "900ms", "a[$(touch x)]"):
            result = self.check_timings("89", STUDIO_RETURN_LIMIT=limit)
            self.assertEqual(result.returncode, 1)
            self.assertIn("must be a number", result.stderr)


if __name__ == "__main__":
    unittest.main()
