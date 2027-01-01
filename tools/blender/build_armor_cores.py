"""The six Armor Cores (docs/art/armor.md, "Carapace"): art/armor/<family>.glb, a silhouette at every grade.

    python build_armor_cores.py [id ...]          # with Blender's Python module (pip install bpy)

A core is a pair of smooth domed pauldrons (`shoulder`, with a lower lame on the arm, `cap`) and a collar yoke fitted
to each form (`chest__<form>`). All six share the pauldron's build; each carries its family's own shape on it.
See armor_kit.py for the spaces the parts are modelled in.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import armor_kit as kit  # noqa: E402 (bpy first, inside)
from armor_kit import both  # noqa: E402

BUDGET = 8500     # both pauldrons counted (one wearer on screen; draws are what cost, not these)
# The pauldron grows in three sizes; between them each grade adds a part of its own.
STAGES = [(0, 1, 0.94), (2, 3, 1.03), (4, 6, 1.12)]
OMEGA = 6


def main_st(s, dx=0.0, dy=0.0, a0=-46, a1=108, back=0.17, lift=0.015):
    """The main plate's stations: a rounded front swelling over the shoulder, drawn out to the back."""
    r = 0.150 * s
    return [(-0.125 * s, dx - 0.01, dy - 0.012, r * 0.42, a0 + 22, a1 - 16),
            (-0.062 * s, dx - 0.01, dy - 0.006, r * 0.93, a0 + 4, a1),
            (0.040 * s, dx, dy, r * 1.02, a0, a1 + 4),
            (back * s * 0.72, dx + 0.018, dy + lift * 0.5, r * 0.82, a0 + 6, a1 - 4),
            (back * s, dx + 0.035, dy + lift, r * 0.34, a0 + 24, a1 - 22)]


def under_st(s, dx=0.035, dy=-0.085):
    """The lower lame, on the arm."""
    r = 0.122 * s
    return [(-0.095 * s, dx, dy, r * 0.55, 28, 104),
            (-0.045 * s, dx, dy, r * 0.96, 16, 118),
            (0.045 * s, dx + 0.004, dy, r, 14, 122),
            (0.115 * s, dx + 0.008, dy + 0.004, r * 0.55, 30, 108)]


def pads(a, square=1.0, main=None, under=(1, 6), under_kw=None, line=True, extra_under=None):
    """The shared pauldron: a dark liner, one large plate rimmed in the grade's trim, its inlay line, and a lower lame."""
    w = a.part("shoulder")
    c = a.part("cap")
    for lo, hi, s in STAGES:
        st = main(s) if main else main_st(s)
        with w.shape(lo, hi):
            w.dome(st, pipe="dark", pr=0.0095, square=square, nu=11, nv=8, thick=0.024)
            if line:
                w.dome_line(st, 0.40, r=0.0065 if hi < 4 else 0.0085, square=square, u0=1 if hi < 2 else 0)
    for lo, hi, s in STAGES:
        lo2, hi2 = max(lo, under[0]), min(hi, under[1])
        if lo2 <= hi2:
            with c.shape(lo2, hi2):
                c.dome(under_st(s, **(under_kw or {})), pipe="edge", square=square)
    if extra_under:
        extra_under(c)


