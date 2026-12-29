#!/usr/bin/env bash
# sheet.sh <out.png> <clip>...   one row of ten evenly spaced frames per clip, to pick start times from.
set -euo pipefail
out=$1; shift; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; n=0; in=()
for f in "$@"; do
  d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")
  ffmpeg -v error -y -i "$f" -vf "fps=10/$d,scale=200:113,tile=10x1" -frames:v 1 "$T/$n.png"
  in+=(-i "$T/$n.png"); echo "row $((n + 1)): $(basename "$f") ${d} s"; n=$((n + 1))
done
if [ $n -gt 1 ]; then ffmpeg -v error -y "${in[@]}" -filter_complex vstack=inputs=$n "$out"; else cp "$T/0.png" "$out"; fi
