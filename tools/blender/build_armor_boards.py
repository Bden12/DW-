"""The six Armor Boards (docs/art/armor.md, "Carapace"): art/armor/<family>.glb, a silhouette at every grade.

    python build_armor_boards.py [id ...]          # with Blender's Python module (pip install bpy)

A board is one clean spine of smooth lames fitted to each form's back, with the family's own shape standing off it
(`back__<form>`): swept chevron, ring, broad slab, canisters, anvil and rams, long rail. The tail hides the middle,
so each identity is in the wings and the outline. Boards grow out and back, never up.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import armor_kit as kit  # noqa: E402 (bpy first, inside)
from armor_kit import Vector, both, cr  # noqa: E402
from mathutils import Matrix  # noqa: E402
from build_armor_cores import sweep  # noqa: E402

BUDGET = 6000
HALF = [0.23, 0.26, 0.29, 0.33, 0.36, 0.40, 0.46]    # half-width, Alpha to Omega, at k = 1
STAGES = [(0, 1), (2, 3), (4, 6)]
SIZE = {"cindrel": 1.3, "pyrefang": 1.4, "magmaul": 1.85, "flarelock": 1.3, "ashveil": 1.25}
TILT = math.radians(-36)                             # the face leans up to the game camera
OMEGA = 6


def spine(w):
    """The lames down the back, fitted to the form: one, a second from Gamma, a third from Epsilon."""
    b = w.body
    S, H = b.S, b.H
    top = S - 0.085
    for i, grade in enumerate((0, 2, 4)):
        h = H * 0.095
        y = top - i * H * 0.068
        a = 52 - i * 9
        t = both([(0, y), (a * 0.5, y - h * 0.12), (a, y - h * 0.55)])
        o = both([(0, y - h), (a * 0.5, y - h * 0.82), (a + 3, y - h * 0.6)])
        off = 0.052 - i * 0.006
        with w.tier(grade):
            w.shell(t, o, off=off, bulge=0.026, pipe="dark" if i == 0 else "edge", pr=0.0085, nu=13)
            w.shell_line(t, o, 0.5, off=off, bulge=0.026, u0=0.36, u1=0.64, r=0.008)


def frame(w):
    """Where the family's shape stands: origin on the back, k the form's size."""
    b = w.body
    y = b.H * 0.66
    k = SIZE[b.form]
    return Matrix.Translation((0, y, b.back_z(y) + 0.085 * k)) @ Matrix.Rotation(TILT, 4, "X") @ Matrix.Scale(k, 4)


class Flat:
    """The family's shape, modelled flat (x out, y up, z toward the camera) and stood on the back. Outlines are closed
    splines of (x, y); a third value of 1 keeps that corner sharp."""

    def __init__(self, w):
        self.w = w
        self.m = frame(w)
        self.o = w.origin

    def at(self, p, z=0.0):
        return self.m @ Vector((p[0], p[1], z if len(p) < 3 else p[2]))

    def put(self, fn):
        """Runs `fn` building in the flat frame, then moves what it made onto the back."""
        before = set(self.w.bm.verts)
        fn()
        new = [v for v in self.w.bm.verts if v not in before]
        for v in new:
            v.co = self.m @ v.co - self.o

    @staticmethod
    def smooth(ctrl, per=4):
        n = len(ctrl)
        out = []
        for i in range(n):
            p0, p1, p2, p3 = ctrl[i - 1], ctrl[i], ctrl[(i + 1) % n], ctrl[(i + 2) % n]
            a = p1 if (len(p1) > 2 and p1[2]) else p0
            d = p2 if (len(p2) > 2 and p2[2]) else p3
            straight = (len(p1) > 2 and p1[2]) and (len(p2) > 2 and p2[2])
            for s in range(1 if straight else per):
                t = s / (1 if straight else per)
                out.append(tuple(0.5 * (2 * p1[j] + (p2[j] - a[j]) * t + (2 * a[j] - 5 * p1[j] + 4 * p2[j] - d[j]) * t * t
                                        + (3 * p1[j] - a[j] - 3 * p2[j] + d[j]) * t ** 3) for j in (0, 1)))
        return out

    def plate(self, ctrl, z=0.0, t=0.017, slot="metal", edge="edge", mirror=True, k=0.014, yaw=13):
        """A bevelled slab; mirrored into a pair, each half folded back a little so the two make a shallow V."""
        pts = self.smooth(ctrl)
        for s in ((1, -1) if mirror else (1,)):
            def go(s=s):
                before = set(self.w.bm.verts)
                self.w.plate([(x * s, y) for x, y in pts], t, "xy", at=(0, 0, z), slot=slot, edge=edge, k=k)
                if mirror:
                    for v in [v for v in self.w.bm.verts if v not in before]:
                        v.co.z -= abs(v.co.x) * math.tan(math.radians(yaw))
            self.put(go)

    def arc(self, ro, ri, a0, a1, z=0.0, t=0.017, edge="edge", sy=0.84, yaw=8, n=11):
        """A pair of ring segments: angles from straight up (0) round to straight down (180), mirrored."""
        fold = math.tan(math.radians(yaw))
        for s in (1, -1):
            def ring(zz):
                return [[Vector((s * math.sin(a) * r, math.cos(a) * r * sy, zz - abs(math.sin(a) * r) * fold))
                         for a in (math.radians(a0 + (a1 - a0) * i / (n - 1)) for i in range(n))] for r in (ri, ro)]

            def go():
                keep, self.w.origin = self.w.origin, Vector((0, 0, 0))
                self.w.solid(ring(z + t), ring(z - t), "metal", pipe=edge, pr=0.01)
                self.w.origin = keep
            self.put(go)

    def line(self, pts, z=0.024, r=0.0075, slot="glow", mirror=True, taper=True, closed=False, yaw=13):
        path = cr([(p[0], p[1]) for p in pts], max(8, len(pts) * 3))
        for s in ((1, -1) if mirror else (1,)):
            def go(s=s):
                fold = math.tan(math.radians(yaw)) if mirror else 0.0
                p3 = [Vector((x * s, y, z - abs(x) * fold)) for x, y in path]
                n = len(p3)
                self.w.tube(p3, [r * (math.sin(math.pi * (0.1 + 0.8 * i / (n - 1))) ** 0.7 if taper else 1.0) for i in range(n)],
                            slot, segs=4, closed=closed, cap=False)
            self.put(go)

    def pod(self, p0, p1, r, mirror=True, cap="glow", band="dark"):
        """A smooth canister from p0 to p1 (x, y, z), rounded at both ends."""
        for s in ((1, -1) if mirror else (1,)):
            def go(s=s):
                a = Vector((p0[0] * s, p0[1], p0[2]))
                d = Vector((p1[0] * s, p1[1], p1[2])) - a
                L = d.length
                self.w.lathe([(0.0, 0.0), (L * 0.06, r * 0.7), (L * 0.2, r), (L * 0.78, r * 0.94), (L * 0.93, r * 0.72),
                              (L * 0.96, r * 0.5)], "metal", segs=10, at=tuple(a), d=tuple(d))
                self.w.lathe([(L * 0.94, r * 0.52), (L, r * 0.36), (L * 1.02, 0.0)], cap, segs=10, at=tuple(a), d=tuple(d))
                for f in (0.24, 0.72):
                    self.w.lathe([(L * f, r * 1.02), (L * f + r * 0.12, r * 1.14), (L * f + r * 0.3, r * 1.0)],
                                 band if f < 0.5 else "edge", segs=10, at=tuple(a), d=tuple(d))
            self.put(go)

    def rod(self, pts, radii, slot="metal", segs=6, mirror=True, closed=False):
        for s in ((1, -1) if mirror else (1,)):
            self.put(lambda s=s: self.w.tube([Vector((p[0] * s, p[1], p[2])) for p in pts], radii, slot, segs=segs,
                                             closed=closed, cap=not closed))


def board(shape):
    """A family's builder: the fitted spine and its shape, for every form."""
    def built(a):
        for form in kit.FORMS:
            w = a.part("back", form)
            spine(w)
            shape(w, Flat(w))
    built.__name__ = shape.__name__
    return built


