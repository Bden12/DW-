"""The six Armor Cores (docs/art/armor.md): art/armor/<family>.glb, a silhouette at every grade.

    python build_armor_cores.py [id ...]          # with Blender's Python module (pip install bpy)

A core is a pair of torso-mounted pauldrons (`shoulder`, the right one, origin at its centre, +x outward), a nape
collar and two short straps (`chest`), small arm caps (`cap`) and a front belt (`belt`). See armor_kit.py for the
reference body and build_weapons.py for the primitives and slots.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import armor_kit as kit  # noqa: E402 (bpy first, inside)
from mathutils import Matrix  # noqa: E402

BUDGET = 3000     # both pauldrons counted; a heavy weapon is 2800
GRADES = range(7)


def tilt(w, deg, at=(0, 0, 0)):
    """What is built in the block, rolled about the front-back axis at `at` (+ lifts the outer edge)."""
    t = Matrix.Translation(at)
    return w.moved(t @ Matrix.Rotation(math.radians(deg), 4, "Z") @ t.inverted())


def flat(w, pts, y, t, slot="metal", edge="edge", k=0.018):
    """A bevelled slab lying flat at height y: pts are (x, z)."""
    w.plate(pts, t, "xz", at=(0, y, 0), slot=slot, edge=edge, k=k)


def box_pts(x0, x1, hz, cut=0.02):
    """A square-cut outline from x0 to x1, hz either side, its outer corners clipped by `cut`."""
    return [(x0, -hz), (x1 - cut, -hz), (x1, -hz + cut), (x1, hz - cut), (x1 - cut, hz), (x0, hz)]


def collar(w, r=0.13, h=0.045, slot="metal"):
    """The nape collar, open at the front: an arc behind the neck, and a short strap each side."""
    arc = [(math.cos(a) * r, 0.005 + 0.012 * math.sin(a), math.sin(a) * r * 0.9) for a in
           [math.radians(-15 + 210 * i / 10) for i in range(11)]]
    w.tube(arc, [h * 0.35] + [h * 0.5] * 9 + [h * 0.35], slot, segs=6, squash=0.55, smooth=False)
    w.tube([(x, y + h * 0.4, z) for x, y, z in arc], 0.008, "edge", segs=4, smooth=False)
    for s in (-1, 1):
        w.tube([(s * 0.11, 0.01, 0.06), (s * 0.17, 0.0, 0.03), (s * 0.22, -0.015, 0.02)], 0.022, "grip", segs=6,
               squash=0.5, smooth=False)      # out to the pauldron
        w.tube([(s * 0.13, 0.01, -0.06), (s * 0.15, -0.035, -0.15), (s * 0.135, -0.11, -0.18)], [0.018, 0.017, 0.012],
               "grip", segs=6, squash=0.45, smooth=False)


def belt(w, panel="cloth", boss=True, hw=0.215, depth=0.19):
    """The front half of a belt, side to side, its top just under the hips; a trim buckle and a hanging panel."""
    pts = [(math.cos(a) * hw, -0.055, -math.sin(a) * depth) for a in [math.radians(180 * i / 10) for i in range(11)]]
    w.tube(pts, 0.022, "grip", segs=6, squash=1.6, smooth=False)
    w.tube([(x * 1.03, y + 0.03, z * 1.03) for x, y, z in pts], 0.007, "edge", segs=4, smooth=False)
    if boss:
        w.gem((0, -0.055, -depth - 0.016), 0.032, 0.02, "dark", segs=6, d=(0, 0, -1))
    w.plate([(-0.055, -0.07), (0.055, -0.07), (0.04, -0.17), (0.0, -0.19), (-0.04, -0.17)], 0.008, "xy",
            at=(0, 0, -depth - 0.006), slot=panel, edge=panel, k=0.004)


def cap(w, slot="metal"):
    """A small dome on the top of the upper arm."""
    w.lathe([(0.0, 0.082), (0.03, 0.074), (0.055, 0.045), (0.065, 0.0)], slot, segs=8, at=(0.015, -0.035, 0),
            d=(0.35, 1, 0), smooth=False)
    w.tube([(0.015 + math.cos(a) * 0.082, -0.04 - math.cos(a) * 0.028, math.sin(a) * 0.082) for a in
            [2 * math.pi * i / 12 for i in range(12)]], 0.009, "dark", segs=4, closed=True, smooth=False)


def shared(a, **kw):
    collar(a.part("chest"))
    belt(a.part("belt"), **kw)
    cap(a.part("cap"))


# --- Bark Plate: stacked square ledges -----------------------------------------------------------

def _ledge(w, x0, x1, hz, y, deg=0.0, trim=True):
    """One bark ledge: a dark under-frame showing as a rim, the slab, grain ridges and the grade's outer rim."""
    with tilt(w, deg, (x0, y, 0)):
        flat(w, box_pts(x0 - 0.012, x1 + 0.022, hz + 0.022, 0.035), y - 0.03, 0.012, "grip", "grip", 0.008)
        flat(w, box_pts(x0, x1, hz, 0.03), y, 0.024, k=0.022)
        for i, zz in enumerate((-hz * 0.45, hz * 0.4)):
            w.tube([(x0 + 0.02, y + 0.026, zz), ((x0 + x1) * 0.5, y + 0.03, zz + (0.018 if i else -0.018)),
                    (x1 - 0.04, y + 0.026, zz)], [0.006, 0.01, 0.004], "grip", segs=4, smooth=False)
        if trim:
            w.tube([(x1 - 0.006, y + 0.012, -hz + 0.02), (x1 + 0.006, y + 0.012, 0), (x1 - 0.006, y + 0.012, hz - 0.02)],
                   0.017, "dark", segs=5, smooth=False)


