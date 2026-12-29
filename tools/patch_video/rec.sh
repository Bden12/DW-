#!/usr/bin/env bash
# rec.sh <project> name:maxsecs:tool:args...   records tools/<tool>.gd with its sound to <project>/clips/<name>.avi, in a hidden
# window. Args are split by ",,". SIZE (1920x1080) and JOBS (2) can be set. Prints how each run ended and any script error.
# Needs GODOT, PYTHON and ffmpeg on PATH (skill `setup`).
set -uo pipefail
C="$1/clips"; shift
mkdir -p "$C"; C=$(cd "$C" && { pwd -W 2>/dev/null || pwd; })
cd "$(dirname "$0")/../.."; . tools/sh/env.sh
one() {
  local name secs tool args; IFS=: read -r name secs tool args <<<"$1"
  local a=(${args//,,/ })
  TIMEOUT=560 "$PYTHON" tools/sh/quiet_window.py "$GODOT" --path . --rendering-driver vulkan --resolution "${SIZE:-1920x1080}" \
    --write-movie "$C/$name.avi" --quit-after $((secs * 60)) --fixed-fps 60 --script "res://tools/$tool.gd" -- ${a[@]+"${a[@]}"} > "$C/$name.log" 2>&1
  local rc=$?
  echo "$name rc=$rc $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$C/$name.avi") s"
  grep -aE "SCRIPT ERROR|Parse Error|piece missing" -A2 "$C/$name.log" | head -6
}
for s in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-2}" ]; do sleep 1; done
  one "$s" &
done
wait
