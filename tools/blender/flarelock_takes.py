"""Three looks for Flarelock, the gun evolution (step 503, docs/PLAN-new-forms.md row F3), for the owner to choose from.

    blender --background --factory-startup --python tools/blender/flarelock_takes.py -- <out_dir> <slinger|cannoneer|scout> [texture size]

Cindrel grown up: the same head, mask, core, black gauntlets and boots, and tail flame, made from the same kit
(hero_kit.py, cindrel_takes.py). What changes is reshaped, not added: ears, ruff, back and tail each take the
gun it favours. Writes <take>.glb and <take>.json (where the gun sits). These are posed statues, not rigged models.
"""
import copy
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cindrel_takes import EMBER, HOT, arm, coat, head, soot, stroke, tail  # noqa: E402,F401
from cindrel_takes import torso  # noqa: E402
from hero_kit import Hero, Part, col, lock, mix, ramp, smooth, tube, unit, vnoise  # noqa: E402
from kit import Sculpt, ball, blob, limb, rbox  # noqa: E402

# The starter fox's head (cindrel_hero.py), its muzzle longer and its cheeks leaner: a grown fox, not a cub.
FACE = dict(
    rot=(-2, 0, 0), tris=11000, eyetris=460, whitefluff=True, cell=0.0050, fine=14, lidthick=0.0125, nostrils=True, texel=1.9,
    skull=[(blob((0, 0.036, 0.005), (0.240, 0.212, 0.236)), 0.05), (blob((0.108, -0.062, -0.055), (0.104, 0.094, 0.13)), 0.07),
           (limb((0, -0.040, -0.150), (0, -0.074, -0.405), 0.108, 0.044), 0.06), (blob((0.028, -0.098, -0.355), (0.036, 0.031, 0.055)), 0.022),
           (limb((0, -0.128, -0.13), (0, -0.139, -0.335), 0.064, 0.030), 0.022)],
    form=[(limb((0.050, 0.084, -0.232), (0.172, 0.126, -0.158), 0.026, 0.017), 0.045), (limb((0.088, -0.100, -0.205), (0.178, -0.052, -0.135), 0.034, 0.028), 0.05)],
    fluffs=((-0.46, 0.21, 0.026), (-0.18, 0.36, 0.034), (0.12, 0.31, 0.034), (0.42, 0.18, 0.026)), fluff=1.12, fluffk=0.013, fan=0.0, blushed=0.0, ivory=col("ece2d0"),
    tufts=[((0.16, -0.045, -0.02), (0.375, -0.085, 0.075), 0.058, (0, -0.030, 0)), ((0.15, -0.09, -0.02), (0.325, -0.180, 0.045), 0.052, (0.012, -0.024, 0)),
           ((0.12, -0.125, -0.03), (0.235, -0.270, 0.010), 0.048, (0.016, -0.014, 0)), ((0.18, 0.015, 0.03), (0.345, 0.010, 0.150), 0.050, (0, -0.018, 0)),
           ((0.085, -0.13, -0.06), (0.140, -0.280, -0.035), 0.042, (0.012, 0, 0))],
    crown=[((0.0, 0.205, -0.02), (0.10, 0.40, 0.02), 0.05, (-0.035, 0.03, -0.01)), ((-0.03, 0.205, -0.03), (-0.03, 0.385, 0.03), 0.042, (-0.035, 0.02, 0)),
           ((0.03, 0.205, 0.0), (0.118, 0.315, 0.05), 0.037, (-0.02, 0.03, 0))],
    nape=[((0.0, 0.24, 0.06), (0.0, 0.03, 0.25), 0.045, 0.004), ((0.08, 0.21, 0.12), (0.08, 0.06, 0.23), 0.026, 0.003)],
    ear=dict(base=(0.140, 0.180, 0.02), tip=(0.30, 0.60, 0.08), face=(0.25, 0.0, -1), w=0.110, cup=0.055, bend=-0.02),
    eye=dict(pos=(0.106, 0.022, -0.190), r=(0.080, 0.084, 0.055), look=(0.36, 0.03, -1), iris=0.058, gaze=(0.0, -0.006), cross=-0.010, pupil=0.46, roll=-12, brushed=True),
    lid=dict(top=0.36, tilt=0.20, curve=-0.42, low=-0.50, lowtilt=0.13, lowcurve=0.40),
    lid2=dict(top=0.46, tilt=0.18, curve=-0.42, low=-0.52, lowtilt=0.13, lowcurve=0.40),
    mask=dict(swept=True, margin=(0.014, 0.006, 0.010), tuft=0.015, under=0.012,
              wings=[((0.0, 0.004, -0.25), (0.070, 0.016, -0.235), 0.007, 0.034), ((0.130, 0.066, -0.20), (0.262, 0.185, 0.0), 0.056, 0.002),
                     ((0.066, -0.004, -0.235), (0.046, -0.070, -0.345), 0.021, 0.002)]),
    nose=((0, -0.040, -0.450), (0.034, 0.0245, 0.022)),
    mouth=dict(n=46, width=0.0056, cleft=(-0.066, -0.104),
               line=[(-0.118, -0.058, -0.215), (-0.104, -0.084, -0.245), (-0.074, -0.108, -0.310), (-0.034, -0.120, -0.385), (0.0, -0.105, -0.415), (0.034, -0.121, -0.385), (0.076, -0.103, -0.310), (0.112, -0.068, -0.235), (0.132, -0.034, -0.200)],
               fang=[((0.045, -0.112, -0.355), (0.047, -0.140, -0.362), 0.0105)]))


