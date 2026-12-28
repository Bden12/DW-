"""Flarelock, the gun evolution (step 503): the owner's pick of flarelock_takes.py, "Cannoneer".

    blender --background --factory-startup --python tools/blender/flarelock_hero.py [-- <out.glb> [texture size]]

Cindrel grown broad: the same head, mask, core, gauntlets and tail flame, with four chimneys of cooling slag on its
shoulders, a singed beard, tusks, and a tail like a powder keg with the flame as its fuse. Made as cindrel_hero.py is:
one skeleton, a mesh per region, a blink shape. Writes art/creatures/flarelock.glb and its .blend.
The joints are the ones ModelLibrary._r_flarelock makes: change both together.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cindrel_hero import lids, shape_of  # noqa: E402
from cindrel_takes import arm, coat, soot, stroke, tail, union  # noqa: E402
from flarelock_takes import CANNONEER, chest_flame, face, hind_shape, look, singe, vent  # noqa: E402
from hero_kit import Hero, Part, arm_weights, fore_joints, col, leg_joints, leg_weights, lock, ramp, smooth, unit  # noqa: E402
from kit import Sculpt, blob, limb  # noqa: E402

HEAD_AT, SIZE = (0.0, 1.50, -0.12), 0.86
TAIL = [(0, 0.78, 0.13, 0.075), (0, 0.65, 0.32, 0.135), (0, 0.61, 0.54, 0.200), (0, 0.72, 0.71, 0.205), (0, 0.90, 0.77, 0.130), (0, 1.06, 0.75, 0.034), (0, 1.17, 0.69, 0.024)]
LEG = ((0.125, 0.76, 0.0), (0.200, 0.47, -0.070), (0.215, 0.25, 0.055), (0.220, 0.125, 0.025))     # hip, knee, hock, ankle
ARM = ((0.285, 1.245, 0.0), (0.415, 1.030, 0.045), (0.440, 0.805, -0.035))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.80, 0)),
    ("Head", "Hips", (0, 1.35, -0.06)),
    ("Ear0", "Head", (0.165, 1.64, -0.10)), ("Ear1", "Head", (-0.165, 1.64, -0.10)),
    ("Arm0", "Hips", (0.33, 1.24, 0.0)), ("Arm1", "Hips", (-0.33, 1.24, 0.0)),
    ("Leg0", "", (0.14, 0.76, 0.0)), ("Leg1", "", (-0.14, 0.76, 0.0)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.78, 0.14)), ("Tail1", "Tail0", (0, 0.63, 0.45)),
    ("Tail2", "Tail1", (0, 0.72, 0.71)), ("Tail3", "Tail2", (0, 0.98, 0.77)),
]
FACE = dict(CANNONEER, rot=(4, 0, 0), tris=9800, eyetris=400, cell=0.0046, fine=16, fluff=1.3, ivory=col("d9caa9"),
            fluffs=((-0.44, 0.36, 0.030), (-0.17, 0.58, 0.040), (0.12, 0.52, 0.040), (0.40, 0.32, 0.030)),
            mouth=dict(CANNONEER["mouth"], fang=[((0.070, -0.130, -0.296), (0.092, -0.074, -0.312), 0.0135), ((-0.070, -0.130, -0.296), (-0.092, -0.074, -0.312), 0.0135)]))


def only(bone):
    return lambda p: {bone: np.ones(len(p))}


def body(h):
    """Torso and legs in one skin, so the hips bend instead of sliding."""
    sc = Sculpt()
    for q, k in [(blob((0, 0.80, 0.01), (0.215, 0.160, 0.180)), 0.05), (blob((0, 0.98, -0.005), (0.235, 0.185, 0.190)), 0.08), (blob((0, 1.17, 0.0), (0.285, 0.190, 0.195)), 0.08),
                 (blob((0, 1.33, -0.02), (0.135, 0.13, 0.125)), 0.06), (blob((0.265, 1.245, 0.0), (0.120, 0.105, 0.115)), 0.06)]:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    legs = [hind_shape((0.125 * s, 0.76, 0.0), (0.200 * s, 0.47, -0.070), (0.215 * s, 0.25, 0.055), (0.220 * s, 0.125, 0.025), (0.22 * s, -1), (0.142, 0.104, 0.078), 1.58, 0.32) for s in (1, -1)]
    sc.add(shape_of([a for a, _ in legs]), k=0.05)
    for a, b, rr, bend in [((0.0, 1.36, -0.13), (0.0, 1.13, -0.265), 0.066, (0, 0, -0.03)), ((0.08, 1.36, -0.12), (0.13, 1.16, -0.25), 0.064, (0.015, 0, -0.02)),
                           ((0.14, 1.35, -0.07), (0.27, 1.22, -0.16), 0.060, (0.02, 0.01, -0.01)), ((0.08, 1.38, 0.09), (0.12, 1.20, 0.24), 0.064, (0, 0, 0.02)),
                           ((0.0, 1.38, 0.10), (0.0, 1.17, 0.26), 0.064, (0, 0, 0.02)), ((0.17, 0.80, 0.05), (0.265, 0.67, 0.10), 0.056, (0.01, 0, 0))]:
        q = lock(a, b, rr, bend, n=9)
        sc.add(q, k=0.016)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=0.016)
    c, r = np.array((0, 1.030, -0.172)), 0.058
    sc.carve(blob(c, (r * 1.12, r * 1.25, r)), k=0.012)
    f = Part("body", sc, 0.0064, 7000, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    f.mark(union([blob(q, w, (0, 0, z)) for q, w, z in chest_flame(1.02, -0.19, 1.2)], 0.012), soot, tuft=0.009)
    for a, e, ra, rb in [((0, 1.17, 0.18), (0, 0.80, 0.17), 0.050, 0.008), ((0.04, 1.10, 0.17), (0.19, 1.00, 0.12), 0.030, 0.004), ((0.04, 0.96, 0.17), (0.17, 0.86, 0.12), 0.027, 0.004)]:
        q = stroke(sc, a, e, ra, rb)
        f.mark(q, soot, tuft=0.016)
        if e[0]:
            f.mark(q.mirror(), soot, tuft=0.016)
    edge = legs[0][1] + legs[1][1]
    f.mark(lambda p: p[:, 1] - 0.31, soot, tuft=0.04)
    f.mark(lambda p: np.min([q(p) for q in edge], axis=0) - 0.0035, soot)
    f.mark(lambda p: p[:, 1] - 0.016, col("3a2f38"))

    def weights(p):
        lg = smooth(0.84, 0.64, p[:, 1])
        right = smooth(-0.03, 0.03, p[:, 0])
        hd = smooth(1.26, 1.44, p[:, 1]) * 0.75 * smooth(0.24, 0.16, np.abs(p[:, 0]))
        w = {"Leg0": lg * right, "Leg1": lg * (1 - right), "Head": hd * (1 - lg), "Hips": (1 - lg) * (1 - hd)}
        return leg_weights(w, p, *LEG, 0.07, 0.045)
    f.group, f.weights = "Hips__body", weights
    h.add(f)

    b = Sculpt()
    b.add(blob(c, (r, r * 1.12, r * 0.8)))
    b.add(limb(c + (0, r * 0.6, 0), c + (0, r * 1.75, r * 0.25), r * 0.62, r * 0.06), k=0.03)

    def lit(p, n):
        q = np.hypot((p[:, 0] - c[0]) / r, (p[:, 1] - c[1] + r * 0.15) / (r * 1.35))
        return ramp(np.clip(q, 0, 1), [(0, col("fff6c8")), (0.35, col("ffd65c")), (0.7, col("ff8a1e")), (1.0, col("e04a0a"))])
    k = h.add(Part("core", b, 0.006, 320, lit, mat="glow", streak=0, shade=False))
    k.group, k.weights = "Hips__core", only("Hips")


def flarelock():
    h = Hero()
    P = look(at=HEAD_AT, **FACE)
    f = face(h, HEAD_AT, SIZE, **FACE)
    singe(f)
    crown = [lock(*c) for c in P["crown"]]

    def head_weights(p):
        q = f.local(p)
        w = {}
        hair = np.min([c(q) for c in crown], axis=0)
        half = len(f.fluffs) // 2
        for i, ear in enumerate(f.ears):
            d = np.min([ear.shape()(q)] + [k(q) for k in f.fluffs[half * i:half * (i + 1)]], axis=0)
            w[f"Ear{i}"] = smooth(0.04, 0.42, ear.local(q)[1]) * ((d < 0.015) & (d < hair) & (q[:, 0] * (1 - 2 * i) > 0.06))
        w["Head"] = 1 - w["Ear0"] - w["Ear1"]
        return w
    f.group, f.weights = "Head__head", head_weights
    for k in h.parts[1:]:
        k.group, k.weights = "Head__eyes", only("Head")
    lids(h, f, P)
    if os.environ.get("FACE"):      # quick look at the head alone
        return h

    body(h)
    fires = []
    for i, s in enumerate((1.0, -1.0)):
        for j, (a, b, ra, rb) in enumerate((((0.270, 1.265, 0.070), (0.385, 1.570, 0.190), 0.082, 0.066), ((0.165, 1.255, 0.140), (0.215, 1.490, 0.310), 0.068, 0.053))):
            n = len(h.parts)
            a, b = np.array(a) * (s, 1, 1), np.array(b) * (s, 1, 1)
            vent(h, f"vent{i}{j}", a, b, ra, rb)
            rock, fire = h.parts[n:]
            rock.tris, fire.tris = 460, 130
            rock.group, rock.weights = "Hips__body", only("Hips")
            fire.group, fire.weights = "Hips__flame", only("Hips")
            d = unit(b - a)
            fire.fire = lambda p, b=b, d=d: np.clip((p - b) @ d / 0.13, 0, 1) * 0.75     # still inside the rock, licking above it
            fires.append(fire)
    for i, s in enumerate((1.0, -1.0)):
        n = len(h.parts)
        m = np.array((s, 1, 1))
        arm(h, f"arm{i}", *(q * m for q in ARM), (0.02 * s, -1, -0.18), (-1.0 * s, 0.0, 0.0),
            r=(0.092, 0.074, 0.066), size=1.66, cuff=0.112, cufflen=0.15, tris=1900)
        a, d = h.parts[n], unit(np.array((0.5 * s, -0.8, 0.0)))

        def weights(p, i=i, m=m, d=d):
            return arm_weights(p, i, smooth(-0.02, 0.12, (p - ARM[0] * m) @ d), *(q * m for q in ARM), 0.075)
        a.group, a.weights = f"Arm{i}__arm", weights
        print(f"  hand {i} grips at {np.round(a.grip, 3)}, {np.round(a.grip - JOINTS[4 + i][2], 3)} from its joint")

    n = len(h.parts)
    tail(h, TAIL, [], [
        [(0, 1.16, 0.695, 0.026), (0.008, 1.24, 0.675, 0.052), (-0.012, 1.35, 0.655, 0.038), (0.015, 1.46, 0.635, 0.015), (0.05, 1.51, 0.62, 0.002)],
        [(0.022, 1.19, 0.69, 0.026), (0.066, 1.265, 0.67, 0.024), (0.080, 1.35, 0.66, 0.003)], [(-0.022, 1.19, 0.69, 0.026), (-0.058, 1.27, 0.68, 0.022), (-0.062, 1.345, 0.67, 0.003)]],
        band=(0.58, 0.05), tris=3500, neat=True, deep=0.3, flametris=620)
    t, fl = h.parts[n], h.parts[n + 1]
    ln = h.tail_along
    at = [0.03, 0.27, 0.50, 0.74]     # where along the tail each joint sits

    def tail_weights(p):
        u = ln(p)[0]
        step = [smooth(a - 0.11, a + 0.11, u) for a in at]
        step[0] = smooth(-0.02, 0.10, u)
        w = {"Hips": 1 - step[0]}
        for j in range(4):
            w[f"Tail{j}"] = step[j] * (1 - step[j + 1] if j < 3 else 1)
        w["Tail3"] = w["Tail3"] + np.maximum(1 - sum(w.values()), 0)
        return w
    t.group, t.weights = "Tail0__tail", tail_weights
    fl.group, fl.weights = "Tail3__flame", only("Tail3")
    fl.fire = lambda p: np.clip((p[:, 1] - 1.16) / 0.35, 0, 1)
    return h


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    repo = os.path.dirname(os.path.dirname(HERE))
    out = args[0] if args else os.path.join(repo, "art", "creatures", "flarelock.glb")
    blend = None if args else os.path.join(repo, "art", "creatures", "src", "flarelock.blend")
    flarelock().build_rigged("flarelock", JOINTS, out, blend, int(args[1]) if len(args) > 1 else 2048)
