#!/usr/bin/env python3
"""Cuts the trailer's shots (recorded by tools/sh/trailer.sh) into one cinematic video.

The cut is built on the music's beat grid: the bed is the camp track "The Last Chapter"
(assets/music/camp_the_last_chapter.ogg, 117.5 BPM, owner-made). Every shot is a whole number of
beats, so each hard cut lands on a beat, and the track's own structure carries the story: four quiet
seconds for the cold open, the drop, the hunt, the silent break, the bosses, the logo. Six bars of the
middle are skipped so the break falls where the story needs it (SPLICE). On top: two risers, five
impact hits, and the game's own sound, levelled shot by shot and kept well under the track. Picture:
2.39:1 letterbox, a light finish (contrast, bloom, vignette; the approved lighting stays), tracked-out
captions. Nothing is sampled except the owner's own track.
Usage: python3 tools/trailer_cut.py <clip dir> <out.mp4>
"""
import os
import subprocess
import sys
import wave

import numpy as np

BPM = 117.5
BEAT = 60.0 / BPM
FPS = 60               # what trailer.sh records
MUSIC_OFFSET = 0.1966  # seconds into the track where a beat lands
MUSIC_FROM = 24        # the track's beat the cut opens on: 8 quiet beats, then its entrance
SPLICE = (108, 24)     # at this track beat, skip this many (six bars; the closest-sounding pair of bars)
# shot, caption, beats, skip (seconds into the shot after REC), in-fade, out-fade, game sound (dB, RMS)
# fades: "" hard cut, "black" or "white" dip over FADE seconds.
# Few, long shots, and each one changes before it ends (skill `trailer`, "What a shot must do").
CUT = [
    # The question: something rises. Quiet music, so the game's own sound carries it.
    ("rise",      "SOMETHING IS AWAKE",                8, 0.0, "black", "", -20),
    # The loop, from the drop: fight, read, choose, grow, travel
    ("fight",     "HUNT WHAT STALKS YOU",             14, 0.0, "", "", -38),
    ("parry",     "READ THE TELL. PARRY.",            10, 0.5, "", "", -37),
    ("weapons",   "EVERY WEAPON FIGHTS ITS OWN WAY",  18, 0.0, "", "", -34),
    ("evolve",    "BECOME SOMETHING MORE",             9, 0.0, "", "", -26),
    ("portal",    "STEP THROUGH",                      7, 1.3, "", "white", -30),
    # The other realms, each shown by what you do there
    ("siege",     "HOLD THE LINE",                    14, 1.5, "white", "", -33),
    ("robots",    "THE MACHINES STILL OBEY",          14, 0.3, "", "", -33),
    ("climb",     "LEARN EVERY TRAP",                 14, 0.7, "", "black", -31),
    # The track's silent break, then the bosses; the last is the one that rose at the start
    ("card",      "FACE WHAT WAITS BELOW",             4, 0.0, "", "", -99),
    ("zero",      "OUTLAST WHAT THEY MADE",           12, 2.4, "", "", -31),
    ("matriarch", "BREAK WHAT RULES THE ROT",         12, 0.3, "", "", -30),
    ("leviathan", "",                                 10, 0.0, "", "", -28),
    # Region 4 last: the orrery shatters
    ("sovereign", "SHATTER THE ORRERY",                14, 0.0, "", "black", -30),
    ("title",     "",                                 14, 0.0, "black", "black", -99),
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
    if out.stdout.strip().isdigit():
        return int(out.stdout.strip()) / FPS
    out = subprocess.run(["ffprobe", "-v", "error", "-count_packets", "-select_streams", "v:0", "-show_entries",
                          "stream=nb_read_packets", "-of", "csv=p=0", path], capture_output=True, text=True)   # header without a frame count
    return int(out.stdout.strip()) / FPS


def clip_size(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height", "-of", "csv=p=0:s=x", path], capture_output=True, text=True)
    w, h = out.stdout.strip().split("x")[:2]
    return int(w), int(h)


def decode(path, at, length):
    """`length` seconds of a file's sound from `at`, stereo float at RATE (short files are padded)."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{at:.4f}", "-i", path, "-t", f"{length:.4f}", "-vn",
                          "-ar", str(RATE), "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).T
    n = int(length * RATE)
    return np.pad(x, ((0, 0), (0, max(0, n - x.shape[1]))))[:, :n]


def read_music(total):
    """The track from MUSIC_FROM, with SPLICE's bars left out under a short crossfade on the beat."""
    cut = (SPLICE[0] - MUSIC_FROM) * BEAT
    x = int(0.03 * RATE)
    a = decode(MUSIC, MUSIC_OFFSET + MUSIC_FROM * BEAT, cut + 0.03)
    b = decode(MUSIC, MUSIC_OFFSET + sum(SPLICE) * BEAT, total - cut + 1.0)
    ramp = np.linspace(0, 1, x)
    b[:, :x] = b[:, :x] * ramp + a[:, -x:] * (1 - ramp)
    return np.concatenate([a[:, :-x], b], axis=1)


def soften(x):
    """The treble off the game's sound: a swing's hiss and a blow's click live over 2 kHz, where the
    track has room, so they cut through it however low the average level is."""
    n = x.shape[1]
    f = np.fft.rfftfreq(n, 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x, axis=1) / (1 + (f / 1800.0) ** 2), n, axis=1)


def game_sound(shots, starts_in, starts, durs, src, total):
    """The clips' own sound, shot by shot: softened, brought DOWN to the level its CUT row asks for (never
    up: that would bring the swings back), peaks held to 8 dB over it, ringing a little into the next shot."""
    out = np.zeros((2, int(total * RATE)), np.float32)
    tail = 0.35
    for c, st, at, d in zip(shots, starts_in, starts, durs):
        if c[6] < -90:
            continue
        x = soften(decode(os.path.join(src, c[0] + ".avi"), st + c[3], d + tail))
        m = x.mean(axis=0)
        x = 0.5 * x + 0.5 * m   # narrower, so nothing hard-pans under the music
        x = x * min(1.0, 10 ** (c[6] / 20) / max(np.sqrt((m ** 2).mean()), 1e-5))
        top = 10 ** ((c[6] + 8) / 20)
        hop = 240
        pk = np.abs(x).max(axis=0)
        pk = np.array([pk[i:i + hop].max() for i in range(0, len(pk), hop)])
        need = np.minimum(1.0, top / np.maximum(pk, 1e-6))
        need = np.minimum(need, np.minimum(np.append(need[1:], 1.0), np.append(1.0, need[:-1])))   # a step ahead
        g, env = 1.0, np.empty(len(need))
        for i, v in enumerate(need):   # instant down, about 120 ms back up
            g = min(v, g + (1 - g) * 0.04)
            env[i] = g
        x = x * np.interp(np.arange(x.shape[1]), np.arange(len(env)) * hop, env)
        fi, fo = int(0.06 * RATE), int(tail * RATE)
        x[:, :fi] *= np.linspace(0, 1, fi)
        x[:, -fo:] *= np.linspace(1, 0, fo) ** 2
        add(out, x, at)
    return out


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


def add(out, x, at, gain=1.0):
    a = int(at * RATE)
    if a < 0:
        x = x[:, -a:]
        a = 0
    end = min(out.shape[1], a + x.shape[1])
    if a < out.shape[1]:
        out[:, a:end] += x[:, : end - a] * gain


def music(total, mark, game):
    """The bed: the track, five hits on the turns of the story, and the game's sound under it."""
    rng = np.random.default_rng(11)
    n = int(total * RATE)
    out = np.zeros((2, n), np.float32)
    track = read_music(total)
    m = min(n, track.shape[1])
    out[:, :m] += track[:, :m] * 0.95
    hit = lambda shot, length, gain, late=0.0: shot in mark and add(out, boom(rng, length, gain), mark[shot] + late)
    hit("fight", 2.0, 0.4)           # the drop
    hit("siege", 2.0, 0.35)          # through the portal
    hit("card", 2.0, 0.4)            # the silent break
    if "zero" in mark:
        add(out, riser(rng, 2.0, 0.6), mark["zero"] - 2.0)
    hit("zero", 2.4, 0.45)            # the bosses
    if "title" in mark:              # the logo: the music ducks, a breath, the last hit
        logo = mark["title"]
        i0, i1 = int((logo - 0.8) * RATE), int((logo - 0.05) * RATE)
        out[:, i0:i1] *= np.linspace(1.0, 0.25, i1 - i0)
        out[:, i1:int(logo * RATE)] *= 0.25
        hit("title", 3.4, 0.7)
    out += game[:, :n]
    fade = int(3.0 * RATE)
    out[:, -fade:] *= np.linspace(1, 0, fade)
    k = int(0.3 * RATE)
    out[:, :k] *= np.linspace(0, 1, k)
    return out / max(1.0, np.abs(out).max() / 0.9)


def loudness(path):
    """Integrated loudness (LUFS). The cut gets one fixed gain from it: a loudness filter that rides
    the level would lift the quiet opening and the break up to the fights."""
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return float(log[log.rindex("I:") + 2:].split()[0])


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
            inputs += ["-f", "lavfi", "-i", f"color=c=black:s={width}x{height}:r={FPS}:d={beats * BEAT + 2:.3f}"]
            starts_in.append(0.0)
            lens.append(beats * BEAT + 2)
            continue
        rec = int(open(os.path.join(src, s + ".rec")).read().strip() or 0)
        inputs += ["-i", os.path.join(src, s + ".avi")]
        starts_in.append(rec / FPS)
        lens.append(clip_len(os.path.join(src, s + ".avi")) - rec / FPS)
    # where each shot begins in the cut: whole beats, so every cut lands on the beat
    starts, at = [], 0.0
    durs = []
    for (s, cap, beats, skip, fin, fout, _), ln in zip(shots, lens):
        d = beats * BEAT
        if skip + d > ln + 0.05:
            print(f"warning: {s} needs {skip + d:.2f} s but has {ln:.2f} s; it will freeze on its last frame")
        starts.append(at)
        durs.append(d)
        at += d
    total = at
    n = len(shots)
    bed = os.path.join(src, "bed.wav")
    game = game_sound(shots, starts_in, starts, durs, src, total)
    write_wav(bed, music(total, {c[0]: t for c, t in zip(shots, starts)}, game))
    f = []
    for i, ((s, cap, beats, skip, fin, fout, _), st, d) in enumerate(zip(shots, starts_in, durs)):
        chain = (f"[{i}:v]trim=start={st + skip:.3f}:duration={d:.3f},setpts=PTS-STARTPTS,scale={width}:{clip_h}:{TV},setsar=1,"
                 f"pad={width}:{height}:0:(oh-ih)/2,fps={FPS},"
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
    # vignette on top, never a tint; then the letterbox bars. The bloom is screened in RGB: in
    # YUV the screen blend also lifts the colour planes and turns the whole picture purple.
    f.append("[cat]eq=contrast=1.05:saturation=1.08,format=gbrp,split[g0][g1];"
             f"[g1]scale=iw/4:ih/4:flags=area,gblur=sigma={3 * k:.2f},scale={width}:{height}:flags=bicubic,eq=brightness=-0.25:contrast=1.3,format=gbrp[bl];"
             f"[g0][bl]blend=all_mode=screen:all_opacity=0.14,format=rgb24,vignette=angle=PI/6,scale={TV},format=yuv420p,"
             f"drawbox=x=0:y=0:w=iw:h={bar}:color=black:t=fill,"
             f"drawbox=x=0:y=ih-{bar}:w=iw:h={bar}:color=black:t=fill,"
             f"fade=t=out:st={total - 2.0:.3f}:d=2.0[vout]")
    f.append(f"[{n}:a]volume={-15 - loudness(bed):.2f}dB,alimiter=limit=0.84:level=false:attack=3:release=80[aout]")
    cmd = (["ffmpeg", "-v", "error", "-y"] + inputs + ["-i", bed, "-filter_complex", ";".join(f),
           "-map", "[vout]", "-map", "[aout]", "-c:v", "libx264", "-preset", "medium", "-crf", "29",
           "-pix_fmt", "yuv420p", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709",
           "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k", "-t", f"{total:.3f}", "-movflags", "+faststart", out])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run(cmd, check=True)
    print(f"{out}: {total:.1f} s, shots at " + ", ".join(f"{s[0]} {t:.1f}" for s, t in zip(shots, starts)))


if __name__ == "__main__":
    main()
