"""Three looks for Cindrel's redesign (step 581), for the owner to choose from. Posed statues: nothing in the game uses them.

    blender --background --factory-startup --python tools/blender/cindrel_looks.py -- <out_dir> <hero|dagger|twin|flare|fang|soft|rascal> [texture size]

The owner likes the theme and the colours but finds the face off-putting. What stays: white coat, black ears, gauntlets
and boots, ember core, flame tail. What changes: open eyes without the black scowl, a short wide muzzle, a friendlier
mouth, a flame mark on the forehead, a bigger head on a shorter, chunkier body. FACE=1 builds the head alone.
Not "derpy" (step 483): the iris fills the opening, both eyes look the same way, and the muzzle keeps some weight.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cindrel_takes as T  # noqa: E402
from hero_kit import Hero, col, lock, ramp  # noqa: E402
from kit import blob, limb  # noqa: E402

MIDDLE = (0, 0.02, 0)
HERO_SIZE = 1.10


def flame_mark(f, rows, black=False, pair=True):
    """A flame painted on the forehead: strokes (from, to, width) that hug the skull; +x ones are mirrored."""
    shapes = []
    for a, b, r in rows:
        q = T.stroke(f.sc, a, b, r, 0.002, MIDDLE)
        shapes.append(q)
        if pair and (a[0] or b[0]):
            shapes.append(q.mirror())
    whole = T.union(shapes, 0.012)
    if black:
        f.mark(whole, T.soot, tuft=0.006, fine=True)
        return
    lo, hi = min(a[1] for a, _, _ in rows), max(b[1] for _, b, _ in rows)

    def fire(p, n):
        return ramp(np.clip((p[:, 1] - lo) / (hi - lo), 0, 1), [(0.0, col("f58a1c")), (0.45, col("ea6212")), (1.0, col("c93c0a"))])
    f.mark(whole, fire, tuft=0.004, fine=True)


def bib(f, shapes):
    """The cream lower face."""
    f.marks.insert(0, (T.union(shapes, 0.04), col("f3e9da"), 0.02, 0.012, 0.9, True))


def wear(h, P, size):
    """The head, `size` times as big. Also sets this fox's white, warmer than the first one, which read grey: here and not on
    import, because the grown forms' builders import these files and keep their own."""
    T.WHITE, T.LILAC = col("e6dccf"), col("c3b8bf")
    n = len(h.parts)
    T.head(h, P)
    for q in h.parts[n:]:
        q.scale = size
    f = h.parts[n]
    hair = [lock(*c, n=16) for c in P["crown"]]
    f.mark(lambda p: np.min([q(p) for q in hair], axis=0) - 0.014, T.coat)      # the ears' black must not speck the hair
    return f


BASE = dict(tris=11600, eyetris=460, whitefluff=True, cell=0.0044, fine=16, lidthick=0.0095, nostrils=True, texel=1.9,
            fluffs=((-0.46, 0.21, 0.026), (-0.18, 0.36, 0.034), (0.12, 0.31, 0.034), (0.42, 0.18, 0.026)), fluff=1.12, fluffk=0.013, fan=0.0,
            nape=[((0.0, 0.22, 0.12), (0.0, 0.05, 0.25), 0.045, 0.004), ((0.08, 0.20, 0.14), (0.08, 0.08, 0.23), 0.026, 0.003)])


def flames(x, y, z, k=1.0):
    """The tail's flame, its foot at (x, y, z)."""
    at = lambda a, b, c, r: (x + a * k, y + b * k, z + c * k, r * k)      # noqa: E731
    return [[at(0, 0, 0, 0.05), at(0.02, 0.11, -0.025, 0.078), at(-0.015, 0.23, -0.035, 0.055), at(0.025, 0.36, -0.065, 0.02), at(0.085, 0.42, -0.085, 0.002)],
            [at(0.035, 0.05, 0, 0.045), at(0.10, 0.13, -0.025, 0.036), at(0.115, 0.23, -0.045, 0.004)],
            [at(-0.035, 0.05, 0, 0.045), at(-0.08, 0.13, -0.01, 0.034), at(-0.08, 0.22, -0.015, 0.004)],
            [at(0, 0.05, 0.045, 0.04), at(0, 0.15, 0.075, 0.03), at(0.01, 0.23, 0.075, 0.004)]]


