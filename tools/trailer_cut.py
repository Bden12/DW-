#!/usr/bin/env python3
"""Cuts the trailer's shots (recorded by tools/sh/trailer.sh) into one cinematic video.

The cut is built on the music's beat grid: the bed is the camp track "The Last Chapter"
(assets/music/camp_the_last_chapter.ogg, 117.5 BPM, owner-made). Every shot is a whole number of
beats, so each hard cut lands on a beat, and the track's own structure carries the story: a quiet
world intro (to the drop at beat 39), the hunt, then the full-energy delve and the bosses, a dip,
the logo. On top of the track: risers into the drops, impact hits, a bass swell under the boss,
the game's own sound effects (ducked under the music) and a hit on the logo. Picture: 2.39:1
letterbox, a light finish (contrast, bloom, vignette, a little grain; the approved lighting stays),
tracked-out captions. Nothing is sampled except the owner's own track.
Usage: python3 tools/trailer_cut.py <clip dir> <out.mp4>
"""
import os
import subprocess
import sys
import wave

import numpy as np

BPM = 117.5
BEAT = 60.0 / BPM
MUSIC_OFFSET = 0.1966   # seconds into the track where a beat lands: the cut's t=0 is a beat
# shot, caption, beats, skip (seconds into the shot after REC), in-fade, out-fade
# fades: "" hard cut, "black" or "white" dip over FADE seconds.
CUT = [
    # Act I, the quiet intro: the three realms, then the camp and its portal (white flash into the drop)
    ("vista",     "A SHATTERED WORLD",                10, 0.0, "black", ""),
    ("fen",       "SWALLOWED BY THE FEN",              9, 0.0, "", ""),
    ("lab",       "CLAIMED BY THE MACHINE",            9, 0.0, "", ""),
    ("camp",      "STEP THROUGH",                     11, 2.5, "", "white"),
    # Act II: the drop at beat 39, the big section at beat 71
    ("chasm",     "CROSS THE WILDS",                   8, 0.0, "white", ""),
    ("meteor",    "CHASE FALLING STARS",               8, 0.0, "", ""),
    ("fight",     "HUNT WHAT STALKS YOU",              8, 0.0, "", ""),
    ("parry",     "READ THE TELL. PARRY.",             8, 0.0, "", ""),
    ("weapons",   "EVERY WEAPON FIGHTS ITS OWN WAY",  16, 0.0, "", ""),
    ("reward",    "LOOT THAT LIGHTS THE WAY",          8, 0.0, "", ""),
    ("evolve",    "BECOME SOMETHING MORE",             8, 0.0, "", ""),
    ("ambush",    "DELVE INTO LIVING DUNGEONS",        8, 0.0, "", ""),
    ("geyser",    "THE FLOOR FIGHTS BACK",             5, 0.0, "", ""),
    ("siege",     "HOLD THE LINE",                    12, 0.0, "", ""),
    ("robots",    "THE MACHINES STILL OBEY",          12, 0.0, "", ""),
    ("climb",     "LEARN EVERY TRAP",                 16, 0.0, "", "black"),
    # the track's silent break: a black card, then the bosses on its last section
    ("card",      "SOMETHING IS AWAKE",                4, 0.0, "", ""),
    ("storm",     "FACE WHAT WAITS BELOW",            12, 0.0, "", ""),
    ("crown",     "",                                  8, 1.5, "", ""),
    ("matriarch", "BREAK WHAT RULES THE ROT",         14, 0.0, "", ""),
    ("zero",      "OUTLAST WHAT THEY MADE",           22, 0.0, "", "black"),
    ("title",     "",                                 14, 0.0, "black", "black"),
]
FADE = 0.25
CARDS = ["card"]   # CUT rows with no clip: a black title card over the track's silent break
RATE = 48000
FONT = os.environ.get("FONT") or "/usr/share/fonts/opentype/inter/InterDisplay-SemiBold.otf"
# The clips are full-range MJPEG: everything is brought to ordinary TV-range bt709, or the bars come out grey.
TV = "out_range=tv:out_color_matrix=bt709"
BAR = 92   # letterbox bar height at 720p: 1280x536 = 2.39:1 (all sizes here are at 720p, scaled to the clips)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC = os.path.join(ROOT, "assets", "music", "camp_the_last_chapter.ogg")


