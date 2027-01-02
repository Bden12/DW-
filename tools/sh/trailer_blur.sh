#!/usr/bin/env bash
# Motion blur for the trailer (step 590). A clip recorded at RATE=240 or 480 has 4 or 8 pictures per trailer frame; each
# frame of the result is the mean of about two thirds of them, as a camera's open shutter would see it. Sound is kept.
# QUALITY=1 keeps more (full colour, q 1).
#   RATE=240 tools/sh/trailer_blur.sh <dir of raw clips> <dir for the results> [name ...]
set -euo pipefail
RAW="$1"; OUT="$2"; shift 2
N=$(( ${RATE:-240} / 60 )); OPEN=$(( (N * 2 + 2) / 3 ))
mkdir -p "$OUT"
if [ -n "${QUALITY:-}" ]; then Q=1 PIX=yuvj444p; else Q=2 PIX=yuvj420p; fi
[ $# -gt 0 ] || set -- $(cd "$RAW" && ls *.avi | sed 's/\.avi$//')
for c in "$@"; do
  ffmpeg -v error -y -i "$RAW/$c.avi" -vf "tmix=frames=$OPEN,select='eq(mod(n\,$N)\,$((OPEN - 1)))',setpts=N/60/TB" -r 60 \
    -c:v mjpeg -q:v "$Q" -pix_fmt "$PIX" -c:a copy "$OUT/$c.avi"
  cp "$RAW/$c.rec" "$OUT/$c.rec"
  echo "blurred $c"
done
