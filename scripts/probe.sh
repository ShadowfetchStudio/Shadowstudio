#!/bin/bash
# Exercise an isolated debug bundle with synthetic data. Never target an installed production app.
set -euo pipefail
app=${1:?Provide the debug app path}
base=${2:?Provide a writable scratch directory}
timeout=${STUDIO_PROBE_TIMEOUT:-180}
[[ $timeout =~ ^[1-9][0-9]*$ ]] || { echo "STUDIO_PROBE_TIMEOUT must be a number of seconds, not '$timeout'." >&2; exit 1; }
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == studio.shadowfetch.shadowstudio.test ]]
if [[ "$(plutil -extract StudioSyntheticPreview raw "$app/Contents/Info.plist")" != true ||
      "$(plutil -extract StudioSyntheticVoice raw "$app/Contents/Info.plist")" != true ]]; then
    echo "Rebuild the debug app for synthetic Stream and Voice inputs." >&2
    exit 1
fi
cmp "$(dirname "$0")/../Sources/ClipShadows/TitleBackground.mov" "$app/Contents/Resources/TitleBackground.mov"
mkdir -p "$base"
export STUDIO_PROBE=$(mktemp -d "$(cd "$base" && pwd)/probe.XXXXXX")
echo "Evidence in $STUDIO_PROBE"
if [[ -n "${STUDIO_PREFERENCES_ROOT:-}" ]]; then
    export STUDIO_PREFERENCES_ROOT="$STUDIO_PROBE/preferences"
    mkdir -m 700 "$STUDIO_PREFERENCES_ROOT"
