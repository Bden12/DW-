#!/usr/bin/env bash
# Run a tools/*.gd script with the real Vulkan renderer: under xvfb on headless Linux, or in a normal
# Godot window on Windows (Git Bash; real GPU), kept out of sight.
# Usage: tools/sh/render.sh <tool> [args...]   e.g.
#   tools/sh/render.sh model_sheet res://docs/art/sheets cindrel      # model sheets (+ ink toon)
#   tools/sh/render.sh anim_sheet <dir> enemies gristlehop           # filmstrips
#   tools/sh/render.sh screenshot_field guard out.png [ink toon]     # field views
#   tools/sh/render.sh screenshot out.png boss                       # dungeon views
#   RES=1280x720 tools/sh/render.sh screenshot_camp bag out.png   # another window size
#   FIXED_FPS=60 tools/sh/render.sh screenshot_finisher prime_longblade out.png   # each drawn frame is 1/60 s of game time: for short effects
#   tools/sh/render.sh fx_gallery out.png reactions                  # effect filmstrips (docs/PLAN-vfx.md)
# The log goes to $LOG (default $SF_LOGS/render_<tool>.log, this worktree's .logs/); script errors are printed.
# Each run takes about a minute and a lot of memory: run one or two at a time.
# Windows: silent, hidden and never focused (quiet_window.py), because the owner is using the PC. Start any window by hand the same
# way: "$PYTHON" tools/sh/quiet_window.py "$GODOT" --path . --audio-driver Dummy ...
# Windows: relative output paths are relative to the repo root (cd'd to below), like on Linux.
set -uo pipefail
RES="${RES:-1600x900}"   # window size, e.g. RES=1280x720 or RES=1024x768 to check a menu at another size
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
tool=$1; shift
LOG="${LOG:-$SF_LOGS/render_$tool.log}"
if [ "$EVOSHARD_WINDOWS" = 1 ]; then
  TIMEOUT="${TIMEOUT:-600}" "$PYTHON" tools/sh/quiet_window.py "$GODOT" --path . --rendering-driver vulkan --audio-driver Dummy --resolution "$RES" ${FIXED_FPS:+--fixed-fps $FIXED_FPS} \
    --script "res://tools/$tool.gd" -- "$@" > "$LOG" 2>&1
else
  timeout "${TIMEOUT:-600}" xvfb-run -a -s "-screen 0 ${RES}x24" "$GODOT" --path . \
    --rendering-driver vulkan --display-driver x11 --resolution "$RES" ${FIXED_FPS:+--fixed-fps $FIXED_FPS} \
    --script "res://tools/$tool.gd" -- "$@" > "$LOG" 2>&1
fi
rc=$?
grep -aE "SCRIPT ERROR|Parse Error" -A3 "$LOG" | head -12
exit $rc
