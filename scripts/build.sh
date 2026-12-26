#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
base="${STUDIO_BUILD:-$PWD/.build/studio}"
mkdir -p "$base"
base=$(cd "$base" && pwd)
cfg="${CONFIGURATION:-release}"
engine="${ENGINE_DIST:-$base/dist/engine}"
# Never package an engine from earlier source.
if ! python3 -B scripts/bundle.py engine "$engine"; then
    if [[ -n "${ENGINE_DIST:-}" ]]; then
        echo "Build the engine again, or unset ENGINE_DIST so this script builds it." >&2
        exit 1
    fi
    echo "Building the Import engine." >&2
    STUDIO_BUILD="$base" ./scripts/build-engine.sh >&2
    python3 -B scripts/bundle.py engine "$engine"
fi
products="${STUDIO_SWIFT_BUILD:-$base/build}"
swift build --scratch-path "$products" -c "$cfg" -j "${STUDIO_BUILD_JOBS:-5}"
bin=$(swift build --scratch-path "$products" -c "$cfg" --show-bin-path)
stage=$(mktemp -d "$base/Bundle.XXXXXX")
app="$stage/Shadow Studio.app"
res="$app/Contents/Resources"
mkdir -p "$res" "$app/Contents/MacOS" "$stage/Icon.iconset"
cp Info.plist "$app/Contents/"
if [[ "$cfg" == debug ]]; then
    plutil -insert StudioSyntheticPreview -bool YES "$app/Contents/Info.plist"
    plutil -insert StudioSyntheticVoice -bool YES "$app/Contents/Info.plist"
    plutil -replace CFBundleIdentifier -string studio.shadowfetch.shadowstudio.test "$app/Contents/Info.plist"
    # Finder must never open someone's project in a test copy.
    for ((i = 0; i < $(plutil -extract CFBundleDocumentTypes raw "$app/Contents/Info.plist"); i++)); do
        plutil -replace "CFBundleDocumentTypes.$i.LSHandlerRank" -string None "$app/Contents/Info.plist"
    done
fi
cp "$bin/Shadowstudio" "$app/Contents/MacOS/"
# The debug map lists object files by their full path on this Mac. Function names stay for crash reports.
strip -S "$app/Contents/MacOS/Shadowstudio" 2>/dev/null
python3 -B scripts/runtime_paths.py --remove "$app/Contents/MacOS/Shadowstudio"
cp -R Resources/runtime Licenses "$res/"
cp Resources/*.py Resources/*.md Resources/vendor/* "$res/"
cp Sources/ClipShadows/TitleBackground.mov "$res/"
cp LICENSE "$res/LICENSE.txt"
ditto "$engine" "$res/engine"
# Catch an interrupted copy before signing changes any of the collected binaries.
python3 -B scripts/bundle.py engine "$res/engine"
swift scripts/Icon.swift "$stage/Icon.iconset"
iconutil -c icns "$stage/Icon.iconset" -o "$res/Shadowstudio.icns"
# A local signature uses the release entitlements. scripts/bundle.py explains the differences and checks both.
python3 -B scripts/bundle.py sign "$app"
python3 -B scripts/bundle.py check "$app" >&2
if [[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == studio.shadowfetch.shadowstudio ]]; then
    echo "Do not open this app on a Mac you work on. It has the installed app's identity and uses this account's" \
         "real Shadow Studio settings, saved keys and libraries. For a copy to try, set CONFIGURATION=debug." >&2
fi
# Other tools read the path from the last line of the output. Print nothing else there.
echo "$app"
