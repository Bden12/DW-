#!/usr/bin/env python3
"""EvoShard sound forge (step 50): bakes the core sound effects offline at 48 kHz.

Still synthesised, still no recorded samples (docs/audio/README.md): every sound is built here
from noise, oscillators and filters, like the creature models are built from a Blender script.
Round 2 (docs/audio/README.md §1c): a swing per melee family, a firing sound and blast per gun,
a distinct hit per family (light weapons high, heavy low, each with a signature layer), and
creature footsteps (pads and claws, not boots).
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

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import foley  # noqa: E402  (recordings layered with this file's synthesis)

FOLEY = os.environ.get("SF_FOLEY", "1") == "1"   # 0 = the pure synthesis of steps 50-52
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



# ---------------------------------------------------------------- shared layers (round 2)

def grunt(rng, n, f0=330.0, length=0.13):
    """A small creature's 'hff!': a buzzy voice falling in pitch through two vowel formants."""
    m = int(length * SR); t = tt(m)
    f = f0 * (1 - 0.4 * t / length)
    ph = 2 * np.pi * np.cumsum(f) / SR
    voice = sum(np.sin(k * ph) / k for k in range(1, int(4000 / f0)))
    voice = voice * env(m, 0.008, length * 0.45) + 0.3 * pink(rng, m) * env(m, 0.004, 0.03)
    o = norm(peak(voice, 600 * rng.uniform(0.9, 1.1), 5) + 0.7 * peak(voice, 1150 * rng.uniform(0.9, 1.1), 6)
             + 0.3 * peak(voice, 2600, 8))
    out = np.zeros(n); out[:m] = o
    return out


def jit(rng):
    return lambda x, a=0.07: x * (1 + rng.uniform(-a, a))


def nwave(n, length=0.0005, gain=1.0):
    """A supersonic bullet's shock: a sharp rise, a straight fall through zero, a snap back."""
    o = np.zeros(n)
    m = max(4, int(length * SR))
    o[:m] = np.linspace(1, -1, m)
    return gain * hp(o, 900, 2) / (np.max(np.abs(hp(o, 900, 2))) + 1e-9)


def clack(rng, n, f0, tau=0.008):
    """A hard mechanical part hitting its stop: a click and a short, bright, metallic knock."""
    return norm(click(rng, n, 3000, 0.0006) + 0.8 * modal(rng, n, f0, [1.0, 2.31, 3.17, 4.6], [tau, tau * .7, tau * .5, tau * .3], [1, .6, .4, .2]))


def ring(rng, n, f0, tau, beat=0.003):
    """Steel ringing on after the cut: the signature of a blade."""
    return modal(rng, n, f0, [1.0, 2.76, 5.40], [tau, tau * 0.55, tau * 0.3], [1, 0.45, 0.2], beat=beat)


def tear(rng, n, f_from, f_to, tau, q=2.5):
    """Flesh parting under an edge: a wet band of noise that glides (down for a slice, up for a rake)."""
    return sweep_band(rng, n, f_from, f_to, q, env(n, 0.001, tau), src=pink(rng, n))


def hollow(rng, n, f, q, tau):
    """A resonant pop (a spear driving in, a bottle, a tube): noise through one narrow body."""
    return norm(peak(white(rng, n) * env(n, 0.0004, tau * 0.25), f, q) * env(n, 0.0, tau))


def echo(x, delays_gains, damp=3000.0):
    """Slapback reflections (a shot outdoors comes back off the hills)."""
    o = x.copy()
    for d, g in delays_gains:
        s = int(d * SR)
        if s < len(x):
            o[s:] += g * lp(x, damp, 2)[: len(x) - s]
    return o


def pad(rng, n, weight=1.0, f=150):
    """A creature's padded foot meeting the ground: a soft, low 'pff'."""
    return norm(thump(n, f, f * 0.5, 0.02 * weight, 0.008, 1.2) + 0.5 * noise_burst(rng, n, 25, 700, 0.014, 0.002, src=pink(rng, n)))


def claws(rng, n, f_lo, f_hi, count, spread=0.012, dec=(0.0006, 0.0016)):
    """Claws ticking down a moment apart, each a tiny bright ping."""
    o = np.zeros(n)
    for i in range(count):
        s = int(rng.uniform(0, spread) * SR)
        f = np.exp(rng.uniform(np.log(f_lo), np.log(f_hi)))
        d = rng.uniform(*dec)
        m = min(n - s, int(d * 8 * SR))
        t = tt(m)
        o[s:s + m] += rng.uniform(0.5, 1) * (np.sin(2 * np.pi * f * t) * np.exp(-t / d) + 0.4 * hp(white(rng, m), 4000) * np.exp(-t / 0.0004))
    return norm(o)


# ---------------------------------------------------------------- footsteps (creatures), round 3
# You are the creature (GDD 02): no boots. Round 3 (README §1d): no two steps start the same.
# Each step picks how its foot lands (a soft roll, claws first, flat, or a scuff into it), how
# hard, how far apart the paws come down (and sometimes a third settling), a tilt of its
# colour, a body-foley brush of fur or scales, and the surface's afterlife. 12 variants a surface.

STEP_VARIANTS = 12


def _pad(rng, n, weight, f, attack):
    x = norm(thump(n, f, f * 0.5, 0.02 * weight, 0.008, 1.2) + 0.5 * noise_burst(rng, n, 25, 700, 0.014, 0.002, src=pink(rng, n)))
    return x * np.clip(tt(n) / max(attack, 1e-4), 0, 1)


def _wade(rng, n, amp):
    """A paw breaking shallow water: a cavity 'bloop', a spray of droplets, a slosh."""
    j = jit(rng)
    o = np.zeros(n)
    m = int(0.12 * SR); t = tt(m); f0 = j(330, .2)
    bloop = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.9 * t / 0.05)) / SR) * env(m, 0.002, j(0.025))
    add(o, bloop, 0.0, 0.55)
    add(o, particles(rng, n, 0.002, j(0.07), int(j(45, .3)), 1500, 7500, 0.0003, 0.0011, front=1.5, amp_spread=0.9), 0.0, 0.45)
    add(o, noise_burst(rng, n, 2500, 12000, j(0.02), 0.002), 0.0, 0.12)
    add(o, noise_burst(rng, n, 25, 520, j(0.12), j(0.015), src=pink(rng, n)), 0.0, 0.45)
    add(o, bubbles(rng, n, 0.02, 0.15, int(j(6, .4)), 600, 2000), 0.0, 0.28)
    return o * amp


def _deck(rng, n, amp, attack):
    """The camp's alloy grating: a dull hollow 'dunk', a short rattle of the plate (fresh partials
    every step, so it never beeps), dry claw ticks."""
    j = jit(rng)
    o = np.zeros(n)
    add(o, thump(n, j(170), j(105), j(0.025), gain=0.6) * np.clip(tt(n) / attack, 0, 1))
    add(o, hollow(rng, n, j(380, .1), 4.0, 0.04), 0.0, 0.45)
    k = 10
    ratios = np.sort(rng.uniform(1.0, 7.0, k)); taus = rng.uniform(0.008, 0.035, k); gains = rng.uniform(0.2, 1.0, k) / ratios ** 0.5
    add(o, modal(rng, n, j(600, .15), ratios, taus, gains), 0.0, 0.22)
    add(o, claws(rng, n, 3500, 7000, int(rng.integers(2, 4)), dec=(0.0004, 0.001)), j(0.003), 0.35)
    return o * amp


def _contact(rng, surface, n, amp, attack=0.001, claw_off=0.003):
    """One paw: `attack` is how softly it rolls in; claws land claw_off later (negative: first)."""
    j = jit(rng)
    o = np.zeros(n)
    ca = 0.0 if claw_off < 0 else claw_off     # when the claws land
    pd = -claw_off if claw_off < 0 else 0.0    # when the pad lands
    if surface == "grass":
        add(o, _pad(rng, n, 1.0, j(140, .15), attack), pd, 0.5)
        add(o, sweep_band(rng, n, j(5200), j(2600), 1.4, env(n, j(0.012) + attack, j(0.045))), 0.0, 0.6)
        add(o, particles(rng, n, 0.004, 0.03, int(j(7, .3)), 1500, 4500, 0.0004, 0.001), 0.0, 0.12)
    elif surface == "dirt":
        add(o, _pad(rng, n, 1.1, j(130, .15), attack), pd, 0.75)
        add(o, particles(rng, n, 0.002, j(0.03), int(j(14, .3)), 1000, 5000, 0.0004, 0.0014, front=1.3), 0.0, 0.35)
        add(o, noise_burst(rng, n, 25, j(1600, .2), j(0.018), 0.002 + attack, src=pink(rng, n)), 0.0, 0.35)
    elif surface == "stone":
        add(o, _pad(rng, n, 0.8, j(170, .15), attack), pd, 0.55)
        add(o, noise_burst(rng, n, 500, 2200, 0.005, attack), pd, 0.22)
        add(o, claws(rng, n, 3000, 6500, int(rng.integers(1, 4))), ca, j(0.55, .3))
        add(o, particles(rng, n, 0.006, 0.03, int(rng.integers(2, 7)), 3000, 8000, 0.0003, 0.0007), 0.0, 0.12)
    elif surface == "wood":
        add(o, _pad(rng, n, 0.9, j(150, .15), attack), pd, 0.5)
        add(o, modal(rng, n, j(150, 0.1), [1.0, 2.24, 3.7, 5.3], [0.05, 0.03, 0.02, 0.012],
                     [1.0, 0.5, 0.3, 0.15], beat=0.004), pd, 0.55)
        add(o, claws(rng, n, 2000, 4200, int(rng.integers(1, 4)), dec=(0.0008, 0.002)), ca, j(0.4, .3))
    elif surface == "sand":
        add(o, particles(rng, n, 0.0, j(0.08), int(j(110, .2)), 1500, 7000, 0.0002, 0.0006, front=0.8, amp_spread=0.9), 0.0, 0.55)
        add(o, noise_burst(rng, n, 25, 3000, j(0.04), j(0.014) + attack, src=pink(rng, n)), 0.0, 0.45)
        add(o, _pad(rng, n, 0.8, j(120), attack), pd, 0.3)
    elif surface == "water":
        add(o, _wade(rng, n, 1.0))
        add(o, _pad(rng, n, 0.8, 120, attack), pd, 0.15)
    elif surface == "metal":
        add(o, _deck(rng, n, 1.0, attack))
    elif surface == "mire":
        add(o, sweep_band(rng, n, j(1000), j(240), 2.5, env(n, 0.006 + attack, j(0.07)), src=pink(rng, n)), 0.0, 0.8)
        add(o, bubbles(rng, n, 0.02, 0.14, int(j(5, .4)), 160, 600), 0.0, 0.4)
        add(o, _pad(rng, n, 1.2, 100, attack), pd, 0.4)
    return o * amp


HARD = ("stone", "wood", "metal")


def footstep(rng, surface):
    n = int(0.7 * SR)
    o = np.zeros(n)
    style = rng.choice(["roll", "claws", "flat", "scuff"], p=[0.35, 0.25, 0.25, 0.15])
    if style == "claws" and surface not in HARD:
        style = "roll"
    attack = {"roll": rng.uniform(0.003, 0.009), "claws": 0.0008, "flat": 0.0006, "scuff": 0.002}[style]
    claw_off = -rng.uniform(0.004, 0.012) if style == "claws" else rng.uniform(0.001, 0.008)
    t0 = 0.0
    if style == "scuff":   # the paw slides a little before it plants
        bright = {"metal": 3500, "stone": 3000, "wood": 2200}.get(surface, 1800)
        add(o, noise_burst(rng, n, bright * 0.5, bright * 2.5, rng.uniform(0.012, 0.022), rng.uniform(0.006, 0.012)), 0.0, 0.18)
        t0 = rng.uniform(0.015, 0.03)
    hard = rng.uniform(0.75, 1.0)
    add(o, _contact(rng, surface, n, hard, attack, claw_off), t0)
    gap = rng.uniform(0.03, 0.09)
    add(o, _contact(rng, surface, n, hard * rng.uniform(0.3, 0.65), rng.uniform(0.001, 0.008), rng.uniform(-0.006, 0.008)), t0 + gap)
    if rng.random() < 0.3:   # a third paw settling
        add(o, _contact(rng, surface, n, hard * rng.uniform(0.12, 0.28), 0.004, 0.004), t0 + gap + rng.uniform(0.03, 0.07))
    # Body foley: fur or scales brushing as the weight shifts.
    add(o, sweep_band(rng, n, rng.uniform(1500, 2500), rng.uniform(3500, 5500), 1.2, bell(n, 0.12, 1.5) * (tt(n) < 0.15)), 0.0, rng.uniform(0.05, 0.12))
    add(o, thump(n, rng.uniform(85, 110), 55, 0.025, gain=0.12 * hard), t0)
    # Afterlife: what the ground does once the foot has gone.
    if surface == "water":
        pull = t0 + rng.uniform(0.17, 0.27)                                     # the paw lifts, water pours off
        add(o, noise_burst(rng, n, 400, 2000, rng.uniform(0.06, 0.1), 0.025), pull, 0.22)
        add(o, bubbles(rng, n, 0.0, 0.1, int(rng.integers(3, 7)), 300, 900), pull, 0.22)
        for _ in range(int(rng.integers(1, 4))):                                # drips plink back
            m = int(0.06 * SR); tm = tt(m); f = rng.uniform(1200, 3000)
            pl = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.6 * tm / 0.03)) / SR) * env(m, 0.001, rng.uniform(0.008, 0.016))
            add(o, pl, pull + rng.uniform(0.08, 0.3), rng.uniform(0.1, 0.22))
    elif surface == "mire":
        m = int(0.05 * SR); t = tt(m)
        pop = np.sin(2 * np.pi * np.cumsum(220 + 500 * t / t[-1]) / SR) * np.exp(-t / 0.012)
        add(o, pop + 0.4 * lp(white(rng, m), 1500) * np.exp(-t / 0.01), t0 + rng.uniform(0.13, 0.2), 0.45)
    elif surface == "sand":
        add(o, particles(rng, n, 0.0, 0.18, 18, 2500, 8000, 0.0002, 0.0005, front=1.0), t0 + rng.uniform(0.09, 0.13), 0.12)
    elif surface == "wood" and rng.random() < 0.35:
        m = int(0.16 * SR)
        cr = svf(white(rng, m) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * rng.uniform(28, 45) * tt(m)))),
                 np.linspace(rng.uniform(500, 700), rng.uniform(800, 1100), m), 14.0) * bell(m, 0.4, 1.5)
        add(o, norm(cr), t0 + rng.uniform(0.03, 0.07), 0.18)
    elif surface == "grass" and rng.random() < 0.5:
        add(o, sweep_band(rng, n, 2500, 4500, 1.4, env(n, 0.02, 0.04)), t0 + rng.uniform(0.09, 0.14), 0.18)
    elif surface == "metal" and rng.random() < 0.35:                            # a loose panel rattles
        for i in range(int(rng.integers(2, 4))):
            add(o, clack(rng, n, rng.uniform(700, 1100), 0.006), t0 + 0.03 + i * rng.uniform(0.02, 0.03), 0.15 / (i + 1))
    # Tilt the step's colour a little brighter or duller.
    o = o + rng.uniform(-0.35, 0.35) * hp(o, 2500, 1)
    return sat(norm(o), 1.15)


