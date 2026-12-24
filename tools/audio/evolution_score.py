#!/usr/bin/env python3
"""The sound tracks of the evolution films (step 502): music and effects mixed to the picture.

    python3 tools/audio/evolution_score.py [hunt] [mountain] [battery] [wick] [--out DIR]

Writes assets/audio/cinematics/<film>_score.ogg (the Music volume) and <film>_fx.ogg (the Effects volume), stereo, 48 kHz.
The times come from the films themselves: every `const NAME := 1.23` in scripts/cinematics/evolution_<film>.gd, so move a beat
there and bake again. Music is synthesised here. Effects are synthesis plus the game's own baked sounds (assets/audio/sfx).
"""
import os
import re
import subprocess
import sys
import types

import numpy as np
from scipy import signal

try:
    import soundfile as sf
except ImportError:   # no soundfile here: ffmpeg (on PATH) reads and writes the files instead
    def _read(path):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", "48000", "-"],
                             capture_output=True, check=True).stdout
        return np.frombuffer(raw, np.float32).astype(float), 48000

    def _write(path, x, sr, **_kind):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", str(x.shape[1]), "-ar", str(sr), "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "5", path], input=x.astype(np.float32).tobytes(), check=True)

    sf = types.ModuleType("soundfile")
    sf.read, sf.write = _read, _write
    sys.modules["soundfile"] = sf   # sfx_forge imports it too

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sfx_forge import ROOT, SR, bp, hp, lp, norm, sat, svf, tt  # noqa: E402

OUT = os.path.join(ROOT, "assets", "audio", "cinematics")
RNG = np.random.default_rng(502)


def beats(film):
    src = open(os.path.join(ROOT, "scripts", "cinematics", "evolution_%s.gd" % film), encoding="utf8").read()
    out = {k: float(v) for k, v in re.findall(r"^const (\w+) := ([\d.]+)", src, re.M)}
    for k, v in re.findall(r"^const (\w+) := \[([\d., ]+)\]", src, re.M):
        out[k] = [float(x) for x in v.split(",")]
    return out


# ---------------------------------------------------------------- a stereo desk

class Track:
    def __init__(self, secs):
        self.x = np.zeros((int(secs * SR), 2))
        self.send = np.zeros_like(self.x)
        self.held = None    # (from, to): the hall is shut off between them, for a silence that is one

    def put(self, sound, at, gain=1.0, pan=0.0, wet=0.25):
        """pan -1 left .. 1 right; `wet` goes to the hall."""
        s = int(max(at, 0.0) * SR)
        if sound.ndim == 1:
            a = (pan + 1) * np.pi / 4
            sound = np.stack([sound * np.cos(a), sound * np.sin(a)], 1) * 1.2
        m = min(len(sound), len(self.x) - s)
        if m > 0:
            self.x[s:s + m] += sound[:m] * gain
            self.send[s:s + m] += sound[:m] * gain * wet
        return self

    def master(self, level, hall=2.6):
        n = int(hall * SR)
        t = tt(n)
        wet = np.zeros_like(self.x)
        for c in range(2):
            ir = RNG.standard_normal(n) * np.exp(-t * 5.2 / hall)
            ir[:int(0.012 * SR)] = 0
            ir = hp(lp(ir, 5200), 160)
            ir /= np.sqrt(np.sum(ir ** 2))
            wet[:, c] = signal.fftconvolve(self.send[:, c], ir)[:len(self.x)]
        if self.held:
            a, b = self.held
            wet *= np.interp(tt(len(wet)), [a, a + 0.18, b - 0.02, b], [1, 0.06, 0.06, 1])[:, None]
        y = hp_st(self.x + wet * 0.85, 26)
        y *= 10 ** (level / 20) / np.sqrt(np.mean(y[np.abs(y).max(1) > 1e-4] ** 2))
        y = np.tanh(y * 0.92) / 0.92 if np.abs(y).max() > 0.9 else y
        y *= min(1.0, 0.94 / np.abs(y).max())
        f = int(0.5 * SR)
        y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f))[:, None] ** 1.5
        return y.astype(np.float32)


