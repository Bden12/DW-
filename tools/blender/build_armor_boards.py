"""The six Armor Boards (docs/art/armor.md): art/armor/<family>.glb, a silhouette at every grade.

    python build_armor_boards.py [id ...]          # with Blender's Python module (pip install bpy)

A board is one part, `back`: a rigid aether slate on a stubby spine post, its origin at its centre, its face
toward +z, upright (the game tilts it 30 degrees). Outlines here are (x, y) seen from behind the wearer, +z
toward the viewer. The tail hides the middle, so every board's identity is in its wings and outline. Boards grow
out and back, never up. Deep gear's `mark` is modelled in the same space.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import armor_kit as kit  # noqa: E402 (bpy first, inside)
import build_weapons as bw  # noqa: E402
from mathutils import Matrix  # noqa: E402

BUDGET = 2200
GRADES = range(7)
RIM = 0.03      # the dark under-frame shows this far past a plate


def grow(pts, d):
    """The outline moved out by d."""
    pts = list(pts)
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    if area < 0:
        pts.reverse()
    return bw._inset(pts, [-d] * len(pts))


def mirror(pts):
    return [(-x, y) for x, y in pts]


def whole(right):
    """A symmetric outline from its right half, listed from the top centre to the bottom centre."""
    left = [(-x, y) for x, y in reversed(right) if abs(x) > 1e-6]
    return list(right) + left


def flat(w, pts, z=0.0, t=0.022, slot="metal", edge="edge", k=0.018):
    w.plate(pts, t, "xy", at=(0, 0, z), slot=slot, edge=edge, k=k)


def slab(w, pts, z=0.0, t=0.022, rim=RIM, k=0.018, slot="metal", edge="edge"):
    """A plate over its dark under-frame."""
    if rim:
        flat(w, grow(pts, rim), z - t - 0.004, 0.01, "grip", "grip", 0.007)
    flat(w, pts, z, t, slot, edge, k)


def both(w, pts, **kw):
    slab(w, pts, **kw)
    slab(w, mirror(pts), **kw)


def trim(w, pts, z, r=0.012, closed=False):
    """The grade's metal along a line of the slate's frame."""
    w.tube([(x, y, z) for x, y in pts], r, "dark", segs=4, closed=closed, smooth=False)


def trim2(w, pts, z, r=0.012):
    trim(w, pts, z, r)
    trim(w, mirror(pts), z, r)


def bar(w, a, b, r, slot="grip", segs=6):
    w.tube([a, b], r, slot, segs=segs, smooth=False)


def post(w, z=-0.02):
    """The stubby dark spine post the slate stands off on."""
    w.lathe([(0.0, 0.062), (0.03, 0.048), (0.085, 0.052)], "grip", segs=8, at=(0, 0.0, z - 0.1), d=(0, 0, 1),
            smooth=False)


def ellipse(cx, cy, rx, ry, a0, a1, n):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx,
             cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]


def arc(w, ro, ri, a0, a1, z=0.0, t=0.022, sy=1.0, rim=0.022, n=8, k=0.014, slot="metal", edge="edge", cx=0.0, cy=0.0):
    """A piece of a flat ring, squashed by sy."""
    outline = ellipse(cx, cy, ro, ro * sy, a0, a1, n) + ellipse(cx, cy, ri, ri * sy, a1, a0, n)
    slab(w, outline, z=z, t=t, rim=rim, k=k, slot=slot, edge=edge)


# --- Scout Board: swept chevron ------------------------------------------------------------------

APEX = 0.17      # the chevron's point, the same at every grade (the Wickbearer's lamp sits on it)


def scout_board(a):
    w = a.part("back")
    post(w)
    # The slate: an arrowhead, point up. half, the arms' tip height, the notch between them.
    shapes = [(0.17, -0.09, -0.05), (0.22, -0.13, -0.01), (0.21, -0.11, 0.0), (0.21, -0.09, 0.01),
              (0.22, -0.09, 0.01), (0.23, -0.09, 0.01), (0.24, -0.09, 0.01)]
    for g in GRADES:
        half, tip, notch = shapes[g]
        with w.shape(g):
            core = whole([(0.0, APEX), (half * 0.52, 0.065), (half, tip), (half * 0.55, tip + 0.035), (0.07, notch - 0.03),
                          (0.0, notch)])
            slab(w, core, z=0.0, t=0.024)
            flat(w, [(0.0, 0.10), (0.075, 0.0), (0.0, 0.035), (-0.075, 0.0)], 0.024, 0.008, "grip", "grip", 0.006)
            trim2(w, [(0.0, APEX - 0.018), (half * 0.52, 0.05), (half - 0.022, tip + 0.02)], 0.024, 0.014)
        if g >= 2:
            with w.shape(g):        # a second, detached chevron below
                y = -0.10 if g < 3 else -0.11
                lower = whole([(0.0, y), (0.15, y - 0.07), (0.19, y - 0.125), (0.10, y - 0.095), (0.0, y - 0.06)])
                slab(w, lower, z=0.015, t=0.018, rim=0.018)
                trim2(w, [(0.0, y - 0.018), (0.142, y - 0.082)], 0.035, 0.009)
    for g, tipx in ((3, 0.31), ):
        with w.shape(g):            # one swept wing a side
            wing = [(0.11, 0.075), (0.22, 0.04), (tipx, -0.14), (tipx - 0.08, -0.085), (0.13, -0.02)]
            both(w, wing, z=-0.012, t=0.018, rim=0.02)
            trim2(w, [(0.12, 0.064), (0.215, 0.03), (tipx - 0.016, -0.115)], 0.012)
    with w.shape(4):                # the wing splits into two feather blades
        for pts in ([(0.10, 0.09), (0.23, 0.07), (0.34, -0.06), (0.24, -0.005), (0.14, 0.02)],
                    [(0.12, -0.005), (0.22, -0.035), (0.31, -0.17), (0.215, -0.11), (0.14, -0.055)]):
            both(w, pts, z=-0.012, t=0.016, rim=0.018)
            trim2(w, [pts[0], pts[1], pts[2]], 0.008, 0.011)
    with w.shape(5):                # the wingtips turn outward and back
        for pts in ([(0.10, 0.10), (0.25, 0.085), (0.34, 0.015), (0.24, 0.015), (0.14, 0.02)],
                    [(0.12, -0.005), (0.23, -0.035), (0.32, -0.17), (0.22, -0.11), (0.14, -0.055)]):
            both(w, pts, z=-0.012, t=0.016, rim=0.018)
            trim2(w, [pts[0], pts[1], pts[2]], 0.008, 0.011)
        for s in (-1, 1):
            w.tube([(s * 0.29, 0.045, -0.01), (s * 0.38, 0.04, 0.045), (s * 0.42, 0.115, 0.13)], [0.038, 0.027, 0.002],
                   "edge", segs=4, squash=0.4, smooth=False)
            w.tube([(s * 0.28, -0.09, -0.01), (s * 0.37, -0.15, 0.045), (s * 0.40, -0.23, 0.12)], [0.034, 0.024, 0.002],
                   "edge", segs=4, squash=0.4, smooth=False)
    with w.shape(6):                # swallow wings of three blades
        blades = ([(0.09, 0.11), (0.27, 0.15), (0.48, 0.17), (0.34, 0.07), (0.15, 0.03)],
                  [(0.13, 0.04), (0.31, 0.035), (0.47, -0.04), (0.31, -0.045), (0.14, -0.035)],
                  [(0.12, -0.03), (0.26, -0.075), (0.38, -0.23), (0.22, -0.14), (0.13, -0.085)])
        for i, pts in enumerate(blades):
            both(w, pts, z=-0.012 - 0.006 * i, t=0.017, rim=0.018)
            trim2(w, [pts[0], pts[1], pts[2]], 0.01 - 0.006 * i, 0.013)
        w.gem((0, 0.075, 0.045), 0.032, 0.03, "dark", segs=6, d=(0, 0, 1))
    m = a.part("mark")              # Wickbearer: a caged wick lamp on the point
    y = APEX + 0.005
    m.lathe([(0.0, 0.035), (0.014, 0.046)], "dark", segs=6, at=(0, y - 0.01, 0.02), d=(0, 1, 0), smooth=False)
    m.gem((0, y + 0.048, 0.02), 0.03, 0.042, "glow", segs=6)
    for i in range(4):
        t = math.pi / 4 + math.pi / 2 * i
        bar(m, (math.cos(t) * 0.04, y, 0.02 + math.sin(t) * 0.04), (math.cos(t) * 0.036, y + 0.09, 0.02 + math.sin(t) * 0.036),
            0.006, "dark", 3)
    m.lathe([(0.0, 0.048), (0.04, 0.0)], "dark", segs=6, at=(0, y + 0.09, 0.02), d=(0, 1, 0), smooth=False)


# --- Sage Board: open ring -----------------------------------------------------------------------

SQ = 0.72        # the ring is squashed: a board grows out, never up


def _ring(w, ro, ri, z=0.0, sy=SQ, cuts=((-90, 90), (90, 270)), trimmed=True, t=0.024):
    for a0, a1 in cuts:
        arc(w, ro, ri, a0, a1, z=z, t=t, sy=sy, n=max(4, int((a1 - a0) / 20)))
        if trimmed:
            mid = ro - 0.014
            trim(w, ellipse(0, 0, mid, mid * sy, a0, a1, max(4, int((a1 - a0) / 24))), z + t + 0.002, 0.011)


def _spokes(w, ro, sy=SQ):
    """Two short bars from the post to the ring: what holds an open board."""
    for s in (-1, 1):
        bar(w, (s * 0.03, -0.01, -0.07), (s * ro * 0.72, ro * sy * 0.5, -0.02), 0.016)


def sage_board(a):
    w = a.part("back")
    post(w, -0.035)
    for g in GRADES:
        with w.shape(g):
            if g == 0:          # a disc with a small hole
                _spokes(w, 0.07)
                _ring(w, 0.17, 0.05, sy=0.88)
            elif g <= 4:
                ro = [0, 0.185, 0.20, 0.20, 0.205][g]
                ri = ro * 0.58
                _spokes(w, ro - 0.04)
                _ring(w, ro, ri, sy=0.80)
                if g >= 2:      # four square tabs round the ring
                    for ang in (45, 135, 225, 315):
                        c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
                        cx, cy = c * ro, s * ro * 0.80
                        tab = [(cx + c * u - s * v, cy + s * u + c * v) for u, v in
                               ((-0.02, -0.038), (0.06, -0.038), (0.06, 0.038), (-0.02, 0.038))]
                        slab(w, tab, z=0.006, t=0.016, rim=0.016, k=0.01)
                if g >= 3:      # a second ring's segment each side
                    for a0 in (-38, 142):
                        arc(w, 0.29, 0.245, a0, a0 + 76, z=-0.018, t=0.018, sy=0.80, rim=0.018, n=5)
                        trim(w, ellipse(0, 0, 0.275, 0.22, a0 + 6, a0 + 70, 5), 0.004, 0.009)
                        mid = math.radians(a0 + 38)
                        bar(w, (math.cos(mid) * ro * 0.9, math.sin(mid) * ro * 0.72, -0.03),
                            (math.cos(mid) * 0.26, math.sin(mid) * 0.208, -0.03), 0.013)
                if g >= 4:      # two tablets on short arms
                    for s in (-1, 1):
                        bar(w, (s * 0.26, -0.01, -0.03), (s * 0.32, -0.035, -0.02), 0.014)
                        tab = [(s * 0.305, 0.075), (s * 0.385, 0.06), (s * 0.385, -0.11), (s * 0.345, -0.135),
                               (s * 0.305, -0.12)]
                        slab(w, tab, z=-0.005, t=0.018, rim=0.018)
                        for yy in (0.02, -0.03, -0.08):
                            trim(w, [(s * 0.322, yy), (s * 0.368, yy - 0.008)], 0.018, 0.008)
            elif g == 5:        # the ring breaks into four arcs
                _spokes(w, 0.26)
                _ring(w, 0.34, 0.24, sy=0.70, cuts=((12, 72), (108, 168), (192, 252), (288, 348)), t=0.026)
                for s in (-1, 1):
                    slab(w, [(s * 0.29, 0.05), (s * 0.41, 0.0), (s * 0.29, -0.05)], z=-0.012, t=0.016, rim=0.016)
                    bar(w, (s * 0.03, -0.01, -0.07), (s * 0.15, -0.19, -0.02), 0.016)
                    slab(w, [(s * 0.17, -0.05), (s * 0.24, -0.05), (s * 0.24, 0.05), (s * 0.17, 0.05)], z=-0.02, t=0.014,
                         rim=0.014)
            else:               # two rings and eight points
                _spokes(w, 0.22)
                _ring(w, 0.24, 0.165, z=0.012, sy=0.66)
                _ring(w, 0.40, 0.33, z=-0.012, sy=0.62, t=0.022)
                for i in range(8):
                    t = math.radians(45 * i)
                    c, s = math.cos(t), math.sin(t)
                    long_ = 0.11 if i % 2 == 0 else 0.085
                    if abs(s) > 0.99:
                        long_ = 0.06
                    bx, by = c * 0.385, s * 0.385 * 0.62
                    nx, ny = -s, c
                    tip = (bx + c * long_, by + s * long_ * 0.8)
                    slab(w, [(bx + nx * 0.042, by + ny * 0.042), tip, (bx - nx * 0.042, by - ny * 0.042)], z=-0.014,
                         t=0.018, rim=0.016)
                    trim(w, [(bx, by), (bx + c * long_ * 0.6, by + s * long_ * 0.48)], 0.012, 0.012)
                    if i % 2 == 0:
                        bar(w, (c * 0.22, s * 0.145, -0.02), (c * 0.35, s * 0.21, -0.02), 0.014, "edge")


# --- Bulwark Board: broad rounded slab -----------------------------------------------------------

TOP = 0.165      # the slab's top, the same at every grade (the Duskward's brow sits on it)


def _wall(half, bottom, corner=0.05, low=0.0, notch=0.035):
    """A slab's right half from the top centre round to the tail notch."""
    return [(0.0, TOP), (half - corner, TOP), (half - corner * 0.3, TOP - corner * 0.3), (half, TOP - corner),
            (half, bottom + corner + low), (half - (corner + low) * 0.35, bottom + (corner + low) * 0.35),
            (half - corner - low, bottom), (0.075, bottom), (0.055, bottom + notch), (0.0, bottom + notch)]


