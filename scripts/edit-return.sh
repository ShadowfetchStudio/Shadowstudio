#!/bin/bash
# Fail when returning to Edit from another room becomes slow. Called by probe.sh, which isolates the app's folders.
set -euo pipefail
app=${1:?Provide the debug app path}
: "${STUDIO_PROBE:?Run this through scripts/probe.sh}"
# Debug build, median of 21 returns. Before the slider fix it was 540 to 610 ms. Since then it has been
# 89 to 139 ms, and up to 166 ms on a busy Mac. 300 ms is about 1.8 times the slowest good run and 1.8 times
# faster than the old fault, so neither a busy Mac nor a repeat of that fault lands on the wrong side.
# STUDIO_RETURN_LIMIT is for a slower machine: GitHub's took 325 and 377 ms for the good version, three times the usual.
limit=${STUDIO_RETURN_LIMIT:-300}
[[ $limit =~ ^[1-9][0-9]*$ ]] || { echo "STUDIO_RETURN_LIMIT must be a number of milliseconds, not '$limit'." >&2; exit 1; }
# When this is stopped, the app must not stay open. The probe removes its settings files next.
trap 'exit 130' INT
trap 'exit 143' HUP TERM
trap '[[ -e "$STUDIO_PROBE/running" ]] || kill $(jobs -rp) 2>/dev/null || true' EXIT

measure() {
    local log="$STUDIO_PROBE/edit-return-$1.log" pid i
    STUDIO_QUIT_STRESS=editloop:21 "$app/Contents/MacOS/Shadowstudio" -ApplePersistenceIgnoreState YES \
        -didOfferEngineSetup YES -didShowWelcome YES >"$log" 2>&1 &
    pid=$!
    for ((i=0; i<60; i++)); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 1
    done
    if kill -0 "$pid" 2>/dev/null; then
        echo "$pid" > "$STUDIO_PROBE/running"
        echo "The Edit timing did not finish. Inspect debug PID $pid and $log." >&2
        exit 1
    fi
    wait "$pid" || { echo "The app failed while timing Edit. See $log." >&2; exit 1; }
    median=$(sed -nE 's/^PROBE editloop median_us=([0-9]+) .*/\1/p' "$log")
    [[ -n "$median" ]] || { echo "No Edit timing was reported. See $log." >&2; exit 1; }
    median=$((median / 1000))
    echo "Return to Edit: median $median ms, limit $limit ms, load $(sysctl -n vm.loadavg | tr -d '{}' | xargs)"
}

measure 1
((median > limit)) || exit 0
echo "Over the limit. Measuring once more."
measure 2
((median > limit)) || exit 0
echo "Returning to Edit is too slow." >&2
exit 1