def hp_st(x, f):
    return np.stack([hp(x[:, 0], f), hp(x[:, 1], f)], 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def shape(n, a, r):
    """Rises over `a` seconds, falls over the last `r`."""
    e = np.ones(n)
    i, j = min(int(a * SR), n), min(int(r * SR), n)
    e[:i] *= np.sin(np.linspace(0, np.pi / 2, i)) ** 1.5
    e[n - j:] *= np.cos(np.linspace(0, np.pi / 2, j)) ** 1.5
    return e


# ---------------------------------------------------------------- instruments

def strings(notes, secs, a=0.4, r=0.6, bright=(900, 1800), swell=1.0):
    """A bowed section: detuned saws, a slow vibrato, a filter that opens from bright[0] to bright[1]."""
    n = int(secs * SR)
    t = tt(n)
    out = np.zeros((n, 2))
    for m in notes:
        for c in range(2):
            for _ in range(4):
                f = hz(m) * 2 ** (RNG.normal(0, 7) / 1200)
                vib = 1 + 0.0028 * np.sin(2 * np.pi * RNG.uniform(4.6, 5.8) * t + RNG.uniform(0, 6.28)) * np.clip(t / 0.5, 0, 1)
                out[:, c] += signal.sawtooth(2 * np.pi * np.cumsum(f * vib) / SR + RNG.uniform(0, 6.28))
    out /= len(notes) ** 0.6 * 4
    k = np.linspace(0, 1, n)
    for c in range(2):
        dark, light = lp(out[:, c], bright[0]), lp(out[:, c], bright[1])
        out[:, c] = dark * (1 - k) + light * k
    return out * (shape(n, a, r) * ((1 - swell) + swell * k ** 1.4 if swell < 1 else 1))[:, None]


def brass(notes, secs, a=0.06, r=0.5, blare=2600):
    """Low brass: the tone opens with the loudness, so a hard note blares and then settles."""
    n = int(secs * SR)
    t = tt(n)
    e = shape(n, a, r) * (0.62 + 0.38 * np.exp(-t / 0.5))
    out = np.zeros((n, 2))
    for m in notes:
        for c in range(2):
            x = np.zeros(n)
            for _ in range(3):
                f = hz(m) * 2 ** (RNG.normal(0, 5) / 1200) * (1 - 0.012 * np.exp(-t / 0.05))
                x += signal.sawtooth(2 * np.pi * np.cumsum(f) / SR + RNG.uniform(0, 6.28))
            full, dark = lp(x, blare), lp(x, 480)
            out[:, c] += dark + (full - dark) * e ** 2
    out = np.tanh(out / len(notes) ** 0.6 * 0.55)
    return out * e[:, None]


def choir(notes, secs, a=0.5, r=0.8, vowel=((600, 1.0), (1040, 0.55), (2500, 0.18))):
    """Voices on "ah": a soft pulse through three formants."""
    n = int(secs * SR)
    t = tt(n)
    out = np.zeros((n, 2))
    for m in notes:
        for c in range(2):
            for _ in range(3):
                f = hz(m) * 2 ** (RNG.normal(0, 9) / 1200) * (1 + 0.005 * np.sin(2 * np.pi * RNG.uniform(4.8, 6) * t + RNG.uniform(0, 6)))
                ph = 2 * np.pi * np.cumsum(f) / SR + RNG.uniform(0, 6)
                src = sum(np.sin(ph * h) / h for h in range(1, 14))
                out[:, c] += src
    wet = np.zeros_like(out)
    for c in range(2):
        for f, g in vowel:
            wet[:, c] += bp(out[:, c], f * 0.86, f * 1.16, 1) * g
        wet[:, c] += lp(out[:, c], 420) * 0.35
    return wet / len(notes) ** 0.6 * 0.4 * shape(n, a, r)[:, None]


def pluck(m, secs=0.42, bright=2400):
    """A short low string, bowed hard: the running figure."""
    n = int(secs * SR)
    t = tt(n)
    x = sum(signal.sawtooth(2 * np.pi * hz(m) * 2 ** (d / 1200) * t + RNG.uniform(0, 6)) for d in (-6, 0, 7))
    x = lp(x, 500) + (lp(x, bright) - lp(x, 500)) * np.exp(-t / 0.07)
    return x / 3 * np.exp(-t / 0.13) * np.clip(t / 0.006, 0, 1)


def drum(f=62, tau=0.32, skin=0.5, secs=1.1):
    """A big skin drum: a dropping boom, the skin's slap, a little of the shell."""
    n = int(secs * SR)
    t = tt(n)
    ph = 2 * np.pi * np.cumsum(f * (1 + 1.1 * np.exp(-t / 0.028))) / SR
    x = np.sin(ph) * np.exp(-t / tau) + 0.35 * np.sin(ph * 1.59) * np.exp(-t / (tau * 0.45))
    slap = bp(RNG.standard_normal(n), 300, 2400) * np.exp(-t / 0.018)
    return sat(x + slap * skin, 1.7)


def boom(secs=3.2, f=44):
    n = int(secs * SR)
    t = tt(n)
    ph = 2 * np.pi * np.cumsum(f * (0.8 + 2.4 * np.exp(-t / 0.05))) / SR
    x = np.sin(ph) * np.exp(-t / 0.75)
    grit = lp(RNG.standard_normal(n), 900) * np.exp(-t / 0.35) * 0.9
    crack = bp(RNG.standard_normal(n), 900, 7000) * np.exp(-t / 0.03) * 0.5
    return sat(x * 1.2 + grit + crack, 1.8)


def riser(secs, f0=300, f1=5200, tone=None):
    n = int(secs * SR)
    k = np.linspace(0, 1, n)
    x = svf(RNG.standard_normal(n), f0 * (f1 / f0) ** (k ** 1.3), 1.4) * k ** 2.2
    if tone:
        x += 0.25 * np.sin(2 * np.pi * np.cumsum(hz(tone) * 2 ** (k ** 1.6)) / SR) * k ** 2.5
    return x


def suck(x):
    """A sound backwards: the pull just before a hit."""
    return x[::-1].copy()


def bell(m, secs=3.0, soft=1.0):
    n = int(secs * SR)
    t = tt(n)
    x = np.zeros(n)
    for r, g, d in ((1, 1, 1.0), (2.0, 0.5, 0.7), (2.76, 0.28, 0.42), (5.4, 0.12, 0.2)):
        x += g * np.sin(2 * np.pi * hz(m) * r * t) * np.exp(-t / (d * secs * 0.3))
    return x * np.clip(t / 0.004, 0, 1) * soft


def heart(depth=1.0):
    """Lub-dub, felt more than heard."""
    n = int(0.75 * SR)
    t = tt(n)
    x = np.zeros(n)
    for at, f, g in ((0.0, 58, 1.0), (0.24, 72, 0.62)):
        s = t - at
        on = s > 0
        ph = 2 * np.pi * np.cumsum(np.where(on, f / depth ** 0.4 * (1 + 0.8 * np.exp(-np.clip(s, 0, None) / 0.03)), 0)) / SR
        x += on * np.sin(ph) * np.exp(-np.clip(s, 0, None) / (0.085 * depth)) * g
    return sat(lp(x, 260), 2.2)


def drone(m, secs, a=1.2, r=1.0):
    n = int(secs * SR)
    t = tt(n)
    out = np.zeros((n, 2))
    for c in range(2):
        for o, g in ((0, 1.0), (12, 0.45), (19, 0.2)):
            f = hz(m + o) * (1 + 0.0012 * RNG.normal())
            out[:, c] += g * np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * 0.21 * t + c))
        out[:, c] += 0.5 * lp(signal.sawtooth(2 * np.pi * hz(m) * (1 + 0.001 * c) * t), 240)
    return out * shape(n, a, r)[:, None] * 0.5


def howl(secs=1.9, top=560):
    """A wolf's howl, sung by synthesis: it climbs, breaks up a step, holds, and falls away."""
    n = int(secs * SR)
    t = tt(n)
    k = np.linspace(0, 1, n)
    f = np.interp(k, [0, 0.08, 0.20, 0.24, 0.62, 0.86, 1.0], [0.52, 0.66, 0.84, 1.0, 0.97, 0.80, 0.6]) * top
    f = signal.filtfilt(*signal.butter(1, 9, fs=SR), f)
    f *= 1 + 0.011 * np.sin(2 * np.pi * 5.4 * t) * np.clip((k - 0.3) * 3, 0, 1) + 0.004 * lp(RNG.standard_normal(n), 14) * 20
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(g * np.sin(ph * h) for h, g in ((1, 1.0), (2, 0.42), (3, 0.2), (4, 0.1), (5, 0.05)))
    x += 0.22 * bp(RNG.standard_normal(n), 500, 2600) * (0.6 + 0.4 * np.sin(ph))
    e = np.interp(k, [0, 0.05, 0.25, 0.65, 1.0], [0, 0.55, 1.0, 0.85, 0])
    return bp(x, 260, 3600, 1) * e


def sfx(name, v=0, pitch=1.0):
    x, sr = sf.read(os.path.join(ROOT, "assets", "audio", "sfx", "%s_%d.ogg" % (name, v)))
    if x.ndim > 1:
        x = x.mean(1)
    n = int(len(x) * SR / sr / pitch)
    return norm(np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x))


def fire(secs, a=0.4, r=0.6):
    """A steady burn: a low roar with crackle on it."""
    n = int(secs * SR)
    roar = lp(RNG.standard_normal(n), 340) * 2.4 + bp(RNG.standard_normal(n), 400, 1600) * 0.35
    roar *= 0.75 + 0.5 * norm(lp(RNG.standard_normal(n), 7))
    snap = np.zeros(n)
    for i in RNG.integers(0, max(n - 400, 1), int(secs * 26)):
        snap[i:i + 300] += RNG.standard_normal(300) * np.exp(-np.arange(300) / RNG.uniform(12, 60)) * RNG.uniform(0.1, 1)
    return (norm(roar) * 0.7 + hp(snap, 1500) * 0.3) * shape(n, a, r)