def _rivets(w, pts, z):
    for x, y in pts:
        for s in (-1, 1):
            w.gem((s * x, y, z), 0.019, 0.014, "edge", segs=4, d=(0, 0, 1))


def bulwark_board(a):
    w = a.part("back")
    post(w, -0.04)
    for g in GRADES:
        with w.shape(g):
            if g == 0:
                p = whole(_wall(0.17, -0.165, 0.045))
                slab(w, p, t=0.025)
                trim(w, grow(p, -0.024), 0.028, 0.012, True)
                _rivets(w, [(0.105, 0.095)], 0.028)
            elif g == 1:
                p = whole(_wall(0.22, -0.18, 0.05, 0.07))
                slab(w, p, t=0.027, k=0.027)
                trim(w, grow(p, -0.03), 0.03, 0.017, True)
                _rivets(w, [(0.13, 0.085)], 0.03)
            elif g in (2, 3):
                mid = whole(_wall(0.17, -0.18, 0.04, 0.05))
                slab(w, mid, t=0.027)
                trim(w, grow(mid, -0.026), 0.03, 0.013, True)
                _rivets(w, [(0.11, 0.095)], 0.03)
                for s in (-1, 1):   # side flaps past a seam; from Delta they wrap forward round the flanks
                    wrap = 0.0 if g == 2 else 34.0
                    turn = Matrix.Translation((s * 0.185, 0, -0.012)) @ Matrix.Rotation(math.radians(s * wrap), 4, "Y")
                    with w.moved(turn):
                        out = 0.09 if g == 2 else 0.135
                        flap = [(0.0, 0.135), (s * (out - 0.025), 0.115), (s * out, 0.07), (s * out, -0.09),
                                (s * (out - 0.04), -0.145), (0.0, -0.165)]
                        slab(w, flap, t=0.022)
                        trim(w, [(s * 0.01, 0.112), (s * (out - 0.03), 0.094), (s * (out - 0.022), -0.08),
                                 (s * 0.012, -0.14)], 0.025, 0.012)
                if g == 3:
                    flat(w, [(-0.028, -0.125), (0.028, -0.125), (0.038, 0.12), (0.0, TOP), (-0.038, 0.12)], 0.042, 0.018)
            elif g == 4:            # a turtle shell of three lames, the top one widest
                lames = [(0.36, TOP, 0.055, -0.01), (0.33, 0.07, -0.065, 0.012), (0.28, -0.05, -0.19, 0.034)]
                for half, y1, y0, z in lames:
                    foot = y0 + (0.025 if y0 < -0.1 else -0.012)
                    right = [(0.0, y1), (half - 0.05, y1), (half - 0.015, y1 - 0.015), (half, y1 - 0.05), (half, y0 + 0.05),
                             (half - 0.015, y0 + 0.015), (half - 0.05, y0), (0.07, y0), (0.05, foot), (0.0, foot)]
                    slab(w, whole(right), z=z, t=0.024, k=0.022)
                    trim2(w, [(0.08, y0 + 0.02), (half - 0.055, y0 + 0.02), (half - 0.026, y0 + 0.05),
                              (half - 0.026, y1 - 0.05)], z + 0.028, 0.011)
                w.tube([(0, TOP - 0.02, 0.02), (0, 0.02, 0.05), (0, -0.14, 0.065)], 0.02, "edge", segs=4, smooth=False)
            elif g == 5:            # corner bastions standing out sideways, the edges straight between them
                p = whole([(0.0, TOP), (0.31, TOP), (0.31, -0.18), (0.075, -0.18), (0.055, -0.145), (0.0, -0.145)])
                slab(w, p, t=0.028, k=0.024)
                trim(w, grow(p, -0.032), 0.032, 0.014, True)
                for cy in (0.095, -0.11):
                    for s in (-1, 1):
                        block = [(s * 0.335 + u, cy + v) for u, v in
                                 ((-0.035, -0.07), (0.035, -0.07), (0.065, -0.04), (0.065, 0.04), (0.035, 0.07),
                                  (-0.035, 0.07), (-0.065, 0.04), (-0.065, -0.04))]
                        slab(w, block, z=0.036, t=0.04, rim=0.02, k=0.022)
                        w.gem((s * 0.335, cy, 0.09), 0.036, 0.03, "dark", segs=4, d=(0, 0, 1))
                flat(w, [(-0.035, -0.08), (0.035, -0.08), (0.045, 0.08), (0.0, 0.12), (-0.045, 0.08)], 0.044, 0.018)
            else:                   # the fortress: three round scallops a side under a second rim
                side = []
                for i in range(3):
                    mid = 0.11 - 0.12 * i
                    side += [(0.41 + 0.05 * math.sin(math.pi * k / 4), mid + 0.06 - 0.03 * k) for k in range(5 if i == 2 else 4)]
                outer = whole([(0.0, TOP + 0.015), (0.37, TOP + 0.015)] + side +
                              [(0.33, -0.205), (0.075, -0.20), (0.055, -0.155), (0.0, -0.155)])
                slab(w, outer, z=-0.012, t=0.022, k=0.022)
                trim(w, grow(outer, -0.026), 0.014, 0.014, True)
                inner = whole(_wall(0.25, -0.14, 0.05, 0.05))
                inner = [(x, y - 0.018 if y > 0.1 else y) for x, y in inner]
                slab(w, inner, z=0.04, t=0.024, rim=0.028, k=0.022)
                trim(w, grow(inner, -0.03), 0.068, 0.016, True)
                flat(w, [(-0.04, -0.09), (0.04, -0.09), (0.055, 0.07), (0.0, 0.125), (-0.055, 0.07)], 0.07, 0.022)
                _rivets(w, [(0.33, 0.11), (0.33, -0.13), (0.16, 0.085)], 0.02)
    m = a.part("mark")              # Duskward: a dark crescent brow over the top
    line = [(math.sin(math.radians(ang)) * 0.15, TOP - 0.05 + math.cos(math.radians(ang)) * 0.11, 0.055) for ang in
            range(-75, 76, 15)]
    m.tube(line, [0.004, 0.014, 0.022, 0.028, 0.032, 0.034, 0.032, 0.028, 0.022, 0.014, 0.004], "grip", segs=6,
           squash=0.7, smooth=False)
    m.tube([(x, y - 0.022, z + 0.012) for x, y, z in line[2:-2]], 0.008, "glow", segs=4, smooth=False)


