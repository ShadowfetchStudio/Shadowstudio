#!/bin/bash
# Run the interface tests inside runners that carry the app's design version.
# macOS picks control sizes from the running program, and Xcode's own runners are newer than the app.
# "import" runs only the tests of Import's page. Needs an existing writable STUDIO_TEST_ROOT on a Mac with little space, like the other tests.
set -euo pipefail
cd "$(dirname "$0")/.."
products="${STUDIO_SWIFT_BUILD:-$PWD/.build}"
swift build --build-tests --scratch-path "$products" -j "${STUDIO_BUILD_JOBS:-5}"
bin=$(swift build --scratch-path "$products" --show-bin-path)
stamp() { vtool -arch arm64 -show-build "$1" | awk '$1 == "sdk" {print $2; exit}'; }
wanted=$(stamp "$bin/Shadowstudio")
[[ "$wanted" == 15.0 ]] || { echo "The app is stamped $wanted. scripts/bundle.py records 15.0." >&2; exit 1; }

platform="$(xcrun --sdk macosx --show-sdk-platform-path)/Developer"
helper=$(find "$(dirname "$(dirname "$(xcrun --find swift)")")/libexec/swift/pm" -name swiftpm-testing-helper)
runners=$(mktemp -d "${TMPDIR:-/tmp}/studio-runners.XXXXXX")
trap 'rm -rf "$runners"' EXIT
for runner in "$helper" "$platform/Library/Xcode/Agents/xctest"; do
    copy="$runners/$(basename "$runner")"
    # The copies stay on this Mac and are removed afterwards. Xcode is not changed.
    lipo "$runner" -thin arm64 -output "$copy" 2>/dev/null || cp "$runner" "$copy"
    vtool -set-build-version macos 15.0 "$wanted" -replace -output "$copy" "$copy" 2>/dev/null
    codesign --force --sign - "$copy" 2>/dev/null
    [[ "$(stamp "$copy")" == "$wanted" ]] || { echo "Could not match $(basename "$runner") to the app." >&2; exit 1; }
done
echo "Interface tests run at design version $wanted, like the app."

export DYLD_FRAMEWORK_PATH="$platform/Library/Frameworks:$platform/Library/PrivateFrameworks"
export DYLD_LIBRARY_PATH="$platform/usr/lib"
failed=0
run() {
    local log="$runners/log"
    "$@" 2>&1 | tee "$log" || failed=1
    # The image comparison and the tests of Import's page skip themselves in a runner that does not match the app.
    if grep -Eq 'Images were not compared|Not tested in this runner' "$log"; then failed=1; fi
    # A renamed suite would otherwise pass without running anything.
    grep -Eq 'Executed [1-9][0-9]* test|Test run with [1-9][0-9]* test' "$log" || { echo "No tests ran: $*" >&2; failed=1; }
}
older=(SnapShadowsTests/InterfaceTests StreamShadowsTests/StudioExperienceTests
       StreamShadowsTests/StudioSnapshotTests StreamShadowsTests/AccessibilityAndSettingsTests)
newer=("VideoShadowsUITests/ImportLayoutTests" "VideoShadowsUITests/RenderingTests"
       "VoiceShadowsTests/(levelMeter|engineStates|generationCaption)" "ClipShadowsTests/StudioTests"
       "ClipShadowsTests/InterfaceTests" "ClipShadowsTests/AdjustmentTests" "ClipShadowsTests/TypingKeyTests")
case "${1:-}" in
    "") ;;
    import) older=() newer=("${newer[@]:0:2}") ;;
    *) echo "Usage: $0 [import]" >&2; exit 1 ;;
esac
for test in ${older[@]+"${older[@]}"}; do
    run "$runners/xctest" -XCTest "${test#*/}" "$bin/${test%/*}.xctest"
done
for test in "${newer[@]}"; do
    bundle="$bin/${test%/*}.xctest/Contents/MacOS/${test%/*}"
    run "$runners/swiftpm-testing-helper" --test-bundle-path "$bundle" "$bundle" \
        --testing-library swift-testing --no-parallel --filter "${test%/*}\\.${test#*/}"
done
exit "$failed"
