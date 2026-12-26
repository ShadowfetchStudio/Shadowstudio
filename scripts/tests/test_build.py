"""What build.sh packages for each configuration. Stand-ins take the place of the compilers. Nothing is opened."""
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile
import unittest

from scripts import bundle

ROOT = Path(__file__).resolve().parents[2]
SWIFT = """#!/bin/bash
[[ "$*" != *--show-bin-path* ]] || echo "$PRODUCTS"
"""
ICONUTIL = """#!/bin/bash
touch "${@: -1}"
"""


class BuildTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.root = Path(tempfile.mkdtemp())
        cls.addClassCleanup(shutil.rmtree, cls.root)
        for name in ("Resources", "Licenses"):
            shutil.copytree(ROOT / name, cls.root / name)
        for name in ("Info.plist", "LICENSE", "scripts/build.sh", "Sources/ClipShadows/TitleBackground.mov"):
            (cls.root / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / name, cls.root / name)
        # Signing, the engine and the bundle check have their own tests.
        (cls.root / "scripts/bundle.py").write_text("")
        # The stand-in compiler creates plain text. Real Mach-O fixtures live in test_runtime_paths.py.
        (cls.root / "scripts/runtime_paths.py").write_text("")
        for name, text in {"swift": SWIFT, "iconutil": ICONUTIL, "strip": "#!/bin/bash\n"}.items():
            tool = cls.root / "tools" / name
            tool.parent.mkdir(exist_ok=True)
            tool.write_text(text)
            tool.chmod(0o755)
        for name in ("products/Shadowstudio", "engine/videoshadows-engine"):
            (cls.root / name).parent.mkdir()
            (cls.root / name).write_text("stand-in")
        cls.release, cls.debug = cls.build(), cls.build(CONFIGURATION="debug")

    @classmethod
    def build(cls, **configuration):
        environment = {key: value for key, value in os.environ.items() if key not in ("CONFIGURATION", "STUDIO_SWIFT_BUILD")}
        environment.update(PATH=f"{cls.root / 'tools'}:{environment['PATH']}", PRODUCTS=str(cls.root / "products"),
                           STUDIO_BUILD=str(cls.root / "build"), ENGINE_DIST=str(cls.root / "engine"), **configuration)
        return subprocess.run(["bash", str(cls.root / "scripts/build.sh")], env=environment, capture_output=True, text=True)

    def info(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)
        # The release tool takes the last line of the output, so it holds the app's path and nothing else.
        app = Path(result.stdout.removesuffix("\n"))
        self.assertEqual(app.name, "Shadow Studio.app")
        return plistlib.loads((app / "Contents/Info.plist").read_bytes())

    def test_a_copy_with_the_shipped_identity_comes_with_a_warning(self):
        self.assertEqual(self.info(self.release)["CFBundleIdentifier"], "studio.shadowfetch.shadowstudio")
        for text in ("Do not open", "real Shadow Studio settings, saved keys and libraries", "CONFIGURATION=debug"):
            self.assertIn(text, self.release.stderr)

    def test_a_test_copy_has_its_own_identity_and_no_warning(self):
        self.assertEqual(self.info(self.debug)["CFBundleIdentifier"], "studio.shadowfetch.shadowstudio.test")
        self.assertNotIn("Do not open", self.debug.stderr)

    def test_only_the_shipped_app_offers_to_open_projects(self):
        """Finder could otherwise open someone's project in a leftover test copy."""
        def ranks(info):
            return [(kind["CFBundleTypeName"], kind["LSHandlerRank"]) for kind in info["CFBundleDocumentTypes"]]
        source = plistlib.loads((ROOT / "Info.plist").read_bytes())
        self.assertEqual(self.info(self.release), source)
        self.assertEqual(ranks(source), [("ClipShadows Project", "Alternate")])
        self.assertEqual(ranks(self.info(self.debug)), [(name, "None") for name, _ in ranks(source)])

    def test_the_bundle_check_knows_both_kinds(self):
        for result, test in ((self.release, False), (self.debug, True)):
            self.info(result)
            app = Path(result.stdout.removesuffix("\n"))
            self.assertEqual(bundle.identity_problems(app), (test, []))
        # A test copy that offers to open projects is refused.
        path = app / "Contents/Info.plist"
        info = plistlib.loads(path.read_bytes())
        self.addCleanup(path.write_bytes, path.read_bytes())
        info["CFBundleDocumentTypes"][0]["LSHandlerRank"] = "Alternate"
        path.write_bytes(plistlib.dumps(info))
        self.assertEqual(len(bundle.identity_problems(app)[1]), 1)

    def test_the_readme_warns_before_it_explains_the_build(self):
        steps = (ROOT / "README.md").read_text().split("\n./scripts/build.sh\n", 1)[1]
        warning = steps.split("\n\n")[1]
        for text in ("Do not open the app", "real Shadow Studio settings, saved keys and libraries", "CONFIGURATION=debug"):
            self.assertIn(text, warning)


if __name__ == "__main__":
    unittest.main()