# --- Catalyst Board: three canisters -------------------------------------------------------------

def _can(w, x, y, ang, length, r, z=0.04, band=True):
    """A capped vessel lying on the slate, its length at `ang` degrees in the board's plane (0 = sideways)."""
    d = (math.cos(math.radians(ang)), math.sin(math.radians(ang)), 0.0)
    at = (x - d[0] * length / 2, y - d[1] * length / 2, z)
    w.lathe([(0.0, r * 0.6), (0.016, r), (length - 0.016, r), (length, r * 0.6)], "metal", segs=8, at=at, d=d, smooth=False)
    for s, rr in ((-0.022, 0.42), (length - 0.004, 0.42)):
        w.lathe([(0.0, r * rr), (0.028, r * rr)], "grip", segs=6, at=(at[0] + d[0] * s, at[1] + d[1] * s, z), d=d,
                smooth=False)
    if band:
        for s in (0.26, 0.66):
            w.lathe([(0.0, r + 0.007), (length * 0.09, r + 0.007)], "dark", segs=8,
                    at=(at[0] + d[0] * length * s, at[1] + d[1] * length * s, z), d=d, smooth=False)


def _plate_back(w, half, h=0.115, z=-0.012):
    p = whole([(0.0, h), (half - 0.04, h), (half, h - 0.045), (half, -h + 0.045), (half - 0.04, -h), (0.075, -h),
               (0.055, -h + 0.035), (0.0, -h + 0.035)])
    slab(w, p, z=z, t=0.016)
    trim(w, grow(p, -0.02), z + 0.018, 0.009, True)