# --- Scout Board: swept chevron wings ----------------------------------------------------------------

def scout_board(w, f):
    for lo, hi in STAGES:
        x = HALF[hi if hi < 6 else 5]
        with w.shape(lo, hi):
            f.plate([(0.035, 0.125), (x * 0.52, 0.075), (x * 0.86, -0.015), (x, -0.145, 1), (x * 0.66, -0.070),
                     (x * 0.36, -0.030), (0.035, -0.005)])
            f.line([(0.06, 0.063), (x * 0.5, 0.035), (x * 0.8, -0.040), (x * 0.93, -0.105)])
    with w.tier(1):   # the notched tail
        f.plate([(0.05, -0.045, 1), (0.17, -0.07), (0.24, -0.155, 1), (0.13, -0.11), (0.05, -0.10, 1)], z=-0.012)
    with w.tier(2):   # a detached second chevron
        f.plate([(0.03, -0.125), (0.16, -0.155), (0.29, -0.245, 1), (0.14, -0.20), (0.03, -0.18)], z=-0.02)
    with w.shape(3, 4):   # a feather over each wing
        f.plate([(0.07, 0.165), (0.24, 0.135), (0.38, 0.05, 1), (0.22, 0.095), (0.07, 0.115)], z=0.012, edge="dark")
    with w.tier(5):       # the wingtips turned out
        f.plate([(0.09, 0.17), (0.28, 0.155), (0.46, 0.115, 1), (0.31, 0.085), (0.10, 0.12)], z=0.012, edge="dark")
        f.line([(0.13, 0.145), (0.28, 0.125), (0.41, 0.115)], z=0.036)
    with w.tier(6):       # swallow blades
        f.plate([(0.10, 0.20), (0.26, 0.23), (0.47, 0.26, 1), (0.33, 0.185), (0.12, 0.17)], z=0.004)
        f.plate([(0.20, -0.06), (0.34, -0.11), (0.46, -0.24, 1), (0.30, -0.17), (0.18, -0.10)], z=-0.02)
        f.line([(0.16, 0.185), (0.30, 0.205), (0.43, 0.245)], z=0.028)