def clip_len(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=nb_frames", "-of", "csv=p=0", path], capture_output=True, text=True)
    return int(out.stdout.strip()) / 30.0


def clip_size(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height", "-of", "csv=p=0:s=x", path], capture_output=True, text=True)
    w, h = out.stdout.strip().split("x")[:2]
    return int(w), int(h)


def read_music(path_out, total):
    """The track, from MUSIC_OFFSET, as stereo float at RATE (decoded by ffmpeg)."""
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{MUSIC_OFFSET}", "-i", MUSIC, "-t", f"{total + 2:.2f}",
                    "-ar", str(RATE), "-ac", "2", path_out], check=True)
    with wave.open(path_out) as w:
        n, ch = w.getnframes(), w.getnchannels()
        data = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float32) / 32768.0
    return data.reshape(-1, ch).T   # (2, n)


def boom(rng, length=2.4, gain=1.0):
    """A cinematic impact: a falling sine, sub, a noise crack and a long dark tail (stereo)."""
    n = int(RATE * length)
    t = np.arange(n) / RATE
    freq = 38.0 + 90.0 * np.exp(-t * 7.0)
    body = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * 1.7)
    sub = np.sin(2 * np.pi * 32.0 * t) * np.exp(-t * 1.1) * 0.7
    crack = rng.standard_normal(n) * np.exp(-t * 28.0) * 0.5
    # a low-passed noise tail
    tail = rng.standard_normal(n)
    k = np.ones(220) / 220.0
    tail = np.convolve(tail, k, mode="same") * np.exp(-t * 2.2) * 3.0
    mono = (body + sub + crack + tail * 0.5) * gain
    return np.stack([mono, mono * 0.97])


def riser(rng, length, gain=1.0):
    """Rising filtered noise plus a climbing tone: swells to the beat it leads into."""
    n = int(RATE * length)
    t = np.arange(n) / RATE
    u = t / length
    noise = rng.standard_normal(n)
    # crude band-pass sweep: mix of progressively less smoothed noise
    out = np.zeros(n)
    for w, g in ((400, 0.0), (120, 0.35), (40, 0.6), (12, 0.9), (3, 1.0)):
        sm = np.convolve(noise, np.ones(w) / w, mode="same") * np.sqrt(w)
        env = np.clip((u - g * 0.5) * 2.0, 0.0, 1.0) ** 2
        out += sm * env * 0.25
    tone = np.sin(2 * np.pi * np.cumsum(180.0 * 2 ** (u * 2.2)) / RATE) * u ** 3 * 0.25
    x = (out + tone) * (u ** 2.2) * gain
    x[-int(0.04 * RATE):] *= np.linspace(1, 0, int(0.04 * RATE))
    return np.stack([x, x])


def whoosh(rng, length=0.7, gain=0.5):
    n = int(RATE * length)
    t = np.arange(n) / RATE
    u = t / length
    noise = np.convolve(rng.standard_normal(n), np.ones(18) / 18.0, mode="same") * 3.0
    env = np.sin(np.pi * u) ** 2
    x = noise * env * gain
    return np.stack([x * (1 - u * 0.4), x * (0.6 + u * 0.4)])


def add(out, x, at, gain=1.0):
    a = int(at * RATE)
    if a < 0:
        x = x[:, -a:]
        a = 0
    end = min(out.shape[1], a + x.shape[1])
    if a < out.shape[1]:
        out[:, a:end] += x[:, : end - a] * gain


