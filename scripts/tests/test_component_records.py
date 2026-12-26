"""Offline checks for the Import engine and the notice indexes inside a disposable app."""
import json
from pathlib import Path
import tempfile
import unittest
import subprocess

from scripts import bundle


class ComponentRecords(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.base = Path(folder.name)
        cls.program = cls.base / "program"
        subprocess.run(["xcrun", "clang", "-x", "c", "-", "-arch", "arm64", "-o", str(cls.program)],
                       input=b"int main(void) {return 0;}", check=True)
        lock = (bundle.ROOT / "Engine/requirements-lock.txt").read_text()
        cls.version = next(s for s in lock.splitlines() if s.startswith("yt-dlp==")).split()[0].split("==")[1]
        cls.source = bundle.engine_source()

    def setUp(self):
        self.app = self.base / (self._testMethodName + ".app")
        self.resources = self.app / "Contents/Resources"
        self.engine = self.app / bundle.ENGINE
        self.internal = self.engine / "_internal"
        self.notices = self.internal / "THIRD-PARTY-NOTICES"
        self.notice = self.notices / "INDEX.json"
        self.native = self.resources / "Licenses/Native/index.json"
        self.native.parent.mkdir(parents=True)
        self.native.write_text(json.dumps({"libraries": [
            {"name": "Helper", "files": ["videoshadows-engine"], "texts": ["Licenses/Native/Helper.txt"]}]}))
        self.native.with_name("Helper.txt").write_text("Test helper notice\n")
        self.license = self.notices / "yt-dlp/LICENSE"
        self.license.parent.mkdir(parents=True)
        self.license.write_text("Test package notice\n")
        self.entry = {"name": "yt-dlp", "version": self.version, "texts": ["LICENSE"]}
        self.notice.write_text(json.dumps([self.entry]))
        self.binary = self.engine / "videoshadows-engine"
        self.binary.write_bytes(self.program.read_bytes())
        self.binary.chmod(0o700)
        self.info = self.internal / "build-info.json"
        self.data = {"source": self.source, "packages": {"yt-dlp": self.version}}
        self.info.write_text(json.dumps(self.data))
        bundle.record_cache(self.engine)
        self.data = json.loads(self.info.read_text())

    def test_a_different_arm64_executable_cannot_be_substituted(self):
        substitute = self.base / "replacement"
        subprocess.run(["xcrun", "clang", "-x", "c", "-", "-arch", "arm64", "-o", str(substitute)],
                       input=b"int main(void) {return 17;}", check=True)
        self.binary.write_bytes(substitute.read_bytes())
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_cache_cannot_gain_extra_modules_or_become_partial(self):
        extension = self.internal / "changed-module.so"
        extension.write_bytes(b"unexpected fixture extension")
        self.assertFalse(bundle.engine_is_current(self.engine))
        extension.unlink()
        self.assertTrue(bundle.engine_is_current(self.engine))
        self.license.unlink()
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_cached_modules_cannot_link_out_of_tree(self):
        (self.internal / "lib").symlink_to(self.base / "program")
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_consistent_pair(self):
        self.assertTrue(bundle.engine_is_current(self.engine))
        self.assertEqual(bundle.notice_problems(self.app), [])

    def test_missing_helper(self):
        self.binary.unlink()
        self.assertFalse(bundle.engine_is_current(self.engine))
        self.assertIn("missing file: engine/videoshadows-engine", bundle.file_problems(self.app))

    def test_wrong_helper_format(self):
        self.binary.write_bytes(b"executable bit alone is insufficient")
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_version_mismatch_stops_reuse(self):
        self.info.write_text(json.dumps({**self.data, "packages": {"yt-dlp": "0"}}))
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_duplicate_canonical_names_are_invalid(self):
        self.info.write_text(json.dumps({**self.data, "packages": {"yt-dlp": self.version, "YT_DLP": self.version}}))
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_duplicate_json_keys_are_invalid(self):
        self.info.write_text('{"source":"' + self.source + '","packages":{"yt-dlp":"0","yt-dlp":"' + self.version + '"}}')
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_included_packages_must_match_build(self):
        self.info.write_text(json.dumps({**self.data, "included_packages": {"yt-dlp": "0"}}))
        self.assertFalse(bundle.engine_is_current(self.engine))

    def test_missing_or_conflicting_notice_versions(self):
        for version in (None, "", "0", 5):
            with self.subTest(version=version):
                self.notice.write_text(json.dumps([{**self.entry, "version": version}]))
                found = bundle.notice_problems(self.app)
                self.assertTrue(any("yt-dlp" in f and "version" in f for f in found), found)

    def test_duplicate_notice_rejected(self):
        self.notice.write_text(json.dumps([self.entry, {**self.entry, "name": "YT_DLP"}]))
        self.assertTrue(any("duplicate" in f.lower() for f in bundle.notice_problems(self.app)))

    def test_bad_notice_shapes_report_which_file(self):
        for index in (self.native, self.notice):
            original = index.read_bytes()
            for bad in (b"{", b"null", b"[1]", b'{"libraries": {}}', b'[{"name":1}]', b"\xff"):
                with self.subTest(index=index.name, bad=bad):
                    index.write_bytes(bad)
                    self.assertTrue(any(index.name in s for s in bundle.notice_problems(self.app)))
            index.write_bytes(original)

    def test_escaping_notice_stays_outside_inventory(self):
        other = self.notices / "unrelated.txt"
        other.write_text("another component")
        self.notice.write_text(json.dumps([{**self.entry, "texts": ["../unrelated.txt"]}]))
        self.assertTrue(bundle.notice_problems(self.app))

    def test_symlink_does_not_supply_unrelated_text(self):
        other = self.base / "sibling.txt"
        other.write_text("another component")
        self.license.unlink()
        self.license.symlink_to(other)
        self.assertTrue(bundle.notice_problems(self.app))

    def test_whitespace_does_not_count_as_a_license(self):
        self.license.write_text("  \n\t")
        self.assertTrue(bundle.notice_problems(self.app))
