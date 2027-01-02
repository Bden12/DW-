#!/usr/bin/env bash
# The endgame showcase as short videos, one a section, each with its title, its music and the logo at the end.
#   JOBS=3 tools/sh/endgame_clips.sh <clip dir> <project> <out dir> [chapter ...]
# <out dir>/master/<name>.mp4: as large as WIDTH (2560). <out dir>/<name>.mp4: 1920x1080, 60 a second, under MB (29) so a phone can be sent it.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
CLIPS="$1"; PROJ="$2"; OUT="$3"; shift 3
[ $# -gt 0 ] || set -- open,close siege modes below distorted deep wager overload fault challenge
NAMES=(open,close:00-intro siege:01-gate-siege modes:02-difficulty-modes below:03-second-floors distorted:04-distorted-dungeons deep:05-lantern-deep
  wager:06-long-wager overload:07-overload fault:08-aether-faults challenge:09-challenge-runs)
mkdir -p "$OUT/master"
one() {
  local name="" n work lufs secs rate
  for n in "${NAMES[@]}"; do [ "${n%%:*}" = "$1" ] && name="${n#*:}"; done
  [ -n "$name" ] || { echo "no such chapter: $1"; return 1; }
  work="$PROJ/clip-$name"; mkdir -p "$work"
  WIDTH="${WIDTH:-2560}" "$PYTHON" tools/endgame_cut.py "$CLIPS" "$PROJ" "$work/cut.mp4" --only "$1" --card > "$work/log.txt" 2>&1 || { echo "$name FAILED"; tail -3 "$work/log.txt"; return 1; }
  # One fixed gain to -16 LUFS; the limiter only catches the peaks that gain would clip.
  lufs=$(ffmpeg -hide_banner -i "$work/cut.mp4" -af ebur128 -f null - 2>&1 | awk '/I:/ {v=$2} END {print v}')
  ffmpeg -v error -y -i "$work/cut.mp4" -c:v copy -af "volume=$(awk "BEGIN{print -16-($lufs)}")dB,alimiter=limit=0.84:level=false:attack=3:release=60,aresample=48000" -c:a aac -b:a 256k -movflags +faststart "$OUT/master/$name.mp4"
  secs=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/master/$name.mp4")
  rate=$(awk "BEGIN{r=${MB:-29}*8000/$secs-260; print int(r>20000?20000:r)}")
  for n in 1 2; do
    ffmpeg -v error -y -i "$OUT/master/$name.mp4" -vf "scale=1920:1080:flags=lanczos" -c:v libx264 -preset slow -b:v "${rate}k" -maxrate "$((rate * 2))k" -bufsize "$((rate * 3))k" -pix_fmt yuv420p \
      -color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 -pass "$n" -passlogfile "$work/pass" $([ "$n" = 1 ] && echo "-an -f null -" || echo "-c:a aac -b:a 224k -movflags +faststart $OUT/$name.mp4")
  done
  echo "$name: ${secs}s, $(du -m "$OUT/$name.mp4" | cut -f1) MB, master $(du -m "$OUT/master/$name.mp4" | cut -f1) MB, was $lufs LUFS, now $(ffmpeg -hide_banner -i "$OUT/$name.mp4" -af ebur128=peak=true -f null - 2>&1 | awk '/I:/ {v=$2} /Peak:/ {p=$2} END {print v " LUFS, peak " p}')"
  grep warning "$work/log.txt"
}
for c in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.5; done
  one "$c" &
done
wait