def body(h, girth=1.0, ruff=1.0):
    """The short, sturdy trunk all three share: hips, belly, a chest as wide as the hips, one ruff."""
    g = girth
    c = lambda x, y, z, a, b, bend: ((x, y, z), (a * ruff, 0.80 - (0.80 - b) * ruff, z + (bend[2] * 4 + z * 0.9) * ruff), 0.052, bend)   # noqa: E731
    T.torso(h, [(blob((0, 0.42, 0.01), (0.182 * g, 0.150, 0.155 * g)), 0.05), (blob((0, 0.57, 0.0), (0.168 * g, 0.150, 0.145 * g)), 0.08),
                (blob((0, 0.72, 0.0), (0.128, 0.11, 0.108)), 0.06), (blob((0.125, 0.685, 0.0), (0.075, 0.066, 0.07)), 0.05)],
            ruff=[c(0.0, 0.80, -0.09, 0.0, 0.655, (0, 0, -0.012)), c(0.065, 0.80, -0.08, 0.098, 0.675, (0.01, 0, -0.012)), c(0.112, 0.80, -0.045, 0.185, 0.70, (0.015, 0, -0.008)),
                  c(0.125, 0.80, 0.025, 0.215, 0.715, (0.01, 0, 0.0)), c(0.065, 0.81, 0.07, 0.11, 0.695, (0, 0, 0.012)), c(0.0, 0.81, 0.08, 0.0, 0.665, (0, 0, 0.012))],
            core=((0, 0.535, -0.146 * g), 0.040),
            flame=[((0, 0.520, -0.146), (0.072, 0.070, 0.1), 0), ((0.034, 0.595, -0.146), (0.021, 0.055, 0.1), -16), ((-0.034, 0.595, -0.146), (0.021, 0.055, 0.1), 16),
                   ((0, 0.615, -0.146), (0.021, 0.07, 0.1), 0)],
            back=[((0, 0.67, 0.13), (0, 0.45, 0.16), 0.032, 0.006)])


def legs(h, boot=1.3, spread=0.0):
    T.leg(h, "leg0", (0.095, 0.38, 0.0), (0.130 + spread, 0.255, -0.03), (0.140 + spread, 0.13, 0.0), (0.30, -1), r=(0.102, 0.088, 0.075), boot=boot, cuff_y=0.205)
    T.leg(h, "leg1", (-0.095, 0.38, 0.0), (-0.130 - spread, 0.255, -0.01), (-0.140 - spread, 0.13, 0.03), (-0.30, -1), r=(0.102, 0.088, 0.075), boot=boot, cuff_y=0.205)


# The black over Hero's eyes (the owner: "a bit spikier"): margins round the eye, and spikes (from, to, width, tip). They all sweep up
# and out: a spike towards the nose brings the scowl back.
EYES = {
    "hero": dict(margin=(0.003, 0.006, 0.010), tuft=0.008, under=0.001, wings=[((0.160, 0.052, -0.19), (0.246, 0.098, -0.06), 0.036, 0.009)]),
    "dagger": dict(margin=(0.003, 0.001, 0.008), tuft=0.004, under=0.001, wings=[((0.150, 0.066, -0.20), (0.285, 0.178, -0.02), 0.036, 0.001)]),
    "twin": dict(margin=(0.003, 0.002, 0.009), tuft=0.004, under=0.001,
                 wings=[((0.160, 0.044, -0.19), (0.290, 0.082, -0.02), 0.036, 0.001), ((0.135, 0.080, -0.20), (0.264, 0.186, -0.06), 0.038, 0.001)]),
    "flare": dict(margin=(0.003, 0.002, 0.009), tuft=0.004, under=0.001,
                  wings=[((0.165, 0.036, -0.19), (0.284, 0.052, -0.02), 0.028, 0.001), ((0.145, 0.072, -0.20), (0.286, 0.132, -0.03), 0.036, 0.001),
                         ((0.105, 0.092, -0.21), (0.226, 0.190, -0.10), 0.034, 0.001)]),
    "fang": dict(margin=(0.003, 0.002, 0.009), tuft=0.004, under=0.001,
                 wings=[((0.156, 0.064, -0.19), (0.282, 0.150, -0.02), 0.035, 0.001), ((0.190, 0.010, -0.17), (0.232, -0.070, -0.11), 0.017, 0.001)]),
}


