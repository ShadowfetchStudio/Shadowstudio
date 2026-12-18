#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../Engine"
build="${STUDIO_BUILD:-$PWD/../.build/studio}"
mkdir -p "$build"
export VIDEOSHADOWS_BUILD_DIR="$(cd "$build" && pwd)"
export PLAYWRIGHT_BROWSERS_PATH=0 PYINSTALLER_CONFIG_DIR="$VIDEOSHADOWS_BUILD_DIR/pyinstaller"
python="${STUDIO_PYTHON:-$PWD/.venv/bin/python}"
"$python" -B - <<'PY'
import json,os,platform
from pathlib import Path
from third_party import collect
from videoshadows import __version__
dest=Path(os.environ["VIDEOSHADOWS_BUILD_DIR"])
(dest/"build-info.json").write_text(json.dumps(dict(version=__version__,architecture=platform.machine(),python=platform.python_version(),ui="native")))
collect(dest/"third-party-notices")
PY
"$python" -B -m PyInstaller --clean --noconfirm --workpath "$build/work" --distpath "$build/dist" packaging/engine.spec
test -x "$build/dist/engine/videoshadows-engine"
