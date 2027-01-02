"""The boss Mythics' own models (docs/PLAN-boss-mythics.md "Looks"; skill item-economy): art/weapons/mythic/<id>.glb and
art/armor/mythic/<id>.glb, <id> being the piece's row in scripts/items/boss_mythics.gd.

    python build_mythics.py [id ...] [--peek out.png]     # with Blender's Python module (pip install bpy)

One strong silhouette a piece, made from a part of its boss or its arena, that could not pass for its family's. It keeps
the family's grip, off-hand segment, reach and barrel line (the move sets and hit areas are the family's). One shape for
every grade: the `dark` slot takes the grade's trim, and a part or two may be a `tier`. Slots and primitives are
build_weapons'; armor parts and their spaces are armor_kit's. Colours live in `MythicLooks` (scripts/visuals/mythic_looks.gd);
COLORS here is only the --peek's.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.environ.get("BLENDER_TOOLS", HERE)
sys.path.insert(0, TOOLS)
import armor_kit as kit  # noqa: E402 (bpy first, inside)
import bpy  # noqa: E402
import build_props as bp  # noqa: E402
import build_weapons as bw  # noqa: E402
from armor_kit import Vector, cr  # noqa: E402
from build_armor_boards import Flat, spine  # noqa: E402
from build_armor_cores import sweep, yoke  # noqa: E402
from build_weapons import S, _bar, _barb, _slab, band, grip_wrap  # noqa: E402
from mathutils import Matrix  # noqa: E402

BUDGET = {"weapon": 3600, "core": 8500, "board": 6000}


def _ring_flat(w, x, z, r, t, slot="edge", n=18, y=0.0):
    """An open ring lying in the plane of the blade."""
    w.tube([(x + math.cos(a) * r, y, z + math.sin(a) * r) for a in [2 * math.pi * k / n for k in range(n)]], t, slot, segs=6, closed=True)


# --- The Spire Leviathan: an abyssal eel-dragon in flooded wells ----------------------------------------------------------

def bm_three_wells(w):
    """Wellpiercer (Spear): the Leviathan coming up through its wells. An eel weaves through three open rings, each
    smaller than the last, and its fanged head is the point."""
    w.lathe([(0.0, 0.019), (1.62, 0.019)], "grip", segs=10, at=(0, 0, -1.1), d=(0, 0, 1))
    grip_wrap(w, 0.15, -0.1, 0.024)
    w.lathe([(0, 0.022), (0.04, 0.036), (0.13, 0.0)], "dark", segs=8, at=(0, 0, 0.515), d=(0, 0, 1))
    for z in (-0.72, -0.84, -0.96):                                                      # three bands count the wells
        w.lathe([(0, 0.022), (0.012, 0.03), (0.04, 0.03), (0.052, 0.022)], "dark", segs=10, at=(0, 0, z), d=(0, 0, -1))
    body = cr([(0.0, 0.0, -1.0), (0.0, 0.0, -1.08), (0.075, 0.035, -1.2), (0.0, 0.0, -1.33), (-0.07, 0.035, -1.44), (0.0, 0.0, -1.54),
               (0.045, 0.03, -1.62), (0.0, 0.0, -1.7)], 30)
    w.tube(body, [0.024 + 0.022 * math.sin(math.pi * min(1.0, i / 24)) ** 0.8 for i in range(30)], "metal", segs=8, squash=1.0)
    for i in range(3, 27, 2):                                                            # its sail fin, along the back
        p = body[i]
        h = 0.05 * math.sin(math.pi * i / 29)
        w.spike((p[0], p[1] + 0.025, p[2]), (p[0], p[1] + 0.035 + h, p[2] + 0.035), 0.016, "edge", 4, 0.002)
    for x, z, r in ((0.145, -1.2, 0.195), (-0.125, -1.44, 0.155), (0.09, -1.62, 0.108)):   # the wells
        _ring_flat(w, x, z, r, 0.021, "dark")
        _ring_flat(w, x, z, r - 0.027, 0.0085, "glow", 16)
        for k in range(4):                                                               # mooring studs
            a = math.radians(90 * k + 45)
            w.ball((x + math.cos(a) * r, 0, z + math.sin(a) * r), 0.031, "edge", segs=6)
    _eel_head(w, (0, 0.0, -1.63), 0.245, gape=14, horn=True)


def _eel_head(w, at, size, gape=18, yaw=0.0, horn=False, eyes="glow"):
    """The Leviathan's head, seen from above: a long wedge of a skull, lamp eyes out at the sides, gill fans swept back,
    fangs, jaws open by `gape` degrees. It faces -z from `at`, `size` long."""
    k = size
    m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Scale(k, 4)

    def go():
        top = [(0.0, 0.14), (0.2, 0.06), (0.3, -0.2), (0.2, -0.55), (0.13, -0.85), (0.0, -1.1), (-0.13, -0.85), (-0.2, -0.55), (-0.3, -0.2), (-0.2, 0.06)]
        for s, slot, yy in ((1, "metal", 0.05), (-1, "metal", -0.06)):
            f = 1.0 if s > 0 else 0.86
            t = Matrix.Translation((0, yy, 0)) @ Matrix.Rotation(math.radians(gape * 0.5 * s), 4, "X")
            w.placed(t, lambda f=f, slot=slot: w.plate([(x * f, z * f) for x, z in top], 0.085, "xz", slot=slot, edge="edge", k=0.07))
            for z in (-0.5, -0.72, -0.92):
                for x in (-1, 1):
                    w.placed(t, lambda z=z, x=x, s=s, f=f: w.spike((x * 0.15 * f * (1.25 + z * 0.4), 0, z * f), (x * 0.12 * f, -s * 0.17, z * f - 0.03), 0.032, "bone", 4, 0.002))
        for x in (-1, 1):
            w.ball((x * 0.25, 0.13, -0.27), 0.085, eyes, segs=8)
            w.plate([(x * 0.22, 0.0), (x * 0.62, 0.16), (x * 0.45, 0.24), (x * 0.56, 0.46), (x * 0.34, 0.36), (x * 0.3, 0.55), (x * 0.1, 0.2)],
                    0.03, "xz", slot="metal", edge="edge", k=0.035)
            if horn:
                w.spike((x * 0.13, 0.13, 0.0), (x * 0.24, 0.3, 0.42), 0.055, "bone", 6, 0.004)
    w.placed(m, go)


def bm_safe_tiles(w):
    """Stormglass (Greatblade): three tiles of the storm grid, staggered left and right on a bolt of lightning."""
    grip_wrap(w, 0.26, -0.1, 0.03)
    for z in (0.2, 0.0):
        w.lathe([(0, 0.034), (0.03, 0.034)], "cloth", segs=12, at=(0, 0, z), d=(0, 0, -1))
    w.lathe([(-0.07, 0.0), (0.0, 0.062), (0.07, 0.0)], "glow", segs=4, at=(0, 0, 0.325), d=(0, 0, 1), smooth=False)
    w.lathe([(0, 0.03), (0.03, 0.05), (0.05, 0.03)], "dark", segs=4, at=(0, 0, 0.25), d=(0, 0, 1), smooth=False)
    bolt = [(0.0, -0.12), (0.1, -0.33), (-0.04, -0.4), (0.06, -0.62), (-0.1, -0.7), (0.05, -0.92), (-0.07, -1.0), (0.07, -1.24), (-0.03, -1.3), (0.0, -1.58)]
    w.plate([(x + 0.024, z) for x, z in bolt[:-1]] + [bolt[-1]] + [(x - 0.024, z + 0.012) for x, z in reversed(bolt[:-1])], 0.03, "xz", slot="glow", edge="glow", k=0.0)
    for x, z, r, turn in ((0.16, -0.48, 0.2, 9), (-0.17, -0.84, 0.215, -8), (0.13, -1.19, 0.19, 7)):
        m = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(45 + turn), 4, "Y")

        def tile(r=r):
            q = r * 0.86
            _slab(w, [(-q, -q), (q, -q), (q, q), (-q, q)], 0.021, 0.034)
            for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1)):                             # a lead frame, held at the corners
                w.box((a * q, 0, b * q), (0.07, 0.058, 0.07), "dark", 0.01)
            crack = [(-0.62, -0.5), (-0.15, -0.28), (-0.22, 0.08), (0.2, 0.2), (0.16, 0.52), (0.6, 0.62)]
            for y in (-1, 1):                                                             # lightning asleep in the glass
                w.tube([(u * q, y * 0.0215, v * q) for u, v in crack], [0.004, 0.009, 0.007, 0.009, 0.007, 0.003], "glow", segs=4)
                w.tube([(-0.15 * q, y * 0.0215, -0.28 * q), (0.25 * q, y * 0.0215, -0.5 * q), (0.55 * q, y * 0.0215, -0.42 * q)], [0.007, 0.006, 0.002], "glow", segs=4)
        w.placed(m, tile)
    w.lathe([(0, 0.05), (0.05, 0.06), (0.1, 0.03)], "dark", segs=8, at=(0, 0, -0.1), d=(0, 0, -1), smooth=False)
    for s in (-1, 1):                                                                     # the guard: broken rods, unequal
        e = 0.3 if s > 0 else 0.22
        w.tube([(s * 0.03, 0, -0.14), (s * 0.13, 0, -0.1), (s * 0.15, 0, -0.17), (s * e, 0, -0.08)], [0.026, 0.022, 0.02, 0.003], "metal", segs=5, smooth=False)
    with w.tier(5):                                                                       # splinters come loose round the last tile
        for x, z, a in ((0.34, -1.3, 20), (-0.13, -1.28, 70), (0.2, -1.43, 50)):
            w.placed(Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(a), 4, "Y"), lambda: _slab(w, [(-0.045, 0.02), (0.0, -0.06), (0.045, 0.03)], 0.012, 0.012))


def bm_high_dry(w):
    """Brinelock (Handcannon): a great nautilus off the Spire's drowned floor, coiled flat beside the hand, its mouth the muzzle."""
    w.box((0, -0.09, 0.05), (0.07, 0.22, 0.1), "grip", 0.018, rot=(-14, 0, 0))
    w.box((0, -0.2, 0.075), (0.085, 0.035, 0.12), "dark", 0.012, rot=(-14, 0, 0))
    w.tube([(0, -0.02, 0.01), (0, -0.075, -0.03), (0, -0.065, -0.11), (0, -0.01, -0.14)], [0.011] * 4, "dark", segs=6)
    w.box((0, 0.045, -0.025), (0.1, 0.14, 0.25), "dark", 0.024)
    y, R, cx, cz = 0.085, 0.158, 0.158, -0.15
    turns, n = 2.3, 52
    path, rad = [], []
    for i in range(n):
        u = i / (n - 1)
        q = 0.33 ** (turns * (1 - u))                                                      # each turn in is a third of the last
        a = math.pi - 2 * math.pi * turns * (1 - u)
        path.append((cx + math.cos(a) * R * q, y, cz - math.sin(a) * R * q))
        rad.append(0.092 * q + 0.003)
    w.tube(path, rad, "metal", segs=10)
    for i in range(14, n, 3):                                                              # growth ribs, thorned on the outside
        p, r = Vector(path[i]), rad[i]
        out = (p - Vector((cx, y, cz))).normalized()
        d = (Vector(path[min(i + 1, n - 1)]) - Vector(path[i - 1])).normalized()
        w.lathe([(-0.008, r * 1.0), (0.0, r * 1.09), (0.008, r * 1.0)], "edge", segs=10, at=tuple(p), d=tuple(d))
        if i > 22:
            w.spike(tuple(p + out * r * 0.9), tuple(p + out * (r + 0.05 * r / 0.09) - d * 0.03), r * 0.28, "edge", 5, 0.002)
    w.lathe([(0, 0.092), (0.1, 0.088), (0.22, 0.098), (0.31, 0.135), (0.36, 0.168), (0.372, 0.16), (0.35, 0.12)], "metal", segs=14, at=(0, y, cz + 0.005), d=(0, 0, -1))
    w.lathe([(0, 0.135), (0.006, 0.135)], "glow", segs=14, at=(0, y, cz - 0.335), d=(0, 0, -1))   # brine, shining in the mouth
    for k in range(9):                                                                     # a lip of coral thorns
        a = math.radians(40 * k + 20)
        c, d = math.cos(a), math.sin(a)
        w.spike((c * 0.15, y + d * 0.15, cz - 0.35), (c * 0.2, y + d * 0.2, cz - 0.395), 0.022, "edge", 5, 0.003)
    band(w, (0, y, cz - 0.11), 0.094, wd=0.03, segs=14)
    band(w, (0, y, cz - 0.17), 0.096, wd=0.014, segs=14)
    for x, z, r in ((0.045, cz - 0.07, 0.03), (-0.04, cz - 0.03, 0.024), (0.02, cz - 0.01, 0.02)):   # barnacles
        w.lathe([(0, r), (r * 0.9, r * 0.6), (r * 0.7, r * 0.35)], "bone", segs=7, at=(x, y + 0.075, z), d=(x * 2, 1, 0), smooth=False)
    w.ball((cx, y + 0.03, cz), 0.022, "glow", segs=8)