def _knot(w, x, y, z, h=0.09, lean=0.04):
    """A stubby branch knot with its sawn end."""
    w.spike((x, y, z), (x + lean, y + h, z * 1.25), 0.036, "metal", segs=7, r2=0.022)
    w.lathe([(0, 0.025), (0.012, 0.018)], "bone", segs=7, at=(x + lean, y + h, z * 1.25), d=(lean, h, z * 0.25),
            smooth=False)


def bark_plate(a):
    shared(a, panel="cloth")
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            if g == 0:
                _ledge(w, -0.10, 0.12, 0.11, 0.025, -12)
            elif g == 1:
                with w.moved(Matrix.Translation((0, 0, -0.07))):     # the lower slab steps forward
                    _ledge(w, -0.08, 0.19, 0.12, -0.035, -16, False)
                _ledge(w, -0.10, 0.12, 0.11, 0.035, -8)
            elif g == 2:
                _ledge(w, -0.08, 0.17, 0.125, -0.045, -18, False)
                swing = Matrix.Translation((-0.1, 0, 0))             # the top slab's outer corner swings forward
                with w.moved(swing @ Matrix.Rotation(math.radians(25), 4, "Y") @ swing.inverted()):
                    _ledge(w, -0.10, 0.14, 0.115, 0.055, 12)
            elif g == 3:
                _ledge(w, -0.07, 0.13, 0.10, -0.095, -24, False)
                _ledge(w, -0.08, 0.18, 0.12, -0.02, -10, False)
                _ledge(w, -0.10, 0.22, 0.135, 0.065, 8)
            elif g == 4:
                _ledge(w, -0.07, 0.13, 0.10, -0.095, -24, False)
                _ledge(w, -0.08, 0.18, 0.125, -0.02, -10, False)
                _ledge(w, -0.10, 0.22, 0.14, 0.065, 8)
                for s in (-1, 1):
                    _knot(w, 0.17, 0.09, s * 0.10)
            elif g == 5:
                _ledge(w, -0.07, 0.16, 0.12, -0.10, -26, False)
                _ledge(w, -0.08, 0.22, 0.14, -0.025, -10)
                for s in (-1, 1):      # the top shelf split in two, overhanging
                    with w.moved(Matrix.Translation((0, 0, s * 0.095))):
                        _ledge(w, -0.10, 0.27, 0.07, 0.07, 10)
                    _knot(w, 0.20, 0.11, s * 0.13, 0.10, 0.05)
            else:
                _ledge(w, -0.08, 0.30, 0.16, -0.05, -14)
                _ledge(w, -0.09, 0.23, 0.13, 0.04, 6)
                _ledge(w, -0.10, 0.15, 0.10, 0.125, 18)
                w.tube([(0.13, 0.10, 0.06), (0.22, 0.17, 0.09), (0.25, 0.27, 0.10), (0.23, 0.33, 0.12)],
                       [0.034, 0.026, 0.017, 0.005], "bone", segs=6, smooth=False)
                w.tube([(0.22, 0.17, 0.09), (0.31, 0.22, 0.05), (0.33, 0.28, 0.04)], [0.022, 0.013, 0.004], "bone",
                       segs=5, smooth=False)
                for s in (-1, 1):
                    _knot(w, 0.24, 0.0, s * 0.125, 0.10, 0.06)
                w.tube([(-0.07, 0.16, -0.08), (0.12, 0.185, -0.085)], 0.012, "dark", segs=5, smooth=False)
        with w.shape(g):        # a moss-green drape under the lowest ledge, longer at each grade
            drop = 0.11 + 0.012 * g
            w.plate([(-0.085, -0.04), (0.085, -0.04), (0.07, -0.04 - drop), (0.01, -0.02 - drop),
                     (-0.06, -0.05 - drop)], 0.007, "zy", at=(0.085 + 0.008 * g, -0.015 * min(g, 3), 0),
                    slot="cloth", edge="cloth", k=0.004)


# --- Tide Mail: drooping rounded shells ----------------------------------------------------------

