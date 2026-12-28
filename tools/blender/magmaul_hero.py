"""Magmaul, the Blunt evolution, redrawn in the starter fox's style (step 505).

    blender --background --factory-startup --python tools/blender/magmaul_hero.py [-- <out.glb> [texture size]]

The fox grown into a brute: the heaviest jaw and brow, big tusks, small ears round a crest of flame, a head sunk between
slabs of cooled rock with fire in the cracks, rock knuckles on arms that hang to the knees, and a thick tail.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cindrel_hero import shape_of  # noqa: E402
from cindrel_takes import EMBER, coat, soot, union  # noqa: E402
from flarelock_takes import CANNONEER, chest_flame, hind_shape, slag  # noqa: E402
from grown import add_locks, arms_on, blaze, boulder, both, core_on, drag, ear_joints, fist_claws, foot_claws, head_on, hit, only, seam, tail_on, write  # noqa: E402
from hero_kit import Hero, Part, fore_joints, col, leg_joints, leg_weights, smooth, unit  # noqa: E402
from kit import Sculpt, blob, limb  # noqa: E402

HEAD_AT, SIZE = (0.0, 1.700, -0.470), 1.04
FACE = dict(
    CANNONEER, rot=(4, 0, 0), tris=8600, eyetris=360, cell=0.0048, fine=16, fluff=1.45, ivory=col("d9caa9"), texel=1.5,
    fluffs=((-0.44, 0.36, 0.030), (-0.17, 0.58, 0.040), (0.12, 0.52, 0.040), (0.40, 0.32, 0.030)),
    skull=[(blob((0, 0.026, 0.010), (0.268, 0.198, 0.240)), 0.05), (blob((0.148, -0.098, -0.050), (0.136, 0.120, 0.145)), 0.07),
           (limb((0, -0.045, -0.150), (0, -0.080, -0.345), 0.132, 0.068), 0.06), (blob((0.042, -0.108, -0.305), (0.050, 0.040, 0.058)), 0.022),
           (limb((0, -0.150, -0.10), (0, -0.174, -0.300), 0.112, 0.062), 0.030)],
    form=[(limb((0.036, 0.078, -0.246), (0.196, 0.138, -0.158), 0.044, 0.032), 0.040), (limb((0.090, -0.105, -0.205), (0.210, -0.055, -0.130), 0.038, 0.032), 0.05)],
    crown=[((0.06, 0.185, 0.03), (0.095, 0.265, 0.150), 0.046, (0, 0.03, 0)), ((-0.06, 0.185, 0.03), (-0.095, 0.265, 0.150), 0.046, (0, 0.03, 0))],
    ear=dict(base=(0.192, 0.130, 0.03), tip=(0.350, 0.360, 0.130), face=(0.32, 0.0, -1), w=0.108, cup=0.055, bend=-0.02),
    eye=dict(iris=0.053, pupil=0.44, roll=-13),
    lid=dict(top=0.10, tilt=0.30, curve=-0.30, low=-0.46, lowtilt=0.13, lowcurve=0.34), lid2=dict(top=0.10, tilt=0.30, curve=-0.30, low=-0.46, lowtilt=0.13, lowcurve=0.34),
    nose=((0, -0.044, -0.408), (0.046, 0.033, 0.026)),
    mouth=dict(cleft=(-0.077, -0.118), line=[(-0.150, -0.112, -0.190), (-0.126, -0.116, -0.230), (-0.090, -0.120, -0.280), (-0.044, -0.134, -0.335), (0.0, -0.120, -0.362), (0.044, -0.134, -0.335), (0.090, -0.120, -0.280), (0.126, -0.116, -0.230), (0.150, -0.112, -0.190)],
               fang=[((s * 0.084, -0.142, -0.284), (s * 0.114, -0.050, -0.312), 0.0205) for s in (1, -1)]))
TAIL = [(0, 0.76, 0.30, 0.120), (0, 0.65, 0.56, 0.168), (0, 0.62, 0.82, 0.200), (0, 0.71, 1.04, 0.172), (0, 0.86, 1.16, 0.088)]
LEG = ((0.240, 0.66, 0.03), (0.335, 0.42, -0.055), (0.355, 0.27, 0.045), (0.360, 0.165, 0.035))     # hip, knee, hock, ankle
ARM = ((0.610, 1.700, -0.02), (0.830, 1.300, 0.025), (0.790, 0.916, -0.090))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.62, 0)), ("Head", "Hips", (0, 1.62, -0.46)), *ear_joints(HEAD_AT, SIZE, FACE),
    ("Arm0", "Hips", (0.74, 1.74, -0.04)), ("Arm1", "Hips", (-0.74, 1.74, -0.04)),
    ("Leg0", "", (0.36, 0.56, 0.06)), ("Leg1", "", (-0.36, 0.56, 0.06)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.72, 0.38)), ("Tail1", "Tail0", (0, 0.62, 0.74)), ("Tail2", "Tail1", (0, 0.72, 1.05)),
]


def body(h):
    sc = Sculpt()
    for q, k in [(blob((0, 0.78, 0.03), (0.350, 0.225, 0.290)), 0.05), (blob((0, 1.02, 0.01), (0.415, 0.330, 0.345)), 0.10), (blob((0, 1.46, 0.0), (0.540, 0.350, 0.385)), 0.14),
                 (blob((0, 1.70, 0.09), (0.400, 0.225, 0.300)), 0.10), (blob((0.230, 1.40, -0.260), (0.230, 0.165, 0.130)), 0.09), (blob((0, 1.62, -0.27), (0.230, 0.205, 0.220)), 0.08),
                 (blob((0.590, 1.690, -0.02), (0.235, 0.205, 0.225)), 0.09)]:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    legs = [hind_shape((0.240 * s, 0.66, 0.03), (0.335 * s, 0.42, -0.055), (0.355 * s, 0.27, 0.045), (0.360 * s, 0.165, 0.035), (0.12 * s, -1), (0.215, 0.170, 0.132), 2.05, 0.33, 1.5) for s in (1, -1)]
    sc.add(shape_of([a for a, _ in legs]), k=0.07)
    add_locks(sc, [((0.0, 1.55, -0.42), (0.0, 1.215, -0.500), 0.098, (0, 0, -0.04)), ((0.12, 1.56, -0.41), (0.19, 1.255, -0.490), 0.094, (0.02, 0, -0.03)), ((0.24, 1.60, -0.34), (0.38, 1.345, -0.440), 0.092, (0.03, 0.01, -0.02)),
                   ((0.33, 1.68, -0.24), (0.53, 1.480, -0.330), 0.086, (0.03, 0.01, -0.01)),
                   ((0.0, 1.88, 0.16), (0.0, 1.50, 0.530), 0.120, (0, 0.03, 0.06)), ((0.15, 1.87, 0.16), (0.24, 1.53, 0.510), 0.115, (0.01, 0.03, 0.06)), ((0.30, 1.83, 0.14), (0.46, 1.56, 0.440), 0.105, (0.02, 0.03, 0.05)),
                   ((0.62, 1.60, 0.12), (0.72, 1.36, 0.240), 0.080, (0.02, 0, 0.02)), ((0.35, 0.92, 0.10), (0.47, 0.70, 0.200), 0.084, (0.02, 0, 0))], k=0.022)
    r = 0.088
    c = hit(sc, (0, 1.115, -1.0), (0, 1.115, 0)) + (0, 0, 0.032)
    sc.carve(blob(c, (r * 1.12, r * 1.25, r)), k=0.016)
    f = Part("body", sc, 0.0088, 8000, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    f.mark(union([blob(q, w, (0, 0, z)) for q, w, z in chest_flame(1.10, c[2], 1.95)], 0.02), soot, tuft=0.016)
    for pts in ([(0.075, 1.17), (0.135, 1.215), (0.150, 1.27)], [(0.085, 1.07), (0.140, 1.045), (0.185, 1.075)], [(0.045, 1.01), (0.060, 0.945), (0.035, 0.895)]):     # the heat cracks the soot round the core
        q = drag(sc, pts, 0.014, 0.003, -1.0)
        f.mark(union([drag(sc, pts, 0.040, 0.014, -1.0)], 0.01), soot, tuft=0.012)
        f.mark(union([drag(sc, pts, 0.040, 0.014, -1.0).mirror()], 0.01), soot, tuft=0.012)
        both(f, q, EMBER, 0.0)
    for a, b in (((0.07, 1.30), (0.36, 1.22)), ((0.07, 1.10), (0.31, 1.00)), ((0.06, 0.92), (0.24, 0.84))):
        both(f, drag(sc, [a, b], 0.040, 0.005), soot, 0.024)
    f.mark(lambda p: p[:, 1] - 0.315, soot, tuft=0.05)
    f.mark(lambda p: np.min([q(p) for q in legs[0][1] + legs[1][1]], axis=0) - 0.0045, soot)
    f.mark(lambda p: p[:, 1] - 0.022, col("3a2f38"))

    def weights(p):
        lg = smooth(0.80, 0.50, p[:, 1])
        right = smooth(-0.05, 0.05, p[:, 0])
        hd = smooth(-0.20, -0.44, p[:, 2]) * smooth(1.36, 1.54, p[:, 1]) * smooth(0.36, 0.20, np.abs(p[:, 0])) * 0.6
        w = {"Leg0": lg * right, "Leg1": lg * (1 - right), "Head": hd * (1 - lg), "Hips": (1 - lg) * (1 - hd)}
        return leg_weights(w, p, *LEG, 0.075, 0.055)
    f.group, f.weights = "Hips__body", weights
    h.add(f)
    core_on(h, c, r)
    for i, s in enumerate((1, -1)):
        foot_claws(h, i, (0.360 * s, 0.165, 0.035), (0.12 * s, -1), 2.05, 0.050)
    return sc


def rock(p, n):
    return slag(p * 0.5, n)      # cracks to a brute's scale


def rocks(h, sc):
    """Boulders of cooled magma: three on each shoulder and a ridge down the spine, lit seams across them."""
    for i, s in enumerate((1.0, -1.0)):
        q = Sculpt()
        for at, r, seed in (((0.625, 1.835, -0.02), (0.235, 0.190, 0.250), 3), ((0.435, 1.925, 0.080), (0.175, 0.130, 0.190), 5), ((0.800, 1.700, 0.045), (0.140, 0.160, 0.185), 8)):
            b = boulder(at, r, seed)
            q.add(b if s > 0 else b.mirror(), k=0.008)
        k = h.add(Part(f"rock{i}", q, 0.0095, 540, rock, streak=0))
        k.group, k.weights = "Hips__body", only("Hips")
        rows = [(*(hit(q, (x * s, 2.4, z), (x * s, 1.2, z)) - (0, 0.004, 0)), r) for x, z, r in
                ((0.520, -0.140, 0.005), (0.590, -0.060, 0.017), (0.560, 0.030, 0.020), (0.660, 0.085, 0.018), (0.740, 0.050, 0.005))]
        seam(h, f"seam{i}", "Hips__core", "Hips", rows, 130)
    q = Sculpt()
    for i, y in enumerate((1.80, 1.57, 1.35, 1.15, 0.97)):
        z, k = hit(sc, (0, y, 1.0), (0, y, 0))[2], 1.0 - 0.12 * i
        q.add(boulder((0, y, z + 0.025), (0.150 * k, 0.092 * k, 0.110 * k), 40 + i), k=0.004)
    k = h.add(Part("ridge", q, 0.0095, 460, rock, streak=0))
    k.group, k.weights = "Hips__body", only("Hips")


def magmaul():
    h = Hero()
    head_on(h, HEAD_AT, SIZE, FACE)
    y, z = HEAD_AT[1], HEAD_AT[2]
    blaze(h, "crest", "Head", [[(0, y + 0.165, z - 0.02, 0.046), (0.0, y + 0.265, z + 0.03, 0.066), (0.012, y + 0.365, z + 0.11, 0.042), (-0.01, y + 0.445, z + 0.19, 0.003)]] +
          [[(0.04 * s, y + 0.165, z + 0.01, 0.038), (0.085 * s, y + 0.250, z + 0.06, 0.042), (0.105 * s, y + 0.325, z + 0.135, 0.006)] for s in (1, -1)], 420)
    if os.environ.get("FACE"):
        return h
    rocks(h, body(h))
    for i, a in enumerate(arms_on(h, JOINTS, *map(np.array, ARM), 0.22, 0.130,
                                  r=(0.178, 0.148, 0.128), size=3.0, cuff=0.205, cufflen=0.23, tris=1950, shag=1.9)):
        s = 1 - 2 * i
        q = Sculpt()        # rock over the back of the fist, lit across the knuckles
        for at, r, seed in (((0.900, 0.775, -0.120), (0.105, 0.140, 0.175), 11), ((0.885, 0.925, -0.080), (0.095, 0.110, 0.145), 12), ((0.850, 0.665, -0.150), (0.120, 0.080, 0.150), 13)):
            b = boulder(at, r, seed)
            q.add(b if s > 0 else b.mirror(), k=0.008)
        k = h.add(Part(f"knuckles{i}", q, 0.009, 380, rock, streak=0))
        rows = [(*(hit(q, (1.4 * s, y, z), (0.7 * s, y, z)) - (0.004 * s, 0, 0)), r) for y, z, r in ((0.760, -0.235, 0.005), (0.800, -0.170, 0.016), (0.770, -0.100, 0.018), (0.815, -0.040, 0.005))]
        seam(h, f"heat{i}", f"Arm{i}__core", f"Fore{i}", rows, 110)
        fist_claws(h, a, i, 3.0, 0.040, 0.0115)
        k.group, k.weights = f"Arm{i}__arm", only(f"Fore{i}")
    tail_on(h, TAIL, [
        [(0, 0.83, 1.145, 0.078), (0.01, 0.97, 1.205, 0.118), (-0.02, 1.13, 1.235, 0.082), (0.02, 1.28, 1.250, 0.032), (0.07, 1.37, 1.260, 0.002)],
        [(0.05, 0.88, 1.16, 0.060), (0.130, 0.99, 1.21, 0.048), (0.155, 1.12, 1.23, 0.004)], [(-0.05, 0.88, 1.16, 0.060), (-0.125, 1.00, 1.21, 0.046), (-0.135, 1.11, 1.23, 0.004)]],
        [0.04, 0.42, 0.72], soft=0.13, band=(0.62, 0.05), tris=2800, flametris=760)
    return h


if __name__ == "__main__":
    write("magmaul", magmaul, JOINTS)
