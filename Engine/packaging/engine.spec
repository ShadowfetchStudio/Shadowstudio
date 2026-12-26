# The Python engine embedded in Shadow Studio (Contents/Resources/engine).
# yt-dlp, Playwright (headless Chromium) and faster-whisper. Built by scripts/build-engine.sh.
# FFmpeg stays external (installed on demand or via Homebrew); no GPL FFmpeg/x264/x265 libraries are bundled.
from PyInstaller.utils.hooks import collect_all, copy_metadata
from pathlib import Path
import os
import json
import sys
root = Path(SPECPATH).parent
sys.path.insert(0, str(root))
import environment
build = Path(os.environ['VIDEOSHADOWS_BUILD_DIR'])

datas = [(str(build/"build-info.json"), "."), (str(build/"third-party-notices"), "THIRD-PARTY-NOTICES"), (str(root/"LICENSE"), ".")]
binaries = []
hiddenimports = ['videoshadows.bridge', 'videoshadows.cli', 'videoshadows.background', 'videoshadows.migration']
for package in ('yt_dlp', 'yt_dlp_ejs', 'playwright', 'faster_whisper', 'ctranslate2'):
    d, b, h = collect_all(package); datas += d; binaries += b; hiddenimports += h
for package in ('videoshadows', 'yt-dlp', 'yt-dlp-ejs', 'playwright', 'faster-whisper', 'ctranslate2', 'tokenizers', 'huggingface-hub'):
    datas += copy_metadata(package)
a = Analysis([str(root/'engine_run.py')], pathex=[str(environment.neutral_sysconfig(build/"engine-python")), str(root)], binaries=binaries, datas=datas, hiddenimports=hiddenimports,
             excludes=['pytest', 'ruff', 'pip_audit', 'PySide6', 'shiboken6', 'PyQt6', 'PyQt5', 'PySide2', 'tkinter', 'av',
                       *environment.unlocked_modules(),
                       'videoshadows.app', 'videoshadows.player', 'videoshadows.table', 'videoshadows.worker'],
             noarchive=False)
# Discovery uses headless Chromium only; drop the full Chrome app (its nested signed frameworks break bundles)
# and Playwright's bundled ffmpeg-mac (video recording is unused; FFmpeg is installed on demand).
# onnxruntime's Python module links its own copy of the runtime. The separate C library is never loaded.
_EXCLUDED_GPL = ('ffmpeg', 'ffprobe', 'libx264', 'libx265', 'libavcodec', 'libavdevice', 'libavfilter',
                 'libavformat', 'libavutil', 'libswresample', 'libswscale')
def needed(entry):
    names = [str(value).replace('\\', '/') for value in entry[:2]]
    basenames = [Path(name).name.lower() for name in names]
    # Playwright's .links hold the path of the environment that installed the browser.
    if any('/.local-browsers/chromium-' in name or '/.local-browsers/ffmpeg-' in name
           or '/.local-browsers/.links/' in name or 'onnxruntime/capi/libonnxruntime.' in name for name in names):
        return False
    if any(base.startswith(_EXCLUDED_GPL) for base in basenames):
        return False
    return True
a.binaries = [entry for entry in a.binaries if needed(entry)]
a.datas = [entry for entry in a.datas if needed(entry)]
# The engine must come from this folder and its packages from the lock.
for name, source, _ in a.pure:
    if name.split('.')[0] == 'videoshadows' and root not in Path(source).resolve().parents:
        raise SystemExit(f'{name} came from another copy of the engine: {source}')
included = environment.shipped(source for _, source, kind in [*a.pure, *a.binaries, *a.datas] if source and kind != 'SYMLINK')
# Keep the entire locked build environment separate from the packages that own collected files.
record_path = build / "build-info.json"
record = json.loads(record_path.read_text(encoding="utf-8"))
record["included_packages"] = included
record_path.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, [], exclude_binaries=True, name='videoshadows-engine', console=True, codesign_identity=None)
coll = COLLECT(exe, a.binaries, a.datas, name='engine')