def yoke(a, line_from=3, flank_from=2, tail_from=7, points=0):
    """The collar and chest yoke, fitted to each form; flank bands from Gamma, a second pair from Zeta."""
    for form in kit.FORMS:
        w = a.part("chest", form)
        b = w.body
        S, H = b.S, b.H
        top = [(-168, S - 0.085), (-105, S + 0.025), (0, S + 0.055), (105, S + 0.025), (168, S - 0.085)]
        bot = [(-160, S - 0.16), (-105, S - 0.05), (0, S - 0.025), (105, S - 0.05), (160, S - 0.16)]
        w.shell(top, bot, off=0.022, bulge=0.018, pipe="edge", pr=0.0075, nu=23)
        with w.tier(line_from):
            w.shell_line(top, bot, 0.55, off=0.022, bulge=0.018, u0=0.2, u1=0.8)
        for j, (grade, dy) in enumerate(((flank_from, 0.0), (5, -0.062))):
            with w.tier(grade):
                for s in (-1, 1):
                    t = [(s * 72, H * (0.662 + dy)), (s * 120, H * (0.648 + dy)), (s * 166, H * (0.622 + dy))]
                    o = [(s * 72, H * (0.600 + dy)), (s * 120, H * (0.596 + dy)), (s * 166, H * (0.604 + dy))]
                    w.shell(t, o, off=0.022 - 0.006 * j, bulge=0.012, pipe="edge" if j else "dark", nu=8, nv=4)
        if tail_from <= OMEGA:
            with w.tier(tail_from):
                for s in (-1, 1):
                    t = [(s * 60, H * 0.68), (s * 28, H * 0.60), (s * 16, H * 0.50)]
                    o = [(s * 84, H * 0.64), (s * 48, H * 0.565), (s * 17, H * 0.495)]
                    w.shell(t, o, off=0.04, bulge=0.012, pipe="edge", nu=9, nv=4)


def sweep(w, pts, widths, up=(0.4, 1, 0), t=0.014, slot="metal", line=False, n=11):
    """A smooth free blade: a lens-section ribbon along a spine, edged, optionally with an inlay line."""
    path = [kit.Vector(p) for p in kit.cr(pts, n)]
    ws = [v[0] for v in kit.cr([(v, 0) for v in widths], n)]
    up = kit.Vector(up).normalized()
    rings, lead, trail, mid = [], [], [], []
    for i, p in enumerate(path):
        d = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        side = d.cross(up).normalized()
        u = side.cross(d).normalized()
        wd = max(ws[i], 0.003)
        th = t * min(1.0, wd / 0.03)
        rings.append([p + side * wd, p + u * th, p - side * wd, p - u * th])
        lead.append(p + side * wd)
        trail.append(p - side * wd)
        mid.append(p + u * (th + 0.003))
    w.grid(rings, slot, closed=True)
    w.cord(lead, 0.0065, "edge", taper=True)
    w.cord(trail, 0.0065, "edge", taper=True)
    if line:
        w.cord(mid[1:-2], 0.006, "glow", taper=True)


# --- Bark Plate: squared, stacked ledges -------------------------------------------------------------

def bark_plate(a):
    pads(a, square=0.55, under=(1, 6))
    yoke(a)
    w = a.part("shoulder")
    c = a.part("cap")
    with c.tier(3):   # a second ledge down the arm
        c.dome(under_st(0.9, 0.05, -0.15), pipe="edge", square=0.55)
    with w.tier(2):   # a raised top ledge
        st = main_st(0.70, 0.012, 0.085, -30, 72)
        w.dome(st, pipe="edge", square=0.5)
    with w.tier(4):   # square pegs on its outer corners
        for z in (-0.05, 0.06):
            sweep(w, [(0.11, 0.15, z), (0.16, 0.19, z), (0.19, 0.22, z + 0.01)], [0.026, 0.024, 0.022], t=0.022)
    with w.tier(5):   # the third ledge
        w.dome(main_st(0.46, 0.02, 0.155, -28, 66), slot="metal", pipe="dark", square=0.5)
    with w.tier(6):   # a crown of squared fins
        for i, (y, z) in enumerate(((0.20, -0.04), (0.24, 0.05), (0.22, 0.13))):
            sweep(w, [(0.02, y - 0.02, z), (0.05, y + 0.07, z + 0.05), (0.07, y + 0.11, z + 0.12)],
                  [0.036, 0.032, 0.014], up=(1, 0.3, 0), t=0.018, line=i == 1)


# --- Tide Mail: round shells cascading ---------------------------------------------------------------