def wick_mark(a):
    """Wickbearer: a caged wick lamp at the chevron's point."""
    for form in kit.FORMS:
        f = Flat(a.part("mark", form))
        f.put(lambda: f.w.gem((0, 0.195, 0.035), 0.042, 0.055, "glow", segs=6))
        for ang in (0, 2.09, 4.19):
            f.rod([(math.cos(ang) * 0.05, 0.14, 0.035 + math.sin(ang) * 0.05), (math.cos(ang) * 0.055, 0.20, 0.035 + math.sin(ang) * 0.055),
                   (0, 0.275, 0.035)], 0.008, "dark", segs=4, mirror=False)


# --- Sage Board: an open ring ------------------------------------------------------------------------

def sage_board(w, f):
    def glint(r, a0, a1):
        f.line([(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r * 0.84)
                for a in [a0 + (a1 - a0) * i / 4 for i in range(5)]], yaw=8)
    for lo, hi, ro, ri in ((0, 0, 0.225, 0.095), (1, 1, 0.24, 0.145), (2, 4, 0.255, 0.165)):
        with w.shape(lo, hi):
            f.arc(ro, ri, 5, 175)
            glint((ro + ri) / 2, 25, 155)
    with w.tier(2):   # four swept tabs
        for a in (52, 128):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a)) * 0.84
            f.plate([(s * 0.235, c * 0.235 + 0.045), (s * 0.36, c * 0.36 + 0.01, 1), (s * 0.235, c * 0.235 - 0.045)], z=-0.018, yaw=8)
    with w.tier(3):   # an outer arc each side
        f.arc(0.345, 0.295, 55, 125, z=-0.008, edge="dark")
    with w.tier(4):   # two tablets
        f.plate([(0.365, 0.07, 1), (0.40, 0.06), (0.41, -0.06), (0.37, -0.07, 1)], yaw=8)
    with w.shape(5, 6):   # the ring broken into four arcs
        f.arc(0.31, 0.21, 12, 74)
        f.arc(0.31, 0.21, 106, 168)
        glint(0.26, 22, 64)
        glint(0.26, 116, 158)
    with w.tier(6):       # a second ring with points
        f.arc(0.405, 0.36, 30, 150, z=-0.014, edge="dark")
        for a in (45, 90, 135):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a)) * 0.84
            f.plate([(s * 0.39 - c * 0.04, c * 0.39 + s * 0.04), (s * 0.49, c * 0.49, 1), (s * 0.39 + c * 0.04, c * 0.39 - s * 0.04)],
                    z=-0.014, yaw=8)


