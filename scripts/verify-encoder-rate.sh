#!/bin/bash
# Exercise both live encoders in an optimized build with no other test cases in
# the process. A missing, skipped or renamed check must fail the CI run.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${CS_TEST_ROOT:?Choose a disposable test directory}"
mkdir -p "$CS_TEST_ROOT"
log=$(mktemp "$CS_TEST_ROOT/encoder-rate.XXXXXX")
swift test -c release --no-parallel \
    --filter 'PublisherIntegrationTests[./]test(Hardware|Software)GameplayLowMotionBitrateStaysConstant$|HardwarePictureSequenceTests[./]testVideoToolboxPreservesNumberedPicturesThroughFlush$' \
    "$@" 2>&1 | tee "$log"
sequence=$(grep -E '^Numbered pictures decoded in order=150 accelerated=(true|false|unknown)$' "$log" || true)
[[ -n "$sequence" && "$sequence" != *$'\n'* ]] || { echo "Expected 150 decoded picture identities in order" >&2; exit 1; }
hardware=$(grep -E '^VideoToolbox hardware_accelerated=(true|false|unknown)$' "$log" || true)
[[ -n "$hardware" && "$hardware" != *$'\n'* ]] || { echo "Expected one VideoToolbox session observation" >&2; exit 1; }
if [[ "${STUDIO_REQUIRE_HARDWARE:-}" == 1 && "$hardware" != *"=true" ]]; then
    echo "Unable to confirm hardware encoding on this Mac" >&2
    exit 1
fi
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    printf '%s\n\n' "$sequence" "$hardware" >> "$GITHUB_STEP_SUMMARY"
fi
for encoder in h264_videotoolbox libx264; do
    observation=$(grep -F "CBR $encoder low-motion" "$log" || true)
    [[ -n "$observation" && "$observation" != *$'\n'* ]] || { echo "Expected one result for $encoder" >&2; exit 1; }
    if [[ "$observation" == *" delivery=underfed" && "${GITHUB_ACTIONS:-}" == true && "${STUDIO_REQUIRE_HARDWARE:-}" != 1 ]]; then
        echo "::warning::$encoder timing unverified. The runner supplied too few frames. Check an optimized build on a physical Mac."
    elif [[ "$observation" != *" delivery=passed" ]]; then
        echo "Frame delivery failed for $encoder" >&2
        exit 1
    fi
    if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
        printf '%s\n\n' "$observation" >> "$GITHUB_STEP_SUMMARY"
    fi
done