def _shell(w, cx, y, rx, rz, h, deg, trim=True, lobes=False):
    """A domed shell over the shoulder, drooping outward, with a dark under-lip and a light rim."""
    ring = lambda r, yy, n=8: [(cx + math.cos(2 * math.pi * i / n) * rx * r, yy, math.sin(2 * math.pi * i / n) * rz * r)
                                for i in range(n)]
    with tilt(w, deg, (cx - rx, y, 0)):
        w.lathe([(0.0, rx), (h * 0.45, rx * 0.9), (h * 0.82, rx * 0.6), (h, 0.0)], "metal", segs=8, at=(cx, y, 0),
                d=(0, 1, 0), squash=rz / rx, smooth=False)
        w.tube(ring(1.07, y - 0.014), 0.018, "grip", segs=3, closed=True, smooth=False)
        w.tube(ring(1.02, y + 0.004), 0.009, "edge", segs=3, closed=True, smooth=False)
        w.tube([(cx + math.cos(a) * rx * 0.62, y + h * 0.84, math.sin(a) * rz * 0.62) for a in
                [math.radians(-80 + 40 * i) for i in range(5)]], 0.007, "edge", segs=3, smooth=False)
        if lobes == "discs":     # three flat discs standing clear of the dome
            for a in (-45, 0, 45):
                c = (cx + math.cos(math.radians(a)) * rx * 1.25, y - 0.012, math.sin(math.radians(a)) * rz * 1.25)
                w.lathe([(0.0, 0.04), (0.014, 0.04)], "edge", segs=6, at=c, d=(0, 1, 0), smooth=False)
        elif lobes:
            for a in (-42, 0, 42):
                c = (cx + math.cos(math.radians(a)) * rx * 1.04, y - 0.012, math.sin(math.radians(a)) * rz * 1.04)
                w.gem(c, 0.04, 0.022, "edge", segs=5)
        if trim:
            w.tube([(cx + math.cos(a) * rx * 1.1, y + 0.005, math.sin(a) * rz * 1.1) for a in
                    [math.radians(-65 + 26 * i) for i in range(6)]], 0.015, "dark", segs=4, smooth=False)
        w.gem((cx, y + h + 0.006, 0), 0.022, 0.016, "dark")


def _curl(w, root, r, thick, slot="metal", turn=250, z=0.0):
    """A breaking wave from `root`: up, out and over, thinning to its tip, with a foam edge."""
    n = 6
    pts, radii = [], []
    for i in range(n + 1):
        u = i / n
        a = math.radians(180 - turn * u)
        k = r * (1.0 - 0.35 * u)
        pts.append((root[0] + r + math.cos(a) * k, root[1] + math.sin(a) * k, z))
        radii.append(thick * (1.0 - u) + 0.004)
    w.tube(pts, radii, slot, segs=5, squash=2.4, smooth=False)
    w.tube([(x, y + radii[i] * 0.9, zz) for i, (x, y, zz) in enumerate(pts)], [t * 0.35 + 0.002 for t in radii],
           "edge", segs=3, smooth=False)


def _blade(w, side, y=0.04):
    """A forward blade off the shell (side -1); its mirror to the rear (+1) leaves a swallow-tail notch."""
    m = -side
    flat(w, [(0.08, -0.07 * m), (0.17, -0.06 * m), (0.27, -0.24 * m + (0.02 if side > 0 else 0.0)), (0.17, -0.17 * m)],
         y, 0.012, "metal", "edge", 0.01)


def tide_mail(a):
    shared(a, panel="cloth")
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            if g == 0:
                _shell(w, 0.015, -0.02, 0.11, 0.115, 0.085, -12)
            elif g == 1:
                _shell(w, 0.025, -0.02, 0.12, 0.125, 0.09, -14, lobes="discs")
            elif g == 2:
                _shell(w, 0.14, -0.04, 0.085, 0.08, 0.06, -24, False, True)
                _shell(w, 0.01, 0.0, 0.115, 0.125, 0.095, -10)
            elif g == 3:
                _shell(w, 0.14, -0.04, 0.085, 0.08, 0.06, -26, False, True)
                _shell(w, 0.015, 0.0, 0.12, 0.13, 0.10, -10)
                _blade(w, -1)
            elif g == 4:
                _shell(w, 0.14, -0.04, 0.085, 0.08, 0.065, -24, False, True)
                _shell(w, 0.01, 0.01, 0.125, 0.14, 0.105, -8)
                _blade(w, -1)
                _blade(w, 1)
            elif g == 5:
                _shell(w, 0.14, -0.04, 0.085, 0.08, 0.07, -24, False, True)
                _shell(w, 0.01, 0.01, 0.13, 0.145, 0.11, -6)
                _blade(w, -1)
                _blade(w, 1)
                _curl(w, (0.07, 0.07), 0.095, 0.035, turn=215)
            else:
                _shell(w, 0.15, -0.14, 0.11, 0.12, 0.065, -36, False, True)
                _shell(w, 0.09, -0.06, 0.135, 0.15, 0.08, -22, False, True)
                _shell(w, 0.0, 0.015, 0.13, 0.16, 0.115, -4)
                _curl(w, (0.02, 0.09), 0.14, 0.055, turn=265)
                for s, r in ((-1, 0.085), (1, 0.085)):
                    _curl(w, (0.07, 0.06), r, 0.026, "cloth", 220, s * 0.12)
                w.tube([(0.02, 0.135, -0.13), (0.14, 0.09, -0.16), (0.25, -0.01, -0.13)], 0.012, "dark", segs=5)
        with w.shape(g):
            drop = 0.07 + 0.01 * g
            w.plate([(-0.09, -0.03), (0.09, -0.03), (0.075, -0.03 - drop * 0.7), (0.03, -0.03 - drop * 0.5),
                     (0.0, -0.03 - drop), (-0.035, -0.03 - drop * 0.5), (-0.07, -0.03 - drop * 0.75)], 0.007, "zy",
                    at=(0.075 + 0.015 * min(g, 4), -0.02 * min(g, 4), 0), slot="cloth", edge="cloth", k=0.004)


