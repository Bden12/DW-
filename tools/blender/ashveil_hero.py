"""Ashveil, the spell evolution (step 521): the owner's pick of ashveil_takes.py, "Smoulder".

    blender --background --factory-startup --python tools/blender/ashveil_hero.py [-- <out.glb> [texture size]]

Cindrel grown slight and wild: the same head, mask, core and gauntlets, leaning into its spell, with a mane and a tail that
stream back as curls of smoke, white at the root, then ash, then char, and the flame burning inside the last curls.
The joints are the ones ModelLibrary._r_ashveil makes: change both together. "Mane" is the skin's own bone (SkinRig springs it).
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ashveil_takes import MANE, SMOULDER, TORSO, curl, smoke  # noqa: E402
from cindrel_hero import shape_of  # noqa: E402
from cindrel_takes import along, coat, soot, union  # noqa: E402
from flarelock_takes import chest_flame, hind_shape  # noqa: E402
from grown import add_locks, arms_on, core_on, drag, ear_joints, head_on, hit, write  # noqa: E402
from hero_kit import Hero, Part, fore_joints, col, leg_joints, leg_weights, ramp, smooth, tube, unit  # noqa: E402
from kit import Sculpt, blob  # noqa: E402

HEAD_AT, SIZE = (0.0, 1.565, -0.17), 0.77
FACE = dict(SMOULDER, rot=(0, 0, 0), tris=9300, eyetris=400, cell=0.0044, fine=16, fluff=1.4, ivory=col("e2d6bd"),
            fluffs=((-0.42, 0.28, 0.034), (-0.14, 0.46, 0.044), (0.15, 0.40, 0.044), (0.40, 0.25, 0.034)))
TAIL = [(0, 0.90, 0.11, 0.050), (0, 0.76, 0.31, 0.070), (0, 0.69, 0.55, 0.088), (0, 0.76, 0.79, 0.095), (0, 0.93, 0.96, 0.085), (0, 1.11, 1.02, 0.060)]
AT = [0.03, 0.32, 0.60, 0.82]        # where along the tail each joint sits
LEG = ((0.078, 0.88, 0.02), (0.128, 0.545, -0.070), (0.140, 0.27, 0.095), (0.146, 0.115, 0.045))     # hip, knee, hock, ankle
ARM = ((0.142, 1.300, -0.045), (0.228, 1.095, -0.010), (0.238, 0.850, -0.100))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.90, 0)), ("Head", "Hips", (0, 1.45, -0.12)), *ear_joints(HEAD_AT, SIZE, FACE), ("Mane", "Hips", (0, 1.43, -0.04)),
    ("Arm0", "Hips", (0.185, 1.29, -0.045)), ("Arm1", "Hips", (-0.185, 1.29, -0.045)),
    ("Leg0", "", (0.10, 0.86, 0.02)), ("Leg1", "", (-0.10, 0.86, 0.02)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.90, 0.13)), ("Tail1", "Tail0", (0, 0.72, 0.45)), ("Tail2", "Tail1", (0, 0.76, 0.79)), ("Tail3", "Tail2", (0, 0.95, 0.97)),
]


def body(h):
    """Torso and legs in one skin, so the hips bend instead of sliding."""
    sc = Sculpt()
    for q, k in TORSO:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    legs = [hind_shape((0.078 * s, 0.88, 0.02), (0.128 * s, 0.545, -0.070), (0.140 * s, 0.27, 0.095), (0.146 * s, 0.115, 0.045), (0.18 * s, -1), (0.100, 0.071, 0.051), 1.28, 0.37) for s in (1, -1)]
    sc.add(shape_of([a for a, _ in legs]), k=0.05)
    add_locks(sc, [((0.0, 1.43, -0.15), (0.0, 1.21, -0.265), 0.056, (0, 0, -0.03)), ((0.06, 1.43, -0.14), (0.10, 1.25, -0.250), 0.054, (0.015, 0, -0.02)),
                   ((0.10, 1.42, -0.10), (0.215, 1.32, -0.16), 0.052, (0.02, 0.01, -0.01)), ((0.10, 0.92, 0.06), (0.170, 0.79, 0.11), 0.044, (0.01, 0, 0))])
    r = 0.042
    c = hit(sc, (0, 1.12, -0.8), (0, 1.12, 0)) + (0, 0, 0.014)
    sc.carve(blob(c, (r * 1.12, r * 1.25, r)), k=0.012)
    f = Part("body", sc, 0.0060, 6000, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    f.mark(union([blob(q, w, (0, 0, z)) for q, w, z in chest_flame(1.12, c[2], 1.0)], 0.012), soot, tuft=0.009)
    f.mark(drag(sc, [(0, 1.14), (0, 0.92)], 0.034, 0.005), soot, tuft=0.016)
    f.mark(lambda p: p[:, 1] - 0.36, soot, tuft=0.04)
    f.mark(lambda p: np.min([q(p) for q in legs[0][1] + legs[1][1]], axis=0) - 0.0035, soot)
    f.mark(lambda p: p[:, 1] - 0.016, col("3a2f38"))

    def weights(p):
        lg = smooth(0.95, 0.77, p[:, 1])
        right = smooth(-0.022, 0.022, p[:, 0])
        hd = smooth(1.31, 1.46, p[:, 1]) * 0.75 * smooth(0.18, 0.11, np.abs(p[:, 0]))
        w = {"Leg0": lg * right, "Leg1": lg * (1 - right), "Head": hd * (1 - lg), "Hips": (1 - lg) * (1 - hd)}
        return leg_weights(w, p, *LEG, 0.065, 0.045)
    f.group, f.weights = "Hips__body", weights
    h.add(f)
    core_on(h, c, r)


def mane(h):
    m = Sculpt()
    for x, y, z, X, Y, Z, r in MANE:
        m.add(curl((x, y, z), (X, Y, Z), r, (0, 0.115, 0), (0, 0, -0.045)), k=0.012)
    k = Part("mane", m, 0.0062, 3700, coat, (0, 0, 1))
    smoke(k, lambda p: p[:, 2], (0.11, 0.21, 0.32))

    def weights(p):
        t = smooth(-0.02, 0.20, p[:, 2])
        hd = smooth(1.31, 1.46, p[:, 1]) * 0.75
        return {"Mane": t, "Head": (1 - t) * hd, "Hips": (1 - t) * (1 - hd)}
    k.group, k.weights = "Hips__mane", weights
    h.add(k)


def plume(h):
    path = tube(TAIL, 40).path
    n = len(path) - 1
    way = unit(np.gradient(path[:, :3], axis=0))
    s = Sculpt()
    s.add(tube([tuple(q) for q in path[:24:4]], 24))
    for i in range(20):          # round and round the tail, each lock over the last
        u = 0.14 + 0.76 * i / 19
        q, t = path[int(u * n)], way[int(u * n)]
        g = 2.4 * i
        s1 = unit(np.cross(t, (1.0, 0.1, 0.2)))
        o = s1 * math.cos(g) + np.cross(s1, t) * math.sin(g)
        swell = math.sin(math.pi * u)
        s.add(curl(q[:3] + o * q[3] * 0.35, q[:3] + t * (0.24 + 0.08 * swell) + o * (0.10 + 0.17 * u), 0.066 + 0.024 * swell, (0, 0.10, 0) + o * 0.03, -t * 0.05), k=0.010)
    f = along(path)
    spine = path[::2, :3]
    k = Part("plume", s, 0.0066, 4100, coat, lambda p: f(p)[1])
    smoke(k, lambda p: f(p)[0] * 0.9 + 0.55 * np.clip(np.min(np.linalg.norm(p[:, None] - spine[None], axis=2), axis=1) - 0.09, 0, 1), (0.34, 0.54, 0.76))

    def weights(p):
        u = f(p)[0]
        step = [smooth(a - 0.11, a + 0.11, u) for a in AT]
        step[0] = smooth(-0.02, 0.10, u)
        w = {"Hips": 1 - step[0]}
        for j in range(4):
            w[f"Tail{j}"] = step[j] * (1 - step[j + 1] if j < 3 else 1)
        w["Tail3"] = w["Tail3"] + np.maximum(1 - sum(w.values()), 0)
        return w
    k.group, k.weights = "Tail0__tail", weights
    h.add(k)

    e = path[-1][:3]
    a = e - way[-1] * 0.10
    b = Sculpt()
    b.add(tube([(*a, 0.066), (*(e + (0, 0.07, 0)), 0.084), (*(e + (0.02, 0.22, -0.01)), 0.052), (*(e + (-0.005, 0.37, -0.04)), 0.020), (*(e + (0.04, 0.47, -0.06)), 0.002)], 16))
    b.add(tube([(*(e + (0.03, 0.03, 0)), 0.044), (*(e + (0.085, 0.13, 0.01)), 0.036), (*(e + (0.095, 0.25, 0.0)), 0.003)], 10), k=0.03)
    b.add(tube([(*(e + (-0.03, 0.03, 0)), 0.044), (*(e + (-0.075, 0.15, 0.01)), 0.034), (*(e + (-0.090, 0.28, 0.0)), 0.003)], 10), k=0.03)

    def up(p):
        return np.clip(np.linalg.norm(p - a, axis=1) / 0.56, 0, 1)
    fl = Part("flame", b, 0.006, 800, lambda p, n: ramp(up(p), [(0.0, col("ffe58a")), (0.25, col("ffc93f")), (0.45, col("ff9a22")), (0.72, col("fb6410")), (1.0, col("d93406"))]),
              mat="glow", streak=0, shade=False)
    fl.group, fl.weights, fl.fire = "Tail3__flame", lambda p: {"Tail3": np.ones(len(p))}, up
    h.add(fl)


def ashveil():
    h = Hero()
    head_on(h, HEAD_AT, SIZE, FACE)
    if os.environ.get("FACE"):
        return h
    body(h)
    mane(h)
    arms_on(h, JOINTS, *map(np.array, ARM), 0.09, 0.050,
            r=(0.054, 0.044, 0.042), size=1.28, cuff=0.080, cufflen=0.13, tris=1900)
    plume(h)
    return h


if __name__ == "__main__":
    write("ashveil", ashveil, JOINTS)