# --- Bulwark Board: a broad rounded slab -------------------------------------------------------------

def bulwark_board(w, f):
    for lo, hi, x in ((0, 0, 0.23), (1, 1, 0.26), (2, 3, 0.255)):
        with w.shape(lo, hi):
            f.plate([(0.012, 0.115), (x * 0.65, 0.125), (x, 0.065), (x, -0.065), (x * 0.65, -0.135), (0.012, -0.165)], t=0.024)
            f.line([(0.05, 0.065), (x * 0.6, 0.07), (x * 0.82, 0.02), (x * 0.8, -0.055)], z=0.030)
    with w.tier(2):   # side flaps
        f.plate([(0.28, 0.095), (0.335, 0.05), (0.335, -0.05), (0.28, -0.10)], z=-0.012, edge="dark")
    with w.tier(3):   # a keel
        f.plate([(0.012, 0.16, 1), (0.045, 0.06), (0.03, -0.13), (0.012, -0.19, 1)], z=0.028, t=0.014)
    with w.shape(4, 6):   # three lames, turtle-backed
        for i, (y, x) in enumerate(((0.105, 0.38), (-0.005, 0.33), (-0.11, 0.26))):
            f.plate([(0.012, y + 0.045), (x * 0.7, y + 0.05), (x, y - 0.005), (x * 0.8, y - 0.055), (0.012, y - 0.045)],
                    z=0.018 * i - 0.018, t=0.021, edge="dark" if i == 0 else "edge")
            f.line([(0.06, y), (x * 0.6, y + 0.005), (x * 0.86, y - 0.012)], z=0.018 * i + 0.009)
    with w.tier(5):       # corner bastions
        for y, x, s in ((0.14, 0.35, 1), (-0.13, 0.30, -1)):
            f.plate([(x - 0.08, y), (x + 0.075, y + s * 0.06, 1), (x + 0.03, y - s * 0.055), (x - 0.06, y - s * 0.035)], z=-0.03)
    with w.tier(6):       # the great shield's scalloped rim
        f.plate([(0.33, 0.13), (0.47, 0.10, 1), (0.43, 0.05), (0.49, -0.005, 1), (0.42, -0.04), (0.45, -0.095, 1),
                 (0.34, -0.09), (0.38, 0.0)], z=-0.04)


def brow_mark(a):
    """Duskward: a dark crescent brow over the slab's top."""
    for form in kit.FORMS:
        f = Flat(a.part("mark", form))
        f.plate([(0.012, 0.235), (0.09, 0.215), (0.165, 0.15, 1), (0.085, 0.178), (0.012, 0.188)], z=0.035, slot="dark",
                edge="grip")


# --- Catalyst Board: canisters -------------------------------------------------------------------------