fi
export HOME="$STUDIO_PROBE/home" CFFIXED_USER_HOME="$STUDIO_PROBE/home" TMPDIR="$STUDIO_PROBE/tmp/"
export CLIPSHADOWS_ROOT="$STUDIO_PROBE/edit" WIRESHADOWS_HOME="$STUDIO_PROBE/wire"
export VIDEOSHADOWS_HOME="$STUDIO_PROBE/imports" VOICESHADOWS_SUPPORT="$STUDIO_PROBE/voice"
unset VOICESHADOWS_ROOT VOICESHADOWS_RUNTIME VIDEOSHADOWS_ENGINE VIDEOSHADOWS_ENGINE_PYTHON
[[ -x "$app/Contents/Resources/engine/videoshadows-engine" ]]
# Exercise the packaged library. A directory in place of the index must be refused.
obstruction="$VOICESHADOWS_SUPPORT/VoiceData/library.json"
mkdir -p "$obstruction"
mkdir -p "$HOME" "$TMPDIR"
ffmpeg -v error -f lavfi -i testsrc2=size=1280x720:rate=24 -t 6 -threads 3 -pix_fmt yuv420p "$STUDIO_PROBE/test.mp4"
ffmpeg -v error -f lavfi -i sine=frequency=420:duration=5.5 -ar 48000 "$STUDIO_PROBE/sound.wav"
log="$STUDIO_PROBE/log"
# Two rooms leave settings files in the account's own Preferences folder, outside the private home.
# Remove them however this run ends, but only after the app has quit.
finish() {
    local status=$? expected=0 child clean=(python3 -B "$(dirname "$0")/leftovers.py" "$WIRESHADOWS_HOME" "$log")
    trap - EXIT
    if [[ -e "$STUDIO_PROBE/running" ]]; then
        if [[ -n "${STUDIO_PREFERENCES_ROOT:-}" ]]; then
            echo "Test app still open. Its settings stay in $STUDIO_PREFERENCES_ROOT." >&2
            exit 1
        fi
        echo "The test app is still open. After it has quit, remove its settings files with:" >&2
        printf '%q ' "${clean[@]}" >&2
        echo >&2
        exit "$status"
    fi
    for child in $(jobs -rp); do  # Only when this script was stopped.
        kill "$child"
        wait "$child" || true
    done
    ((status)) || expected=2
    if [[ -n "${STUDIO_PREFERENCES_ROOT:-}" ]]; then
        if ((expected)); then
            # The test build must actually use each private domain, even with the right flags.
            for name in ai.shadowfetch.wireshadows.test studio.preview; do
                if ! find "$STUDIO_PREFERENCES_ROOT" -maxdepth 1 -type f -name "$name.*.plist" | grep -q .; then
                    echo "Missing private settings for $name" >&2
                    status=1
                fi
            done
        fi
    else
        "${clean[@]}" --expect "$expected" || status=1
    fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM
"$app/Contents/MacOS/Shadowstudio" -ApplePersistenceIgnoreState YES -didOfferEngineSetup YES -didShowWelcome YES >"$log" 2>&1 &
pid=$!
echo "$pid" > "$STUDIO_PROBE/pid"
for ((i=0; i<timeout; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    if [[ -d "$obstruction" ]] && grep -Fq 'PROBE Voice blocked' "$log"; then
        rmdir "$obstruction"
    fi
    ps -p "$pid" -o pid,rss,%cpu,etime >> "$STUDIO_PROBE/usage" || true
    sleep 1
done
if kill -0 "$pid" 2>/dev/null; then
    echo "$pid" > "$STUDIO_PROBE/running"
    echo "Probe timed out after ${timeout}s. Inspect debug PID $pid and $log." >&2
    exit 1
fi
wait "$pid"
grep PROBE "$log"
grep -Fq 'PROBE started without saved settings' "$log"
[[ $(grep -Fc 'PROBE settings studio.preview.' "$log") == 1 ]]
[[ $(grep -Fc 'missing=[] unnamed buttons=0' "$log") == 2 ]]
[[ $(grep -Fc 'PROBE AX playhead ' "$log") == 4 ]]
grep -Fq 'PROBE timecode shortcut verified' "$log"
for track in Caption Video Voice; do
    grep -Fq "PROBE AX timeline selected $track, " "$log"
done
grep -Fq 'PROBE AX entered 00:00:00:30 help=Seconds or' "$log"
grep -Fq 'PROBE AX entered 00:00:00:15 help=Enter a time between' "$log"
[[ $(grep -Fc 'PROBE AX pressed Go' "$log") == 2 ]]
grep -Fq 'PROBE bundled Import engine running' "$log"
grep -Fq 'PROBE AX pressed Hide Inspector' "$log"
grep -Fq 'PROBE AX pressed Try Again' "$log"
grep -Fq 'PROBE verified synthetic Voice input' "$log"
grep -Fq 'PROBE Voice recovered' "$log"
grep -Fq 'PROBE inspector independent' "$log"
grep -Fq 'PROBE AX cycled Import inspector' "$log"
grep -Fq 'PROBE AX pressed Get Started' "$log"
grep -Fq 'PROBE Import welcome dismissed inline' "$log"
grep -Fq 'PROBE Import entry focused' "$log"
[[ $(grep -Ec 'PROBE (AX|menu) pressed Inspector' "$log") == 3 ]]
grep -Fq 'PROBE AX pressed Add Marker' "$log"
grep -Fq 'PROBE AX pressed Show Inspector' "$log"
grep -Fq "PROBE Import's columns stay inside the window" "$log"
grep -Fq 'AX restored Edit toolbar' "$log"
grep -Fq 'AX pressed recent capture, transferred and reopened' "$log"
grep -Fq 'saved capture transferred and project reopened' "$log"
[[ $(grep -Fc 'PROBE Help verified ' "$log") == 6 ]]
grep -Fq 'PROBE verified muted synthetic Stream slate' "$log"
[[ $(grep -Fc 'PROBE appearance ' "$log") == 8 ]]
[[ $(grep -Fc 'PROBE AX room ' "$log") == 6 ]]
[[ $(grep -Fc 'PROBE shortcut ' "$log") == 6 ]]
for name in Voice-light Import-dark Wire-light Stream-light Capture-light; do
    test -s "$STUDIO_PROBE/$name-compact.png"
done
grep -Fq 'PROBE finished' "$log"
for room in Capture Import Wire Voice Edit Stream; do
    grep -Fq "PROBE compact AX room $room " "$log"
done
if grep -Eq '^PROBE .*FAILED' "$log"; then exit 1; fi
"$(dirname "$0")/edit-return.sh" "$app"
