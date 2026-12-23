#!/bin/bash
# After swift build -c release --build-tests -Xswiftc -enable-testing on Xcode 27, exercise native
# click and drag routing with two synthetic movies. Never control the desktop.
set -euo pipefail
base=${1:?Provide an existing scratch folder}
root=$(mktemp -d "$(cd "$base" && pwd)/timeline.XXXXXXXX")
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" CFFIXED_USER_HOME="$root/home" TMPDIR="$root/tmp/" CLIPSHADOWS_ROOT="$root/Edit"
mkdir -p "$HOME" "$TMPDIR"
cd "$(dirname "$0")/.."
bin=$(swift build -c release --scratch-path "${STUDIO_WORKFLOW_BUILD:-$PWD/.build}" --show-bin-path)
ditto "$bin/Shadowstudio_ClipShadows.bundle" "$root/Shadowstudio_ClipShadows.bundle"
for color in red blue; do
    ffmpeg -nostdin -v error -f lavfi -i "color=c=$color:s=320x180:r=30:d=10" \
        -c:v libx264 -threads 2 -preset ultrafast "$root/$color.mov"
done
swiftc -parse-as-library -swift-version 6 -target "$(uname -m)-apple-macosx15.0" -I "$bin" \
    scripts/fixtures/VerifyTimeline.swift "$bin/ClipShadows.o" "$bin/StudioKit.o" -o "$root/VerifyTimeline"
"$root/VerifyTimeline" "$root"