def bm_spout_brood(w):
    """Spoutmother (Lobber): the brood itself. Three pup necks fan out of one swollen body, and every head is a barrel."""
    w.plate([(0.1, 0.04), (0.34, 0.06), (0.36, -0.07), (0.3, -0.12), (0.16, -0.07), (0.1, -0.03)], 0.034, "zy", slot="grip", edge="grip", k=0.012)
    w.box((0, -0.08, 0.03), (0.06, 0.18, 0.08), "grip", 0.014, rot=(-15, 0, 0))
    y = 0.08
    w.lathe([(0, 0.05), (0.04, 0.115), (0.13, 0.155), (0.22, 0.135), (0.3, 0.08)], "metal", segs=14, at=(0, y, 0.1), d=(0, 0, -1))
    w.lathe([(0, 0.154), (0.02, 0.166), (0.045, 0.166), (0.065, 0.154)], "dark", segs=14, at=(0, y, 0.0), d=(0, 0, -1))
    for x in (-1, 1):                                                                       # sacs of young, lit from inside
        for z, r in ((0.03, 0.05), (-0.055, 0.042)):
            w.ball((x * 0.125, y + 0.07, z), r, "glow", segs=8)
            w.lathe([(0, r * 1.06), (0.014, r * 1.06)], "edge", segs=8, at=(x * 0.125, y + 0.07, z), d=(x, 0.6, 0))
    necks = (((0, 0, -0.08), (0.0, 0.05, -0.22), (0.0, 0.03, -0.36), (0.0, 0.0, -0.43), 0.055, 0),
             ((-0.05, 0, -0.07), (-0.2, 0.02, -0.12), (-0.285, 0.03, -0.24), (-0.235, 0.01, -0.36), 0.046, -14),
             ((0.05, 0, -0.07), (0.23, 0.02, -0.08), (0.34, 0.03, -0.19), (0.315, 0.01, -0.31), 0.046, -4))
    for a, b, c, d, r, yaw in necks:
        pts = cr([(p[0], p[1] + y, p[2]) for p in (a, b, c, d)], 12)
        w.tube(pts, [r * (1.25 - 0.35 * i / 11) for i in range(12)], "metal", segs=8)
        for i in (3, 5, 7, 9):                                                              # belly rings
            q = Vector(pts[i + 1]) - Vector(pts[i - 1])
            rr = r * (1.25 - 0.35 * i / 11)
            w.lathe([(-0.008, rr), (0.0, rr * 1.13), (0.008, rr)], "edge", segs=8, at=tuple(pts[i]), d=tuple(q))
        _eel_head(w, (d[0], d[1] + y, d[2] + 0.02), 0.155 if r > 0.05 else 0.148, gape=34, yaw=yaw)
    w.tube(cr([(0.08, y - 0.02, 0.08), (0.2, y, 0.16), (0.31, y, 0.1), (0.29, y, 0.01), (0.21, y, 0.03), (0.23, y, 0.08)], 18),
           [0.05 * (1 - i / 17) ** 0.7 + 0.004 for i in range(18)], "metal", segs=7)        # her tail, curled at the side
    with w.tier(5):                                                                         # a crown of her own, at last
        for x in (-1, 0, 1):
            w.spike((x * 0.06, y + 0.12, 0.0), (x * 0.14, y + 0.25, 0.09), 0.032, "bone", 6, 0.003)


