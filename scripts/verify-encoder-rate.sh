#!/bin/bash
# Exercise both live encoders in an optimized build with no other test cases in
# the process. A missing, skipped or renamed check must fail the CI run.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${CS_TEST_ROOT:?Choose a disposable test directory}"
mkdir -p "$CS_TEST_ROOT"
log=$(mktemp "$CS_TEST_ROOT/encoder-rate.XXXXXX")
swift test -c release --no-parallel --filter 'PublisherIntegrationTests[./]test(Hardware|Software)GameplayLowMotionBitrateStaysConstant$' "$@" 2>&1 | tee "$log"
for encoder in h264_videotoolbox libx264; do
    grep -Fq "CBR $encoder low-motion" "$log" || { echo "No completed check for $encoder" >&2; exit 1; }
done