def hero_face(marks, at=(0.0, 1.075, -0.03), rot=(-4, -6, -5)):
    """Every measure of Hero's head; cindrel_hero.py wears it with "fang" (the owner's pick)."""
    return dict(BASE,
        at=at, rot=rot,
        skull=[(blob((0, 0.035, 0.0), (0.278, 0.238, 0.245)), 0.05), (blob((0.125, -0.070, -0.060), (0.130, 0.105, 0.135)), 0.07),
               (limb((0, -0.060, -0.170), (0, -0.076, -0.250), 0.112, 0.078), 0.06), (blob((0.052, -0.090, -0.250), (0.062, 0.044, 0.062)), 0.030),
               (limb((0, -0.138, -0.13), (0, -0.146, -0.225), 0.085, 0.052), 0.025)],
        tufts=[((0.18, -0.055, -0.02), (0.395, -0.085, 0.045), 0.070, (0, -0.026, 0)), ((0.15, -0.115, -0.03), (0.310, -0.215, 0.01), 0.060, (0.015, -0.014, 0))],
        crown=[((0.0, 0.225, -0.02), (0.125, 0.42, -0.115), 0.054, (-0.035, 0.03, -0.01)), ((-0.03, 0.225, -0.03), (-0.010, 0.41, -0.16), 0.045, (-0.035, 0.02, 0)),
               ((0.04, 0.220, 0.0), (0.165, 0.340, -0.04), 0.040, (-0.02, 0.03, 0))],
        ear=dict(base=(0.165, 0.190, 0.02), tip=(0.350, 0.545, 0.06), face=(0.25, 0.0, -1), w=0.128, cup=0.055, bend=-0.02),
        eye=dict(pos=(0.121, 0.022, -0.196), r=(0.082, 0.100, 0.054), look=(0.36, 0.03, -1), iris=0.074, gaze=(0.0, -0.004), cross=-0.016, pupil=0.63, roll=-7, brushed=True),
        lid=dict(top=0.70, tilt=0.0, curve=-0.36, low=-0.74, lowtilt=0.05, lowcurve=0.36),
        mask=dict(swept=True, **EYES[marks]),
        blush=((0.188, -0.072, -0.180), 0.042), blushed=0.35,
        nose=((0, -0.038, -0.328), (0.038, 0.024, 0.021)),
        mouth=dict(n=46, width=0.0050, cleft=(-0.062, -0.090), line=[(-0.146, -0.066), (-0.112, -0.098), (-0.058, -0.112), (0.0, -0.094), (0.058, -0.112), (0.112, -0.098), (0.146, -0.066)],
                   open=[(blob((0, -0.124, -0.275), (0.074, 0.024, 0.055)), 0.010)], tongue=blob((0, -0.142, -0.262), (0.050, 0.018, 0.06)),
                   fang=[((0.054, -0.106, -0.292), (0.053, -0.130, -0.294), 0.0100), ((-0.054, -0.106, -0.292), (-0.053, -0.130, -0.294), 0.0100)]))


