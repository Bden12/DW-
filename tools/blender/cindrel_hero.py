"""Cindrel, the starter and mascot (step 483): the owner's pick, "Plucky with a bit of Cocky's eyes".

    blender --background --factory-startup --python tools/blender/cindrel_hero.py [-- <out.glb> [texture size]]

Sculpted and painted from nothing by hero_kit.py; the shared pieces (head, arm, tail) are in cindrel_takes.py.
Writes art/creatures/cindrel.glb (one skeleton, a mesh per region, a blink shape on the lids) and its .blend.
The joints are the ones ModelLibrary._r_cindrel makes: change both together. SkinRig moves the skeleton in game.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cindrel_takes import BLACK, CREAM, HOT, arm, beyond, coat, head, soot, stroke, tail, union  # noqa: E402,F401
from hero_kit import Hero, Part, arm_weights, fore_joints, col, leg_joints, leg_weights, lock, mix, ramp, smooth, tube, unit  # noqa: E402
from kit import Sculpt, Shape, ball, blob, limb, rbox  # noqa: E402

HEAD_AT = (0.0, 1.185, -0.025)
TAIL = [(0, 0.50, 0.09, 0.055), (0, 0.415, 0.27, 0.085), (0, 0.44, 0.48, 0.128), (0, 0.61, 0.64, 0.152), (0, 0.82, 0.67, 0.132), (0, 0.98, 0.63, 0.068)]
LEG = ((0.088, 0.47, 0.0), (0.112, 0.29, -0.015), (0.122, 0.135, 0.015), (0.122, 0.0, 0.0))     # hip, knee, ankle, sole
ARM = ((0.155, 0.815, 0.0), (0.270, 0.675, 0.03), (0.312, 0.525, -0.028))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.52, 0)),
    ("Head", "Hips", (0, 0.955, -0.02)),
    ("Ear0", "Head", (0.165, 1.39, 0.0)), ("Ear1", "Head", (-0.165, 1.39, 0.0)),
    ("Arm0", "Hips", (0.20, 0.79, 0.0)), ("Arm1", "Hips", (-0.20, 0.79, 0.0)),
    ("Leg0", "", (0.10, 0.48, 0.0)), ("Leg1", "", (-0.10, 0.48, 0.0)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.50, 0.10)), ("Tail1", "Tail0", (0, 0.425, 0.40)),
    ("Tail2", "Tail1", (0, 0.61, 0.64)), ("Tail3", "Tail2", (0, 0.90, 0.655)),
]


from hero_kit import streaks  # noqa: E402


def leg(H, K, A, toe, r, b, cuff_y):
    """A leg and its boot as a sculpt, with the boot's ragged top locks."""
    H, K, A = (np.array(q, float) for q in (H, K, A))
    sc = Sculpt()
    sc.add(tube([(*H, r[0]), (*K, r[1]), (*A, r[2])], 10))
    t = unit(np.array([toe[0], 0, toe[1]], float))
    s = np.array([-t[2], 0, t[0]])
    foot = A * (1, 0, 1)
    q = foot + t * 0.01
    sc.add(blob((q[0], 0.06 * b, q[2]), (0.074 * b, 0.07 * b, 0.085 * b)), k=0.04)
    q = foot + t * 0.085 * b
    sc.add(blob((q[0], 0.052 * b, q[2]), (0.086 * b, 0.068 * b, 0.092 * b)), k=0.045)
    for i in (-1, 0, 1):
        q = foot + t * (0.152 - 0.018 * abs(i)) * b + s * i * 0.055 * b
        sc.add(blob((q[0], 0.043 * b, q[2]), (0.0375 * b, 0.043 * b, 0.046 * b)), k=0.010)
    edge = []
    c = np.array([np.interp(cuff_y, [A[1], K[1]], [A[0], K[0]]), cuff_y - 0.03, np.interp(cuff_y, [A[1], K[1]], [A[2], K[2]])])
    for i in range(9):
        g = 2 * math.pi * (i + 0.3 * (i % 2)) / 9
        o = np.array([math.cos(g), 0, math.sin(g)])
        rr = r[2] * 1.05
        edge.append(lock(c + o * rr * 0.85, c + o * rr * 1.6 + np.array([0, 0.075 + 0.025 * (i % 2), 0]), 0.031, o * 0.01))
        sc.add(edge[-1], k=0.01)
    sc.carve(rbox((0, -0.1, 0), (2, 0.1, 2), 0.0), k=0.01)
    return sc, edge