def bm_ninth_wave(a):
    """Hull of the Ninth Wave (Tide Mail): a wreck's hull over each shoulder, planked to the prow and broken open behind
    to its ribs. Four ribs a side and the prow's own: nine waves."""
    yoke(a, line_from=0, flank_from=0)
    w = a.part("shoulder")
    hull = [(-0.315, 0.05, 0.055, 0.012, -20, 60), (-0.2, 0.03, 0.02, 0.085, -50, 98), (-0.075, 0.008, -0.002, 0.142, -50, 110),
            (0.02, 0.0, 0.0, 0.162, -46, 112), (0.075, 0.0, 0.0, 0.166, -46, 112)]
    w.dome(hull, pipe="dark", pr=0.0095, nu=14, nv=9, thick=0.02)
    for v in (0.2, 0.42, 0.64, 0.86):                                                       # lapped strakes
        w.dome_line(hull, v, r=0.0085, slot="edge")
    for i, z in enumerate((0.125, 0.185, 0.245, 0.3)):                                      # the ribs, bare
        r = 0.166 - 0.011 * i - 0.004 * i * i
        x0, y0 = 0.004 * i, 0.006 * i
        pts = []
        for j in range(11):
            t = math.radians(-46 + 166 * j / 10)
            f = 1.0 + 0.05 * math.sin(math.pi * j / 10)
            pts.append((x0 + math.sin(t) * r * f, y0 + math.cos(t) * r * f, z + 0.03 * (j / 10) ** 2))
        w.tube(pts, [0.011, 0.014] + [0.0155] * 6 + [0.014, 0.011, 0.003], "metal", segs=6)
    # the keel, out along the top past prow and stern
    keel = [(0.05, 0.075, -0.33), (0.035, 0.115, -0.26), (0.05, 0.135, -0.16), (0.078, 0.155, -0.04), (0.082, 0.16, 0.09), (0.078, 0.15, 0.21), (0.082, 0.16, 0.35)]
    w.tube(cr(keel, 20), [0.012] + [0.019] * 17 + [0.014, 0.005], "dark", segs=6)
    w.tube(cr([(0.05, 0.07, -0.31), (0.056, 0.085, -0.385), (0.066, 0.15, -0.43), (0.078, 0.215, -0.395), (0.082, 0.2, -0.345), (0.078, 0.165, -0.36)], 18),
           [0.024 * (1 - i / 17) ** 0.6 + 0.005 for i in range(18)], "dark", segs=7)        # the prow curls like the wave
    for s in (-1, 1):                                                                       # its eye, and a hole stove in each side
        w.ball((0.053 + s * 0.05, 0.085, -0.235), 0.017, "glow", segs=8)
    w.ball((0.13, 0.06, -0.03), 0.02, "glow", segs=8)
    c = a.part("cap")
    for i, (x, z) in enumerate(((0.155, -0.07), (0.168, 0.0), (0.155, 0.07))):              # torn sail over the arm
        c.plate([(z - 0.045, -0.01), (z + 0.045, -0.01), (z + 0.04, -0.2 + 0.03 * i), (z + 0.01, -0.13), (z - 0.02, -0.25 + 0.05 * (i % 2)), (z - 0.045, -0.15)],
                0.006, "zy", at=(x, -0.06, 0), slot="cloth", edge="cloth", k=0.0)
    c.tube([(0.14, -0.065, -0.14), (0.175, -0.06, 0.0), (0.14, -0.065, 0.14)], 0.014, "grip", segs=6)
    with w.tier(5):                                                                         # a ram under the prow
        w.spike((0.05, 0.05, -0.27), (0.05, 0.02, -0.43), 0.034, "edge", 6, 0.003)


