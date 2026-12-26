"""build.sh must not package an Import engine built from other source."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from scripts import bundle

ROOT = Path(__file__).resolve().parents[2]
SWIFT = "#!/bin/bash\necho reached-swift\nexit 9\n"
# Stands in for PyInstaller. It leaves what the real build leaves for build.sh to read.
REBUILD = """#!/bin/bash
set -e
cd "$(dirname "$0")/.."
echo rebuilt
engine="$STUDIO_BUILD/dist/engine"
mkdir -p "$engine/_internal"
printf 'int main(void) { return 0; }\\n' | xcrun clang -arch arm64 -x c - -o "$engine/videoshadows-engine"
python3 -B -c 'import json, sys; sys.path.insert(0, "scripts"); import bundle; print(json.dumps({"source": bundle.engine_source(), "packages": {"yt-dlp": bundle.pinned_packages()["yt-dlp"]}}))' \\
    > "$engine/_internal/build-info.json"
python3 -B -c 'import sys; sys.path.insert(0,"scripts"); import bundle; bundle.record_cache(bundle.Path(sys.argv[1]))' "$engine"
"""


class EngineReuseTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root)
        shutil.copytree(ROOT / "Engine", self.root / "Engine", ignore=shutil.ignore_patterns(".venv", "__pycache__", "tests"))
        shutil.copytree(ROOT / "Licenses", self.root / "Licenses")
        (self.root / "scripts").mkdir()
        for name in ("build.sh", "bundle.py"):
            shutil.copy(ROOT / "scripts" / name, self.root / "scripts")
        self.program(self.root / "scripts/build-engine.sh", REBUILD)
        self.program(self.root / "tools/swift", SWIFT)

    def program(self, path, text):
        path.parent.mkdir(exist_ok=True)
        path.write_text(text)
        path.chmod(0o755)

    def build(self, **extra):
        environment = {key: value for key, value in os.environ.items() if key not in ("ENGINE_DIST", "STUDIO_SWIFT_BUILD")}
        environment.update(PATH=f"{self.root / 'tools'}:{environment['PATH']}", STUDIO_BUILD=str(self.root / "build"), **extra)
        result = subprocess.run(["bash", str(self.root / "scripts/build.sh")], env=environment, capture_output=True, text=True)
        return result.stdout + result.stderr

    def test_an_edited_engine_is_rebuilt_and_a_current_one_is_reused(self):
        self.assertIn("rebuilt", self.build())
        again = self.build()
        self.assertNotIn("rebuilt", again)
        self.assertIn("reached-swift", again)
        for name in ("Engine/videoshadows/bridge.py", "Engine/requirements-lock.txt", "Engine/packaging/engine.spec",
                     "Licenses/Native/index.json", "scripts/build-engine.sh"):
            path = self.root / name
            path.write_text(path.read_text() + "\n")
            self.assertIn("rebuilt", self.build(), name)

    def test_empty_or_nonexecutable_helpers_are_not_reused(self):
        self.assertIn("rebuilt", self.build())
        helper = self.root / "build/dist/engine/videoshadows-engine"
        helper.write_bytes(b"")
        self.assertIn("rebuilt", self.build())
        helper.chmod(0o644)
        self.assertIn("rebuilt", self.build())

    def test_a_matching_source_cannot_hide_invalid_package_metadata(self):
        self.assertIn("rebuilt", self.build())
        info = self.root / "build/dist/engine/_internal/build-info.json"
        for packages in (None, [], {}, {"fixture": None}):
            with self.subTest(packages=packages):
                data = json.loads(info.read_text())
                data["packages"] = packages
                info.write_text(json.dumps(data))
                stopped = self.build(ENGINE_DIST=str(info.parents[1]))
                self.assertIn("ENGINE_DIST", stopped)
                self.assertNotIn("reached-swift", stopped)
                self.assertIn("rebuilt", self.build())

    def test_a_chosen_engine_that_is_outdated_stops_the_build(self):
        self.build()
        chosen = str(self.root / "build/dist/engine")
        self.assertIn("reached-swift", self.build(ENGINE_DIST=chosen))
        bridge = self.root / "Engine/videoshadows/bridge.py"
        bridge.write_text(bridge.read_text() + "\n")
        for engine in (chosen, str(self.root / "nowhere")):
            stopped = self.build(ENGINE_DIST=engine)
            self.assertIn("ENGINE_DIST", stopped)
            self.assertNotIn("rebuilt", stopped)
            self.assertNotIn("reached-swift", stopped)

    def test_files_that_do_not_ship_do_not_count(self):
        before = bundle.engine_source(self.root)
        for name in ("Engine/tests/test_x.py", "Engine/.venv/lib/x.py", "Engine/videoshadows/__pycache__/x.pyc", "Engine/.DS_Store"):
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("x")
        self.assertEqual(bundle.engine_source(self.root), before)
        (self.root / "Engine/videoshadows/new.py").write_text("")
        self.assertNotEqual(bundle.engine_source(self.root), before)


if __name__ == "__main__":
    unittest.main()