def hero_paint(f):
    """The forehead flame and the cream lower face."""
    flame_mark(f, [((-0.004, 0.118, -0.22), (0.014, 0.222, -0.16), 0.030), ((-0.014, 0.116, -0.22), (-0.034, 0.176, -0.18), 0.017)], pair=False)
    bib(f, [blob((0, -0.11, -0.25), (0.13, 0.075, 0.15)), blob((0.13, -0.12, -0.12), (0.11, 0.07, 0.11)), blob((-0.13, -0.12, -0.12), (0.11, 0.07, 0.11))])


def hero(marks="hero"):
    """A - the recommended look: bright, ready, a friend who is good in a fight."""
    h = Hero()
    f = wear(h, hero_face(marks), HERO_SIZE)
    hero_paint(f)
    if os.environ.get("FACE"):
        return h
    body(h)
    T.arm(h, "arm1", (-0.165, 0.695, 0.0), (-0.300, 0.610, 0.0), (-0.365, 0.750, -0.115), (-0.10, 1, -0.15), (0.55, 0, -1), r=(0.066, 0.060, 0.056), size=1.55, cuff=0.092, tris=2300)
    T.arm(h, "arm0", (0.165, 0.695, 0.0), (0.300, 0.575, 0.045), (0.300, 0.500, -0.100), (-0.15, 0.25, -1), (-1, 0.0, 0), r=(0.066, 0.060, 0.056), size=1.55, cuff=0.092, tris=2300)
    legs(h, spread=0.025)
    T.tail(h, [(0, 0.40, 0.11, 0.062), (0.05, 0.34, 0.27, 0.10), (0.18, 0.41, 0.43, 0.15), (0.29, 0.61, 0.47, 0.172), (0.33, 0.83, 0.42, 0.145), (0.34, 0.99, 0.37, 0.075)],
           [], flames(0.335, 0.96, 0.375, 1.05), band=(0.78, 0.045), neat=True)
    return h


