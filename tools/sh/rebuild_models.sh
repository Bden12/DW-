#!/usr/bin/env bash
# The creature model loop: Blender build → Godot import → model sheets → triangle counts.
# Usage: tools/sh/rebuild_models.sh <sheet_dir> [id ...]   (no ids = all ten and the coil)
# Then look at <sheet_dir>/<id>.png (front, 3/4, side, back, game camera, silhouette).
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
out=$1; shift
mkdir -p "$out"
"$BPY" tools/blender/build_creatures.py "$@" 2>&1 | grep -E "triangles|Error|Traceback|line [0-9]"
tools/sh/import.sh
ids=()
for i in "$@"; do [ "$i" != spire_leviathan_coil ] && ids+=("$i"); done
if [ $# -eq 0 ] || [ ${#ids[@]} -gt 0 ]; then tools/sh/render.sh model_sheet "$out" "${ids[@]}"; fi
