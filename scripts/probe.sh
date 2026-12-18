#!/bin/bash
# Exercise an isolated debug bundle with synthetic data. Never target an installed production app.
set -euo pipefail
app=${1:?Provide the debug app path}
base=${2:?Provide a writable scratch directory}
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == studio.shadowfetch.shadowstudio.test ]]
if [[ "$(plutil -extract StudioSyntheticPreview raw "$app/Contents/Info.plist")" != true ]]; then
    echo "Rebuild the debug app for a synthetic Stream preview." >&2
    exit 1
fi
cmp "$(dirname "$0")/../Sources/ClipShadows/TitleBackground.mov" "$app/Contents/Resources/TitleBackground.mov"
mkdir -p "$base"
export STUDIO_PROBE=$(mktemp -d "$(cd "$base" && pwd)/probe.XXXXXX")
echo "Evidence in $STUDIO_PROBE"
export HOME="$STUDIO_PROBE/home" CFFIXED_USER_HOME="$STUDIO_PROBE/home" TMPDIR="$STUDIO_PROBE/tmp/"
export CLIPSHADOWS_ROOT="$STUDIO_PROBE/edit" WIRESHADOWS_HOME="$STUDIO_PROBE/wire"
export VIDEOSHADOWS_HOME="$STUDIO_PROBE/imports" VOICESHADOWS_ROOT="$STUDIO_PROBE/voice"
mkdir -p "$HOME" "$TMPDIR"
ffmpeg -v error -f lavfi -i testsrc2=size=1280x720:rate=24 -t 6 -threads 3 -pix_fmt yuv420p "$STUDIO_PROBE/test.mp4"
ffmpeg -v error -f lavfi -i sine=frequency=420:duration=5.5 -ar 48000 "$STUDIO_PROBE/sound.wav"
log="$STUDIO_PROBE/log"
"$app/Contents/MacOS/Shadowstudio" -didOfferEngineSetup YES -didShowWelcome YES >"$log" 2>&1 &
pid=$!
echo "$pid" > "$STUDIO_PROBE/pid"
for ((i=0; i<90; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    ps -p "$pid" -o pid,rss,%cpu,etime >> "$STUDIO_PROBE/usage" || true
    sleep 1
done
if kill -0 "$pid" 2>/dev/null; then
    echo "Probe timed out. Inspect debug PID $pid and $log." >&2
    exit 1
fi
wait "$pid"
grep PROBE "$log"
[[ $(grep -Fc 'missing=[] unnamed buttons=0' "$log") == 2 ]]
grep -Fq 'PROBE AX pressed Hide Inspector' "$log"
grep -Fq 'PROBE inspector independent' "$log"
grep -Fq 'PROBE AX cycled Import inspector' "$log"
[[ $(grep -Fc 'PROBE AX pressed Inspector' "$log") == 3 ]]
grep -Fq 'PROBE AX pressed Show Inspector' "$log"
grep -Fq 'AX restored Edit toolbar' "$log"
grep -Fq 'AX pressed recent capture, transferred and reopened' "$log"
grep -Fq 'saved capture transferred and project reopened' "$log"
[[ $(grep -Fc 'PROBE Help verified ' "$log") == 6 ]]
grep -Fq 'PROBE verified muted synthetic Stream slate' "$log"
grep -Fq 'PROBE finished' "$log"
if grep -Fq 'PROBE FAILED' "$log"; then exit 1; fi
