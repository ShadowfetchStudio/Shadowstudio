#!/bin/bash
# Build the Import engine from this repository's locks. Set STUDIO_PYTHON to use another prepared environment.
set -euo pipefail
cd "$(dirname "$0")/../Engine"
build="${STUDIO_BUILD:-$PWD/../.build/studio}"
mkdir -p "$build"
build="$(cd "$build" && pwd)"
export VIDEOSHADOWS_BUILD_DIR="$build"
export PLAYWRIGHT_BROWSERS_PATH=0 PYINSTALLER_CONFIG_DIR="$build/pyinstaller" PYTHONDONTWRITEBYTECODE=1
unset PYTHONPATH PYTHONHOME
python="${STUDIO_PYTHON:-$PWD/.venv/bin/python}"
if [[ ! -x "$python" ]]; then
    echo "No engine environment at $python. See Build and verify in README.md." >&2
    exit 1
fi
"$python" environment.py
# Describe this copy of the engine. The environment may hold metadata for another one.
rm -rf "$build/engine-metadata" "$build/third-party-notices"
mkdir -p "$build/engine-metadata/source"
cp pyproject.toml LICENSE "$build/engine-metadata/source/"
cp -R videoshadows "$build/engine-metadata/source/"
(cd "$build/engine-metadata/source" && "$python" -c \
    'from setuptools.build_meta import prepare_metadata_for_build_wheel as prepare; prepare("..")') >/dev/null
export PYTHONPATH="$build/engine-metadata"
"$python" - <<'PY'
import json,os,platform,sys
from pathlib import Path
sys.path.insert(0,"../scripts")
import bundle
import environment
from third_party import collect
from videoshadows import __version__
dest=Path(os.environ["VIDEOSHADOWS_BUILD_DIR"])
(dest/"build-info.json").write_text(json.dumps(dict(version=__version__,architecture=platform.machine(),python=platform.python_version(),ui="native",source=bundle.engine_source(),**environment.record()),indent=2)+"\n")
collect(dest/"third-party-notices")
PY
"$python" -m PyInstaller --clean --noconfirm --workpath "$build/work" --distpath "$build/dist" packaging/engine.spec
test -x "$build/dist/engine/videoshadows-engine"
"$python" - "$build/dist/engine" <<'PYTHON'
import sys
from pathlib import Path
sys.path.insert(0, "../scripts")
import bundle
bundle.record_cache(Path(sys.argv[1]))
PYTHON