# --- Cinder Coat: backswept flame-cut tongues ----------------------------------------------------

def _tongue(w, root, tip, half, y, rise=0.0, slot="metal", edge="edge", t=0.014, hook=0.3):
    """A flat flame tongue from root (x, z) back to tip (x, z), licking outward, lifted `rise` degrees."""
    rx, rz = root
    dx, dz = tip[0] - rx, tip[1] - rz
    length = math.hypot(dx, dz)
    nx, nz = dz / length, -dx / length       # outward side
    at = lambda u, off: (rx + dx * u + nx * off, rz + dz * u + nz * off)
    pts = [at(0, -half), at(0, half), at(0.35, half * 1.1), at(0.62, half * (0.35 + hook)), tip,
           at(0.6, -half * 0.25), at(0.3, -half * 0.8)]
    base = Matrix.Translation((rx, y, rz))
    with w.moved(base @ Matrix.Rotation(math.radians(-rise), 4, "X") @ base.inverted()):
        flat(w, pts, y, t, slot, edge, min(0.012, half * 0.35))


def _wedge(w, x1, hz, y, deg=-14):
    with tilt(w, deg, (-0.1, y, 0)):
        flat(w, [(-0.11, -hz), (x1 - 0.05, -hz - 0.02), (x1 + 0.02, -hz * 0.2), (x1, hz + 0.02), (-0.11, hz * 0.9)],
             y - 0.028, 0.012, "grip", "grip", 0.008)
        flat(w, [(-0.10, -hz + 0.02), (x1 - 0.06, -hz + 0.005), (x1 - 0.005, -hz * 0.15), (x1 - 0.025, hz),
                 (-0.10, hz * 0.8)], y, 0.026, k=0.022)
        w.tube([(-0.08, y + 0.03, -hz * 0.4), (x1 * 0.5, y + 0.034, -0.01), (x1 - 0.04, y + 0.02, hz * 0.7)],
               [0.004, 0.011, 0.003], "edge", segs=4, smooth=False)


def _trim_lip(w, x1, hz, y):
    w.tube([(x1 - 0.07, y + 0.02, -hz - 0.012), (x1 + 0.012, y - 0.005, -hz * 0.2), (x1, y - 0.01, hz)], 0.016, "dark",
           segs=5, smooth=False)


def _coat_tail(w, x, length, half=0.055, split=False):
    """A rigid flame-cut coat tail hanging behind the outer edge of the shoulder."""
    for s in ((-1, 1) if split else (0,)):
        h = half * (0.6 if split else 1.0)
        cx = x + s * h * 1.15
        w.plate([(cx - h, -0.02), (cx + h, -0.02), (cx + h * 0.8, -length * 0.65), (cx + s * 0.035 + h * 0.2, -length),
                 (cx - h * 0.2, -length * 0.7), (cx - h * 0.8, -length * 0.8)], 0.008, "xy", at=(0, 0, 0.125),
                slot="cloth", edge="dark" if s >= 0 else "cloth", k=0.006)


