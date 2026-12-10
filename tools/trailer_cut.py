#!/usr/bin/env python3
"""Cuts the trailer's shots (recorded by tools/sh/trailer.sh) into one video.

Each clip is trimmed to its shot (the "REC" frame its log printed), the shots are crossfaded,
captions are drawn over them, and the audio is the game's own sound under a music bed: the title
theme (TitleTheme, rendered by Godot) with synthesised drums that build towards the boss. Nothing
is sampled, like every other sound in the game (docs/audio/README.md).
Usage: python3 tools/trailer_cut.py <clip dir> <out.mp4>
"""
import os
import subprocess
import sys
import wave

import numpy as np

# shot, caption (empty: none)
CUT = [
    ("vista", "A shattered world, waiting"),
    ("chasm", ""),
    ("fight", "Hunt in the wild"),
    ("parry", "Read the tell. Parry."),
    ("hammer", "Every weapon fights its own way"),
    ("ambush", "Delve into living dungeons"),
    ("shock", ""),
    ("boss", "Face what waits below"),
    ("title", ""),
]
FADE = 0.4
RATE = 48000
FONT = "/usr/share/fonts/opentype/inter/InterDisplay-SemiBold.otf"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def clip_len(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=nb_frames", "-of", "csv=p=0", path], capture_output=True, text=True)
    return int(out.stdout.strip()) / 30.0


def theme_wav(path):
    script = os.path.join(os.path.dirname(path), "export_theme.gd")
    with open(script, "w") as f:
        f.write('extends SceneTree\nfunc _init():\n\tTitleTheme.stream().save_to_wav("%s")\n\tquit()\n' % path)
    subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ROOT, "--script", script],
                   capture_output=True)


def read_wav(path):
    with wave.open(path) as w:
        n, ch, sw, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        data = np.frombuffer(w.readframes(n), dtype=np.int16 if sw == 2 else np.uint8).astype(np.float32)
    data = data / 32768.0 if sw == 2 else (data - 128) / 128.0
    data = data.reshape(-1, ch).mean(axis=1)
    # resample to RATE
    t = np.arange(int(len(data) * RATE / rate)) * rate / RATE
    return np.interp(t, np.arange(len(data)), data)


def drum(rng, low=True, gain=1.0):
    """A taiko-ish hit: a falling sine body, a noise transient and a short tail."""
    n = int(RATE * (0.9 if low else 0.35))
    t = np.arange(n) / RATE
    f0, f1 = (120.0, 48.0) if low else (260.0, 150.0)
    freq = f1 + (f0 - f1) * np.exp(-t * 18.0)
    body = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * (5.0 if low else 14.0))
    noise = rng.standard_normal(n) * np.exp(-t * 60.0) * (0.35 if low else 0.6)
    return (body + noise) * gain


def music(total, marks):
    """The bed: the title theme throughout; drums from the fight to the boss; a hit on the logo."""
    rng = np.random.default_rng(7)
    theme_path = "/tmp/trailer_theme.wav"
    theme_wav(theme_path)
    theme = read_wav(theme_path)
    n = int(total * RATE)
    out = np.zeros(n)
    reps = int(np.ceil(n / len(theme)))
    out += np.tile(theme, reps)[:n] / max(np.abs(theme).max(), 1e-6) * 0.7
    beat = 60.0 / 80.0
    start, boss, logo = marks["fight"], marks["boss"], marks["title"]
    t = start
    i = 0
    while t < logo - 0.2:
        build = min(1.0, (t - start) / max(boss - start, 1.0))
        hits = [(0.0, True, 0.8 + 0.4 * build)]
        if i % 2 == 1:
            hits.append((0.5, False, 0.25 + 0.3 * build))
        if t >= marks["ambush"]:
            hits.append((0.75, False, 0.35 * build))
        if t >= boss:
            hits += [(0.25, False, 0.4), (0.5, True, 0.9), (0.75, False, 0.5)]
        for off, low, g in hits:
            at = int((t + off * beat) * RATE)
            d = drum(rng, low, g)
            end = min(n, at + len(d))
            if at < n:
                out[at:end] += d[: end - at]
        t += beat
        i += 1
    # the logo: one big hit, the drums stop, the theme carries on and fades
    at = int(logo * RATE)
    d = drum(rng, True, 1.8)
    out[at:at + len(d)] += d[: max(0, min(len(d), n - at))]
    fade = int(2.5 * RATE)
    out[-fade:] *= np.linspace(1, 0, fade)
    out[: int(1.5 * RATE)] *= np.linspace(0, 1, int(1.5 * RATE))
    out /= max(1.0, np.abs(out).max() / 0.85)
    return out


