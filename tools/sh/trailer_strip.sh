#!/usr/bin/env bash
# A strip of recorded trailer shots: one frame every half second after REC, five per row.
# Usage: tools/sh/trailer_strip.sh <shot> ...   (reads $TRAILER_DIR, writes <shot>.png there)
set -uo pipefail
DIR="${TRAILER_DIR:-/tmp/trailer}"
for s in "$@"; do
  at=$(awk -v r="$(cat "$DIR/$s.rec")" 'BEGIN { print r / 60 }')
  ffmpeg -v error -y -ss "$at" -i "$DIR/$s.avi" -vf "fps=2,scale=380:-1,tile=5x4" -frames:v 1 "$DIR/$s.png" && echo "$DIR/$s.png"
done
