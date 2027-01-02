"""The boss Mythics' own models (docs/PLAN-boss-mythics.md "Looks"; skill item-economy): art/weapons/mythic/<id>.glb and
art/armor/mythic/<id>.glb, <id> being the piece's row in scripts/items/boss_mythics.gd.

    python build_mythics.py [id ...]     # with Blender's Python module (pip install bpy); MYTHIC_OUT=<dir> writes there instead of art/

One strong silhouette a piece, made from a part of its boss or its arena, that could not pass for its family's. It keeps
the family's grip, off-hand segment, reach and barrel line (the move sets and hit areas are the family's). One shape for
every grade: the `dark` slot takes the grade's trim, and a part or two may be a `tier`. Slots and primitives are
build_weapons'; armor parts and their spaces are armor_kit's. Colours live in `MythicLooks` (scripts/visuals/mythic_looks.gd).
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
from build_armor_cores import main_st, sweep, under_st, yoke  # noqa: E402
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


# --- The Gloam Matriarch: a toad queen with a sac of eggs, in a hollow of gloom and pads ------------------------------------

def _sucker(w, at, d, r, slot="metal"):
    """A toad's round toe pad, its face along `d`."""
    w.lathe([(-r * 0.5, r * 0.45), (-r * 0.15, r * 0.95), (r * 0.12, r), (r * 0.3, r * 0.8), (r * 0.22, 0.0)], slot, segs=10, at=at, d=d)
    w.lathe([(r * 0.27, r * 0.56), (r * 0.36, 0.0)], "glow", segs=8, at=at, d=d)


def bm_egg_clutch(w):
    """Clutchfangs (Twinblades): a string of her spawn. Four eggs on a curled root, each smaller, and the fang that
    hatches out of the last."""
    grip_wrap(w, 0.3, -0.06, 0.027)
    w.tube(cr([(0, 0, 0.3), (0.05, 0, 0.36), (0.02, 0, 0.395), (-0.035, 0, 0.36), (-0.01, 0, 0.33)], 12), [0.024 * (1 - i / 14) for i in range(12)], "dark", segs=6)
    root = cr([(0, 0, -0.05), (-0.075, 0.02, -0.14), (0.02, 0.0, -0.3), (0.075, 0.02, -0.44), (0.0, 0.0, -0.56), (-0.03, 0, -0.66)], 26)
    w.tube(root, [0.034 - 0.02 * i / 25 for i in range(26)], "dark", segs=6)
    eggs = ((0.045, -0.155, 0.098), (-0.055, -0.32, 0.084), (0.02, -0.465, 0.07))
    for x, z, r in eggs:
        w.ball((x, 0, z), r, "metal", scale=(1, 0.72, 1.12), segs=12)                       # the jelly, and what's asleep in it
        for s in (-1, 1):
            w.ball((x - r * 0.1, s * r * 0.5, z - r * 0.1), r * 0.46, "glow", scale=(1, 0.5, 1.25), segs=8)
            w.ball((x - r * 0.18, s * r * 0.72, z - r * 0.3), r * 0.15, "dark", segs=6)
    w.lathe([(-0.05, 0.03), (0.0, 0.06), (0.045, 0.063)], "metal", segs=9, at=(-0.03, 0, -0.56), d=(0, 0, -1), smooth=False)   # the last, split
    for k in range(6):
        a = math.radians(60 * k + 15)
        c, d = math.cos(a), math.sin(a)
        w.spike((-0.03 + c * 0.055, d * 0.05, -0.595), (-0.03 + c * 0.088, d * 0.075, -0.64), 0.023, "metal", 4, 0.002)
    w.arc_blade([(-0.035, -0.57, 0.034, 0.034, 0.02), (-0.03, -0.66, 0.036, 0.034, 0.016), (0.02, -0.765, 0.002, 0.002, 0.004)], "lens", steps=3)
    w.spike((-0.05, 0, -0.56), (-0.115, 0, -0.68), 0.02, "edge", 5, 0.002)


def _toad_head(w, at, k, gape=36):
    """Her head, seen from above: as wide as it is long, knotted brows, root crown swept back, jaws open along -z."""
    def go():
        for s in (1, -1):                                                                    # the two halves of the mouth
            t = Matrix.Rotation(math.radians(gape * 0.5 * s), 4, "X")
            lip = [(-0.52, 0.1), (-0.56, -0.2), (-0.4, -0.55), (-0.18, -0.74), (0.18, -0.74), (0.4, -0.55), (0.56, -0.2), (0.52, 0.1), (0.25, 0.3), (-0.25, 0.3)]
            w.placed(t, lambda s=s: w.plate([(x * (1 if s > 0 else 0.92), z * (1 if s > 0 else 0.94)) for x, z in lip], 0.15, "xz", at=(0, s * 0.1, 0), slot="metal", edge="edge", k=0.16, smooth=True))
        for x in (-1, 1):
            w.ball((x * 0.33, 0.3, -0.1), 0.17, "metal", segs=8)
            w.ball((x * 0.37, 0.36, -0.17), 0.1, "glow", segs=8)
            for j, (a, ln) in enumerate(((0.12, 0.62), (0.34, 0.5), (0.5, 0.34))):           # crown of roots
                w.tube(cr([(x * a, 0.2, 0.1), (x * (a + 0.08), 0.42, 0.1 + ln * 0.45), (x * (a + 0.02 + 0.1 * j), 0.5, 0.1 + ln)], 6), [0.075, 0.07, 0.055, 0.04, 0.022, 0.003], "dark", segs=5)
            w.tube(cr([(x * 0.4, -0.1, -0.5), (x * 0.66, -0.15, -0.62), (x * 0.7, -0.12, -0.9)], 6), [0.035, 0.03, 0.025, 0.018, 0.01, 0.002], "edge", segs=4)   # barbels
    w.placed(Matrix.Translation(Vector(at)) @ Matrix.Scale(k, 4), go)