def shape_of(sculpts):
    lo = np.min([s.bounds()[0] for s in sculpts], axis=0)
    hi = np.max([s.bounds()[1] for s in sculpts], axis=0)
    return Shape(lambda p: np.min([s.field(p) for s in sculpts], axis=0), lo, hi)


def body(h):
    """Torso and legs in one skin, so the hips bend instead of sliding like a doll's."""
    sc = Sculpt()
    for q, k in [(blob((0, 0.53, 0.01), (0.166, 0.16, 0.146)), 0.05), (blob((0, 0.715, 0.0), (0.14, 0.145, 0.122)), 0.08),
                 (blob((0, 0.885, 0.0), (0.098, 0.12, 0.093)), 0.06), (blob((0.12, 0.78, 0.0), (0.068, 0.06, 0.064)), 0.05)]:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    L0, e0 = leg((0.088, 0.47, 0.0), (0.112, 0.29, -0.015), (0.122, 0.135, 0.015), (0.14, -1), (0.102, 0.078, 0.062), 1.12, 0.2)
    L1, e1 = leg((-0.088, 0.47, 0.0), (-0.112, 0.29, -0.015), (-0.122, 0.135, 0.015), (-0.14, -1), (0.102, 0.078, 0.062), 1.12, 0.2)
    sc.add(shape_of([L0, L1]), k=0.045)
    for a, b, rr, bend in [((0.0, 0.905, -0.09), (0.0, 0.740, -0.19), 0.05, (0, 0, -0.022)), ((0.062, 0.905, -0.08), (0.09, 0.765, -0.175), 0.048, (0.01, 0, -0.02)),
                           ((0.108, 0.905, -0.05), (0.178, 0.795, -0.10), 0.047, (0.015, 0, -0.01)), ((0.122, 0.905, 0.02), (0.21, 0.815, 0.03), 0.046, (0.012, 0.0, 0)),
                           ((0.062, 0.915, 0.07), (0.115, 0.790, 0.15), 0.05, (0, 0, 0.015)), ((0.0, 0.915, 0.08), (0.0, 0.745, 0.17), 0.052, (0, 0, 0.018)),
                           ((0.03, 0.955, -0.085), (0.045, 0.830, -0.185), 0.042, (0.005, 0, -0.015)), ((0.088, 0.955, -0.06), (0.14, 0.850, -0.135), 0.04, (0.01, 0, -0.01)),
                           ((0.13, 0.52, 0.05), (0.19, 0.425, 0.095), 0.044, (0.01, 0, 0))]:
        q = lock(a, b, rr, bend, n=9)
        sc.add(q, k=0.014)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=0.014)
    c, r = np.array((0, 0.655, -0.126)), 0.036
    sc.carve(blob(c, (r * 1.12, r * 1.25, r * 1.0)), k=0.012)
    f = Part("body", sc, 0.0055, 6450, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    z = -0.13     # the black flame of fur round the core
    f.mark(union([blob((0, 0.640, z), (0.068, 0.07, 0.1)), blob((0.032, 0.717, z), (0.02, 0.062, 0.1), (0, 0, -14)), blob((-0.032, 0.717, z), (0.02, 0.062, 0.1), (0, 0, 14)),
                  blob((0, 0.740, z), (0.02, 0.08, 0.1)), blob((0.062, 0.685, z), (0.016, 0.05, 0.1), (0, 0, -28)), blob((-0.062, 0.685, z), (0.016, 0.05, 0.1), (0, 0, 28)),
                  blob((0, 0.560, z), (0.026, 0.065, 0.1))], 0.012), soot, tuft=0.008)
    for a, e, ra, rb in [((0, 0.80, 0.13), (0, 0.57, 0.155), 0.03, 0.005), ((0.045, 0.76, 0.12), (0.135, 0.68, 0.09), 0.02, 0.003), ((0.04, 0.67, 0.12), (0.125, 0.585, 0.09), 0.018, 0.003)]:
        q = stroke(sc, a, e, ra, rb)
        f.mark(q, soot, tuft=0.016)
        if e[0]:
            f.mark(q.mirror(), soot, tuft=0.016)
    f.mark(lambda p: p[:, 1] - 0.19, soot, tuft=0.03)
    f.mark(lambda p: np.min([q(p) for q in e0 + e1], axis=0) - 0.0035, soot)

    def weights(p):
        lg = smooth(0.53, 0.40, p[:, 1])
        right = smooth(-0.02, 0.02, p[:, 0])
        hd = smooth(0.875, 0.995, p[:, 1]) * 0.75
        w = {"Leg0": lg * right, "Leg1": lg * (1 - right), "Head": hd * (1 - lg), "Hips": (1 - lg) * (1 - hd)}
        return leg_weights(w, p, *LEG, 0.05, 0.035)
    f.group, f.weights = "Hips__body", weights
    h.add(f)

    b = Sculpt()
    b.add(blob(c, (r, r * 1.12, r * 0.8)))
    b.add(limb(c + (0, r * 0.6, 0), c + (0, r * 1.75, r * 0.25), r * 0.62, r * 0.06), k=0.03)

    def lit(p, n):
        q = np.hypot((p[:, 0] - c[0]) / r, (p[:, 1] - c[1] + r * 0.15) / (r * 1.35))
        return ramp(np.clip(q, 0, 1), [(0, col("fff6c8")), (0.35, col("ffd65c")), (0.7, col("ff8a1e")), (1.0, col("e04a0a"))])
    k = h.add(Part("core", b, 0.005, 320, lit, mat="glow", streak=0, shade=False))
    k.group, k.weights = "Hips__core", lambda p: {"Hips": np.ones(len(p))}


def lids(h, f, P):
    """Eyelids that blink: a strip over each eye, tucked under the brow when open (the shape key "blink" shuts it)."""
    for i, e in enumerate(f.eyes):
        s = 1.0 - 2 * i
        u = P["lid"] if s > 0 else P.get("lid2", P["lid"])
        nx, ny = 15, 8
        a = np.linspace(-0.985, 0.985, nx)
        rx, ry, rz = e.r + 0.0056

        def at(x, y, grow=0.0):
            z = (rz + grow) * np.sqrt(np.clip(1 - x ** 2 - y ** 2, 0, 1))
            return e.c + e.x * (x * rx)[..., None] + e.y * (y * ry)[..., None] + e.z * z[..., None]
        edge = np.sqrt(np.clip(1 - a ** 2, 0, 1)) * 0.985
        top = np.clip(u["top"] - s * u.get("tilt", 0) * a + u.get("curve", -0.18) * a ** 2, -edge, edge)
        t = np.linspace(0, 1, ny)[:, None]
        X = np.tile(a, (ny, 1))
        up = np.minimum(top + 0.16, edge)
        shut = up + (-edge * 0.96 - up) * t
        wide = up + (np.minimum(top + 0.05, edge) - up) * t
        vs, vo = at(X, shut).reshape(-1, 3), at(X, wide, -0.0006).reshape(-1, 3)
        n = unit(((vs - e.c) @ np.stack([e.x, e.y, e.z], 1)) / np.array([rx, ry, rz]) ** 2) @ np.stack([e.x, e.y, e.z])
        idx = np.arange(nx * ny).reshape(ny, nx)
        q = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
        tri = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
        fn = np.cross(vs[tri[:, 1]] - vs[tri[:, 0]], vs[tri[:, 2]] - vs[tri[:, 0]])
        if ((fn * n[tri].mean(1)).sum(1) < 0).mean() > 0.5:
            tri = tri[:, ::-1]

        def skin(p, nn, e=e):
            x, y, _ = e.local(p)
            # shut, the eye is a lash line bowed downwards: mask fur above it, cheek fur below, not one dark disc
            line = -0.33 + 0.34 * (x / rx) ** 2
            up = y / ry - line
            fur = streaks(p, np.tile(e.y, (len(p), 1)), 0.0046, 0.050, 11)[:, None]
            dark = mix(np.tile(col("2b232d"), (len(p), 1)), col("4a3f4c"), fur[:, 0])
            pale = mix(np.tile(col("7d727c"), (len(p), 1)), col("a89da3"), fur[:, 0])
            c = mix(pale, dark, smooth(-0.03, 0.03, up))
            return mix(c, col("0f0b10"), smooth(0.075, 0.045, np.abs(up)))
        b = Sculpt()
        b.add(e.ball())
        k = Part("lid", b, 0.005, 300, skin, rot=P["rot"], at=P["at"], streak=0.0, shade=False)
        k.scale = f.scale
        k.ready, k.ghost, k.open = (vs, tri, n), True, k.world(vo)
        k.group, k.weights = "Head__lids", lambda p: {"Head": np.ones(len(p))}
        h.add(k)


def cindrel():
    h = Hero()
    P = dict(
        at=HEAD_AT, rot=(-2, 0, 0), tris=11600, eyetris=460, whitefluff=True, cell=0.0044, fine=16, lidthick=0.0105, nostrils=True,
        skull=[(blob((0, 0.036, 0.005), (0.262, 0.226, 0.238)), 0.05), (blob((0.118, -0.062, -0.055), (0.112, 0.098, 0.13)), 0.07),
               (limb((0, -0.040, -0.150), (0, -0.066, -0.336), 0.112, 0.047), 0.06),                  # muzzle
               (blob((0.030, -0.092, -0.290), (0.040, 0.034, 0.052)), 0.022),                          # the lips' two pads
               (limb((0, -0.128, -0.13), (0, -0.134, -0.272), 0.066, 0.032), 0.022)],                  # jaw and chin
        form=[(limb((0.050, 0.080, -0.232), (0.172, 0.122, -0.158), 0.022, 0.014), 0.045),               # brow ridge
              (limb((0.088, -0.100, -0.205), (0.185, -0.052, -0.135), 0.036, 0.028), 0.05)],              # cheekbone
        texel=1.9, fluffs=((-0.46, 0.21, 0.026), (-0.18, 0.36, 0.034), (0.12, 0.31, 0.034), (0.42, 0.18, 0.026)), fluff=1.12, fluffk=0.013, fan=0.0, blushed=0.2, ivory=col("ece2d0"),
        tufts=[((0.17, -0.045, -0.02), (0.405, -0.075, 0.055), 0.062, (0, -0.030, 0)), ((0.16, -0.09, -0.02), (0.355, -0.165, 0.035), 0.055, (0.012, -0.024, 0)),
               ((0.13, -0.125, -0.03), (0.268, -0.250, 0.005), 0.050, (0.016, -0.014, 0)), ((0.19, 0.015, 0.03), (0.365, 0.030, 0.125), 0.052, (0, -0.018, 0)),
               ((0.17, -0.055, -0.075), (0.318, -0.105, -0.035), 0.036, (0.004, -0.018, -0.006)), ((0.145, -0.105, -0.085), (0.252, -0.182, -0.055), 0.033, (0.008, -0.014, -0.006)),
               ((0.085, -0.13, -0.06), (0.160, -0.262, -0.035), 0.042, (0.012, 0, 0))],
        crown=[((0.0, 0.215, -0.02), (0.125, 0.41, -0.115), 0.05, (-0.035, 0.03, -0.01)), ((-0.03, 0.215, -0.03), (-0.005, 0.40, -0.16), 0.042, (-0.035, 0.02, 0)),
               ((0.03, 0.215, 0.0), (0.118, 0.335, -0.06), 0.037, (-0.02, 0.03, 0))],
        nape=[((0.0, 0.25, 0.06), (0.0, 0.03, 0.25), 0.045, 0.004), ((0.08, 0.22, 0.12), (0.08, 0.06, 0.23), 0.026, 0.003)],
        ear=dict(base=(0.155, 0.185, 0.02), tip=(0.335, 0.555, 0.06), face=(0.25, 0.0, -1), w=0.120, cup=0.055, bend=-0.02),
        eye=dict(pos=(0.112, 0.022, -0.190), r=(0.082, 0.094, 0.055), look=(0.36, 0.03, -1), iris=0.064, gaze=(0.0, -0.004), cross=-0.010, pupil=0.50, roll=-9, brushed=True),
        lid=dict(top=0.62, tilt=0.13, curve=-0.50, low=-0.50, lowtilt=0.13, lowcurve=0.40),
        lid2=dict(top=0.78, tilt=0.10, curve=-0.50, low=-0.54, lowtilt=0.13, lowcurve=0.40),
        mask=dict(swept=True, margin=(0.012, 0.004, 0.010), tuft=0.015, under=0.010,
                  wings=[((0.0, 0.004, -0.25), (0.070, 0.016, -0.235), 0.007, 0.032), ((0.135, 0.062, -0.20), (0.268, 0.178, 0.0), 0.052, 0.002),
                         ((0.066, -0.004, -0.235), (0.050, -0.066, -0.300), 0.021, 0.002)]),
        blush=((0.178, -0.075, -0.175), 0.035),
        nose=((0, -0.034, -0.382), (0.034, 0.0245, 0.022)),
        mouth=dict(n=46, width=0.0048, cleft=(-0.060, -0.098),
                   line=[(-0.124, -0.056, -0.205), (-0.106, -0.082, -0.225), (-0.074, -0.104, -0.270), (-0.034, -0.114, -0.325), (0.0, -0.099, -0.350), (0.034, -0.115, -0.325), (0.076, -0.099, -0.270), (0.114, -0.066, -0.222), (0.136, -0.034, -0.195)],
                   fang=[((0.047, -0.106, -0.305), (0.049, -0.128, -0.312), 0.0095)]))
    head(h, P)
    f = h.parts[0]

    crown = [lock(*c) for c in P["crown"]]

    def head_weights(p):
        q = f.local(p)
        w = {}
        hair = np.min([c(q) for c in crown], axis=0)
        for i, ear in enumerate(f.ears):
            d = np.min([ear.shape()(q)] + [k(q) for k in f.fluffs[len(f.fluffs) // 2 * i:len(f.fluffs) // 2 * (i + 1)]], axis=0)
            mine = (d < 0.015) & (d < hair) & (q[:, 0] * (1 - 2 * i) > 0.06)      # the hair between them stays with the head
            w[f"Ear{i}"] = smooth(0.04, 0.42, ear.local(q)[1]) * mine
        w["Head"] = 1 - w["Ear0"] - w["Ear1"]
        return w
    f.group, f.weights = "Head__head", head_weights
    for k in h.parts[1:]:
        k.group, k.weights = "Head__eyes", lambda p: {"Head": np.ones(len(p))}
    lids(h, f, P)
    if os.environ.get("FACE"):      # quick look at the head alone
        return h

    body(h)
    for i, s in enumerate((1.0, -1.0)):
        n = len(h.parts)
        arm(h, f"arm{i}", *(tuple(np.array(q) * (s, 1, 1)) for q in ARM), (0.02 * s, -1, -0.18), (-1.0 * s, 0.0, 0.0), size=1.22, cufflen=0.085, tris=1950)
        a = h.parts[n]
        m, d = np.array((s, 1, 1)), unit(np.array((0.5 * s, -0.8, 0.0)))

        def weights(p, i=i, m=m, d=d):
            return arm_weights(p, i, smooth(-0.015, 0.08, (p - ARM[0] * m) @ d), *(q * m for q in ARM), 0.045)
        a.group, a.weights = f"Arm{i}__arm", weights
        print(f"  hand {i} grips at {np.round(a.grip, 3)}")

    n = len(h.parts)
    tail(h, TAIL, [], [
        [(0, 0.955, 0.635, 0.05), (0.01, 1.065, 0.61, 0.08), (-0.02, 1.19, 0.60, 0.056), (0.02, 1.32, 0.575, 0.02), (0.075, 1.385, 0.555, 0.002)],
        [(0.035, 1.0, 0.63, 0.045), (0.098, 1.08, 0.61, 0.036), (0.115, 1.185, 0.59, 0.004)], [(-0.035, 1.0, 0.635, 0.045), (-0.085, 1.085, 0.63, 0.034), (-0.09, 1.175, 0.62, 0.004)],
        [(0.0, 1.0, 0.675, 0.04), (0.0, 1.10, 0.71, 0.03), (0.01, 1.185, 0.705, 0.004)]], band=(0.80, 0.05), tris=4500, deep=0.3, flametris=1300, neat=True)
    t, fl = h.parts[n], h.parts[n + 1]
    ln = h.tail_along
    at = [0.03, 0.40, 0.63, 0.86]     # where along the tail each joint sits

    def tail_weights(p):
        u = ln(p)[0]
        step = [smooth(a - 0.14, a + 0.14, u) for a in at]
        step[0] = smooth(-0.02, 0.10, u)
        w = {"Hips": 1 - step[0]}
        for j in range(4):
            w[f"Tail{j}"] = step[j] * (1 - step[j + 1] if j < 3 else 1)
        rest = 1 - sum(w.values())
        w["Tail3"] = w["Tail3"] + np.maximum(rest, 0)
        return w
    t.group, t.weights = "Tail0__tail", tail_weights
    fl.group, fl.weights = "Tail3__flame", lambda p: {"Tail3": np.ones(len(p))}
    fl.fire = lambda p: np.clip((p[:, 1] - 0.95) / 0.43, 0, 1)
    return h


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    repo = os.path.dirname(os.path.dirname(HERE))
    out = args[0] if args else os.path.join(repo, "art", "creatures", "cindrel.glb")
    blend = None if args else os.path.join(repo, "art", "creatures", "src", "cindrel.blend")
    cindrel().build_rigged("cindrel", JOINTS, out, blend, int(args[1]) if len(args) > 1 else 2048)
