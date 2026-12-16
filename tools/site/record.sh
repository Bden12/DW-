#!/usr/bin/env bash
# Records tools/trailer.gd shots at 1920x1080 for the website (Movie Maker, Vulkan under xvfb) and
# keeps each as $SHOTS/<shot>.mp4 starting on the shot's first frame (the load is cut off).
# Usage: tools/site/record.sh vista:7 camp:10 ...   (shot:seconds; shot names in tools/trailer.gd)
# Slow in a container (software Vulkan): about 50 s per second of footage, plus a minute per load.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
D="${SHOTS:-/tmp/site_shots}"; mkdir -p "$D"
W=1920; H=1080
for s in "$@"; do
  name=${s%%:*}; secs=${s##*:}
  echo "shot $name start $(date +%T)"
  timeout 2400 xvfb-run -a -s "-screen 0 ${W}x${H}x24" "$GODOT" --path . --rendering-driver vulkan \
    --display-driver x11 --resolution ${W}x${H} --write-movie "$D/$name.avi" --fixed-fps 30 \
    --script res://tools/trailer.gd -- "$name" "$secs" > "$D/$name.log" 2>&1
  rec=$(grep -a "^REC " "$D/$name.log" | tail -1 | awk '{print $2}')
  grep -aE "SCRIPT ERROR|Parse Error" -A3 "$D/$name.log" | head -6
  # Keep the game's sound: the trailer cutter mixes it under the music.
  ffmpeg -v error -y -ss "$(python3 -c "print(${rec:-0} / 30)")" -i "$D/$name.avi" -c:v libx264 -crf 14 -preset fast \
    -c:a aac -b:a 192k "$D/$name.mp4" && rm -f "$D/$name.avi"
  echo "shot $name done $(date +%T)"
done