def rumble(secs, a=0.5, r=0.6):
    n = int(secs * SR)
    x = lp(RNG.standard_normal(n), 95, 4) * 5 + bp(RNG.standard_normal(n), 120, 420) * 0.35
    return norm(x * (0.8 + 0.5 * norm(lp(RNG.standard_normal(n), 9)))) * shape(n, a, r)


def opening(m, f, b):
    """The films begin the same: a held low note, a heart, and one high bell as the eyes open."""
    m.put(drone(38, 3.6, 0.8, 1.2), 0.0, 0.42)
    m.put(strings([50, 57], 2.9, 1.4, 0.5, (320, 700)), 0.1, 0.20, wet=0.5)
    m.put(bell(81, 2.6), b["WAKE"], 0.16, 0.2, 0.7)
    m.put(bell(86, 2.4), b["WAKE"] + 0.11, 0.10, -0.2, 0.7)
    for at, g in ((0.35, 0.75), (1.2, 0.9)):
        f.put(heart(), at, g, wet=0.1)
    f.put(fire(2.9, 0.8, 0.4), 0.0, 0.07)
    f.put(sfx("ember_lay", 1, 0.8), b["WAKE"] - 0.05, 0.22, wet=0.4)


# ---------------------------------------------------------------- the Hunt: D minor at 128, running, then D major

