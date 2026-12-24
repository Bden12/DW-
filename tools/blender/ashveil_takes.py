"""Three looks for Ashveil, the spell evolution (step 521, docs/PLAN-new-forms.md row A3), for the owner to choose from.

    blender --background --factory-startup --python tools/blender/ashveil_takes.py -- <out_dir> <veil|scribe|smoulder> [texture size]

The grown fox of flarelock_takes.py, slight and long: a caster. Each look reshapes the coat its own way into something a spell
could come from: a cloak of fur burning away at its hem, long sleeves and a tail like a brush, or a mane and tail of smoke.
Writes <take>.glb and <take>.json. These are posed statues, not rigged models.
"""
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cindrel_takes import EMBER, HOT, along, arm, coat, soot, tail, torso, union  # noqa: E402
from flarelock_takes import chest_flame, face, hind  # noqa: E402
from hero_kit import Hero, Part, col, lock, mix, ramp, smooth, tube, unit, vnoise  # noqa: E402
from kit import Sculpt, ball, blob, limb  # noqa: E402

ASH, SMOKE, CHAR = col("a39a9c"), col("6c646c"), col("2a252c")
SLIM = [(blob((0, 0.95, 0.01), (0.122, 0.118, 0.108)), 0.05), (blob((0, 1.10, 0.0), (0.100, 0.14, 0.086)), 0.08), (blob((0, 1.27, -0.005), (0.146, 0.155, 0.116)), 0.08),
        (blob((0, 1.44, 0.0), (0.076, 0.13, 0.076)), 0.06), (blob((0.130, 1.345, 0.0), (0.068, 0.060, 0.066)), 0.05)]
RUFF = [((0.0, 1.50, -0.07), (0.0, 1.27, -0.200), 0.055, (0, 0, -0.03)), ((0.06, 1.50, -0.06), (0.095, 1.32, -0.185), 0.053, (0.015, 0, -0.02)),
        ((0.10, 1.49, -0.03), (0.205, 1.39, -0.10), 0.052, (0.02, 0.01, -0.01))]
CALM = dict(cleft=(-0.066, -0.104), fang=[], line=[(-0.116, -0.080, -0.215), (-0.102, -0.092, -0.245), (-0.074, -0.110, -0.310), (-0.034, -0.120, -0.385), (0.0, -0.105, -0.415),
                                                   (0.034, -0.120, -0.385), (0.074, -0.110, -0.310), (0.102, -0.092, -0.245), (0.116, -0.080, -0.215)])
THIN = dict(r=(0.054, 0.044, 0.042), size=1.28, tris=2400)


def fire_paint(base, top):
    base = np.array(base, float)
    return lambda p, n: ramp(np.clip(np.linalg.norm(p - base, axis=1) / top, 0, 1),
                             [(0.0, col("fff0b0")), (0.2, col("ffd25a")), (0.45, col("ff9a22")), (0.75, col("fb6410")), (1.0, col("d93406"))])


def palm_fire(h, name, c, k=1.0, lean=(0.02, 0, 0.03)):
    """The spell being cast: a small flame over an open palm."""
    c, l = np.array(c, float), np.array(lean, float)
    g = Sculpt()
    g.add(tube([(*c, 0.030 * k), (*(c + (0, 0.060 * k, 0)), 0.056 * k), (*(c + l + (0, 0.150 * k, 0)), 0.036 * k), (*(c + l * 2.4 + (0, 0.260 * k, 0)), 0.003)], 14))
    g.add(tube([(*(c + (0.02 * k, 0.03 * k, 0)), 0.026 * k), (*(c + (0.060 * k, 0.095 * k, 0)), 0.022 * k), (*(c + (0.056 * k, 0.165 * k, 0.01)), 0.003)], 10), k=0.02)
    g.add(tube([(*(c + (-0.02 * k, 0.03 * k, 0)), 0.026 * k), (*(c + (-0.055 * k, 0.080 * k, 0)), 0.020 * k), (*(c + (-0.066 * k, 0.135 * k, 0.0)), 0.003)], 10), k=0.02)
    h.add(Part(name, g, 0.006, 420, fire_paint(c, 0.27 * k), mat="glow", streak=0, shade=False))