def tide_mail(a):
    def dome(s):
        return main_st(s * 1.03, 0.0, 0.0, -52, 116, 0.135, -0.012)
    pads(a, main=dome, under=(1, 6), under_kw={"dx": 0.048, "dy": -0.095})
    yoke(a)
    w = a.part("shoulder")
    c = a.part("cap")
    for i, grade in enumerate((2, 4)):     # more shells down the arm
        with c.tier(grade):
            c.dome(under_st(0.92 - 0.14 * i, 0.062 + 0.012 * i, -0.16 - 0.062 * i), pipe="edge")
    with w.tier(3):   # a side fin
        sweep(w, [(0.11, 0.06, 0.0), (0.20, 0.075, 0.07), (0.27, 0.07, 0.17)], [0.04, 0.036, 0.003], up=(0, 1, 0.1), line=True)
    with w.shape(5, 5):   # a wave crest curling outward
        sweep(w, [(0.0, 0.13, -0.06), (0.06, 0.23, 0.02), (0.15, 0.24, 0.08), (0.20, 0.17, 0.10)],
              [0.03, 0.055, 0.038, 0.003], up=(0.2, 1, 0), t=0.018, line=True)
    with w.shape(6):      # the great breaker
        sweep(w, [(-0.02, 0.13, -0.08), (0.05, 0.31, 0.02), (0.21, 0.33, 0.11), (0.30, 0.22, 0.15), (0.25, 0.13, 0.13)],
              [0.035, 0.085, 0.066, 0.03, 0.003], up=(0.2, 1, 0), t=0.022, line=True, n=14)
        sweep(w, [(0.06, 0.12, 0.03), (0.15, 0.20, 0.17), (0.25, 0.16, 0.25)], [0.04, 0.035, 0.003], up=(0.3, 1, 0))


# --- Cinder Coat: backswept flame tongues ------------------------------------------------------------

def cinder_coat(a):
    def dome(s):
        return main_st(s * 0.98, 0.0, 0.0, -44, 104, 0.23, 0.05)
    pads(a, main=dome)
    yoke(a, tail_from=4)
    w = a.part("shoulder")
    tongues = [  # grade, root, mid, tip, width
        (1, (0.07, 0.08, 0.04), (0.14, 0.10, 0.17), (0.17, 0.15, 0.31), 0.045),
        (2, (0.10, 0.01, 0.03), (0.17, 0.0, 0.16), (0.20, 0.03, 0.29), 0.036),
        (3, (0.03, 0.12, 0.02), (0.07, 0.19, 0.14), (0.09, 0.28, 0.27), 0.036),
        (5, (0.08, 0.10, -0.03), (0.22, 0.17, 0.11), (0.29, 0.29, 0.30), 0.038),
    ]
    for grade, root, mid, tip, wd in tongues:
        with w.tier(grade):
            sweep(w, [root, mid, tip], [wd, wd * 0.85, 0.002], up=(0.5, 1, 0), line=grade == 1)
    with w.tier(6):
        sweep(w, [(0.05, 0.12, -0.05), (0.14, 0.27, 0.12), (0.19, 0.36, 0.34), (0.21, 0.52, 0.47)],
              [0.05, 0.055, 0.03, 0.002], up=(0.8, 0.6, 0), line=True, n=14)
        sweep(w, [(0.11, -0.04, 0.0), (0.22, -0.07, 0.17), (0.28, -0.04, 0.34)], [0.035, 0.03, 0.002], up=(1, 0.6, 0))


# --- Storm Harness: forks, up and out ----------------------------------------------------------------