def bm_lash(w):
    """The Long Tongue (Flail): her head over the fist, and the tongue winding out of it to a split, sticky end."""
    grip_wrap(w, 0.15, -0.2, 0.027)
    w.lathe([(0, 0.03), (0.03, 0.052), (0.07, 0.0)], "dark", segs=7, at=(0, 0, 0.15), d=(0, 0, 1), smooth=False)
    _toad_head(w, (0, 0, -0.24), 0.3)
    way = cr([(0, 0, -0.28), (0.0, -0.01, -0.45), (0.09, -0.05, -0.56), (0.0, -0.08, -0.67), (-0.1, -0.1, -0.76), (-0.02, -0.1, -0.87), (0.02, -0.1, -0.93)], 30)
    w.tube(way, [0.062 - 0.024 * math.sin(math.pi * i / 29) for i in range(30)], "cloth", segs=8, squash=0.7)
    for i in range(4, 27, 3):                                                                # a wet line of beads down it
        p = way[i]
        w.ball((p[0], p[1] + 0.033, p[2]), 0.014, "glow", segs=6)
    w.ball((0.02, -0.1, -0.95), 0.1, "cloth", scale=(1.15, 0.72, 0.85), segs=12)
    for s in (-1, 1):                                                                        # the fork, each half a sucker
        w.tube(cr([(0.02 + s * 0.05, -0.1, -0.98), (0.02 + s * 0.14, -0.1, -1.03), (0.02 + s * 0.16, -0.1, -1.085)], 6), [0.06, 0.058, 0.055, 0.052, 0.05, 0.045], "cloth", segs=8)
        _sucker(w, (0.02 + s * 0.16, -0.1, -1.105), (s * 0.25, 0, -1), 0.082, "cloth")
    for k in range(5):                                                                       # what stuck to it last
        a = math.radians(-60 + 30 * k)
        w.spike((0.02 + math.sin(a) * 0.1, -0.05, -0.95 - math.cos(a) * 0.05), (0.02 + math.sin(a) * 0.17, 0.02, -0.95 - math.cos(a) * 0.1), 0.02, "bone", 5, 0.002)