def look(**over):
    """The grown face's numbers with some replaced; dicts are merged."""
    P = copy.copy(FACE)
    for k, v in over.items():
        P[k] = {**P[k], **v} if isinstance(v, dict) and isinstance(P.get(k), dict) else v
    if not P["mouth"]["fang"]:
        P["mouth"] = {k: v for k, v in P["mouth"].items() if k != "fang"}
    return P


def face(h, at, size, **over):
    """The head at `at`, `size` times the cub's."""
    n = len(h.parts)
    head(h, look(at=at, **over))
    for q in h.parts[n:]:
        q.scale = size
    return h.parts[n]


def hind_shape(H, K, C, A, toe, r, boot=1.3, cuff_y=0.36, shag=1.0):
    """A grown fox's leg: hip, knee forward, hock back, ankle, and the boot; with the boot's ragged top locks."""
    H, K, C, A = (np.array(q, float) for q in (H, K, C, A))
    sc = Sculpt()
    sc.add(tube([(*H, r[0]), (*((H + K) / 2 + (0, 0, -0.012)), r[0] * 0.93), (*K, r[1]), (*((K + C) / 2 + (0, 0, 0.012)), r[1] * 0.86), (*C, r[2]), (*A, r[2] * 1.04)], 22))
    t = unit(np.array([toe[0], 0, toe[1]], float))
    s = np.array([-t[2], 0, t[0]])
    foot, b = A * (1, 0, 1), boot
    for d, y, rad, k in ((0.0, 0.06, (0.072, 0.07, 0.085), 0.04), (0.085, 0.052, (0.084, 0.066, 0.092), 0.045)):
        q = foot + t * d * b
        sc.add(blob((q[0], y * b, q[2]), tuple(b * a for a in rad)), k=k)
    for i in (-1, 0, 1):
        q = foot + t * (0.155 - 0.018 * abs(i)) * b + s * i * 0.054 * b
        sc.add(blob((q[0], 0.043 * b, q[2]), (0.037 * b, 0.043 * b, 0.048 * b)), k=0.010)
    edge = []
    u = np.interp(cuff_y, [C[1], K[1]], [0, 1])
    c = C + (K - C) * u
    for i in range(9):
        g = 2 * math.pi * (i + 0.3 * (i % 2)) / 9
        o = np.array([math.cos(g), 0, math.sin(g)])
        rr = r[2] * 1.15
        edge.append(lock(c + o * rr * 0.75 - (0, 0.03, 0), c + o * rr * 1.7 + np.array([0, (0.09 + 0.03 * (i % 2)) * shag, 0]), 0.036 * shag, o * 0.012))
        sc.add(edge[-1], k=0.012)
    sc.add(lock(C + (0, 0.02, 0.02), C + (0, 0.05, 0.14), 0.036, (0, -0.01, 0)), k=0.02)       # the hock's tuft
    sc.carve(rbox((0, -0.1, 0), (2, 0.1, 2), 0.0), k=0.01)
    return sc, edge


