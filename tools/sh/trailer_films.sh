#!/usr/bin/env bash
# Records the game's own films clean (tools/trailer_film.gd) as <TRAILER_DIR>/<name>.avi, for tools/trailer_cut.py.
#   TRAILER_DIR=D:/... JOBS=4 tools/sh/trailer_films.sh [name ...]      (default: all of them; SIZE=640x360 for a quick look)
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
DIR="${TRAILER_DIR:-/tmp/trailer}"; mkdir -p "$DIR"
SIZE="${SIZE:-1920x1080}"
# name|kind|id|BOSS|WEAPON|SPEED
FILMS=("f_open|open|duel||" "f_duel|title|duel||" "f_run|title|run||" "f_below|title|below||"
  "f_evo_pyrefang|evo|pyrefang||" "f_evo_magmaul|evo|magmaul||" "f_evo_flarelock|evo|flarelock||" "f_evo_ashveil|evo|ashveil||"
  "f_fin_cindrel|finish|cindrel|Spire Leviathan|" "f_fin_pyrefang|finish|pyrefang|Zenith Sovereign|" "f_fin_magmaul|finish|magmaul|Specimen Zero|"
  "f_fin_flarelock|finish|flarelock|Gloam Matriarch|" "f_fin_ashveil|finish|ashveil|Klaxon|" "f_hook|tool|starhook||" "f_run91|title|run|||0.91" "f_hook91|tool|starhook|||0.91" "f_hook62|tool|starhook|||0.62" "f_lens|tool|sunlens||")
if [ "$EVOSHARD_WINDOWS" = 1 ]; then RUN=("$PYTHON" tools/sh/quiet_window.py); DISP=()
else RUN=(xvfb-run -a -s "-screen 0 ${SIZE}x24"); DISP=(--display-driver x11); fi
film() {
  IFS='|' read -r name kind id boss weapon speed <<< "$1"
  SPEED="${speed:-}" BOSS="$boss" WEAPON="$weapon" timeout 1200 "${RUN[@]}" "$GODOT" --path . --rendering-driver vulkan ${DISP[@]+"${DISP[@]}"} \
    --resolution "$SIZE" --write-movie "$DIR/$name.avi" --fixed-fps "${RATE:-60}" --script res://tools/trailer_film.gd -- "$kind" "$id" > "$DIR/$name.log" 2>&1
  echo 0 > "$DIR/$name.rec"
  echo "film $name done"
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$DIR/$name.log" | head -6
}
for f in "${FILMS[@]}"; do
  [ $# -gt 0 ] && [[ " $* " != *" ${f%%|*} "* ]] && continue
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.5; done
  film "$f" &
done
wait