# ---------------------------------------------------------------- swings: every family its own

def _swing(rng, L, lo, hi, q=1.1, peak_at=0.55, sharp=2.6, edge=0.25, edge_mult=2.2, edge_q=6.0,
           low=0.0, flutter=0.0, rising=False):
    n = int(L * SR)
    shape = bell(n, peak_at, sharp)
    if rising:   # a thrust: builds to the end, then stops
        shape = np.linspace(0, 1, n) ** sharp * env(n, 0, 1e9)
        shape *= np.clip((1 - np.linspace(0, 1, n)) / 0.12, 0, 1)
    fc = lo + (hi - lo) * shape
    o = norm(svf(pink(rng, n), fc, q) * shape)
    if edge:
        o += edge * norm(svf(white(rng, n), fc * edge_mult, edge_q) * shape ** 2.5)
    if low:
        fl = 1 + (0.3 * np.sin(2 * np.pi * flutter * tt(n)) if flutter else 0)
        o += low * norm(lp(pink(rng, n), 240, 2) * shape * fl)
    return norm(o)


def swing(rng, family):
    j = jit(rng)
    f = family
    if f == "rapier":            # a thin, fast whistle
        o = _swing(rng, j(0.16), 900, j(4300), 1.5, 0.45, 3.5, 0.55, 2.0, 9.0)
    elif f == "twinblades":      # two quick light cuts
        n = int(0.32 * SR); o = np.zeros(n)
        add(o, _swing(rng, j(0.14), 700, j(3600), 1.3, 0.5, 3.0, 0.35))
        add(o, _swing(rng, j(0.14), 800, j(3900), 1.3, 0.5, 3.0, 0.35), j(0.08, .15), 0.85)
    elif f == "longblade":       # a clean swoosh, a breath of steel at its fastest
        o = _swing(rng, j(0.27), 450, j(2400), 1.1, 0.55, 2.8, 0.3)
        add(o, ring(rng, len(o), j(2600), 0.05) * bell(len(o), 0.55, 6), gain=0.06)
    elif f == "greatblade":      # a deep rush of air with a low rumble under it
        o = _swing(rng, j(0.5), 170, j(950), 0.9, 0.58, 2.2, 0.12, 2.0, 5.0, 0.65, j(13))
    elif f == "spear":           # a forward "fwip"
        o = _swing(rng, j(0.17), 500, j(2900), 1.4, sharp=2.0, edge=0.25, rising=True)
    elif f == "lance":           # a heavy drive forward
        o = _swing(rng, j(0.3), 250, j(1400), 1.1, sharp=1.8, edge=0.12, low=0.45, rising=True)
    elif f == "warhammer":       # a slow, dull, heavy rush that flutters
        o = _swing(rng, j(0.52), 130, j(650), 0.9, 0.62, 2.0, 0.0, low=0.8, flutter=j(9))
    elif f == "mace":
        o = _swing(rng, j(0.36), 220, j(1100), 1.0, 0.58, 2.4, 0.08, low=0.5, flutter=j(12))
    elif f == "flail":           # the chain whirling round twice and the head coming through
        n = int(0.55 * SR); o = np.zeros(n)
        rate = j(7.5)
        whirl = (0.5 + 0.5 * np.sin(2 * np.pi * rate * tt(n) - 1.6)) ** 2 * bell(n, 0.65, 1.6)
        add(o, norm(svf(pink(rng, n), 300 + 1200 * whirl, 1.2) * whirl))
        add(o, particles(rng, n, 0.0, 0.5, 26, 2500, 6500, 0.004, 0.012, front=1.0, amp_spread=0.8), gain=0.18)
    elif f == "gauntlets":       # a short punch through the air, the leather creaking with it
        o = _swing(rng, j(0.14), 300, j(1500), 1.1, 0.6, 2.6, 0.0)
        add(o, noise_burst(rng, len(o), 200, 900, 0.02, 0.004), 0.0, 0.25)
    elif f == "talons":          # a thin, ripping swipe
        o = _swing(rng, j(0.2), 1200, j(5000), 1.6, 0.5, 3.2, 0.3, 1.8, 8.0)
    elif f == "breakers":
        o = _swing(rng, j(0.3), 200, j(900), 1.0, 0.6, 2.4, 0.0, low=0.55, flutter=j(11))
    elif f == "staff":           # step 528: a long wooden rush with the crystal's thin glass note bending as it passes
        o = _swing(rng, j(0.42), 260, j(1500), 1.0, 0.56, 2.3, 0.16, 2.6, 7.0, 0.4, j(10))
        n = len(o)
        f0 = j(1240, .04)
        glide = f0 * (1 + 0.1 * bell(n, 0.56, 3.0))
        note = np.sin(2 * np.pi * np.cumsum(glide) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(glide * 2.76) / SR)
        add(o, note * bell(n, 0.6, 3.5), gain=0.1)
    elif f == "wand":            # step 535: a wrist's flick and the bolt leaving: airy, a small rounded note that falls away
        o = _swing(rng, j(0.15), 500, j(2100), 1.0, 0.45, 2.8, 0.1)
        n = int(0.28 * SR); o = np.pad(o, (0, max(0, n - len(o)))); n = len(o)
        f0 = j(780, .03) * (1 - 0.3 * np.clip(tt(n) / 0.16, 0, 1))
        add(o, np.sin(2 * np.pi * np.cumsum(f0) / SR) * env(n, 0.006, j(0.045)), 0.05, 0.34)
        add(o, noise_burst(rng, n, 900, 3200, 0.02, 0.004), 0.05, 0.25)
    else:
        raise KeyError(family)
    return o


def whoosh(rng, heavy):
    """The generic swing (enemies' lunges and the player's dodge use it)."""
    j = jit(rng)
    if heavy:
        return _swing(rng, j(0.45), 220, j(1100), 1.0, 0.56, 2.2, 0.22, 2.2, 6.0, 0.55, j(20))
    return _swing(rng, j(0.29), 420, j(2200), 1.1, 0.56, 2.8, 0.3)


# ---------------------------------------------------------------- firing: every gun its own

def fire(rng, family):
    j = jit(rng)
    n = int(1.1 * SR)
    o = np.zeros(n)
    if family == "handcannon":
        # A heavy revolver: the hammer clicks, a snappy boom, a short slap back.
        add(o, clack(rng, n, j(2600), 0.004), 0.0, 0.25)
        t0 = j(0.018, .2)
        add(o, crack(rng, n, 900, 7000, 0.006, 3.0), t0, 0.9)
        add(o, thump(n, j(200), j(70), j(0.07), 0.012, 3.0), t0, 1.0)
        add(o, noise_burst(rng, n, 25, 1400, j(0.06), 0.002, src=pink(rng, n)), t0, 0.6)
        o = echo(o, [(j(0.11), 0.22), (j(0.2), 0.1)], 2000)
    elif family == "rifle":
        # Round 3: the crack alone was thin. Now a crack over a solid mid "pow" (the weight is in
        # 250-1500 Hz, not the sub), one clear slap back, and a chunky two-part bolt with a spring.
        add(o, nwave(n, 0.0004), 0.0, 0.8)
        add(o, crack(rng, n, 1200, 9000, 0.006, 2.5), 0.0, 0.7)
        add(o, thump(n, j(240), j(75), j(0.07), 0.01, 3.0), 0.001, 1.0)
        add(o, noise_burst(rng, n, 250, 1500, j(0.035), 0.001), 0.001, 0.6)
        add(o, noise_burst(rng, n, 400, 2500, j(0.25), 0.01), 0.004, 0.15)
        o = echo(o, [(j(0.14), 0.2), (j(0.3), 0.08)], 3000)
        b = j(0.38)
        add(o, noise_burst(rng, n, 900, 3500, 0.012, 0.002), b, 0.12)
        add(o, clack(rng, n, j(1300), 0.012), b + 0.005, 0.4)                    # bolt back
        add(o, sweep_band(rng, n, 3000, 5200, 8.0, env(n, 0.002, 0.015)), b + 0.03, 0.06)   # the spring
        add(o, clack(rng, n, j(1700), 0.01), b + j(0.09), 0.5)                   # and home
    elif family == "scattergun":
        # Wide and bassy: a big boom, a dense hiss of the charge, a long low tail, the pump racking.
        add(o, crack(rng, n, 600, 5000, 0.012, 3.5), 0.0, 0.9)
        add(o, thump(n, j(150), j(42), j(0.14), 0.02, 3.5), 0.0, 1.0)
        add(o, noise_burst(rng, n, 25, 2600, j(0.08), 0.002, src=pink(rng, n)), 0.0, 0.8)
        add(o, noise_burst(rng, n, 2000, 9000, 0.025), 0.0, 0.35)
        add(o, noise_burst(rng, n, 25, 700, j(0.3), 0.02, src=pink(rng, n)), 0.01, 0.35)
        r = j(0.48)
        add(o, noise_burst(rng, n, 800, 3500, 0.03, 0.01), r, 0.15)
        add(o, clack(rng, n, j(1400), 0.012), r + 0.03, 0.4)
        add(o, clack(rng, n, j(1900), 0.01), r + j(0.13), 0.45)
    elif family == "launcher":
        # A tube "thoomp", then the round hissing away.
        add(o, thump(n, j(130), j(55), j(0.1), 0.02, 2.5), 0.0, 1.0)
        add(o, hollow(rng, n, j(180), 5.0, 0.06), 0.0, 0.6)
        add(o, noise_burst(rng, n, 25, 900, 0.05, 0.004, src=pink(rng, n)), 0.0, 0.5)
        m = int(0.7 * SR)
        hiss = svf(white(rng, m), np.linspace(j(4500), j(1800), m), 2.0) * env(m, 0.03, 0.3)
        hiss *= 1 + 0.3 * lp(white(rng, m), 30, 1) / 3
        add(o, norm(hiss), 0.03, 0.4)
    elif family == "lobber":
        # A hollow pop as the flask leaves, a tumbling whirr, the fuse fizzing.
        add(o, hollow(rng, n, j(320), 7.0, 0.05), 0.0, 1.0)
        add(o, thump(n, j(180), j(110), 0.03, gain=0.5))
        m = int(0.4 * SR)
        tumble = (0.5 + 0.5 * np.sin(2 * np.pi * j(11) * tt(m))) * env(m, 0.02, 0.15)
        add(o, norm(bp(pink(rng, m), 500, 1600) * tumble), 0.02, 0.3)
        add(o, particles(rng, n, 0.0, 0.45, 40, 4000, 10000, 0.0002, 0.0005, front=1.0), 0.03, 0.18)
    elif family == "burner":
        # Gas catching: a soft "fwump" that opens up, then a flickering roar.
        m = int(0.8 * SR)
        fc = 250 + 3000 * (1 - np.exp(-tt(m) / 0.03))
        body = svf(pink(rng, m), fc, 0.8, "low") * env(m, 0.025, 0.28)
        flick = 1 + 0.5 * lp(white(rng, m), 25, 1) / 2
        add(o, norm(body * flick), 0.0, 1.0)
        add(o, thump(n, j(110), j(55), 0.07, 0.02, 2.0), 0.0, 0.6)
        add(o, particles(rng, n, 0.05, 0.6, 40, 1500, 7000, 0.0003, 0.001, front=1.4), 0.0, 0.25)
    else:
        raise KeyError(family)
    return o


def blast(rng, family):
    """The round going off where it lands (the explosion itself; each target also gets its hit)."""
    j = jit(rng)
    n = int(1.5 * SR)
    o = np.zeros(n)
    if family == "launcher":
        add(o, crack(rng, n, 500, 4500, 0.02, 3.0), 0.0, 0.8)
        add(o, thump(n, j(110), j(34), j(0.42), 0.03, 3.0), 0.0, 1.0)
        t = tt(n)
        body = svf(pink(rng, n), 3800 * np.exp(-t / 0.09) + 140, 0.8, "low") * env(n, 0.004, j(0.35))
        add(o, norm(body), 0.0, 0.85)
        add(o, particles(rng, n, 0.08, 0.9, 50, 500, 4000, 0.0008, 0.004, front=1.8), 0.0, 0.25)   # debris falling
        add(o, noise_burst(rng, n, 25, 200, 0.6, 0.05, src=pink(rng, n)), 0.0, 0.35)              # rumble
    elif family == "lobber":
        add(o, crack(rng, n, 1000, 7000, 0.01, 2.5), 0.0, 0.7)
        add(o, thump(n, j(150), j(55), j(0.16), 0.015, 2.5), 0.0, 0.8)
        add(o, particles(rng, n, 0.0, 0.35, 40, 2500, 9000, 0.006, 0.03, front=1.6, amp_spread=0.8), 0.0, 0.45)  # glass
        add(o, noise_burst(rng, n, 800, 6000, 0.06, 0.003), 0.0, 0.4)                                            # splash
        add(o, bubbles(rng, n, 0.02, 0.25, 12, 500, 2000), 0.0, 0.25)
        add(o, noise_burst(rng, n, 4000, 23000, 0.35, 0.05), 0.05, 0.12)                                         # fizz
    else:
        raise KeyError(family)
    return o


# ---------------------------------------------------------------- hits: every family its own
# Light weapons live high, heavy ones low; each has a signature layer (see README §1c).