def soft():
    """B - the gentle one: rounder all over, low wide ears, a small closed smile and no fangs."""
    h = Hero()
    f = wear(h, dict(BASE,
        at=(0.0, 1.045, -0.03), rot=(-3, -7, 7),
        skull=[(blob((0, 0.030, 0.0), (0.300, 0.246, 0.255)), 0.05), (blob((0.145, -0.085, -0.060), (0.150, 0.118, 0.145)), 0.08),
               (limb((0, -0.080, -0.180), (0, -0.092, -0.236), 0.100, 0.070), 0.06), (blob((0.044, -0.104, -0.246), (0.054, 0.038, 0.052)), 0.028),
               (blob((0, -0.145, -0.170), (0.085, 0.050, 0.085)), 0.04)],
        tufts=[((0.21, -0.085, -0.02), (0.400, -0.145, 0.03), 0.074, (0.005, -0.015, 0)), ((0.17, -0.145, -0.04), (0.290, -0.240, -0.02), 0.064, (0.015, -0.005, 0))],
        crown=[((0.0, 0.230, -0.03), (-0.045, 0.42, -0.18), 0.055, (0.035, 0.02, 0.0)), ((0.055, 0.225, -0.02), (0.165, 0.350, -0.10), 0.044, (-0.02, 0.03, 0)),
               ((-0.055, 0.225, -0.01), (-0.180, 0.325, -0.05), 0.042, (0.015, 0.03, 0))],
        ear=dict(base=(0.200, 0.175, 0.03), tip=(0.540, 0.410, 0.07), face=(0.12, -0.08, -1), w=0.145, cup=0.06, bend=-0.04),
        eye=dict(pos=(0.130, 0.000, -0.206), r=(0.080, 0.096, 0.050), look=(0.38, 0.03, -1), iris=0.075, gaze=(0.0, -0.002), cross=-0.016, pupil=0.69, brushed=True),
        lid=dict(top=0.78, tilt=-0.08, curve=-0.34, low=-0.80, lowtilt=0.0, lowcurve=0.34),
        mask=dict(swept=True, margin=(0.002, 0.004, 0.007), tuft=0.007, under=0.001, wings=[((0.175, 0.020, -0.19), (0.250, 0.030, -0.07), 0.026, 0.003)]),
        brows=[((0.112, 0.140, -0.232), (0.138, 0.144, -0.220), 0.0135, 0.0145)], browcol=T.EMBER,
        blush=((0.205, -0.092, -0.180), 0.050), blushed=0.45,
        nose=((0, -0.058, -0.302), (0.033, 0.021, 0.018)),
        mouth=dict(n=46, width=0.0048, cleft=(-0.076, -0.100), line=[(-0.104, -0.092), (-0.074, -0.118), (-0.032, -0.120), (0.0, -0.102), (0.032, -0.120), (0.074, -0.118), (0.104, -0.092)])), 1.12)
    flame_mark(f, [((0.0, 0.130, -0.22), (0.008, 0.205, -0.17), 0.025)], pair=False)
    bib(f, [blob((0, -0.12, -0.24), (0.13, 0.075, 0.13)), blob((0.15, -0.14, -0.12), (0.12, 0.07, 0.11)), blob((-0.15, -0.14, -0.12), (0.12, 0.07, 0.11))])
    if os.environ.get("FACE"):
        return h
    body(h, 1.06, 1.12)
    T.arm(h, "arm0", (0.165, 0.685, -0.01), (0.285, 0.580, 0.0), (0.335, 0.480, -0.085), (0.35, -0.6, -0.5), (-0.6, -0.5, 0.1), r=(0.068, 0.062, 0.058), size=1.40, cuff=0.092, fist=False, tris=2300)
    T.arm(h, "arm1", (-0.165, 0.685, -0.01), (-0.285, 0.600, -0.03), (-0.365, 0.720, -0.140), (-0.25, 1, -0.2), (0.1, 0.1, -1), r=(0.068, 0.062, 0.058), size=1.40, cuff=0.092, fist=False, tris=2300)
    legs(h, 1.28)
    T.tail(h, [(0, 0.39, 0.11, 0.068), (0.06, 0.31, 0.27, 0.115), (0.21, 0.37, 0.42, 0.175), (0.35, 0.58, 0.44, 0.198), (0.40, 0.82, 0.37, 0.165), (0.39, 0.99, 0.30, 0.082)],
           [], flames(0.39, 0.955, 0.305, 1.0), band=(0.80, 0.045), neat=True, tris=4600)
    return h