def hind(h, name, H, K, C, A, toe, r, boot=1.3, cuff_y=0.36, tris=2300):
    sc, edge = hind_shape(H, K, C, A, toe, r, boot, cuff_y)
    f = Part(name, sc, 0.0062, tris, coat, (0, -1, 0.05))
    f.mark(lambda p: p[:, 1] - cuff_y + 0.01, soot, tuft=0.04)
    f.mark(lambda p: np.min([q(p) for q in edge], axis=0) - 0.0035, soot)
    f.mark(lambda p: p[:, 1] - 0.016, col("3a2f38"))
    h.add(f)


def slag(p, n):
    """Cooled slag: near-black rock, ash on top, ember glowing up through thin cracks."""
    c = mix(np.tile(col("211c22"), (len(p), 1)), col("5d5358"), smooth(0.1, 1.0, n[:, 1]) * 0.8)
    c = c * (0.8 + 0.45 * vnoise(p / 0.022 + 4.0, 31))[:, None]
    crack = np.abs(vnoise(p / 0.055 + 9.0, 32) - 0.5) + 0.35 * np.abs(vnoise(p / 0.025 + 2.0, 33) - 0.5)
    return mix(c, col("ff7d1c"), smooth(0.050, 0.018, crack))


def vent(h, name, a, b, ra, rb):
    """A chimney of slag from a to b, open at the top, with fire down inside it."""
    a, b = np.array(a, float), np.array(b, float)
    d = unit(b - a)
    sc = Sculpt()
    sc.add(tube([(*a, ra * 1.25), (*(a + (b - a) * 0.4), ra), (*(a + (b - a) * 0.8), rb), (*b, rb * 1.12)], 9))
    sc.carve(rbox(tuple(b + d * 0.1), (0.2, 0.1, 0.2), 0.0, _tilt(d)), k=0.006)
    sc.carve(limb(b - d * 0.07, b + d * 0.05, rb * 0.62, rb * 0.80), k=0.008)
    h.add(Part(name, sc, 0.006, 800, slag, streak=0))
    g = Sculpt()
    g.add(blob(tuple(b - d * 0.045), (rb * 0.72,) * 3))
    g.add(tube([(*(b - d * 0.04), rb * 0.5), (*(b + d * 0.05), rb * 0.42), (*(b + d * 0.13 + (0.01, 0.02, 0)), 0.003)], 7), k=0.02)
    h.add(Part(name + "_fire", g, 0.006, 260, lambda p, n: ramp(np.clip(((p - b) @ d + 0.05) / 0.19, 0, 1), [(0, col("fff0b0")), (0.35, col("ffc23a")), (0.7, col("ff7a16")), (1, col("d93406"))]),
               mat="glow", streak=0, shade=False))


def _tilt(d):
    """Degrees (YXZ) that turn +y onto d."""
    pitch = math.degrees(math.acos(max(-1, min(1, d[1]))))
    return (pitch, math.degrees(math.atan2(d[0], d[2])), 0)


def bandolier(f, c, n, wide, spots):
    """A diagonal belt of black fur across the chest, with a row of ember spots like rounds."""
    c, n = np.array(c, float), unit(np.array(n, float))
    f.mark(lambda p: np.abs((p - c) @ n) - wide, soot, tuft=0.012)
    for q in spots:
        s = onto_front(f.sc, q)
        f.mark(blob(tuple(s), (0.0125, 0.030, 0.03), (0, 0, math.degrees(math.atan2(n[0], n[1])) * -1 + 90)), EMBER, soft=0.003)


def onto_front(sc, q):
    z = np.linspace(-0.5, 0.0, 300)
    p = np.stack([np.full(300, q[0]), np.full(300, q[1]), z], 1)
    return p[int(np.argmax(sc.field(p) < 0))]


def chest_flame(y, z, k=1.0):
    return [((0, y - 0.01, z), (0.075 * k, 0.075 * k, 0.1), 0), ((0.040 * k, y + 0.075 * k, z), (0.021, 0.07 * k, 0.1), -20), ((-0.040 * k, y + 0.075 * k, z), (0.021, 0.07 * k, 0.1), 20),
            ((0, y + 0.10 * k, z), (0.022, 0.09 * k, 0.1), 0), ((0, y - 0.11 * k, z), (0.028, 0.10 * k, 0.1), 0)]