def _pipe(w, pts, r=0.017, slot="edge"):
    for s in (-1, 1):
        w.tube([(s * x, y, z) for x, y, z in pts], r, slot, segs=5, smooth=False)


def _sphere(w, c, r):
    w.ball(c, r, "metal", segs=10, smooth=False)
    w.tube([(c[0] + math.cos(t) * (r + 0.006), c[1] + math.sin(t) * (r + 0.006), c[2]) for t in
            [2 * math.pi * i / 10 for i in range(10)]], 0.012, "dark", segs=4, closed=True, smooth=False)
    w.gem((c[0], c[1], c[2] + r), r * 0.34, r * 0.28, "edge", segs=6, d=(0, 0, 1))


def catalyst_board(a):
    w = a.part("back")
    post(w, -0.03)
    for g in GRADES:
        with w.shape(g):
            if g == 0:
                _plate_back(w, 0.17, 0.10)
                _can(w, 0.0, 0.01, 0, 0.27, 0.062)
            elif g in (1, 2):
                _plate_back(w, 0.20)
                _can(w, 0.0, 0.085, 0, 0.18, 0.058)
                for s in (-1, 1):
                    _can(w, s * 0.195, -0.065, s * 58, 0.15, 0.054)
                if g == 2:
                    _pipe(w, [(0.09, 0.085, 0.03), (0.20, 0.11, 0.035), (0.265, 0.05, 0.04), (0.26, -0.03, 0.04),
                              (0.17, -0.07, 0.04)], 0.021)
            elif g == 3:
                _plate_back(w, 0.15)
                _can(w, 0.0, 0.09, 0, 0.18, 0.058)
                for s in (-1, 1):   # the outer canisters splay like petals
                    _can(w, s * 0.215, -0.065, -s * 22, 0.19, 0.06)
                _pipe(w, [(0.09, 0.09, 0.03), (0.22, 0.105, 0.035), (0.29, 0.045, 0.04), (0.27, -0.06, 0.03)], 0.019)
            elif g == 4:            # five vessels round one sphere
                _plate_back(w, 0.17, 0.12)
                _sphere(w, (0.0, 0.015, 0.055), 0.095)
                for s in (-1, 1):
                    _can(w, s * 0.20, 0.08, s * 28, 0.15, 0.048)
                    _can(w, s * 0.23, -0.085, -s * 30, 0.17, 0.052)
                _pipe(w, [(0.07, 0.06, 0.04), (0.13, 0.115, 0.04), (0.18, 0.08, 0.04)])
                _pipe(w, [(0.08, -0.03, 0.04), (0.15, -0.075, 0.04), (0.20, -0.08, 0.04)])
                _pipe(w, [(0.24, 0.07, 0.03), (0.31, 0.0, 0.03), (0.27, -0.07, 0.03)])
            elif g == 5:            # a thick eight-sided pipe round the sphere
                _plate_back(w, 0.15, 0.10, -0.03)
                _sphere(w, (0.0, 0.0, 0.06), 0.10)
                ring = [(math.cos(t) * 0.33, math.sin(t) * 0.20, 0.015) for t in
                        [math.pi / 8 + math.pi / 4 * i for i in range(8)]]
                w.tube(ring, 0.035, "edge", segs=6, closed=True, smooth=False)
                for s in (-1, 1):
                    _can(w, s * 0.33, 0.0, 90, 0.21, 0.07, z=0.03)
                    _pipe(w, [(0.08, 0.04, 0.05), (0.18, 0.15, 0.03)], 0.026, "grip")
                    _pipe(w, [(0.08, -0.04, 0.05), (0.18, -0.15, 0.03)], 0.026, "grip")
            else:                   # an orrery: two rings and six flasks
                _sphere(w, (0.0, 0.0, 0.07), 0.095)
                for rx, ry, z in ((0.20, 0.15, 0.045), (0.29, 0.105, 0.015)):
                    w.tube([(x, y, z) for x, y in ellipse(0, 0, rx, ry, 0, 342, 19)], 0.024, "dark", segs=4, closed=True,
                           smooth=False)
                for ang in (0, 42, 138, 180, 222, 318):
                    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
                    cx, cy = c * 0.365, s * 0.25
                    dirn = math.degrees(math.atan2(cy, cx))
                    _can(w, cx, cy, dirn, 0.11, 0.065, z=0.0, band=False)
                    w.gem((cx + c * 0.088, cy + s * 0.07, 0.0), 0.028, 0.04, "dark", segs=5, d=(c, s, 0))
                    bar(w, (c * 0.08, s * 0.06, 0.03), (c * 0.31, s * 0.205, 0.0), 0.028, "edge", 5)


