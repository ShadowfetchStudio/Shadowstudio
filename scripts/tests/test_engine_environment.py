"""The engine build stops unless its Python environment matches this repository's locks.

Runs with the Python that builds the engine, from STUDIO_PYTHON or Engine/.venv.
"""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
PYTHON = Path(os.environ.get("STUDIO_PYTHON") or ROOT / "Engine/.venv/bin/python")
CHANGED = """
import environment
found = environment.problems(lambda name: "0.0.1" if name == "yt-dlp" else None if name == "pyinstaller" else environment.installed(name))
print("\\n".join(found))
"""


@unittest.skipUnless(PYTHON.is_file(), "No engine environment. Set STUDIO_PYTHON.")
class EngineEnvironmentTests(unittest.TestCase):
    def run_python(self, *arguments, folder=ROOT / "Engine"):
        environment = {key: value for key, value in os.environ.items() if key not in ("PYTHONPATH", "PYTHONHOME")}
        return subprocess.run([str(PYTHON), "-B", *arguments], cwd=folder, env=environment, capture_output=True, text=True)

    def test_a_changed_or_missing_package_is_named(self):
        result = self.run_python("-c", CHANGED)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("this environment has 0.0.1", result.stdout)
        self.assertIn("this environment does not have it", result.stdout)
        self.assertRegex(result.stdout, r"(?m)^yt-dlp: ")
        self.assertRegex(result.stdout, r"(?m)^pyinstaller: ")

    def test_the_build_stops_before_packaging(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            shutil.copytree(ROOT / "Engine", root / "Engine", ignore=shutil.ignore_patterns(".venv", "__pycache__"))
            (root / "scripts").mkdir()
            for name in ("build-engine.sh", "bundle.py"):
                shutil.copy(ROOT / "scripts" / name, root / "scripts")
            lock = root / "Engine/requirements-lock.txt"
            text = lock.read_text()
            self.assertIn("\nyt-dlp==", text)
            lock.write_text(text.replace("\nyt-dlp==", "\nyt-dlp==1", 1))
            result = subprocess.run(["bash", str(root / "scripts/build-engine.sh")], capture_output=True, text=True,
                                    env={**os.environ, "STUDIO_PYTHON": str(PYTHON), "STUDIO_BUILD": str(root / "build")})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("does not match this repository", result.stderr)
            self.assertIn("yt-dlp: requirements-lock.txt has 1", result.stderr)
            self.assertFalse((root / "build/dist").exists())
