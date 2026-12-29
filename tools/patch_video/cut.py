"""Cuts a patch-note video: narration on top, footage per chapter, the game's sound far below the voice (skill `patch-video`).

    cut.py <project> <out.mp4> [--phone]      --phone also writes <out>-phone.mp4 (720p, under 30 MB)

Needs <project>/narration.wav + timing.json (narrate.py build) and <project>/shots.py, which sets
    SHOTS = {"<chapter id or line id>": [dict(src="clips/x.avi", at=3.0, w=2, title="Launch pads", sub="New in the fields"), ...]}
A chapter's shots share its time by `w`; give single lines (siege-2) their own shots instead when a picture must land on a
line. Every line needs a shot, through its chapter or itself. Optional per shot: speed (picture), aspeed (sound; default =
speed), zoom, cx, cy (0-1, where a zoom looks), mute. A .png/.jpg src is a slowly zooming still. `at` is in seconds.
Needs $FONT (Inter Display SemiBold), ffmpeg on PATH, and Pillow.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

VOICE_LUFS, GAME_LUFS, GAME_TRIM = -16, -36, -6   # game about 21 dB under the voice, and ducked further while the voice speaks
LEAD, TAIL = 1.0, 2.5                             # s of picture before the first word and after the last
W, H, FPS = 1920, 1080, 60
PHONE_MB = 27


def run(*a):
    r = subprocess.run([str(x) for x in a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode:
        sys.exit(" ".join(map(str, a))[:600] + "\n" + r.stderr[-1500:])
    return r.stdout + r.stderr


def groups(timing, shots):
    """[(shots, start, end)] in narration time: neighbouring lines of a chapter with one shot list, or single lines."""
    out = []
    for r in timing:
        key = r["id"] if r["id"] in shots else r["chapter"]
        if key not in shots:
            sys.exit(f"no shot for {r['id']}: {r['say']}")
        if out and out[-1][0] == key:
            out[-1][2] = r["end"]
        else:
            out.append([key, r["start"], r["end"]])
    unused = set(shots) - {g[0] for g in out}
    if unused:
        sys.exit(f"shots for lines or chapters that aren't in the narration: {sorted(unused)}")
    return out


def caption(path, title, sub):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    big, small = ImageFont.truetype(os.environ["FONT"], 58), ImageFont.truetype(os.environ["FONT"], 32)
    x, y = 84, H - 212
    wide = int(max(d.textlength(title, big), d.textlength(sub, small))) + 74
    if x + wide > W:
        sys.exit(f"caption too long: {title} / {sub}")
    d.rounded_rectangle((x - 30, y - 20, x - 30 + wide, y + 128), 10, fill=(7, 13, 22, 205))
    d.rectangle((x - 30, y - 8, x - 24, y + 116), fill=(115, 230, 255, 255))
    d.text((x, y - 6), title, font=big, fill=(232, 240, 248, 255))
    d.text((x, y + 70), sub, font=small, fill=(255, 217, 138, 255))
    im.save(path)


def tempo(speed):
    out = []
    while speed > 2:
        out.append("atempo=2")
        speed /= 2
    while speed < 0.5:
        out.append("atempo=0.5")
        speed *= 2
    return ",".join(out + [f"atempo={speed}"])


def piece(seg, r, dur, frames, fade_in, fade_out):
    src, speed, zoom = r["src"], r.get("speed", 1.0), r.get("zoom", 1.0)
    caption(seg + ".png", r["title"], r["sub"])
    still = src.lower().endswith((".jpg", ".png"))
    if still:
        inp = ["-loop", "1", "-framerate", FPS, "-t", dur + 0.2, "-i", src]
    else:
        length = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", src))
        if r["at"] + dur * speed > length + 0.05:
            print(f"   {os.path.basename(src)} is {r['at'] + dur * speed - length:.1f} s too short: its last frame freezes")
        inp = ["-ss", r["at"], "-t", dur * speed + 0.3, "-i", src]
    v = (f"[0:v]setpts=(PTS-STARTPTS)/{speed},fps={FPS},scale={int(W * zoom)}:{int(H * zoom)}:force_original_aspect_ratio=increase"
         f":out_range=tv:out_color_matrix=bt709,crop={W}:{H}:(iw-ow)*{r.get('cx', 0.5)}:(ih-oh)*{r.get('cy', 0.5)},setsar=1")
    if still:
        v += f",zoompan=z='1+0.05*on/{frames}':d=1:x='(iw-iw/zoom)/2':y='(ih-ih/zoom)/2':s={W}x{H}:fps={FPS}"
    v += (",tpad=stop_mode=clone:stop_duration=4[b];"
          f"[1:v]format=rgba,fade=in:st=0.1:d=0.25:alpha=1,fade=out:st={max(dur - 0.3, 0.4):.3f}:d=0.25:alpha=1[c];[b][c]overlay=0:0:shortest=0")
    v += ",fade=in:st=0:d=0.6" if fade_in else ""
    v += f",fade=out:st={dur - 1.0:.3f}:d=1.0" if fade_out else ""
    run("ffmpeg", "-v", "error", "-y", *inp, "-loop", "1", "-framerate", FPS, "-t", dur, "-i", seg + ".png", "-filter_complex", v + ",format=yuv420p[v]",
        "-map", "[v]", "-frames:v", frames, "-c:v", "libx264", "-preset", "veryfast", "-crf", "14", "-color_range", "tv", "-colorspace", "bt709", seg + ".mp4")
    if still or r.get("mute"):
        run("ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo", "-t", dur, seg + ".wav")
    else:
        af = (tempo(r.get("aspeed", speed)) + ",aresample=48000,aformat=channel_layouts=stereo,dynaudnorm=f=250:g=9:m=6,"
              f"afade=in:d=0.08,afade=out:st={max(dur - 0.12, 0):.3f}:d=0.12,apad")
        run("ffmpeg", "-v", "error", "-y", *inp, "-vn", "-af", af, "-t", dur, "-c:a", "pcm_s16le", seg + ".wav")


def loudness(path):
    text = run("ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128", "-f", "null", "-")
    return re.findall(r"I:\s+(-?[\d.]+) LUFS", text)[-1]


def phone(out, total):
    small = out[:-4] + "-phone.mp4"
    kbps = min(int(PHONE_MB * 8000 / total) - 128, 4000)
    log = out[:-4] + "-pass"
    for n, tail in ((1, ["-an", "-f", "null", "-"]), (2, ["-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", small])):
        run("ffmpeg", "-v", "error", "-y", "-i", out, "-vf", "scale=1280:720", "-c:v", "libx264", "-preset", "slow", "-b:v", f"{kbps}k", "-pass", n, "-passlogfile", log, *tail)
    for f in ("-0.log", "-0.log.mbtree"):
        if os.path.exists(log + f):
            os.remove(log + f)
    print("made", small, round(os.path.getsize(small) / 1e6, 1), "MB")


def make(project, out, want_phone):
    os.chdir(project)
    sys.path.insert(0, ".")
    from shots import SHOTS
    timing = json.load(open("timing.json", encoding="utf-8"))
    rows = groups(timing, SHOTS)
    total = timing[-1]["end"]
    shutil.rmtree("cut", ignore_errors=True)
    os.makedirs("cut")
    parts = []
    for g, (key, a, b) in enumerate(rows):
        a = a + LEAD if g else 0.0
        b = b + LEAD + (TAIL if g == len(rows) - 1 else 0.0)
        share = sum(r["w"] for r in SHOTS[key])
        t = a
        for i, r in enumerate(SHOTS[key]):
            end = b if i == len(SHOTS[key]) - 1 else t + (b - a) * r["w"] / share
            frames = round(end * FPS) - round(t * FPS)
            seg = f"cut/s{len(parts):02d}"
            print(f"{len(parts):02d} {key:12s} {t:6.1f}s +{end - t:4.1f}  {os.path.basename(r['src'])}", flush=True)
            piece(seg, r, frames / FPS, frames, not parts, g == len(rows) - 1 and i == len(SHOTS[key]) - 1)
            parts.append(os.path.basename(seg))
            t = end
    for ext in ("mp4", "wav"):
        with open(f"cut/{ext}.txt", "w") as f:
            f.writelines(f"file '{p}.{ext}'\n" for p in parts)
        run("ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"cut/{ext}.txt", "-c", "copy", f"cut/all.{ext}")
    run("ffmpeg", "-v", "error", "-y", "-i", "narration.wav", "-af", f"highpass=f=60,loudnorm=I={VOICE_LUFS}:TP=-1.5:LRA=7,aresample=48000,"
        f"aformat=channel_layouts=stereo,adelay={int(LEAD * 1000)}:all=1,apad", "-t", total + LEAD + TAIL, "cut/voice.wav")
    run("ffmpeg", "-v", "error", "-y", "-i", "cut/all.wav", "-af", f"loudnorm=I={GAME_LUFS}:TP=-9:LRA=7,volume={GAME_TRIM}dB,aresample=48000", "cut/game.wav")
    run("ffmpeg", "-v", "error", "-y", "-i", "cut/all.mp4", "-i", "cut/voice.wav", "-i", "cut/game.wav", "-filter_complex",
        "[1:a]asplit[v1][v2];[2:a][v2]sidechaincompress=threshold=0.03:ratio=3:attack=30:release=350[g];[v1][g]amix=inputs=2:normalize=0,alimiter=limit=0.89[a]",
        "-map", "0:v", "-map", "[a]", "-c:v", "libx264", "-preset", "medium", "-crf", "23", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k",
        "-movflags", "+faststart", "-shortest", out)
    print(f"voice {loudness('cut/voice.wav')} LUFS, game {loudness('cut/game.wav')} LUFS")
    print("made", out, round(os.path.getsize(out) / 1e6, 1), "MB,", round(total + LEAD + TAIL, 1), "s")
    if want_phone:
        phone(out, total + LEAD + TAIL)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("project")
    ap.add_argument("out")
    ap.add_argument("--phone", action="store_true")
    a = ap.parse_args()
    make(a.project, os.path.abspath(a.out), a.phone)
