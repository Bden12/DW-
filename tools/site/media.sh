#!/usr/bin/env bash
# Builds the website's media (site/media/) from raw 1920x1080 shots of tools/trailer.gd.
# 1. Record: tools/site/record.sh <shot:seconds ...>  (Movie Maker, Vulkan; about 50 s of render per
#    second of footage in a container), giving $SHOTS/<shot>.mp4 trimmed to the shot's first frame.
# 2. Build:  tools/site/media.sh  → stills (1920 and 960 wide), the hero loop and its poster,
#    feature clips, the share image, the screenshot zip, and a fresh trailer cut with music.
# Shots missing from $SHOTS are skipped. Change the picked moments in STILLS / CLIPS / HERO below.
set -uo pipefail
cd "$(dirname "$0")/../.."
SHOTS="${SHOTS:-/tmp/site_shots}"
. tools/sh/env.sh   # $PYTHON, a Python that runs on Windows too
OUT=site/media
mkdir -p "$OUT"
ff() { ffmpeg -v error -y "$@"; }
have() { [ -f "$SHOTS/$1.mp4" ]; }

# Stills: id:seconds into the shot.
STILLS=(vista:5 camp:7.5 gate:1.5 chasm:1.2 fight:5.4 reward:1.2 ambush:1.5 shock:3.0 storm:2.5 crown:9.6 evolve:1.6 weapons:1.2 parry:2.5 geyser:2)
for s in "${STILLS[@]}"; do
  id=${s%%:*}; t=${s##*:}; have "$id" || continue
  ff -ss "$t" -i "$SHOTS/$id.mp4" -frames:v 1 -q:v 3 "$OUT/$id.jpg"
  ff -i "$OUT/$id.jpg" -vf scale=960:-2 -q:v 4 "$OUT/$id-960.jpg"
done

# Feature clips: id:start:length, 960 wide, no sound.
CLIPS=(weapons:0:3.2 ambush:0.5:6 storm:0.5:9 fight:0.5:7)
for c in "${CLIPS[@]}"; do
  IFS=: read -r id st len <<< "$c"; have "$id" || continue
  ff -ss "$st" -t "$len" -i "$SHOTS/$id.mp4" -an -vf "scale=960:-2,fps=30" -c:v libx264 -crf 27 -preset slow \
    -pix_fmt yuv420p -movflags +faststart "$OUT/$id.mp4"
done

# Hero loop: short pieces crossfaded into one muted loop, 1600 wide; the poster is its first frame.
HERO=(vista:1:4 chasm:0:4 camp:3:4 gate:0.5:4 storm:5:4)   # calm, little red: it sits behind the logo
args=(); n=0; for h in "${HERO[@]}"; do IFS=: read -r id st len <<< "$h"; have "$id" || continue
  args+=(-ss "$st" -t "$len" -i "$SHOTS/$id.mp4"); n=$((n + 1)); done
if [ "$n" -gt 0 ]; then
  X=0.6; f=""; prev="[0:v]"; off=0
  for ((i = 0; i < n; i++)); do f+="[$i:v]scale=1600:-2,fps=30,format=yuv420p,setpts=PTS-STARTPTS[v$i];"; done
  prev="[v0]"
  for ((i = 1; i < n; i++)); do
    off=$("$PYTHON" -c "print(4*$i - $X*$i)")
    f+="${prev}[v$i]xfade=transition=fade:duration=$X:offset=$off[x$i];"; prev="[x$i]"
  done
  ff "${args[@]}" -filter_complex "${f%;}" -map "$prev" -an -c:v libx264 -crf 30 -preset slow -pix_fmt yuv420p \
    -movflags +faststart "$OUT/hero.mp4" 2>/dev/null || \
  ff "${args[@]:0:6}" -an -vf "scale=1600:-2" -c:v libx264 -crf 28 -preset slow -movflags +faststart "$OUT/hero.mp4"
  ff -i "$OUT/hero.mp4" -frames:v 1 -q:v 4 "$OUT/hero.jpg"
fi

# Share image: 1200x630 still with the logo.
if [ -f "$OUT/vista.jpg" ] && [ -f "$OUT/shardfall-logo.png" ]; then
  ff -i "$OUT/vista.jpg" -i "$OUT/shardfall-logo.png" -filter_complex \
    "[0]scale=1200:-2,crop=1200:630,eq=brightness=-0.06[b];[1]scale=760:-2[l];[b][l]overlay=(W-w)/2:(H-h)/2-20" \
    -frames:v 1 -q:v 3 "$OUT/og.jpg"
fi

# Screenshot zip for the press kit (the 1920 stills).
(cd "$OUT" && rm -f shardfall-screenshots.zip && ls *.jpg | grep -vE -- '-960|^og|^hero|^trailer' | \
  xargs zip -q -0 shardfall-screenshots.zip)

# Trailer: the trailer cutter over the fresh shots (it reads <shot>.avi + <shot>.rec; ffmpeg reads
# the mp4 inside whatever the name). Its poster is the storm still.
if [ -z "${NO_TRAILER:-}" ]; then
  T=$(mktemp -d)
  for f in "$SHOTS"/*.mp4; do b=$(basename "$f" .mp4); echo 0 > "$T/$b.rec"
    if ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$f" | grep -q .; then
      ln -s "$f" "$T/$b.avi"
    else   # a shot recorded without sound gets a silent track (the cutter mixes shot sound under the music)
      ff -i "$f" -f lavfi -i anullsrc=r=48000:cl=stereo -c:v copy -c:a aac -shortest -f mp4 "$T/$b.avi"
    fi
  done
  "$PYTHON" tools/trailer_cut.py "$T" "$OUT/trailer.mp4" && rm -rf "$T"
  [ -f "$OUT/storm.jpg" ] && cp "$OUT/storm.jpg" "$OUT/trailer.jpg"
fi
du -sh "$OUT"; ls -la "$OUT"