# --- Siege Board: anvil with side rams -----------------------------------------------------------

def _anvil(w, half, top=0.14, bottom=-0.165, waist=0.10):
    p = whole([(0.0, top), (half, top), (half, top - 0.06), (waist + 0.03, top - 0.095), (waist, -0.02),
               (waist + 0.045, bottom + 0.045), (waist + 0.045, bottom), (0.075, bottom), (0.055, bottom + 0.035),
               (0.0, bottom + 0.035)])
    slab(w, p, t=0.042, k=0.022)
    trim2(w, [(0.0, top - 0.03), (half - 0.028, top - 0.03), (half - 0.028, top - 0.05)], 0.047, 0.013)
    flat(w, [(-0.055, -0.03), (0.055, -0.03), (0.045, 0.035), (-0.045, 0.035)], 0.048, 0.01, "grip", "grip", 0.008)


def _ram(w, y, reach, r=0.04, head=0.0, root=0.08):
    """A square ram out of each side, pointing sideways."""
    for s in (-1, 1):
        w.lathe([(0.0, r), (reach - root, r)], "metal", segs=4, at=(s * root, y, -0.005), d=(s, 0, 0), smooth=False,
                phase=math.pi / 4)
        w.lathe([(0.0, r + 0.009), (0.022, r + 0.009)], "dark", segs=4, at=(s * (reach - 0.045), y, -0.005), d=(s, 0, 0),
                smooth=False, phase=math.pi / 4)
        if head:
            block = [(s * (reach - 0.012), y - head), (s * (reach + 0.035), y - head), (s * (reach + 0.035), y + head),
                     (s * (reach - 0.012), y + head)]
            flat(w, block, -0.005, 0.045, "metal", "edge", 0.016)