def hunt(b):
    m, f = Track(b["END"]), Track(b["END"])
    q = 60 / 128
    run, land, name = b["RUN"], b["LAND"], b["NAME"]
    opening(m, f, b)
    # The call: a fifth in the strings, a drum answering, the wolves' breath of fire going round.
    call = b["CALL"]
    m.put(strings([38, 45, 50, 53], run - call + 0.1, 0.5, 0.25, (420, 1500)), call, 0.30, wet=0.45)
    m.put(choir([62, 65, 69], run - call, 0.9, 0.3), call + 0.2, 0.30, wet=0.6)
    for i, g in ((0, 0.8), (2, 0.6), (3, 0.7), (4, 0.85), (4.5, 0.7)):
        m.put(drum(60, 0.36), run - (5 - i) * q, g * 0.55)
    m.put(riser(1.3, 250, 4200), run - 1.3, 0.22)
    f.put(sfx("flash_ignite", 0, 0.8), call, 0.45, -0.3, 0.4)
    for i in range(3):
        f.put(sfx("whoosh_heavy", i, 0.75), call + 0.35 + 0.62 * i, 0.34, (-0.8, 0.8, -0.6)[i], 0.35)
    f.put(fire(run - call + 0.3, 0.3, 0.3), call, 0.14)
    # The run: eighths in the low strings, the drums under them, everything climbing to the leap.
    stop = land - 0.28
    figure = [38, 38, 50, 38, 45, 38, 53, 52, 38, 38, 50, 38, 46, 45, 41, 45]
    i = 0
    while run + i * q / 2 < stop - 0.05:
        at = run + i * q / 2
        k = (at - run) / (stop - run)
        note = figure[i % 16]
        m.put(pluck(note, bright=1500 + 2600 * k), at, 0.42 + 0.16 * k, 0.25 if i % 2 else -0.25, 0.15)
        m.put(pluck(note + 12, bright=1800 + 3000 * k), at, 0.12 + 0.20 * k, -0.4 if i % 2 else 0.4, 0.2)
        if i % 2 == 0 or (k > 0.5):
            m.put(drum(66 if i % 4 else 54, 0.26, 0.7, 0.7), at, (0.62 if i % 4 == 0 else 0.34) * (0.8 + 0.3 * k), 0.15 * (-1) ** i, 0.18)
        if i % 2 == 1:
            m.put(drum(120, 0.09, 1.0, 0.3), at, 0.16 + 0.14 * k, 0.5 * (-1) ** (i // 2), 0.2)
        i += 1
    for at, ch in ((run, [50, 57, 62]), (run + 2 * q, [50, 58, 62]), (run + 4 * q, [53, 60, 65]), (run + 6 * q, [52, 57, 61, 64])):
        m.put(strings(ch, 2 * q + 0.05, 0.05, 0.12, (1100, 2400)), at, 0.30, wet=0.3)
        m.put(brass([ch[0] - 12], 2 * q, 0.05, 0.15, 1500), at, 0.24, wet=0.25)
    m.put(riser(stop - b["JOIN"], 400, 7000, 62), b["JOIN"], 0.30)
    step = 0.27
    at = run + 0.1
    n = 0
    while at < b["LEAP"]:
        f.put(sfx("step_stone", n % 12, 0.8), at, 0.30, 0.25 * (-1) ** n, 0.1)
        for w in (-0.6, 0.6):
            if at < b["JOIN"]:
                f.put(sfx("step_stone", (n + 5) % 12, 0.62), at + 0.09 * (w > 0) + 0.04, 0.16, w, 0.15)
        at += step
        n += 1
    f.put(fire(stop - run, 0.8, 0.05), run + 0.1, 0.20)
    f.put(sfx("comet_whoosh", 0, 0.8), b["JOIN"] - 0.45, 0.6, 0.0, 0.3)
    f.put(sfx("flash_ignite", 2, 0.65), b["JOIN"], 0.75, 0.0, 0.4)
    f.put(sfx("spell_flare", 1, 0.7), b["SWAP"], 0.7, 0.0, 0.4)
    f.put(sfx("whoosh_heavy", 3, 0.6), b["LEAP"], 0.75, 0.0, 0.4)
    # Nothing for a quarter of a second, then the ground.
    m.put(boom(), land, 0.95, wet=0.35)
    m.put(drum(48, 0.6, 0.6, 1.8), land, 0.8)
    m.put(strings([38, 45, 50], 2.2, 0.02, 0.8, (1500, 420)), land, 0.28, wet=0.5)
    f.put(sfx("star_crash", 0, 0.8), land, 0.85, 0.0, 0.35)
    f.put(sfx("slam_heavy", 1, 0.8), land, 0.75, 0.0, 0.3)
    f.put(sfx("rock_crash", 2, 0.9), land + 0.05, 0.35, 0.4, 0.3)
    f.put(fire(name - land + 0.6, 0.02, 1.0), land, 0.20)
    for i in range(3):
        f.put(sfx("ember_lay", i, 0.7), land + 0.55 + 0.4 * i, 0.16, (-0.5, 0.4, -0.2)[i], 0.5)
    # The howl, and the chords that open under it.
    h = b["HOWL"]
    m.put(suck(strings([57, 62], 0.9, 0.05, 0.6, (1400, 600))), h - 0.9, 0.16, wet=0.4)
    m.put(strings([46, 53, 58, 62, 65], 2 * q + 0.3, 0.12, 0.35, (900, 2200)), h, 0.40, wet=0.5)
    m.put(strings([48, 55, 60, 64, 67], 2 * q + 0.12, 0.15, 0.12, (1200, 3200)), h + 2 * q, 0.46, wet=0.5)
    m.put(choir([65, 70, 74], 2 * q + 0.3, 0.2, 0.3), h, 0.40, wet=0.6)
    m.put(choir([67, 72, 76], 2 * q + 0.1, 0.2, 0.1), h + 2 * q, 0.48, wet=0.6)
    for i in range(8):
        m.put(drum(60, 0.3, 0.7, 0.8), h + 2 * q + i * q / 4, 0.16 + 0.06 * i, 0.2 * (-1) ** i)
    m.put(riser(1.6, 300, 6500), name - 1.6, 0.26)
    f.put(howl(), h - 0.05, 0.75, 0.0, 0.75)
    f.put(howl(1.5, 500), h + 0.75, 0.16, -0.8, 0.95)
    f.put(howl(1.4, 610), h + 0.95, 0.13, 0.8, 0.95)
    f.put(sfx("fire_burner", 0, 0.6), h, 0.5, 0.0, 0.4)
    # The name: D major, everyone.
    left = b["END"] - name
    m.put(boom(3.0, 40), name, 0.85, wet=0.35)
    m.put(drum(50, 0.6, 0.8, 1.6), name, 0.8)
    m.put(brass([38, 45, 50, 54, 57], left, 0.03, 1.2, 3200), name, 0.62, wet=0.45)
    m.put(strings([50, 57, 62, 66, 69, 74], left, 0.05, 1.3, (3400, 1500)), name, 0.44, wet=0.5)
    m.put(choir([62, 66, 69, 74], left, 0.08, 1.3), name, 0.46, wet=0.6)
    for i, note in enumerate((74, 78, 81, 86)):
        m.put(bell(note, 2.4), name + 0.05 + 0.11 * i, 0.13, 0.4 * (-1) ** i, 0.7)
    m.put(drum(54, 0.4), name + 2 * q, 0.42)
    m.put(drum(54, 0.5), name + 3 * q, 0.5)
    f.put(sfx("flash_ignite", 3, 0.6), name, 0.7, 0.0, 0.5)
    for i in range(3):
        f.put(sfx("swing_talons", i, 0.75), name + 0.08 + 0.06 * i, 0.55, (-0.5, 0.0, 0.5)[i], 0.3)
    return m.master(-23.3), f.master(-25.3)


# ---------------------------------------------------------------- the Mountain: slow, low, C sharp against D, then D

def mountain(b):
    m, f = Track(b["END"]), Track(b["END"])
    slams, hush, burst, fists, name = b["SLAMS"], b["HUSH"], b["BURST"], b["FISTS"], b["NAME"]
    m.held = f.held = (hush, burst)
    opening(m, f, b)
    crack, eyes, rise = b["CRACK"], b["EYES"], b["RISE"]
    # The ground opens; low strings climb by half steps under a note that doesn't move.
    f.put(rumble(hush - crack + 0.4, 0.3, 0.12), crack - 0.35, 0.55)
    f.put(sfx("slab_crack", 0, 0.7), crack, 0.7, -0.2, 0.4)
    f.put(sfx("rise_crack", 1, 0.7), crack + 0.45, 0.5, 0.4, 0.4)
    f.put(sfx("roof_groan", 0, 0.55), crack + 0.8, 0.7, 0.0, 0.5)
    f.put(sfx("roof_groan", 2, 0.45), crack + 1.5, 0.6, 0.2, 0.5)
    m.put(drone(26, slams[0] - crack + 1.2, 0.6, 0.8), crack, 0.65)
    for i, note in enumerate((38, 39, 40, 41)):
        m.put(strings([note, note + 7], 0.75, 0.25, 0.3, (300 + 120 * i, 800 + 260 * i)), crack + 0.1 + 0.46 * i, 0.26 + 0.05 * i, wet=0.45)
    # Its eyes: a horn as wide as the picture.
    m.put(brass([26, 33, 38, 39], 1.5, 0.10, 0.8, 1500), eyes, 0.85, wet=0.5)
    m.put(drum(42, 0.8, 0.4, 2.0), eyes, 0.9)
    m.put(choir([50, 51, 57], 1.3, 0.25, 0.4, ((420, 1.0), (800, 0.4), (2300, 0.08))), eyes, 0.42, wet=0.7)
    f.put(sfx("beast_roar", 0, 0.42), eyes + 0.05, 0.45, 0.0, 0.7)
    # The rock: five blows, closer each time.
    for i, at in enumerate(slams):
        f.put(sfx("whoosh_heavy", i, 0.8), at - 0.36, 0.40, (0.7, -0.7, 0.5, -0.5, 0.0)[i], 0.2)
        f.put(sfx("rock_crash", i, 0.75 - 0.03 * i), at, 0.85, (0.35, -0.35, 0.25, -0.25, 0.0)[i], 0.25)
        f.put(sfx("slam_heavy", i, 0.75), at, 0.7, 0.0, 0.2)
        m.put(drum(50 - 2 * i, 0.45, 0.7, 1.2), at, 0.72 + 0.06 * i)
        m.put(brass([26, 32 + i, 38 + i], 0.5, 0.02, 0.25, 1700 + 250 * i), at, 0.42 + 0.05 * i, wet=0.3)
    m.put(riser(hush - slams[0], 200, 3600, 50), slams[0], 0.30)
    # Shut: only a heart, slower and much bigger than the one at the start.
    for i, at in enumerate(b["HEARTS"]):
        f.put(heart(1.5), at, 0.62 + 0.25 * i, 0.0, 0.35)
        f.put(sfx("ember_lay", i + 2, 0.5), at + 0.05, 0.14, 0.0, 0.6)
    m.put(drone(26, burst - hush, 0.9, 0.1), hush, 0.16)
    m.put(riser(0.62, 180, 5200), burst - 0.64, 0.42)
    f.put(rumble(0.7, 0.55, 0.04), burst - 0.7, 0.6)
    # Out.
    m.put(boom(3.6, 38), burst, 1.05, wet=0.4)
    m.put(choir([50, 57, 62, 65], 2.4, 0.05, 1.0), burst, 0.55, wet=0.7)
    m.put(brass([26, 38, 45], 1.4, 0.03, 0.8, 2200), burst, 0.52, wet=0.4)
    f.put(sfx("star_crash", 1, 0.6), burst, 0.9, 0.0, 0.35)
    f.put(sfx("core_blast", 0, 0.55), burst, 0.8, 0.0, 0.35)
    for i in range(6):
        f.put(sfx("rock_crash", i % 5, 0.8 + 0.09 * i), burst + 0.35 + 0.17 * i + 0.05 * (i % 2), 0.36 - 0.035 * i, (-0.8, 0.7, -0.4, 0.8, -0.6, 0.3)[i], 0.35)
    f.put(fire(fists - burst, 0.02, 0.7), burst, 0.24)
    # It stands: the same half steps, but now they arrive somewhere.
    for i, ch in enumerate(([38, 45, 50], [40, 47, 52], [41, 48, 53, 57])):
        m.put(strings(ch, 0.75, 0.18, 0.28, (600 + 200 * i, 1400 + 500 * i)), rise + 0.1 + 0.42 * i, 0.32 + 0.05 * i, wet=0.45)
    f.put(sfx("roof_groan", 1, 0.6), rise + 0.1, 0.42, 0.0, 0.4)
    f.put(sfx("beast_roar", 2, 0.6), fists - 0.75, 0.95, 0.0, 0.55)
    f.put(sfx("whoosh_heavy", 2, 0.5), fists - 0.2, 0.7, 0.0, 0.3)
    m.put(riser(0.6, 300, 4200), fists - 0.62, 0.32)
    m.put(boom(3.0, 40), fists, 1.0, wet=0.35)
    m.put(drum(44, 0.7, 0.8, 1.8), fists, 0.95)
    m.put(strings([34, 41, 46, 50, 53], 0.72, 0.03, 0.25, (1600, 2200)), fists + 0.02, 0.38, wet=0.4)
    m.put(strings([36, 43, 48, 52, 55], 0.62, 0.10, 0.12, (1500, 3200)), fists + 0.62, 0.44, wet=0.4)
    m.put(choir([55, 60, 64], 0.7, 0.2, 0.12), fists + 0.55, 0.40, wet=0.6)
    for i in range(6):
        m.put(drum(54, 0.32, 0.7, 0.8), name - 0.6 + 0.1 * i, 0.2 + 0.09 * i, 0.2 * (-1) ** i)
    f.put(sfx("slam_heavy", 0, 0.6), fists, 1.0, 0.0, 0.3)
    f.put(sfx("finish_quake", 0, 0.7), fists, 0.9, 0.0, 0.3)
    f.put(sfx("geyser_burst", 0, 0.7), fists + 0.12, 0.45, -0.5, 0.4)
    f.put(sfx("geyser_burst", 1, 0.62), fists + 0.22, 0.42, 0.5, 0.4)
    f.put(fire(b["END"] - fists, 0.1, 1.0), fists, 0.22)
    # The name: D major in the lowest brass there is.
    left = b["END"] - name
    m.put(boom(3.2, 36), name, 1.0, wet=0.35)
    m.put(drum(42, 0.8, 0.8, 2.0), name, 0.95)
    m.put(brass([26, 33, 38, 42, 45, 50], left, 0.03, 1.2, 2600), name, 0.72, wet=0.45)
    m.put(strings([38, 45, 50, 57, 62, 66], left, 0.05, 1.3, (2600, 1200)), name, 0.42, wet=0.5)
    m.put(choir([50, 57, 62, 66], left, 0.08, 1.3), name, 0.52, wet=0.65)
    m.put(drum(42, 0.7), name + 0.94, 0.55)
    f.put(sfx("slab_crack", 3, 0.6), name, 0.7, 0.0, 0.4)
    f.put(sfx("slam_heavy", 3, 0.55), name, 0.7, 0.0, 0.4)
    return m.master(-24.0), f.master(-25.0)


# ---------------------------------------------------------------- the Battery: a slow march in D minor, a silence, then D major

def snare(g=1.0, secs=0.3):
    """A field drum: a short skin and a longer rattle."""
    n = int(secs * SR)
    t = tt(n)
    x = np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.04) * 0.6 + bp(RNG.standard_normal(n), 1200, 7500) * np.exp(-t / 0.075)
    return sat(x * g, 1.4)


def fuse(secs, a=0.05, r=0.1):
    """A hiss with a spit in it."""
    n = int(secs * SR)
    x = bp(RNG.standard_normal(n), 2600, 9500) * (0.55 + 0.45 * norm(lp(RNG.standard_normal(n), 26)))
    for i in RNG.integers(0, max(n - 400, 1), int(secs * 45)):
        x[i:i + 200] += RNG.standard_normal(200) * np.exp(-np.arange(200) / 30.0) * RNG.uniform(0.3, 1.6)
    return norm(x) * shape(n, a, r)


def whistle(secs, f0, f1):
    """A shell coming down: one thin falling note with air round it."""
    n = int(secs * SR)
    k = np.linspace(0, 1, n)
    f = f0 * (f1 / f0) ** (k ** 1.5)
    x = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 7 * tt(n)))) / SR) * 0.6
    x += svf(RNG.standard_normal(n), f, 5.0) * 0.5
    return norm(x) * k ** 1.6