def cinders(h, rows):
    """Loose sparks round the fox. In the game these are particles, not part of the body."""
    g = Sculpt()
    for x, y, z, r in rows:
        g.add(blob((x, y, z), (r, r * 1.5, r * 0.7), (20 * x * 9, 40, 300 * z)))
    h.add(Part("cinders", g, 0.005, 40 * len(rows), lambda p, n: np.tile(col("ff8a22"), (len(p), 1)), mat="glow", streak=0, shade=False))


def burnt(f, ends, char, rim=0.016, tuft=0.035):
    """A hem burning away like paper: grey ash, a line of ember where the fire has got to, then black. ends: the points of the lowest locks."""
    pts = np.array(ends, float)
    ang = np.arctan2(pts[:, 2], pts[:, 0])

    def up(p):          # height over the hem, which goes up and down with the locks' points
        a = np.arctan2(p[:, 2], p[:, 0])
        w = np.exp(-((np.angle(np.exp(1j * (a[:, None] - ang[None])))) / 0.16) ** 2) + 1e-9
        return p[:, 1] - (w @ pts[:, 1]) / w.sum(1)
    f.mark(lambda p: up(p) - char * 3.3, ASH, tuft=0.16, soft=0.05)
    f.mark(lambda p: up(p) - char * 1.9, SMOKE, tuft=0.08, soft=0.03)
    f.mark(lambda p: up(p) - char - rim, lambda p, n: mix(np.tile(EMBER, (len(p), 1)), HOT, vnoise(p / 0.02, 8)), tuft=tuft, soft=0.004)
    f.mark(lambda p: up(p) - char + rim, soot, tuft=tuft, soft=0.004)