def hit(rng, name):
    j = jit(rng)
    n = int(1.0 * SR)
    o = np.zeros(n)
    k = name
    if k == "hit_rapier":
        add(o, click(rng, n, 6000, 0.0005, 1.0))
        add(o, noise_burst(rng, n, 3000, 10000, 0.005), 0.0, 0.6)
        add(o, modal(rng, n, j(4600), [1.0, 2.7], [0.07, 0.04], [1, .4], beat=0.002), 0.0, 0.25)   # the needle rings
        add(o, thump(n, j(420), j(260), 0.02, gain=0.35))
        add(o, tear(rng, n, j(1800), j(4000), 0.02), j(0.045), 0.25)                                # drawn back out
    elif k == "hit_twinblades":
        for at, g in ((0.0, 1.0), (j(0.055, .15), 0.85)):
            add(o, crack(rng, n, 2200, 10000, 0.005), at, 0.6 * g)
            add(o, tear(rng, n, j(6000), j(2500), j(0.025)), at, 0.55 * g)
            add(o, ring(rng, n, j(3300, .05), 0.08), at, 0.15 * g)
            add(o, thump(n, j(320), j(170), 0.025, gain=0.3 * g), at)
    elif k in ("hit_longblade", "hit_slash"):
        add(o, crack(rng, n, 1500, 9000, j(0.008)), 0.0, 0.8)
        add(o, tear(rng, n, j(4500), j(1200), j(0.045)), 0.0, 0.7)
        add(o, ring(rng, n, j(2400, .06), j(0.28)), 0.002, 0.3)                                     # the blade sings on
        add(o, thump(n, j(230), j(110), j(0.05), gain=0.55))
    elif k == "hit_greatblade":
        add(o, crack(rng, n, 800, 4500, j(0.016), 2.8), 0.0, 0.8)
        add(o, thump(n, j(160), j(48), j(0.13), 0.015, 2.8), 0.0, 1.0)
        add(o, tear(rng, n, j(2200), j(400), j(0.08)), 0.0, 0.55)
        add(o, crunch(rng, n, 0.035, 40), 0.004, 0.35)
        add(o, modal(rng, n, j(640), [1.0, 2.21, 3.4], [0.45, 0.3, 0.18], [1, .5, .3], beat=0.004), 0.003, 0.18)   # a low steel groan
        add(o, tail(rng, n, 0.18, 380), 0.0, 0.3)
    elif k in ("hit_spear", "hit_pierce"):
        add(o, click(rng, n, 3500, 0.0006, 0.6))
        add(o, hollow(rng, n, j(270), 6.0, j(0.035)), 0.0, 0.9)                                    # the "thuk"
        add(o, thump(n, j(300), j(150), 0.035, gain=0.6))
        add(o, tear(rng, n, j(900), j(2200), 0.025, 3.0), j(0.07), 0.35)                             # pulled back out
    elif k == "hit_lance":
        add(o, crack(rng, n, 900, 5000, 0.014, 2.5), 0.0, 0.7)
        add(o, hollow(rng, n, j(170), 5.0, 0.06), 0.0, 0.9)
        add(o, thump(n, j(200), j(55), j(0.11), 0.015, 2.5), 0.0, 0.9)
        add(o, particles(rng, n, 0.004, 0.06, 30, 900, 4500, 0.0008, 0.003, front=1.5), 0.0, 0.35)  # splinters
        add(o, tail(rng, n, 0.15, 400), 0.0, 0.25)
    elif k in ("hit_mace", "hit_blunt"):
        add(o, crack(rng, n, 1000, 6000, j(0.012), 2.5), 0.0, 0.8)
        add(o, modal(rng, n, j(900), [1.0, 1.52, 2.4, 3.3], [0.09, 0.07, 0.05, 0.03], [1, .7, .45, .3], beat=0.006), 0.0, 0.3)  # studs clank
        add(o, thump(n, j(180), j(60), j(0.1), 0.012, 2.5), 0.0, 0.9)
        add(o, crunch(rng, n, j(0.03), 40), 0.002, 0.4)
    elif k in ("hit_warhammer", "hit_crush"):
        add(o, crack(rng, n, 600, 3500, j(0.02), 3.0), 0.0, 0.7)
        add(o, thump(n, j(120), j(36), j(0.32), 0.025, 3.2), 0.0, 1.0)
        add(o, crunch(rng, n, j(0.05), 60), 0.002, 0.5)
        add(o, particles(rng, n, 0.04, 0.4, 30, 500, 3000, 0.001, 0.004, front=2.0), 0.0, 0.25)     # debris
        add(o, tail(rng, n, 0.3, 260), 0.0, 0.4)
    elif k == "hit_flail":
        add(o, crack(rng, n, 900, 5000, 0.014, 2.5), 0.0, 0.75)
        add(o, thump(n, j(150), j(50), j(0.16), 0.015, 2.8), 0.0, 0.9)
        add(o, crunch(rng, n, 0.03, 35), 0.002, 0.35)
        for at in (j(0.02), j(0.11)):                                                               # the chain lands after
            add(o, particles(rng, n, 0.0, 0.07, 14, 2800, 6500, 0.006, 0.02, front=1.0, amp_spread=0.8), at, 0.38)
    elif k in ("hit_gauntlets", "hit_force"):
        add(o, noise_burst(rng, n, 1000, 4500, 0.005, 0.0003), 0.0, 0.9)                             # the slap
        add(o, hollow(rng, n, j(900), 3.0, 0.02), 0.0, 0.5)                                          # leather "pap"
        add(o, modal(rng, n, j(2200), [1.0, 2.6], [0.025, 0.015], [1, .4]), 0.001, 0.18)             # knuckle plate clinks
        add(o, thump(n, j(150), j(80), j(0.05), 0.008, 2.2), 0.0, 0.85)
    elif k == "hit_talons":
        for i in range(3):                                                                           # three claws rake through
            add(o, tear(rng, n, j(2500), j(7000), 0.014, 3.0), i * j(0.012, .3), 0.5)
        add(o, click(rng, n, 4000, 0.0006, 0.4))
        add(o, thump(n, j(260), j(140), 0.03, gain=0.4))
    elif k == "hit_breakers":
        add(o, crack(rng, n, 700, 3500, 0.015, 3.0), 0.0, 0.7)
        add(o, thump(n, j(115), j(42), j(0.17), 0.02, 3.2), 0.0, 1.0)                                # the whump
        add(o, particles(rng, n, 0.002, 0.05, 40, 600, 3000, 0.0008, 0.003, front=1.4), 0.0, 0.4)    # stone fist grinding
        add(o, tail(rng, n, 0.15, 350), 0.0, 0.3)
    elif k == "hit_staff":                                                                           # step 528: wood, then glass
        add(o, crack(rng, n, 900, 5000, j(0.011), 2.4), 0.0, 0.7)
        add(o, hollow(rng, n, j(340), 5.0, j(0.04)), 0.0, 0.8)                                       # the haft's knock
        add(o, thump(n, j(230), j(105), j(0.06), 0.012, 2.0), 0.0, 0.42)
        add(o, modal(rng, n, j(1240, .04), [1.0, 2.76, 4.1], [0.2, 0.11, 0.06], [1, .45, .25], beat=0.004), 0.006, 0.34)
    elif k == "finish_burst":                                                                        # the foot driven in, light going out
        add(o, crack(rng, n, 700, 4000, j(0.015), 2.6), 0.0, 0.6)
        add(o, thump(n, j(160), j(58), j(0.13), 0.02, 2.4), 0.0, 0.45)
        add(o, hollow(rng, n, j(300), 5.0, 0.07), 0.0, 0.7)
        add(o, sweep_band(rng, n, j(500), j(3800), 1.6, env(n, 0.03, j(0.13))), 0.015, 0.5)          # the ring racing out
        for i, r in enumerate((1.0, 1.5, 2.25)):                                                     # three crystal notes a breath apart
            add(o, modal(rng, n, j(830, .02) * r, [1.0, 2.76], [0.32, 0.14], [1, .3], beat=0.003), 0.02 + 0.035 * i, 0.3)
        add(o, particles(rng, n, 0.05, 0.4, 26, 2600, 8000, 0.006, 0.03, front=1.6, amp_spread=0.8), 0.0, 0.2)
        add(o, tail(rng, n, 0.25, 320), 0.0, 0.3)
    elif k == "hit_wand":                                                                            # step 535: light bursting: a soft pop, a chip of glass
        add(o, noise_burst(rng, n, 500, 3000, j(0.012), 0.0006), 0.0, 0.7)
        add(o, hollow(rng, n, j(560), 4.0, j(0.03)), 0.0, 0.75)
        add(o, thump(n, j(260), j(130), j(0.035), 0.01, 1.8), 0.0, 0.4)
        add(o, modal(rng, n, j(1050, .05), [1.0, 2.76], [0.09, 0.04], [1, .3], beat=0.004), 0.004, 0.24)
    elif k == "finish_star":                                                                         # the big star thrown: two notes up, air behind it
        add(o, sweep_band(rng, n, j(450), j(2400), 1.4, env(n, 0.04, j(0.09))), 0.0, 0.6)
        add(o, thump(n, j(210), j(95), j(0.07), 0.015, 2.0), 0.02, 0.35)
        for i, r in enumerate((1.0, 1.5)):
            add(o, modal(rng, n, j(660, .02) * r, [1.0, 2.0, 2.76], [0.24, 0.12, 0.08], [1, .35, .2], beat=0.003), 0.015 + 0.05 * i, 0.36)
        add(o, particles(rng, n, 0.05, 0.25, 14, 2200, 6000, 0.006, 0.025, front=1.6, amp_spread=0.8), 0.0, 0.12)
    elif k == "spell_pillar":                                                                        # step 539: the ground gives, then seven gusts of fire running away from you
        add(o, thump(n, j(130), j(62), j(0.09), 0.03, 2.0), 0.0, 0.35)
        add(o, noise_burst(rng, n, 180, 1400, 0.05, 0.002), 0.0, 0.5)
        for i in range(7):                                                                           # one gust a pillar (Tuning.PILLAR_GAP), each a little further off
            g = 0.75 - 0.07 * i
            add(o, sweep_band(rng, n, j(320), j(2100 - 120 * i), 1.1, env(n, 0.035, j(0.1))), 0.015 + 0.05 * i, g)
            add(o, noise_burst(rng, n, 500, 2600, 0.03, 0.004), 0.012 + 0.05 * i, 0.35 * g)
        roar = bp(pink(rng, n), 170, 1300) * env(n, 0.12, j(0.3))                                          # the standing roar, breathing
        add(o, roar * (1 + 0.35 * np.sin(2 * np.pi * j(11) * tt(n))), 0.02, 0.9)
        add(o, particles(rng, n, 0.15, 0.7, 34, 1200, 4500, 0.004, 0.02, front=1.2, amp_spread=0.9), 0.0, 0.16)   # it spits as it dies
        add(o, tail(rng, n, 0.3, 380), 0.05, 0.3)
    # ---- step 548: the learned spells
    elif k == "spell_whirl":                                                                         # Maelstrom: water winding up, dragged in, a slap as it closes
        add(o, sweep_band(rng, n, j(260), j(1500), 1.3, env(n, j(0.22), j(0.16)), src=pink(rng, n)), 0.0, 0.9)
        swirl = bp(pink(rng, n), 300, 2600) * env(n, 0.1, j(0.25))
        add(o, swirl * (1 + 0.6 * np.sin(2 * np.pi * np.cumsum(j(5) + 9 * np.clip(tt(n) / 0.5, 0, 1)) / SR)), 0.02, 0.7)   # round and round, faster
        add(o, bubbles(rng, n, 0.08, 0.5, 22, 350, 1500), 0.0, 0.35)
        add(o, thump(n, j(170), j(60), j(0.1), 0.02, 2.0), 0.42, 0.6)
        add(o, noise_burst(rng, n, 500, 4500, 0.07, 0.003), 0.43, 0.45)
        add(o, tail(rng, n, 0.25, 420), 0.4, 0.3)
    elif k == "spell_rot":                                                                           # Rot Cloud: a wet pod bursting, then gas letting out and bubbles
        add(o, hollow(rng, n, j(260), 3.5, j(0.06)), 0.0, 0.8)
        add(o, thump(n, j(150), j(70), j(0.07), 0.015, 2.0), 0.0, 0.5)
        add(o, noise_burst(rng, n, 400, 2200, 0.05, 0.002, src=pink(rng, n)), 0.005, 0.5)
        add(o, sweep_band(rng, n, j(2400), j(700), 0.9, env(n, 0.09, j(0.28)), src=pink(rng, n)), 0.04, 0.6)
        add(o, bubbles(rng, n, 0.1, 0.75, 20, 180, 700), 0.0, 0.5)
    elif k == "spell_chain":                                                                         # Chain Spark: a crack, then up to three more a beat apart, each smaller and higher
        for i in range(4):
            g = 0.9 * 0.76 ** i
            at = 0.05 * i + (rng.uniform(-0.006, 0.006) if i else 0)
            add(o, crack(rng, n, 1100 + 350 * i, 7000, j(0.013), 2.8), at, g)
            add(o, sweep_band(rng, n, j(5200), j(1300 + 200 * i), 3.0, env(n, 0.001, j(0.045))), at, 0.6 * g)
        add(o, thump(n, j(210), j(90), j(0.05), 0.01, 2.2), 0.0, 0.5)
        add(o, crackles(rng, n, 0.12, 0.4, 14), 0.0, 0.25)
    elif k == "spell_star":                                                                          # Falling Star, coming down: a far shimmer, then air tearing faster and lower until it lands (1 s)
        up = np.clip(tt(n) / 0.98, 0, 1) ** 2 * (tt(n) < 0.98)
        add(o, sweep_band(rng, n, j(3400), j(420), 2.2, up, src=pink(rng, n)), 0.0, 0.9)
        t = tt(n)
        f = j(1500) * (0.32 ** np.clip(t / 1.0, 0, 1))
        add(o, np.sin(2 * np.pi * np.cumsum(f) / SR) * up, 0.0, 0.16)
        for i, r in enumerate((1.0, 1.5, 2.0)):
            add(o, modal(rng, n, j(880, .02) * r, [1.0, 2.76], [0.3, 0.12], [1, .3], beat=0.004), 0.03 * i, 0.22)
    elif k == "star_land":                                                                           # ... and landing: a deep blow, the ground breaking, glass ringing out of it
        add(o, crack(rng, n, 600, 4200, j(0.018), 2.8), 0.0, 0.8)
        add(o, thump(n, j(150), j(38), j(0.24), 0.025, 3.0), 0.0, 1.0)
        add(o, crunch(rng, n, j(0.06), 50), 0.003, 0.4)
        for i, r in enumerate((1.0, 1.5, 2.25)):
            add(o, modal(rng, n, j(587, .02) * r, [1.0, 2.76, 4.1], [0.4, 0.18, 0.08], [1, .35, .2], beat=0.004), 0.01 + 0.02 * i, 0.22)
        add(o, particles(rng, n, 0.05, 0.5, 30, 700, 4200, 0.001, 0.006, front=1.6), 0.0, 0.25)
        add(o, tail(rng, n, 0.4, 260), 0.0, 0.45)
    elif k == "spell_ward":                                                                          # Stoneward: slabs grinding up round you and locking, one, two, three
        add(o, bp(pink(rng, n), 120, 900) * env(n, 0.06, j(0.12)), 0.0, 0.6)
        for i in range(3):
            at = 0.05 + 0.085 * i
            add(o, crack(rng, n, 500, 2600, j(0.012), 2.2), at, 0.5 + 0.12 * i)
            add(o, hollow(rng, n, j(240 - 25 * i), 5.0, 0.05), at, 0.6)
        add(o, thump(n, j(140), j(62), j(0.13), 0.02, 2.2), 0.22, 0.7)
        add(o, modal(rng, n, j(392, .02), [1.0, 1.5, 2.76], [0.45, 0.35, 0.15], [1, .6, .25], beat=0.003), 0.23, 0.22)
    elif k == "spell_chant":                                                                         # War Chant: two drums and a bark of voices, a fifth, behind them
        for i, at in enumerate((0.0, 0.17)):
            add(o, thump(n, j(170), j(82), j(0.13), 0.02, 2.2), at, 0.8 + 0.2 * i)
            add(o, noise_burst(rng, n, 200, 1300, 0.03, 0.001), at, 0.4)
        t = tt(n)
        for r, g in ((1.0, 1.0), (1.5, 0.7), (2.0, 0.45)):
            f = j(165, .015) * r * (1 + 0.012 * np.sin(2 * np.pi * 5.2 * t)) * (0.94 + 0.06 * np.clip(t / 0.06, 0, 1))
            saw = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR)
            voice = bp(saw, 420, 900) + 0.5 * bp(saw, 950, 1500)                                       # an "oh"
            add(o, norm(voice) * env(n, 0.03, j(0.17), 0.12), 0.17, 0.32 * g)
        add(o, tail(rng, n, 0.25, 350), 0.17, 0.25)
    elif k == "spell_ring":                                                                          # Mending Ring: three soft notes laid down in a circle, breath under them
        add(o, bp(pink(rng, n), 300, 1800) * env(n, 0.14, j(0.22)), 0.0, 0.35)
        for i, r in enumerate((1.0, 1.25, 1.5, 2.0)):
            add(o, modal(rng, n, j(523, .008) * r, [1.0, 2.0, 3.0], [0.45, 0.2, 0.08], [1, .25, .1], beat=0.003, strike=0.004), 0.075 * i, 0.42)
        add(o, thump(n, j(180), j(110), 0.06, 0.02, 1.4), 0.0, 0.25)
    elif k == "spell_howl":                                                                          # Dread Howl: a throat opening low, climbing, sinking away
        t = tt(n)
        shape = np.interp(t, [0, 0.12, 0.35, 0.95, 1.2], [0.7, 1.0, 1.35, 0.8, 0.6])
        for r, g in ((1.0, 1.0), (1.03, 0.7), (0.5, 0.6)):                                            # more than one beast
            f = j(210, .03) * r * shape * (1 + 0.015 * np.sin(2 * np.pi * j(6.5) * t))
            saw = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR)
            add(o, norm(svf(saw, 500 + 700 * shape, 1.6, "band")) * env(n, 0.07, j(0.13), 0.25), 0.0, 0.5 * g)
        add(o, bp(pink(rng, n), 250, 1700) * env(n, 0.08, 0.15, 0.2), 0.0, 0.35)
        add(o, tail(rng, n, 0.2, 300), 0.1, 0.25)
    # ---- guns: what the round does when it arrives
    elif k in ("hit_handcannon", "hit_shot"):
        add(o, noise_burst(rng, n, 400, 2600, 0.012, 0.0003), 0.0, 0.9)                              # a heavy "thwack"
        add(o, thump(n, j(220), j(90), j(0.05), 0.01, 2.5), 0.0, 0.8)
        add(o, tear(rng, n, j(1500), j(500), 0.03), 0.002, 0.3)
    elif k == "hit_rifle":
        add(o, nwave(n, 0.0003), 0.0, 0.8)                                                            # the round's crack
        add(o, noise_burst(rng, n, 1500, 7000, 0.006, 0.0003), 0.001, 0.8)                            # a sharp, high thwack
        add(o, sweep_band(rng, n, j(7500), j(3000), 3.0, env(n, 0.001, 0.02)), 0.0, 0.3)              # zip
        add(o, thump(n, j(300), j(130), j(0.045), 0.008, 2.5), 0.0, 0.8)                              # round 3: more body
    elif k == "hit_scattergun":
        for _ in range(int(j(11, .2))):                                                               # pellets pattering in
            add(o, noise_burst(rng, n, 800, 5000, 0.003, 0.0002), rng.uniform(0, 0.035), rng.uniform(0.25, 0.6))
        add(o, thump(n, j(170), j(60), j(0.07), 0.012, 2.5), 0.0, 0.9)
    elif k == "hit_launcher":
        add(o, crack(rng, n, 800, 4500, 0.012, 2.5), 0.0, 0.7)
        add(o, thump(n, j(160), j(55), 0.09, 0.012, 2.5), 0.0, 0.8)
        add(o, particles(rng, n, 0.0, 0.1, 25, 1500, 6000, 0.0005, 0.002), 0.0, 0.35)                 # shrapnel
    elif k == "hit_lobber":
        add(o, noise_burst(rng, n, 800, 6000, 0.05, 0.003), 0.0, 0.7)                                  # a splash of the brew
        add(o, bubbles(rng, n, 0.01, 0.15, 10, 500, 2000), 0.0, 0.35)
        add(o, noise_burst(rng, n, 4000, 23000, 0.25, 0.02), 0.02, 0.3)                                # sizzle
        add(o, thump(n, j(170), j(80), 0.05, gain=0.5))
    elif k == "hit_burner":
        m = int(0.6 * SR)
        add(o, norm(svf(pink(rng, m), 300 + 2500 * env(m, 0.01, 0.08), 0.9, "low") * env(m, 0.01, 0.15)), 0.0, 0.9)
        add(o, particles(rng, n, 0.01, 0.4, 45, 1500, 7000, 0.0003, 0.0012, front=1.6), 0.0, 0.4)     # crackle
        add(o, noise_burst(rng, n, 3000, 12000, 0.2, 0.02), 0.0, 0.2)                                  # hiss
        add(o, thump(n, j(140), j(60), 0.06, gain=0.5))
    # ---- the second, quieter layer: what was struck
    elif k == "impact_flesh":
        # Round 3 (Zelda-like, README §1d): a clean, solid "thwap" with only a touch of wet.
        add(o, noise_burst(rng, n, 300, 1600, j(0.015), 0.0005), 0.0, 0.8)
        add(o, thump(n, j(170), j(85), 0.045, 0.008, 1.8), 0.0, 0.7)
        add(o, tear(rng, n, j(1100), j(400), j(0.03), 1.8), 0.0, 0.3)
    elif k == "impact_shell":
        add(o, click(rng, n, 3000, 0.0008, 0.7))
        add(o, modal(rng, n, j(640), [1.0, 1.73, 2.45, 3.6], [0.03, 0.022, 0.015, 0.01], [1, .7, .45, .3], beat=0.01), 0.0, 0.7)
        add(o, crunch(rng, n, 0.025, 22), 0.001, 0.4)
    elif k == "impact_spirit":
        add(o, particles(rng, n, 0.0, 0.12, 16, 2500, 8000, 0.015, 0.05, front=1.3, amp_spread=0.8), 0.0, 0.5)
        add(o, sweep_band(rng, n, j(3000), j(900), 2.0, env(n, 0.01, 0.12)), 0.0, 0.5)
        add(o, modal(rng, n, j(1320), [1.0, 2.0, 3.01], [0.15, 0.1, 0.06], [1, .5, .25], beat=0.003), 0.0, 0.25)
    elif k == "impact_earth":
        add(o, crack(rng, n, 800, 4000, 0.012), 0.0, 0.6)
        add(o, thump(n, j(130), j(60), 0.08, gain=0.8))
        add(o, particles(rng, n, 0.004, 0.18, 30, 600, 3500, 0.001, 0.004, front=2.0), 0.0, 0.45)
    elif k == "impact_heavy":
        # Charged blows and finishers: the floor drops out.
        add(o, thump(n, j(120), j(36), j(0.36), 0.03, 2.5), 0.0, 1.0)
        add(o, tail(rng, n, 0.25, 240), 0.005, 0.5)
        add(o, crack(rng, n, 500, 2500, 0.02, 2.5), 0.0, 0.35)
    # ---- defence and outcomes
    elif k == "block":
        add(o, click(rng, n, 2500, 0.001, 0.8))
        add(o, thump(n, j(200), j(100), 0.05, gain=0.8))
        add(o, modal(rng, n, j(560, .05), [1.0, 1.48, 2.06, 2.71, 3.4, 4.3], [0.1, 0.08, 0.06, 0.045, 0.035, 0.025],
                     [1, .8, .6, .45, .3, .2], beat=0.008), 0.0, 0.45)
        add(o, sweep_band(rng, n, j(3500), j(1500), 3.0, env(n, 0.002, 0.05)), 0.005, 0.25)              # scrape off the guard
    elif k == "parry":
        # Round 3 (Zelda-like clarity, README §1d): the old bell's clashing partials sounded harsh.
        # Now a clean strike, a tuned, nearly harmonic "ting" (E6) and a second, a fifth above,
        # a breath later: a reward you can hear, with a slow airy swell as the moment opens up.
        add(o, crack(rng, n, 2500, 11000, 0.006, 2.5), 0.0, 0.8)
        add(o, modal(rng, n, 1318.5 * j(1, .008), [1.0, 2.0, 3.01, 4.17, 5.4], [0.9, 0.5, 0.3, 0.18, 0.1],
                     [1, .35, .2, .1, .05], beat=0.0012), 0.0, 0.6)
        add(o, modal(rng, n, 1975.5 * j(1, .008), [1.0, 2.0, 3.01], [0.6, 0.3, 0.15], [1, .3, .12], beat=0.0012), j(0.05, .1), 0.32)
        add(o, particles(rng, n, 0.02, 0.25, 12, 4000, 10000, 0.01, 0.03, front=0.8, amp_spread=0.6), 0.0, 0.2)
        add(o, sweep_band(rng, n, 1500, 5000, 1.5, env(n, 0.05, 0.2)), 0.0, 0.15)
        add(o, thump(n, 260, 140, 0.04, gain=0.5))
    elif k == "crit_ring":
        # A reward on top of the hit: a bright tink and a sparkle that climbs.
        add(o, modal(rng, n, j(1760, .03), [1.0, 2.0, 2.76, 3.0, 4.2], [0.35, 0.22, 0.15, 0.12, 0.07], [1, .5, .35, .25, .15], beat=0.002), 0.0, 0.6)
        m = int(0.25 * SR); t = tt(m)
        sweep = np.sin(2 * np.pi * np.cumsum(3000 + 5000 * (t / t[-1]) ** 2) / SR) * env(m, 0.01, 0.07)
        add(o, sweep, 0.015, 0.12)
        add(o, particles(rng, n, 0.02, 0.18, 14, 4000, 11000, 0.01, 0.03, front=0.7, amp_spread=0.6), 0.0, 0.3)
        add(o, click(rng, n, 5000, 0.0006, 0.4))
    elif k == "hurt":
        # You got hit. Round 3 (README §1d): a body blow you feel, a sharp sting on top, and your
        # creature's own short "hff!" (a voice, formant-filtered), so it never reads as your blow.
        add(o, thump(n, j(140), j(55), j(0.1), 0.015, 2.0), 0.0, 1.0)
        add(o, crack(rng, n, 1500, 6000, 0.006, 2.0), 0.0, 0.4)
        add(o, noise_burst(rng, n, 150, 1100, j(0.04)), 0.0, 0.35)
        add(o, grunt(rng, n, j(330, .1)), j(0.012, .3), 0.55)
    elif k == "kill":
        # The creature breaks apart into shards: a deep drop, a crack, glass falling away.
        add(o, thump(n, j(110), j(38), 0.3, 0.025, 2.5), 0.0, 1.0)
        add(o, crack(rng, n, 1000, 7000, 0.012, 2.5), 0.0, 0.6)
        add(o, particles(rng, n, 0.01, 0.5, 45, 2000, 9000, 0.012, 0.07, front=1.8, amp_spread=0.85), 0.0, 0.5)
        add(o, sweep_band(rng, n, 2500, 500, 1.5, env(n, 0.02, 0.2), src=pink(rng, n)), 0.0, 0.3)
        add(o, noise_burst(rng, n, 25, 1200, 0.12, 0.01, src=pink(rng, n)), 0.02, 0.35)   # a soft puff as it goes
    else:
        raise KeyError(name)
    return o