def _wheel(w, x, y, r=0.085):
    pts = []
    for i in range(16):
        t = 2 * math.pi * i / 16
        rr = r + (0.035 if i % 2 == 0 else 0.0)
        pts.append((x + math.cos(t - 0.14) * rr, y + math.sin(t - 0.14) * rr))
        pts.append((x + math.cos(t + 0.14) * rr, y + math.sin(t + 0.14) * rr))
    slab(w, pts, z=0.03, t=0.022, rim=0.0, k=0.01, edge="edge")
    w.lathe([(0.0, r * 0.55), (0.028, r * 0.4)], "dark", segs=8, at=(x, y, 0.05), d=(0, 0, 1), smooth=False)


def siege_board(a):
    w = a.part("back")
    post(w, -0.045)
    for g in GRADES:
        with w.shape(g):
            if g == 0:
                _anvil(w, 0.18, waist=0.11)
            elif g == 1:
                _anvil(w, 0.17)
                _ram(w, -0.02, 0.235, 0.046)
            elif g == 2:
                _anvil(w, 0.18)
                _ram(w, -0.02, 0.23, 0.04, head=0.08)
            elif g == 3:
                _anvil(w, 0.19)
                _ram(w, 0.035, 0.28, 0.036, head=0.05)
                _ram(w, -0.085, 0.28, 0.036, head=0.05)
            elif g == 4:
                _anvil(w, 0.20)
                _ram(w, 0.035, 0.29, 0.036, head=0.05)
                _ram(w, -0.07, 0.25, 0.032)
                for s in (-1, 1):
                    _wheel(w, s * 0.235, -0.13)
            elif g == 5:
                _anvil(w, 0.22)
                _ram(w, 0.04, 0.345, 0.04, head=0.065)
                for s in (-1, 1):
                    _wheel(w, s * 0.23, -0.115)
                    # a pile anchor driven down and back
                    w.tube([(s * 0.33, 0.0, 0.0), (s * 0.355, -0.13, 0.045), (s * 0.37, -0.20, 0.08)], [0.032, 0.032, 0.028],
                           "grip", segs=6, smooth=False)
                    w.spike((s * 0.37, -0.19, 0.075), (s * 0.395, -0.30, 0.135), 0.046, "edge", segs=4)
            else:                   # two great hammers out sideways on an anvil spine
                _anvil(w, 0.21, 0.155, -0.18, 0.11)
                for s in (-1, 1):
                    bar(w, (s * 0.09, -0.02, -0.005), (s * 0.34, -0.02, -0.005), 0.065, "grip", 6)
                    w.lathe([(0.0, 0.078), (0.03, 0.078)], "dark", segs=6, at=(s * 0.21, -0.02, -0.005), d=(s, 0, 0),
                            smooth=False)
                    head = [(s * x, y) for x, y in
                            ((0.28, 0.17), (0.49, 0.17), (0.49, 0.10), (0.45, 0.04), (0.45, -0.09), (0.49, -0.15),
                             (0.49, -0.22), (0.28, -0.22), (0.28, -0.15), (0.32, -0.09), (0.32, 0.04), (0.28, 0.10))]
                    slab(w, head, z=0.0, t=0.055, rim=0.022, k=0.024)
                    for y in (0.115, -0.165):       # two cross bands
                        trim(w, [(s * 0.295, y), (s * 0.475, y)], 0.062, 0.022)
                flat(w, [(-0.03, -0.12), (0.03, -0.12), (0.04, 0.08), (0.0, 0.13), (-0.04, 0.08)], 0.062, 0.018)