def veil():
    """A - Veil: calm, half-lidded eyes; ears laid back; a cloak of long fur to the calves whose hem is burning away to ash."""
    h = Hero()
    face(h, (0.0, 1.655, -0.07), 0.77, rot=(4, -6, 0), mouth=CALM,
         ear=dict(base=(0.140, 0.165, 0.05), tip=(0.400, 0.400, 0.360), face=(0.55, 0.45, -1), w=0.112, cup=0.055, bend=-0.03),
         lid=dict(top=0.08, tilt=0.10, curve=-0.30, low=-0.52, lowtilt=0.08, lowcurve=0.40), lid2=dict(top=0.08, tilt=0.10, curve=-0.30, low=-0.52, lowtilt=0.08, lowcurve=0.40),
         crown=[((0.0, 0.205, 0.0), (0.02, 0.330, 0.20), 0.050, (0.0, 0.05, 0.0)), ((0.05, 0.195, 0.03), (0.075, 0.285, 0.22), 0.042, (0, 0.04, 0)), ((-0.05, 0.195, 0.03), (-0.06, 0.285, 0.22), 0.042, (0, 0.04, 0))])
    torso(h, SLIM, ruff=RUFF, core=((0, 1.165, -0.115), 0.040), flame=chest_flame(1.16, -0.115, 0.95), extra=[], back=[], tris=4600)
    m, ends = Sculpt(), []
    for row, (y, y1, r0, r1, rad, n, gap) in enumerate(((1.26, 0.27, 0.125, 0.400, 0.080, 12, 13), (1.38, 0.62, 0.135, 0.330, 0.078, 10, 0), (1.45, 0.96, 0.125, 0.295, 0.074, 9, 0), (1.53, 1.24, 0.085, 0.240, 0.066, 9, 0))):
        for i in range(n):
            deg = (-24 if row < 2 else -30) + (228 if row < 2 else 240) * i / (n - 1)
            if gap and abs(deg - 90) < gap:         # the tail comes out here
                deg += gap if deg >= 90 else -gap
            g = math.radians(deg)
            o = np.array([math.cos(g), 0, math.sin(g)])
            a = np.array([0, y, 0.0]) + o * r0 * (1.15, 1, 0.85)
            b = np.array([0, y1 + (0.13 if row == 0 else 0.055) * ((i + row) % 2) + 0.10 * max(-o[2], 0), 0.03]) + o * r1 * (1.0, 1, 1.05)
            m.add(lock(a, b, rad * (1.0 if row else 1.05), o * 0.045, n=12, belly=0.5), k=0.012)
            if row == 0:
                ends.append(b)
    k = Part("cloak", m, 0.0064, 7600, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.2)
    burnt(k, ends, 0.20)
    h.add(k)
    arm(h, "arm0", (0.140, 1.345, 0.0), (0.262, 1.140, -0.110), (0.205, 1.150, -0.345), (-0.15, 0.10, -1), (0.0, 1, 0.1), fist=False, cuff=0.078, cufflen=0.14, **THIN)
    palm_fire(h, "spell", h.parts[-1].grip + (0, 0.055, 0), 1.0)
    arm(h, "arm1", (-0.140, 1.345, 0.0), (-0.275, 1.120, -0.075), (-0.330, 0.945, -0.235), (-0.25, -0.75, -0.6), (0.55, -0.5, 0.3), fist=False, cuff=0.078, cufflen=0.14, **THIN)
    hind(h, "leg0", (0.072, 0.92, 0.0), (0.100, 0.56, -0.060), (0.105, 0.27, 0.080), (0.110, 0.115, 0.035), (0.20, -1), (0.094, 0.066, 0.048), cuff_y=0.38)
    hind(h, "leg1", (-0.072, 0.92, 0.0), (-0.110, 0.56, -0.090), (-0.120, 0.27, 0.030), (-0.125, 0.115, -0.015), (-0.22, -1), (0.094, 0.066, 0.048), cuff_y=0.38)
    tail(h, [(0, 0.90, 0.09, 0.048), (0.0, 0.62, 0.24, 0.070), (0.03, 0.36, 0.46, 0.098), (0.12, 0.27, 0.74, 0.108), (0.26, 0.34, 0.99, 0.084), (0.36, 0.50, 1.10, 0.044)], [],
         [[(0.355, 0.48, 1.095, 0.042), (0.395, 0.60, 1.14, 0.068), (0.385, 0.75, 1.16, 0.050), (0.435, 0.91, 1.17, 0.020), (0.50, 0.99, 1.17, 0.002)],
          [(0.39, 0.53, 1.11, 0.038), (0.46, 0.62, 1.15, 0.030), (0.50, 0.73, 1.16, 0.004)], [(0.33, 0.53, 1.11, 0.038), (0.31, 0.64, 1.14, 0.028), (0.32, 0.75, 1.15, 0.004)]], band=(0.74, 0.06), tris=4000, neat=True, deep=0.3)
    cinders(h, [(0.40, 0.62, 0.16, 0.011), (-0.42, 0.74, 0.12, 0.013), (-0.36, 1.02, 0.36, 0.010), (0.33, 0.92, 0.42, 0.012), (-0.22, 0.52, 0.50, 0.010), (0.47, 1.10, 0.22, 0.009), (-0.50, 1.22, 0.24, 0.009), (0.20, 1.18, 0.52, 0.009)])
    return h, dict(h=0.98, head=1.70)


def glyph(sc, x, y, k, kind):
    """One sign of the script, laid on the sculpt from behind: our own shapes, made of a flame, a ring, a curl and a moon."""
    t = np.linspace(0, 1, 15)
    turn = lambda a, b, r0, r1: np.stack([(r0 + (r1 - r0) * t) * np.cos(a + (b - a) * t), (r0 + (r1 - r0) * t) * np.sin(a + (b - a) * t)], 1)   # noqa: E731
    flame = np.stack([0.75 * np.sin(2 * math.pi * t) * (1 - t) ** 0.4, -0.8 + 1.9 * np.where(t < 0.5, t * 2, 2 - 2 * t) ** 1.2], 1)
    lines, dots = [([flame], [(0, -0.25)]), ([turn(0.4, 5.9, 0.8, 0.8)], [(0, 0), (1.35, 0), (-1.35, 0)]), ([turn(-1.2, 7.6, 0.95, 0.10)], [(1.2, 0.9), (-1.2, -0.9)]),
                   ([turn(3.5, 5.95, 0.95, 0.95)], [(0, 0.15), (-0.75, 0.55), (0.75, 0.55)])][kind % 4]

    def on(px, py):
        z = np.linspace(0.6, 0, 260)
        q = np.stack([np.full(260, x + k * px), np.full(260, y + k * py), z], 1)
        return q[int(np.argmax(sc.field(q) < 0))]
    out = [tube([(*on(*q), k * 0.17) for q in line], 24) for line in lines]
    return out + [ball(tuple(on(*q)), k * 0.22) for q in dots]


