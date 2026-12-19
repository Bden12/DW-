#!/usr/bin/env bash
# Records the gameplay trailer: each shot of tools/trailer.gd through Movie Maker (Vulkan under
# xvfb), then cuts them together with title cards, fades and the music bed (tools/trailer_cut.py).
# Usage: tools/sh/trailer.sh [out.mp4] [shot ...]   (shots default to the whole trailer)
# Clips go to $TRAILER_DIR (default /tmp/trailer). About 15 minutes for the whole trailer.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
OUT="${1:-docs/trailer/shardfall_trailer.mp4}"; shift || true
DIR="${TRAILER_DIR:-/tmp/trailer}"; mkdir -p "$DIR"
# shot:seconds, in trailer order
SHOTS=(vista:7 fen:7 lab:7 camp:10 chasm:5 meteor:5 fight:6 parry:5 weapons:9 reward:6 evolve:5 ambush:6 geyser:4 siege:9 robots:8 climb:10 storm:8 crown:7 matriarch:9 zero:14 title:9)
[ $# -gt 0 ] && SHOTS=("$@")
W=1280; H=720
for s in "${SHOTS[@]}"; do
  name=${s%%:*}; secs=${s##*:}
  echo "shot $name ($secs s)"
  timeout 1200 xvfb-run -a -s "-screen 0 ${W}x${H}x24" "$GODOT" --path . --rendering-driver vulkan \
    --display-driver x11 --resolution ${W}x${H} --write-movie "$DIR/$name.avi" --fixed-fps 30 \
    --script res://tools/trailer.gd -- "$name" "$secs" > "$DIR/$name.log" 2>&1
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$DIR/$name.log" | head -8
  grep -a "^REC " "$DIR/$name.log" | tail -1 | awk '{print $2}' > "$DIR/$name.rec"
done
[ -n "${NO_CUT:-}" ] || python3 tools/trailer_cut.py "$DIR" "$OUT"