# --- Longsight Board: one long diagonal rail -----------------------------------------------------

ANGLE = 22.0     # shallow enough that the longest rail stays under the shoulders


def _turn(ang=ANGLE):
    return Matrix.Rotation(math.radians(ang), 4, "Z")


def _rail(w, length, off=0.0, half=0.034, z=0.012, cut=True):
    h = length / 2
    p = [(-h, off - half + 0.012), (-h + 0.012, off - half), (h - 0.05, off - half), (h, off - half * 0.3),
         (h, off + half * 0.3), (h - 0.05, off + half), (-h + 0.012, off + half), (-h, off + half - 0.012)]
    slab(w, p, z=z, t=0.022, rim=0.02, k=0.012)
    if cut:
        flat(w, [(-h + 0.05, off - 0.008), (h - 0.07, off - 0.008), (h - 0.07, off + 0.008), (-h + 0.05, off + 0.008)],
             z + 0.024, 0.005, "grip", "grip", 0.004)


def _lens(w, x, y, r, depth=0.06, z=0.03):
    """A lens drum facing the viewer."""
    w.lathe([(0.0, r), (depth, r), (depth + 0.014, r * 0.82)], "metal", segs=10, at=(x, y, z - 0.02), d=(0, 0, 1),
            smooth=False)
    w.tube([(x + math.cos(t) * r * 0.86, y + math.sin(t) * r * 0.86, z + depth - 0.006) for t in
            [2 * math.pi * i / 10 for i in range(10)]], 0.012, "dark", segs=4, closed=True, smooth=False)
    w.lathe([(0.0, r * 0.62), (0.012, r * 0.4)], "grip", segs=10, at=(x, y, z + depth - 0.004), d=(0, 0, 1), smooth=False)


def _weight(w, x, r=0.052):
    w.lathe([(0.0, r * 0.7), (0.016, r), (0.075, r), (0.09, r * 0.7)], "metal", segs=8, at=(x - 0.045, 0, 0.012),
            d=(1, 0, 0), smooth=False)
    w.lathe([(0.0, r + 0.007), (0.02, r + 0.007)], "dark", segs=8, at=(x - 0.01, 0, 0.012), d=(1, 0, 0), smooth=False)


def _bipod(w, x, spread=0.16):
    for s in (-1, 1):
        bar(w, (x, 0, 0.0), (x - 0.07, s * spread, -0.01), 0.017, "edge", 5)
        w.gem((x - 0.07, s * spread, -0.01), 0.03, 0.026, "grip", segs=5)