def cinder_coat(a):
    shared(a, panel="cloth")
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            x1 = [0.12, 0.14, 0.15, 0.17, 0.18, 0.22, 0.20][g]
            _wedge(w, x1, 0.11, 0.025)
            _trim_lip(w, x1, 0.11, 0.015)
            if g == 0:
                _tongue(w, (0.05, 0.05), (0.12, 0.19), 0.05, 0.02, 6)
            elif g < 3:
                for i, (x, tip) in enumerate(((-0.03, (0.01, 0.18)), (0.04, (0.12, 0.24)), (0.09, (0.20, 0.18)))):
                    _tongue(w, (x, 0.05), tip, 0.042, 0.015 + 0.006 * i, 8, "edge" if i == 1 else "metal")
                if g == 2:
                    _coat_tail(w, x1 - 0.02, 0.20)
            elif g < 6:
                if g == 4:      # two broad lower tongues
                    for i, (root, tip) in enumerate((((0.08, 0.03), (0.30, 0.12)), ((0.0, 0.05), (0.10, 0.30)))):
                        _tongue(w, root, tip, 0.07, 0.004 * i, 2)
                else:
                    for i, (x, tip) in enumerate(((-0.03, (0.01, 0.19)), (0.05, (0.14, 0.25)), (x1 - 0.06, (x1 + 0.08, 0.19)))):
                        _tongue(w, (x, 0.05), tip, 0.046, 0.0 + 0.004 * i, 2)
                for i, (x, tip) in enumerate(((-0.02, (0.03, 0.20)), (0.07, (0.17, 0.22)))):
                    _tongue(w, (x, 0.0), tip, 0.036, 0.062 + 0.006 * i, 22, "edge", "dark")
                _coat_tail(w, x1 - 0.02, 0.22 if g == 3 else 0.27, split=g >= 4)
                if g == 5:      # the forward lick
                    _tongue(w, (0.14, -0.08), (0.30, -0.22), 0.055, 0.075, 5, "metal", "edge", 0.018)
            else:
                blades = (((0.06, -0.03), (0.30, -0.18)), ((0.06, 0.02), (0.30, 0.07)), ((0.02, 0.04), (0.17, 0.30)))
                for i, (root, tip) in enumerate(blades):
                    _tongue(w, root, tip, 0.065, 0.05 - 0.006 * i, 5, "metal", "dark" if i % 2 == 0 else "edge", 0.016, 0.4)
                for i, (root, tip) in enumerate((((0.06, -0.02), (0.19, 0.18)), ((-0.04, -0.02), (0.02, 0.18)))):
                    _tongue(w, root, tip, 0.038, 0.07 + 0.008 * i, 20, "edge", "edge")
                _coat_tail(w, x1, 0.32, 0.065, True)


# --- Storm Harness: forked prongs, up and out ----------------------------------------------------

def _prong(w, pts, r=0.025, slot="metal", tip="edge"):
    """A square-cut conductor along `pts`, thinning, its last stretch bright."""
    n = len(pts)
    radii = [r * (1.0 - 0.55 * i / (n - 1)) for i in range(n)]
    w.tube(pts, radii, slot, segs=4, smooth=False)
    end = [tuple(pts[-2][k] * 0.4 + pts[-1][k] * 0.6 for k in range(3)), pts[-1]]
    d = [end[1][k] - end[0][k] for k in range(3)]
    w.spike(end[0], tuple(end[1][k] + d[k] * 0.8 for k in range(3)), radii[-1] * 1.5, tip, segs=4)


def _fork(w, root, mid, a, b, r=0.028):
    _prong(w, [root, mid, a], r)
    _prong(w, [mid, b], r * 0.72)
    w.ball(mid, r * 1.05, "dark", segs=6, smooth=False)


def _drum(w, x, y, r, half, ends="dark"):
    w.lathe([(0.0, r), (half * 2, r)], "grip", segs=10, at=(x, y, -half), d=(0, 0, 1), smooth=False)
    for i in range(4):
        z = -half * 0.75 + i * half * 0.5
        w.tube([(x + math.cos(t) * r * 1.06, y + math.sin(t) * r * 1.06, z) for t in [2 * math.pi * k / 10 for k in range(10)]],
               0.009, "edge", segs=4, closed=True, smooth=False)
    for z in (-half - 0.008, half + 0.008):
        w.lathe([(0.0, r * 1.18), (0.016, r * 1.18)], ends, segs=10, at=(x, y, z - 0.008), d=(0, 0, 1), smooth=False)


def storm_harness(a):
    shared(a, panel="cloth", boss=True)
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            x1 = [0.11, 0.12, 0.15, 0.16, 0.17, 0.18, 0.21][g]
            with tilt(w, -12, (-0.1, 0.02, 0)):
                flat(w, box_pts(-0.11, x1 + 0.012, 0.125, 0.05), -0.01, 0.012, "grip", "grip", 0.008)
                flat(w, box_pts(-0.10, x1 - 0.01, 0.10, 0.05), 0.02, 0.022, k=0.02)
                w.tube([(x1 - 0.03, 0.04, -0.10), (x1 - 0.006, 0.03, 0), (x1 - 0.03, 0.04, 0.10)], 0.015, "dark", segs=5,
                       smooth=False)
            root = (0.04, 0.035, 0.0)
            if g == 0:
                _prong(w, [root, (0.10, 0.10, 0.0)], 0.028)
                w.ball(root, 0.035, "dark", segs=6, smooth=False)
            elif g in (1, 2):
                if g == 2:
                    _drum(w, 0.075, 0.035, 0.05, 0.085)
                _fork(w, (0.07, 0.05, 0), (0.12, 0.125, 0), (0.14, 0.215, -0.03), (0.22, 0.14, 0.035))
            elif g in (3, 4, 5):
                _drum(w, 0.075, 0.035, 0.052, 0.09)
                _fork(w, (0.07, 0.06, -0.03), (0.11, 0.14, -0.045), (0.11, 0.24, -0.08), (0.21, 0.17, -0.04))
                _fork(w, (0.10, 0.04, 0.06), (0.18, 0.08, 0.09), (0.27, 0.15, 0.11), (0.28, 0.05, 0.12), 0.022)
                if g >= 4:      # the bolt: a long bent prong swept back
                    _prong(w, [(0.02, 0.06, -0.08), (0.12, 0.14, -0.17), (0.08, 0.17, -0.20), (0.19, 0.26, -0.28)], 0.03)
                if g == 5:
                    w.tube([(0.11, 0.24, -0.08), (0.18, 0.30, -0.01), (0.22, 0.29, 0.09), (0.27, 0.15, 0.11)], 0.019,
                           "edge", segs=5, smooth=False)
                    w.gem((0.20, 0.30, 0.04), 0.03, 0.045, "dark")
            else:
                _drum(w, 0.08, 0.035, 0.062, 0.115, "grip")   # trim ends would glow as headlights
                for z, lean in ((-0.08, -0.11), (0.0, 0.0), (0.09, 0.14)):
                    mid = (0.17, 0.17, z + lean * 0.4)
                    _fork(w, (0.08, 0.07, z), mid, (0.20, 0.34 if z == 0.0 else 0.28, z + lean),
                          (0.32, 0.20 if z == 0.0 else 0.16, z + lean * 0.9), 0.034)
                w.tube([(0.20, 0.28, -0.19), (0.19, 0.38, -0.08), (0.20, 0.34, 0.0), (0.19, 0.38, 0.10), (0.20, 0.28, 0.23)],
                       0.014, "dark", segs=5, smooth=False)