def slinger():
    """A - Gunslinger (Handcannon): lean and quick, ears laid out wide like a hat's brim, a belt of ember rounds across the chest."""
    h = Hero()
    face(h, (0.0, 1.62, -0.05), 0.80, rot=(1, -8, 4), fluff=1.35, cell=0.0045,
         ear=dict(base=(0.150, 0.150, 0.03), tip=(0.550, 0.345, 0.17), face=(0.10, -0.35, -1), w=0.122, cup=0.05, bend=-0.03),
         lid=dict(top=0.20, tilt=0.20, curve=-0.36, low=-0.50, lowtilt=0.13, lowcurve=0.40),
         crown=[((0.0, 0.205, -0.05), (0.03, 0.385, 0.10), 0.062, (0.0, 0.05, -0.03)), ((0.055, 0.20, -0.02), (0.11, 0.335, 0.13), 0.048, (0.01, 0.04, 0)),
                ((-0.055, 0.20, -0.02), (-0.075, 0.345, 0.13), 0.048, (-0.01, 0.04, 0))])
    torso(h, [(blob((0, 0.91, 0.01), (0.132, 0.125, 0.115)), 0.05), (blob((0, 1.07, 0.0), (0.112, 0.14, 0.094)), 0.08), (blob((0, 1.25, -0.005), (0.170, 0.165, 0.128)), 0.08),
              (blob((0, 1.43, 0.0), (0.082, 0.13, 0.082)), 0.06), (blob((0.150, 1.325, 0.0), (0.078, 0.066, 0.072)), 0.05)],
          ruff=[((0.0, 1.49, -0.07), (0.0, 1.27, -0.215), 0.056, (0, 0, -0.03)), ((0.06, 1.49, -0.07), (0.10, 1.31, -0.20), 0.054, (0.015, 0, -0.02)), ((0.10, 1.48, -0.03), (0.215, 1.37, -0.10), 0.052, (0.02, 0.01, -0.01)),
                ((0.10, 1.48, 0.03), (0.235, 1.40, 0.07), 0.052, (0.01, 0.01, 0)), ((0.06, 1.48, 0.07), (0.13, 1.33, 0.19), 0.055, (0, 0, 0.02)), ((0.0, 1.48, 0.08), (0.0, 1.28, 0.21), 0.055, (0, 0, 0.02))],
          core=((0, 1.155, -0.130), 0.040), flame=chest_flame(1.15, -0.13, 0.85),
          extra=[((0.11, 0.90, 0.05), (0.185, 0.78, 0.11), 0.046, (0.01, 0, 0))],
          back=[((0, 1.27, 0.13), (0, 0.97, 0.12), 0.034, 0.005), ((0.03, 1.22, 0.12), (0.14, 1.13, 0.09), 0.021, 0.003), ((0.03, 1.10, 0.12), (0.115, 1.02, 0.08), 0.018, 0.003)], tris=6200)
    bandolier(h.parts[-2], (0, 1.155, 0), (0.62, 1, 0), 0.036, [(x, 1.155 - 0.62 * x) for x in (-0.135, -0.095, 0.095, 0.135)])
    arm(h, "arm0", (0.160, 1.33, 0.0), (0.325, 1.115, 0.01), (0.375, 1.225, -0.200), (0.05, 0.55, -0.8), (-1, 0, 0), r=(0.058, 0.047, 0.045), size=1.36, cuff=0.082, cufflen=0.13, tris=2400)
    arm(h, "arm1", (-0.160, 1.33, 0.0), (-0.345, 1.145, 0.09), (-0.200, 0.985, -0.045), (0.55, -0.55, -0.1), (0.6, 0.1, 0.6), r=(0.058, 0.047, 0.045), size=1.36, cuff=0.082, cufflen=0.13, tris=2400)
    hind(h, "leg0", (0.080, 0.88, 0.0), (0.165, 0.53, -0.085), (0.185, 0.26, 0.075), (0.195, 0.115, 0.03), (0.42, -1), (0.104, 0.074, 0.053))
    hind(h, "leg1", (-0.080, 0.88, 0.0), (-0.110, 0.53, -0.045), (-0.115, 0.26, 0.115), (-0.115, 0.115, 0.075), (-0.12, -1), (0.104, 0.074, 0.053))
    tail(h, [(0, 0.89, 0.09, 0.055), (0.05, 0.78, 0.27, 0.085), (0.18, 0.71, 0.48, 0.118), (0.36, 0.78, 0.63, 0.135), (0.50, 0.97, 0.66, 0.112), (0.56, 1.12, 0.63, 0.058)], [],
         [[(0.555, 1.10, 0.635, 0.048), (0.59, 1.23, 0.61, 0.080), (0.56, 1.39, 0.59, 0.058), (0.61, 1.55, 0.55, 0.022), (0.69, 1.63, 0.53, 0.002)],
          [(0.60, 1.15, 0.63, 0.045), (0.68, 1.24, 0.61, 0.036), (0.72, 1.37, 0.59, 0.004)], [(0.53, 1.15, 0.64, 0.045), (0.475, 1.25, 0.63, 0.034), (0.465, 1.37, 0.62, 0.004)]], band=(0.76, 0.06), tris=4400, neat=True, deep=0.3)
    return h, dict(gun="handcannon", arm="arm0", aim=(0.16, 1.0, -0.42), h=1.02, head=1.68)