# ---------------------------------------------------------------- hazards (step 51, README §1e)
# GDD 14 floor hazards. Each has its own signature: the shock panel a buzzing arc that sputters,
# the geyser big low bubbles then a roaring jet with water raining back, the spore trap a
# rubbery pressurised hiss then a soft dusty puff. Tells cut through (2-6 kHz), idles stay low.

def sputter(rng, n, rate, floor=0.25, depth=1.0):
    """An arc's unsteady life: slow random flicker (lowpassed noise at `rate` Hz) mapped 0..1."""
    w = lp(white(rng, n + 2400), rate, 2)[2400:]
    w = (w - w.min()) / (np.ptp(w) + 1e-9)
    return floor + (1 - floor) * np.clip(w * (1 + depth) - depth * 0.5, 0, 1)








def droplets(rng, n, start, length, count, gain=1.0):
    """Water raining back: little splats (a click and a tiny rising bloop each)."""
    o = particles(rng, n, start, length, count, 1500, 5000, 0.0006, 0.0025, front=1.2)
    o += 0.6 * bubbles(rng, n, start, length, max(4, count // 3), 700, 2200)
    return gain * norm(o)










# Round 3 (the user's call: a stylised game zap - clean, readable, a tonal "zing"): three clean
# layers instead of an impulse-train mush. Crackle comes in crisp sparse clusters; the "zing" is
# a falling FM tone; the live buzz is a smooth FM tone (sidebands at the buzz rate) that throbs.

def crackles(rng, n, start, length, clusters, front=1.0, bright=2500.0):
    """Crisp static: sparse clusters of 2-6 tiny clicks a few ms apart (real crackle bunches)."""
    o = np.zeros(n)
    m = int(0.004 * SR); tm = tt(m)
    for _ in range(clusters):
        at = start + length * rng.random() ** front
        g = rng.uniform(0.35, 1.0)
        for k in range(rng.integers(2, 7)):
            s = int((at + (0 if k == 0 else rng.uniform(0.002, 0.022))) * SR)
            if s + m >= n:
                continue
            c = hp(white(rng, m), bright * rng.uniform(0.8, 1.6), 2) * np.exp(-tm / rng.uniform(0.0003, 0.0008))
            o[s:s + m] += g * rng.uniform(0.3, 1.0) * c
    return norm(o)


def fm(n, fc, fmod, index):
    """A carrier `fc` frequency-modulated at `fmod` (arrays or Hz): clean electric buzz/zing."""
    fc = np.broadcast_to(np.asarray(fc, dtype=float), (n,))
    fmod = np.broadcast_to(np.asarray(fmod, dtype=float), (n,))
    index = np.broadcast_to(np.asarray(index, dtype=float), (n,))
    pm = 2 * np.pi * np.cumsum(fmod) / SR
    return np.sin(2 * np.pi * np.cumsum(fc) / SR + index * np.sin(pm))


def zing(rng, n, f_hi, f_lo, sweep, tau, fmod=110.0, index=1.6):
    """The stylised zap: an FM tone falling fast from f_hi to f_lo, ringing out."""
    t = tt(n)
    fc = f_lo + (f_hi - f_lo) * np.exp(-t / sweep)
    return fm(n, fc, fmod, index) * env(n, 0.0008, tau)


def hazard(rng, name):
    j = jit(rng)
    lead = rng.integers(3)
    if name == "shock_hum":
        # Round 3, the panel powering down (safe): a soft FM hum sliding down in pitch and
        # growing purer (its buzz fading out of it) as it dies. No crackle but the odd last one.
        n = int(SR * j(1.4, 0.06)); t = tt(n)
        drop = np.exp(-t / j(0.5, 0.2))
        f0 = j(185, 0.08)
        o = fm(n, f0 * (0.7 + 0.5 * drop), f0 * 0.5 * (0.7 + 0.5 * drop), 1.8 * drop + 0.3)
        o = lp(o, 2200) * env(n, [0.005, 0.03, 0.08][lead], j(0.4, 0.15))
        o *= 1 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * j(9, 0.2) * t)) * drop   # a throb that settles
        if lead == 0:
            o += 0.25 * crackles(rng, n, 0.0, 0.05, 1)
        return o
    if name == "shock_crackle":
        # Round 3, the warning (0.8 s): the panel charging. Short buzz pulses coming faster
        # (~5 -> ~25 a second) and climbing in pitch, crackles thickening, a whine rising under them.
        D = j(0.82, 0.03); n = int(SR * (D + 0.06)); t = tt(n)
        u = np.clip(t / D, 0, 1)
        fc = j(260, 0.08) * 2.0 ** (u * j(1.0, 0.15))
        buzzv = fm(n, fc, fc * 0.5, 1.6)
        rate = 5 * 5 ** (u ** 1.2)
        ph = np.cumsum(rate) / SR + rng.uniform(0, 1)
        pulses = np.clip(np.sin(2 * np.pi * ph), 0, 1) ** 2   # on/off, the gaps closing
        pulses = np.maximum(pulses, np.clip((u - 0.8) / 0.2, 0, 1))   # fused into a steady buzz at the end
        whine = np.sin(2 * np.pi * np.cumsum(j(700, 0.1) * 2.5 ** u) / SR) * u ** 2
        o = 0.8 * lp(buzzv, 3500) * pulses * (0.4 + 0.6 * u) + 0.2 * whine \
            + 0.45 * crackles(rng, n, 0.02, D, int(j(10, 0.3)), front=0.6)
        if lead == 0:     # opens on a small zing
            o += 0.4 * zing(rng, n, j(2400, 0.15), 600, 0.02, 0.05)
        elif lead == 1:   # opens on a crackle
            o += 0.5 * crackles(rng, n, 0.0, 0.01, 1)
        o *= np.clip((D + 0.05 - t) / 0.03, 0, 1) ** 0.5   # hands over to the zap
        return o
    if name == "shock_zap":
        # Round 3, going live (1.6 s): a crisp crack and a falling "zing" with a little weight,
        # then a clean FM buzz that throbs (~14-18 Hz) with crackles on top, and a falling
        # "tsew" as it switches off.
        n = int(SR * j(1.6, 0.04)); t = tt(n)
        end = n / SR
        f0 = j(392, 0.08)
        off = np.clip((end - 0.32 - t) / 0.3, 0, 1)
        fc = f0 * (0.85 + 0.15 * off)
        bz = fm(n, fc, fc / 3, 2.6 + 0.5 * np.sin(2 * np.pi * 0.7 * t)) + 0.5 * fm(n, fc * 3.01, fc / 3, 1.4)
        throb = 0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(j(16, 0.15) * (1 + 0.1 * np.sin(2 * np.pi * 1.3 * t))) / SR)
        sustain = bp(bz, 150, 4500) * throb * np.clip((t - 0.03) / 0.05, 0, 1) * off ** 0.7
        strike = norm(0.8 * crackles(rng, n, 0.0, 0.005, 1, bright=3000) + zing(rng, n, j(3200, 0.12), f0, 0.03, 0.12, f0 / 3, 2.0)
                      + 0.5 * thump(n, j(220, 0.1), 90, 0.05, 0.01, 1.6))
        o = 0.75 * norm(sustain) + 0.9 * strike + 0.45 * crackles(rng, n, 0.08, end - 0.45, int(j(9, 0.3)))
        o = np.roll(o, int([0.0, 0.004, 0.008, 0.0, 0.002][rng.integers(5)] * SR))   # crack lands a hair early or late
        add(o, 0.6 * crackles(rng, n, 0.0, 0.003, 1, bright=rng.uniform(2500, 4500)), 0.0)
        add(o, 0.45 * zing(rng, int(0.3 * SR), f0 * 1.6, f0 * 0.5, 0.06, 0.08, f0 / 3, 1.5), end - 0.32)   # "tsew", off
        if lead == 1:     # a second zing a hair later
            add(o, 0.5 * zing(rng, n, j(2200, 0.15), f0, 0.02, 0.06, f0 / 3, 1.6), j(0.05, 0.3))
        elif lead == 2:   # it flickers on: two short catches before it holds
            o *= np.where(t < 0.12, np.where((t % 0.06) < 0.035, 1.0, 0.25), 1.0)
        return o
    if name == "shock_tick":
        # Round 3, an idle spark: one crisp crackle cluster and a tiny high "tsing", in either order.
        n = int(SR * 0.12)
        c = crackles(rng, n, 0.0, 0.001, 1, bright=rng.uniform(2000, 3500))
        ts = np.zeros(n)
        add(ts, np.sin(2 * np.pi * rng.uniform(3200, 5200) * tt(n)) * env(n, 0.001, rng.uniform(0.01, 0.025)),
            rng.uniform(0.0, 0.012) if lead else 0.0)
        if lead == 0:
            c = np.roll(c, int(rng.uniform(0.004, 0.01) * SR))
        return c + 0.3 * ts
    if name == "geyser_rumble":
        # The vent about to blow (1.0 s, then the burst): the pool swelling. Big low bubbles
        # (Minnaert, 120-450 Hz) coming faster, a rumble rising under them, steam starting to hiss.
        L = j(1.0, 0.02); n = int(SR * (L + 0.1)); t = tt(n)
        rise = np.clip(t / L, 0, 1)
        rumble = norm(svf(pink(rng, n), 70 + 230 * rise ** 1.5, 0.9, "low")) * (0.25 + 0.75 * rise ** 1.3)
        bulge = np.sin(2 * np.pi * np.cumsum(j(42, 0.1) * (1 + 0.7 * rise)) / SR) * rise ** 2
        gl = np.zeros(n)
        for k in range(int(j(22, 0.25))):
            u = rng.random() ** 0.6
            add(gl, bubbles(rng, int(0.2 * SR), 0, 0.001, 1, 120 + 120 * u, 260 + 200 * u), u * L, 0.4 + 0.6 * u)
        steam = norm(hp(pink(rng, n), 2500)) * rise ** 3
        o = 0.8 * norm(gl) + 0.55 * rumble + 0.35 * sat(bulge, 1.8) + 0.3 * steam
        if lead == 0:     # one big gloop opens it
            add(o, 0.8 * bubbles(rng, int(0.25 * SR), 0, 0.001, 1, 110, 150), 0.0)
        elif lead == 1:   # a spit of steam first
            add(o, 0.35 * noise_burst(rng, int(0.15 * SR), 1800, 7000, 0.04, 0.01), 0.0)
        o *= np.clip((L + 0.06 - t) / 0.04, 0, 1)
        return o
    if name == "geyser_burst":
        # The eruption: the bulge ruptures (a deep "thoom" and a hollow pop), a roaring jet of
        # water and steam that falls away, and the afterlife - the column raining back down.
        n = int(SR * j(2.1, 0.05)); t = tt(n)
        rupture = norm(0.7 * thump(n, j(120, 0.1), 48, 0.14, 0.02, 2.2) + hollow(rng, n, j(240, 0.15), 5, 0.08))
        fc = 900 + j(3500, 0.2) * np.exp(-t / j(0.35, 0.2))
        jet = norm(hp(svf(pink(rng, n) + 0.3 * white(rng, n), fc, 0.7, "low"), 220)) * env(n, j(0.02, 0.4), j(0.45, 0.15), 0.08)
        hiss = norm(bp(white(rng, n), 3000, 11000)) * env(n, 0.05, j(0.6, 0.2), 0.1)
        rain_at = j(0.45, 0.15)
        rain = droplets(rng, n, rain_at, j(1.1, 0.15), int(j(70, 0.2))) * np.clip((t - rain_at) / 0.15, 0, 1)
        o = 0.75 * rupture + 1.0 * jet + 0.3 * hiss + 0.4 * rain
        if lead == 1:     # a second spurt chasing the first
            add(o, 0.5 * jet[: int(0.5 * SR)] * np.linspace(1, 0, int(0.5 * SR)), j(0.16, 0.3))
        elif lead == 2:   # the rupture lands a beat late, after a gasp of steam
            o = np.roll(o, int(0.03 * SR)); o[: int(0.03 * SR)] = 0
            add(o, 0.4 * noise_burst(rng, int(0.06 * SR), 2000, 8000, 0.015, 0.008), 0.0)
        return o
    if name == "spore_hiss":
        # The trap swelling (0.6 s, then the cloud): gas forced through a rubbery cap - a hiss
        # climbing 900 Hz -> 5 kHz that stutters, wet spits, and the cap creaking as it stretches.
        L = j(0.62, 0.03); n = int(SR * (L + 0.05)); t = tt(n)
        rise = np.clip(t / L, 0, 1)
        fc = j(900, 0.15) * (j(5.0, 0.15)) ** (rise ** 1.3)
        hiss = norm(svf(pink(rng, n) + 0.5 * white(rng, n), fc, j(3.0, 0.2))) * (0.15 + 0.85 * rise ** 1.4)
        hiss *= sputter(rng, n, j(22, 0.3), 0.45, 0.5)
        spits = particles(rng, n, 0.05, L * 0.9, int(j(14, 0.3)), 500, 2200, 0.001, 0.004, front=0.8)
        cr = np.zeros(n)   # the creak: a quick train of low rubbery ticks, slowing as it stretches
        at, gap = rng.uniform(0.02, 0.12), rng.uniform(0.012, 0.02)
        while at < L * 0.7:
            add(cr, hollow(rng, int(0.03 * SR), rng.uniform(220, 380), 8, 0.012), at, rng.uniform(0.5, 1.0))
            at += gap; gap *= rng.uniform(1.04, 1.14)
        o = 0.9 * hiss + 0.3 * spits + 0.35 * norm(cr)
        if lead == 0:
            add(o, 0.5 * hollow(rng, int(0.05 * SR), j(600, 0.2), 6, 0.02), 0.0)   # a wet spit first
        o *= np.clip((L + 0.04 - t) / 0.03, 0, 1)
        return o
    if name == "spore_burst":
        # The caps bursting: a puffball's soft "pmf" (a hollow low pop), a dusty puff of air, the
        # cloud spreading as a soft airy swell, and the afterlife - spore dust settling.
        n = int(SR * j(2.3, 0.05)); t = tt(n)
        o = np.zeros(n)
        caps = 1 + rng.integers(3)
        at = 0.0
        for k in range(caps):
            pop = norm(hollow(rng, n, j(210, 0.2), 4, 0.06) + 0.8 * thump(n, j(150, 0.15), 70, 0.05, 0.01, 1.4))
            puff = norm(lp(pink(rng, n), j(1800, 0.25)) * env(n, j(0.008, 0.4), j(0.18, 0.2)))
            add(o, (0.9 * pop + 0.8 * puff) * (1.0 if k == 0 else rng.uniform(0.45, 0.8)), at)
            at += rng.uniform(0.04, 0.1)
        cloud = norm(bp(pink(rng, n), 1200, 6000)) * bell(n, j(0.18, 0.2), 1.5)
        dust = particles(rng, n, 0.3, 1.8, int(j(26, 0.3)), 4500, 9500, 0.0004, 0.0012, front=1.0)
        o = o + 0.3 * cloud + 0.08 * dust
        return o
    raise KeyError(name)