def cannon(m, f, at, g, pan, i):
    """One of the great guns."""
    m.put(drum(44 - 1.5 * i, 0.5, 0.9, 1.5), at, 0.85 * g, 0.3 * pan)
    f.put(boom(2.6, 46 - 2 * i), at, 0.85 * g, pan, 0.45)
    f.put(sfx("blast_launcher", i, 0.62), at, 0.8 * g, pan, 0.4)
    f.put(sfx("fire_handcannon", i, 0.5), at, 0.6 * g, pan, 0.5)


def battery(b):
    m, f = Track(b["END"]), Track(b["END"])
    guns, lit, fires, hush, hit = b["GUNS"], b["LIT"], b["FIRES"], b["HUSH"], b["HIT"]
    vents, eyes, step, draw, shot_, name = b["VENTS"], b["EYES"], b["STEP"], b["DRAW"], b["SHOT"], b["NAME"]
    m.held = f.held = (hush + 0.3, hit - 0.2)
    side = (0.6, 0.25, -0.25, -0.6)      # the camera looks at them from the front
    opening(m, f, b)
    # The guns come up: stone on stone, and a field drum that starts to march.
    f.put(rumble(1.6, 0.2, 0.5), guns - 0.1, 0.55)
    for i in range(4):
        f.put(sfx("roof_groan", i % 3, 0.6 + 0.05 * i), guns + 0.1 + 0.12 * i, 0.35, side[i], 0.4)
        f.put(sfx("slam_heavy", i, 0.7), guns + 1.12 + 0.07 * i, 0.45, side[i], 0.35)
    m.put(drone(26, fires[0] - guns + 0.6, 0.5, 0.6), guns, 0.45)
    q = (fires[0] - guns) / 8            # eight steps to the first shot
    for i in range(8):
        at = guns + i * q
        k = i / 8
        m.put(drum(52, 0.35, 0.6, 1.0), at, 0.45 + 0.3 * k, 0.0, 0.25)
        for j, g in ((0, 0.8), (0.5, 0.45), (0.75, 0.55)):
            m.put(snare(), at + j * q, g * (0.20 + 0.22 * k), 0.12 * (-1) ** i, 0.25)
        note = (38, 38, 45, 38, 41, 40, 38, 45)[i]
        m.put(pluck(note, 0.5, 1300 + 1500 * k), at, 0.50, -0.2, 0.2)
        m.put(pluck(note + 12, 0.4, 1600 + 2000 * k), at + 0.5 * q, 0.28 + 0.15 * k, 0.25, 0.2)
    for i, ch in enumerate(([38, 45, 50], [38, 46, 50], [41, 48, 53], [45, 49, 52, 57])):
        m.put(strings(ch, 2 * q + 0.08, 0.12, 0.2, (500 + 250 * i, 1300 + 600 * i)), guns + 2 * i * q, 0.26 + 0.05 * i, wet=0.4)
    # The fuse goes round, right to left to right; every gun answers on its own note.
    turn = lit[0] - b["FUSE"]
    hiss = fuse(turn + 0.1)
    k = np.clip(tt(len(hiss)) / turn, 0, 1)
    pan = (np.sin((k - 0.5) * 2 * np.pi) * -0.85 + 1) * np.pi / 4
    f.put(np.stack([hiss * np.cos(pan), hiss * np.sin(pan)], 1), b["FUSE"], 0.42, wet=0.15)
    for i, at in enumerate(lit):
        f.put(sfx("flash_ignite", i, 0.7), at, 0.55, side[i], 0.4)
        f.put(fire(fires[0] - at + 0.4, 0.05, 0.3), at, 0.08)
        m.put(brass([38 + (0, 3, 7, 12)[i], 50 + (0, 3, 7, 12)[i]], fires[0] - at + 0.05, 0.03, 0.12, 1400 + 350 * i), at, 0.26, side[i] * 0.5, 0.35)
    m.put(riser(fires[0] - lit[0], 250, 5200), lit[0], 0.22)
    for i, at in enumerate(fires):
        cannon(m, f, at, 1.0, side[i], i)
        f.put(sfx("comet_whoosh", i % 2, 0.9 + 0.06 * i), at + 0.05, 0.35, side[i], 0.4)
        m.put(brass([26, 38, 45, 50 + i], 0.3, 0.01, 0.2, 2400), at, 0.42, wet=0.35)
    # Quiet: one bell for every star, a heart, and then the whistle.
    for i in range(4):
        m.put(bell((86, 81, 89, 93)[i], 2.2), hush + 0.12 + 0.16 * i, 0.12, side[i], 0.5)
    f.put(heart(1.2), hush + 0.35, 0.6, 0.0, 0.1)
    f.put(heart(1.2), hush + 1.05, 0.75, 0.0, 0.1)
    fall = hit - hush - 0.7
    for i in range(4):
        f.put(whistle(fall, 2300 - 170 * i, 620 - 60 * i), hush + 0.7, 0.20, side[i] * 0.8, 0.1)
    m.put(strings([62, 63, 68, 69], fall, 0.6, 0.02, (500, 3800), 0.2), hush + 0.7, 0.24, wet=0.2)
    m.put(riser(fall, 180, 6500), hush + 0.7, 0.34)
    # All four at once.
    m.put(boom(3.8, 36), hit, 1.1, wet=0.4)
    m.put(drum(42, 0.8, 0.8, 2.0), hit, 0.95)
    m.put(choir([50, 57, 62, 65], 1.5, 0.03, 1.2), hit, 0.45, wet=0.7)
    f.put(sfx("star_crash", 0, 0.65), hit, 1.0, 0.0, 0.4)
    f.put(sfx("core_blast", 0, 0.55), hit, 0.9, 0.0, 0.4)
    f.put(sfx("rock_crash", 1, 0.8), hit + 0.12, 0.4, -0.5, 0.4)
    f.put(sfx("rock_crash", 3, 0.7), hit + 0.25, 0.35, 0.5, 0.4)
    f.put(fire(vents[0] - hit + 1.4, 0.02, 1.2), hit, 0.17)
    # In the smoke: the four notes of the guns again, small, then the eyes.
    m.put(drone(26, step - vents[0] + 0.6, 0.4, 0.5), vents[0] - 0.1, 0.40)
    for i, at in enumerate(vents):
        f.put(sfx("flash_ignite", i, 0.95), at, 0.40, side[i] * 0.7, 0.4)
        m.put(pluck((50, 53, 57, 62)[i], 0.6, 2200), at, 0.45, side[i] * 0.4, 0.4)
        m.put(drum(58, 0.25, 0.6, 0.6), at, 0.30 + 0.05 * i)
    m.put(brass([26, 38, 41, 45], step - eyes + 0.2, 0.05, 0.25, 1500), eyes, 0.50, wet=0.45)
    # It walks: boots, the field drum, one chord that climbs to the shot.
    for i, at in enumerate(np.linspace(step + 0.05, draw - 0.05, 3)):
        f.put(sfx("step_stone", i, 0.6), at, 0.6, 0.15 * (-1) ** i, 0.2)
        f.put(sfx("step_metal", i, 0.7), at, 0.30, 0.15 * (-1) ** i, 0.25)
    n = int(round((shot_ - step) / 0.1625))
    for i in range(n):
        m.put(snare(), step + i * (shot_ - step) / n, (0.34 if i % 4 == 0 else 0.16) + 0.02 * i, 0.1 * (-1) ** i, 0.25)
    m.put(strings([38, 45, 50, 53], draw - step + 0.05, 0.1, 0.1, (800, 1700)), step, 0.34, wet=0.4)
    m.put(strings([45, 49, 52, 57, 61], shot_ - draw - 0.04, 0.08, 0.03, (1200, 3600)), draw, 0.42, wet=0.35)
    m.put(riser(shot_ - draw, 300, 5600), draw, 0.22)
    f.put(sfx("bulwark_clank", 0, 1.15), draw + 0.02, 0.42, 0.2, 0.25)
    f.put(sfx("bulwark_clank", 1, 1.5), draw + 0.24, 0.34, 0.2, 0.25)
    # The shot.
    m.put(boom(2.4, 48), shot_, 0.75, wet=0.35)
    f.put(sfx("fire_handcannon", 0, 0.72), shot_, 1.0, 0.0, 0.4)
    f.put(sfx("blast_launcher", 1, 0.8), shot_, 0.8, 0.0, 0.4)
    f.put(sfx("core_blast", 0, 0.8), shot_ + 0.02, 0.4, 0.0, 0.5)
    for i in range(6):
        m.put(drum(56, 0.3, 0.7, 0.8), name - 0.6 + 0.1 * i, 0.16 + 0.09 * i, 0.2 * (-1) ** i)
        m.put(snare(), name - 0.6 + 0.1 * i, 0.12 + 0.05 * i, 0.0, 0.25)
    # The name: D major, and the guns salute.
    left = b["END"] - name
    m.put(boom(3.2, 38), name, 0.8, wet=0.35)
    m.put(brass([26, 38, 45, 50, 54, 57], left, 0.03, 1.2, 3000), name, 0.68, wet=0.45)
    m.put(strings([38, 50, 57, 62, 66, 69], left, 0.05, 1.3, (3000, 1400)), name, 0.44, wet=0.5)
    m.put(choir([57, 62, 66, 69], left, 0.08, 1.3), name, 0.46, wet=0.6)
    for i in range(4):
        cannon(m, f, name + 0.09 * i, 0.5, side[i], i)
    for i, at in enumerate((0.94, 1.17, 1.41)):
        m.put(drum(50, 0.45, 0.7, 1.2), name + at, 0.40 + 0.06 * i)
        m.put(snare(), name + at, 0.25, 0.0, 0.3)
    f.put(fire(left, 0.1, 1.0), name, 0.16)
    return m.master(-23.6), f.master(-25.0)