def bm_breakwater(a):
    """Breakwater Rig (Bulwark Board): the Leviathan's crown where you broke it. Six-sided crystals burst out of a jaw of
    bone, one snapped off short and its pieces hanging in the air."""
    for form in kit.FORMS:
        w = a.part("back", form)
        spine(w)
        f = Flat(w)
        f.rod(cr([(0.0, 0.085, 0.01), (0.1, 0.075, 0.015), (0.2, 0.02, 0.0), (0.235, -0.07, -0.02), (0.2, -0.16, -0.03)], 10),
              [0.045, 0.046, 0.045, 0.043, 0.04, 0.037, 0.033, 0.028, 0.02, 0.008], "bone", segs=8)
        cones = [(0.07, 0.085, 22, 0.17, 0.042), (0.15, 0.06, 52, 0.27, 0.05), (0.21, 0.0, 80, 0.3, 0.052), (0.23, -0.08, 106, 0.24, 0.044), (0.215, -0.14, 134, 0.16, 0.034)]
        for s in (1, -1):
            for i, (x, y, ang, ln, r) in enumerate(cones):
                t = math.radians(ang)
                d = (s * math.sin(t), math.cos(t), -0.1)
                if s < 0 and i == 2:                                                       # the one you broke: a stump, and what flew off it
                    f.put(lambda: w.lathe([(-0.02, r * 1.05), (0.07, r * 0.9), (0.085, r * 0.35)], "metal", segs=6, at=(s * x, y, 0.0), d=d, smooth=False))
                    for along, side, size, turn in ((0.135, 0.02, 0.042, 20), (0.2, -0.035, 0.032, 65), (0.25, 0.028, 0.034, 120), (0.32, -0.005, 0.02, 10)):
                        p = (s * x + d[0] * along, y + side, 0.0)
                        f.put(lambda p=p, size=size, turn=turn: w.gem(p, size * 0.72, size, "glow", 5, (math.cos(turn), math.sin(turn), 0.2)))
                    continue
                f.put(lambda x=x, y=y, d=d, ln=ln, r=r: w.lathe([(-0.02, r * 0.8), (ln * 0.3, r * 1.12), (ln * 0.72, r * 0.72), (ln, 0.0)], "metal", segs=6, at=(s * x, y, 0.0), d=d, smooth=False))
                f.put(lambda x=x, y=y, d=d, r=r: w.lathe([(0.0, r * 1.15), (0.018, r * 1.3), (0.036, r * 1.18)], "dark", segs=6, at=(s * x, y, 0.0), d=d, smooth=False))
                e = (d[0] * ln * 0.72, d[1] * ln * 0.72)
                if s > 0:                                                                  # light down the whole ones
                    f.rod([(x, y, r * 0.9), (x + e[0] * 0.55, y + e[1] * 0.55, r * 0.9), (x + e[0], y + e[1], r * 0.5)], [0.006, 0.008, 0.002], "glow", segs=4, mirror=False)
        for x in (0.05, 0.11, 0.165):                                                       # the jaw's own teeth, hanging
            for s in (-1, 1):
                f.put(lambda s=s, x=x: w.spike((s * x, 0.05 - x * 0.35, 0.02), (s * x * 0.94, -0.045 - x * 0.35, 0.045), 0.017, "edge", 5, 0.002))
        with w.tier(5):                                                                     # more of it comes loose
            for x, y, sz in ((0.3, 0.17, 0.028), (-0.34, -0.1, 0.03), (0.38, -0.13, 0.024), (-0.26, 0.19, 0.022)):
                f.put(lambda x=x, y=y, sz=sz: w.gem((x, y, 0.0), sz * 0.7, sz, "glow", 5, (0.6, 0.8, 0)))