# ---------------------------------------------------------------- the list
# ---------------------------------------------------------------- the Spire Leviathan (step 52)

LEVIATHAN = ["lev_roar", "lev_breach", "lev_crash", "crystal_shatter", "water_jet", "flask_smash",
             "burrow_rumble", "pipe_charge", "pipe_beam", "pup_spit", "pup_splash"]
SHARD_SCALE = [1.0, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2.0, 9 / 4, 5 / 2, 3.0]   # a pentatonic ladder: shards chime, never clash


def tinkle(rng, n, start, length, count, f_lo, f_hi, tau=(0.04, 0.14), gain=1.0, scale=True, front=1.2):
    """Shards landing: little glassy rings, each on its own pitch (from a pentatonic ladder when
    `scale`), a click at the front of each."""
    o = np.zeros(n)
    for _ in range(count):
        s = int((start + length * rng.random() ** front) * SR)
        if s >= n - 64:
            continue
        f = f_lo * (SHARD_SCALE[rng.integers(len(SHARD_SCALE))] if scale else rng.uniform(1, f_hi / f_lo))
        f = min(f, f_hi)
        m = min(n - s, int(rng.uniform(*tau) * 6 * SR) + 2)
        t = tt(m)
        d = rng.uniform(*tau)
        a = rng.uniform(0.25, 1.0)
        o[s:s + m] += a * (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t / d) * np.clip(t / 0.0004, 0, 1)
    return gain * norm(o)


