#!/bin/bash
# Long recording through the app's capture, recording and storage code, then a full decode.
# Records only this harness's own content, hidden below the desktop picture.
# MODE=audio plays and records only this process's quiet tone at 1080p. No microphone.
# MODE=system-silent requests stereo system audio with no playback or mic. Only the test process is included.
# MODE=build compiles without starting capture.
# Needs a logged-in GUI session; no screen-recording permission or prompt is involved.
#
#   scripts/endurance-recording.sh [output-folder]
#   PRESET=1080|720|480|native  FPS=30|60  SECONDS_TO_RECORD=1800  WIDTH=1920 (window width in points)
#
# Examples: 30 min at 1080p60 (default), or 4K with PRESET=native WIDTH=3840.
# Run it at low priority (nice -n 10) on a shared machine. Output movies are never deleted.
set -euo pipefail
cd "$(dirname "$0")/.."
root="${1:-$PWD/.build/Endurance}"
mkdir -p "$root"
root=$(cd "$root" && pwd)
preset="${PRESET:-1080}"
fps="${FPS:-60}"
duration="${SECONDS_TO_RECORD:-1800}"
width="${WIDTH:-1920}"
mode="${MODE:-silent}"
case "$mode" in
    silent|system-silent|audio|build) ;;
    *) echo "Choose MODE=silent, system-silent, audio or build." >&2; exit 2 ;;
esac
run=$(mktemp -d "$root/Run-XXXXXX")
log="$run/endurance.log"
printf 'Movies and log will remain in %s\n' "$run"
# Compile the same shared module that Capture imports in the package.
# A clean checkout can run this harness with no prior SwiftPM build.
options=(-O -swift-version 6 -parse-as-library -target "$(uname -m)-apple-macosx15.0" -package-name Shadowstudio)
xcrun swiftc "${options[@]}" -module-name StudioKit -whole-module-optimization \
  -emit-module-path "$run/StudioKit.swiftmodule" -emit-object Sources/StudioKit/*.swift -o "$run/StudioKit.o"
# Capture also uses the app's shutdown policy. Keep its complete target
# together so moving a type between files cannot break this check.
capture=()
while IFS= read -r -d '' file; do capture+=("$file"); done < <(find Sources/SnapShadows -type f -name '*.swift' -print0)
xcrun swiftc "${options[@]}" -whole-module-optimization -I "$run" "$run/StudioKit.o" \
  "${capture[@]}" scripts/RecordingEndurance.swift scripts/AudioSync.swift \
  -o "$run/RecordingEndurance"
[[ "$mode" != build ]] || exit 0
{ uptime; sw_vers -productVersion; } | tee "$log"
export EXPECT_SYSTEM_AUDIO=0
if [[ "$mode" == system-silent ]]; then
    export EXPECT_SYSTEM_AUDIO=1
    "$run/RecordingEndurance" audio "$run" "$fps" "$duration" -1 | tee -a "$log"
    width=$(sed -n 's/^RESULT .* window_width=//p' "$log")
elif [[ "$mode" == audio ]]; then
    "$run/RecordingEndurance" audio "$run" "$fps" "$duration" | tee -a "$log"
else
    "$run/RecordingEndurance" record "$run" "$preset" "$fps" "$duration" "$width" | tee -a "$log"
fi
movie=$(sed -n 's/^RESULT file=\(.*\) pixels=.*/\1/p' "$log")
[[ -f "$movie" ]] || { echo "No movie was published." >&2; exit 1; }
expected=0
if [[ "$mode" == audio ]]; then
    "$run/RecordingEndurance" analyze-audio "$movie" | tee -a "$log"
else
    # Deliberate holds and order-out tests have their own expected gaps.
    expected=$fps
    if [[ -n "${STILL_AT:-}" || -n "${HIDE_AT:-}" ]]; then expected=0; fi
    EXPECTED_MOTION_FPS="$expected" PATTERN_WINDOW_WIDTH="$width" "$run/RecordingEndurance" analyze "$movie" | tee -a "$log"
fi
if command -v ffprobe >/dev/null && command -v ffmpeg >/dev/null; then
    scripts/verify-movies.sh "$movie" | tee -a "$log"
fi
if grep -q '^INTERRUPTION ' "$log"; then
    echo "Capture reported an interruption. Review the retained movie and log." >&2
    exit 1
fi
if [[ "$mode" != audio ]] && ! grep -q 'app_inspector=ok(' "$log"; then
    echo "The recording failed the app's movie checks." >&2
    exit 1
fi
if [[ "$mode" != audio && "$expected" != 0 ]] && ! grep -q '^MOTION passed ' "$log"; then
    echo "Motion check failed. Check the decoded intervals, pattern changes and per-minute rates." >&2
    exit 1
fi
