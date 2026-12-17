#!/usr/bin/env bash
# Run a tools/*.gd script with the real Vulkan renderer: under xvfb on headless Linux, or in a normal
# Godot window on Windows (Git Bash; real GPU, a window flashes up and closes when the tool is done).
# Usage: tools/sh/render.sh <tool> [args...]   e.g.
#   tools/sh/render.sh model_sheet res://docs/art/sheets cindrel      # model sheets (+ ink toon)
#   tools/sh/render.sh anim_sheet <dir> enemies gristlehop           # filmstrips
#   tools/sh/render.sh screenshot_field guard out.png [ink toon]     # field views
#   tools/sh/render.sh screenshot out.png boss                       # dungeon views
#   tools/sh/render.sh fx_gallery out.png reactions                  # effect filmstrips (docs/PLAN-vfx.md)
# The log goes to $LOG (default ${TMPDIR:-/tmp}/render_<tool>.log); script errors are printed.
# Each run takes about a minute and a lot of memory: run one or two at a time.
# Windows: relative output paths are relative to the repo root (cd'd to below), like on Linux.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
tool=$1; shift
LOG="${LOG:-${TMPDIR:-/tmp}/render_$tool.log}"
if [ "$SHARDFALL_WINDOWS" = 1 ]; then
  timeout "${TIMEOUT:-600}" "$GODOT" --path . --rendering-driver vulkan --resolution 1600x900 \
    --script "res://tools/$tool.gd" -- "$@" > "$LOG" 2>&1
else
  timeout "${TIMEOUT:-600}" xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . \
    --rendering-driver vulkan --display-driver x11 --resolution 1600x900 \
    --script "res://tools/$tool.gd" -- "$@" > "$LOG" 2>&1
fi
rc=$?
grep -aE "SCRIPT ERROR|Parse Error" -A3 "$LOG" | head -12
exit $rc