def music(total, starts, durs, sfx_file, tmp):
    """The bed: the track, risers into the drops, impact hits, and the dip + hit for the logo."""
    rng = np.random.default_rng(11)
    n = int(total * RATE)
    track = read_music(os.path.join(tmp, "music.wav"), total)
    out = np.zeros((2, n), np.float32)
    m = min(n, track.shape[1])
    out[:, :m] += track[:, :m] * 0.95
    mark = {s: t for s, t in zip([c[0] for c in CUT], starts)}
    # the drop (the track's entrance at beat 39 and its big section at beat 71)
    drop1, drop2 = mark["chasm"], mark["weapons"]
    add(out, riser(rng, 3.0, 0.8), drop1 - 3.0)
    add(out, boom(rng, 2.0, 0.55), drop1)
    add(out, riser(rng, 4.0, 1.0), drop2 - 4.0)
    add(out, boom(rng, 2.6, 0.9), drop2)
    # hits as the delve begins, as the siege's wave comes, and on the track's dip into the lab
    add(out, boom(rng, 2.0, 0.5), mark["ambush"])
    add(out, boom(rng, 2.0, 0.55), mark["siege"])
    add(out, boom(rng, 2.2, 0.7), mark["robots"])
    # the silent break: a low hit under the card, a riser across it, the bosses open on a big hit
    add(out, boom(rng, 2.0, 0.45), mark["card"])
    add(out, riser(rng, 2.0, 0.9), mark["storm"] - 2.0)
    add(out, boom(rng, 2.6, 1.0), mark["storm"])
    # the crown breaks (crown's skip puts the break 1.9 s in), each boss after opens on a hit
    add(out, boom(rng, 2.4, 0.9), mark["crown"] + 1.9)
    add(out, boom(rng, 2.2, 0.75), mark["matriarch"])
    add(out, riser(rng, 1.5, 0.7), mark["zero"] - 1.5)
    add(out, boom(rng, 2.6, 0.95), mark["zero"])
    # the logo: music ducks, a riser, silence for a breath, then the big hit
    logo = mark["title"]
    duck0, duck1 = logo - 1.6, logo - 0.05
    i0, i1 = int(duck0 * RATE), int(duck1 * RATE)
    out[:, i0:i1] *= np.linspace(1.0, 0.12, i1 - i0)
    add(out, riser(rng, 1.6, 0.9), logo - 1.6)
    out[:, i1:i1 + int(0.15 * RATE)] *= 0.05
    add(out, boom(rng, 3.4, 1.5), logo)
    # the game's own effects, ducked under the track
    if os.path.exists(sfx_file):
        with wave.open(sfx_file) as w:
            sf = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        sf = sf.reshape(-1, w.getnchannels()).T
        k = min(n, sf.shape[1])
        out[:, :k] += sf[:, :k] * 0.5
    # a long fade at the end; a gentle one at the start
    fade = int(3.0 * RATE)
    out[:, -fade:] *= np.linspace(1, 0, fade)
    out[:, : int(1.0 * RATE)] *= np.linspace(0, 1, int(1.0 * RATE))
    out /= max(1.0, np.abs(out).max() / 0.9)
    return out


def write_wav(path, x):
    with wave.open(path, "w") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(x.T, -1, 1) * 32767).astype(np.int16).tobytes())


def esc(s):
    return s.replace("\\", "\\\\").replace(":", "\\:").replace("'", "’")


def track(s):
    """Tracked-out capitals: a thin space between letters, a wider gap between words."""
    return "   ".join("\u2009".join(word) for word in s.split(" "))