def storm_harness(a):
    pads(a)
    yoke(a)
    w = a.part("shoulder")

    def prong(pts, r=0.032, line=False):
        sweep(w, pts, [r * 1.5, r * 1.2, 0.002], up=(-0.6, 0.6, -0.4), t=0.03, line=line)
    with w.shape(0, 0):
        prong([(0.07, 0.10, 0.02), (0.14, 0.18, 0.05), (0.18, 0.25, 0.09)])
    with w.shape(1, 4):   # forked
        prong([(0.07, 0.10, 0.02), (0.16, 0.22, 0.05), (0.21, 0.33, 0.12)], 0.036, True)
        prong([(0.11, 0.15, 0.03), (0.22, 0.18, 0.06), (0.31, 0.20, 0.12)], 0.026)
    with w.tier(2):       # a swept root fin
        prong([(0.03, 0.12, 0.05), (0.06, 0.17, 0.16), (0.08, 0.19, 0.27)])
    with w.tier(3):       # the second fork, outward
        prong([(0.13, 0.04, -0.02), (0.24, 0.07, 0.0), (0.33, 0.06, 0.07)], 0.028)
        prong([(0.21, 0.06, -0.01), (0.27, 0.13, -0.01), (0.33, 0.17, 0.04)], 0.018)
    with w.shape(5, 5):   # the forks joined by an arched bridge
        prong([(0.07, 0.10, 0.02), (0.17, 0.27, 0.05), (0.24, 0.40, 0.14)], 0.04, True)
        sweep(w, [(0.19, 0.31, 0.09), (0.30, 0.31, 0.12), (0.33, 0.22, 0.12)], [0.018, 0.022, 0.018], up=(1, 1, 0), t=0.012)
        prong([(0.11, 0.15, 0.03), (0.24, 0.19, 0.07), (0.36, 0.21, 0.15)], 0.028)
    with w.shape(6):      # a burst of three
        prong([(0.06, 0.11, 0.02), (0.12, 0.31, 0.06), (0.15, 0.47, 0.17)], 0.046, True)
        prong([(0.09, 0.13, 0.03), (0.25, 0.28, 0.08), (0.37, 0.38, 0.19)], 0.042, True)
        prong([(0.12, 0.10, 0.03), (0.29, 0.14, 0.09), (0.45, 0.14, 0.19)], 0.036, True)


# --- Gloam Shroud: peaked hood, hanging points -------------------------------------------------------

def gloam_shroud(a):
    def hood(s):
        st = main_st(s, 0.0, 0.0, -50, 104)
        st[2] = (st[2][0], st[2][1], st[2][2] + 0.035 * s, st[2][3] * 0.9, st[2][4], st[2][5])
        return st
    pads(a, main=hood, under=(9, 9))
    yoke(a)
    w = a.part("shoulder")
    c = a.part("cap")

    def point(z, length, x=0.13, wd=0.05, grade=0, y=-0.02):
        with c.tier(grade):
            sweep(c, [(x - 0.02, y, z), (x + 0.05, y - length * 0.5, z + 0.015), (x + 0.06, y - length, z + 0.04)],
                  [wd, wd * 0.6, 0.002], up=(1, 0.25, 0), t=0.011)
    point(0.0, 0.15)
    point(0.085, 0.12, 0.12, 0.04, 1)
    point(-0.075, 0.11, 0.115, 0.036, 1)
    point(0.0, 0.25, 0.15, 0.04, 3, -0.07)
    point(0.07, 0.21, 0.13, 0.032, 3, -0.07)
    with w.shape(2, 4):   # the hood's peak
        sweep(w, [(0.0, 0.15, -0.02), (0.06, 0.24, 0.05), (0.13, 0.24, 0.15)], [0.045, 0.03, 0.002], up=(0.3, 1, 0), line=True)
    with w.tier(5):       # two curved thorns
        sweep(w, [(0.02, 0.14, -0.04), (0.10, 0.30, 0.0), (0.24, 0.31, 0.08)], [0.038, 0.026, 0.002], up=(0.3, 1, 0), line=True)
        sweep(w, [(0.0, 0.12, 0.06), (0.05, 0.23, 0.17), (0.13, 0.24, 0.31)], [0.032, 0.022, 0.002], up=(0.3, 1, 0))
    with w.tier(6):       # the mantle: long points swept back like a torn wing
        for i, (x, y, reach) in enumerate(((0.10, 0.06, 0.42), (0.13, -0.01, 0.36), (0.07, 0.11, 0.38))):
            sweep(w, [(x, y, 0.03), (x + 0.11, y - 0.01 - 0.02 * i, 0.2), (x + 0.17, y - 0.08 - 0.03 * i, reach)],
                  [0.042, 0.03, 0.002], up=(0.4, 1, 0), t=0.01, line=i == 0)


# --- Bloodrust Cage: open arches with holes through --------------------------------------------------