def sleeve(h, name, E, W, n=7, drop=0.36, rad=0.052):
    """Fur grown long under the forearm, from elbow to wrist, hanging like a wide sleeve."""
    E, W = np.array(E, float), np.array(W, float)
    sc, ends = Sculpt(), []
    fore = unit(W - E)
    side = unit(np.cross(fore, (0, 1, 0)))
    for i in range(n):
        u = i / (n - 1)
        for j in (-1, 1):
            a = E + (W - E) * (0.02 + 0.86 * u) + side * j * 0.022
            b = a + np.array([0, -drop * (0.62 + 0.38 * math.sin(math.pi * (0.25 + 0.6 * u)) + 0.10 * (i % 2)), 0]) + side * j * 0.055 - fore * 0.10 * (1 - u) + fore * 0.02
            sc.add(lock(a, b, rad, side * j * 0.022, n=11, belly=0.5), k=0.012)
            ends.append((a, b))
    f = Part(name, sc, 0.0058, 2600, soot, (0, -1, 0))
    pts = np.array([b for _, b in ends])
    f.mark(lambda p: np.min(np.linalg.norm(p[:, None] - pts[None], axis=2), axis=1) - 0.060, lambda p, n: mix(np.tile(EMBER, (len(p), 1)), HOT, vnoise(p / 0.02, 8) * 0.7), tuft=0.035, soft=0.006)
    h.add(f)