CANNONEER = dict(
    skull=[(blob((0, 0.030, 0.005), (0.258, 0.205, 0.236)), 0.05), (blob((0.135, -0.085, -0.055), (0.128, 0.112, 0.14)), 0.07),
           (limb((0, -0.045, -0.150), (0, -0.078, -0.355), 0.124, 0.060), 0.06), (blob((0.036, -0.104, -0.315), (0.044, 0.036, 0.055)), 0.022),
           (limb((0, -0.140, -0.12), (0, -0.158, -0.300), 0.086, 0.044), 0.025)],
    form=[(limb((0.040, 0.082, -0.236), (0.180, 0.128, -0.158), 0.034, 0.024), 0.045), (limb((0.088, -0.100, -0.205), (0.195, -0.052, -0.135), 0.036, 0.030), 0.05)],
    tufts=[((0.17, -0.045, -0.02), (0.430, -0.110, 0.060), 0.070, (0, -0.030, 0)), ((0.17, -0.09, -0.03), (0.400, -0.250, 0.010), 0.068, (0.016, -0.024, 0)),
           ((0.14, -0.135, -0.05), (0.300, -0.370, -0.040), 0.066, (0.020, -0.014, 0)), ((0.19, 0.015, 0.03), (0.390, 0.010, 0.130), 0.056, (0, -0.018, 0)),
           ((0.08, -0.16, -0.09), (0.160, -0.420, -0.085), 0.058, (0.012, 0, -0.01)), ((0.025, -0.17, -0.12), (0.045, -0.390, -0.130), 0.050, (0.004, 0, -0.015))],
    ear=dict(base=(0.175, 0.150, 0.02), tip=(0.330, 0.400, 0.09), face=(0.30, 0.0, -1), w=0.112, cup=0.055, bend=-0.02),
    nose=((0, -0.044, -0.408), (0.041, 0.030, 0.025)),
    lid=dict(top=0.24, tilt=0.26, curve=-0.36, low=-0.46, lowtilt=0.13, lowcurve=0.36), lid2=dict(top=0.24, tilt=0.26, curve=-0.36, low=-0.46, lowtilt=0.13, lowcurve=0.36),
    mouth=dict(cleft=(-0.074, -0.112), line=[(-0.138, -0.098, -0.200), (-0.116, -0.106, -0.235), (-0.082, -0.112, -0.285), (-0.040, -0.128, -0.345), (0.0, -0.114, -0.372), (0.040, -0.128, -0.345), (0.082, -0.112, -0.285), (0.116, -0.106, -0.235), (0.138, -0.098, -0.200)],
               fang=[((0.070, -0.128, -0.300), (0.082, -0.052, -0.322), 0.0175), ((-0.070, -0.128, -0.300), (-0.082, -0.052, -0.322), 0.0175)]))


