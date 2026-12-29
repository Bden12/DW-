#!/usr/bin/env bash
# Records the combat trailer's fights (tools/trailer_combat.gd) as <TRAILER_DIR>/<name>.avi, for tools/combat_cut.py.
#   TRAILER_DIR=D:/... RATE=240 JOBS=3 tools/sh/trailer_combat.sh name[@seed]:seconds ...      (SIZE=960x540 for a quick look)
# Each clip's .log says what happened and when ("EV seconds what"); <name>.rec is the frame its time 0 is on.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
DIR="${TRAILER_DIR:-/tmp/trailer}"; mkdir -p "$DIR"
SIZE="${SIZE:-1920x1080}"
if [ "$EVOSHARD_WINDOWS" = 1 ]; then RUN=("$PYTHON" tools/sh/quiet_window.py); DISP=()
else RUN=(xvfb-run -a -s "-screen 0 ${SIZE}x24"); DISP=(--display-driver x11); fi
fight() {
  local id=${1%%:*} secs=${1##*:} name take
  name=${id%%@*}; take=1; [[ "$id" == *@* ]] && take=${id##*@}
  SEED="$take" timeout 1800 "${RUN[@]}" "$GODOT" --path . --rendering-driver vulkan ${DISP[@]+"${DISP[@]}"} --resolution "$SIZE" \
    --write-movie "$DIR/$id.avi" --fixed-fps "${RATE:-60}" --script res://tools/trailer_combat.gd -- "$name" "$secs" > "$DIR/$id.log" 2>&1
  grep -a "^REC " "$DIR/$id.log" | tail -1 | awk '{print $2}' > "$DIR/$id.rec"
  echo "$id: $(grep -a '^EV ' "$DIR/$id.log" | grep -v pace | awk '{c[$3]++} END{for(k in c) printf "%s %d  ", k, c[k]}')"
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$DIR/$id.log" | head -8
}
for s in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.5; done
  fight "$s" &
done
wait