def longsight_board(a):
    w = a.part("back")
    post(w, -0.02)
    lengths = [0.52, 0.58, 0.64, 0.70, 0.76, 0.82, 0.90]
    for g in GRADES:
        h = lengths[g] / 2
        with w.shape(g):
            with w.moved(_turn()):
                if g < 4:
                    _rail(w, lengths[g], half=0.036 + 0.002 * g)
                    flat(w, [(-0.09, -0.07), (0.07, -0.07), (0.09, -0.02), (-0.11, -0.02)], 0.0, 0.016)
                    trim(w, [(-h + 0.04, 0.026 + 0.002 * g), (h - 0.08, 0.026 + 0.002 * g)], 0.038, 0.008)
                else:               # a second rail and the slot between
                    gap = 0.05
                    _rail(w, lengths[g], gap)
                    _rail(w, lengths[g] - 0.10, -gap, cut=False)
                    trim(w, [(-h + 0.06, gap + 0.027), (h - 0.08, gap + 0.027)], 0.037, 0.009)
                    for x in (-h * 0.55, 0.0, h * 0.45):
                        bar(w, (x, -gap, 0.0), (x, gap, 0.0), 0.018)
                if g >= 1 and g < 6:
                    _lens(w, h - 0.05, 0.03 if g < 4 else 0.05, 0.062 if g < 3 else 0.07)
                if g >= 2:
                    _weight(w, -h + 0.02, 0.05 + 0.003 * g)
                if g >= 3:
                    _bipod(w, -h + 0.10, 0.14 if g < 5 else 0.17)
                if g == 5:          # three stabiliser vanes at the upper tip
                    for base, tip in (((h - 0.14, 0.09), (h - 0.17, 0.21)), ((h - 0.14, -0.07), (h - 0.17, -0.19)),
                                      ((h - 0.01, 0.05), (h + 0.07, 0.13))):
                        d = (tip[0] - base[0], tip[1] - base[1])
                        n = math.hypot(*d)
                        nx, ny = -d[1] / n * 0.04, d[0] / n * 0.04
                        vane = [(base[0] + nx, base[1] + ny), tip, (base[0] - nx, base[1] - ny)]
                        slab(w, vane, z=0.0, t=0.012, rim=0.014, k=0.008)
                if g == 6:          # stacked lens rings and a crossbar: a long off-centre X
                    for x, r in ((h - 0.06, 0.085), (h - 0.17, 0.066), (h - 0.26, 0.05)):
                        _lens(w, x, 0.04, r, 0.05 + (x - h + 0.26) * 0.25)
                    w.tube([(h + 0.015, 0.0, 0.03), (h + 0.07, 0.0, 0.03)], [0.035, 0.006], "edge", segs=4, smooth=False)
            if g == 6:
                with w.moved(Matrix.Translation((0.07, 0.035, 0)) @ _turn(-30)):
                    _rail(w, 0.54, half=0.026, z=-0.016, cut=False)
                    trim(w, [(-0.25, 0.0), (0.22, 0.0)], 0.008, 0.01)
                    for x in (-0.27, 0.27):
                        w.gem((x, 0, -0.016), 0.048, 0.045, "dark", segs=4, d=(1, 0, 0))


# The half-width each grade must reach, Alpha to Omega, so that it shows past the tail; and what each is modelled at.
# The Longsight's rail lengths carry its own ladder.
LADDER = [0.23, 0.26, 0.29, 0.33, 0.36, 0.40, 0.46]
MODELLED = {
    "scout_board": [0.17, 0.22, 0.22, 0.31, 0.34, 0.42, 0.48],
    "sage_board": [0.17, 0.19, 0.25, 0.29, 0.39, 0.41, 0.46],
    "bulwark_board": [0.17, 0.22, 0.28, 0.32, 0.36, 0.40, 0.46],
    "catalyst_board": [0.17, 0.27, 0.28, 0.31, 0.33, 0.40, 0.46],
    "siege_board": [0.18, 0.235, 0.27, 0.32, 0.33, 0.40, 0.49],
}


def spread(builder):
    """Widens (never narrows, never heightens) each grade's silhouette to the ladder."""
    def build(a):
        builder(a)
        w = a.part("back")
        scale = [max(1.0, want / have) for want, have in zip(LADDER, MODELLED[builder.__name__])]
        done = set()
        for f in w.bm.faces:
            _, lo, hi = bw.slot_tag(bw.SLOTS[f.material_index])
            if lo == hi:
                for v in f.verts:
                    if v not in done:
                        done.add(v)
                        v.co.x *= scale[lo]
    build.__name__ = builder.__name__
    return build


BUILDERS = {f.__name__: f for f in (spread(scout_board), spread(sage_board), spread(bulwark_board), spread(catalyst_board),
                                    spread(siege_board), longsight_board)}


if __name__ == "__main__":
    kit.main(BUILDERS, sys.argv[1:], BUDGET)
