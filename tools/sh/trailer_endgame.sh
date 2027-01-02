#!/usr/bin/env bash
# Records the endgame showcase's shots (tools/trailer_endgame.gd) as <TRAILER_DIR>/<name>.avi + .rec + .log, for tools/endgame_cut.py.
#   TRAILER_DIR=... JOBS=2 tools/sh/trailer_endgame.sh name:seconds[:from] ...    (the list: endgame_cut.py --shots; nothing is drawn before `from`)
#   STRIP=1 SIZE=640x360 JOBS=3 tools/sh/trailer_endgame.sh name:seconds ...    contact sheets only (<name>.jpg, two pictures a second)
# RATE=240: four pictures a frame, for tools/sh/trailer_blur.sh to blend into motion blur.
# SHOT_TIMEOUT: seconds a shot may take before it is stopped (3600; a strip 90).
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
DIR="${TRAILER_DIR:-/tmp/trailer}"; mkdir -p "$DIR"
SIZE="${SIZE:-1920x1080}"
if [ "$EVOSHARD_WINDOWS" = 1 ]; then RUN=("$PYTHON" tools/sh/quiet_window.py); DISP=()
else RUN=(xvfb-run -a -s "-screen 0 ${SIZE}x24"); DISP=(--display-driver x11); fi
one() {
  local name secs from strip="" limit="${SHOT_TIMEOUT:-3600}"
  IFS=: read -r name secs from <<< "$1"
  local out=(--write-movie "$DIR/$name.avi")
  if [ -n "${STRIP:-}" ]; then
    strip=$(mktemp -d "$DIR/strip_${name}_XXXX"); out=(--audio-driver Dummy); limit="${SHOT_TIMEOUT:-90}"
  fi
  STRIP_DIR="$strip" FROM="${from:-0}" timeout "$limit" "${RUN[@]}" "$GODOT" --path . --rendering-driver vulkan ${DISP[@]+"${DISP[@]}"} --resolution "$SIZE" \
    "${out[@]}" --fixed-fps "${RATE:-60}" --script res://tools/trailer_endgame.gd -- "$name" "$secs" > "$DIR/$name.log" 2>&1
  grep -a "^REC " "$DIR/$name.log" | tail -1 | awk '{print $2}' > "$DIR/$name.rec"
  echo "$name done: rec $(cat "$DIR/$name.rec")"
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$DIR/$name.log" | head -8
  if [ -n "$strip" ]; then
    local n; n=$(find "$strip" -name '*.jpg' | wc -l)
    [ "$n" -gt 0 ] && ffmpeg -v error -y -i "$strip/%02d.jpg" -vf "scale=400:-1,tile=4x$(( (n + 3) / 4 ))" -frames:v 1 "$DIR/$name.jpg"
  fi
}
for s in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.3; done
  one "$s" &
done
wait
