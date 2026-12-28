#!/usr/bin/env bash
# Records the gameplay trailer: each shot of tools/trailer.gd through Movie Maker (Vulkan under
# xvfb), then cuts them together with title cards, fades and the music bed (tools/trailer_cut.py).
# Usage: tools/sh/trailer.sh [out.mp4] [shot ...]   (shots default to the whole trailer)
# Clips go to $TRAILER_DIR (default /tmp/trailer). About 40 minutes in a container (software Vulkan); on a
# PC with a real GPU set JOBS=3 to record three shots at once.
# SIZE=1920x1080 (default) is the recorded size; the cutter scales its bars and captions to the clips.
# Windows (Git Bash): no xvfb, a normal window opens per shot; set FONT for the cutter if needed.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
OUT="${1:-docs/trailer/evoshard_trailer.mp4}"; shift || true
DIR="${TRAILER_DIR:-/tmp/trailer}"; mkdir -p "$DIR"
# shot:seconds, in trailer order
SHOTS=(rise:5 fight:8 parry:6 weapons:10 evolve:6 portal:6 siege:9 robots:8 climb:9 zero:11 matriarch:9 leviathan:8 sovereign:8 title:9)
[ $# -gt 0 ] && SHOTS=("$@")
SIZE="${SIZE:-1920x1080}"
if [ "$EVOSHARD_WINDOWS" = 1 ]; then
  RUN=("$PYTHON" tools/sh/quiet_window.py); DISP=()   # hidden, never focused
else
  RUN=(xvfb-run -a -s "-screen 0 ${SIZE}x24"); DISP=(--display-driver x11)
fi
record() {
  local name=${1%%:*} secs=${1##*:}
  timeout "${SHOT_TIMEOUT:-1200}" ${RUN[@]+"${RUN[@]}"} "$GODOT" --path . --rendering-driver vulkan ${DISP[@]+"${DISP[@]}"} \
    --resolution "$SIZE" --write-movie "$DIR/$name.avi" --fixed-fps 60 \
    --script res://tools/trailer.gd -- "$name" "$secs" > "$DIR/$name.log" 2>&1
  echo "shot $name ($secs s) done"
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$DIR/$name.log" | head -8
  grep -a "^REC " "$DIR/$name.log" | tail -1 | awk '{print $2}' > "$DIR/$name.rec"
}
for s in "${SHOTS[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.5; done
  record "$s" &
done
wait
[ -n "${NO_CUT:-}" ] || "${PYTHON:-python3}" tools/trailer_cut.py "$DIR" "$OUT"
