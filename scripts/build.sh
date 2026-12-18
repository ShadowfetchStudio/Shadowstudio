#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
base="${STUDIO_BUILD:-$PWD/.build/studio}"
mkdir -p "$base"
base=$(cd "$base" && pwd)
cfg="${CONFIGURATION:-release}"
engine="${ENGINE_DIST:-$base/dist/engine}"
if [[ ! -x "$engine/videoshadows-engine" ]];then
    STUDIO_BUILD="$base" ./scripts/build-engine.sh
fi
swift build --scratch-path "$base/build" -c "$cfg" -j "${STUDIO_BUILD_JOBS:-5}"
bin=$(swift build --scratch-path "$base/build" -c "$cfg" --show-bin-path)
stage=$(mktemp -d "$base/Bundle.XXXXXX")
app="$stage/Shadow Studio.app"
res="$app/Contents/Resources"
mkdir -p "$res" "$app/Contents/MacOS" "$stage/Icon.iconset"
cp Info.plist "$app/Contents/"
if [[ "$cfg" == debug ]]; then
    plutil -insert StudioSyntheticPreview -bool YES "$app/Contents/Info.plist"
    plutil -insert StudioSyntheticVoice -bool YES "$app/Contents/Info.plist"
    plutil -replace CFBundleIdentifier -string studio.shadowfetch.shadowstudio.test "$app/Contents/Info.plist"
fi
cp "$bin/Shadowstudio" "$app/Contents/MacOS/"
cp -R Resources/runtime Licenses "$res/"
cp Resources/*.py Resources/*.md Resources/vendor/* "$res/"
cp Sources/ClipShadows/TitleBackground.mov "$res/"
cp Resources/WirePrivacy.md "$res/PRIVACY.md"
cp LICENSE "$res/LICENSE.txt"
ditto "$engine" "$res/engine"
swift scripts/Icon.swift "$stage/Icon.iconset"
iconutil -c icns "$stage/Icon.iconset" -o "$res/Shadowstudio.icns"
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
echo "$app"
