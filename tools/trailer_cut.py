#!/usr/bin/env python3
"""Cuts the trailer's shots (recorded by tools/sh/trailer.sh) into one cinematic video.

Step 590, the third version: it opens on one choreographed duel (tools/trailer_opening.gd), then staged fights in the real game
("Play shots" of tools/trailer.gd) and the game's own films recorded clean (tools/sh/trailer_films.sh). Everything is recorded at
240 or 480 pictures a second and blended down (tools/sh/trailer_blur.sh), so movement has real motion blur.
The cut is built on the beat grid of the owner's track "The Last Chapter" (assets/music/camp_the_last_chapter.ogg,
117.5 BPM): every shot is whole beats, so every cut lands on one, and the track's structure carries the story:
four quiet bars, the drop, the silent break before the bosses, its last bar line for the logo. MUSIC_PARTS picks the
stretches. Picture: 2.39:1 letterbox, a light finish (contrast, bloom, vignette; the approved lighting stays).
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
# The stretches of the track used, in its own beats [from, to). Joins are a multiple of 16 beats apart or of its 8-beat
# phrase, where two bars sound alike. The drop is at 32, the silent break at 156-160, the last bar line at 216.
MUSIC_PARTS = [(16, 88), (136, 184), (200, 228)]
# clip, beats, start (seconds after REC), game sound (dB, RMS; -99 none). Start times sit just after a film's own cut, so
# no shot flashes up for a few frames before the next one.
CUT = [
    # One duel, sixteen beats of quiet and sixteen of fight: it wakes, they walk, they run, they meet on the drop
    ("f_open",         32, 0.00, -99),    # silent; OPENING lays its sounds
    # The same thing in your hands
    ("p_cleave",        4, 0.95, -36),
    ("p_quake",         4, 0.50, -37),
    ("p_burst",         4, 1.25, -38),
    # The realms, and getting about: one runner, the world changing round it
    ("f_run91",         2, 4.60, -41),
    ("f_run91",         2, 8.70, -34),
    ("f_run91",         4, 12.41, -34),
    ("f_hook91",        4, 9.47, -36),
    # Weapons
    ("p_twin",          4, 0.10, -32),
    ("p_shells",        4, 0.95, -33),
    ("p_spear",         4, 0.45, -32),
    ("p_scatter",       4, 0.02, -31),
    # Evolution: one face, four answers
    ("f_evo_pyrefang",  4, 0.64, -30),
    ("f_evo_pyrefang",  4, 12.29, -30),
    ("f_evo_magmaul",   4, 8.40, -28),
    ("f_evo_flarelock", 4, 12.68, -30),
    ("f_evo_ashveil",   4, 12.74, -30),
    # The track's silent break
    ("f_below",         4, 20.30, -24),
    # The bosses, and how they end
    ("rise",            4, 1.40, -28),
    ("f_fin_cindrel",   8, 2.90, -29),
    ("matriarch",       4, 0.75, -28),
    ("f_fin_flarelock", 8, 3.25, -29),
    ("f_fin_pyrefang",  4, 2.30, -29),
    ("f_fin_magmaul",   8, 2.01, -29),
    ("f_duel",          4, 15.63, -29),   # the duel's last leap: ends white
    ("title",          12, 29.40, -99),
]
# The opening's sounds, on its blows: beat, a sound of the game, how loud its loudest moment is (dB).
OPENING = [
    (0.3, "ember_burn_0", -34), (4.0, "war_drum_0", -24), (6.0, "war_drum_1", -23), (8.0, "war_drum_2", -22), (10.0, "war_drum_3", -21),
    (12.0, "whoosh_heavy_0", -25), (13.5, "beast_roar_1", -19),
    (16.0, "parry_0", -15), (16.0, "impact_heavy_0", -13), (18.45, "whoosh_heavy_1", -20),
    (20.0, "hit_longblade_0", -18), (21.0, "hit_longblade_1", -18), (22.0, "hit_longblade_2", -17), (22.0, "impact_heavy_1", -17),
    (24.0, "hit_crush_0", -16), (24.0, "impact_heavy_2", -15), (25.25, "slam_light_0", -21),
    (27.5, "flame_take_0", -18), (27.5, "flash_ignite_0", -18), (29.25, "whoosh_1", -24), (31.0, "whoosh_heavy_2", -20),
]
TITLE_CLIP = "f_hook62"   # behind the logo, dimmed and out of focus
LOGO = os.path.join("site", "media", "evoshard-logo.png")
# words: [first beat, last beat) of the cut. Few, plain, and up long enough to read twice.
CAPTIONS = [
    (32, 40, "FIGHT UP CLOSE"),
    (40, 44, "CHAIN YOUR PARRIES"),
    (44, 56, "FOUR REALMS TO CROSS"),
    (56, 68, "23 WEAPON FAMILIES"),
    (76, 88, "CHOOSE YOUR EVOLUTION"),
    (92, 96, "FACE WHAT WAITS BELOW"),
]
HITS = {16: 0.55, 32: 0.4, 48: 0.25, 72: 0.3, 92: 0.4, 96: 0.5, 136: 0.7}   # beat of the cut: an impact, how loud
RISERS = {16: 0.45, 32: 0.3, 96: 0.5}   # beat it leads into: how loud; four beats long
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
    """MUSIC_PARTS one after another, joined under a short crossfade on the beat."""
    x = int(0.03 * RATE)
    ramp = np.linspace(0, 1, x)
    out = None
    for a, b in MUSIC_PARTS:
        part = decode(MUSIC, MUSIC_OFFSET + a * BEAT, (b - a) * BEAT + 0.03)
        if out is not None:
            part[:, :x] = part[:, :x] * ramp + out[:, -x:] * (1 - ramp)
            part = np.concatenate([out[:, :-x], part], axis=1)
        out = part
    return out[:, :int(total * RATE)]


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
        if c[3] < -90:
            continue
        x = soften(decode(os.path.join(src, c[0] + ".avi"), st + c[2], d + tail))
        m = x.mean(axis=0)
        x = 0.5 * x + 0.5 * m   # narrower, so nothing hard-pans under the music
        x = x * min(1.0, 10 ** (c[3] / 20) / max(np.sqrt((m ** 2).mean()), 1e-5))
        top = 10 ** ((c[3] + 8) / 20)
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


def opening_sound(total):
    """OPENING, laid on the beat: softened like the rest, each at its own level."""
    out = np.zeros((2, int(total * RATE)), np.float32)
    for beat, name, db in OPENING:
        x = soften(decode(os.path.join(ROOT, "assets", "audio", "sfx", name + ".ogg"), 0.0, 2.5))
        hop = RATE // 20
        m = x.mean(axis=0)
        top = max(np.sqrt((m[i:i + hop] ** 2).mean()) for i in range(0, len(m) - hop, hop // 2))
        add(out, x, beat * BEAT, 10 ** (db / 20) / max(top, 1e-5))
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


def music(total, game):
    """The bed: the track, a few hits on the turns of the story, and the game's sound under it."""
    rng = np.random.default_rng(11)
    n = int(total * RATE)
    out = np.zeros((2, n), np.float32)
    track = read_music(total)
    out[:, :track.shape[1]] += track * 0.95
    for beat, gain in HITS.items():
        add(out, boom(rng, 2.4, gain), beat * BEAT)
    for beat, gain in RISERS.items():
        add(out, riser(rng, 4 * BEAT, gain), (beat - 4) * BEAT)
    out += game[:, :n]
    fade = int(2.5 * RATE)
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
    path = lambda name: os.path.join(src, (TITLE_CLIP if name == "title" else name) + ".avi")
    width, clip_h = clip_size(path(CUT[0][0]))
    height = round(width * 9 / 32) * 2   # a window's title bar can trim a few rows: pad, the bars cover it
    k = height / 720.0
    bar = round(BAR * k / 2) * 2
    font = FONT.replace("\\", "/").replace(":", "\\:")   # a Windows drive colon would end the option
    inputs, recs, starts, durs, at = [], [], [], [], 0.0
    for name, beats, start, _ in CUT:
        rec = int(open(path(name)[:-4] + ".rec").read().strip() or 0) / FPS
        d = beats * BEAT
        if rec + start + d > clip_len(path(name)) + 0.05:
            print(f"warning: {name} at {start} runs out of clip")
        inputs += ["-ss", f"{max(0, rec + start):.4f}", "-t", f"{d + 0.5:.4f}", "-i", path(name)]
        recs.append(rec)
        starts.append(at)
        durs.append(d)
        at += d
    total, n = at, len(CUT)
    bed = os.path.join(src, "bed.wav")
    write_wav(bed, music(total, game_sound(CUT, recs, starts, durs, src, total) + opening_sound(total)))
    f = []
    for i, ((name, *_), a, d) in enumerate(zip(CUT, starts, durs)):
        frames = round((a + d) * FPS) - round(a * FPS)   # counted from the start, so the cuts never drift off the beat
        chain = f"[{i}:v]setpts=PTS-STARTPTS,fps={FPS},scale={width}:{clip_h}:{TV},setsar=1,pad={width}:{height}:0:(oh-ih)/2,"
        if name == "title":
            chain += f"gblur=sigma={9 * k:.1f},eq=brightness=-0.16:saturation=0.9,fade=t=in:st=0:d=0.9:color=white,"
        f.append(chain + f"tpad=stop_mode=clone:stop_duration=2,trim=end_frame={frames},setpts=PTS-STARTPTS,format=yuv420p[v{i}]")
    f.append("".join(f"[v{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=0[cat]")
    # the approved lighting look stays as it is (CLAUDE.md): a touch of contrast, a soft bloom, a gentle
    # vignette on top, never a tint; then the letterbox bars. The bloom is screened in RGB: in
    # YUV the screen blend also lifts the colour planes and turns the whole picture purple.
    words = ""
    for a, b, text, *small in CAPTIONS:   # a fourth value is a line of small print under the words
        t0, t1 = a * BEAT + 0.12, b * BEAT - 0.12
        alpha = f"clip(min((t-{t0:.3f})/0.18,({t1:.3f}-t)/0.18),0,1)"
        words += (f"drawtext=fontfile='{font}':text='{esc(track(text))}':fontcolor=white:fontsize={50 * k:.0f}:x=(w-text_w)/2:"
                  f"y=h-{bar}-{(112 if small else 88) * k:.0f}:borderw={2 * k:.0f}:bordercolor=black@0.55:shadowcolor=black@0.6:shadowx=0:shadowy={3 * k:.0f}:"
                  f"alpha='{alpha}':enable='between(t,{t0:.3f},{t1:.3f})',")
        if small:
            words += (f"drawtext=fontfile='{font}':text='{esc(small[0])}':fontcolor=white:fontsize={33 * k:.0f}:x=(w-text_w)/2:"
                      f"y=h-{bar}-{48 * k:.0f}:borderw={1.5 * k:.0f}:bordercolor=black@0.6:shadowcolor=black@0.7:shadowx=0:shadowy={2 * k:.0f}:"
                      f"alpha='{alpha}':enable='between(t,{t0:.3f},{t1:.3f})',")
    f.append("[cat]eq=contrast=1.05:saturation=1.08,format=gbrp,split[g0][g1];"
             f"[g1]scale=iw/4:ih/4:flags=area,gblur=sigma={3 * k:.2f},scale={width}:{height}:flags=bicubic,eq=brightness=-0.25:contrast=1.3,format=gbrp[bl];"
             f"[g0][bl]blend=all_mode=screen:all_opacity=0.14,format=rgb24,vignette=angle=PI/7,scale={TV},format=yuv420p,{words}"
             f"drawbox=x=0:y=0:w=iw:h={bar}:color=black:t=fill,"
             f"drawbox=x=0:y=ih-{bar}:w=iw:h={bar}:color=black:t=fill[pic]")
    logo_at = starts[-1] + 0.15
    f.append(f"[{n}:v]scale={round(width * 0.5)}:-2:flags=lanczos,format=rgba,fade=t=in:st={logo_at:.3f}:d=0.5:alpha=1[logo];"
             f"[pic][logo]overlay=(W-w)/2:(H-h)/2:enable='gte(t,{logo_at:.3f})':shortest=1,"
             f"fade=t=in:st=0:d=0.5,fade=t=out:st={total - 1.2:.3f}:d=1.2,format=yuv420p[vout]")
    f.append(f"[{n + 1}:a]volume={-15 - loudness(bed):.2f}dB,alimiter=limit=0.84:level=false:attack=3:release=80[aout]")
    # Two passes at one size: the bits go where the motion is, and the site can still carry the file (under 30 MiB).
    video = ["-c:v", "libx264", "-preset", "slower", "-b:v", os.environ.get("BITRATE", "2850k"), "-maxrate", "9M", "-bufsize", "12M",
             "-x264-params", "aq-mode=3:aq-strength=0.9",   # dark skies break into blocks first
             "-pix_fmt", "yuv420p", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
             "-passlogfile", os.path.join(src, "x264")]
    head = (["ffmpeg", "-v", "error", "-y"] + inputs + ["-loop", "1", "-framerate", str(FPS), "-t", f"{total:.3f}", "-i", os.path.join(ROOT, LOGO), "-i", bed])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    first = [x for x in f if not x.endswith("[aout]")]
    subprocess.run(head + ["-filter_complex", ";".join(first), "-map", "[vout]"] + video + ["-pass", "1", "-t", f"{total:.3f}", "-f", "null", "-"], check=True)
    subprocess.run(head + ["-filter_complex", ";".join(f), "-map", "[vout]", "-map", "[aout]"] + video
                   + ["-pass", "2", "-c:a", "aac", "-b:a", "192k", "-t", f"{total:.3f}", "-movflags", "+faststart", out], check=True)
    print(f"{out}: {total:.1f} s, shots at " + ", ".join(f"{s[0]} {t:.1f}" for s, t in zip(CUT, starts)))


if __name__ == "__main__":
    main()
