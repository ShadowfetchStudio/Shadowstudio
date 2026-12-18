#!/bin/bash
# usage: series.sh "tag bundle-name mode [K=V ...]" ...   (bundle-name: exp|b10|wt|...)
# R: disposable scratch folder holding env, build/<tree>, runs, logs and tools/ (copies of these files).
: "${R:?Set R to a disposable scratch folder}"
source "$R/env"
cd "$R"
for spec in "$@"; do
  set -- $spec
  tag=$1; tree=$2; mode=$3; shift 3
  bundle="$R/build/$tree/out/Products/Debug/StreamShadowsTests.xctest"
  avail=$(df -g / | awk 'NR==2{print $4}'); swapfree=$(sysctl -n vm.swapusage | sed -E 's/.*free = ([0-9.]+)M.*/\1/')
  echo "$tag pre-check disk ${avail}G swapfree ${swapfree}M"
  if (( avail < 4 )) || (( ${swapfree%.*} < 300 )); then echo "STOP resource limit"; exit 2; fi
  lockf -k "${STUDIO_LOCK:-$R/../locks/heavy.lock}" python3 -B tools/load.py "$tag" "$bundle" "$mode" "$@" > "logs/load-$tag.log" 2>&1
  echo "$tag rc=$?"
  grep -h "BOARD completed" runs/$tag/load*.log 2>/dev/null
  python3 -B tools/analyze.py "$tag" || continue
  rm -f runs/$tag/board*.mov
  find "runs/$tag" \( -name '*.mkv' -o -name '*.flv' -o -name '*.mov' \) -size +1M -delete
done