def bm_venom_weave(w):
    """Rainspitter (Scattergun): a drowned lotus. The seed head is as wide as a shield and every seed a barrel, and its
    drips hang round the rim."""
    w.box((0, -0.08, 0.02), (0.055, 0.17, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    y = 0.05
    stalk = cr([(0, -0.01, 0.33), (0.03, 0.03, 0.2), (0, y, 0.05), (0, y, -0.15), (0, y, -0.36)], 18)
    w.tube(stalk, [0.022 + 0.022 * i / 17 for i in range(18)], "metal", segs=8)
    for i in range(1, 15, 2):
        p, q = stalk[i], stalk[i + 1]
        s = 1 if i % 4 == 1 else -1
        w.spike(p, (p[0] + s * 0.07, p[1] + 0.02, p[2] + 0.02), 0.016, "edge", 5, 0.002)      # a lotus stalk is prickly
    w.tube([(0, -0.02, 0.01), (0, -0.07, -0.03), (0, -0.06, -0.1), (0, 0.0, -0.13)], [0.011] * 4, "dark", segs=6)
    w.lathe([(0.0, 0.035), (0.06, 0.05), (0.16, 0.05), (0.22, 0.04)], "grip", segs=10, at=(0, y - 0.01, -0.22), d=(0, 0, -1))   # where the off hand goes
    w.lathe([(0.0, 0.05), (0.06, 0.12), (0.16, 0.205), (0.22, 0.222), (0.24, 0.208)], "metal", segs=18, at=(0, y, -0.41), d=(0, 0, -1))
    w.lathe([(0.0, 0.21), (0.012, 0.0)], "edge", segs=18, at=(0, y, -0.645), d=(0, 0, -1), smooth=False)
    w.lathe([(0.0, 0.222), (0.012, 0.238), (0.032, 0.238), (0.044, 0.214)], "dark", segs=18, at=(0, y, -0.615), d=(0, 0, -1))
    for n, r, sz in ((1, 0.0, 0.036), (5, 0.085, 0.032), (9, 0.16, 0.028)):                   # the seeds, each in its cup
        for k in range(n):
            a = 2 * math.pi * k / n + (0.3 if n == 5 else 0.0)
            p = (math.cos(a) * r, y + math.sin(a) * r, -0.655)
            w.lathe([(0, sz * 1.25), (0.018, sz * 1.1), (0.018, sz * 0.8)], "metal", segs=7, at=p, d=(0, 0, -1))
            w.ball((p[0], p[1], p[2] - 0.006), sz * 0.72, "glow", segs=6)
    for k in range(12):                                                                       # twelve drips: the weave
        a = 2 * math.pi * (k + 0.5) / 12
        c, d = math.cos(a), math.sin(a)
        b = (c * 0.235, y + d * 0.235, -0.6)
        w.tube([b, (c * 0.275, y + d * 0.275, -0.57), (c * 0.295, y + d * 0.295, -0.53)], [0.013, 0.008, 0.006], "edge", segs=4)
        w.ball((c * 0.3, y + d * 0.3, -0.51), 0.02, "glow", scale=(1, 1, 1.6), segs=6)
    for s in (-1, 1):                                                                         # two dead petals, folded back
        w.plate([(s * 0.06, -0.44), (s * 0.2, -0.4), (s * 0.27, -0.24), (s * 0.2, -0.1), (s * 0.13, -0.22)], 0.01, "xz", at=(0, y, 0), slot="cloth", edge="cloth", k=0.02)


def bm_spreading_gloom(w):
    """Gloomtrail Claws (Talons): her own hand. Four splayed, webbed fingers that end in round suckers, one claw through each."""
    for i, y in enumerate((0.3, 0.2)):                                                       # a root knotted round the wrist, twice
        w.tube([(math.cos(a) * 0.1, y - 0.035 + 0.018 * math.sin(2 * a + i), math.sin(a) * 0.098) for a in [2 * math.pi * k / 14 for k in range(14)]], 0.026 if i == 0 else 0.022,
               "dark", segs=6, closed=True)
    w.lathe([(0.0, 0.088), (0.2, 0.086)], "cloth", segs=12, at=(0, 0.29, 0), d=(0, -1, 0))
    w.box((0, -0.05, 0), (0.2, 0.17, 0.19), "grip", 0.03)
    w.ball((0, -0.03, 0.01), 0.13, "metal", scale=(1.15, 0.95, 0.72), segs=12)
    for x, y, r in ((-0.06, 0.02, 0.026), (0.05, 0.035, 0.032), (0.0, -0.03, 0.022), (0.085, -0.03, 0.02)):   # warts that weep
        w.ball((x, y, 0.082), r, "glow" if r > 0.024 else "edge", segs=7)
    tips = []
    for ang, ln in ((-50, 0.34), (-19, 0.44), (13, 0.45), (44, 0.36)):
        t = math.radians(ang)
        base = Vector((math.sin(t) * 0.07, -0.09 - math.cos(t) * 0.03, 0))
        tip = base + Vector((math.sin(t) * ln, -math.cos(t) * ln, -0.01))
        mid = base.lerp(tip, 0.5) + Vector((0, 0, 0.045))
        w.tube(cr([tuple(base), tuple(mid), tuple(tip)], 9), [0.046, 0.044, 0.038, 0.034, 0.036, 0.034, 0.028, 0.026, 0.024], "metal", segs=7)
        w.ball(tuple(mid), 0.044, "metal", segs=7)
        d = (math.sin(t), -math.cos(t), -0.15)
        w.ball(tuple(tip), 0.066, "metal", scale=(1, 1, 0.55), segs=10)
        w.ball(tuple(tip + Vector((0, 0, 0.026))), 0.032, "glow", scale=(1, 1, 0.5), segs=8)
        end = tip + Vector(d) * (0.13 if abs(ang) < 30 else 0.1)
        w.spike(tuple(tip + Vector(d) * 0.03), (end.x, max(end.y, -0.62), -0.085), 0.03, "edge", 6, 0.002)
        tips.append((base, tip))
    for (a0, a1), (b0, b1) in zip(tips, tips[1:]):                                            # the web, slack between them
        pa, pb = a0.lerp(a1, 0.72), b0.lerp(b1, 0.72)
        low = (pa + pb) * 0.5 + (a0 + b0) * 0.5
        low = low * 0.5
        w.plate([(a0.x, a0.y), (pa.x, pa.y), (low.x, low.y), (pb.x, pb.y), (b0.x, b0.y)], 0.008, "xy", slot="cloth", edge="cloth", k=0.0)
    th = cr([(0.1, 0.0, 0.0), (0.18, -0.04, -0.02), (0.235, -0.1, -0.05)], 6)
    w.tube(th, [0.04, 0.038, 0.034, 0.03, 0.027, 0.024], "metal", segs=7)
    _sucker(w, (0.24, -0.11, -0.055), (0.7, -0.7, -0.3), 0.045)


def _bubble(w, at, r, k=0.0):
    """A swollen blister of the sac with an egg lit in it."""
    w.ball(at, r, "metal", scale=(1, 0.94, 1), segs=10 if r > 0.07 else 8)
    w.ball((at[0] + r * 0.22, at[1] + r * 0.66, at[2] + r * k), r * 0.45, "glow", segs=6)


def bm_borrowed_sac(a):
    """Venomback Shroud (Gloam Shroud): her venom sac, a heap of blisters on each shoulder, caged by black roots."""
    yoke(a, line_from=0, flank_from=0)
    w = a.part("shoulder")
    w.dome(main_st(1.0), pipe="dark", pr=0.0095, nu=9, nv=7, thick=0.02)
    for x, y, z, r, k in ((0.02, 0.15, 0.035, 0.105, 0.3), (0.115, 0.1, -0.05, 0.082, -0.2), (0.0, 0.125, -0.1, 0.066, -0.5), (0.135, 0.085, 0.085, 0.072, 0.4),
                          (0.03, 0.115, 0.17, 0.062, 0.6), (0.095, 0.17, 0.0, 0.055, 0.1), (0.17, 0.02, 0.01, 0.058, 0.2), (-0.05, 0.13, 0.05, 0.045, 0.2)):
        _bubble(w, (x, y, z), r, k)
    for pts in ([(-0.1, 0.05, -0.08), (-0.03, 0.2, -0.04), (0.06, 0.265, 0.03), (0.17, 0.19, 0.07), (0.215, 0.05, 0.05), (0.19, -0.05, 0.05)],
                [(0.02, 0.05, -0.19), (0.05, 0.19, -0.12), (0.06, 0.265, 0.02), (0.05, 0.25, 0.13), (0.05, 0.14, 0.24), (0.06, 0.03, 0.26)],
                [(-0.09, 0.04, 0.14), (-0.02, 0.2, 0.11), (0.08, 0.255, 0.01), (0.18, 0.17, -0.07), (0.2, 0.03, -0.1)]):
        w.tube(cr(pts, 12), [0.008] + [0.0165] * 10 + [0.004], "dark", segs=5)
    for p, q in (((0.06, 0.26, 0.02), (0.11, 0.37, 0.07)), ((-0.02, 0.2, 0.09), (-0.06, 0.3, 0.13)), ((0.05, 0.23, 0.15), (0.055, 0.31, 0.23))):   # her crown's thorns
        w.spike(p, q, 0.022, "dark", 5, 0.002)
    c = a.part("cap")
    for i, (x, z, r) in enumerate(((0.14, -0.055, 0.045), (0.155, 0.02, 0.055), (0.135, 0.085, 0.04))):
        _bubble(c, (x, -0.1 - 0.02 * (i % 2), z), r, 0.0)
        c.tube([(x, -0.15, z), (x + 0.01, -0.2, z), (x + 0.004, -0.235 - 0.02 * i, z)], [0.013, 0.008, 0.002], "glow", segs=5)   # it weeps
    c.tube(cr([(0.1, -0.06, -0.12), (0.185, -0.075, -0.03), (0.2, -0.08, 0.05), (0.11, -0.065, 0.13)], 10), 0.014, "dark", segs=6)
    with w.tier(5):
        w.spike((0.15, 0.2, 0.06), (0.24, 0.3, 0.1), 0.024, "dark", 5, 0.002)
        _bubble(w, (-0.015, 0.19, -0.03), 0.045, 0.0)


def _pad_outline(r, notch, n=22, half=13):
    """A lily pad: a round leaf with its notch at angle `notch` (degrees, 0 = up, clockwise)."""
    pts = [(0.0, 0.0)]
    for i in range(n):
        t = math.radians(notch + half + (360 - 2 * half) * i / (n - 1))
        k = 1.0 + 0.025 * math.sin(5 * t)
        pts.append((math.sin(t) * r * k, math.cos(t) * r * k))
    return pts


def bm_lily_pads(a):
    """Lilypad Harness (Catalyst Board): two great leaves off Bog Flood's water, each with its notch, one lapped over the
    other, and a flower open where they meet."""
    for form in kit.FORMS:
        w = a.part("back", form)
        spine(w)
        f = Flat(w)
        for x, y, z, r, notch, tip in ((-0.15, 0.05, 0.0, 0.235, 205, 9), (0.165, -0.045, 0.04, 0.2, 20, -10)):
            def leaf(x=x, y=y, z=z, r=r, notch=notch, tip=tip):
                m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(tip), 4, "Y")

                def go():
                    w.plate(_pad_outline(r, notch), 0.011, "xy", slot="metal", edge="edge", k=0.012)
                    rim = [(px, py, 0.008) for px, py in _pad_outline(r * 0.985, notch)[1:]]
                    w.tube(rim, [0.006] + [0.0135] * (len(rim) - 2) + [0.006], "edge", segs=5)   # turned up at the edge
                    for k in range(8):                                                        # ribs to the rim
                        t = math.radians(notch + 36 + 288 * k / 7)
                        w.tube([(0, 0, 0.012), (math.sin(t) * r * 0.5, math.cos(t) * r * 0.5, 0.016), (math.sin(t) * r * 0.92, math.cos(t) * r * 0.92, 0.01)], [0.011, 0.008, 0.003], "dark", segs=5)
                        if k % 2:
                            w.ball((math.sin(t) * r * 0.7, math.cos(t) * r * 0.7, 0.022), 0.017, "glow", scale=(1, 1, 0.5), segs=7)   # dew
                w.placed(m, go)
            f.put(leaf)
        for ring, (n, ln, up, slot) in enumerate(((8, 0.115, 28, "cloth"), (6, 0.085, 58, "edge"))):   # the flower
            for k in range(n):
                t = 2 * math.pi * (k + 0.5 * ring) / n
                e = math.radians(up)
                d = Vector((math.sin(t) * math.cos(e), math.cos(t) * math.cos(e), math.sin(e)))
                f.put(lambda d=d, ln=ln, slot=slot: w.lathe([(0.0, 0.012), (ln * 0.45, 0.032), (ln, 0.0)], slot, segs=5, at=(0.02, 0.0, 0.07), d=tuple(d), squash=0.45))
        f.put(lambda: w.ball((0.02, 0.0, 0.1), 0.03, "glow", segs=8))
        for s, x0 in ((-1, -0.1), (1, 0.13)):                                                 # stems trailing off the back
            f.rod(cr([(x0, -0.1, 0.0), (x0 + s * 0.06, -0.22, -0.01), (x0 + s * 0.02, -0.3, 0.0), (x0 + s * 0.05, -0.36, 0.01)], 9), [0.014 - 0.0013 * i for i in range(9)], "dark", segs=5, mirror=False)
        with w.tier(5):                                                                       # a bud beside it
            f.put(lambda: w.lathe([(0.0, 0.01), (0.03, 0.03), (0.1, 0.0)], "cloth", segs=6, at=(-0.2, 0.2, 0.02), d=(-0.3, 1, 0.5)))


# --- Specimen Zero: a grafted thing in a harness, in the lab that lost it ------------------------------------------------------

def bm_left_in(w):
    """Specimen Arm (Lance): the arm they built it. A ring for a shoulder, a bent elbow with its tank, and a hand of four
    claws shut round the spike it leaves behind."""
    grip_wrap(w, 0.36, -0.08, 0.032)
    w.lathe([(0, 0.032), (0.04, 0.062), (0.09, 0.062), (0.13, 0.03)], "dark", segs=6, at=(0, 0, 0.36), d=(0, 0, 1), smooth=False)
    w.lathe([(0.0, 0.19), (0.03, 0.235), (0.085, 0.235), (0.115, 0.19)], "dark", segs=10, at=(0, 0, -0.06), d=(0, 0, -1), smooth=False)   # the shoulder ring, bolted
    w.lathe([(0.0, 0.05), (0.05, 0.17), (0.1, 0.18), (0.17, 0.09)], "metal", segs=10, at=(0, 0, -0.05), d=(0, 0, -1), smooth=False)
    for k in range(6):
        t = math.radians(60 * k)
        w.ball((math.cos(t) * 0.212, math.sin(t) * 0.212, -0.18), 0.024, "edge", segs=6)
    sh, el, wr = Vector((0, 0, -0.18)), Vector((0.15, 0.0, -0.82)), Vector((0.0, 0.0, -1.5))
    for p, q, r in ((sh, el, 0.062), (el, wr, 0.05)):                                          # two bones either side of a ram
        d = (q - p).normalized()
        n = Vector((-d.z, 0, d.x))
        for s in (-1, 1):
            w.tube([tuple(p + n * s * r), tuple(q + n * s * r * 0.8)], [0.032, 0.026], "metal", segs=6, smooth=False)
        w.tube([tuple(p), tuple(p.lerp(q, 0.55))], [0.036, 0.036], "dark", segs=8)
        w.tube([tuple(p.lerp(q, 0.5)), tuple(q)], [0.02, 0.02], "edge", segs=8)
        for u in (0.28, 0.72):                                                                 # straps and staples over the graft
            c = p.lerp(q, u)
            w.lathe([(-0.022, r * 1.5), (0.022, r * 1.5)], "cloth", segs=8, at=tuple(c), d=tuple(d), smooth=False)
    for c, r in ((el, 0.1), (wr, 0.078)):                                                      # joints: drums through the hinge
        w.lathe([(-0.075, r * 0.8), (-0.055, r), (0.055, r), (0.075, r * 0.8)], "dark", segs=12, at=tuple(c), d=(0, 1, 0))
        for s in (-1, 1):
            w.lathe([(0.0, r * 0.55), (0.012, 0.0)], "glow", segs=8, at=(c.x, s * 0.077, c.z), d=(0, s, 0))
    w.lathe([(0.0, 0.0), (0.03, 0.055), (0.3, 0.055), (0.33, 0.0)], "glow", segs=10, at=(0.235, 0.0, -0.66), d=(0.05, 0, -1))   # the tank on its elbow
    for z in (-0.69, -0.95):
        w.lathe([(0.0, 0.062), (0.03, 0.062)], "dark", segs=10, at=(0.237, 0, z), d=(0, 0, -1))
    w.tube(cr([(0.24, 0.02, -0.98), (0.19, 0.05, -1.12), (0.09, 0.06, -1.25), (0.03, 0.06, -1.4)], 9), 0.016, "cloth", segs=5)
    w.lathe([(0.0, 0.05), (0.06, 0.09), (0.15, 0.07)], "metal", segs=8, at=(0, 0, -1.55), d=(0, 0, -1), smooth=False)   # the palm
    for k in range(4):
        t = math.radians(45 + 90 * k)
        c, d = math.cos(t), math.sin(t)
        w.tube(cr([(c * 0.07, d * 0.07, -1.62), (c * 0.175, d * 0.12, -1.74), (c * 0.14, d * 0.1, -1.9), (c * 0.045, d * 0.045, -2.02)], 9),
               [0.032, 0.034, 0.034, 0.032, 0.03, 0.026, 0.02, 0.012, 0.002], "edge", segs=6)
        w.ball((c * 0.172, d * 0.12, -1.74), 0.038, "dark", segs=6)
    w.lathe([(0.0, 0.04), (0.12, 0.052), (0.6, 0.0)], "glow", segs=4, at=(0, 0, -1.66), d=(0, 0, -1), smooth=False)   # what stays in


def bm_prisms(w):
    """Prismlock (Rifle): the prism hall's answer. A great open triangle stands point first across the barrel, and the
    prism hangs in the middle of it."""
    w.box((0, -0.08, 0.02), (0.055, 0.17, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    w.box((0, 0.045, -0.06), (0.075, 0.11, 0.3), "dark", 0.02)
    w.tube([(0, -0.01, 0.0), (0, -0.065, -0.035), (0, -0.055, -0.1), (0, 0.0, -0.13)], [0.011] * 4, "dark", segs=6)
    for s in (-1, 1):                                                                          # a split stock, two rails to one plate
        w.tube([(s * 0.02, 0.05, 0.08), (s * 0.075, 0.03, 0.22), (s * 0.05, 0.0, 0.42)], [0.02, 0.018, 0.018], "metal", segs=5, smooth=False)
    w.box((0, 0.0, 0.425), (0.16, 0.13, 0.045), "dark", 0.014)
    y = 0.05
    _bar(w, 0, y, -0.18, -0.93, 0.024, 0.02, "metal", 6, False)
    w.lathe([(0.0, 0.042), (0.2, 0.038)], "grip", segs=6, at=(0, y - 0.01, -0.14), d=(0, 0, -1), smooth=False)   # the off hand
    z0, z1, hw = -0.4, -0.79, 0.225
    tri = [(-hw, z0), (hw, z0), (0.0, z1)]
    inner = [(-hw * 0.62, z0 - 0.055), (hw * 0.62, z0 - 0.055), (0.0, z1 + 0.125)]
    for i in range(3):                                                                         # the frame, three bars with open corners
        j = (i + 1) % 3
        w.plate([tri[i], tri[j], inner[j], inner[i]], 0.024, "xz", at=(0, y, 0), slot="metal", edge="edge", k=0.014)
    for x, z in tri:
        w.lathe([(-0.045, 0.03), (-0.03, 0.045), (0.03, 0.045), (0.045, 0.03)], "dark", segs=6, at=(x, y, z), d=(0, 1, 0), smooth=False)
        w.ball((x, y + 0.045, z), 0.018, "glow", segs=6)
    w.gem((0, y, -0.515), 0.07, 0.15, "glow", 3, (0, 1, 0))                                     # the prism
    for x, z in ((-0.155, -0.47), (0.155, -0.47)):                                             # light in, light split
        w.tube([(x * 0.4, y, -0.505), (x, y, z)], [0.005, 0.009], "glow", segs=4)
    w.lathe([(0.0, 0.03), (0.02, 0.046), (0.04, 0.046), (0.055, 0.03)], "dark", segs=6, at=(0, y, -0.9), d=(0, 0, -1), smooth=False)
    w.tube([(0, 0.1, -0.02), (0, 0.15, -0.05), (0, 0.15, -0.2), (0, 0.1, -0.23)], [0.01] * 4, "metal", segs=5)
    for z in (-0.04, -0.2):
        w.lathe([(-0.012, 0.03), (0.012, 0.03)], "edge", segs=3, at=(0, 0.165, z), d=(0, 0, -1), smooth=False)   # three-sided sights
    with w.tier(5):
        for x in (-1, 1):
            w.gem((x * 0.29, y, -0.45), 0.024, 0.05, "glow", 3, (0, 1, 0))


def bm_sweep(w):
    """The Clock Hand (Burner): the beam's own clock. A toothed wheel over the fist and one long hand, with the ring
    before its point that the fire runs through."""
    w.box((0, -0.08, 0.02), (0.055, 0.17, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    w.box((0, 0.02, -0.04), (0.07, 0.09, 0.26), "dark", 0.016)
    y, cz = 0.075, 0.06
    n, r = 14, 0.19
    rim = []
    for k in range(n * 2):                                                                     # the wheel: teeth, rim, spokes
        for q, rr in ((-0.3, r if k % 2 else r * 0.87), (0.3, r if k % 2 else r * 0.87)):
            t = math.pi * (k + q) / n
            rim.append((math.cos(t) * rr, cz + math.sin(t) * rr))
    hole = [(math.cos(2 * math.pi * k / 24) * r * 0.66, y, cz + math.sin(2 * math.pi * k / 24) * r * 0.66) for k in range(24)]
    teeth = [v for v in rim]
    for i in range(len(teeth)):
        a0, a1 = teeth[i], teeth[(i + 1) % len(teeth)]
        q0, q1 = ((v[0] * 0.72 + 0.0, cz + (v[1] - cz) * 0.72) for v in (a0, a1))
        for s in (-1, 1):
            vs = [w.bm.verts.new((p[0], y + s * 0.017, p[1])) for p in (a0, a1, q1, q0)]
            w._face(vs, "metal", False)
        vs = [w.bm.verts.new((p[0], y + s * 0.017, p[1])) for p, s in ((a0, -1), (a1, -1), (a1, 1), (a0, 1))]
        w._face(vs, "metal", False)
    w.tube(hole, 0.02, "edge", segs=5, closed=True)
    for k in range(5):
        t = math.radians(72 * k + 54)
        w.tube([(0, y, cz), (math.cos(t) * r * 0.68, y, cz + math.sin(t) * r * 0.68)], [0.02, 0.014], "metal", segs=5, smooth=False)
    w.lathe([(-0.03, 0.05), (0.03, 0.055), (0.05, 0.035)], "dark", segs=10, at=(0, y, cz), d=(0, 1, 0), smooth=False)
    w.ball((0, y + 0.05, cz), 0.028, "glow", segs=8)
    for k in range(12):                                                                        # twelve hours, lit
        t = math.radians(30 * k)
        w.box((math.cos(t) * r * 0.79, y + 0.02, cz + math.sin(t) * r * 0.79), (0.014, 0.012, 0.014), "glow" if k % 3 == 0 else "edge", 0.002)
    yb = 0.06
    w.plate([(-0.03, 0.0), (0.03, 0.0), (0.045, -0.2), (0.03, -0.34), (0.03, -0.66), (-0.03, -0.66), (-0.03, -0.34), (-0.045, -0.2)], 0.024, "xz", at=(0, yb, 0), slot="metal", edge="edge", k=0.016)
    w.lathe([(0.0, 0.04), (0.28, 0.036)], "grip", segs=8, at=(0, 0.03, -0.31), d=(0, 0, -1))      # the off hand
    _ring_flat(w, 0, -0.745, 0.085, 0.021, "metal", 18, yb)                                        # the hand's ring
    _ring_flat(w, 0, -0.745, 0.06, 0.008, "glow", 16, yb)
    w.plate([(-0.05, -0.815), (0.05, -0.815), (0.085, -0.87), (0.0, -1.0), (-0.085, -0.87)], 0.026, "xz", at=(0, yb, 0), slot="edge", edge="edge", k=0.022)
    w.spike((0, yb, -0.68), (0, yb, -0.9), 0.022, "glow", 6, 0.01)
    w.tube(cr([(0.05, 0.05, 0.02), (0.11, 0.02, -0.12), (0.09, 0.02, -0.28), (0.035, 0.05, -0.4)], 9), 0.014, "cloth", segs=5)
    w.plate([(-0.03, 0.2), (0.03, 0.2), (0.07, 0.28), (-0.07, 0.28)], 0.02, "xz", at=(0, y, 0), slot="dark", edge="dark", k=0.004)   # its counterweight
    with w.tier(5):                                                                            # a second, shorter hand
        w.placed(Matrix.Translation((0, y + 0.04, cz)) @ Matrix.Rotation(math.radians(58), 4, "Y"),
                 lambda: w.plate([(-0.018, 0.0), (0.018, 0.0), (0.03, -0.17), (0.0, -0.27), (-0.03, -0.17)], 0.01, "xz", slot="edge", edge="edge", k=0.008))


def bm_off_leash(w):
    """Patient Hands (Gauntlets): the shackle it pulled out of the wall. A great cuff, broken open, rides the fist; its
    chain is torn short and swings."""
    for i, (y, r) in enumerate(((0.34, 0.118), (0.24, 0.125))):                                # bandage, wound and stitched
        w.lathe([(0.0, r * 0.9), (0.02, r), (0.05, r * 0.95), (0.06, r), (0.1, r * 0.92)], "cloth", segs=12, at=(0, y, 0), d=(0, -1, 0))
        w.tube([(-0.05, y - 0.02, r * 0.97), (-0.02, y - 0.07, r), (0.01, y - 0.025, r), (0.04, y - 0.075, r * 0.97)], 0.007, "dark", segs=4, smooth=False)
    w.lathe([(0.0, 0.105), (0.09, 0.1)], "cloth", segs=12, at=(0, 0.14, 0), d=(0, -1, 0))
    w.box((0, -0.07, 0.0), (0.2, 0.2, 0.2), "grip", 0.045)
    for x in (-0.068, -0.023, 0.023, 0.068):                                                   # bare knuckles, wired
        w.box((x, -0.185, 0.0), (0.042, 0.08, 0.17), "grip", 0.016)
        w.ball((x, -0.225, 0.045), 0.019, "glow", segs=6)
    a0, a1, R = math.radians(-58), math.radians(238), 0.205                                    # the cuff: open at the thumb, sprung wide
    pts = [(math.cos(a0 + (a1 - a0) * i / 14) * R, -0.09 + math.sin(a0 + (a1 - a0) * i / 14) * R * 1.05) for i in range(15)]
    ins = [(x * 0.74, -0.09 + (y + 0.09) * 0.74) for x, y in pts]
    for i in range(14):
        p0, p1, q0, q1 = pts[i], pts[i + 1], ins[i], ins[i + 1]
        vs = lambda ps, zz: [w.bm.verts.new((p[0], p[1], z)) for p, z in zip(ps, zz)]
        h = 0.085
        w._face(vs((p0, p1, p1, p0), (-h, -h, h, h)), "metal", False)
        w._face(vs((q0, q1, q1, q0), (-h, -h, h, h)), "metal", False)
        for z in (-h, h):
            w._face(vs((p0, p1, q1, q0), (z, z, z, z)), "metal", False)
    for z in (-0.088, 0.088):
        w.tube([(x, y, z) for x, y in pts], 0.014, "dark", segs=5)
    for e, s in ((0, 1), (14, -1)):                                                            # its broken ends, teeth of torn metal
        (x, y), (u, v) = pts[e], ins[e]
        for k in range(3):
            g = 0.15 + 0.35 * k
            b = Vector((u + (x - u) * g, v + (y - v) * g, -0.05 + 0.05 * k))
            w.spike(tuple(b), (b.x + s * (-0.03 - 0.02 * (k % 2)), max(b.y - 0.07 - 0.03 * (k % 2), -0.36), b.z), 0.032, "edge", 4, 0.002)
    for k in range(5):                                                                         # bolts, and the lamp that says it is out
        t = math.radians(5 + 42.5 * k)
        w.lathe([(0.0, 0.028), (0.018, 0.022), (0.02, 0.0)], "glow" if k == 2 else "edge", segs=6, at=(math.cos(t) * R * 0.99, -0.09 + math.sin(t) * R * 1.04, 0), d=(math.cos(t), math.sin(t), 0), smooth=False)
    x, yy = 0.235, 0.0                                                                          # three links, the last one torn
    for k in range(3):
        c = Vector((x + 0.045 * k, yy + 0.02 - 0.085 * k, 0))
        d = Vector((0.045, -0.085, 0)).normalized()
        m = Vector((-d.y, d.x, 0)) if k % 2 == 0 else Vector((0, 0, 1))
        m2 = m * 0.032
        top = 2 * math.pi if k < 2 else 1.45 * math.pi
        loop = [tuple(c + d * 0.055 * math.sin(t) + m2 * math.cos(t)) for t in [top * i / 10 for i in range(10 if k < 2 else 11)]]
        w.tube(loop, 0.014, "dark", segs=5, closed=k < 2)
    # its knuckles reach as far as the family's: one bar over them
    w.box((0, -0.295, 0), (0.17, 0.05, 0.1), "metal", 0.014)
    for s in (-1, 1):
        w.box((s * 0.075, -0.25, 0), (0.03, 0.1, 0.06), "dark", 0.008)
    w.lathe([(0.0, 0.03), (0.035, 0.0)], "glow", segs=6, at=(0, -0.32, 0), d=(0, -1, 0), smooth=False)
    w.box((0, -0.06, 0.12), (0.13, 0.13, 0.035), "metal", 0.01)
    w.box((0, -0.06, -0.12), (0.13, 0.13, 0.035), "metal", 0.01)


def bm_red_heat(a):
    """Containment Coat (Cinder Coat): the Crucible's hatches. A round bulkhead door with its valve wheel on each
    shoulder, and two stacks venting behind it."""
    yoke(a, line_from=0, flank_from=0)
    w = a.part("shoulder")
    w.dome(main_st(0.98), pipe="dark", pr=0.0095, square=0.8, nu=9, nv=7, thick=0.022)
    n = Vector((0.62, 0.74, -0.25)).normalized()
    c = Vector((0.105, 0.12, -0.015))
    w.lathe([(-0.05, 0.13), (0.0, 0.158), (0.035, 0.158), (0.05, 0.14), (0.055, 0.1), (0.07, 0.06), (0.075, 0.0)], "metal", segs=16, at=tuple(c), d=tuple(n), smooth=False)
    w.lathe([(0.03, 0.162), (0.045, 0.168), (0.062, 0.155), (0.054, 0.138)], "dark", segs=16, at=tuple(c), d=tuple(n))
    u = n.cross(Vector((0, 0, 1))).normalized()
    v = n.cross(u)
    for k in range(8):                                                                         # dogs round the door
        t = math.radians(45 * k + 22)
        p = c + (u * math.cos(t) + v * math.sin(t)) * 0.149 + n * 0.055
        w.lathe([(0.0, 0.018), (0.016, 0.014), (0.018, 0.0)], "edge", segs=6, at=tuple(p), d=tuple(n), smooth=False)
    w.lathe([(0.055, 0.1), (0.062, 0.1), (0.062, 0.078), (0.055, 0.078)], "glow", segs=16, at=tuple(c), d=tuple(n))   # the heat behind it
    hub = c + n * 0.135                                                                         # the valve wheel
    w.tube([tuple(hub + (u * math.cos(t) + v * math.sin(t)) * 0.088) for t in [2 * math.pi * k / 18 for k in range(18)]], 0.0145, "edge", segs=6, closed=True)
    for k in range(4):
        t = math.radians(90 * k + 20)
        w.tube([tuple(hub), tuple(hub + (u * math.cos(t) + v * math.sin(t)) * 0.088)], 0.0105, "edge", segs=5)
    w.tube([tuple(c + n * 0.06), tuple(hub + n * 0.01)], [0.03, 0.022], "dark", segs=8)
    for x, z, h in ((0.015, 0.15, 0.3), (0.105, 0.165, 0.225)):                                  # the stacks
        w.tube([(x, 0.02, z), (x, h * 0.7, z + 0.02), (x + 0.01, h, z + 0.05)], [0.036, 0.034, 0.034], "metal", segs=8)
        d = Vector((0.01, h * 0.3, 0.03)).normalized()
        w.lathe([(0.0, 0.037), (0.01, 0.048), (0.035, 0.048), (0.04, 0.03)], "dark", segs=10, at=(x + 0.01, h - 0.02, z + 0.047), d=tuple(d))
        w.lathe([(0.0, 0.032), (0.005, 0.0)], "glow", segs=8, at=(x + 0.0105, h + 0.018, z + 0.053), d=tuple(d))
        for j in range(2):
            w.lathe([(0.0, 0.036), (0.008, 0.042), (0.016, 0.036)], "edge", segs=8, at=(x, 0.09 + 0.06 * j, z + 0.006), d=(0, 1, 0.1))
    cp = a.part("cap")
    for j, s in enumerate((1.0, 0.9)):                                                           # insulation, strapped
        cp.dome([(z, x, y - 0.062 * j, r * s, a0, a1) for z, x, y, r, a0, a1 in under_st(0.98)], "cloth", pipe="dark", square=0.85, nu=7, nv=6)
    cp.box((0.165, -0.1, 0.0), (0.03, 0.06, 0.05), "metal", 0.008)
    cp.ball((0.182, -0.1, 0.0), 0.014, "glow", segs=6)
    with w.tier(5):                                                                             # a third stack
        w.tube([(-0.055, 0.04, 0.13), (-0.055, 0.17, 0.15)], [0.026, 0.026], "metal", segs=8)
        w.lathe([(0.0, 0.03), (0.01, 0.037), (0.03, 0.037), (0.034, 0.0)], "glow", segs=8, at=(-0.055, 0.16, 0.149), d=(0, 1, 0.1))


def bm_locked_on(a):
    """Emitter Array (Longsight Board): one bank of its shoulder guns. Three long emitters fan out like a hand of cards,
    no two the same length, off one drum."""
    for form in kit.FORMS:
        w = a.part("back", form)
        spine(w)
        f = Flat(w)
        f.put(lambda: w.lathe([(-0.02, 0.1), (0.0, 0.118), (0.05, 0.118), (0.065, 0.095), (0.07, 0.0)], "dark", segs=14, at=(-0.07, -0.05, 0.0), d=(0, 0, 1), smooth=False))
        f.put(lambda: w.lathe([(0.07, 0.07), (0.082, 0.05), (0.084, 0.0)], "glow", segs=12, at=(-0.07, -0.05, 0.0), d=(0, 0, 1)))
        for ang, ln, r in ((-52, 0.46, 0.04), (4, 0.52, 0.046), (62, 0.56, 0.043)):
            t = math.radians(ang)
            d = Vector((math.sin(t), math.cos(t), 0.0))
            q = Vector((d.y, -d.x, 0))
            o = Vector((-0.07, -0.05, 0.035))

            def gun(d=d, q=q, o=o, ln=ln, r=r):
                p = lambda u, z=0.0, s=0.0: tuple(o + d * u + q * s + Vector((0, 0, z)))
                w.tube([p(0.06), p(ln * 0.42)], [r * 1.25, r * 1.05], "metal", segs=6, smooth=False)        # breech
                for s in (-1, 1):                                                              # two rails, the charge between
                    w.tube([p(ln * 0.36, 0.0, s * r * 0.8), p(ln * 0.95, 0.0, s * r * 0.66)], [r * 0.42, r * 0.3], "metal", segs=5, smooth=False)
                w.tube([p(ln * 0.42), p(ln * 0.84)], [r * 0.26, r * 0.2], "glow", segs=5)
                for u in (0.5, 0.64, 0.78):
                    w.lathe([(-0.008, r * 1.12), (0.008, r * 1.12)], "dark", segs=6, at=p(ln * u), d=tuple(d), smooth=False)
                w.lathe([(0.0, r * 1.0), (0.018, r * 1.45), (0.04, r * 1.45), (0.05, r * 0.9)], "edge", segs=8, at=p(ln * 0.92), d=tuple(d), smooth=False)
                w.ball(p(ln * 0.92 + 0.045), r * 0.72, "glow", segs=8)                          # the lens
                w.box(p(ln * 0.28, r * 1.15), (0.03, 0.03, 0.025), "edge", 0.005)
            f.put(gun)
        f.rod(cr([(-0.15, -0.1, 0.02), (-0.27, -0.08, 0.02), (-0.31, 0.03, 0.02), (-0.27, 0.12, 0.03)], 9), [0.013] * 9, "cloth", segs=5, mirror=False)   # cables
        f.rod(cr([(0.02, -0.12, 0.02), (0.15, -0.14, 0.01), (0.25, -0.05, 0.02), (0.24, 0.07, 0.03)], 9), [0.013] * 9, "cloth", segs=5, mirror=False)
        f.put(lambda: w.box((0.02, -0.17, 0.01), (0.2, 0.05, 0.035), "metal", 0.01))
        with w.tier(5):                                                                        # ranging fins
            for ang in (-84, 94):
                t = math.radians(ang)
                f.rod([(-0.07 + math.sin(t) * 0.1, -0.05 + math.cos(t) * 0.1, 0.03), (-0.07 + math.sin(t) * 0.25, -0.05 + math.cos(t) * 0.25, 0.03)], [0.016, 0.003], "edge", segs=5, mirror=False)


WEAPONS = {"bm_three_wells": bm_three_wells, "bm_safe_tiles": bm_safe_tiles, "bm_high_dry": bm_high_dry, "bm_spout_brood": bm_spout_brood,
           "bm_egg_clutch": bm_egg_clutch, "bm_lash": bm_lash, "bm_venom_weave": bm_venom_weave, "bm_spreading_gloom": bm_spreading_gloom,
           "bm_left_in": bm_left_in, "bm_prisms": bm_prisms, "bm_sweep": bm_sweep, "bm_off_leash": bm_off_leash}
CORES = {"bm_ninth_wave": bm_ninth_wave, "bm_borrowed_sac": bm_borrowed_sac, "bm_red_heat": bm_red_heat}
BOARDS = {"bm_breakwater": bm_breakwater, "bm_lily_pads": bm_lily_pads, "bm_locked_on": bm_locked_on}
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