# --- Gloam Shroud: hanging pointed pennants ------------------------------------------------------

def _pennant(w, a_, b, length, deg, slot="cloth", edge="dark", t=0.008):
    """A rigid pointed cloth from the edge a_(x, z) - b(x, z) flying out and down, `deg` below level."""
    mx, mz = (a_[0] + b[0]) / 2, (a_[1] + b[1]) / 2
    dx, dz = b[0] - a_[0], b[1] - a_[1]
    n = math.hypot(dx, dz)
    ox, oz = dz / n, -dx / n
    if ox * mx + oz * mz < 0:
        ox, oz = -ox, -oz
    tip = (mx + ox * length + dx * 0.15, mz + oz * length + dz * 0.15)
    pts = [a_, b, (b[0] + ox * length * 0.35 - dx * 0.18, b[1] + oz * length * 0.35 - dz * 0.18), tip,
           (a_[0] + ox * length * 0.45 + dx * 0.2, a_[1] + oz * length * 0.45 + dz * 0.2)]
    y = 0.0
    pivot = Matrix.Translation((mx, y, mz))
    axis = (dx / n, 0.0, dz / n)
    # Rolls about the edge it hangs from, so the tip goes down.
    sign = -1.0 if (axis[2] * ox - axis[0] * oz) > 0 else 1.0
    with w.moved(pivot @ Matrix.Rotation(math.radians(deg) * sign, 4, axis) @ pivot.inverted()):
        flat(w, pts, y, t, slot, edge, 0.006)


def _hood(w, r, h, peak=0.0):
    """A soft peaked cap over the shoulder."""
    w.lathe([(-0.03, r), (h * 0.35, r * 0.9), (h * 0.75, r * 0.5), (h, 0.0)], "metal", segs=7, at=(0.01, 0.0, 0),
            d=(0.25 + peak, 1, 0), smooth=False, phase=0.22)
    w.tube([(0.01 + math.cos(a) * r * 1.05, -0.03 - math.cos(a) * r * 0.22, math.sin(a) * r * 1.05) for a in
            [2 * math.pi * i / 7 + 0.22 for i in range(7)]], 0.017, "grip", segs=5, closed=True, smooth=False)
    w.tube([(0.01 + math.cos(a) * r * 1.1, -0.018 - math.cos(a) * r * 0.22, math.sin(a) * r * 1.1) for a in
            [math.radians(-72 + 24 * i) for i in range(7)]], 0.011, "dark", segs=4, smooth=False)


def _thorn(w, pts, r=0.028):
    w.tube(pts, [r * (1.0 - i / (len(pts) - 1)) + 0.003 for i in range(len(pts))], "bone", segs=5, smooth=False)


