#!/usr/bin/env bash
# Run a tools/*.gd script with the real Vulkan renderer under xvfb (headless Linux).
# Usage: tools/sh/render.sh <tool> [args...]   e.g.
#   tools/sh/render.sh model_sheet res://docs/art/sheets cindrel      # model sheets (+ ink toon)
#   tools/sh/render.sh anim_sheet <dir> enemies gristlehop           # filmstrips
#   tools/sh/render.sh screenshot_field guard out.png [ink toon]     # field views
#   tools/sh/render.sh screenshot out.png boss                       # dungeon views
# The log goes to $LOG (default /tmp/render_<tool>.log); script errors are printed.
# Each run takes about a minute and a lot of memory: run one or two at a time.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
tool=$1; shift
LOG="${LOG:-/tmp/render_$tool.log}"
timeout "${TIMEOUT:-600}" xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . \
  --rendering-driver vulkan --display-driver x11 --resolution 1600x900 \
  --script "res://tools/$tool.gd" -- "$@" > "$LOG" 2>&1
rc=$?
grep -aE "SCRIPT ERROR|Parse Error" -A3 "$LOG" | head -12
exit $rc
