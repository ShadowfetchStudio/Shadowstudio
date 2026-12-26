"""The bundle rules, on small synthetic apps signed ad hoc. No release identity is used."""
import json
import os
from pathlib import Path
import plistlib
import pwd
import shutil
import subprocess
import tempfile
import unittest
from unittest import mock
import zipfile
import zlib

from scripts import bundle

ROOT = Path(__file__).resolve().parents[2]


class BundleTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = Path(tempfile.mkdtemp())
        cls.model = cls.folder / "Model.app"
        resources = cls.model / "Contents/Resources"
        internal = resources / "engine/_internal"
        (cls.model / "Contents/MacOS").mkdir(parents=True)
        (internal / "THIRD-PARTY-NOTICES/python").mkdir(parents=True)
        source = cls.folder / "main.c"
        source.write_text("int main(void) { return 0; }\n")

        def compiled(path, *options):
            path.parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(["xcrun", "clang", "-arch", "arm64", *options, str(source), "-o", str(path)], check=True)

        stamp = "-Wl,-w,-platform_version,macos,15.0,15.0"
        compiled(cls.model / "Contents/MacOS/Shadowstudio", stamp)
        for name in bundle.PROGRAMS:
            compiled(resources / "engine" / (name if name == "videoshadows-engine" else f"_internal/{name}"), stamp)
        compiled(internal / "libctranslate2.4.dylib", "-dynamiclib")
        for name in bundle.REQUIRED:
            if not (resources / name).exists():
                (resources / name).parent.mkdir(parents=True, exist_ok=True)
                (resources / name).write_text("fixture\n")
        for kind in ("*.md", "*.py"):
            for path in (ROOT / "Resources").glob(kind):
                shutil.copy(path, resources)
        shutil.copytree(ROOT / "Licenses", resources / "Licenses", dirs_exist_ok=True)
        shutil.copy(ROOT / "Info.plist", cls.model / "Contents")
        # Notices that live inside the packaged engine.
        for entry in json.loads((ROOT / "Licenses/Native/index.json").read_text())["libraries"]:
            for text in entry["texts"]:
                path = resources / text.replace("*", "1")
                if not path.exists():
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text("fixture\n")
        lock = (ROOT / "Engine/requirements-lock.txt").read_text()
        name, version = next(line for line in lock.splitlines() if line.startswith("yt-dlp==")).split()[0].split("==")
        (internal / "build-info.json").write_text(json.dumps({"packages": {name: version}, "source": bundle.engine_source()}))
        notices = internal / "THIRD-PARTY-NOTICES"
        (notices / name).mkdir()
        (notices / name / "LICENSE").write_text("fixture\n")
        (notices / "INDEX.json").write_text(json.dumps([{"name": name, "version": version, "texts": ["LICENSE"]}]))
        bundle.sign(cls.model)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.folder)

    def copy(self, suffix=""):
        app = self.folder / f"{self._testMethodName}{suffix}.app"
        subprocess.run(["ditto", str(self.model), str(app)], check=True)
        return app

    def problems(self, app, release=False):
        return bundle.check(app, release)[0]

    def codesign(self, path, *options):
        subprocess.run(["codesign", "--force", "--sign", "-", *map(str, options), str(path)],
                       check=True, capture_output=True)

    def test_a_local_build_passes(self):
        self.assertEqual(self.problems(self.model), [])
        self.assertIn("not signed with a Developer ID", self.problems(self.model, release=True))

    def test_an_app_without_its_entitlements_fails(self):
        # Build 23 shipped like this, and macOS refused the microphone and camera.
        app = self.copy()
        self.codesign(app)
        self.assertEqual(self.problems(app), ["Contents/MacOS/Shadowstudio has the wrong entitlements: none"])

    def test_a_forbidden_entitlement_fails(self):
        app = self.copy()
        allowed = plistlib.loads((ROOT / "Resources/Shadowstudio.entitlements").read_bytes())
        granted = self.folder / "loose.entitlements"
        granted.write_bytes(plistlib.dumps({**allowed, "com.apple.security.cs.disable-library-validation": True}))
        self.codesign(app, "--entitlements", granted)
        self.assertTrue(any("forbidden entitlement: com.apple.security.cs.disable-library-validation" in text
                            for text in self.problems(app)))

    def test_an_ad_hoc_build_must_not_be_hardened(self):
        app = self.copy()
        self.codesign(app, "--options", "runtime", "--entitlements", ROOT / "Resources/Shadowstudio.entitlements")
        self.assertTrue(any("ad hoc with the hardened runtime" in text for text in self.problems(app)))

    def test_a_changed_or_missing_file_fails(self):
        app = self.copy()
        (app / "Contents/Resources/recovery.py").unlink()
        found = self.problems(app)
        self.assertIn("missing file: recovery.py", found)
        self.assertTrue(any(text.startswith("signature does not verify") for text in found))

    def test_another_design_version_fails(self):
        app = self.copy()
        main = app / "Contents/MacOS/Shadowstudio"
        subprocess.run(["vtool", "-set-build-version", "macos", "15.0", "27.0", "-replace", "-output", str(main), str(main)],
                       check=True, capture_output=True)
        bundle.sign(app)
        self.assertEqual(self.problems(app), [f"the app is stamped {{'minos': '15.0', 'sdk': '27.0'}}, not {bundle.STAMP}"])

    def test_engine_contents(self):
        app = self.copy()
        internal = app / bundle.ENGINE / "_internal"
        shutil.copy(internal / "libctranslate2.4.dylib", internal / "libunknown.1.dylib")
        (internal / "onnxruntime/capi").mkdir(parents=True)
        shutil.copy(internal / "libctranslate2.4.dylib", internal / "onnxruntime/capi/libonnxruntime.9.dylib")
        (internal / "build-info.json").write_text(json.dumps({"packages": {"yt-dlp": "1"}}))
        bundle.sign(app)
        found = self.problems(app)
        self.assertIn("no license notice for engine/_internal/libunknown.1.dylib", found)
        self.assertIn("unused library: libonnxruntime.9.dylib", found)
        self.assertTrue(any(text.startswith("engine package yt-dlp is 1, but the lock has ") for text in found))

    def test_a_missing_notice_text_fails(self):
        app = self.copy()
        (app / "Contents/Resources/Licenses/Native/CTranslate2.txt").unlink()
        bundle.sign(app)
        self.assertIn("notice text for CTranslate2 4.9.1 is missing: Licenses/Native/CTranslate2.txt", self.problems(app))

    def test_bundled_gpl_ffmpeg_or_x264_fails(self):
        for name in ("ffmpeg", "ffmpeg-mac", "ffprobe", "libx264.165.dylib", "libx265.217.dylib", "libavcodec.61.dylib"):
            app = self.copy(name.replace(".", "_"))
            internal = app / bundle.ENGINE / "_internal"
            shutil.copy(internal / "libctranslate2.4.dylib", internal / name)
            bundle.sign(app)
            found = self.problems(app)
            self.assertIn(f"forbidden bundled GPL media binary: {bundle.ENGINE}/_internal/{name}", found)

    def test_a_component_without_any_text_fails(self):
        app = self.copy()
        index = app / "Contents/Resources/Licenses/Native/index.json"
        data = json.loads(index.read_text())
        next(entry for entry in data["libraries"] if entry["name"].startswith("SVT-AV1"))["texts"] = []
        index.write_text(json.dumps(data))
        notices = app / bundle.ENGINE / "_internal/THIRD-PARTY-NOTICES"
        (notices / "INDEX.json").write_text(json.dumps([{"name": "Example", "texts": []}]))
        bundle.sign(app)
        found = self.problems(app)
        self.assertIn("no license text for SVT-AV1 4.3.0", found)
        self.assertIn("no license text for Example", found)
        self.assertIn("no license notice for yt-dlp", found)

    def test_every_listed_component_has_a_text(self):
        data = json.loads((ROOT / "Licenses/Native/index.json").read_text())
        for entry in [*data["libraries"], *data["packages"].values()]:
            self.assertTrue(entry["texts"], entry)
            for text in entry["texts"]:
                if text.startswith("Licenses/"):
                    self.assertTrue((ROOT / text).read_text().strip(), text)
        svt = next(entry for entry in data["libraries"] if entry["name"].startswith("SVT-AV1"))
        self.assertEqual(len(svt["texts"]), 2)

    def test_malformed_engine_records_report_actionable_failures(self):
        app = self.copy()
        info = app / bundle.ENGINE / "_internal/build-info.json"
        (app / "Contents/Resources/Licenses/Native/CTranslate2.txt").unlink()
        for entry in (b"{", b"\xff", b"null", b"[]", b'{"packages":[]}', b'{"packages":{"a":null}}'):
            with self.subTest(entry=entry):
                info.write_bytes(entry)
                self.assertFalse(bundle.engine_is_current(app / bundle.ENGINE))
                problems = bundle.package_problems(app)
                self.assertEqual(len(problems), 1)
                self.assertIn("Import engine", problems[0])
                notices = bundle.notice_problems(app)
                self.assertTrue(any("CTranslate2.txt" in problem for problem in notices))
                self.assertNotIn(problems[0], notices)

    def test_an_engine_built_from_other_source_fails(self):
        app = self.copy()
        info = app / bundle.ENGINE / "_internal/build-info.json"
        for source in ("0" * 64, None):
            info.write_text(json.dumps({**json.loads(info.read_text()), "source": source}))
            bundle.sign(app)
            self.assertEqual(self.problems(app), ["the Import engine was built from different source, locks or notices"])

    def test_a_path_from_the_builders_mac_fails(self):
        home = pwd.getpwuid(os.getuid()).pw_dir
        places = {"links/one": f"{home}/project/thing".encode(), "links/two": str(ROOT).encode(),
                  "libctranslate2.4.dylib": f"\0{home}/build/x.c\0".encode()}
        with mock.patch.dict(os.environ, {"STUDIO_BUILD": "/Volumes/Example/build area"}):
            os.environ.pop("GITHUB_ACTIONS", None)
            for number, (name, content) in enumerate([*places.items(), ("links/three", b"/Volumes/Example/build area/dist")]):
                app = self.copy(str(number))
                path = app / bundle.ENGINE / "_internal" / name
                path.parent.mkdir(exist_ok=True)
                with path.open("ab") as handle:
                    handle.write(content)
                found, _ = bundle.path_problems(app, False)
                self.assertEqual(found, [f"holds a path from the Mac that built it: {path.relative_to(app)}"])

    def test_a_builders_path_inside_compressed_code_fails(self):
        home = pwd.getpwuid(os.getuid()).pw_dir.encode()
        app = self.copy()
        internal = app / bundle.ENGINE / "_internal"
        with mock.patch.dict(os.environ):
            os.environ.pop("GITHUB_ACTIONS", None)
            with (internal.parent / "videoshadows-engine").open("ab") as handle:
                handle.write(b"x\x9cx\xda" + zlib.compress(b"module" * 50 + home + b"/lib"))
            with zipfile.ZipFile(internal / "library.zip", "w", zipfile.ZIP_DEFLATED) as archive:
                archive.writestr("module.pyc", b"module" * 50 + home + b"/lib")
            self.assertEqual(len(bundle.path_problems(app, False)[0]), 2)

    def on_a_builders_own_mac(self):
        """A hosted runner leaves out its shared home folder and says so. These tests are about a person's Mac."""
        patch = mock.patch.dict(os.environ)
        patch.start()
        self.addCleanup(patch.stop)
        os.environ.pop("GITHUB_ACTIONS", None)

    def test_a_hosted_runner_leaves_out_only_its_shared_home_and_says_so(self):
        home = pwd.getpwuid(os.getuid()).pw_dir
        app = self.copy()
        internal = app / bundle.ENGINE / "_internal"
        (internal / "published").write_text(f"{home}/published/library.py")
        with mock.patch.dict(os.environ, {"GITHUB_ACTIONS": "true"}):
            self.assertEqual(bundle.path_problems(app, False),
                             ([], ["the shared home folder of this hosted runner was not searched for"]))
            # The checkout itself is still searched for.
            (internal / "ours").write_text(str(ROOT / "Sources/Example.swift"))
            found, _ = bundle.path_problems(app, False)
            self.assertEqual(found, [f"holds a path from the Mac that built it: {(internal / 'ours').relative_to(app)}"])

    def test_other_paths_are_not_mistaken_for_the_builders(self):
        self.on_a_builders_own_mac()
        app = self.copy()
        text = app / bundle.ENGINE / "_internal/other"
        text.write_text(f"{pwd.getpwuid(os.getuid()).pw_dir}-other/x /Applications/Example /private/tmp/x")
        self.assertEqual(bundle.path_problems(app, False), ([], []))

    def test_only_a_test_builds_own_program_may_name_its_source(self):
        self.on_a_builders_own_mac()
        app = self.copy()
        with (app / "Contents/MacOS/Shadowstudio").open("ab") as handle:
            handle.write(str(ROOT / "Sources/Example.swift").encode())
        found, notes = bundle.path_problems(app, True)
        self.assertEqual((found, len(notes)), ([], 1))
        found, notes = bundle.path_problems(app, False)
        self.assertEqual((len(found), notes), (1, []))

    def test_release_signing_is_hardened_and_refuses_test_builds(self):
        app = self.copy()
        with mock.patch.object(bundle, "output", return_value=(0, b"", "")) as run:
            bundle.sign(app, "Example identity")
        commands = [[str(part) for part in call.args] for call in run.call_args_list]
        self.assertEqual(commands[-1][-1], str(app))
        for command in commands:
            self.assertIn("--timestamp", command)
            self.assertEqual(command[command.index("--options") + 1], "runtime")
            name = Path(command[-1]).name
            self.assertEqual("--entitlements" in command, name in bundle.JIT or name == app.name)
        info = app / "Contents/Info.plist"
        info.write_bytes(plistlib.dumps({**plistlib.loads(info.read_bytes()), "CFBundleIdentifier": bundle.PRODUCT + ".test"}))
        with self.assertRaises(SystemExit):
            bundle.sign(app, "Example identity")

    def test_source_entitlements_are_safe(self):
        for name in ("Shadowstudio", "Engine"):
            granted = plistlib.loads((ROOT / f"Resources/{name}.entitlements").read_bytes())
            self.assertFalse(bundle.FORBIDDEN & granted.keys())
