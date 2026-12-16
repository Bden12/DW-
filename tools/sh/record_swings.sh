#!/usr/bin/env bash
# Records weapons swinging in the field with Movie Maker (Vulkan, xvfb): tools/record_swings.gd.
# Usage: [GRADE=6] tools/sh/record_swings.sh [out.mp4] [family ...]   (4 s per family)
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
OUT="${1:-/tmp/swings.mp4}"; shift || true
AVI="${TMPDIR:-/tmp}/swings.avi"
timeout 1200 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver vulkan \
  --display-driver x11 --resolution 1280x720 --write-movie "$AVI" --fixed-fps 30 \
  --script res://tools/record_swings.gd -- "$@" > "${TMPDIR:-/tmp}/record_swings.log" 2>&1
grep -aE "SCRIPT ERROR|Parse Error" -A3 "${TMPDIR:-/tmp}/record_swings.log" | head -8
ffmpeg -y -loglevel error -i "$AVI" -c:v libx264 -pix_fmt yuv420p -crf 22 "$OUT"