# ---------------------------------------------------------------- the Wick: D minor in three, bells and voices, then D major

def gust(secs, f0=1800, f1=220):
    """A breath of wind that puts a flame out: bright, then low, then nothing."""
    n = int(secs * SR)
    k = np.linspace(0, 1, n)
    x = svf(RNG.standard_normal(n), f0 * (f1 / f0) ** (k ** 0.6), 1.1)
    return norm(x) * np.sin(np.pi * k ** 0.32) ** 1.4


def scratch(secs):
    """A claw writing on the air: a hiss in strokes, one for each line of a letter."""
    n = int(secs * SR)
    t = tt(n)
    x = bp(RNG.standard_normal(n), 2200, 6500)
    return norm(x * (0.15 + np.abs(np.sin(np.pi * 9.5 * t + 1.2 * np.sin(2 * np.pi * 1.7 * t))) ** 3)) * shape(n, 0.05, 0.1)


def wick(b):
    m, f = Track(b["END"]), Track(b["END"])
    write, wrote, rings, feed, snuff = b["WRITE"], b["WROTE"], b["RINGS"], b["FEED"], b["SNUFF"]
    spark, catch, hit, eyes, step = b["SPARK"], b["CATCH"], b["HIT"], b["EYES"], b["STEP"]
    lift, cast, pillars, name = b["RAISE"], b["CAST"], b["PILLARS"], b["NAME"]
    m.held = f.held = (snuff + 0.35, catch - 0.05)
    opening(m, f, b)
    # It writes: a bell for every letter, over a low figure in three.
    turn = wrote - write
    hiss = scratch(turn)
    k = tt(len(hiss)) / turn
    pan = (np.sin(k * 2 * np.pi) * -0.7 + 1) * np.pi / 4      # up the left side, down the right
    f.put(np.stack([hiss * np.cos(pan), hiss * np.sin(pan)], 1), write, 0.26, wet=0.3)
    f.put(fire(turn + 0.2, 0.1, 0.3), write, 0.07)
    f.put(sfx("flash_ignite", 0, 1.1), write, 0.35, 0.0, 0.4)
    tune = (74, 77, 81, 80, 77, 74, 76, 82, 81, 77, 76, 73)
    for i, note in enumerate(tune):
        at = write + turn * i / len(tune)
        m.put(bell(note, 1.6), at, 0.10 + 0.006 * i, -0.6 * np.sin(2 * np.pi * i / len(tune)), 0.6)
    m.put(drone(38, feed - write + 0.6, 0.4, 0.5), write, 0.34)
    q = (feed - write) / 15                                    # five bars of three to the fire
    for i in range(15):
        at, g = write + i * q, i / 15
        note = (38, 45, 50, 38, 46, 50, 41, 48, 53, 43, 50, 55, 45, 49, 57)[i]
        m.put(pluck(note, 0.4, 1200 + 1800 * g), at, 0.40 + 0.18 * g, 0.2 * (-1) ** i, 0.25)
        if i % 3 == 0:
            m.put(drum(56, 0.35, 0.4, 1.0), at, 0.34 + 0.3 * g, 0.0, 0.3)
    m.put(choir([62, 65, 69], turn, 0.9, 0.4), write, 0.16, wet=0.7)
    # The others answer: each ring a chord of voices higher than the last.
    for i, at in enumerate(rings):
        ch = ([50, 57, 65], [53, 62, 69], [57, 64, 73])[i]
        m.put(choir(ch, feed + 0.7 - at, 0.05, 0.4), at, 0.26 + 0.05 * i, (-0.3, 0.3, 0.0)[i], 0.7)
        m.put(bell((86, 89, 93)[i], 2.0), at, 0.14, (-0.4, 0.4, 0.0)[i], 0.6)
        m.put(drum(48, 0.5, 0.5, 1.2), at, 0.50 + 0.08 * i, 0.0, 0.35)
        f.put(sfx("spell_quick", i, 0.6 + 0.08 * i), at, 0.38, (-0.4, 0.4, 0.0)[i], 0.45)
        f.put(sfx("flash_ignite", i + 1, 0.75), at, 0.36, (0.4, -0.4, 0.0)[i], 0.45)
    # Everything into the fire: it climbs, burns, and is cut off.
    burn = snuff - feed
    m.put(riser(0.75, 260, 5200, 62), feed, 0.32)
    m.put(strings([50, 57, 62, 65, 69], burn, 0.3, 0.03, (700, 4200), 0.25), feed, 0.80, wet=0.4)
    m.put(choir([62, 65, 69, 74], burn - 0.7, 0.05, 0.04), feed + 0.72, 0.85, wet=0.6)
    m.put(brass([38, 45, 50, 57], burn - 0.7, 0.04, 0.05, 2600), feed + 0.72, 0.36, wet=0.35)
    m.put(boom(2.0, 46), feed + 0.75, 0.6, wet=0.4)
    f.put(sfx("spell_flare", 0, 0.6), feed + 0.1, 0.55, 0.0, 0.4)
    f.put(sfx("flash_blast", 0, 0.7), feed + 0.72, 0.65, 0.0, 0.4)
    f.put(fire(burn, 0.5, 0.03), feed, 0.5)
    f.put(rumble(burn, 0.6, 0.04), feed, 0.26)
    # Out. One long breath, then the thread: a single high string and a drop of a bell.
    wind = gust(0.75)
    k = np.linspace(0, 1, len(wind))
    pan = (0.8 - 1.7 * k + 1) * np.pi / 4     # the way the sparks fly
    f.put(np.stack([wind * np.cos(pan), wind * np.sin(pan)], 1), snuff - 0.12, 0.95, wet=0.35)
    f.put(sfx("whoosh_heavy", 0, 0.7), snuff - 0.1, 0.45, -0.2, 0.3)
    m.put(strings([86], catch - snuff - 0.2, 0.9, 0.3, (900, 2400)), snuff + 0.45, 0.07, wet=0.1)
    f.put(heart(1.3), snuff + 0.75, 0.5, 0.0, 0.05)
    m.put(bell(93, 1.6), spark, 0.13, 0.25, 0.4)
    m.put(bell(88, 1.4), spark + 0.35, 0.09, 0.1, 0.4)
    # The top takes, and the flame runs down: a fuse, a scale that falls with it.
    run = hit - catch
    f.put(sfx("flash_ignite", 2, 1.0), catch, 0.65, 0.05, 0.4)
    f.put(fuse(run, 0.02, 0.03), catch, 0.5, wet=0.2)
    f.put(whistle(run, 1500, 240), catch, 0.18, 0.0, 0.2)
    f.put(fire(run, 0.1, 0.05), catch, 0.22)
    for i, note in enumerate((93, 89, 86, 82, 81, 77, 74, 70, 69, 65, 62, 58)):
        m.put(bell(note, 0.9), catch + run * (i / 12) ** 0.72, 0.13 + 0.012 * i, 0.3 * (-1) ** i, 0.4)
    m.put(riser(run, 200, 6200), catch, 0.34)
    # Alight.
    m.put(boom(3.6, 38), hit, 1.05, wet=0.4)
    m.put(drum(44, 0.8, 0.8, 2.0), hit, 0.85)
    m.put(choir([50, 57, 62, 65], 1.6, 0.03, 1.2), hit, 0.50, wet=0.7)
    f.put(sfx("flash_blast", 1, 0.55), hit, 1.0, 0.0, 0.4)
    f.put(sfx("core_blast", 0, 0.65), hit, 0.75, 0.0, 0.4)
    f.put(fire(step - hit + 0.4, 0.02, 0.9), hit, 0.24)
    # In the smoke: a low pulse; the eyes come with the first letters of its tune, an octave down.
    m.put(drone(26, step - hit, 0.5, 0.5), hit + 0.3, 0.42)
    m.put(strings([38, 45, 53], step - eyes + 0.7, 0.4, 0.3, (400, 1000)), eyes - 0.45, 0.30, wet=0.5)
    for at in (eyes - 0.4, eyes, eyes + 0.4):
        m.put(drum(50, 0.4, 0.5, 1.0), at, 0.42, 0.0, 0.3)
    m.put(bell(62, 2.2), eyes, 0.24, -0.15, 0.6)
    m.put(bell(65, 2.2), eyes + 0.1, 0.20, 0.15, 0.6)
    m.put(brass([26, 38, 45], step - eyes + 0.1, 0.05, 0.25, 1500), eyes, 0.40, wet=0.45)
    # It draws the smoke in, and the staff goes up; the ring writes itself, the whole tune at a run.
    f.put(suck(gust(0.7, 1500, 260)), step - 0.05, 0.55, 0.0, 0.3)
    f.put(sfx("swing_staff", 0, 0.7), lift, 0.45, 0.2, 0.35)
    turn = cast - 0.1 - lift
    f.put(scratch(turn), lift, 0.22, 0.1, 0.35)
    f.put(sfx("flash_ignite", 3, 0.9), lift, 0.38, -0.1, 0.4)
    for i, note in enumerate(tune):
        m.put(bell(note, 1.2), lift + turn * i / len(tune), 0.12 + 0.008 * i, 0.5 * np.sin(2 * np.pi * i / len(tune)), 0.5)
    m.put(strings([38, 50, 57, 62, 65], lift - step + 0.1, 0.2, 0.15, (700, 1500)), step, 0.36, wet=0.45)
    m.put(strings([45, 57, 61, 64, 69, 73], cast - lift - 0.03, 0.1, 0.03, (1000, 4000), 0.4), lift, 0.48, wet=0.4)
    m.put(choir([57, 61, 64, 69], cast - lift - 0.03, 0.2, 0.03), lift, 0.36, wet=0.6)
    m.put(riser(cast - lift, 280, 5800), lift, 0.24)
    # Down: the staff on the stone, and the alley takes, pair after pair, toward you.
    m.put(boom(2.8, 42), cast, 0.95, wet=0.4)
    m.put(drum(46, 0.7, 0.8, 1.6), cast, 0.8)
    f.put(sfx("hit_staff", 0, 0.6), cast, 0.8, 0.0, 0.4)
    f.put(sfx("slam_heavy", 0, 0.8), cast, 0.75, 0.0, 0.4)
    f.put(sfx("bell_hit", 0, 0.8), cast, 0.30, 0.0, 0.5)
    for i, at in enumerate(pillars):
        g = 0.42 + 0.09 * i
        f.put(sfx("flash_blast", i % 3, 0.8 + 0.04 * i), at, g, -0.25 - 0.13 * i, 0.35)
        f.put(sfx("spell_flare", i % 3, 0.75), at + 0.02, g, 0.25 + 0.13 * i, 0.35)
        m.put(drum(58 - 2 * i, 0.4, 0.7, 1.0), at, 0.36 + 0.07 * i, 0.15 * (-1) ** i)
        m.put(brass([38 + (0, 3, 7, 10, 11)[i], 50 + (0, 3, 7, 10, 11)[i]], name - at, 0.02, 0.06, 1600 + 300 * i), at, 0.24, 0.3 * (-1) ** i, 0.35)
    # The name: D major with the open second in it, and the tune once more on top.
    left = b["END"] - name
    m.put(boom(3.2, 38), name, 0.8, wet=0.35)
    m.put(brass([26, 38, 45, 50, 54, 57], left, 0.03, 1.2, 2700), name, 0.56, wet=0.45)
    m.put(strings([38, 50, 57, 62, 64, 66, 69], left, 0.05, 1.3, (3000, 1500)), name, 0.46, wet=0.5)
    m.put(choir([57, 62, 66, 69, 74], left, 0.08, 1.3), name, 0.56, wet=0.65)
    for i, note in enumerate((74, 78, 81, 85, 88, 86)):
        m.put(bell(note, 2.4), name + 0.35 + 0.16 * i, 0.15, 0.4 * (-1) ** i, 0.6)
    f.put(fire(left, 0.05, 1.0), name, 0.30)
    f.put(sfx("flash_blast", 2, 0.7), name, 0.5, 0.0, 0.4)
    return m.master(-23.6), f.master(-25.0)


def main(argv):
    out = OUT
    if "--out" in argv:
        i = argv.index("--out")
        out = argv[i + 1]
        del argv[i:i + 2]
    os.makedirs(out, exist_ok=True)
    for film in argv or ["hunt", "mountain", "battery", "wick"]:
        for part, x in zip(("score", "fx"), {"hunt": hunt, "mountain": mountain, "battery": battery, "wick": wick}[film](beats(film))):
            path = os.path.join(out, "%s_%s.ogg" % (film, part))
            sf.write(path, x, SR, format="OGG", subtype="VORBIS")
            print("%-16s %.1fs  peak %.2f  rms %.1f dB  %d KB" % (os.path.basename(path), len(x) / SR, np.abs(x).max(),
                10 * np.log10(np.mean(x ** 2)), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main(sys.argv[1:])
