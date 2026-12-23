import importlib.util
import json
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("crash_reports", pathlib.Path(__file__).parents[1] / "crash-reports.py")
crash_reports = importlib.util.module_from_spec(spec)
spec.loader.exec_module(crash_reports)


class CrashReportTests(unittest.TestCase):
    def test_a_report_names_the_reason_and_the_place(self):
        report = {
            "procName": "Example", "osVersion": {"train": "macOS 27.0.1"}, "exception": {"signal": "SIGTRAP"},
            "asi": {"AppKit": ["The window needs another pass"]}, "usedImages": [{"name": "AppKit"}, {}],
            "lastExceptionBacktrace": [{"imageIndex": 0, "symbol": "layoutPass"}],
            "threads": [{"frames": [{"imageIndex": 0, "symbol": "idle"}]},
                        {"triggered": True, "frames": [{"imageIndex": 1, "imageOffset": 16}, {"imageIndex": 0, "symbol": "crash"}]}],
        }
        text = crash_reports.describe(json.dumps({"app_name": "Example"}) + "\n" + json.dumps(report))
        for words in ("macOS 27.0.1", "SIGTRAP", "The window needs another pass", "AppKit  layoutPass", "Crashed thread 1", "?  0x10", "AppKit  crash"):
            self.assertIn(words, text)
        self.assertNotIn("idle", text)


if __name__ == "__main__":
    unittest.main()