def rascal():
    """C - the mischievous one: a lopsided grin, one brow up, a black flame on the forehead. Sly, but the eyes stay open."""
    h = Hero()
    f = wear(h, dict(BASE,
        at=(0.0, 1.085, -0.03), rot=(-3, 6, 7),
        skull=[(blob((0, 0.036, 0.0), (0.272, 0.232, 0.242)), 0.05), (blob((0.122, -0.066, -0.060), (0.122, 0.100, 0.132)), 0.07),
               (limb((0, -0.056, -0.165), (0, -0.072, -0.262), 0.110, 0.072), 0.06), (blob((0.048, -0.088, -0.262), (0.058, 0.042, 0.060)), 0.030),
               (limb((0, -0.136, -0.13), (0, -0.142, -0.238), 0.080, 0.048), 0.025)],
        tufts=[((0.17, -0.045, -0.02), (0.405, -0.060, 0.055), 0.064, (0, -0.030, 0)), ((0.15, -0.100, -0.03), (0.330, -0.185, 0.02), 0.056, (0.015, -0.018, 0))],
        crown=[((-0.02, 0.220, -0.02), (-0.165, 0.41, -0.10), 0.054, (0.035, 0.035, -0.01)), ((0.02, 0.220, -0.03), (-0.050, 0.43, -0.13), 0.047, (0.035, 0.02, 0)),
               ((0.045, 0.215, 0.0), (0.070, 0.365, -0.07), 0.040, (0.02, 0.03, 0))],
        ear=dict(base=(0.160, 0.190, 0.02), tip=(0.350, 0.555, 0.06), face=(0.25, 0.0, -1), w=0.124, cup=0.055, bend=-0.02),
        ear2=dict(base=(0.165, 0.185, 0.02), tip=(0.440, 0.460, 0.07), face=(0.20, -0.05, -1), w=0.124, cup=0.055, bend=-0.04),
        eye=dict(pos=(0.119, 0.020, -0.196), r=(0.082, 0.096, 0.054), look=(0.36, 0.03, -1), iris=0.072, gaze=(0.0, -0.004), cross=-0.016, pupil=0.60, roll=-9, brushed=True),
        lid=dict(top=0.72, tilt=0.02, curve=-0.38, low=-0.62, lowtilt=0.10, lowcurve=0.38), lid2=dict(top=0.56, tilt=0.04, curve=-0.34, low=-0.62, lowtilt=0.10, lowcurve=0.38),
        mask=dict(swept=True, margin=(0.004, 0.008, 0.012), tuft=0.010, under=0.002,
                  wings=[((0.160, 0.058, -0.19), (0.272, 0.150, -0.01), 0.044, 0.002)]),
        blush=((0.182, -0.070, -0.180), 0.036), blushed=0.25,
        nose=((0, -0.034, -0.332), (0.038, 0.024, 0.021)),
        mouth=dict(n=46, width=0.0052, cleft=(-0.060, -0.090), line=[(-0.098, -0.094), (-0.054, -0.110), (0.0, -0.093), (0.054, -0.108), (0.110, -0.088), (0.156, -0.040)],
                   fang=[((0.060, -0.104, -0.300), (0.061, -0.132, -0.304), 0.0110)])), 1.08)
    flame_mark(f, [((0.004, 0.108, -0.22), (-0.016, 0.230, -0.15), 0.030), ((0.016, 0.106, -0.22), (0.046, 0.186, -0.17), 0.019), ((-0.012, 0.106, -0.22), (-0.040, 0.160, -0.18), 0.014)], black=True, pair=False)
    bib(f, [blob((0, -0.11, -0.25), (0.12, 0.070, 0.15)), blob((0.12, -0.115, -0.12), (0.10, 0.065, 0.11)), blob((-0.12, -0.115, -0.12), (0.10, 0.065, 0.11))])
    if os.environ.get("FACE"):
        return h
    body(h, 0.95)
    T.arm(h, "arm0", (0.162, 0.695, 0.0), (0.320, 0.600, 0.045), (0.255, 0.475, -0.055), (-0.55, -0.45, -0.25), (-0.6, 0.1, 0.6), r=(0.063, 0.057, 0.053), size=1.45, cuff=0.088, tris=2300)
    T.arm(h, "arm1", (-0.162, 0.695, 0.0), (-0.290, 0.580, -0.02), (-0.345, 0.640, -0.150), (-0.30, 0.8, -0.6), (0.2, 0.5, -0.7), r=(0.063, 0.057, 0.053), size=1.40, cuff=0.088, fist=False, tris=2300)
    legs(h, 1.26, 0.015)
    T.tail(h, [(0, 0.40, 0.11, 0.058), (-0.05, 0.34, 0.27, 0.09), (-0.19, 0.42, 0.42, 0.14), (-0.31, 0.63, 0.45, 0.162), (-0.35, 0.86, 0.39, 0.138), (-0.35, 1.03, 0.34, 0.072)],
           [], flames(-0.35, 1.0, 0.345, 1.05), band=(0.78, 0.045), neat=True)
    return h


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    look = hero(args[1]) if args[1] in EYES else globals()[args[1]]()
    look.build(os.path.join(args[0], args[1]), int(args[2]) if len(args) > 2 else 2048, ground=not os.environ.get("FACE"))