def leviathan(rng, name):
    j = jit(rng)
    lead = rng.integers(3)
    if name == "lev_roar":
        # A throat the size of a house: a rough voice (harmonics with a growl rattling the
        # pitch) rising then bending down through big, low vowel formants; water gargling in it
        # (a ~30 Hz flutter), breath hissing over the top. Its afterlife: the growl rattles out.
        D = j(1.7, 0.05); n = int(SR * (D + 0.5)); t = tt(n); u = np.clip(t / D, 0, 1)
        f0 = j(72, 0.08)
        f = f0 * (0.8 + 0.5 * np.sin(np.pi * np.clip(u * 1.1, 0, 1)) - 0.25 * u)
        f = f * (1 + 0.035 * lp(white(rng, n), 40, 2) * 12)             # a rough, unsteady voice
        ph = 2 * np.pi * np.cumsum(f) / SR
        src = sum(np.sin(k * ph + rng.uniform(0, 6)) / k ** 0.8 for k in range(1, 26))
        src += 0.5 * np.sin(0.5 * ph) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t))   # a sub-harmonic growl
        gar = 0.55 + 0.45 * np.sin(2 * np.pi * j(31, 0.12) * t + 3 * lp(white(rng, n), 12, 2))   # the water in it
        voice = src * gar
        form = (peak(voice, j(260, 0.1), 3.5) + 0.9 * peak(voice, j(540, 0.1), 4) + 0.6 * peak(voice, j(980, 0.1), 5)
                + 0.3 * peak(voice, 1900, 6))
        body = norm(form + 0.5 * voice)
        shape = env(n, [0.04, 0.012, 0.09][lead], 0.9) * np.clip((D + 0.35 - t) / 0.35, 0, 1)
        body = body * shape
        breath = sweep_band(rng, n, j(500), j(2200), 1.3, env(n, 0.05, 0.6) * np.clip((D + 0.2 - t) / 0.3, 0, 1), src=pink(rng, n))
        o = norm(body) + 0.28 * breath
        o += 0.45 * bubbles(rng, n, 0.05, D * 0.8, int(j(26, 0.2)), 140, 420)     # gargle
        k0 = D * 0.78                                                              # the growl rattling out
        for k in range(int(j(7, 0.2))):
            at = int((k0 + k * j(0.045, 0.2)) * SR)
            if at < n - 2000:
                o[at:at + 1800] += 0.35 * thump(1800, j(120), 70, 0.03, 0.01, 1.4)
        if lead == 0:     # opens on an indrawn hiss
            o += 0.3 * sweep_band(rng, n, 400, 1800, 1.5, env(n, 0.1, 0.12) * (t < 0.2), src=pink(rng, n))
        elif lead == 1:   # opens on a sharp bark
            o += 0.5 * crack(rng, n, 300, 2200, 0.02) * (t < 0.1)
        return o
    if name == "lev_breach":
        # Bursting from deep water: a hollow "thoom" and pop, a sheet of spray whose roar darkens
        # as it falls, then the sea rushing back in bubbles and the rain of it landing.
        n = int(SR * j(1.5, 0.05)); t = tt(n)
        a = [0.0, 0.03, 0.07][lead]
        o = 0.4 * thump(n, j(95), 32, 0.32, 0.03, 2.0)
        o += 0.7 * hollow(rng, n, j(210, 0.1), 4, 0.12)
        o += 0.35 * click(rng, n, 1500, 0.004)
        fc = 5200 * np.exp(-t / 0.35) + 700
        spray = svf(pink(rng, n) * env(n, 0.01 + a, 0.55), fc, 0.9, "low")
        o += 1.3 * norm(spray) * (0.7 + 0.3 * sputter(rng, n, 14, 0.4))
        o += 0.9 * sweep_band(rng, n, 1100, 400, 1.2, env(n, 0.05, 0.5), src=pink(rng, n))   # the heavy water mass
        o += 0.5 * bubbles(rng, n, 0.15, 0.7, int(j(34, 0.2)), 140, 700)
        o += 0.45 * droplets(rng, n, 0.45, 0.9, int(j(70, 0.2)))
        return o
    if name == "lev_crash":
        # A head the size of a cart hitting stone: a dry crack, a body thud with a mid "pow",
        # flagstones ringing, a slap of water thrown sideways, then rubble skittering and settling.
        n = int(SR * j(1.1, 0.06)); t = tt(n)
        o = crack(rng, n, 500, 5000, 0.012) * 0.8
        o += 0.4 * thump(n, j(110), 36, 0.22, 0.018, 2.2)
        o += 1.1 * noise_burst(rng, n, 150, 800, 0.07, 0.001, src=pink(rng, n))     # the mid "pow"
        o += 0.9 * modal(rng, n, j(300, 0.12), [1.0, 1.9, 2.8, 4.3], [0.1, 0.07, 0.05, 0.03], [0.8, 0.5, 0.4, 0.25], beat=0.004)
        o += 0.8 * noise_burst(rng, n, 700, 6000, 0.12, [0.002, 0.012, 0.005][lead]) * (0.7 + 0.3 * sputter(rng, n, 30, 0.3))
        o += 0.4 * particles(rng, n, 0.06, 0.6, int(j(46, 0.2)), 400, 3200, 0.0008, 0.004, front=1.6)
        for k in range(int(rng.integers(2, 5))):                                 # stones dropping after
            s = int((j(0.3, 0.4) + k * 0.1) * SR)
            if s < n - 3000:
                o[s:s + 2500] += 0.3 * clack(rng, 2500, j(900, 0.3), 0.01)
        return o
    if name == "crystal_shatter":
        # Aether crystal breaking: a crack, a bright chime of the whole crystal ringing as it
        # goes, then shards raining down on a pentatonic ladder (never clashing), and a fizz of
        # released charge fading out.
        n = int(SR * j(1.4, 0.06))
        base = j(880, 0.04)
        o = 0.9 * crack(rng, n, 2500, 9000, 0.006)
        o += 0.35 * thump(n, 300, 130, 0.05, 0.006, 1.4)
        o += 0.7 * modal(rng, n, base, [1.0, 1.5, 2.0, 3.0, 4.0], [0.5, 0.35, 0.25, 0.14, 0.08], [0.6, 0.4, 0.3, 0.2, 0.12], beat=0.002)
        o += 0.8 * tinkle(rng, n, [0.0, 0.04, 0.1][lead], 0.7, int(j(22, 0.2)), base * 0.9, 7000)
        o += 0.3 * noise_burst(rng, n, 4000, 12000, 0.35, 0.002) * (0.5 + 0.5 * sputter(rng, n, 40, 0.1))
        return o
    if name == "water_jet":
        # Brine forced out of a spout: a spit, a hard hissing jet whose band narrows and drops as
        # the pressure goes, turbulence shuddering in it, a low surge for weight, then drips.
        D = j(0.55, 0.08); n = int(SR * (D + 0.5)); t = tt(n); u = np.clip(t / D, 0, 1)
        x = white(rng, n)
        fc = j(3600, 0.1) * (0.38 ** u)
        jet = svf(x, fc, 1.6, "band") * env(n, [0.004, 0.02, 0.002][lead], D * 0.6)
        jet *= 0.75 + 0.25 * np.sin(2 * np.pi * j(55, 0.15) * t + 2 * lp(white(rng, n), 20, 2))   # turbulence
        o = 0.9 * norm(jet) * np.clip((D + 0.1 - t) / 0.12, 0, 1)
        o += 0.45 * click(rng, n, 2500, 0.003)
        o += 0.5 * noise_burst(rng, n, 150, 600, D * 0.5, 0.01, src=pink(rng, n))            # the surge
        o += 0.5 * droplets(rng, n, D * 0.8, 0.45, int(j(14, 0.3)))
        if lead == 2:     # a second spurt
            s = int(0.12 * SR); o[s:] += 0.5 * o[:n - s]
        return o
    if name == "pipe_charge":
        # A wall pipe building pressure (1.6 s): iron groaning as it strains, water surging and
        # gurgling inside, a hiss that tightens upward and shudders, two hard clanks of the
        # valve - the rising pitch and tremble say "about to go" so the player can read the tell.
        L = j(1.55, 0.04); n = int(SR * (L + 0.12)); t = tt(n); u = np.clip(t / L, 0, 1)
        gain_env = np.clip((L + 0.1 - t) / 0.08, 0, 1)
        groan_f = j(120, 0.1) * (1.0 + 1.1 * u ** 1.6)
        groan = np.sin(2 * np.pi * np.cumsum(groan_f) / SR + 0.4 * np.sin(2 * np.pi * 7 * t))
        groan = norm(sat(groan * (0.5 + 0.5 * u), 2.2)) * (0.25 + 0.75 * u)
        fc = j(1100, 0.12) * (j(6.0, 0.12)) ** (u ** 1.3)
        hiss = norm(svf(pink(rng, n) + 0.4 * white(rng, n), fc, j(2.2, 0.2))) * (0.08 + 0.92 * u ** 1.5)
        hiss *= 0.7 + 0.3 * np.sin(2 * np.pi * (9 + 22 * u) * t)                      # the tremble quickens
        water = norm(lp(pink(rng, n), 500, 2)) * (0.3 + 0.7 * np.abs(np.sin(2 * np.pi * j(2.2, 0.2) * t * (1 + u))))
        o = 0.22 * groan + 1.2 * hiss + 0.25 * water
        for at in (0.06, [0.55, 0.7, 0.45][lead]):                                     # valve clanks
            m = int(0.3 * SR); k = int(at * SR)
            if k + m < n:
                o[k:k + m] += 0.8 * modal(rng, m, j(420, 0.15), [1.0, 2.3, 3.7, 5.4], [0.12, 0.08, 0.05, 0.03], [0.8, 0.5, 0.35, 0.2], beat=0.003)
                o[k:k + 400] += 0.6 * click(rng, 400, 3500, 0.002)
        return o * gain_env
    if name == "pipe_beam":
        # The blast: a crack as the cap bursts, a punch of sub and low thump for the mass of
        # water, a roaring broadband jet whose brightness opens then settles (pressure peaks and
        # relaxes), a sheet of fine spray on top, turbulence shuddering through it, a far-wall
        # slap where it lands, and droplets raining back.
        D = j(0.5, 0.06); n = int(SR * (D + 1.1)); t = tt(n)
        crackb = 0.9 * crack(rng, n, 2200, 9000, 0.005)
        punchb = 0.3 * thump(n, j(150, 0.1), 60, 0.1, 0.015, 2.0) + 0.12 * sub(n, j(55, 0.08), 0.18)
        fc = j(1500, 0.1) + j(4200, 0.1) * np.exp(-t / 0.18)
        jet = norm(hp(svf(white(rng, n) + 0.5 * pink(rng, n), fc, 0.9, "low"), 250)) * env(n, 0.004, D * 0.9, D * 0.35)
        jet *= 0.8 + 0.2 * np.sin(2 * np.pi * j(38, 0.15) * t + 3 * lp(white(rng, n), 25, 2))   # turbulence
        spray = norm(bp(white(rng, n), 4500, 13000)) * env(n, 0.006, D * 1.1, D * 0.3)
        mid = 0.7 * noise_burst(rng, n, 200, 900, 0.09, 0.002, src=pink(rng, n))
        slap_at = int(j(0.42, 0.1) * SR)
        slap = np.zeros(n)
        m = n - slap_at
        slap[slap_at:] = (0.3 * thump(m, 140, 80, 0.06, 0.01, 1.6) + 0.6 * noise_burst(rng, m, 600, 5000, 0.12, 0.002))
        rain = droplets(rng, n, D + 0.1, 0.9, int(j(55, 0.2))) * np.clip((t - D) / 0.1, 0, 1)
        o = 0.8 * crackb + 0.7 * punchb + 1.2 * jet + 0.7 * spray + 0.6 * mid + 0.25 * slap + 0.4 * rain
        if lead == 1:     # a second, thinner surge riding the first
            add(o, 0.35 * jet[: int(0.3 * SR)] * np.linspace(1, 0, int(0.3 * SR)), j(0.12, 0.3))
        return o
    if name == "pup_spit":
        # A pup lobbing a gob: a wet gurgle in the throat, a pop as it leaves, a quick rising
        # whoosh as it flies - small and bubbly next to the pipe, so the two never blur.
        n = int(SR * j(0.8, 0.05)); t = tt(n)
        gurgle = bubbles(rng, n, 0.0, 0.22, int(j(9, 0.3)), 260, 900) * np.clip((0.3 - t) / 0.1, 0, 1)
        pop = 0.9 * hollow(rng, n, j(420, 0.12), 6, 0.05) + 0.6 * click(rng, n, 2800, 0.003)
        fly = norm(svf(pink(rng, n), 600 * (3.0 ** np.clip((t - 0.2) / 0.5, 0, 1)), 1.8, "band")) * env(n, 0.03, 0.3, 0.1)
        fly *= np.clip((t - 0.15) / 0.05, 0, 1)
        o = 0.7 * norm(gurgle) + 0.9 * pop + 0.5 * fly
        add(o, 0.4 * tinkle(rng, n, 0.0, 0.25, int(j(8, 0.3)), 1500, 6000, scale=False), [0.0, 0.03, 0.06][lead])
        return o
    if name == "pup_splash":
        # A gob landing: a deep hollow "bloom" as the water mass hits, a slap, a burst of spray
        # that thins quickly, a ring of larger droplets, and bubbles settling.
        n = int(SR * j(1.0, 0.05)); t = tt(n)
        bloom = norm(0.8 * thump(n, j(210, 0.1), 70, 0.1, 0.012, 1.8) + hollow(rng, n, j(300, 0.15), 5, 0.1))
        slap = noise_burst(rng, n, 500, 6000, 0.07, 0.001)
        spray = norm(bp(white(rng, n), 3000, 11000)) * env(n, 0.004, 0.16, 0.03)
        rain = droplets(rng, n, 0.08, 0.7, int(j(34, 0.25))) * np.clip((t - 0.06) / 0.08, 0, 1)
        settle = bubbles(rng, n, 0.2, 0.6, int(j(7, 0.3)), 180, 600)
        o = 0.55 * bloom + 0.8 * slap + 0.8 * spray + 0.5 * rain + 0.3 * norm(settle)
        return o
    if name == "flask_smash":
        # A thrown flask: a glass crack, a splash of liquid (wet bloops), a few shards that
        # tinkle on stone, a puff of vapour. Lower, wetter and shorter than the crystal.
        n = int(SR * j(0.6, 0.06))
        o = 0.9 * crack(rng, n, 2000, 8000, 0.005)
        o += 0.5 * thump(n, j(240), 110, 0.035, 0.006, 1.4)
        o += 0.7 * noise_burst(rng, n, 600, 3200, 0.07, [0.001, 0.006, 0.002][lead], src=pink(rng, n))   # liquid
        o += 0.55 * bubbles(rng, n, 0.01, 0.25, int(j(12, 0.25)), 500, 2200)
        o += 0.6 * tinkle(rng, n, 0.03, 0.3, int(j(9, 0.25)), j(1700, 0.1), 6000, tau=(0.015, 0.06), scale=False)
        o += 0.25 * sweep_band(rng, n, 1800, 500, 1.2, env(n, 0.02, 0.15), src=pink(rng, n))
        return o
    if name == "burrow_rumble":
        # Something digging toward you: the ground groaning and growing, stones knocking, gravel
        # trickling and the odd crumble; weight in the 80-400 Hz range as well as the sub.
        n = int(SR * j(1.35, 0.05)); t = tt(n); u = t / (n / SR)
        grow = env(n, 0.5 + 0.2 * lead, 0.9) ** 0.7 * np.clip(u * 6, 0, 1)
        fc = 260 + 700 * u ** 1.3
        rum = svf(pink(rng, n), fc, 1.1, "low") * grow
        o = 0.9 * norm(rum) * (0.7 + 0.3 * sputter(rng, n, 9, 0.2))
        o += 0.2 * norm(sin_ramp(n, j(46), j(64))) * grow
        o += 0.6 * norm(svf(white(rng, n), 900 * (1 + u), 1.5, "band")) * grow ** 2     # gravel hiss
        o += 0.45 * particles(rng, n, 0.05, 1.1, int(j(48, 0.2)), 500, 2600, 0.001, 0.005, front=0.8) * np.clip(u * 3, 0.3, 1)
        for k in range(int(rng.integers(3, 7))):                                         # stone knocks
            s = int(rng.uniform(0.15, 1.1) * SR)
            if s < n - 3000:
                o[s:s + 2800] += 0.4 * thump(2800, j(260, 0.3), 120, 0.03, 0.01, 1.6)
        return o
    raise KeyError(name)


