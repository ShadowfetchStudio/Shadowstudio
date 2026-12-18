#!/bin/bash
# Exercise the real AppKit termination loop without a window or a device.
set -euo pipefail
base=${1:?Pass an existing disposable directory}
dir=$(mktemp -d "$(cd "$base" && pwd)/quit-check.XXXXXXXX")
trap 'rm -rf -- "$dir"' EXIT
cd "$(dirname "$0")/.."
export HOME="$dir/home" CFFIXED_USER_HOME="$dir/home" TMPDIR="$dir/tmp/"
mkdir -p "$HOME" "$TMPDIR"
swiftc -parse-as-library -swift-version 6 -j 1 scripts/fixtures/VerifyQuit.swift \
    Sources/Shadowstudio/QuitRequest.swift -o "$dir/StudioQuit.test"
for pair in task:user timer:user dispatch:user task:failed timer:system timer:systemFailure timer:late dispatch:late; do
    echo "Checking $pair"
    "$dir/StudioQuit.test" "${pair%:*}" "${pair#*:}"
done
