"""Cindrel, the starter and mascot. Redesigned in step 581: the owner's pick, "Hero" with the "Fang" eye markings.

    blender --background --factory-startup --python tools/blender/cindrel_hero.py [-- <out.glb> [texture size]]

Sculpted and painted from nothing by hero_kit.py; the shared pieces (head, arm, tail) are in cindrel_takes.py, every measure of
the face is hero_face() in cindrel_looks.py.
Writes art/creatures/cindrel.glb (one skeleton, a mesh per region, a blink shape on the lids) and its .blend.
The joints are the ones ModelLibrary._r_cindrel makes: change both together. SkinRig moves the skeleton in game.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cindrel_takes import arm, coat, soot, stroke, tail, union  # noqa: E402
from cindrel_looks import HERO_SIZE, flames, hero_face, hero_paint, wear  # noqa: E402
from hero_kit import Hero, Part, arm_weights, fore_joints, col, leg_joints, leg_weights, lock, mix, ramp, smooth, tube, unit  # noqa: E402
from kit import Sculpt, Shape, ball, blob, limb, rbox  # noqa: E402

HEAD_AT = (0.0, 1.130, -0.03)
TAIL = [(0, 0.475, 0.09, 0.060), (0, 0.400, 0.27, 0.095), (0, 0.435, 0.48, 0.142), (0, 0.615, 0.64, 0.168), (0, 0.835, 0.67, 0.145), (0, 1.005, 0.63, 0.075)]
LEG = ((0.095, 0.455, 0.0), (0.125, 0.290, -0.015), (0.138, 0.135, 0.012), (0.138, 0.0, 0.0))     # hip, knee, ankle, sole
ARM = ((0.165, 0.795, 0.0), (0.285, 0.675, 0.03), (0.328, 0.545, -0.028))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.515, 0)),
    ("Head", "Hips", (0, 0.895, -0.02)),
    ("Ear0", "Head", (0.18, 1.340, 0.0)), ("Ear1", "Head", (-0.18, 1.340, 0.0)),
    ("Arm0", "Hips", (0.21, 0.772, 0.0)), ("Arm1", "Hips", (-0.21, 0.772, 0.0)),
    ("Leg0", "", (0.105, 0.465, 0.0)), ("Leg1", "", (-0.105, 0.465, 0.0)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.475, 0.10)), ("Tail1", "Tail0", (0, 0.410, 0.40)),
    ("Tail2", "Tail1", (0, 0.615, 0.64)), ("Tail3", "Tail2", (0, 0.925, 0.655)),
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
    """Torso and legs in one skin, so the hips bend instead of sliding like a doll's. Short and sturdy: the chest is as wide as the hips."""
    sc = Sculpt()
    for q, k in [(blob((0, 0.475, 0.01), (0.182, 0.150, 0.155)), 0.05), (blob((0, 0.625, 0.0), (0.168, 0.150, 0.145)), 0.08),
                 (blob((0, 0.775, 0.0), (0.128, 0.11, 0.108)), 0.06), (blob((0.125, 0.785, 0.0), (0.075, 0.066, 0.07)), 0.05)]:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    legs = [leg(*(tuple(np.array(q) * (s, 1, 1)) for q in LEG[:3]), (0.14 * s, -1), (0.108, 0.096, 0.080), 1.34, 0.21) for s in (1.0, -1.0)]
    sc.add(shape_of([a for a, _ in legs]), k=0.045)
    for a, b, rr, bend in [((0.0, 0.855, -0.09), (0.0, 0.710, -0.185), 0.052, (0, 0, -0.012)), ((0.065, 0.855, -0.08), (0.098, 0.730, -0.17), 0.052, (0.01, 0, -0.012)),
                           ((0.112, 0.855, -0.045), (0.185, 0.755, -0.09), 0.052, (0.015, 0, -0.008)), ((0.125, 0.855, 0.025), (0.215, 0.770, 0.045), 0.052, (0.01, 0, 0.0)),
                           ((0.065, 0.865, 0.07), (0.11, 0.750, 0.155), 0.052, (0, 0, 0.012)), ((0.0, 0.865, 0.08), (0.0, 0.720, 0.17), 0.052, (0, 0, 0.012))]:
        q = lock(a, b, rr, bend, n=9)
        sc.add(q, k=0.014)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=0.014)
    c, r = np.array((0, 0.590, -0.146)), 0.040
    sc.carve(blob(c, (r * 1.12, r * 1.25, r * 1.0)), k=0.012)
    f = Part("body", sc, 0.0055, 6450, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    z = -0.146     # the black flame of fur round the core
    f.mark(union([blob((0, 0.575, z), (0.072, 0.070, 0.1)), blob((0.034, 0.650, z), (0.021, 0.055, 0.1), (0, 0, -16)), blob((-0.034, 0.650, z), (0.021, 0.055, 0.1), (0, 0, 16)),
                  blob((0, 0.670, z), (0.021, 0.07, 0.1))], 0.012), soot, tuft=0.008)
    f.mark(stroke(sc, (0, 0.725, 0.13), (0, 0.505, 0.16), 0.032, 0.006), soot, tuft=0.016)
    f.mark(lambda p: p[:, 1] - 0.200, soot, tuft=0.03)
    f.mark(lambda p: np.min([q(p) for q in legs[0][1] + legs[1][1]], axis=0) - 0.0035, soot)

    def weights(p):
        lg = smooth(0.520, 0.400, p[:, 1])
        right = smooth(-0.02, 0.02, p[:, 0])
        hd = smooth(0.820, 0.940, p[:, 1]) * 0.75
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
            if "lidfur" in P:       # a pale lid: only its top is in the black over the eye
                pale = mix(np.tile(P["lidfur"] * 0.86, (len(p), 1)), P["lidfur"], fur[:, 0])
                c = mix(pale, dark, smooth(0.95, 1.10, up + 0.25 * fur[:, 0]))
            else:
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
    P = hero_face("fang", at=HEAD_AT, rot=(-2, 0, 0))
    P["lidfur"] = np.array(col("c4b9ae"))     # the lids share the eyes' brighter material
    f = wear(h, P, HERO_SIZE)
    hero_paint(f)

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
        arm(h, f"arm{i}", *(tuple(np.array(q) * (s, 1, 1)) for q in ARM), (0.02 * s, -1, -0.18), (-1.0 * s, 0.0, 0.0), r=(0.066, 0.060, 0.056), size=1.45, cuff=0.090, cufflen=0.085, tris=1950)
        a = h.parts[n]
        m, d = np.array((s, 1, 1)), unit(np.array((0.5 * s, -0.8, 0.0)))

        def weights(p, i=i, m=m, d=d):
            return arm_weights(p, i, smooth(-0.015, 0.08, (p - ARM[0] * m) @ d), *(q * m for q in ARM), 0.045)
        a.group, a.weights = f"Arm{i}__arm", weights
        print(f"  hand {i} grips at {np.round(a.grip, 3)}")

    n = len(h.parts)
    tail(h, TAIL, [], flames(0, 0.980, 0.635, 1.02), band=(0.79, 0.05), tris=4500, deep=0.3, flametris=1300, neat=True)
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
    fl.fire = lambda p: np.clip((p[:, 1] - 0.975) / 0.43, 0, 1)
    return h


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    repo = os.path.dirname(os.path.dirname(HERE))
    out = args[0] if args else os.path.join(repo, "art", "creatures", "cindrel.glb")
    blend = None if args else os.path.join(repo, "art", "creatures", "src", "cindrel.blend")
    cindrel().build_rigged("cindrel", JOINTS, out, blend, int(args[1]) if len(args) > 1 else 2048)