# ---------------------------------------------------------------- UI and places (step 412)
# The menus are one small family: the same pane of aether glass touched in different ways, tuned to
# D because the title theme and the stingers are in D minor (README, Ambience). Going in rises
# (A to D), backing out is the same two notes falling. The pitch never wanders between variants;
# what varies is the touch: how hard, which part speaks first, how bright.
UI = ["ui_move", "ui_confirm", "ui_back", "ui_start"]
PLACES = ["void_pass", "keeper_chirp"]
GLASS = [1.0, 2.32, 4.25, 6.63]   # a struck wine glass (Csound's table of modal ratios)


def glass(rng, n, f, tau, bright=1.0, strike=0.002):
    """A pane of aether glass touched softly: a pure note, a few quick glassy partials over it."""
    b = bright
    return modal(rng, n, f, GLASS, [tau, tau * 0.35, tau * 0.16, tau * 0.08],
                 [1.0, 0.2 * b, 0.1 * b, 0.05 * b], beat=0.0012, strike=strike)


def touch(rng, n, f, tau=0.014, gain=1.0):
    """The fingertip: a tiny soft knock, felt rather than heard. Keeps the glass from beeping."""
    o = thump(n, f * 1.6, f, tau, 0.004, 1.1) + 0.5 * noise_burst(rng, n, 300, 1800, tau * 0.6, 0.001, src=pink(rng, n))
    return gain * norm(o)


def whistle(rng, n, points, length, breath=0.12):
    """A person's whistle: one gliding tone through (time, Hz) points, light vibrato, breath round it."""
    t = tt(n)
    f = np.exp(np.interp(t, [a for a, _ in points], [np.log(b) for _, b in points]))
    f = lp(np.concatenate([np.full(4800, f[0]), f]), 45, 1)[4800:]
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 6.5 * t + rng.uniform(0, 6.28)))
    ph = 2 * np.pi * np.cumsum(f) / SR
    air = svf(white(rng, n), f, 7, "band")
    return (np.sin(ph) + 0.05 * np.sin(2 * ph) + breath * norm(air)) * np.clip((length - t) / 0.03, 0, 1)


def places(rng, name):
    j = jit(rng)
    lead = int(rng.integers(3))
    D, A = 1174.66, 880.0          # D6 and the A below it
    if name == "ui_move":
        # The cursor: a fingertip brushing the glass. Heard hundreds of times, so it is the softest
        # and shortest of all: more touch than note, no bright snap.
        n = int(SR * 0.13)
        o = touch(rng, n, j(430, 0.08), j(0.011, 0.2), rng.uniform(0.75, 1.0))
        add(o, glass(rng, n, D, j(0.026, 0.15), rng.uniform(0.4, 1.0), j(0.003, 0.4)), [0.0, 0.002, 0.005][lead], 0.42)
        return o
    if name == "ui_confirm":
        # A press that lands: a soft knock, then A rising to D, the second note rounder and longer,
        # with its low octave under it for warmth.
        n = int(SR * 0.55)
        o = 0.6 * touch(rng, n, j(230, 0.06), 0.03)
        gap = j(0.062, 0.08)
        add(o, glass(rng, n, A, 0.07, rng.uniform(0.7, 1.2), j(0.003, 0.4)), [0.0, 0.004, 0.008][lead], 0.42)
        add(o, glass(rng, n, D, 0.13, rng.uniform(0.6, 1.0)), gap, 0.55)
        add(o, glass(rng, n, D / 2, 0.11, 0.2, 0.004), gap, 0.32)
        return o
    if name == "ui_back":
        # The same two notes falling, duller and shorter: the pane let go of, a breath of air.
        n = int(SR * 0.34)
        o = 0.4 * touch(rng, n, j(300, 0.06), 0.018)
        gap = j(0.052, 0.08)
        add(o, glass(rng, n, D, 0.035, rng.uniform(0.3, 0.7), j(0.003, 0.4)), [0.0, 0.004, 0.008][lead], 0.36)
        add(o, glass(rng, n, A, 0.07, 0.35, 0.004), gap, 0.5)
        add(o, glass(rng, n, A / 2, 0.06, 0.1, 0.004), gap, 0.28)
        add(o, sweep_band(rng, n, 1500, 500, 1.0, env(n, 0.03, 0.05), src=pink(rng, n)), 0.02, 0.1)
        return o
    if name == "ui_start":
        # Press start: the door into the game opening. A deep soft drum, an open chord on D strummed
        # upward (no third, so it sits over any of the music), a swell of air and glass dust
        # rising out of it, a long quiet ring-out.
        n = int(SR * 2.4); t = tt(n)
        o = 0.42 * thump(n, 146.8, 73.4, 0.24, 0.03, 1.3) + 0.35 * touch(rng, n, 240, 0.04)
        at = 0.0
        for i, f in enumerate([146.83, 220.0, 293.66, 440.0, 587.33, 659.26, 880.0, 1174.66]):   # D A D A D E A D
            add(o, glass(rng, n, f, 1.0 - 0.06 * i, 0.8, 0.005), at, (0.2 + 0.022 * i) * rng.uniform(0.85, 1.1))
            at += j(0.03 + 0.005 * i, 0.12)
        air = np.exp(-((t - 0.55) / 0.33) ** 2)
        o += sweep_band(rng, n, j(500), j(3800), 1.1, air, 0.34, src=pink(rng, n))
        for k in range(int(rng.integers(9, 13))):              # dust: the chord's own notes, high up
            f = [2349.3, 2637.0, 3520.0, 4698.6][int(rng.integers(4))]
            add(o, glass(rng, int(0.5 * SR), f, rng.uniform(0.05, 0.14), 0.3), rng.uniform(0.3, 1.25), rng.uniform(0.04, 0.1))
        return o * np.clip((2.35 - t) / 1.3, 0, 1) ** 1.5      # rings out, never cut off
    if name == "void_pass":
        # Through a dungeon door. The void draws you in (air rushing up a tube, a deep note
        # swelling, glass rung backwards), everything stops for a heartbeat, then you land: a soft
        # deep "fwoomp" with a chest to it, and the new place breathing out round you.
        n = int(SR * 2.1); t = tt(n)
        land = j(0.98, 0.03)      # the old recipe's moment, so the arrival still matches
        u = np.clip(t / land, 0, 1)
        gate = np.clip((land - 0.055 - t) / 0.03, 0, 1)
        swell = u ** 2.4 * gate
        air = svf(pink(rng, n) + 0.3 * white(rng, n), j(260) * j(9.0, 0.1) ** (u ** 1.4), 2.6, "band")
        air *= 1 + 0.35 * np.sin(2 * np.pi * np.cumsum(3 + 11 * u ** 2) / SR + rng.uniform(0, 6.28))
        o = 1.0 * norm(norm(air) * swell)
        low = np.sin(2 * np.pi * np.cumsum(j(62, 0.04) * (1 + 0.8 * u ** 2)) / SR)
        o += 0.17 * norm(sat(low, 1.6) * swell) + 0.3 * norm(hollow(rng, n, j(230), 7, 9.0) * swell)
        back = np.zeros(n)
        m = int(land * SR) - int(0.05 * SR)
        for f in (587.33, 880.0, 1318.5):
            back[:m] += glass(rng, m, f, j(0.24, 0.15), 0.8)[::-1] * rng.uniform(0.6, 1.0)
        o += 0.3 * norm(back)
        k = int(land * SR); r = n - k
        out = 0.34 * thump(r, j(125, 0.06), 56, 0.16, 0.03, 1.5)
        out += 1.0 * norm(svf(hp(pink(rng, r), 140), 260 + 1900 * np.exp(-tt(r) / 0.05), 0.9, "low") * env(r, 0.012, 0.13))
        out += 0.4 * thump(r, j(330, 0.06), 185, 0.08, 0.02, 1.3)
        out += 0.4 * sweep_band(rng, r, j(1700), 420, 0.9, env(r, 0.09, 0.28), src=pink(rng, r))
        for i in range(int(rng.integers(4, 8))):              # a little glass dust settling
            f = [1174.66, 1760.0, 2349.3, 2637.0][int(rng.integers(4))]
            add(out, glass(rng, int(0.5 * SR), f, rng.uniform(0.05, 0.13), 0.4), rng.uniform(0.08, 0.6), rng.uniform(0.03, 0.08))
        o[k:] += out
        return o
    if name == "keeper_chirp":
        # A stall keeper sees you coming: a short friendly two-note whistle that ends upward like
        # "hey there?", and the stall's sign warming up behind it (it lights on the same beat).
        # Three little phrases at slightly different heights, so two greetings in a row differ.
        n = int(SR * 0.62)
        phrase = [([(0, 1175), (0.07, 1480), (0.12, 1400)], [(0, 1480), (0.05, 1500), (0.17, 1980)]),
                  ([(0, 1480), (0.10, 1245)], [(0, 1320), (0.06, 1420), (0.18, 1860)]),
                  ([(0, 1050), (0.06, 1175), (0.11, 1175)], [(0, 1400), (0.10, 1760), (0.18, 1680)])][lead]
        k = rng.uniform(0.94, 1.07)
        ph = [[(a, f * k) for a, f in part] for part in phrase]
        la, lb = j(0.125, 0.12), j(0.2, 0.1)
        o = whistle(rng, n, ph[0], la) * env(n, j(0.012, 0.4), 0.2) * 0.75
        m = int(SR * 0.3)
        add(o, whistle(rng, m, ph[1], lb) * env(m, 0.014, 0.16), la + j(0.035, 0.3))
        add(o, noise_burst(rng, n, 900, 3200, 0.02, 0.008, src=pink(rng, n)), 0.0, 0.1)     # the lips
        sign = np.sin(2 * np.pi * 293.66 * tt(n)) + 0.5 * np.sin(2 * np.pi * 440 * tt(n))
        add(o, norm(sign) * env(n, 0.05, 0.12), 0.05, 0.16)
        add(o, glass(rng, n, 2349.3, 0.08, 0.5), la + lb * 0.8, 0.07)
        return o
    raise KeyError(name)


# ---------------------------------------------------------------- statuses and buffs (step 412, group 2)
# Heard in the thick of a fight, over the hits: each is short, says its material in the first
# instant, and owns a band. A debuff falls or falls apart; a buff rises and stays in tune (D).
# An enemy's `buff_on` is not here: the user preferred its GDScript recipe twice (step 412).
STATUS = foley.STATUSES + ["cleanse", "buff_self"]


def tone(n, points, harm=(1.0,), wob=0.0, rate=6.0):
    """A gliding tone through (time, Hz) points with a few harmonics and an optional slow waver."""
    t = tt(n)
    f = np.exp(np.interp(t, [a for a, _ in points], [np.log(b) for _, b in points]))
    ph = 2 * np.pi * np.cumsum(f * (1 + wob * np.sin(2 * np.pi * rate * t))) / SR
    return norm(sum(g * np.sin((k + 1) * ph) for k, g in enumerate(harm)))


def status(rng, name):
    j = jit(rng)
    lead = int(rng.integers(3))
    if name == "cleanse":
        # Washed clean: water sweeping up and off you, drops flicking away, an open D chord of glass
        # climbing out of it. A reward, so it is in tune.
        n = int(SR * 0.95); t = tt(n)
        o = 0.5 * sweep_band(rng, n, j(700), j(5200), 1.1, np.exp(-((t - 0.17) / 0.12) ** 2), src=pink(rng, n))
        o += 0.35 * droplets(rng, n, 0.12, 0.35, int(j(12, 0.3)))
        at = [0.05, 0.065, 0.085][lead]
        for f, g in ((587.33, 0.45), (880.0, 0.45), (1174.66, 0.5), (1760.0, 0.3)):
            add(o, glass(rng, n, f, 0.19, rng.uniform(0.5, 1.0), 0.004), at, g); at += j(0.05, 0.12)
        return o * np.clip((0.93 - t) / 0.4, 0, 1)
    if name == "buff_self":
        # Your own buff: warm and close. A low glass fifth opening upward under a breath of air.
        n = int(SR * 0.75); t = tt(n)
        o = 0.3 * touch(rng, n, j(240), 0.03) + 0.3 * sweep_band(rng, n, j(400), j(1900), 1.1, np.exp(-((t - 0.13) / 0.1) ** 2), src=pink(rng, n))
        at = [0.0, 0.008, 0.02][lead]
        for f, g in ((293.66, 0.5), (440.0, 0.55), (587.33, 0.6)):
            add(o, glass(rng, n, f, 0.17, rng.uniform(0.8, 1.3), 0.009), at, g); at += j(0.06, 0.1)
        return o * np.clip((0.73 - t) / 0.35, 0, 1)
    raise KeyError(name)


def sin_ramp(n, f0, f1):
    f = np.linspace(f0, f1, n)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


STEPS = ["grass", "dirt", "stone", "wood", "sand", "water", "metal", "mire"]
MELEE = ["longblade", "twinblades", "greatblade", "spear", "rapier", "lance",
         "warhammer", "mace", "flail", "gauntlets", "talons", "breakers", "staff", "wand"]
GUNS = ["handcannon", "rifle", "scattergun", "launcher", "lobber", "burner"]
HITS = ["hit_" + f for f in MELEE + GUNS] + \
       ["hit_slash", "hit_blunt", "hit_shot", "hit_pierce", "hit_crush", "hit_force",
        "impact_flesh", "impact_shell", "impact_spirit", "impact_earth", "impact_heavy"]
OTHER = ["finish_burst", "finish_star", "spell_pillar", "spell_whirl", "spell_rot", "spell_chain", "spell_star", "star_land", "spell_ward", "spell_chant", "spell_ring", "spell_howl",
         "block", "parry", "crit_ring", "hurt", "kill"]