def gloam_shroud(a):
    shared(a, panel="cloth")
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            r = [0.115, 0.12, 0.125, 0.13, 0.135, 0.14, 0.145][g]
            _hood(w, r, [0.085, 0.09, 0.095, 0.10, 0.14, 0.13, 0.15][g], 0.35 if g >= 4 else 0.0)
            low = (0.09, -0.04)
            if g == 0:
                _pennant(w, (low[0], -0.06), (low[0], 0.06), 0.10, 38)
            else:
                lengths = [(0.10, 0.15, 0.08), (0.11, 0.16, 0.09), (0.11, 0.16, 0.09), (0.12, 0.18, 0.11), (0.14, 0.18, 0.12),
                           (0.16, 0.22, 0.15)][g - 1]
                spans = [((0.07, -0.13), (0.12, -0.04)), ((0.13, -0.05), (0.13, 0.05)), ((0.12, 0.04), (0.06, 0.13))]
                for i, ((p, q), length) in enumerate(zip(spans, lengths)):
                    if g in (4, 5):     # no middle pennant: a deep V
                        if i == 1:
                            continue
                        length = 0.20
                    with w.moved(Matrix.Translation((0.008 * g, -0.035, 0))):
                        _pennant(w, p, q, length, 30 if g < 6 else 14)
                if 3 <= g < 6:     # one pennant flying forward
                    _pennant(w, (0.0, -0.12), (0.10, -0.11), 0.16, 10, "metal", "edge")
                if g == 6:     # a second layer above the first
                    for (p, q), length in zip(spans, lengths):
                        with w.moved(Matrix.Translation((-0.015, 0.012, 0))):
                            _pennant(w, (p[0], p[1] * 0.8), (q[0], q[1] * 0.8), length * 0.75, 24, "metal", "edge")
            if g in (2, 3, 4):
                _thorn(w, [(0.03, 0.08, 0.0), (0.06, 0.15, 0.0), (0.12, 0.185, 0.0), (0.17, 0.17, 0.0)])
            if g == 5:
                for s in (-1, 1):
                    _thorn(w, [(0.02, 0.09, s * 0.05), (0.07, 0.19, s * 0.09), (0.15, 0.23, s * 0.12),
                               (0.22, 0.19, s * 0.13)], 0.032)
            if g == 6:
                for x, z, h in ((-0.02, -0.07, 0.14), (0.04, 0.0, 0.22), (-0.02, 0.07, 0.14), (0.07, -0.08, 0.13),
                                (0.07, 0.08, 0.13)):
                    _thorn(w, [(x, 0.08, z), (x + h * 0.25, 0.08 + h * 0.7, z * 1.4), (x + h * 0.65, 0.08 + h, z * 1.7)])
                for p, q, length in (((0.02, 0.14), (-0.08, 0.15), 0.15), ((0.14, -0.01), (0.13, 0.11), 0.17)):
                    _pennant(w, p, q, length, 5, "metal", "edge")


# --- Bloodrust Cage: open ribs with holes through ------------------------------------------------

def _rib(w, x1, h, z, r=0.019, slot="metal", x0=-0.09, drop=-0.06):
    """One rib arching over the shoulder from inside to out."""
    pts = []
    for i in range(7):
        a = math.pi * i / 6
        u = (1 - math.cos(a)) / 2
        pts.append((x0 + (x1 - x0) * u, drop * u + math.sin(a) * h, z))
    w.tube(pts, r, slot, segs=4, smooth=False)
    w.gem(pts[-1], r * 1.5, r * 1.6, "edge", segs=4)


def _stud(w, x, y, z, k=0.05):
    w.gem((x, y, z), k * 0.55, k * 0.5, "edge", segs=4)


def _link(w, c, r, turned):
    pts = []
    for i in range(6):
        a = 2 * math.pi * i / 6
        u, v = math.cos(a) * r * 0.7, math.sin(a) * r
        pts.append((c[0] + (u if turned else 0.0), c[1] + v, c[2] + (0.0 if turned else u)))
    w.tube(pts, 0.009, "edge", segs=3, closed=True, smooth=False)


def _spine_bar(w, h, x, zs):
    w.tube([(x, h, z) for z in zs], 0.017, "grip", segs=6, smooth=False)


