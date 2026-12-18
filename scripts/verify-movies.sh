#!/bin/bash
# Optional independent check for the short H.264 test movies. Requires recent FFmpeg.
set -euo pipefail
if [[ $# -eq 0 ]]; then
    echo "Usage: scripts/verify-movies.sh path/to/Run-*/*.mov" >&2
    exit 2
fi
for tool in ffmpeg ffprobe; do
    command -v "$tool" >/dev/null || { echo "$tool is required for independent verification." >&2; exit 1; }
done

check_movie_timestamps() {
    local movie="$1" kind="$2" stream="${3:-v:0}"
    ffprobe -v error -select_streams "$stream" -show_entries "$kind" -of csv=p=0 "$movie" |
        awk -F, -v kind="$kind" '
            NF && $1 ~ /^-?[0-9]+$/ {
                if (count > 0 && $1 <= previous) {
                    printf "%s went from %s to %s at sample %d\n", kind, previous, $1, count + 1 > "/dev/stderr"
                    invalid = 1
                }
                previous = $1
                count++
            }
            $1 == "N/A" { invalid = 1 }
            END {
                if (invalid || count < 2) exit 1
                printf "  %s verified for %d samples\n", kind, count
            }'
}

for movie in "$@"; do
    printf '%s\n' "$movie"
    check_movie_timestamps "$movie" packet=dts
    check_movie_timestamps "$movie" frame=best_effort_timestamp
    if [[ "${EXPECT_SYSTEM_AUDIO:-0}" == 1 ]]; then
        # Check real samples all the way through both tracks. A track entry
        # in the container alone cannot establish that sound continued.
        ffprobe -v error -show_entries stream=codec_name,sample_rate,channels,start_time,duration \
            -of compact=p=0 "$movie" | awk -F'|' '
                { print "  " $0
                  for (i=1; i<=NF; ++i) { split($i, pair, "="); field[pair[1]]=pair[2] }
                  if (field["duration"]+0 <= 0 || field["start_time"]=="N/A") invalid=1
                  start=field["start_time"]+0; end=start+field["duration"]
                  if (field["codec_name"]=="h264") { v++; vs=start; ve=end }
                  else if (field["codec_name"]=="aac" && field["sample_rate"]==48000 &&
                           field["channels"]==2) { a++; as_=start; ae=end }
                  else invalid=1
                  split("", field)
                }
                END {
                  if (invalid || a!=1 || v!=1 || (vs-as_)^2>0.01 || (ve-ae)^2>0.0625) exit 1
                }'
        check_movie_timestamps "$movie" packet=dts a:0
        check_movie_timestamps "$movie" frame=best_effort_timestamp a:0
        ffmpeg -nostdin -v error -xerror -i "$movie" -map 0:a:0 -f null -
        printf '  Decoded the full audio stream.\n'
    fi
    # Preserve the variable frame times. A coarse fixed output time base can
    # quantize two distinct input timestamps to the same tick in the null muxer.
    ffmpeg -nostdin -v error -xerror -i "$movie" -map 0:v:0 \
        -fps_mode passthrough -enc_time_base demux -f null -
    printf '  Decoded the full video stream.\n'
done