def bloodrust_cage(a):
    def rib(w, z, s, lift=0.0, reach=112, slot="metal", wide=0.030, pipe="edge"):
        r = 0.152 * s
        st = [(z - wide / 2, 0.0, lift - 0.004, r * 0.96, -44, reach), (z, 0.0, lift, r, -48, reach + 4),
              (z + wide / 2, 0.004, lift - 0.004, r * 0.96, -44, reach)]
        w.dome(st, slot=slot, pipe=pipe, pr=0.0075, nu=4, nv=9, thick=0.024)
    w = a.part("shoulder")
    c = a.part("cap")
    for lo, hi, s in STAGES:
        with w.shape(lo, hi):
            w.dome(under_st(s * 0.98, -0.005, -0.03), pipe="dark", pr=0.009)
            rib(w, -0.07 * s, s * 0.94, pipe="dark")
            rib(w, 0.055 * s, s * 1.04, pipe="dark")
            w.cord([(0.0, 0.152 * s * 1.0, -0.085 * s), (0.0, 0.17 * s, 0.0), (0.0, 0.16 * s, 0.07 * s),
                    (0.02, 0.13 * s, 0.15 * s)], 0.012, "glow" if hi > 1 else "edge", taper=True, segs=4)
    for lo, hi, s in STAGES:
        with c.shape(lo, hi):
            c.dome(under_st(s * 0.94, 0.04, -0.095), pipe="edge")
    with w.tier(2):
        rib(w, 0.155, 0.90)
    with w.tier(3):       # an outer hoop over the ribs
        rib(w, -0.005, 1.22, 0.015, 92, wide=0.022, pipe="dark")
    with w.tier(4):       # studs along the crest
        for z in (-0.08, 0.02, 0.12):
            w.spike((0.0, 0.165, z), (0.01, 0.23, z + 0.02), 0.024, "dark", segs=5)
    with w.tier(5):       # spikes radiating out
        for z in (-0.07, 0.04, 0.14):
            w.spike((0.14, 0.04, z), (0.27, 0.08, z + 0.03), 0.026, "edge", segs=5)
    with w.tier(6):       # the crown
        for i, z in enumerate((-0.09, 0.0, 0.09, 0.17)):
            sweep(w, [(0.05, 0.17, z), (0.09, 0.27, z + 0.04), (0.11, 0.34 - 0.02 * i, z + 0.12)],
                  [0.024, 0.018, 0.002], up=(1, 0.3, 0), t=0.014, line=i == 1)
    yoke(a)


# --- Deep gear's one mark (the lantern layer) ----------------------------------------------------------

def _lampwright_mark(a):
    """Lampwright Plate: a small lantern on the left pauldron's crest."""
    w = a.part("mark_l")
    at = (0.02, 0.19, 0.0)
    w.lathe([(0.0, 0.03), (0.012, 0.038), (0.022, 0.03)], "dark", segs=6, at=at, d=(0, 1, 0), smooth=False)
    w.gem((at[0], at[1] + 0.065, at[2]), 0.032, 0.045, "glow", segs=6)
    w.lathe([(0.0, 0.034), (0.03, 0.004)], "dark", segs=6, at=(at[0], at[1] + 0.105, at[2]), d=(0, 1, 0), smooth=False)


def _hushglass_mark(a):
    """Hushglass Mail: a dark glass disc standing on the right pauldron."""
    w = a.part("mark_r")
    w.lathe([(-0.012, 0.0), (-0.008, 0.066), (0.008, 0.066), (0.012, 0.0)], "grip", segs=10, at=(0.03, 0.225, 0.0),
            d=(1, 0, 0), smooth=False)
    w.tube([(0.03, 0.225 + math.sin(t) * 0.07, math.cos(t) * 0.07) for t in [2 * math.pi * i / 12 for i in range(12)]],
           0.009, "edge", segs=4, closed=True)
    w.spike((0.03, 0.12, 0.0), (0.03, 0.165, 0.0), 0.018, "dark", segs=5, r2=0.012)


def with_mark(builder, mark):
    def built(a):
        builder(a)
        mark(a)
    built.__name__ = builder.__name__
    return built


BUILDERS = {f.__name__: f for f in (bark_plate, tide_mail, cinder_coat, storm_harness, gloam_shroud, bloodrust_cage)}
BUILDERS["bark_plate"] = with_mark(bark_plate, _lampwright_mark)
BUILDERS["tide_mail"] = with_mark(tide_mail, _hushglass_mark)


if __name__ == "__main__":
    kit.main(BUILDERS, sys.argv[1:], BUDGET)