def scribe():
    """B - Scribe: proud and upright; long black sleeves dipped in ember, a line of glowing script down the back, a tail like a great brush."""
    h = Hero()
    f = face(h, (0.0, 1.66, -0.07), 0.77, rot=(0, -8, 3),
             ear=dict(base=(0.125, 0.180, 0.03), tip=(0.235, 0.700, 0.10), face=(0.28, 0.0, -1), w=0.100, cup=0.055, bend=-0.03),
             lid=dict(top=0.30, tilt=0.15, curve=-0.38, low=-0.50, lowtilt=0.13, lowcurve=0.40), lid2=dict(top=0.38, tilt=0.14, curve=-0.38, low=-0.52, lowtilt=0.13, lowcurve=0.40),
             crown=[((0.0, 0.205, -0.03), (0.05, 0.350, 0.13), 0.054, (-0.02, 0.05, -0.02)), ((0.05, 0.20, 0.0), (0.115, 0.300, 0.15), 0.042, (0, 0.04, 0)), ((-0.05, 0.20, 0.0), (-0.045, 0.310, 0.16), 0.042, (0, 0.04, 0))], nape=[])
    f.mark(union([blob((0.0, y, -0.24), (w, t, 0.12)) for y, w, t in ((0.150, 0.0105, 0.030), (0.098, 0.0125, 0.0125))], 0.002), EMBER, soft=0.003)     # a sign on the brow
    torso(h, SLIM, ruff=RUFF + [((0.09, 1.49, 0.04), (0.185, 1.39, 0.10), 0.050, (0.01, 0.01, 0))], core=((0, 1.165, -0.115), 0.040), flame=chest_flame(1.16, -0.115, 0.95),
          extra=[((0.10, 0.94, 0.05), (0.170, 0.81, 0.10), 0.044, (0.01, 0, 0))], back=[((0, 1.43, 0.13), (0, 0.98, 0.12), 0.088, 0.050)], tris=6400)
    t = h.parts[-2]
    for i, y in enumerate((1.365, 1.255, 1.145, 1.045)):
        for s in glyph(t.sc, 0.0, y, 0.046, i):
            t.mark(s, lambda p, n: np.tile(col("ff9428"), (len(p), 1)), tuft=0.003, soft=0.002)
    S0, E0, W0 = (0.140, 1.345, 0.0), (0.330, 1.255, -0.075), (0.345, 1.330, -0.330)
    arm(h, "arm0", S0, E0, W0, (0.05, 0.30, -1), (-0.15, 1, 0.3), fist=False, cuff=0.080, cufflen=0.17, **THIN)
    palm_fire(h, "spell", h.parts[-1].grip + (0, 0.055, 0), 0.95)
    sleeve(h, "sleeve0", E0, W0, drop=0.44)
    S1, E1, W1 = (-0.140, 1.345, 0.0), (-0.300, 1.150, 0.050), (-0.215, 1.060, -0.175)
    arm(h, "arm1", S1, E1, W1, (0.55, -0.15, -0.8), (0.75, 0.15, 0.55), cuff=0.080, cufflen=0.17, **THIN)
    sleeve(h, "sleeve1", E1, W1, drop=0.44)
    hind(h, "leg0", (0.075, 0.92, 0.0), (0.120, 0.56, -0.065), (0.130, 0.27, 0.085), (0.135, 0.115, 0.040), (0.25, -1), (0.098, 0.069, 0.050), cuff_y=0.38)
    hind(h, "leg1", (-0.075, 0.92, 0.0), (-0.115, 0.56, -0.040), (-0.125, 0.27, 0.115), (-0.130, 0.115, 0.070), (-0.22, -1), (0.098, 0.069, 0.050), cuff_y=0.38)
    rows = [(0, 0.92, 0.09, 0.046), (0.05, 0.80, 0.28, 0.044), (0.17, 0.72, 0.49, 0.048), (0.33, 0.80, 0.66, 0.086), (0.44, 1.00, 0.72, 0.138), (0.50, 1.23, 0.71, 0.108), (0.545, 1.44, 0.67, 0.040), (0.565, 1.54, 0.65, 0.010)]
    tail(h, rows, [(0.44 + 0.07 * (a % 3), 60 * a, 0.30, 0.5) for a in range(6)] + [(0.60, 72 * a + 20, 0.24, 0.45) for a in range(5)],
         [[(0.548, 1.45, 0.668, 0.030), (0.562, 1.53, 0.655, 0.036), (0.570, 1.62, 0.640, 0.020), (0.595, 1.71, 0.625, 0.002)]], band=(0.74, 0.09), tris=4600, neat=True, deep=0.3, flametris=420,
         strokes=((-100, 0.16), (-30, 0.10), (40, 0.18), (110, 0.10), (180, 0.14)))
    b = h.parts[-2]
    ln = h.tail_along
    b.mark(lambda p: np.abs(ln(p)[0] - 0.40) * 1.5 - 0.020, soot, tuft=0.006)          # the brush's ferrule
    b.mark(lambda p: np.abs(ln(p)[0] - 0.40) * 1.5 - 0.006, EMBER, tuft=0.002)
    return h, dict(h=1.10, head=1.72)


def curl(a, b, r, up, back):
    """A lock of smoke: thick, sinking a little, its end curling up and over."""
    a, b, up, back = (np.array(q, float) for q in (a, b, up, back))
    return tube([(*a, r * 0.80), (*(a + (b - a) * 0.35 + up * 0.25), r), (*(a + (b - a) * 0.70 - up * 0.10), r * 0.66), (*(b + up * 0.45), r * 0.27), (*(b + up + back), 0.003)], 16)


def smoke(f, reach, stops):
    """White fur that turns to ash, smoke and char along `reach` (0-1)."""
    for at, c, tuft in zip(stops, (ASH, SMOKE, CHAR), (0.09, 0.07, 0.05)):
        f.mark(lambda p, at=at: at - reach(p), c, tuft=tuft, soft=0.03)