def singe(f):
    """Black ends on the beard's locks."""
    beard = [np.array((x * s, y, z)) for x, y, z in ((0.400, -0.250, 0.010), (0.300, -0.370, -0.040), (0.160, -0.420, -0.085), (0.045, -0.390, -0.130)) for s in (1, -1)]
    f.mark(lambda p: np.min([np.linalg.norm(p - q, axis=1) for q in beard], axis=0) - 0.078, soot, tuft=0.03)      # singed ends


def cannoneer():
    """B - Cannoneer (Launcher): broad and planted, slag chimneys on the shoulders venting fire, a big beard, a powder-keg tail with a fuse."""
    h = Hero()
    singe(face(h, (0.0, 1.50, -0.12), 0.86, rot=(5, -7, 0), **CANNONEER))
    torso(h, [(blob((0, 0.80, 0.01), (0.215, 0.160, 0.180)), 0.05), (blob((0, 0.98, -0.005), (0.235, 0.185, 0.190)), 0.08), (blob((0, 1.17, 0.0), (0.285, 0.190, 0.195)), 0.08),
              (blob((0, 1.33, -0.02), (0.135, 0.13, 0.125)), 0.06), (blob((0.265, 1.245, 0.0), (0.120, 0.105, 0.115)), 0.06)],
          ruff=[((0.0, 1.36, -0.13), (0.0, 1.13, -0.265), 0.066, (0, 0, -0.03)), ((0.08, 1.36, -0.12), (0.13, 1.16, -0.25), 0.064, (0.015, 0, -0.02)), ((0.14, 1.35, -0.07), (0.27, 1.22, -0.16), 0.060, (0.02, 0.01, -0.01)),
                ((0.08, 1.38, 0.09), (0.12, 1.20, 0.24), 0.064, (0, 0, 0.02)), ((0.0, 1.38, 0.10), (0.0, 1.17, 0.26), 0.064, (0, 0, 0.02))],
          core=((0, 1.030, -0.195), 0.058), flame=chest_flame(1.02, -0.19, 1.2),
          extra=[((0.17, 0.80, 0.05), (0.265, 0.67, 0.10), 0.056, (0.01, 0, 0))],
          back=[((0, 1.17, 0.18), (0, 0.80, 0.17), 0.050, 0.008), ((0.04, 1.10, 0.17), (0.19, 1.00, 0.12), 0.030, 0.004), ((0.04, 0.96, 0.17), (0.17, 0.86, 0.12), 0.027, 0.004)], tris=6600)
    for i, s in enumerate((1.0, -1.0)):
        vent(h, f"vent{i}a", (0.270 * s, 1.265, 0.070), (0.385 * s, 1.570, 0.190), 0.082, 0.066)
        vent(h, f"vent{i}b", (0.165 * s, 1.255, 0.140), (0.215 * s, 1.490, 0.310), 0.068, 0.053)
    arm(h, "arm0", (0.285, 1.245, 0.0), (0.455, 1.030, 0.075), (0.420, 0.925, -0.155), (0, 0.0, -1), (-1, 0, 0), r=(0.092, 0.074, 0.066), size=1.72, cuff=0.120, cufflen=0.16, tris=2500)
    arm(h, "arm1", (-0.285, 1.245, 0.0), (-0.460, 1.045, 0.035), (-0.455, 0.865, -0.090), (0.12, -1, -0.25), (1.0, 0.0, 0.1), r=(0.092, 0.074, 0.066), size=1.72, cuff=0.120, cufflen=0.16, tris=2500)
    hind(h, "leg0", (0.120, 0.76, 0.0), (0.200, 0.47, -0.075), (0.215, 0.25, 0.050), (0.220, 0.125, 0.02), (0.30, -1), (0.142, 0.104, 0.078), boot=1.62, cuff_y=0.32)
    hind(h, "leg1", (-0.120, 0.76, 0.0), (-0.200, 0.47, -0.065), (-0.215, 0.25, 0.060), (-0.220, 0.125, 0.03), (-0.30, -1), (0.142, 0.104, 0.078), boot=1.62, cuff_y=0.32)
    tail(h, [(0, 0.78, 0.13, 0.075), (0.04, 0.66, 0.30, 0.135), (0.16, 0.62, 0.50, 0.200), (0.32, 0.72, 0.62, 0.205), (0.44, 0.90, 0.62, 0.130), (0.52, 1.06, 0.58, 0.034), (0.60, 1.16, 0.53, 0.024)], [],
         [[(0.60, 1.15, 0.53, 0.026), (0.625, 1.22, 0.51, 0.050), (0.605, 1.32, 0.49, 0.036), (0.635, 1.42, 0.46, 0.014), (0.675, 1.47, 0.45, 0.002)],
          [(0.625, 1.18, 0.52, 0.026), (0.670, 1.25, 0.50, 0.022), (0.690, 1.33, 0.49, 0.003)]], band=(0.60, 0.05), tris=4400, neat=True, deep=0.3, flametris=900)
    return h, dict(gun="launcher", arm="arm0", aim=(-0.12, 0.03, -1), h=0.96, head=1.54)


