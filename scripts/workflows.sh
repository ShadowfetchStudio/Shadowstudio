#!/bin/bash
# Exercise all handoffs in a fresh project, then relaunch and repeat with new media.
set -euo pipefail
cd "$(dirname "$0")/.."
parent=${1:?Usage: scripts/workflows.sh DISPOSABLE_PARENT}
[[ $parent = /* && -d $parent ]] || { echo "Supply an existing absolute scratch directory." >&2; exit 2; }
root=$(mktemp -d "$parent/studio-rooms.XXXXXXXX")
echo "$root"
export STUDIO_WORKFLOW_ROOT="$root" HOME="$root/home" CFFIXED_USER_HOME="$root/home" TMPDIR="$root/tmp/"
export CLIPSHADOWS_ROOT="$root/edit" WIRESHADOWS_HOME="$root/wire" VOICESHADOWS_ROOT="$root/voice"
export VIDEOSHADOWS_HOME="$root/download" STREAMSHADOWS_TEST_DIRECTORY="$root/stream" CS_TEST_ROOT="$root/tmp"
export PYTHONDONTWRITEBYTECODE=1
unset VOICESHADOWS_RUNTIME VOICESHADOWS_SUPPORT
mkdir -p "$HOME" "$TMPDIR" "$STREAMSHADOWS_TEST_DIRECTORY" "$VOICESHADOWS_ROOT/runtime"
# The test executable has no bundled resources. Give it a valid, disposable checkout.
cp Resources/runtime/engine.py "$VOICESHADOWS_ROOT/runtime/"
if [[ -z "${VIDEOSHADOWS_ENGINE:-}" ]]; then
    export VIDEOSHADOWS_ENGINE_PYTHON="${STUDIO_PYTHON:-$PWD/Engine/.venv/bin/python}"
    export PYTHONPATH="$PWD/Engine"
    [[ -x "$VIDEOSHADOWS_ENGINE_PYTHON" ]] || { echo "Prepare Engine/.venv or set VIDEOSHADOWS_ENGINE." >&2; exit 2; }
fi
# The first phase leaves Wire's settings for the second, whose test removes them from the account's own
# Preferences folder. Remove them here if the second phase never finishes.
if [[ -n "${STUDIO_PREFERENCES_ROOT:-}" ]]; then
    export STUDIO_PREFERENCES_ROOT="$root/preferences"
    mkdir -m 700 "$STUDIO_PREFERENCES_ROOT"
else
    trap '(($? == 0)) || python3 -B scripts/leftovers.py "$WIRESHADOWS_HOME"' EXIT
fi
trap 'exit 130' INT
trap 'exit 143' HUP TERM
for phase in new returning; do
    export STUDIO_WORKFLOW_PHASE="$phase"
    folder="$root/$phase"
    mkdir -p "$folder/library/item"
    color=blue
    if [[ $phase == returning ]]; then color=orange; fi
    ffmpeg -nostdin -v error -f lavfi -i "color=c=$color:s=640x360:r=24" -frames:v 1 "$folder/Still.png"
    ffmpeg -nostdin -v error -f lavfi -i "sine=f=440:d=2:r=48000" "$folder/Tone.wav"
    ffmpeg -nostdin -v error -f lavfi -i 'testsrc2=size=640x360:rate=24:duration=2' \
        -c:v libx264 -threads 2 -preset ultrafast "$folder/Local.mov"
    ffmpeg -nostdin -v error -f lavfi -i "color=c=$color:s=480x270:r=30:d=1" -c:v libx264 \
        -threads 2 -preset ultrafast "$folder/library/item/Clip.mp4"
    python3 -B - "$phase" "$folder/library/item" <<'PY'
from pathlib import Path
import hashlib, json, sys
job, path = sys.argv[1], Path(sys.argv[2])
clip = (path / "Clip.mp4").read_bytes()
(path / "manifest.json").write_text(json.dumps({
    "job_id": job, "title": job, "options": {}, "files": [{
        "name": "Clip.mp4", "bytes": len(clip), "sha256": hashlib.sha256(clip).hexdigest()
    }]
}))
PY
    swift test --scratch-path "${STUDIO_WORKFLOW_BUILD:-$parent/workflow-build}" -j "${STUDIO_BUILD_JOBS:-3}" --no-parallel --filter workspaceHandoffs 2>&1 | tee "$folder/workflows.log"
    for room in capture voice stream download wire; do
        grep -q "^HANDOFF $phase $room " "$folder/workflows.log" || {
            echo "Missing $phase $room handoff." >&2
            exit 1
        }
    done
done
