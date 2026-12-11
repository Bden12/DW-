#!/usr/bin/env python3
"""ShardFall sound forge (step 50): bakes the core sound effects offline at 48 kHz.

Still synthesised, still no recorded samples (docs/audio/README.md): every sound is built here
from noise, oscillators and filters, like the creature models are built from a Blender script.
Rendering offline lets each sound use DSP that is too slow or too crude in GDScript:
  - proper resonant filters (state-variable, biquad peaks) that sweep while the sound plays;
  - particle synthesis (many tiny resonant clicks) for grass, gravel, sand, bone and debris;
  - modal synthesis with many beating partials for metal, wood and bells;
  - two-contact footsteps (heel, then toe) with a scuff and the body's weight;
  - punch: a pitch-dropping sub thump, soft saturation, a short room tail, loudness matching.

    pip install numpy scipy soundfile
    python3 tools/audio/sfx_forge.py              # bake everything into assets/audio/sfx/
    python3 tools/audio/sfx_forge.py step_grass hit_mace   # only these
    python3 tools/audio/sfx_forge.py --out DIR --wav       # WAVs somewhere else, for listening

Each sound gets VARIANTS seeded variations (name_0.ogg ... name_4.ogg). SfxSynth.stream() plays
the baked file when it exists and falls back to its GDScript recipe otherwise.
"""
import os
import sys
import zlib

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
VARIANTS = 5
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


# ---------------------------------------------------------------- building blocks

def buf(seconds):
    return np.zeros(int(seconds * SR))


def tt(n):
    return np.arange(n) / SR


def add(dst, src, at=0.0, gain=1.0):
    """Mixes src into dst starting at `at` seconds (clipped to dst)."""
    s = int(at * SR)
    if s >= len(dst):
        return dst
    m = min(len(src), len(dst) - s)
    dst[s:s + m] += gain * src[:m]
    return dst


def white(rng, n):
    return rng.standard_normal(n)


def pink(rng, n):
    """Pink-ish noise (Kellet's filter): softer and more natural than white for air and rustle."""
    b, a = [0.049922035, -0.095993537, 0.050612699, -0.004408786], [1, -2.494956002, 2.017265875, -0.522189400]
    y = signal.lfilter(b, a, white(rng, n))
    return y / (np.std(y) + 1e-9)


def env(n, attack=0.001, tau=0.05, hold=0.0):
    """Linear attack, optional hold, exponential decay (tau = time to fall to 1/e)."""
    t = tt(n)
    e = np.exp(-np.maximum(t - attack - hold, 0.0) / tau)
    if attack > 0:
        e *= np.clip(t / attack, 0.0, 1.0)
    return e


def bell(n, peak=0.5, sharp=2.0):
    """A swell that rises to `peak` (share of the length) and falls away: whooshes."""
    x = np.linspace(0, 1, n)
    a = sharp * peak / (1 - peak) if peak < 1 else sharp
    e = (x ** sharp) * ((1 - x) ** a)
    return e / (e.max() + 1e-12)


def sos(kind, f, order=2):
    nyq = SR / 2 * 0.98
    if isinstance(f, (list, tuple)):
        f = [max(20.0, min(x, nyq)) for x in f]
    else:
        f = max(20.0, min(f, nyq))
    return signal.butter(order, f, btype=kind, fs=SR, output="sos")


def lp(x, f, order=2):
    return signal.sosfilt(sos("lowpass", f, order), x)