def bloodrust_cage(a):
    shared(a, panel="cloth", boss=False)
    w = a.part("shoulder")
    for g in GRADES:
        with w.shape(g):
            flat(w, box_pts(-0.11, 0.02, 0.12), -0.035, 0.016, "grip", "grip", 0.008)
            x1 = [0.12, 0.17, 0.17, 0.18, 0.19, 0.22, 0.24][g]
            zs = [(-0.07, 0.07), (-0.10, 0.0, 0.10), (-0.10, 0.0, 0.10), (-0.11, 0.0, 0.11), (-0.11, 0.0, 0.11),
                  (-0.12, 0.0, 0.12), (-0.14, -0.05, 0.05, 0.14)][g]
            h = [0.10, 0.11, 0.115, 0.12, 0.125, 0.13, 0.17][g]
            for z in zs:
                out = 0.27 if z == 0.0 and g >= 2 else x1     # the middle rib reaches out: an arrowhead end
                _rib(w, out, h, z, 0.021 if g < 3 else 0.019)
            if g >= 1:     # the outer hoop
                w.tube([(x1, -0.06, z) for z in (zs[0], 0.0, zs[-1])], 0.016, "dark", segs=6, smooth=False)
            else:
                _stud(w, x1, -0.04, 0.0, 0.04)
            if 3 <= g < 6:      # a straight bar outside the ribs: two windows to see through
                w.tube([(0.27, -0.06, z) for z in (-0.12, 0.0, 0.12)], 0.016, "metal", segs=5, smooth=False)
                for z in (zs[0], zs[-1]):
                    w.tube([(x1, -0.06, z), (0.27, -0.06, 0.12 if z > 0 else -0.12)], 0.013, "metal", segs=4,
                           smooth=False)
            if g == 6:      # the Omega's second, lower row
                for z in zs:
                    _rib(w, x1 - 0.04, h * 0.5, z + 0.035 * (1 if z <= 0 else -1), 0.012, "metal", -0.07, -0.085)
            if g in (4, 5):     # the forward horn
                w.spike((0.24, -0.04, -0.12), (0.30, 0.03, -0.27), 0.028, "edge", segs=6)
            if g >= 4:
                for i in range(3):
                    _link(w, (0.295 if g < 6 else x1 + 0.025, -0.095 - i * 0.05, -0.02), 0.034, i % 2 == 0)
            if g == 5:
                for z in zs:
                    w.spike((x1 - 0.01, -0.05, z), (x1 + 0.11, 0.01, z * 1.7), 0.026, "edge", segs=6)
                w.spike((0.05, h - 0.02, 0.0), (0.13, h + 0.11, 0.0), 0.024, "edge", segs=6)
            if g == 6:
                for xx, rr in ((0.0, 0.15), (0.11, 0.135)):      # arches crossing the ribs: the birdcage
                    w.tube([(xx, math.sin(t) * rr - 0.01, math.cos(t) * 0.16) for t in
                            [math.pi * i / 8 for i in range(9)]], 0.015, "dark", segs=6, smooth=False)
                for i in range(7):
                    t = math.radians(15 + 25 * i)
                    base = (0.06 - math.cos(t) * 0.11, math.sin(t) * 0.16, 0.0)
                    w.spike(base, (0.06 - math.cos(t) * 0.27, math.sin(t) * 0.32, 0.0), 0.024, "edge", segs=6)
                for z in (-0.14, 0.14):
                    w.spike((x1 - 0.01, -0.05, z), (x1 + 0.10, 0.0, z * 1.4), 0.026, "edge", segs=6)
        with w.shape(g):       # a hanging hide strip under the cage
            w.plate([(-0.07, -0.04), (0.07, -0.04), (0.06, -0.13), (0.02, -0.11), (-0.02, -0.16), (-0.065, -0.12)], 0.007,
                    "zy", at=(0.07, -0.01, 0), slot="cloth", edge="cloth", k=0.004)


LEDGE_TOPS = [0.02, 0.04, 0.11, 0.11, 0.11, 0.12, 0.195]     # Bark's top ledge under the lantern, Alpha to Omega
SHELL_TOPS = [0.065, 0.07, 0.095, 0.10, 0.115, 0.12, 0.13]     # Tide's top shell under the disc


def _lampwright_mark(a):
    """Lampwright Plate: a little caged lantern standing on the left pauldron's top ledge."""
    w = a.part("mark_l")
    x = 0.05
    for g in GRADES:
        with w.shape(g):
            y = LEDGE_TOPS[g]
            w.lathe([(0.0, 0.05), (0.016, 0.052)], "dark", segs=6, at=(x, y, 0), d=(0, 1, 0), smooth=False)
            w.gem((x, y + 0.062, 0), 0.034, 0.045, "glow", segs=6)
            for i in range(4):
                t = math.pi / 4 + math.pi / 2 * i
                w.tube([(x + math.cos(t) * 0.043, y + 0.016, math.sin(t) * 0.043),
                        (x + math.cos(t) * 0.04, y + 0.105, math.sin(t) * 0.04)], 0.007, "dark", segs=3, smooth=False)
            w.lathe([(0.0, 0.052), (0.035, 0.0)], "dark", segs=6, at=(x, y + 0.105, 0), d=(0, 1, 0), smooth=False)


def _hushglass_mark(a):
    """Hushglass Mail: a disc of dark glass standing on the right shell."""
    w = a.part("mark_r")
    x = 0.03
    for g in GRADES:
        with w.shape(g):
            y = SHELL_TOPS[g] + 0.062
            w.lathe([(-0.012, 0.062), (0.012, 0.062)], "grip", segs=12, at=(x, y, 0), d=(0.5, 0, 1), smooth=False)
            w.tube([(x + math.cos(t) * 0.066 * 0.9, y + math.sin(t) * 0.066, -math.cos(t) * 0.066 * 0.45) for t in
                    [2 * math.pi * k / 12 for k in range(12)]], 0.011, "dark", segs=4, closed=True, smooth=False)
            w.tube([(x, y - 0.06, 0), (x - 0.01, y - 0.09, 0)], 0.016, "dark", segs=5, smooth=False)


def with_mark(builder, mark):
    def build(a):
        builder(a)
        mark(a)
    return build


BUILDERS = {f.__name__: f for f in (bark_plate, tide_mail, cinder_coat, storm_harness, gloam_shroud, bloodrust_cage)}
BUILDERS["bark_plate"] = with_mark(bark_plate, _lampwright_mark)
BUILDERS["tide_mail"] = with_mark(tide_mail, _hushglass_mark)


if __name__ == "__main__":
    kit.main(BUILDERS, sys.argv[1:], BUDGET)
