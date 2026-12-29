#!/usr/bin/env bash
# Records a boss finisher (tools/finish_film.gd, step 586) with its sound, and a contact sheet to judge it by.
# Usage: tools/sh/finish_film.sh <cindrel|pyrefang|magmaul|flarelock|ashveil> out.mp4 [sheet.png]     Needs ffmpeg.
# BOSS="Gloam Matriarch", WEAPON= and COAT= choose against whom and with what.
# SIZE=1280x720 FPS=30 for a quick look; EVERY=0.5 is the sheet's step in seconds, FROM/TO cut it to a stretch.
# A window taller than the desktop is made smaller by Windows: keep SIZE below the screen's.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
form=$1; out=$2; sheet="${3:-}"
SIZE="${SIZE:-1600x900}"; FPS="${FPS:-60}"; avi="$SF_LOGS/finish_$form.avi"; log="$SF_LOGS/finish_$form.log"
RUN=("$PYTHON" tools/sh/quiet_window.py); DISP=()   # Windows: hidden, never focused
[ "$EVOSHARD_WINDOWS" = 1 ] || { RUN=(xvfb-run -a -s "-screen 0 ${SIZE}x24"); DISP=(--display-driver x11); }
timeout "${TIMEOUT:-400}" ${RUN[@]+"${RUN[@]}"} "$GODOT" --path . --rendering-driver vulkan ${DISP[@]+"${DISP[@]}"} --resolution "$SIZE" \
  --write-movie "$avi" --quit-after $((FPS * 40)) --fixed-fps "$FPS" --script res://tools/finish_film.gd -- "$form" > "$log" 2>&1
grep -aE "SCRIPT ERROR|Parse Error|SHADER ERROR|^ERROR" -A4 "$log" | head -40
[ -f "$avi" ] || exit 1
ffmpeg -v error -y -i "$avi" -vf "crop=trunc(iw/2)*2:trunc(ih/2)*2" -c:v libx264 -crf 19 -preset slow -pix_fmt yuv420p -c:a aac -b:a 192k "$out"
[ -z "$sheet" ] || ffmpeg -v error -y -ss "${FROM:-0}" -to "${TO:-99}" -i "$avi" -vf "fps=1/${EVERY:-0.5},scale=480:-1,tile=5x7" -frames:v 1 "$sheet"
rm -f "$avi"