# --- The ascendancy (step 674) --------------------------------------------------------------------------
# A point spent runs down its link for ASCEND_LAND seconds (AscendancyMap.RUN_SECS), then its node takes light. So each sound is a
# rise and a landing, in the menus' key (open D, no third), and what it is made of is the form: Pyrefang's fire catching,
# Magmaul's rock splitting, Flarelock's shot and its burst, Ashveil's candle and a whisper of writing. The capstone is the same thing
# at full size: the whole chord, and a tail that hangs.
ASCEND_LAND = 0.55
ASCEND = ["ascend_" + f for f in ("pyrefang", "magmaul", "flarelock", "ashveil")] + ["ascend_cap_" + f for f in ("pyrefang", "magmaul", "flarelock", "ashveil")]


def ascend(rng, name):
    j = jit(rng)
    cap = name.startswith("ascend_cap_")
    form = name.split("_")[-1]
    n = int(SR * (3.4 if cap else 1.6)); t = tt(n)
    land = ASCEND_LAND
    u = np.clip(t / land, 0, 1)
    rise = u ** 2.4 * np.exp(-np.clip(t - land, 0, None) / 0.05)          # swells, then lets go as it lands
    after = lambda tau: (t >= land) * np.exp(-np.clip(t - land, 0, None) / tau)
    big = 1.6 if cap else 1.0
    o = np.zeros(n)
    if form == "pyrefang":     # a flame running up a trail, then a fire catching
        o += 0.55 * sweep_band(rng, n, 380, j(2600), 0.9, rise, src=pink(rng, n)) * (0.75 + 0.25 * lp(white(rng, n), 22, 1) / 0.05).clip(0.2, 1.6)
        add(o, sweep_band(rng, n, j(1700), 240, 0.8, env(n, 0.012, 0.16 * big), src=pink(rng, n)), land, 0.75)
        add(o, thump(n, 150, j(62), 0.13 * big, 0.02, 1.6), land, 0.6)
        o += 0.32 * particles(rng, n, land, 0.75 * big, int(60 * big), 1400, 6000, 0.0005, 0.002, front=1.7)
        notes, tau, tone = [293.66, 440.0, 587.33], 0.42, 0.7
    elif form == "magmaul":    # stone groaning, cracking open, and the weight of it
        groan = svf(pink(rng, n), 90 + 160 * u, 5.0, "band")
        o += 0.7 * norm(groan * rise) + 0.35 * norm(particles(rng, n, 0.08, land - 0.1, 26, 300, 1800, 0.001, 0.005, front=0.6))
        add(o, crack(rng, n, 500, 3600, 0.018), land, 0.55)
        add(o, thump(n, j(120), 41, 0.24 * big, 0.03, 2.2), land, 1.0)
        o += 0.4 * particles(rng, n, land + 0.02, 0.6 * big, int(34 * big), 250, 1500, 0.002, 0.008, front=1.6)
        notes, tau, tone = [146.83, 220.0, 293.66], 0.5, 0.35
    elif form == "flarelock":  # a shot away, its climb, the burst high up and the sparks coming down
        add(o, crack(rng, n, 700, 4200, 0.012), 0.0, 0.5)
        add(o, thump(n, 170, 70, 0.07, 0.01, 1.8), 0.0, 0.6)
        f = 700 * (j(1900) / 700) ** u
        o += 0.13 * np.sin(2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 11 * t))) / SR) * np.sqrt(u) * (t < land)
        o += 0.22 * sweep_band(rng, n, 900, 3000, 2.0, rise, src=pink(rng, n))
        add(o, room(rng, boom(rng, n, 0.55 * big), 0.3, 0.3), land, 0.75)
        o += 0.35 * particles(rng, n, land + 0.08, 0.9 * big, int(70 * big), 2200, 7500, 0.0004, 0.0018, front=1.3)
        notes, tau, tone = [440.0, 587.33, 880.0], 0.38, 1.0
    else:                      # breath over a wick, a whisper being written, a bowl struck
        whisper = svf(white(rng, n), 2600 + 1500 * lp(white(rng, n), 9, 1) / 0.03, 2.2, "band")
        syll = np.clip(np.sin(2 * np.pi * j(7.5) * t + rng.uniform(0, 6)), 0, 1) ** 0.7
        o += 0.34 * norm(whisper * syll * rise ** 0.6) + 0.16 * norm(whisper * syll * after(0.3 * big))
        o += 0.3 * sweep_band(rng, n, 300, j(900), 1.0, rise, src=pink(rng, n))
        add(o, modal(rng, n, 293.66, [1.0, 2.71, 5.2], [0.8 * big, 0.3, 0.1], [1.0, 0.35, 0.1], beat=0.004, strike=0.004), land, 0.6)
        add(o, touch(rng, n, 200, 0.05), land, 0.4)
        notes, tau, tone = [440.0, 659.26, 880.0], 0.55, 0.5
    # The chord it lands on, the same open D for all four.
    if cap:
        notes = [73.42, 146.83, 220.0] + [f for f in [293.66, 440.0, 587.33, 659.26, 880.0, 1174.66]]
        tau *= 2.1
    for i, f in enumerate(notes):
        add(o, glass(rng, n, f, tau * (1 - 0.05 * i), tone, 0.004), land + i * j(0.030 if cap else 0.018, 0.15), (0.24 if cap else 0.2) * rng.uniform(0.85, 1.1))
    if cap:
        air = np.exp(-((t - land - 0.5) / 0.4) ** 2)
        o += 0.3 * sweep_band(rng, n, j(450), j(3400), 1.1, air, src=pink(rng, n))
        add(o, thump(n, 110, 36.7, 0.5, 0.05, 1.5), land, 0.8)
        o += 0.12 * tinkle(rng, n, land + 0.25, 1.6, 16, 1174.66, 5200, (0.05, 0.16), front=1.2)
    end = 3.35 if cap else 1.57
    return o * np.clip((end - t) / (1.5 if cap else 0.7), 0, 1) ** 1.4


HAZARDS = ["shock_hum", "shock_crackle", "shock_zap", "shock_tick", "geyser_rumble", "geyser_burst",
           "spore_hiss", "spore_burst"]
SOUNDS = (["step_" + s for s in STEPS] + ["whoosh", "whoosh_heavy"] + ["swing_" + f for f in MELEE]
          + ["fire_" + g for g in GUNS] + ["blast_launcher", "blast_lobber"] + HITS + OTHER + HAZARDS + LEVIATHAN + UI + ASCEND + PLACES + STATUS
          + [n for n in foley.STRIKES + foley.SIGNALS + foley.EMERGE + foley.SIEGE + foley.FINISH + foley.SPELLS + foley.PUZZLES + foley.SWAMP + foley.MACHINES + foley.SKY + foley.DEEP if n not in HITS and n != "blast"])

# Loudness of the old GDScript recipe for each sound (peak 50 ms RMS in dBFS, mean of the
# variants), so the in-game mix as tuned still holds. Hits and their layers sit HOT dB above it.
OLD_LOUD = {"step_grass": -12.8, "step_dirt": -13.2, "step_stone": -14.9, "step_wood": -10.4, "step_sand": -18.4, "step_water": -11.4, "step_metal": -14.0, "step_mire": -12.3, "whoosh": -9.2, "whoosh_heavy": -9.6, "hit_longblade": -11.4, "hit_twinblades": -12.2, "hit_greatblade": -9.0, "hit_spear": -9.6, "hit_rapier": -12.6, "hit_lance": -8.2, "hit_warhammer": -7.9, "hit_mace": -8.4, "hit_flail": -8.2, "hit_gauntlets": -8.9, "hit_talons": -10.0, "hit_breakers": -8.2, "hit_handcannon": -9.5, "hit_rifle": -10.8, "hit_scattergun": -8.6, "hit_launcher": -8.2, "hit_lobber": -7.5, "hit_burner": -8.8, "hit_slash": -10.4, "hit_blunt": -7.8, "hit_shot": -9.8, "hit_pierce": -11.4, "hit_crush": -7.2, "hit_force": -9.1, "impact_flesh": -8.4, "impact_shell": -10.1, "impact_spirit": -10.8, "impact_earth": -6.6, "impact_heavy": -6.0, "block": -9.4, "parry": -9.8, "crit_ring": -8.4, "hurt": -8.0, "kill": -6.3,
            "shock_hum": -6.3, "shock_crackle": -12.8, "shock_zap": -9.4, "shock_tick": -12.9, "geyser_rumble": -6.4,
            "geyser_burst": -8.7, "spore_hiss": -8.8, "spore_burst": -10.0,
            "lev_roar": -7.6, "lev_breach": -8.0, "lev_crash": -8.0, "crystal_shatter": -10.3, "water_jet": -9.2,
            "flask_smash": -11.7, "burrow_rumble": -7.5,
            # step 51: the wall pipes and the Spout Pups (new sounds: matched to their neighbours)
            "pipe_charge": -11.0, "pipe_beam": -6.5, "pup_spit": -10.5, "pup_splash": -8.5,
            # step 412: the menus and places
            "ui_move": -12.5, "ui_confirm": -8.8, "ui_back": -8.2, "ui_start": -9.6, "void_pass": -5.6, "keeper_chirp": -5.0,
            "status_on": -8.2, "status_burn": -8.2, "status_bleed": -8.2, "status_poison": -10.6, "status_chill": -10.5, "status_shock": -7.7, "status_numb": -6.0, "status_weaken": -7.4, "status_exposed": -11.5, "jolt": -9.8, "cleanse": -8.5, "buff_on": -6.8, "buff_self": -8.2, "guard_up": -8.4}
# Made here, not from recordings, but set as loud to the ear as their neighbours that are (foley.HEARD, step 528).
HEARD = {"swing_staff": -13.5, "hit_staff": -10.0, "finish_burst": -9.0,
         "swing_wand": -15.5, "hit_wand": -12.0, "finish_star": -11.0, "spell_pillar": -9.0,
         "spell_whirl": -10.0, "spell_rot": -11.0, "spell_chain": -10.0, "spell_star": -12.5, "star_land": -8.5, "spell_ward": -11.0, "spell_chant": -10.5, "spell_ring": -13.0, "spell_howl": -10.5}   # the wand is heard four times a second (step 535)
HOT = 1.5
# Sounds the old recipes never had: swings near the old whoosh (light ones a little under),
# shots and blasts a little over the old blast.
NEW_LOUD = {**{n: (-8.8 if n.startswith("ascend_cap_") else -10.5) for n in ASCEND},
            "swing_rapier": -11.0, "swing_twinblades": -11.0, "swing_talons": -11.0, "swing_gauntlets": -11.0,
            "swing_spear": -10.5, "swing_longblade": -10.0, "swing_lance": -9.5, "swing_mace": -9.5,
            "swing_flail": -9.5, "swing_breakers": -9.5, "swing_greatblade": -9.0, "swing_warhammer": -9.0,
            "fire_handcannon": -8.0, "fire_rifle": -8.0, "fire_scattergun": -7.5, "fire_launcher": -8.5,
            "fire_lobber": -10.0, "fire_burner": -9.0, "blast_launcher": -7.0, "blast_lobber": -8.0}


def short_rms_db(x, win=0.05):
    w = min(int(win * SR), len(x))
    p = np.convolve(x * x, np.ones(w) / w, mode="valid")
    return 10 * np.log10(p.max() + 1e-12)


def target_loudness(name):
    if name in NEW_LOUD:
        return NEW_LOUD[name]
    return OLD_LOUD[name] + (HOT if name.startswith(("hit", "impact", "kill", "parry")) else 0.0)


def render(name, variant):
    rng = np.random.default_rng(zlib.crc32(name.encode()) * 31 + variant * 7919 + 17)
    if FOLEY and foley.owns(name):
        x = room(rng, norm(foley.combat(sys.modules[__name__], rng, name, variant)), 0.08 if name.startswith(("hit", "impact", "swing")) else 0.16, 0.07)
    elif name.startswith("step_"):
        x = footstep(rng, name[5:])
    elif name in ("whoosh", "whoosh_heavy"):
        x = whoosh(rng, name == "whoosh_heavy")
    elif name.startswith("swing_"):
        x = swing(rng, name[6:])
    elif name.startswith("fire_"):
        x = sat(norm(fire(rng, name[5:])), 1.4)
    elif name.startswith("blast_"):
        x = room(rng, sat(norm(blast(rng, name[6:])), 1.5), 0.25, 0.15)
    elif name in LEVIATHAN:
        x = room(rng, sat(norm(leviathan(rng, name)), 1.2), 0.2 if name != "flask_smash" else 0.1, 0.14)
    elif name in UI:
        x = room(rng, sat(norm(places(rng, name)), 1.05), 0.16, 0.05)   # played flat, never in the world
    elif name in ASCEND:
        x = room(rng, sat(norm(ascend(rng, name)), 1.1), 0.3 if name.startswith("ascend_cap_") else 0.18, 0.12)
    elif name in STATUS:
        x = status(rng, name)
        x *= np.clip(np.linspace(2.5, 0, len(x)), 0, 1)   # the last 40 % fades: never cut off mid-note
        x = room(rng, sat(norm(x), 1.15), 0.1, 0.09)
    elif name in PLACES:
        x = room(rng, sat(norm(places(rng, name)), 1.15), 0.3 if name == "void_pass" else 0.12, 0.13)
    elif name in HAZARDS:
        x = room(rng, sat(norm(hazard(rng, name)), 1.2), 0.18, 0.12)   # the Spire's stone hall
    else:
        x = hit(rng, name)
        x = sat(norm(x), 1.15)   # round 3: cleaner (was 1.3)
        x = room(rng, x, 0.09 if name.startswith(("hit", "impact")) else 0.14, 0.1)
    x = finish(x)
    if FOLEY and (foley.owns(name) or name in HEARD):
        x *= 10 ** ((HEARD.get(name, foley.HEARD.get(name, -14.5)) - foley.heard_db(x)) / 20)
    else:
        x *= 10 ** ((target_loudness(name) - short_rms_db(x)) / 20)
    if np.max(np.abs(x)) > 0.97:
        x = 0.97 * np.tanh(x / 0.97)   # a soft ceiling rather than squashing it all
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
    names = names or [n for n in SOUNDS if n not in foley.WAITING]
    if FOLEY and any(foley.owns(n) for n in names) and not os.path.exists(os.path.join(foley.SRC, "catalogue.json")):
        sys.exit("These need the CC0 recordings (docs/audio/README.md 1h): set SF_SOUND_SOURCES, or bake other names.")
    os.makedirs(out, exist_ok=True)
    for name in names:
        for v in range(STEP_VARIANTS if name.startswith("step_") else VARIANTS):
            x = render(name, v)
            path = os.path.join(out, "%s_%d.%s" % (name, v, "wav" if wav else "ogg"))
            if wav:
                sf.write(path, x, SR, subtype="PCM_16")
            else:
                sf.write(path, x, SR, format="OGG", subtype="VORBIS")
        print("%-18s %.2fs  peak %.2f  rms %.1f dB" % (name, len(x) / SR, np.max(np.abs(x)), short_rms_db(x)))


if __name__ == "__main__":
    main(sys.argv[1:])
