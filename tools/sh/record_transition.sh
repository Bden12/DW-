#!/usr/bin/env bash
# Records the area-change cover (camp -> field -> camp) with Movie Maker on Vulkan under xvfb.
# Usage: tools/sh/record_transition.sh [out.mp4]   (about 9 s of footage, a few minutes to render)
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
OUT="${1:-/tmp/transition.mp4}"
timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver vulkan \
  --display-driver x11 --resolution 1280x720 --write-movie /tmp/transition.avi --fixed-fps 30 \
  --script res://tools/record_transition.gd > /tmp/record_transition.log 2>&1
grep -aE "SCRIPT ERROR|Parse Error" -A3 /tmp/record_transition.log | head -8
ffmpeg -y -loglevel error -i /tmp/transition.avi -c:v libx264 -pix_fmt yuv420p -crf 23 "$OUT"