def write_wav(path, x):
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


def esc(s):
    return s.replace("\\", "\\\\").replace(":", "\\:").replace("'", "’")


def main():
    src, out = sys.argv[1], sys.argv[2]
    shots = [(s, c) for s, c in CUT if os.path.exists(os.path.join(src, s + ".avi"))]
    inputs, lens, starts = [], [], []
    for s, _ in shots:
        rec = int(open(os.path.join(src, s + ".rec")).read().strip() or 0)
        start = rec / 30.0
        inputs += ["-i", os.path.join(src, s + ".avi")]
        starts.append(start)
        lens.append(clip_len(os.path.join(src, s + ".avi")) - start)
    # where each shot begins in the cut
    marks, at = {}, 0.0
    for (s, _), ln in zip(shots, lens):
        marks[s] = at
        at += ln - FADE
    total = at + FADE
    for k in ("fight", "ambush", "boss", "title"):
        marks.setdefault(k, total)
    bed = os.path.join(src, "bed.wav")
    write_wav(bed, music(total, marks))
    f = []
    for i, ((s, cap), st, ln) in enumerate(zip(shots, starts, lens)):
        chain = (f"[{i}:v]trim=start={st:.3f},setpts=PTS-STARTPTS,scale=1280:720,fps=30,format=yuv420p")
        if cap:
            a = 0.5
            b = ln - 0.7
            alpha = f"if(lt(t,{a}),0,if(lt(t,{a + 0.4}),(t-{a})/0.4,if(lt(t,{b}),1,max(0,({b + 0.4}-t)/0.4))))"
            chain += (f",drawtext=fontfile={FONT}:text='{esc(cap)}':fontcolor=white:fontsize=46:"
                      f"x=(w-text_w)/2:y=h-120:shadowcolor=black@0.6:shadowx=2:shadowy=2:alpha='{alpha}'")
        f.append(chain + f"[v{i}]")
        f.append(f"[{i}:a]atrim=start={st:.3f},asetpts=PTS-STARTPTS,aresample={RATE},"
                 f"pan=mono|c0=0.5*c0+0.5*c1,volume=0.55[a{i}]")
    v, a, off = "v0", "a0", 0.0
    for i in range(1, len(shots)):
        off += lens[i - 1] - FADE
        f.append(f"[{v}][v{i}]xfade=transition=fade:duration={FADE}:offset={off:.3f}[vx{i}]")
        f.append(f"[{a}][a{i}]acrossfade=d={FADE}[ax{i}]")
        v, a = f"vx{i}", f"ax{i}"
    n = len(shots)
    f.append(f"[{v}]fade=t=in:st=0:d=1.0,fade=t=out:st={total - 1.5:.3f}:d=1.5[vout]")
    f.append(f"[{n}:a]aresample={RATE}[bed];[{a}][bed]amix=inputs=2:duration=first:normalize=0,"
             f"afade=t=out:st={total - 1.5:.3f}:d=1.5,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000[aout]")
    cmd = (["ffmpeg", "-v", "error", "-y"] + inputs + ["-i", bed, "-filter_complex", ";".join(f),
           "-map", "[vout]", "-map", "[aout]", "-c:v", "libx264", "-preset", "medium", "-crf", "23",
           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", out])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run(cmd, check=True)
    print(f"{out}: {total:.1f} s, shots at " + ", ".join(f"{k} {v:.1f}" for k, v in marks.items()))


if __name__ == "__main__":
    main()