def main():
    src, out = sys.argv[1], sys.argv[2]
    shots = [c for c in CUT if c[0] in CARDS or os.path.exists(os.path.join(src, c[0] + ".avi"))]
    width, clip_h = clip_size(os.path.join(src, next(c[0] for c in shots if c[0] not in CARDS) + ".avi"))
    height = round(width * 9 / 32) * 2   # a window's title bar can trim a few rows: pad, the bars cover it
    k = height / 720.0
    bar = round(BAR * k / 2) * 2
    font = FONT.replace("\\", "/").replace(":", "\\:")   # a Windows drive colon would end the option
    inputs, starts_in, lens = [], [], []
    for s, cap, beats, *_ in shots:
        if s in CARDS:   # a title card: black, no clip, no game sound
            inputs += ["-f", "lavfi", "-i", f"color=c=black:s={width}x{height}:r=30:d={beats * BEAT + 2:.3f}"]
            starts_in.append(0.0)
            lens.append(beats * BEAT + 2)
            continue
        rec = int(open(os.path.join(src, s + ".rec")).read().strip() or 0)
        inputs += ["-i", os.path.join(src, s + ".avi")]
        starts_in.append(rec / 30.0)
        lens.append(clip_len(os.path.join(src, s + ".avi")) - rec / 30.0)
    # where each shot begins in the cut: whole beats, so every cut lands on the beat
    starts, at = [], 0.0
    durs = []
    for (s, cap, beats, skip, fin, fout), ln in zip(shots, lens):
        d = beats * BEAT
        if skip + d > ln + 0.05:
            print(f"warning: {s} needs {skip + d:.2f} s but has {ln:.2f} s; it will freeze on its last frame")
        starts.append(at)
        durs.append(d)
        at += d
    total = at
    # the music is built for the whole CUT; shots that are missing just shorten it
    full = {c[0]: 0.0 for c in CUT}
    t_ = 0.0
    for c in CUT:
        full[c[0]] = t_
        if c[0] in [x[0] for x in shots]:
            t_ += c[2] * BEAT
    sfx = os.path.join(src, "sfx.wav")
    # the game's own sound, shot by shot, hard-cut
    sf = []
    for i, ((s, cap, beats, skip, fin, fout), st, d) in enumerate(zip(shots, starts_in, durs)):
        if s in CARDS:
            sf.append(f"aevalsrc=0:c=mono:s={RATE}:d={d:.3f}[s{i}]")
            continue
        sf.append(f"[{i}:a]atrim=start={st + shots[i][3]:.3f}:duration={d:.3f},asetpts=PTS-STARTPTS,aresample={RATE},"
                  f"apad=whole_dur={d:.3f},afade=t=in:st=0:d=0.02,afade=t=out:st={d - 0.03:.3f}:d=0.03[s{i}]")
    n = len(shots)
    sf.append("".join(f"[s{i}]" for i in range(n)) + f"concat=n={n}:v=0:a=1,pan=stereo|c0=c0|c1=c0[sfxout]")
    subprocess.run(["ffmpeg", "-v", "error", "-y"] + inputs + ["-filter_complex", ";".join(sf), "-map", "[sfxout]",
                    "-ar", str(RATE), "-ac", "2", sfx], check=True)
    bed = os.path.join(src, "bed.wav")
    write_wav(bed, music(total, [full[c[0]] for c in CUT], None, sfx, src))
    f = []
    for i, ((s, cap, beats, skip, fin, fout), st, d) in enumerate(zip(shots, starts_in, durs)):
        chain = (f"[{i}:v]trim=start={st + skip:.3f}:duration={d:.3f},setpts=PTS-STARTPTS,scale={width}:{clip_h}:{TV},setsar=1,"
                 f"pad={width}:{height}:0:(oh-ih)/2,fps=30,"
                 f"tpad=stop_mode=clone:stop_duration=2,trim=duration={d:.3f},format=yuv420p")
        if fin:
            chain += f",fade=t=in:st=0:d={FADE}:color={fin}"
        if fout:
            chain += f",fade=t=out:st={d - FADE:.3f}:d={FADE}:color={fout}"
        if cap:
            a, b = 0.45, d - 0.55
            alpha = f"if(lt(t,{a}),0,if(lt(t,{a + 0.5}),(t-{a})/0.5,if(lt(t,{b}),1,max(0,({b + 0.5}-t)/0.5))))"
            chain += (f",drawtext=fontfile='{font}':text='{esc(track(cap))}':fontcolor=white:fontsize={38 * k:.0f}:"
                      f"x=(w-text_w)/2:y=h-{bar}-{62 * k:.0f}:shadowcolor=black@0.7:shadowx={2 * k:.0f}:shadowy={2 * k:.0f}:alpha='{alpha}'")
        f.append(chain + f"[v{i}]")
    f.append("".join(f"[v{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=0[cat]")
    # the approved lighting look stays as it is (CLAUDE.md): a touch of contrast, a soft bloom, a gentle
    # vignette and grain on top, never a tint; then the letterbox bars. The bloom is screened in RGB: in
    # YUV the screen blend also lifts the colour planes and turns the whole picture purple.
    f.append("[cat]eq=contrast=1.05:saturation=1.08,format=gbrp,split[g0][g1];"
             f"[g1]gblur=sigma={12 * k:.1f},eq=brightness=-0.25:contrast=1.3,format=gbrp[bl];"
             f"[g0][bl]blend=all_mode=screen:all_opacity=0.14,format=rgb24,vignette=angle=PI/6,scale={TV},format=yuv420p,"
             f"noise=alls=4:allf=t,drawbox=x=0:y=0:w=iw:h={bar}:color=black:t=fill,"
             f"drawbox=x=0:y=ih-{bar}:w=iw:h={bar}:color=black:t=fill,"
             f"fade=t=out:st={total - 2.0:.3f}:d=2.0[vout]")
    f.append(f"[{n}:a]aresample={RATE}[bed];[bed]loudnorm=I=-15:TP=-1.5:LRA=9,aresample=48000[aout]")
    cmd = (["ffmpeg", "-v", "error", "-y"] + inputs + ["-i", bed, "-filter_complex", ";".join(f),
           "-map", "[vout]", "-map", "[aout]", "-c:v", "libx264", "-preset", "medium", "-crf", "29",
           "-pix_fmt", "yuv420p", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709",
           "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k", "-t", f"{total:.3f}", "-movflags", "+faststart", out])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run(cmd, check=True)
    print(f"{out}: {total:.1f} s, shots at " + ", ".join(f"{s[0]} {t:.1f}" for s, t in zip(shots, starts)))


if __name__ == "__main__":
    main()