SMOULDER = dict(mouth=dict(fang=[((0.045, -0.112, -0.355), (0.047, -0.140, -0.362), 0.0105), ((-0.045, -0.112, -0.355), (-0.047, -0.140, -0.362), 0.0105)]),
         ear=dict(base=(0.150, 0.170, 0.04), tip=(0.400, 0.500, 0.190), face=(0.35, 0.05, -1), w=0.108, cup=0.055, bend=-0.03),
         lid=dict(top=0.30, tilt=0.24, curve=-0.38, low=-0.50, lowtilt=0.13, lowcurve=0.40), lid2=dict(top=0.30, tilt=0.24, curve=-0.38, low=-0.50, lowtilt=0.13, lowcurve=0.40),
         crown=[((0.0, 0.205, -0.05), (0.03, 0.400, 0.12), 0.056, (0.0, 0.06, -0.03)), ((0.055, 0.20, -0.02), (0.10, 0.340, 0.17), 0.046, (0.01, 0.05, 0)), ((-0.055, 0.20, -0.02), (-0.07, 0.350, 0.17), 0.046, (-0.01, 0.05, 0))])
TORSO = [(blob((0, 0.93, 0.03), (0.124, 0.118, 0.110)), 0.05), (blob((0, 1.07, 0.01), (0.102, 0.14, 0.088)), 0.08), (blob((0, 1.22, -0.035), (0.150, 0.155, 0.118)), 0.08),
            (blob((0, 1.37, -0.075), (0.078, 0.12, 0.080)), 0.06), (blob((0.134, 1.295, -0.045), (0.070, 0.062, 0.068)), 0.05)]
MANE = ((0.0, 1.50, -0.03, 0.02, 1.52, 0.46, 0.074), (0.07, 1.47, -0.03, 0.17, 1.45, 0.41, 0.068), (-0.07, 1.47, -0.03, -0.15, 1.47, 0.42, 0.068), (0.11, 1.41, -0.04, 0.29, 1.32, 0.30, 0.062),
                                (-0.11, 1.41, -0.04, -0.29, 1.33, 0.30, 0.062), (0.04, 1.40, 0.02, 0.08, 1.27, 0.38, 0.070), (-0.05, 1.40, 0.02, -0.09, 1.26, 0.37, 0.070), (0.0, 1.32, 0.03, 0.0, 1.10, 0.30, 0.064))