WEAPONS = {"bm_three_wells": bm_three_wells, "bm_safe_tiles": bm_safe_tiles, "bm_high_dry": bm_high_dry, "bm_spout_brood": bm_spout_brood}
CORES = {"bm_ninth_wave": bm_ninth_wave}
BOARDS = {"bm_breakwater": bm_breakwater}
ROOT = os.environ.get("MYTHIC_OUT", os.path.join(bw.REPO, "art"))


def _export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False)


def build(pid, bodies):
    """Builds one piece; returns the most triangles any grade shows."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    if pid in WEAPONS:
        w = bw.Weapon(pid)
        WEAPONS[pid](w)
        tris = max(bw.shown_tris(w.build()))
        _export(os.path.join(ROOT, "weapons", "mythic", pid + ".glb"))
        return tris, BUDGET["weapon"]
    a = kit.Armor(pid, bodies)
    (CORES.get(pid) or BOARDS[pid])(a)
    tris = [0] * (bw.OMEGA + 1)
    for name, w in a.parts.items():
        ob = w.build()
        part, _, form = name.partition("__")
        if form in ("", "cindrel"):
            for g, n in enumerate(bw.shown_tris(ob)):
                tris[g] += n * (2 if part in ("shoulder", "cap") else 1)
    _export(os.path.join(ROOT, "armor", "mythic", pid + ".glb"))
    return max(tris), BUDGET["core" if pid in CORES else "board"]


def main(args):
    ids = [i for i in args if not i.startswith("--")] or list(WEAPONS) + list(CORES) + list(BOARDS)
    bodies = kit.read_bodies() if any(i not in WEAPONS for i in ids) else {}
    over = []
    for pid in ids:
        tris, budget = build(pid, bodies)
        print("%s: %d triangles%s" % (pid, tris, "" if tris <= budget else "  OVER BUDGET %d" % budget))
        if tris > budget:
            over.append(pid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    main(sys.argv[1:])