def hp(x, f, order=2):
    return signal.sosfilt(sos("highpass", f, order), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(sos("bandpass", [lo, hi], order), x)


def peak(x, f, q):
    """A narrow resonance (a ringing filter)."""
    b, a = signal.iirpeak(min(f, SR * 0.45), q, fs=SR)
    return signal.lfilter(b, a, x)


def svf(x, fc, q, mode="band"):
    """Topology-preserving state-variable filter whose cutoff `fc` (array) moves per sample."""
    fc = np.broadcast_to(np.clip(fc, 20.0, SR * 0.45), x.shape)
    g = np.tan(np.pi * fc / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    ic1 = ic2 = 0.0
    out = np.empty_like(x)
    band = mode == "band"
    low = mode == "low"
    for i in range(len(x)):
        v3 = x[i] - ic2
        v1 = a1[i] * ic1 + a2[i] * v3
        v2 = ic2 + a2[i] * ic1 + a3[i] * v3
        ic1 = 2 * v1 - ic1
        ic2 = 2 * v2 - ic2
        out[i] = v1 if band else (v2 if low else x[i] - k * v1 - v2)
    return out


def sat(x, drive):
    """Soft saturation: adds harmonics so low thumps read on small speakers, rounds peaks."""
    if drive <= 0:
        return x
    return np.tanh(drive * x) / np.tanh(drive)


def norm(x, to=1.0):
    m = np.max(np.abs(x))
    return x * (to / m) if m > 0 else x


# ---------------------------------------------------------------- layers

def click(rng, n, bright=4000.0, tau=0.0012, gain=1.0):
    """The transient: a millisecond of bright noise that says *when* contact happened."""
    x = hp(white(rng, n), bright, 2) * env(n, 0.0002, tau)
    return gain * norm(x)


def thump(n, f0, f1, tau, drop=0.012, drive=1.6, gain=1.0):
    """A kick: a sine whose pitch falls fast from f0 to f1, saturated. The weight of a blow."""
    t = tt(n)
    f = f1 + (f0 - f1) * np.exp(-t / drop)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.0008, tau)
    return gain * sat(y, drive)


def noise_burst(rng, n, lo, hi, tau, attack=0.0005, gain=1.0, order=2, src=None):
    x = (src if src is not None else white(rng, n))
    if lo <= 25:
        x = lp(x, hi, order)
    elif hi >= SR * 0.45:
        x = hp(x, lo, order)
    else:
        x = bp(x, lo, hi, order)
    return gain * norm(x * env(n, attack, tau))


def particles(rng, n, start, length, count, f_lo, f_hi, dec_lo, dec_hi, gain=1.0, front=1.6, amp_spread=0.7):
    """Many tiny damped resonant clicks (PhISEM-style): grass, gravel, sand, bone, debris."""
    out = np.zeros(n)
    for _ in range(count):
        at = start + length * rng.random() ** front
        s = int(at * SR)
        if s >= n:
            continue
        f = np.exp(rng.uniform(np.log(f_lo), np.log(f_hi)))
        d = rng.uniform(dec_lo, dec_hi)
        m = min(n - s, int(d * 7 * SR) + 2)
        t = tt(m)
        a = (1 - amp_spread) + amp_spread * rng.random()
        out[s:s + m] += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return gain * norm(out) if count else out


def modal(rng, n, f0, ratios, taus, gains, beat=0.0, strike=0.0006):
    """A struck object: inharmonic partials, each with its own decay; `beat` detunes a twin of
    each partial so metal shimmers instead of beeping."""
    t = tt(n)
    out = np.zeros(n)
    for r, d, g in zip(ratios, taus, gains):
        f = f0 * r
        if f > SR * 0.45:
            continue
        ph = rng.uniform(0, 6.28)
        out += g * np.sin(2 * np.pi * f * t + ph) * np.exp(-t / d)
        if beat:
            out += 0.6 * g * np.sin(2 * np.pi * f * (1 + beat * rng.uniform(0.5, 1.5)) * t + ph) * np.exp(-t / d)
    return out * np.clip(t / strike, 0, 1)


def bubbles(rng, n, start, length, count, f_lo, f_hi, gain=1.0):
    """Water: each bubble is a short sine that rises in pitch as it collapses (Minnaert)."""
    out = np.zeros(n)
    for _ in range(count):
        s = int((start + length * rng.random() ** 1.3) * SR)
        if s >= n:
            continue
        f0 = np.exp(rng.uniform(np.log(f_lo), np.log(f_hi)))
        d = rng.uniform(0.008, 0.03) * (800 / f0) ** 0.5
        m = min(n - s, int(d * 6 * SR) + 2)
        t = tt(m)
        f = f0 * (1 + 4.0 * t / (d * 6))
        out[s:s + m] += rng.uniform(0.4, 1) * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / d) * np.clip(t / 0.0015, 0, 1)
    return gain * norm(out)


def sweep_band(rng, n, f_from, f_to, q, shape, gain=1.0, src=None):
    """Noise through a band filter gliding from f_from to f_to (exponentially), times `shape`."""
    x = src if src is not None else white(rng, n)
    fc = f_from * (f_to / f_from) ** np.linspace(0, 1, n)
    return gain * norm(svf(x, fc, q) * shape)


def room(rng, x, size=0.12, mix=0.12, damp=4500.0):
    """A short, dark room tail (convolution with decaying noise): the hit lives somewhere."""
    m = int(size * 3 * SR)
    ir = lp(white(rng, m), damp, 2) * np.exp(-tt(m) / size)
    ir[: int(0.004 * SR)] = 0.0   # pre-delay keeps the transient clean
    wet = signal.fftconvolve(x, ir)[: len(x)]
    return x + mix * norm(wet, np.max(np.abs(x)))