def catalyst_board(w, f):
    with w.shape(0, 6):   # the saddle they sit in
        f.plate([(0.012, 0.085), (0.12, 0.08), (0.16, 0.0), (0.12, -0.085), (0.012, -0.10)], z=-0.035)
    with w.shape(0, 0):   # one sideways canister
        f.pod((-0.23, -0.02, 0.015), (0.23, -0.02, 0.015), 0.072, mirror=False)
    with w.shape(1, 3):   # three, in a triangle
        f.pod((0.085, 0.055, 0.01), (0.245, -0.105, 0.0), 0.062)
        f.pod((-0.11, 0.115, 0.03), (0.11, 0.115, 0.03), 0.052, mirror=False)
    with w.tier(2):       # bent pipes looping out
        f.rod([(0.08, 0.09, -0.02), (0.24, 0.12, -0.02), (0.31, 0.03, -0.02), (0.285, -0.07, -0.01), (0.24, -0.11, 0.0)],
              0.017, "edge")
    with w.shape(3, 3):   # the outer pair splayed
        f.pod((0.10, -0.01, 0.0), (0.33, 0.035, -0.04), 0.043)
    with w.shape(4, 6):   # a central sphere, vessels round it
        f.put(lambda: w.ball((0, 0.0, 0.055), 0.105, "metal", segs=14))
        f.rod([(math.cos(2 * math.pi * i / 16) * 0.11, math.sin(2 * math.pi * i / 16) * 0.11, 0.055) for i in range(16)],
              0.012, "dark", segs=4, mirror=False, closed=True)
        f.put(lambda: w.gem((0, 0, 0.155), 0.045, 0.022, "glow", segs=8, d=(0, 0, 1)))
        f.pod((0.14, 0.045, 0.01), (0.33, 0.10, -0.035), 0.056)
        f.pod((0.13, -0.075, 0.01), (0.29, -0.17, -0.03), 0.050)
    with w.tier(5):       # a pipe coiled round the sphere
        f.rod([(math.cos(2 * math.pi * i / 20) * 0.40, math.sin(2 * math.pi * i / 20) * 0.22, -0.06) for i in range(20)],
              0.02, "edge", mirror=False, closed=True)
    with w.tier(6):       # flasks radiating off the ring
        f.pod((0.35, 0.03, -0.055), (0.48, 0.055, -0.08), 0.038)
        f.pod((0.25, 0.185, -0.06), (0.34, 0.285, -0.09), 0.038)
        f.pod((0.25, -0.185, -0.06), (0.34, -0.285, -0.09), 0.038)


# --- Siege Board: anvil and side rams ------------------------------------------------------------------

def siege_board(w, f):
    with w.shape(0, 6):
        f.plate([(0.012, 0.15), (0.20, 0.145, 1), (0.16, 0.08), (0.085, 0.035), (0.085, -0.055), (0.155, -0.11),
                 (0.165, -0.17, 1), (0.012, -0.17, 1)], t=0.026)
        f.line([(0.035, 0.108), (0.09, 0.108), (0.15, 0.115)], z=0.032)
        f.line([(0.035, 0.07), (0.035, -0.02), (0.04, -0.11)], z=0.032)
    for lo, hi, reach, y in ((1, 2, 0.26, 0.0), (3, 6, 0.33, 0.04)):
        with w.shape(lo, hi):   # the rams, out sideways
            f.pod((0.07, y, -0.01), (reach, y, -0.035), 0.043, cap="dark")
    with w.tier(2):   # wide flat heads
        f.plate([(0.30, 0.095), (0.345, 0.085), (0.345, -0.05), (0.30, -0.06)], z=-0.04)
    with w.tier(3):   # a second ram below
        f.pod((0.07, -0.065, -0.01), (0.31, -0.07, -0.035), 0.036, cap="dark")
    with w.tier(4):   # toothed wheels
        teeth = []
        for i in range(16):
            r = 0.095 if i % 2 == 0 else 0.07
            a = 2 * math.pi * i / 16
            teeth.append((0.235 + math.cos(a) * r, -0.135 + math.sin(a) * r, 1))
        f.plate(teeth, z=0.0, t=0.015)
        f.put(lambda: w.gem((0.235, -0.135, 0.028), 0.032, 0.018, "glow", segs=8, d=(0, 0, 1)))
        f.put(lambda: w.gem((-0.235, -0.135, 0.028), 0.032, 0.018, "glow", segs=8, d=(0, 0, 1)))
    with w.tier(5):   # pile anchors
        f.plate([(0.31, -0.085), (0.40, -0.14), (0.43, -0.30, 1), (0.34, -0.17), (0.28, -0.125)], z=-0.03, edge="dark")
    with w.tier(6):   # twin great hammers
        f.plate([(0.355, 0.165, 1), (0.46, 0.185, 1), (0.47, 0.06), (0.445, -0.01), (0.47, -0.08), (0.46, -0.13, 1),
                 (0.355, -0.11, 1)], z=-0.02, t=0.045)
        f.line([(0.408, 0.14), (0.40, 0.03), (0.408, -0.085)], z=0.005, r=0.011)


# --- Longsight Board: one long diagonal rail -----------------------------------------------------------

RAIL = [0.46, 0.53, 0.61, 0.68, 0.76, 0.85, 0.96]
ANGLE = math.radians(24)


