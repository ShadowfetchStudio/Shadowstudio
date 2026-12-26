"""Run speech detection and the hidden browser inside a packaged Import engine, with its own Python and ONNX libraries.

    "$STUDIO_PYTHON" -B scripts/verify-engine.py PATH/TO/engine EMPTY_FOLDER

Use the Python that built the engine. The engine is copied into the folder first, and only
the copy is changed: its start-up script is replaced so that this check can run inside it.
No speech model is needed, and nothing is downloaded.
"""
import marshal
import os
from pathlib import Path
import struct
import subprocess
import sys
import zlib

ENTRY = "engine_run"
START = "import sys; exec(compile(open(sys.argv[1], encoding='utf-8').read(), 'check', 'exec'))"
CHECK = """
import importlib.util, sys, numpy, ctranslate2, tokenizers, onnxruntime
from pathlib import Path
assert importlib.util.find_spec('av') is None, 'PyAV must not be bundled'
from videoshadows.media_tools import speech_model_class
speech_model_class()
from faster_whisper.vad import get_speech_timestamps
inside = Path(sys._MEIPASS).resolve()
for module in (numpy, ctranslate2, tokenizers, onnxruntime):
    assert inside in Path(module.__file__).resolve().parents, module.__file__
sound = numpy.fromfile(sys.argv[2], dtype='<f4')
assert sound.size and numpy.isfinite(sound).all(), 'no usable speech samples'
found = get_speech_timestamps(sound)
assert found, 'no speech was found in the recording'
assert not get_speech_timestamps(numpy.zeros(16000 * 3, dtype='float32')), 'speech was found in silence'
from playwright.sync_api import sync_playwright
with sync_playwright() as tools:
    browser = tools.chromium.launch()
    page = browser.new_page()
    page.set_content('<title>Ready</title>')
    assert page.title() == 'Ready'
    browser.close()
print('The hidden browser works.')
print(f'Speech detection works: {len(found)} spoken part(s) in {len(sound) / 16000:.1f} seconds, none in silence.')
"""


def replace_start(program):
    """Swap the start-up script in place, so the rest of the program stays as packaged."""
    from PyInstaller.archive.readers import CArchiveReader
    archive = CArchiveReader(str(program))
    offset, room, _, packed, kind = archive.toc[ENTRY]
    code = marshal.dumps(compile(START, ENTRY, "exec"))
    data = zlib.compress(code, 9) if packed else code
    if len(data) > room:
        raise SystemExit("The packaged start-up script is smaller than this check expects.")
    # The table entry is offset, stored length, full length, compression flag and type.
    old = struct.pack("!IIIBc", offset, room, archive.toc[ENTRY][2], packed, kind.encode())
    new = struct.pack("!IIIBc", offset, len(data), len(code), packed, kind.encode())
    whole = bytearray(program.read_bytes())
    if whole.count(old) != 1:
        raise SystemExit("The packaged program's contents table was not recognized.")
    at = whole.index(old)
    whole[at:at + len(old)] = new
    start = archive._start_offset + offset
    whole[start:start + len(data)] = data
    program.write_bytes(whole)


def decode_fixture(source, target):
    """Use the host decoder for the MP3. Only 16 kHz mono float samples enter the test engine."""
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(source),
                    "-vn", "-ar", "16000", "-ac", "1", "-f", "f32le", "-acodec", "pcm_f32le", str(target)],
                   check=True, timeout=60)
    if not target.stat().st_size or target.stat().st_size % 4:
        raise ValueError("No complete audio samples in the speech fixture.")


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    engine, scratch = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    if not scratch.is_dir() or any(scratch.iterdir()):
        raise SystemExit("Give an existing empty folder.")
    unused = sorted(engine.glob("_internal/onnxruntime/capi/libonnxruntime.*"))
    if unused:
        raise SystemExit(f"The engine ships a library it never loads: {unused[0].name}")
    copy, home, check = scratch / "engine", scratch / "home", scratch / "check.py"
    subprocess.run(["ditto", engine, copy], check=True)
    program = copy / "videoshadows-engine"
    replace_start(program)
    subprocess.run(["codesign", "--force", "--sign", "-", program], check=True, capture_output=True)
    home.mkdir()
    check.write_text(CHECK, encoding="utf-8")
    speech = Path(__file__).resolve().parents[1] / "Tests/VoiceShadowsTests/fixtures/librivox_sample_128kb.mp3"
    pcm = scratch / "speech.f32"
    decode_fixture(speech, pcm)
    environment = {"HOME": str(home), "CFFIXED_USER_HOME": str(home), "TMPDIR": os.environ.get("TMPDIR", "/tmp"),
                   "PATH": "/usr/bin:/bin", "HF_HUB_OFFLINE": "1", "PLAYWRIGHT_BROWSERS_PATH": "0"}
    raise SystemExit(subprocess.run([program, check, pcm], env=environment, timeout=300).returncode)


if __name__ == "__main__":
    main()