def smoulder():
    """C - Smoulder: wild and leaning into the cast; the mane streams back as smoke, the tail is a rolling plume with fire in its folds."""
    h = Hero()
    face(h, (0.0, 1.565, -0.17), 0.77, rot=(-3, -8, -3), **SMOULDER)
    torso(h, TORSO, ruff=[((0.0, 1.43, -0.15), (0.0, 1.21, -0.265), 0.056, (0, 0, -0.03)), ((0.06, 1.43, -0.14), (0.10, 1.25, -0.250), 0.054, (0.015, 0, -0.02)), ((0.10, 1.42, -0.10), (0.215, 1.32, -0.16), 0.052, (0.02, 0.01, -0.01))],
          core=((0, 1.120, -0.128), 0.042), flame=chest_flame(1.12, -0.13, 1.0), extra=[((0.10, 0.92, 0.06), (0.170, 0.79, 0.11), 0.044, (0.01, 0, 0))],
          back=[((0, 1.10, 0.13), (0, 0.92, 0.13), 0.034, 0.005)], tris=5400)
    m = Sculpt()          # the mane: long curling locks thrown back from the neck
    for x, y, z, X, Y, Z, r in MANE:
        m.add(curl((x, y, z), (X, Y, Z), r, (0, 0.115, 0), (0, 0, -0.045)), k=0.012)
    k = Part("mane", m, 0.0062, 4600, coat, (0, 0, 1))
    smoke(k, lambda p: p[:, 2], (0.11, 0.21, 0.32))
    h.add(k)
    arm(h, "arm0", (0.142, 1.300, -0.045), (0.345, 1.150, -0.150), (0.395, 1.110, -0.420), (0.10, 0.25, -1), (0.0, 1, 0.25), fist=False, cuff=0.082, cufflen=0.13, **THIN)
    q = h.parts[-1].grip + np.array((0, 0.055, 0.0))
    palm_fire(h, "spell", q, 1.15, (0.0, 0, 0.05))
    arm(h, "arm1", (-0.142, 1.300, -0.045), (-0.330, 1.180, 0.090), (-0.440, 1.340, -0.080), (-0.25, 0.75, -0.45), (0.35, 0.35, -0.9), fist=False, cuff=0.082, cufflen=0.13, **THIN)
    hind(h, "leg0", (0.075, 0.90, 0.02), (0.150, 0.56, -0.130), (0.165, 0.26, 0.000), (0.170, 0.115, -0.050), (0.25, -1), (0.098, 0.070, 0.051), cuff_y=0.38)
    hind(h, "leg1", (-0.075, 0.90, 0.03), (-0.130, 0.55, 0.030), (-0.150, 0.27, 0.215), (-0.155, 0.115, 0.180), (-0.35, -1), (0.098, 0.070, 0.051), cuff_y=0.38)
    path = tube([(0, 0.90, 0.11, 0.050), (-0.04, 0.76, 0.30, 0.070), (-0.13, 0.70, 0.52, 0.088), (-0.25, 0.78, 0.73, 0.095), (-0.33, 0.96, 0.86, 0.085), (-0.36, 1.14, 0.90, 0.060)], 40).path
    way = unit(np.gradient(path[:, :3], axis=0))
    s = Sculpt()
    s.add(tube([tuple(q) for q in path[:24:4]], 24))
    n = len(path) - 1
    for i in range(22):
        u = 0.14 + 0.76 * i / 21
        q, t = path[int(u * n)], way[int(u * n)]
        g = 2.4 * i          # round and round the tail, each lock over the last
        s1 = unit(np.cross(t, (1.0, 0.1, 0.2)))
        o = s1 * math.cos(g) + np.cross(s1, t) * math.sin(g)
        ln = 0.30 + 0.10 * math.sin(math.pi * u)
        s.add(curl(q[:3] + o * q[3] * 0.35, q[:3] + t * ln * 0.80 + o * (0.10 + 0.17 * u), 0.066 + 0.024 * math.sin(math.pi * u), (0, 0.10, 0) + o * 0.03, -t * 0.05), k=0.010)
    k = Part("plume", s, 0.0064, 6000, coat, lambda p, f=along(path): f(p)[1])
    way_along = along(path)
    smoke(k, lambda p: way_along(p)[0] * 0.9 + 0.55 * np.clip(np.min(np.linalg.norm(p[:, None] - path[None, ::2, :3], axis=2), axis=1) - 0.09, 0, 1), (0.34, 0.54, 0.76))
    h.add(k)
    g = Sculpt()        # the fire it all comes off
    g.add(tube([tuple(q[:3]) + (0.074,) for q in path[14:n - 1:3]], 24))
    e = path[-1][:3]
    g.add(tube([(*(e - way[-1] * 0.06), 0.070), (*(e + (0, 0.09, 0.01)), 0.080), (*(e + (0.02, 0.24, 0.0)), 0.050), (*(e + (0.0, 0.38, -0.03)), 0.020), (*(e + (0.05, 0.48, -0.05)), 0.002)], 16), k=0.03)
    h.add(Part("flame", g, 0.0066, 1500, fire_paint(e - way[-1] * 0.06, 0.55), mat="glow", streak=0, shade=False))
    cinders(h, [(-0.24, 1.45, 0.80, 0.013), (-0.16, 1.40, 0.70, 0.010), (-0.42, 1.36, 0.86, 0.010), (-0.10, 1.55, 0.74, 0.009), (-0.52, 1.18, 0.95, 0.010), (0.10, 1.66, 0.55, 0.009), (-0.05, 0.98, 0.72, 0.010)])
    return h, dict(h=0.96, head=1.62)


if __name__ == "__main__":
    out, take, *rest = sys.argv[sys.argv.index("--") + 1:]
    fox, view = {"veil": veil, "scribe": scribe, "smoulder": smoulder}[take]()
    os.makedirs(out, exist_ok=True)
    fox.build(os.path.join(out, take), int(rest[0]) if rest else 2048)
    with open(os.path.join(out, take + ".json"), "w") as f:
        json.dump(view, f)