def longsight_board(w, f):
    ca, sa = math.cos(ANGLE), math.sin(ANGLE)

    def along(s, off=0.0, z=0.0):
        """A point s along the rail from its middle, `off` to its upper side."""
        return (ca * s - sa * off, sa * s + ca * off, z)

    def flat(pts):
        return [along(p[0], p[1])[:2] + tuple(p[2:]) for p in pts]
    for lo, hi, L in ((0, 0, RAIL[0]), (1, 1, RAIL[1]), (2, 3, RAIL[3]), (4, 4, RAIL[4]), (5, 5, RAIL[5]), (6, 6, RAIL[6])):
        h = L / 2
        with w.shape(lo, hi):
            f.plate(flat([(-h, 0.0, 1), (-h * 0.72, 0.052), (h * 0.35, 0.046), (h, 0.008, 1), (h * 0.4, -0.038),
                          (-h * 0.7, -0.052)]), mirror=False, t=0.026)
            f.line([along(s, 0.004)[:2] for s in (-h * 0.72, -h * 0.2, h * 0.35, h * 0.78)], z=0.032, mirror=False)
    with w.shape(1, 3):   # a lens on the upper end
        f.put(lambda: _lens(w, along(RAIL[2] * 0.40, 0.01, 0.045), 0.062))
    with w.tier(4):
        f.put(lambda: _lens(w, along(RAIL[4] * 0.38, 0.012, 0.048), 0.072))
    with w.tier(2):       # a counterweight at the lower end
        f.pod(along(-0.36, 0.0, 0.035), along(-0.17, 0.0, 0.035), 0.056, mirror=False)
    with w.tier(3):       # folded legs
        for off, z in ((1, 0.0), (-1, -0.01)):
            f.rod([along(-0.24, 0.0, z), along(-0.33, off * 0.11, z - 0.01), along(-0.40, off * 0.16, z - 0.02)],
                  [0.018, 0.015, 0.012], "edge", mirror=False)
    with w.tier(4):       # a second rail, with a slot between
        f.plate(flat([(-0.31, -0.105, 1), (-0.18, -0.08), (0.16, -0.085), (0.30, -0.115, 1), (0.14, -0.14), (-0.2, -0.14)]),
                mirror=False, t=0.015, edge="dark")
    with w.tier(5):       # stabiliser vanes at the upper tip
        f.plate(flat([(0.22, 0.04), (0.28, 0.15, 1), (0.34, 0.035)]), mirror=False)
        f.plate(flat([(0.24, -0.035), (0.33, -0.15, 1), (0.36, -0.03)]), mirror=False)
    with w.tier(6):       # stacked rings and a crossbar: a long off-centre X
        for s, r in ((0.10, 0.082), (0.235, 0.066)):
            f.put(lambda s=s, r=r: _lens(w, along(s, 0.012, 0.065), r, slot="edge"))
        cross = [(-0.34, 0.20, -0.04), (-0.08, 0.03, -0.035), (0.14, -0.08, -0.035), (0.36, -0.22, -0.04)]
        f.rod(cross, [0.008, 0.024, 0.024, 0.008], "metal", mirror=False)
        f.line([(-0.28, 0.17), (-0.09, 0.05), (0.14, -0.065), (0.30, -0.175)], z=-0.005, mirror=False)


def _lens(w, at, r, slot="dark"):
    w.tube([(at[0] + math.cos(2 * math.pi * i / 14) * r, at[1] + math.sin(2 * math.pi * i / 14) * r, at[2]) for i in range(14)],
           r * 0.24, slot, segs=5, closed=True)
    w.gem(at, r * 0.52, r * 0.3, "glow", segs=8, d=(0, 0, 1))


def with_mark(builder, mark):
    def built(a):
        builder(a)
        mark(a)
    built.__name__ = builder.__name__
    return built


BUILDERS = {f.__name__: board(f) for f in (scout_board, sage_board, bulwark_board, catalyst_board, siege_board,
                                           longsight_board)}
BUILDERS["scout_board"] = with_mark(BUILDERS["scout_board"], wick_mark)
BUILDERS["bulwark_board"] = with_mark(BUILDERS["bulwark_board"], brow_mark)


if __name__ == "__main__":
    kit.main(BUILDERS, sys.argv[1:], BUDGET)
