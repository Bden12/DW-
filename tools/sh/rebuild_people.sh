#!/usr/bin/env bash
# The people loop (step 301): build in Blender (several at once) → Godot import → sheets.
# Usage: tools/sh/rebuild_people.sh <sheet_dir> [id ...]   (no ids = everyone)
# Then look at <sheet_dir>/<id>.png. NOIMPORT=1 stops after the build.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
if [ -z "${BLENDER:-}" ]; then
  for c in "$(command -v blender 2>/dev/null)" ../blender/blender-*/blender.exe; do
    [ -n "$c" ] && [ -f "$c" ] && BLENDER="$c" && break
  done
fi
out=$1; shift
ids=("$@")
if [ ${#ids[@]} -eq 0 ]; then
  ids=(scout scout_wren scout_imre traveler keeper_disk keeper_chip keeper_armory keeper_arms keeper_forge keeper_shrine keeper_modes keeper_shard keeper_curio marrow pell)
fi
mkdir -p "$out"
build() {   # one Blender per person, JOBS at a time
  if [ -n "${BLENDER:-}" ]; then "$BLENDER" --background --factory-startup --python tools/blender/build_people.py -- "$1"
  else "$BPY" tools/blender/build_people.py -- "$1"; fi 2>&1 | grep -E "triangles|Error|line [0-9]"
}
for id in "${ids[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-6}" ]; do sleep 0.3; done
  build "$id" &
done
wait
[ -n "${NOIMPORT:-}" ] && exit 0
tools/sh/import.sh
tools/sh/render.sh model_sheet "$out" "${ids[@]}"