def finish(x, fade=0.012, hp_f=28.0):
    x = hp(x, hp_f, 2)
    # Trim the silent end, then fade so it never clicks off.
    a = np.abs(x)
    thresh = a.max() * 10 ** (-55 / 20)
    idx = np.nonzero(a > thresh)[0]
    end = min(len(x), (idx[-1] if len(idx) else len(x)) + int(0.01 * SR))
    x = x[:end]
    f = min(int(fade * SR), len(x) // 3)
    x[-f:] *= np.linspace(1, 0, f) ** 2
    return x


# ---------------------------------------------------------------- footsteps
# A step is two contacts: the heel strikes, the sole rolls onto the toe 35-65 ms later (softer).
# Each contact is the surface's own sound; under both, the body's weight and a short scuff.

def _contact(rng, surface, n, amp):
    j = lambda x, a=0.1: x * (1 + rng.uniform(-a, a))
    o = np.zeros(n)
    if surface == "grass":
        add(o, particles(rng, n, 0.0, j(0.07), int(j(34, 0.2)), 2200, 8000, 0.0003, 0.0011, 0.8, front=1.3))
        add(o, noise_burst(rng, n, 2500, 9000, j(0.035), 0.004, 0.45))
        add(o, thump(n, j(140), j(75), 0.02, gain=0.2))
        add(o, noise_burst(rng, n, 300, 1400, 0.012, gain=0.25))
    elif surface == "dirt":
        add(o, thump(n, j(150), j(80), j(0.028), gain=0.7))
        add(o, click(rng, n, 1500, 0.0015, 0.35))
        add(o, noise_burst(rng, n, 400, 2600, j(0.02), gain=0.55))
        add(o, particles(rng, n, 0.002, j(0.04), int(j(14, 0.3)), 900, 4500, 0.0006, 0.002, 0.45))
    elif surface == "stone":
        # A boot heel on rock: a dry "tk", the heel's short knock, a little grit.
        add(o, click(rng, n, 2500, 0.0009, 0.9))
        add(o, modal(rng, n, j(780), [1.0, 1.9, 2.75, 4.1], [0.006, 0.004, 0.003, 0.002], [1, 0.6, 0.4, 0.25]), gain=0.7)
        add(o, noise_burst(rng, n, 1800, 6000, j(0.007), gain=0.5))
        add(o, particles(rng, n, 0.003, j(0.03), int(j(6, 0.4)), 3000, 9000, 0.0003, 0.0008, 0.22))
        add(o, thump(n, j(170), j(95), 0.012, gain=0.15))
    elif surface == "wood":
        # A hollow board: a knock and its low, woody ring.
        add(o, click(rng, n, 1800, 0.0012, 0.6))
        add(o, modal(rng, n, j(165, 0.06), [1.0, 2.24, 3.7, 5.3, 6.9], [0.045, 0.03, 0.02, 0.012, 0.008],
                     [1.0, 0.55, 0.35, 0.2, 0.12], beat=0.004), gain=0.8)
        add(o, noise_burst(rng, n, 500, 2500, 0.01, gain=0.3))
    elif surface == "sand":
        add(o, particles(rng, n, 0.0, j(0.09), int(j(70, 0.2)), 1800, 6500, 0.0002, 0.0007, 0.7, front=1.1, amp_spread=0.9))
        add(o, noise_burst(rng, n, 25, 3500, j(0.04), 0.006, 0.5, src=pink(rng, n)))
        add(o, thump(n, j(120), j(70), 0.02, gain=0.3))
    elif surface == "water":
        add(o, noise_burst(rng, n, 700, 7000, j(0.06), 0.004, 0.7))
        add(o, bubbles(rng, n, 0.01, j(0.12), int(j(9, 0.3)), 450, 2600, 0.6))
        add(o, noise_burst(rng, n, 25, 450, j(0.07), 0.008, 0.6, src=pink(rng, n)))
        add(o, thump(n, j(110), j(65), 0.025, gain=0.3))
    elif surface == "metal":
        # The camp's alloy deck: a bright tap, the plate's hollow thud, a damped inharmonic ring.
        add(o, click(rng, n, 3000, 0.0008, 0.8))
        add(o, thump(n, j(210), j(115), j(0.02), gain=0.55))
        add(o, modal(rng, n, j(430, 0.05), [1.0, 1.59, 2.14, 2.65, 3.16, 3.9, 5.1],
                     [0.06, 0.05, 0.04, 0.035, 0.03, 0.02, 0.015], [1, 0.8, 0.6, 0.5, 0.4, 0.3, 0.2], beat=0.006),
            gain=0.35)
        add(o, modal(rng, n, j(2900, 0.05), [1.0, 1.37], [0.025, 0.018], [1, 0.5]), gain=0.08)
    elif surface == "mire":
        # Mud: a low suck that falls in pitch, slow bubbles, a little pop as the boot pulls free.
        add(o, sweep_band(rng, n, j(1000), j(260), 2.5, env(n, 0.006, j(0.07)), 0.8, src=pink(rng, n)))
        add(o, bubbles(rng, n, 0.02, 0.16, int(j(5, 0.4)), 160, 600, 0.45))
        add(o, thump(n, j(110), j(60), 0.04, gain=0.45))
    return o * amp


def footstep(rng, surface):
    n = int(0.32 * SR)
    o = np.zeros(n)
    heel = 1.0
    toe = rng.uniform(0.42, 0.65)
    gap = rng.uniform(0.035, 0.065)
    add(o, _contact(rng, surface, n, heel))
    add(o, _contact(rng, surface, n, toe), at=gap)
    # Scuff of the sole and the leather of the boot: barely there, but it makes it a *step*.
    if surface not in ("water", "mire"):
        add(o, noise_burst(rng, n, 1500, 6000, 0.018, 0.01, 1.0), at=rng.uniform(0.0, 0.02), gain=0.12)
    add(o, thump(n, rng.uniform(85, 105), 55, 0.025, gain=0.15))
    return sat(norm(o), 1.2)


# ---------------------------------------------------------------- swings

def whoosh(rng, heavy):
    L = rng.uniform(0.40, 0.48) if heavy else rng.uniform(0.26, 0.32)
    n = int(L * SR)
    shape = bell(n, rng.uniform(0.5, 0.62), 2.2 if heavy else 2.8)
    # Air: band-passed pink noise whose pitch rides the speed of the blade (rises, then falls).
    lo, hi = (220, 1100) if heavy else (420, 2200)
    hi *= rng.uniform(0.9, 1.1)
    fc = lo + (hi - lo) * shape
    air = svf(pink(rng, n), fc, 1.1) * shape
    # The edge: a narrower, whistling band an octave up, only near the fastest moment.
    edge = svf(white(rng, n), fc * 2.2, 6.0) * shape ** 2.5
    o = norm(air) + (0.22 if heavy else 0.3) * norm(edge)
    if heavy:
        # Weight: a low rush with a slow flutter, the sound of a big object moving air.
        flutter = 1 + 0.25 * np.sin(2 * np.pi * rng.uniform(16, 24) * tt(n))
        o += 0.55 * norm(lp(pink(rng, n), 260, 2) * shape * flutter)
    return norm(o)


# ---------------------------------------------------------------- hit layers

def crack(rng, n, lo=1200, hi=6000, tau=0.01, drive=2.0):
    x = click(rng, n, hi * 0.6, 0.0008) + norm(bp(white(rng, n), lo, hi, 2) * env(n, 0.0003, tau))
    return norm(sat(norm(x), drive))


def shing(rng, n, f0, tau):
    """Steel ringing as it cuts: noise through narrow resonances, a fast scrape."""
    x = white(rng, n) * env(n, 0.002, tau * 0.4)
    o = np.zeros(n)
    for r, q in zip([1.0, 1.42, 1.97, 2.63], [40, 45, 50, 55]):
        o += peak(x, f0 * r * rng.uniform(0.98, 1.02), q)
    o = norm(o) * env(n, 0.0, tau)
    return norm(o + 0.4 * modal(rng, n, f0 * 1.01, [1.0, 2.71], [tau, tau * 0.6], [1, 0.4], beat=0.003))


def squelch(rng, n, f_from=1300, f_to=380, tau=0.05):
    """Flesh: a wet, falling band of noise."""
    return sweep_band(rng, n, f_from, f_to, 1.8, env(n, 0.002, tau), src=pink(rng, n))


def crunch(rng, n, length=0.03, count=40):
    """Bone and armour giving way: a dense spray of hard little clicks."""
    return particles(rng, n, 0.0, length, count, 1200, 7000, 0.0003, 0.0012, front=1.4)


def boom(rng, n, size=1.0):
    t = tt(n)
    fc = 3500 * np.exp(-t / (0.06 * size)) + 160
    body = svf(pink(rng, n), fc, 0.8, "low") * env(n, 0.003, 0.22 * size)
    o = norm(body) + 0.9 * thump(n, 120, 40, 0.3 * size, 0.02, 2.5)
    o += 0.35 * particles(rng, n, 0.02, 0.35 * size, int(40 * size), 800, 5000, 0.0005, 0.002, front=1.8)
    o += 0.7 * crack(rng, n, 600, 4000, 0.015)
    return norm(o)


def punch(rng, n, f=130, weight=1.0):
    """A fist: a tight, slappy smack and a chesty thump."""
    smack = noise_burst(rng, n, 700, 3200, 0.009, 0.0004)
    return norm(smack * 0.9 + click(rng, n, 2500, 0.0008, 0.5) + thump(n, f * 2, f, 0.05 * weight, 0.008, 2.0))


def sub(n, f=55, tau=0.15, gain=1.0):
    return thump(n, f * 3, f, tau, 0.02, 1.4, gain)


def tail(rng, n, tau=0.12, f=500):
    return noise_burst(rng, n, 25, f, tau, 0.004, src=pink(rng, n))


# ---------------------------------------------------------------- recipes

def hit(rng, name):
    j = lambda x, a=0.07: x * (1 + rng.uniform(-a, a))
    n = int(0.9 * SR)
    o = np.zeros(n)
    k = name
    if k in ("hit_longblade", "hit_slash"):
        add(o, crack(rng, n, 1500, 9000, j(0.012)), gain=1.0)
        add(o, squelch(rng, n, j(1800), j(500), j(0.04)), gain=0.55)
        add(o, shing(rng, n, j(2500, 0.08), j(0.14)), gain=0.55)
        add(o, thump(n, j(240), j(110), j(0.05), gain=0.5))
        add(o, sub(n, j(65), 0.06, 0.2))
    elif k == "hit_twinblades":
        for at, g in ((0.0, 1.0), (j(0.06, 0.15), 0.8)):
            add(o, crack(rng, n, 2000, 8000, j(0.008)), at, 0.7 * g)
            add(o, squelch(rng, n, j(1900), j(600), j(0.025)), at, 0.4 * g)
            add(o, shing(rng, n, j(3300, 0.08), j(0.06)), at, 0.25 * g)
            add(o, thump(n, j(280), j(130), 0.035, gain=0.4 * g), at)
    elif k == "hit_greatblade":
        add(o, crack(rng, n, 900, 5000, j(0.018), 2.5), gain=0.85)
        add(o, squelch(rng, n, j(1100), j(250), j(0.08)), gain=0.6)
        add(o, shing(rng, n, j(1500, 0.08), j(0.2)), gain=0.45)
        add(o, thump(n, j(180), j(60), j(0.1), gain=0.8))
        add(o, sub(n, j(48), 0.16, 0.5))
        add(o, tail(rng, n, 0.15, 400), gain=0.3)
    elif k in ("hit_spear", "hit_pierce"):
        add(o, crack(rng, n, 2200, 8000, j(0.006)), gain=0.7)
        add(o, thump(n, j(320), j(140), j(0.045), gain=0.9))
        add(o, squelch(rng, n, j(2000), j(700), j(0.03)), gain=0.4)
        add(o, modal(rng, n, j(3100), [1.0, 2.6], [0.04, 0.025], [1, 0.4]), gain=0.12)
    elif k == "hit_rapier":
        add(o, crack(rng, n, 3500, 11000, j(0.004)), gain=0.8)
        add(o, thump(n, j(380), j(190), 0.03, gain=0.55))
        add(o, shing(rng, n, j(4300, 0.08), j(0.07)), gain=0.3)
        add(o, squelch(rng, n, j(2400), j(1000), 0.02), gain=0.25)
    elif k == "hit_lance":
        add(o, crack(rng, n, 900, 5000, j(0.015), 2.5), gain=0.85)
        add(o, thump(n, j(220), j(70), j(0.1), gain=1.0))
        add(o, sub(n, j(52), 0.18, 0.6))
        add(o, particles(rng, n, 0.004, 0.05, 28, 900, 4500, 0.0008, 0.003, front=1.5), gain=0.35)   # splinters
        add(o, squelch(rng, n, j(1000), j(300), 0.06), gain=0.4)
    elif k in ("hit_warhammer", "hit_crush"):
        add(o, crack(rng, n, 700, 4500, j(0.02), 3.0), gain=0.85)
        add(o, sub(n, j(44), j(0.26), 1.0))
        add(o, thump(n, j(160), j(70), 0.09, gain=0.7))
        add(o, crunch(rng, n, j(0.04), 55), 0.002, 0.45)
        add(o, particles(rng, n, 0.03, 0.25, 22, 500, 3000, 0.001, 0.004, front=2.0), gain=0.2)   # debris
        add(o, tail(rng, n, 0.2, 350), gain=0.35)
    elif k in ("hit_mace", "hit_blunt"):
        add(o, crack(rng, n, 900, 5500, j(0.014), 2.5), gain=0.8)
        add(o, sub(n, j(58), j(0.16), 0.85))
        add(o, thump(n, j(200), j(85), 0.07, gain=0.6))
        add(o, crunch(rng, n, j(0.03), 35), 0.002, 0.35)
        add(o, modal(rng, n, j(880), [1.0, 1.52, 2.4, 3.3], [0.05, 0.04, 0.03, 0.02], [1, 0.6, 0.4, 0.25], beat=0.005), gain=0.15)
        add(o, tail(rng, n, 0.12, 450), gain=0.25)
    elif k == "hit_flail":
        add(o, crack(rng, n, 900, 5000, j(0.014), 2.5), gain=0.8)
        add(o, sub(n, j(54), j(0.18), 0.85))
        add(o, crunch(rng, n, 0.03, 35), 0.002, 0.3)
        # The chain catching up a moment later: a bright metallic jingle.
        add(o, particles(rng, n, 0.0, 0.12, 14, 2500, 6500, 0.006, 0.02, front=1.2, amp_spread=0.8), j(0.03), 0.22)
        add(o, tail(rng, n, 0.14, 420), gain=0.25)
    elif k in ("hit_gauntlets", "hit_force"):
        add(o, punch(rng, n, j(125), 1.0))
        add(o, squelch(rng, n, j(900), j(350), 0.03), gain=0.25)
    elif k == "hit_talons":
        add(o, punch(rng, n, j(150), 0.7), gain=0.75)
        for i in range(3):
            add(o, sweep_band(rng, n, j(5500), j(2600), 4.0, env(n, 0.001, 0.02)), j(0.004 + 0.014 * i, 0.2), 0.35)
    elif k == "hit_breakers":
        add(o, punch(rng, n, j(105), 1.6))
        add(o, sub(n, j(48), 0.22, 0.85))
        add(o, crunch(rng, n, 0.035, 40), 0.003, 0.35)
        add(o, tail(rng, n, 0.15, 380), gain=0.3)
    elif k in ("hit_handcannon", "hit_shot"):
        add(o, crack(rng, n, 1500, 9000, j(0.008), 2.5), gain=0.85)
        add(o, thump(n, j(260), j(110), j(0.05), gain=0.8))
        add(o, particles(rng, n, 0.003, 0.06, 14, 1500, 6000, 0.0005, 0.002), gain=0.3)
        add(o, squelch(rng, n, j(1500), j(500), 0.03), gain=0.3)
    elif k == "hit_rifle":
        add(o, crack(rng, n, 2500, 12000, j(0.005), 3.0), gain=0.9)
        add(o, thump(n, j(320), j(150), 0.04, gain=0.7))
        add(o, sweep_band(rng, n, j(6000), j(2500), 3.0, env(n, 0.001, 0.025)), gain=0.25)   # the round's whip
        add(o, particles(rng, n, 0.002, 0.04, 10, 2000, 7000, 0.0004, 0.0015), gain=0.25)
    elif k == "hit_scattergun":
        for i in range(int(j(8, 0.25))):
            add(o, crack(rng, n, 1500, 8000, 0.005), rng.uniform(0, 0.03), rng.uniform(0.25, 0.5))
        add(o, thump(n, j(220), j(90), 0.06, gain=0.85))
        add(o, sub(n, 60, 0.1, 0.4))
    elif k == "hit_launcher":
        add(o, boom(rng, n, j(1.0, 0.1)))
    elif k == "hit_lobber":
        add(o, boom(rng, n, j(0.75, 0.1)), gain=0.85)
        add(o, bubbles(rng, n, 0.01, 0.12, 8, 600, 2200), gain=0.2)   # the flask's contents
        add(o, particles(rng, n, 0.0, 0.03, 18, 3000, 8000, 0.003, 0.01), gain=0.25)   # glass
    elif k == "hit_burner":
        t = tt(n)
        add(o, svf(pink(rng, n), 300 + 2500 * env(n, 0.02, 0.12), 0.9, "low") * env(n, 0.015, 0.18), gain=1.0)
        add(o, thump(n, j(140), j(55), 0.12, 0.03, gain=0.7))
        add(o, particles(rng, n, 0.01, 0.4, 45, 1500, 7000, 0.0003, 0.0012, front=1.6), gain=0.4)   # crackle
    # ---- the second, quieter layer: what was struck
    elif k == "impact_flesh":
        add(o, squelch(rng, n, j(1100), j(320), j(0.05)), gain=0.9)
        add(o, thump(n, j(150), j(75), 0.05, gain=0.6))
    elif k == "impact_shell":
        add(o, click(rng, n, 3000, 0.0008, 0.7))
        add(o, modal(rng, n, j(640), [1.0, 1.73, 2.45, 3.6], [0.03, 0.022, 0.015, 0.01], [1, 0.7, 0.45, 0.3], beat=0.01), gain=0.7)
        add(o, crunch(rng, n, 0.025, 22), 0.001, 0.4)
    elif k == "impact_spirit":
        # Aether: a glassy shimmer and a breath, no flesh.
        add(o, particles(rng, n, 0.0, 0.12, 16, 2500, 8000, 0.015, 0.05, front=1.3, amp_spread=0.8), gain=0.5)
        add(o, sweep_band(rng, n, j(3000), j(900), 2.0, env(n, 0.01, 0.12)), gain=0.5)
        add(o, modal(rng, n, j(1320), [1.0, 2.0, 3.01], [0.15, 0.1, 0.06], [1, 0.5, 0.25], beat=0.003), gain=0.25)
    elif k == "impact_earth":
        add(o, crack(rng, n, 800, 4000, 0.012), gain=0.6)
        add(o, thump(n, j(130), j(60), 0.08, gain=0.8))
        add(o, particles(rng, n, 0.004, 0.18, 30, 600, 3500, 0.001, 0.004, front=2.0), gain=0.45)
    elif k == "impact_heavy":
        # Charged blows and finishers: the floor drops out.
        add(o, sub(n, j(40), j(0.32), 1.0))
        add(o, tail(rng, n, 0.25, 260), 0.005, 0.5)
        add(o, crack(rng, n, 500, 2500, 0.02, 2.5), gain=0.35)
    # ---- defence and outcomes
    elif k == "block":
        # A shield taking it: a dull clank, the plate's ring, the guard's thud.
        add(o, click(rng, n, 2500, 0.001, 0.8))
        add(o, thump(n, j(200), j(100), 0.05, gain=0.8))
        add(o, modal(rng, n, j(560, 0.05), [1.0, 1.48, 2.06, 2.71, 3.4, 4.3], [0.09, 0.07, 0.05, 0.04, 0.03, 0.02],
                     [1, 0.8, 0.6, 0.45, 0.3, 0.2], beat=0.008), gain=0.45)
        add(o, noise_burst(rng, n, 1500, 5000, 0.015), gain=0.3)
    elif k == "parry":
        # A perfect deflection should feel like a reward: a hard crack, then a clear bell of steel.
        add(o, crack(rng, n, 2000, 10000, 0.008, 3.0), gain=0.9)
        add(o, modal(rng, n, j(1180, 0.03), [1.0, 2.0, 2.41, 2.99, 3.93, 5.2, 6.7],
                     [0.6, 0.45, 0.35, 0.3, 0.2, 0.12, 0.08], [1, 0.45, 0.6, 0.3, 0.25, 0.15, 0.1], beat=0.0025), gain=0.55)
        add(o, shing(rng, n, j(3600), 0.15), gain=0.25)
        add(o, thump(n, 240, 110, 0.05, gain=0.6))
    elif k == "crit_ring":
        # A bright little reward on top of the hit: a tink and a sparkle that rises.
        add(o, modal(rng, n, j(1760, 0.03), [1.0, 2.0, 2.76, 3.0, 4.2], [0.35, 0.22, 0.15, 0.12, 0.07],
                     [1, 0.5, 0.35, 0.25, 0.15], beat=0.002), gain=0.7)
        add(o, particles(rng, n, 0.02, 0.15, 12, 4000, 10000, 0.01, 0.03, front=0.8, amp_spread=0.6), gain=0.3)
        add(o, click(rng, n, 5000, 0.0006, 0.4))
    elif k == "hurt":
        # You got hit: heavier and duller than your own blows, a muffled body blow.
        add(o, thump(n, j(170), j(60), j(0.1), gain=1.0))
        add(o, noise_burst(rng, n, 180, 1300, j(0.04), gain=0.6))
        add(o, crack(rng, n, 600, 2200, 0.01, 2.0), gain=0.45)
        add(o, sub(n, 50, 0.14, 0.5))
    elif k == "kill":
        # The creature breaks apart into shards: a deep drop, then glass falling away.
        add(o, sub(n, j(46), 0.25, 1.0))
        add(o, crack(rng, n, 800, 5000, 0.015, 2.5), gain=0.6)
        add(o, particles(rng, n, 0.015, 0.4, 36, 2000, 7500, 0.01, 0.06, front=1.7, amp_spread=0.8), gain=0.4)
        add(o, sweep_band(rng, n, 2500, 500, 1.5, env(n, 0.02, 0.18), src=pink(rng, n)), gain=0.35)
    else:
        raise KeyError(name)
    return o


# ---------------------------------------------------------------- the list
# name -> (kind, target loudness: peak short-term RMS in dBFS, matched so the mix in game holds)
STEPS = ["grass", "dirt", "stone", "wood", "sand", "water", "metal", "mire"]
HITS = ["hit_longblade", "hit_twinblades", "hit_greatblade", "hit_spear", "hit_rapier", "hit_lance",
        "hit_warhammer", "hit_mace", "hit_flail", "hit_gauntlets", "hit_talons", "hit_breakers",
        "hit_handcannon", "hit_rifle", "hit_scattergun", "hit_launcher", "hit_lobber", "hit_burner",
        "hit_slash", "hit_blunt", "hit_shot", "hit_pierce", "hit_crush", "hit_force",
        "impact_flesh", "impact_shell", "impact_spirit", "impact_earth", "impact_heavy"]
OTHER = ["block", "parry", "crit_ring", "hurt", "kill"]
SOUNDS = ["step_" + s for s in STEPS] + ["whoosh", "whoosh_heavy"] + HITS + OTHER

# Loudness of the old GDScript recipe for each sound (peak 50 ms RMS in dBFS, mean of the
# variants), so the in-game mix as tuned still holds. Hits and their layers sit HOT dB above it.
OLD_LOUD = {"step_grass": -12.8, "step_dirt": -13.2, "step_stone": -14.9, "step_wood": -10.4, "step_sand": -18.4, "step_water": -11.4, "step_metal": -14.0, "step_mire": -12.3, "whoosh": -9.2, "whoosh_heavy": -9.6, "hit_longblade": -11.4, "hit_twinblades": -12.2, "hit_greatblade": -9.0, "hit_spear": -9.6, "hit_rapier": -12.6, "hit_lance": -8.2, "hit_warhammer": -7.9, "hit_mace": -8.4, "hit_flail": -8.2, "hit_gauntlets": -8.9, "hit_talons": -10.0, "hit_breakers": -8.2, "hit_handcannon": -9.5, "hit_rifle": -10.8, "hit_scattergun": -8.6, "hit_launcher": -8.2, "hit_lobber": -7.5, "hit_burner": -8.8, "hit_slash": -10.4, "hit_blunt": -7.8, "hit_shot": -9.8, "hit_pierce": -11.4, "hit_crush": -7.2, "hit_force": -9.1, "impact_flesh": -8.4, "impact_shell": -10.1, "impact_spirit": -10.8, "impact_earth": -6.6, "impact_heavy": -6.0, "block": -9.4, "parry": -9.8, "crit_ring": -8.4, "hurt": -8.0, "kill": -6.3}
HOT = 1.5


def short_rms_db(x, win=0.05):
    w = int(win * SR)
    if len(x) < w:
        w = len(x)
    p = np.convolve(x * x, np.ones(w) / w, mode="valid")
    return 10 * np.log10(p.max() + 1e-12)


def render(name, variant):
    rng = np.random.default_rng(zlib.crc32(name.encode()) * 31 + variant * 7919 + 17)
    if name.startswith("step_"):
        x = footstep(rng, name[5:])
    elif name in ("whoosh", "whoosh_heavy"):
        x = whoosh(rng, name == "whoosh_heavy")
    else:
        x = hit(rng, name)
        x = sat(norm(x), 1.3)
        x = room(rng, x, 0.09 if name.startswith(("hit", "impact")) else 0.14, 0.1)
    x = finish(x)
    # Loudness match, then a peak ceiling (soft-clip anything over it rather than squash it all).
    target = OLD_LOUD[name] + (HOT if name.startswith(("hit", "impact", "kill", "parry")) else 0.0)
    x *= 10 ** ((target - short_rms_db(x)) / 20)
    over = np.max(np.abs(x))
    if over > 0.97:
        x = 0.97 * np.tanh(x / 0.97)
    return x.astype(np.float32)


def main(argv):
    out, wav, names = OUT, False, []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--out":
            out = argv[i + 1]; i += 1
        elif a == "--wav":
            wav = True
        else:
            names.append(a)
        i += 1
    names = names or SOUNDS
    os.makedirs(out, exist_ok=True)
    for name in names:
        for v in range(VARIANTS):
            x = render(name, v)
            path = os.path.join(out, "%s_%d.%s" % (name, v, "wav" if wav else "ogg"))
            if wav:
                sf.write(path, x, SR, subtype="PCM_16")
            else:
                sf.write(path, x, SR, format="OGG", subtype="VORBIS")
        print("%-16s %.2fs  peak %.2f  rms %.1f dB" % (name, len(x) / SR, np.max(np.abs(x)), short_rms_db(x)))


if __name__ == "__main__":
    main(sys.argv[1:])
