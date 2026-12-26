"""Exercise the release verifier's real audio fixture without modifying an installed app."""
import array
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest
from unittest import mock


ROOT = Path(__file__).resolve().parents[2]
decode = runpy.run_path(str(ROOT / "scripts/verify-engine.py"))["decode_fixture"]


class SpeechFixtureTests(unittest.TestCase):
    @unittest.skipUnless(shutil.which("ffmpeg"), "Host FFmpeg required")
    def test_mp3_becomes_nonempty_mono_16khz_float_audio(self):
        with tempfile.TemporaryDirectory() as folder:
            pcm = Path(folder) / "speech.f32"
            decode(ROOT / "Tests/VoiceShadowsTests/fixtures/librivox_sample_128kb.mp3", pcm)
            audio = array.array("f", pcm.read_bytes())
            self.assertTrue(96 * 16000 < len(audio) < 99 * 16000)
            self.assertGreater(max(audio), 0.01)

    def test_no_silent_success_on_missing_tool_or_bad_output(self):
        with tempfile.TemporaryDirectory() as folder:
            target = Path(folder) / "samples"
            for error in (FileNotFoundError(), subprocess.CalledProcessError(1, "ffmpeg")):
                with mock.patch("subprocess.run", side_effect=error), self.assertRaises(type(error)):
                    decode("sample", target)
            for raw in (b"", b"bad"):
                target.write_bytes(raw)
                with mock.patch("subprocess.run"), self.assertRaises(ValueError):
                    decode("sample", target)
