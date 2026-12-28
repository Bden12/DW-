"""Pyrefang, the Slash evolution, redrawn in the starter fox's style (step 505).

    blender --background --factory-startup --python tools/blender/pyrefang_hero.py [-- <out.glb> [texture size]]

The fox grown lean: the longest muzzle of the line, bared fangs, tall swept ears, cheek locks that end in embers, a flame
mane at the nape, black blades of fur down the spine, and a long tail with the biggest flame. Same joints as before.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cindrel_hero import shape_of  # noqa: E402
from cindrel_takes import coat, soot, union  # noqa: E402
from flarelock_takes import chest_flame, hind_shape  # noqa: E402
from grown import add_locks, arms_on, blaze, both, core_on, drag, ear_joints, fist_claws, foot_claws, head_on, hit, singed, tail_on, write  # noqa: E402
from hero_kit import Hero, Part, fore_joints, col, leg_joints, leg_weights, lock, smooth, unit  # noqa: E402
from kit import Sculpt, blob, limb  # noqa: E402

HEAD_AT, SIZE = (0.0, 1.845, -0.13), 0.77
FACE = dict(
    rot=(2, 0, 0), tris=10000, eyetris=400, cell=0.0044, fine=16, ivory=col("e2d6bd"), fluff=1.5,
    fluffs=((-0.42, 0.24, 0.036), (-0.14, 0.40, 0.046), (0.15, 0.35, 0.046), (0.40, 0.22, 0.036)),
    skull=[(blob((0, 0.036, 0.005), (0.224, 0.205, 0.236)), 0.05), (blob((0.100, -0.058, -0.055), (0.096, 0.086, 0.13)), 0.07),
           (limb((0, -0.036, -0.150), (0, -0.076, -0.470), 0.102, 0.040), 0.06), (blob((0.026, -0.098, -0.420), (0.033, 0.029, 0.055)), 0.022),
           (limb((0, -0.124, -0.13), (0, -0.140, -0.395), 0.060, 0.028), 0.022)],
    form=[(limb((0.044, 0.080, -0.234), (0.170, 0.138, -0.150), 0.029, 0.019), 0.045), (limb((0.085, -0.095, -0.205), (0.172, -0.048, -0.135), 0.032, 0.026), 0.05)],
    tufts=[((0.15, -0.035, -0.02), (0.385, -0.050, 0.175), 0.056, (0, -0.030, 0)), ((0.14, -0.085, -0.02), (0.340, -0.165, 0.140), 0.051, (0.012, -0.024, 0)),
           ((0.11, -0.125, -0.03), (0.245, -0.285, 0.080), 0.047, (0.016, -0.014, 0)), ((0.17, 0.025, 0.04), (0.330, 0.060, 0.235), 0.046, (0, -0.018, 0)),
           ((0.08, -0.13, -0.06), (0.130, -0.290, -0.015), 0.041, (0.012, 0, 0))],
    crown=[((0.0, 0.200, -0.01), (0.0, 0.330, 0.230), 0.056, (0.0, 0.05, 0.0)), ((0.052, 0.190, 0.02), (0.070, 0.285, 0.235), 0.044, (0, 0.04, 0)), ((-0.052, 0.190, 0.02), (-0.070, 0.285, 0.235), 0.044, (0, 0.04, 0))],
    ear=dict(base=(0.128, 0.170, 0.04), tip=(0.270, 0.650, 0.220), face=(0.32, 0.0, -1), w=0.112, cup=0.055, bend=-0.03),
    eye=dict(iris=0.053, pupil=0.42, roll=-15),
    lid=dict(top=0.16, tilt=0.27, curve=-0.34, low=-0.44, lowtilt=0.15, lowcurve=0.36), lid2=dict(top=0.16, tilt=0.27, curve=-0.34, low=-0.44, lowtilt=0.15, lowcurve=0.36),
    nose=((0, -0.044, -0.514), (0.034, 0.024, 0.022)),
    mouth=dict(cleft=(-0.068, -0.108),
               line=[(-0.120, -0.048, -0.200), (-0.104, -0.080, -0.255), (-0.072, -0.112, -0.350), (-0.034, -0.124, -0.440), (0.0, -0.107, -0.472), (0.034, -0.124, -0.440), (0.072, -0.112, -0.350), (0.104, -0.080, -0.255), (0.120, -0.048, -0.200)],
               fang=[((s * 0.041, -0.113, -0.424), (s * 0.045, -0.158, -0.431), 0.0115) for s in (1, -1)] + [((s * 0.063, -0.108, -0.368), (s * 0.067, -0.136, -0.373), 0.0085) for s in (1, -1)]))
TAIL = [(0, 0.92, 0.15, 0.062), (0, 0.835, 0.38, 0.096), (0, 0.79, 0.64, 0.136), (0, 0.80, 0.90, 0.146), (0, 0.87, 1.12, 0.116), (0, 0.96, 1.27, 0.060)]
LEG = ((0.100, 0.88, 0.02), (0.158, 0.53, -0.075), (0.172, 0.27, 0.110), (0.178, 0.115, 0.045))     # hip, knee, hock, ankle
ARM = ((0.238, 1.555, -0.058), (0.325, 1.300, -0.015), (0.325, 0.985, -0.115))     # shoulder, elbow, wrist
JOINTS = [
    ("Hips", "", (0, 0.90, 0)), ("Head", "Hips", (0, 1.76, -0.14)), *ear_joints(HEAD_AT, SIZE, FACE),
    ("Arm0", "Hips", (0.30, 1.58, -0.06)), ("Arm1", "Hips", (-0.30, 1.58, -0.06)),
    ("Leg0", "", (0.17, 0.86, 0.04)), ("Leg1", "", (-0.17, 0.86, 0.04)), *leg_joints(LEG[1], LEG[2]), *fore_joints(ARM[1]),
    ("Tail0", "Hips", (0, 0.92, 0.20)), ("Tail1", "Tail0", (0, 0.82, 0.62)), ("Tail2", "Tail1", (0, 0.78, 1.00)),
]


def body(h):
    sc = Sculpt()
    for q, k in [(blob((0, 0.94, 0.02), (0.152, 0.130, 0.132)), 0.05), (blob((0, 1.11, 0.0), (0.136, 0.150, 0.110)), 0.08), (blob((0, 1.36, -0.045), (0.226, 0.205, 0.170), (-10, 0, 0)), 0.09),
                 (blob((0, 1.62, -0.095), (0.094, 0.155, 0.094), (-14, 0, 0)), 0.06), (blob((0.200, 1.535, -0.058), (0.094, 0.078, 0.084)), 0.06)]:
        sc.add(q, k=k)
        if abs(q.lo[0] + q.hi[0]) > 1e-6:
            sc.add(q.mirror(), k=k)
    legs = [hind_shape((0.100 * s, 0.88, 0.02), (0.158 * s, 0.53, -0.075), (0.172 * s, 0.27, 0.110), (0.178 * s, 0.115, 0.045), (0.14 * s, -1), (0.112, 0.076, 0.053), 1.28, 0.37) for s in (1, -1)]
    sc.add(shape_of([a for a, _ in legs]), k=0.05)
    add_locks(sc, [((0.0, 1.70, -0.17), (0.0, 1.505, -0.290), 0.060, (0, 0, -0.03)), ((0.062, 1.70, -0.16), (0.100, 1.525, -0.275), 0.056, (0.015, 0, -0.02)), ((0.10, 1.68, -0.12), (0.205, 1.54, -0.195), 0.054, (0.02, 0.01, -0.01)),
                   ((0.10, 1.68, -0.04), (0.250, 1.60, 0.045), 0.052, (0.01, 0.01, 0)), ((0.065, 1.67, 0.0), (0.125, 1.50, 0.140), 0.056, (0, 0, 0.02)),
                   ((0.115, 0.95, 0.06), (0.190, 0.82, 0.130), 0.048, (0.01, 0, 0))])
    blades = []
    for i in range(5):       # the spine: black blades of fur swept back
        y, s = 1.56 - 0.125 * i, 1.0 - 0.11 * i
        z = hit(sc, (0, y, 0.6), (0, y, 0))[2]
        blades.append(lock((0, y - 0.01, z - 0.035), (0, y + 0.035 * s, z + 0.185 * s), 0.050 * s, (0, 0.022, 0), n=9))
        sc.add(blades[-1], k=0.012)
    r = 0.046
    c = hit(sc, (0, 1.345, -0.8), (0, 1.345, 0)) + (0, 0, 0.016)
    sc.carve(blob(c, (r * 1.12, r * 1.25, r)), k=0.012)
    f = Part("body", sc, 0.0062, 7600, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    f.mark(union([blob(q, w, (0, 0, z)) for q, w, z in chest_flame(1.325, c[2], 1.5)], 0.012), soot, tuft=0.009)
    f.mark(drag(sc, [(0, 1.62), (0, 0.98)], 0.044, 0.010), soot, tuft=0.016)
    for a, b in (((0.03, 1.45), (0.150, 1.37)), ((0.03, 1.31), (0.105, 1.235)), ((0.025, 1.17), (0.080, 1.10))):
        both(f, drag(sc, [a, b], 0.022, 0.003), soot, 0.014)
    f.mark(lambda p: np.min([q(p) for q in blades], axis=0) - 0.004, soot)
    f.mark(lambda p: p[:, 1] - 0.36, soot, tuft=0.04)
    f.mark(lambda p: np.min([q(p) for q in legs[0][1] + legs[1][1]], axis=0) - 0.0035, soot)
    f.mark(lambda p: p[:, 1] - 0.016, col("3a2f38"))

    def weights(p):
        lg = smooth(0.95, 0.76, p[:, 1])
        right = smooth(-0.025, 0.025, p[:, 0])
        hd = smooth(1.58, 1.76, p[:, 1]) * 0.75 * smooth(0.22, 0.14, np.abs(p[:, 0]))
        w = {"Leg0": lg * right, "Leg1": lg * (1 - right), "Head": hd * (1 - lg), "Hips": (1 - lg) * (1 - hd)}
        return leg_weights(w, p, *LEG, 0.07, 0.045)
    f.group, f.weights = "Hips__body", weights
    h.add(f)
    core_on(h, c, r)
    for i, s in enumerate((1, -1)):
        foot_claws(h, i, (0.178 * s, 0.115, 0.045), (0.14 * s, -1), 1.28)


def pyrefang():
    h = Hero()
    f = head_on(h, HEAD_AT, SIZE, FACE)
    singed(f, [(0.385, -0.050, 0.175), (0.340, -0.165, 0.140), (0.330, 0.060, 0.235), (0.245, -0.285, 0.080)], 0.080, ember=True)
    if os.environ.get("FACE"):
        return h
    body(h)
    blaze(h, "mane", "Hips", [[(0, 1.70, 0.0, 0.050), (0, 1.80, 0.085, 0.066), (0.01, 1.90, 0.20, 0.044), (-0.01, 1.99, 0.30, 0.016), (0.0, 2.03, 0.36, 0.002)]] +
          [[(0.045 * s, 1.67, 0.0, 0.040), (0.090 * s, 1.75, 0.085, 0.046), (0.130 * s, 1.82, 0.185, 0.026), (0.155 * s, 1.87, 0.255, 0.003)] for s in (1, -1)], 460)
    for i, a in enumerate(arms_on(h, JOINTS, *map(np.array, ARM), 0.10, 0.060,
                                  r=(0.070, 0.054, 0.046), size=1.42, cuff=0.082, cufflen=0.17, tris=1950)):
        s = 1 - 2 * i
        blade = [lock((0.335 * s, 1.17, -0.03), (0.375 * s, 1.20, 0.150), 0.034, (0, 0.012, 0), n=9), lock((0.335 * s, 1.08, -0.05), (0.365 * s, 1.09, 0.105), 0.028, (0, 0.010, 0), n=9)]
        for q in blade:       # blades of black fur off the forearm
            a.sc.add(q, k=0.012)
        fist_claws(h, a, i, 1.42)
        a.mark(lambda p, blade=blade: np.min([q(p) for q in blade], axis=0) - 0.0035, soot)
    tail_on(h, TAIL, [
        [(0, 0.945, 1.245, 0.056), (0.01, 1.045, 1.345, 0.104), (-0.02, 1.18, 1.430, 0.076), (0.02, 1.33, 1.485, 0.030), (0.07, 1.42, 1.510, 0.002)],
        [(0.045, 0.98, 1.28, 0.050), (0.120, 1.07, 1.37, 0.044), (0.145, 1.20, 1.43, 0.004)], [(-0.045, 0.98, 1.28, 0.050), (-0.110, 1.08, 1.36, 0.042), (-0.120, 1.19, 1.42, 0.004)],
        [(0, 0.97, 1.32, 0.045), (0, 1.03, 1.46, 0.040), (0.01, 1.12, 1.56, 0.004)]], [0.03, 0.39, 0.68], band=(0.72, 0.06), tris=3700, flametris=1100)
    return h


if __name__ == "__main__":
    write("pyrefang", pyrefang, JOINTS)