def scout():
    """C - Longshot (Rifle): tall and still, ears like two sights, an ember ring round the aiming eye, a mantle of long fur down the back."""
    h = Hero()
    face(h, (0.0, 1.68, -0.06), 0.77, rot=(3, 10, 0),
         ear=dict(base=(0.125, 0.180, 0.03), tip=(0.285, 0.690, 0.10), face=(0.25, 0.0, -1), w=0.134, cup=0.055, bend=-0.03),
         lid=dict(top=0.62, tilt=0.13, curve=-0.50, low=-0.50, lowtilt=0.13, lowcurve=0.40), lid2=dict(top=0.10, tilt=0.16, curve=-0.30, low=-0.40, lowtilt=0.13, lowcurve=0.34),
         crown=[((0.0, 0.205, 0.02), (0.02, 0.315, 0.19), 0.048, (0.0, 0.04, 0.0)), ((0.05, 0.195, 0.04), (0.07, 0.275, 0.20), 0.040, (0, 0.03, 0)), ((-0.05, 0.195, 0.04), (-0.055, 0.275, 0.20), 0.040, (0, 0.03, 0))],
         mouth=dict(cleft=(-0.066, -0.104), fang=[], line=[(-0.116, -0.080, -0.215), (-0.102, -0.092, -0.245), (-0.074, -0.110, -0.310), (-0.034, -0.120, -0.385), (0.0, -0.105, -0.415), (0.034, -0.120, -0.385), (0.074, -0.110, -0.310), (0.102, -0.092, -0.245), (0.116, -0.080, -0.215)]))
    f = h.parts[0]
    e = f.eyes[0]

    def ring(p):
        x, y, z = e.local(p)
        y = y - 0.004
        r = np.hypot(x / 0.121, y / 0.114)
        band = np.abs(r - 1) * 0.117 - 0.0095
        ticks = np.maximum(np.minimum(np.abs(x), np.abs(y)) - 0.0085, np.maximum(0.90 - r, r - 1.42) * 0.117)
        return np.maximum(np.minimum(band, ticks), -0.075 - z)
    f.mark(ring, EMBER, tuft=0.008)
    torso(h, [(blob((0, 0.95, 0.01), (0.128, 0.120, 0.112)), 0.05), (blob((0, 1.11, 0.0), (0.108, 0.14, 0.092)), 0.08), (blob((0, 1.29, -0.005), (0.158, 0.165, 0.122)), 0.08),
              (blob((0, 1.47, 0.0), (0.080, 0.14, 0.080)), 0.06), (blob((0.140, 1.365, 0.0), (0.074, 0.064, 0.070)), 0.05)],
          ruff=[((0.0, 1.53, -0.07), (0.0, 1.29, -0.205), 0.056, (0, 0, -0.03)), ((0.06, 1.53, -0.06), (0.095, 1.34, -0.19), 0.054, (0.015, 0, -0.02)), ((0.10, 1.52, -0.03), (0.205, 1.41, -0.11), 0.054, (0.02, 0.01, -0.01))],
          core=((0, 1.195, -0.124), 0.036), flame=chest_flame(1.19, -0.125, 0.85),
          extra=[((0.105, 0.94, 0.05), (0.175, 0.82, 0.10), 0.044, (0.01, 0, 0))], back=[], tris=5400)
    m = Sculpt()        # the mantle: three rows of long locks, each lying over the next, open at the front
    ends = []
    for row, (y, y1, r0, r1, rad, n) in enumerate(((1.36, 0.80, 0.150, 0.265, 0.074, 7), (1.45, 1.03, 0.125, 0.275, 0.074, 6), (1.53, 1.26, 0.090, 0.245, 0.068, 7))):
        for i in range(n):
            g = math.radians(-8 + 196 * i / (n - 1))
            o = np.array([math.cos(g), 0, math.sin(g)])
            drop = 0.05 * ((i + row) % 2) + 0.10 * abs(math.cos(g)) * (row < 2)
            a = np.array([0, y, 0.0]) + o * r0 * (1.15, 1, 0.9)
            b = np.array([0, y1 + drop, 0.03]) + o * r1 * (1.05, 1, 0.95)
            q = lock(a, b, rad, o * 0.035, n=11)
            m.add(q, k=0.012)
            ends.append((a, b))
    k = Part("mantle", m, 0.0062, 6000, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.25)
    for a, b in ends:
        t = unit(b - a)
        k.mark(lambda p, t=t, b=b: np.maximum(-((p - (b - t * 0.13)) @ t), np.linalg.norm(p - b, axis=1) - 0.17), soot, tuft=0.03)
    h.add(k)
    arm(h, "arm0", (0.150, 1.37, 0.0), (0.275, 1.160, 0.045), (0.215, 1.115, -0.170), (-0.45, 0.02, -0.9), (-0.9, 0, 0.45), r=(0.056, 0.046, 0.044), size=1.32, cuff=0.080, cufflen=0.13, tris=2400)
    arm(h, "arm1", (-0.150, 1.37, 0.0), (-0.255, 1.130, -0.110), (-0.100, 1.040, -0.310), (0.62, 0.05, -0.62), (0.1, 1, 0.1), r=(0.056, 0.046, 0.044), size=1.32, cuff=0.080, cufflen=0.13, tris=2400)
    hind(h, "leg0", (0.075, 0.92, 0.0), (0.120, 0.56, -0.070), (0.125, 0.27, 0.090), (0.130, 0.115, 0.045), (0.22, -1), (0.100, 0.070, 0.050), cuff_y=0.39)
    hind(h, "leg1", (-0.075, 0.92, 0.0), (-0.125, 0.56, -0.035), (-0.135, 0.27, 0.125), (-0.140, 0.115, 0.080), (-0.25, -1), (0.100, 0.070, 0.050), cuff_y=0.39)
    tail(h, [(0, 0.92, 0.09, 0.050), (-0.03, 0.74, 0.24, 0.078), (-0.10, 0.55, 0.45, 0.108), (-0.22, 0.45, 0.70, 0.118), (-0.36, 0.50, 0.92, 0.092), (-0.44, 0.62, 1.02, 0.048)], [],
         [[(-0.435, 0.60, 1.015, 0.044), (-0.475, 0.72, 1.06, 0.070), (-0.47, 0.86, 1.08, 0.050), (-0.52, 1.00, 1.09, 0.020), (-0.58, 1.07, 1.09, 0.002)],
          [(-0.47, 0.65, 1.03, 0.040), (-0.54, 0.74, 1.07, 0.032), (-0.58, 0.85, 1.08, 0.004)], [(-0.41, 0.65, 1.03, 0.040), (-0.39, 0.76, 1.06, 0.030), (-0.40, 0.87, 1.07, 0.004)]], band=(0.78, 0.06), tris=4400, neat=True, deep=0.3)
    return h, dict(gun="rifle", arm="arm0", aim=(-0.86, -0.12, -0.80), h=1.12, head=1.80)


if __name__ == "__main__":
    out, take, *rest = sys.argv[sys.argv.index("--") + 1:]
    fox, hold = {"slinger": slinger, "cannoneer": cannoneer, "scout": scout}[take]()
    hold["grip"] = [round(float(v), 4) for v in next(p for p in fox.parts if p.name == hold["arm"]).grip]
    os.makedirs(out, exist_ok=True)
    fox.build(os.path.join(out, take), int(rest[0]) if rest else 2048)
    with open(os.path.join(out, take + ".json"), "w") as f:
        json.dump(hold, f)
