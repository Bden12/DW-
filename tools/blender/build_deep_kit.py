"""Builds the Lantern Deep's mine kit in Blender: art/deep/<id>.glb for the game and art/deep/src/<id>.blend to
open and edit by hand (step 402, GDD 20).

    blender --background --python build_deep_kit.py -- [id ...]

A flooded mine the drowned kingdom dug by lantern light: tarred timber, iron straps, brass lamps gone cold, wet
rock and sea-glass seams. Worn by water and use, never tech. Godot coordinates (x right, y up, +z into the
room for wall pieces, whose foot is at z = 0). Material slots are names only; `DeepKit` swaps each by name:
    timber  endgrain (pale cut ends)  iron  brass  rock  glass (deepglass, aether)  moss (glowmoss)  canvas
    rope  bone  pane (lamp glass)  wick (a lit lamp)  dark  quartz (the Crystal Galleries, step 422)
    globe (a great lamp's glass, burning, step 435)  shell (beaten metal gone dark green: the Drowned Gate's beetle, step 441)
Every piece has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402  (the camp's Prop class: bevelled boxes, cylinders, rings)

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "deep")
SRC = os.path.join(OUT, "src")

COLORS = {"timber": (0.2, 0.14, 0.09, 1), "endgrain": (0.42, 0.31, 0.2, 1), "iron": (0.12, 0.12, 0.13, 1),
          "brass": (0.62, 0.42, 0.18, 1), "rock": (0.2, 0.21, 0.24, 1), "glass": (0.25, 0.9, 0.7, 1),
          "moss": (0.55, 0.8, 0.35, 1), "canvas": (0.4, 0.34, 0.25, 1), "rope": (0.45, 0.36, 0.22, 1),
          "bone": (0.7, 0.64, 0.5, 1), "pane": (0.7, 0.6, 0.4, 0.4), "wick": (1.0, 0.7, 0.3, 1), "shell": (0.1, 0.15, 0.13, 1), "quartz": (0.8, 0.78, 0.76, 1), "globe": (1.0, 0.72, 0.36, 1), "dark": (0.02, 0.02, 0.03, 1)}
SLOTS = list(COLORS)
BUDGET = {"frame": 1500, "half_frame": 900, "cart": 1900, "cart_wreck": 1700, "crook_lamp": 1000, "crook_lamp_lit": 1000,
          "seam_a": 900, "seam_b": 900, "seam_c": 500, "seam_cracked": 1500, "column": 700, "stalagmites": 800,
          "rubble": 900, "boulder": 340, "stores": 1500, "tools": 900, "hoist": 1900, "glowmoss": 900, "planks": 700,
          "lampstead": 5600, "rail": 480, "ribs": 1500,
          "lamp_bench": 5200, "glowseed": 500, "blast_cap": 300,
          "gate_post": 3000, "gate_post_lit": 3000, "great_lamp": 1200, "iron_scrap": 1500, "gate_bars": 1600,      # step 435, the Lode Warden's hall
          "door_leaf_l": 4200, "door_leaf_r": 4200, "door_jamb": 2600, "door_lock": 2600, "great_lamp_out": 1200,      # step 441, the Drowned Gate
          # Step 422, the biomes. Each stands in for a mine piece and keeps its footprint (DeepBiome.SWAP).
          "quartz_arch": 900, "quartz_half": 500, "quartz_column": 700, "quartz_cluster": 500, "quartz_chips": 700, "geode": 700, "quartz_fang": 300, "quartz_log": 500,
          "rib_arch": 1700, "rib_half": 700, "spine_column": 1500, "tusks": 700, "bone_rubble": 900, "vertebra": 600, "ammonite": 1300, "skull": 2200,
          # Step 446, the Basalt Organ.
          "pipe_arch": 1700, "pipe_half": 700, "pipe_column": 1000, "pipe_steps": 500, "pipe_rubble": 700, "pipe_drum": 300, "pipe_log": 600, "pipe_organ": 2600, "pipe_fist": 500, "pipe_vent": 600}

bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)


# --- Shapes -----------------------------------------------------------------------------------

def lump(p, c, radii, seed, slot="rock", sub=2, flat=0.6, smooth=False):
    """A faceted lump of rock sitting at c (its foot flattened and sunk a little)."""
    res = bmesh.ops.create_icosphere(p.bm, subdivisions=sub, radius=1.0)
    rx, ry, rz = radii
    for v in res["verts"]:
        n = v.co.normalized()
        k = 0.8 + 0.32 * (1.0 - abs(noise.noise(n * 1.5 + Vector((seed, seed * .7, -seed))))) - 0.1 + 0.13 * noise.noise(n * 3.4 + Vector((seed, 0, 0)))
        q = Vector((n.x * rx * k, n.y * ry * k, n.z * rz * k))
        q.y = max(q.y, -ry * flat * 0.5)
        v.co = q + Vector(c)
    p._finish(res["verts"], slot, 0.0, smooth=smooth)


def shard(p, foot, tip_at, r, slot="glass", segs=6, seed=0):
    """A crystal: an uneven prism from foot to a chisel tip."""
    a, b = Vector(foot), Vector(tip_at)
    d = b - a
    m = bp._align_z(d)
    rng = random.Random(seed)
    rad = [r * rng.uniform(.72, 1.15) for _ in range(segs)]
    ln = d.length
    lower = [p.bm.verts.new(a + m @ Vector((math.cos(math.tau * k / segs) * rad[k] * .8, math.sin(math.tau * k / segs) * rad[k] * .8, 0))) for k in range(segs)]
    upper = [p.bm.verts.new(a + m @ Vector((math.cos(math.tau * k / segs) * rad[k], math.sin(math.tau * k / segs) * rad[k], ln * rng.uniform(.62, .8)))) for k in range(segs)]
    top = p.bm.verts.new(b)
    new = []
    for k in range(segs):
        j = (k + 1) % segs
        new.append(p.bm.faces.new([lower[k], lower[j], upper[j], upper[k]]))
        new.append(p.bm.faces.new([upper[k], upper[j], top]))
    new.append(p.bm.faces.new(list(reversed(lower))))
    for f in new:
        f.material_index = SLOTS.index(slot)
        f.smooth = False


def cluster(p, c, n, h, spread, seed, lean=(0, 0), r=.13, slot="glass"):
    """Shards fanning out of one root, tall in the middle."""
    rng = random.Random(seed)
    for i in range(n):
        a = math.tau * i * .618
        u = math.sqrt(i / max(n - 1, 1))
        x, z = math.cos(a) * spread * u, math.sin(a) * spread * u
        ln = h * (1.05 - .62 * u) * rng.uniform(.8, 1.15)
        tip_at = (c[0] + x * 2.1 + lean[0] * ln, c[1] + ln, c[2] + z * 2.1 + lean[1] * ln)
        shard(p, (c[0] + x, c[1] - .1, c[2] + z), tip_at, r * (1.15 - .5 * u) * rng.uniform(.8, 1.2), slot, seed=seed * 31 + i)


def beam(p, a, b, w=.26, d=.26, slot="timber", bevel=.03, ends=True):
    """A hewn timber from a to b, its cut ends pale."""
    a, b = Vector(a), Vector(b)
    mid, ln = (a + b) / 2, (b - a).length
    m = bp._align_z(b - a)
    res = bmesh.ops.create_cube(p.bm, size=1.0)
    for v in res["verts"]:
        v.co = mid + m @ Vector((v.co.x * w, v.co.y * d, v.co.z * ln))
    p._finish(res["verts"], slot, bevel)
    if ends:
        for s, e in ((-1, a), (1, b)):
            res = bmesh.ops.create_cube(p.bm, size=1.0)
            for v in res["verts"]:
                v.co = e + m @ Vector((v.co.x * w * .8, v.co.y * d * .8, v.co.z * .012 + s * .004))
            p._finish(res["verts"], "endgrain")


def strap(p, c, w, h=.09, slot="iron"):
    p.box(c, (w, h, w), slot, .012)


def rope(p, pts, r=.028, slot="rope", segs=5):
    for a, b in zip(pts, pts[1:]):
        p.cyl(a, b, r, slot, segs=segs, caps=False)


def sag(a, b, drop, n=6):
    return [tuple(a[k] + (b[k] - a[k]) * i / n - (drop * 4 * (i / n) * (1 - i / n) if k == 1 else 0) for k in range(3)) for i in range(n + 1)]


def chain_links(p, a, b, n, r=.05):
    for i in range(n):
        t = (i + .5) / n
        c = tuple(a[k] + (b[k] - a[k]) * t for k in range(3))
        p.ring(c, r, .018, .018, "iron", segs=6, axis="z" if i % 2 else "y")


def lantern(p, c, r=.17, lit=False):
    """A brass cage lamp hanging from its ring at c."""
    x, y, z = c
    p.ring((x, y - .04, z), .05, .016, .016, "brass", segs=8)
    p.cyl((x, y - .2, z), (x, y - .08, z), r * 1.15, "brass", segs=8, r2=.03)
    p.cyl((x, y - .24, z), (x, y - .2, z), r * 1.2, "brass", segs=8)
    p.cyl((x, y - .56, z), (x, y - .24, z), r * .78, "wick" if lit else "pane", segs=8, caps=False)
    if not lit:
        p.cyl((x, y - .54, z), (x, y - .36, z), .035, "dark", segs=5)
    for k in range(4):
        a = math.tau * (k + .5) / 4
        p.cyl((x + math.cos(a) * r, y - .57, z + math.sin(a) * r), (x + math.cos(a) * r, y - .22, z + math.sin(a) * r), .014, "brass", segs=4, caps=False)
    p.cyl((x, y - .64, z), (x, y - .56, z), r * .9, "brass", segs=8, r2=r * 1.2)


# --- Timbering --------------------------------------------------------------------------------

def frame(p):
    """A pit frame over a 5 m opening (posts at x = +-2.2, spanning z = 0): posts, cap, knee braces, a dead lamp."""
    for s in (-1, 1):
        beam(p, (2.28 * s, -.1, 0), (2.12 * s, 3.05, .02), .34, .34)
        beam(p, (2.1 * s, 2.05, 0), (1.15 * s, 3.02, 0), .2, .2)
        strap(p, (2.24 * s, .5, 0), .4)
        strap(p, (2.15 * s, 2.3, .01), .39)
        lump(p, (2.3 * s, 0, .12), (.42, .3, .4), 3.1 + s, sub=1)
        p.box((2.13 * s, 2.86, .2), (.16, .3, .05), "iron", .01)
    beam(p, (-2.75, 3.2, 0), (2.75, 3.16, 0), .4, .36)
    beam(p, (-2.5, 3.44, .16), (2.6, 3.42, -.1), .16, .22)
    for x in (-1.4, -.1, 1.3):
        beam(p, (x, 3.5, -.75), (x + .08, 3.5, .75), .22, .1, ends=False)
    rope(p, sag((-1.8, 3.0, .2), (1.1, 3.02, .2), .34))
    lantern(p, (.62, 2.86, .2), .15)


def half_frame(p):
    """A leaning support against a wall: a post, a short cap into the rock, a brace, wedges."""
    beam(p, (0, -.1, 1.02), (.04, 2.78, .78), .32, .32)
    beam(p, (.04, 2.9, 1.3), (.04, 2.96, -.5), .3, .32)
    beam(p, (0, 1.7, .86), (.02, 2.75, -.05), .18, .18)
    strap(p, (.01, .55, .97), .38)
    strap(p, (.03, 2.35, .82), .37)
    p.box((.02, 2.72, .84), (.42, .06, .24), "endgrain", .01, rot=(0, 0, 6))
    lump(p, (.1, 0, 1.05), (.44, .28, .42), 5.2, sub=1)
    rope(p, [(.18, 2.2, .85), (.22, 1.7, .97), (.2, 1.15, 1.0), (.25, .9, 1.05)], .022)


def rail(p):
    """2.5 m of sledge track along z: two worn timber runners on sleepers, one iron-shod."""
    rng = random.Random(4)
    for z in (-.95, -.3, .4, 1.0):
        beam(p, (-.8 + rng.uniform(-.08, .08), .02, z), (.82 + rng.uniform(-.08, .08), .02, z + rng.uniform(-.06, .06)), .2, .09, bevel=.015)
    for x in (-.52, .52):
        beam(p, (x, .1, -1.25), (x, .1, 1.25), .1, .1, "timber", .012, ends=False)
        p.box((x, .158, 0), (.07, .02, 2.48), "iron", .004)


def planks(p):
    """Duckboards over wet ground (2.4 x 1.4 m), one board gone."""
    rng = random.Random(12)
    for i in range(8):
        if i == 5:
            continue
        z = -1.1 + .31 * i
        p.box((rng.uniform(-.06, .06), .07 + rng.uniform(0, .015), z), (1.42, .05, .26), "timber", .012, rot=(rng.uniform(-1.5, 1.5), rng.uniform(-4, 4), rng.uniform(-1.5, 1.5)))
    for x in (-.5, .5):
        beam(p, (x, .02, -1.25), (x, .02, 1.25), .12, .07, bevel=.01)


# --- Working gear -----------------------------------------------------------------------------

def _tub(p, c, rot=(0, 0, 0), wheels=(0, 1, 2, 3)):
    """An ore tub, built round its own origin then turned and placed."""
    before = set(p.bm.verts)
    for s in (-1, 1):
        for k in range(3):
            p.box((s * (.52 + .05 * k), .5 + .21 * k, 0), (.06, .2, 1.5 + .06 * k), "timber", .012, rot=(0, 0, -13 * s))
            p.box((0, .5 + .21 * k, s * (.72 + .03 * k)), (1.0 + .1 * k, .2, .06), "timber", .012, rot=(8 * s, 0, 0))
        for z in (-.5, .5):
            p.box((s * .615, .72, z), (.03, .66, .1), "iron", .006, rot=(0, 0, -13 * s))
        p.box((s * .68, 1.03, 0), (.08, .06, 1.72), "iron", .01)
        p.box((0, 1.03, s * .82), (1.4, .06, .08), "iron", .01)
    p.box((0, .38, 0), (1.0, .08, 1.5), "timber", .01)
    p.box((0, .3, 0), (.3, .1, 1.75), "iron", .015)
    for i in wheels:
        x, z = (-.55, .55)[i % 2], (-.46, .46)[i // 2]
        p.cyl((x - .05, .23, z), (x + .05, .23, z), .23, "iron", segs=12)
        p.cyl((x - .075, .23, z), (x + .075, .23, z), .07, "brass", segs=8)
    m = bp._euler(rot)
    for v in p.bm.verts:
        if v not in before:
            v.co = m @ v.co + Vector(c)


def cart(p):
    """An ore tub heaped with rock and deepglass."""
    _tub(p, (0, .02, 0))
    for i, (x, z, r) in enumerate(((-.25, -.4, .33), (.22, -.15, .36), (-.12, .28, .38), (.28, .48, .28), (-.3, .55, .22))):
        lump(p, (x, .9, z), (r, r * .8, r), 2.3 * i + 1, sub=1)
    cluster(p, (.02, 1.0, .1), 6, .52, .16, 5, r=.075)
    cluster(p, (-.2, 1.0, -.42), 4, .34, .1, 8, r=.06)


def cart_wreck(p):
    """A tub on its side, a wheel off, its load spilled toward +z."""
    _tub(p, (-.2, .62, .1), rot=(0, 24, 97), wheels=(0, 1, 2))
    p.cyl((.95, .05, .9), (.98, .14, .92), .23, "iron", segs=12)
    for i, (x, z, r) in enumerate(((.7, .1, .3), (1.1, .4, .22), (.8, -.5, .24), (1.45, -.1, .17), (1.3, .95, .13))):
        lump(p, (x, 0, z), (r, r * .8, r), 1.7 * i + 2, sub=1)
    cluster(p, (1.0, .05, -.1), 5, .3, .12, 3, lean=(.3, .2), r=.055)


def stores(p):
    """Barrels, a crate and a tarred sack under canvas, against a wall."""
    for x, z, h in ((-.75, .5, .95), (-.05, .42, .95), (-.42, 1.12, .8)):
        p.cyl((x, 0, z), (x, h * .5, z), .27, "timber", segs=11, r2=.33)
        p.cyl((x, h * .5, z), (x, h, z), .33, "timber", segs=11, r2=.27)
        for y in (.14, .5, .86):
            p.cyl((x, h * y - .03, z), (x, h * y + .03, z), .3 + .045 * (1 - abs(y - .5) * 2.4), "iron", segs=11, caps=False)
        p.cyl((x, h - .02, z), (x, h + .004, z), .235, "endgrain", segs=11)
    p.box((.78, .32, .52), (.78, .62, .72), "timber", .03, rot=(0, -9, 0))
    for y in (.1, .54):
        p.box((.78, y, .52), (.82, .06, .76), "iron", .008, rot=(0, -9, 0))
    lump(p, (.72, .72, .5), (.36, .24, .3), 9.4, "canvas", sub=2, smooth=True)
    lump(p, (.32, .1, 1.2), (.3, .22, .24), 4.4, "canvas", sub=2, smooth=True)
    rope(p, [(.2, .3, 1.1), (.34, .35, 1.2), (.46, .28, 1.3)], .022)


def tools(p):
    """Picks and a shovel leaned on the wall, a coil of rope, a keg."""
    for x, tilt in ((-.5, 7), (-.12, -5)):
        t = math.tan(math.radians(tilt))
        p.cyl((x, 0, .55), (x + 1.35 * t, 1.35, .14), .03, "timber", segs=6)
        c = (x + 1.27 * t, 1.27, .165)
        p.cyl(c, (c[0] - .36, c[1] - .1, c[2] + .02), .045, "iron", segs=5, r2=.008)
        p.cyl(c, (c[0] + .36, c[1] - .1, c[2] + .02), .045, "iron", segs=5, r2=.012)
    p.cyl((.3, .25, .42), (.36, 1.4, .1), .028, "timber", segs=6)
    p.box((.295, .16, .45), (.24, .34, .03), "iron", .01, rot=(-16, 0, 2))
    for k in range(4):
        p.ring((.85, .05 + .075 * k, .55), .27 - .012 * k, .07, .07, "rope", segs=14, axis="y")
    lantern(p, (-.95, .68, .5), .15)


def hoist(p):
    """A windlass over a flooded shaft mouth: A-frames, drum and crank, a bucket on its chain."""
    n = 11
    for k in range(n):
        a = math.tau * k / n
        lump(p, (math.cos(a) * 1.32, 0, math.sin(a) * 1.32), (.36, .3, .33), k * 1.9 + .4, sub=1)
    p.cyl((0, .03, 0), (0, .05, 0), 1.16, "dark", segs=18)
    for s in (-1, 1):
        beam(p, (1.5 * s, -.05, -.85), (1.42 * s, 2.45, .04), .2, .2)
        beam(p, (1.5 * s, -.05, .85), (1.42 * s, 2.45, -.04), .2, .2)
        beam(p, (1.48 * s, .95, -.55), (1.48 * s, .95, .55), .12, .14, ends=False)
        p.box((1.42 * s, 2.2, 0), (.28, .3, .3), "iron", .02)
    p.cyl((-1.75, 2.2, 0), (1.75, 2.2, 0), .055, "iron", segs=8)
    p.cyl((-.8, 2.2, 0), (.8, 2.2, 0), .2, "timber", segs=12)
    for i in range(8):
        p.cyl((-.44 + .1 * i, 2.2, 0), (-.36 + .1 * i, 2.2, 0), .235, "rope", segs=10)
    p.box((1.8, 2.02, 0), (.05, .42, .06), "iron", .01)
    p.cyl((1.8, 1.84, 0), (2.05, 1.84, 0), .035, "timber", segs=6)
    chain_links(p, (0, 1.98, .2), (0, 1.3, .1), 7, .06)
    p.cyl((0, .72, .08), (0, 1.18, .08), .24, "timber", segs=10, r2=.31)
    for y, r in ((.8, .265), (1.1, .312)):
        p.cyl((0, y - .03, .08), (0, y + .03, .08), r, "iron", segs=10, caps=False)
    cluster(p, (0, 1.12, .08), 5, .3, .1, 14, r=.06)


# --- Lamps ------------------------------------------------------------------------------------

def _crook(p, lit):
    """A waylamp: a horn-shaped crook of blackened timber in a cairn, a brass lamp at its tip."""
    pts = [(0, -.1, 0), (-.05, .8, 0), (-.04, 1.6, 0), (.06, 2.25, 0), (.3, 2.66, 0), (.64, 2.74, 0), (.88, 2.56, 0)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.cyl(a, b, .125 - .014 * i, "timber", segs=8, r2=.125 - .014 * (i + 1), caps=i in (0, 5))
    for y in (.75, 1.55):
        p.cyl((-.05, y - .05, 0), (-.05, y + .05, 0), .13, "brass", segs=8)
    for i, (x, z, r) in enumerate(((.24, .1, .3), (-.22, .2, .28), (-.1, -.26, .3), (.2, -.2, .22), (.02, .34, .18))):
        lump(p, (x, 0, z), (r, r * .8, r), i * 2.7 + 1, sub=1)
    chain_links(p, (.88, 2.56, 0), (.88, 2.36, 0), 3, .04)
    lantern(p, (.88, 2.36, 0), .19, lit)


def crook_lamp(p):
    _crook(p, False)


def crook_lamp_lit(p):
    _crook(p, True)


def lampstead(p):
    """A stop: a ring of worn slabs the beetle docks in, four horned pylons leaning over it, moss braziers."""
    rng = random.Random(21)
    n = 20
    for k in range(n):                                                    # the ring of slabs
        a0 = 360.0 * k / n + 1.2
        p.ring((0, .05 + rng.uniform(-.015, .015), 0), 3.25, .85, .16, "rock", segs=60, a0=a0, a1=a0 + 360.0 / n - 2.4, axis="y", bevel=.02)
    p.ring((0, .1, 0), 2.72, .07, .1, "brass", segs=48, axis="y")
    for k in range(4):
        a = math.radians(45 + 90 * k)
        cx, cz = math.cos(a), math.sin(a)
        pts = [(4.05, -.1), (4.12, .9), (3.98, 1.9), (3.55, 2.8), (2.9, 3.38), (2.25, 3.55)]
        for i, ((r0, y0), (r1, y1)) in enumerate(zip(pts, pts[1:])):
            p.cyl((cx * r0, y0, cz * r0), (cx * r1, y1, cz * r1), .27 - .042 * i, "bone" if i > 2 else "timber", segs=9, r2=.27 - .042 * (i + 1), caps=i in (0, 4))
        for r0, y0, rr in ((4.11, .75, .265), (4.04, 1.55, .24), (3.72, 2.44, .2)):
            p.cyl((cx * r0, y0 - .07, cz * r0), (cx * r0, y0 + .07, cz * r0), rr, "brass", segs=9)
        for i in range(4):
            b = a + (i - 1.5) * .11
            lump(p, (math.cos(b) * (4.2 + .16 * (i % 2)), 0, math.sin(b) * (4.2 + .16 * (i % 2))), (.38, .32, .36), i * 1.3 + k * 3, sub=1)
        chain_links(p, (cx * 2.3, 3.5, cz * 2.3), (cx * 2.3, 3.2, cz * 2.3), 4, .045)
        lantern(p, (cx * 2.3, 3.2, cz * 2.3), .2, True)


def _great(p, c, r, lit):
    """One of the mine's great lamps: a glass globe in a brass cage. The Lode Warden ate five of them."""
    res = bmesh.ops.create_uvsphere(p.bm, u_segments=18, v_segments=11, radius=r)
    for v in res["verts"]:
        v.co = Vector((v.co.x, v.co.z * 1.06, v.co.y)) + Vector(c)
    p._finish(res["verts"], "globe" if lit else "pane", 0.0, smooth=True)
    x, y, z = c
    if not lit:                                                           # the cold wick inside
        p.cyl((x, y - r * .8, z), (x, y - r * .1, z), r * .1, "dark", segs=6)
    for k in range(6):
        a = math.tau * k / 6
        pts = [(x + math.cos(a) * math.sin(t) * r * 1.07, y - math.cos(t) * r * 1.13, z + math.sin(a) * math.sin(t) * r * 1.07) for t in (.35, .85, 1.35, 1.85, 2.35, 2.8)]
        for q0, q1 in zip(pts, pts[1:]):
            p.cyl(q0, q1, r * .055, "brass", segs=5, caps=False)
    p.ring((x, y, z), r * 1.1, r * .07, r * .16, "brass", segs=18, axis="y")
    p.cyl((x, y + r * .95, z), (x, y + r * 1.3, z), r * .5, "brass", segs=12, r2=r * .26)
    p.cyl((x, y - r * 1.25, z), (x, y - r * .92, z), r * .36, "brass", segs=12, r2=r * .52)


def _post(p, lit):
    """An iron lamp-post of the hall behind the Drowned Gate: four metres of cast iron on a cut-stone foot, a great lamp in the
    claws at its head. Thick enough to stop something very big, once."""
    for k in range(8):                                                    # the foot: worn blocks round a stepped plinth
        a = math.tau * (k + .5) / 8
        lump(p, (math.cos(a) * .86, 0, math.sin(a) * .86), (.34, .3, .34), k * 1.7 + 5, sub=1)
    p.cyl((0, -.1, 0), (0, .34, 0), .74, "rock", segs=8, r2=.7)
    p.cyl((0, .34, 0), (0, .62, 0), .52, "iron", segs=8, r2=.44)
    p.ring((0, .64, 0), .46, .07, .1, "brass", segs=16, axis="y")
    for k in range(4):                                                    # buttress fins
        a = math.tau * k / 4 + math.pi / 4
        for r0, y0, r1, y1 in ((.5, .3, .34, .95), (.34, .95, .22, 1.7)):
            p.cyl((math.cos(a) * r0, y0, math.sin(a) * r0), (math.cos(a) * r1, y1, math.sin(a) * r1), .085, "iron", segs=5)
    p.cyl((0, .6, 0), (0, 2.1, 0), .24, "iron", segs=10, r2=.19)
    p.cyl((0, 2.1, 0), (0, 3.55, 0), .19, "iron", segs=10, r2=.15)
    for y, r in ((1.72, .27), (2.1, .25), (2.95, .215)):
        p.cyl((0, y - .05, 0), (0, y + .05, 0), r, "brass", segs=12)
    p.cyl((0, 3.5, 0), (0, 3.72, 0), .16, "brass", segs=12, r2=.34)
    for k in range(4):                                                    # the claws that hold the lamp
        a = math.tau * k / 4
        pts = [(.2, 3.6), (.52, 3.74), (.66, 4.1), (.6, 4.5), (.42, 4.78)]
        for i, ((r0, y0), (r1, y1)) in enumerate(zip(pts, pts[1:])):
            p.cyl((math.cos(a) * r0, y0, math.sin(a) * r0), (math.cos(a) * r1, y1, math.sin(a) * r1), .075 - .012 * i, "iron", segs=6, r2=.075 - .012 * (i + 1))
    _great(p, (0, 4.2, 0), .44, lit)


def gate_post(p):
    _post(p, False)


def gate_post_lit(p):
    _post(p, True)


def great_lamp(p):
    """One broken free: it rolls, and it still burns."""
    _great(p, (0, 0, 0), .42, True)


def great_lamp_out(p):
    """And one that has gone cold."""
    _great(p, (0, 0, 0), .42, False)


# --- The Drowned Gate (step 441) ----------------------------------------------------------------
# Two leaves, 4.6 m wide each and taller to the middle, between stone jambs. Shut, they are one picture: the Glimmerwick seen from
# above in brass, a wing case to a leaf, and the round lock is the lamp in its belly. They open away from you (-z), as wings lift.

def _tube(p, pts, r0, r1, slot, segs=6):
    n = len(pts) - 1
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.cyl(a, b, r0 + (r1 - r0) * i / n, slot, segs=segs, r2=r0 + (r1 - r0) * (i + 1) / n, caps=i in (0, n - 1))


def _bend(pts, n=4):
    """More points along the same bend (Catmull-Rom)."""
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in range(2)))
    return out + [tuple(pts[-1])]


def _plate(p, pts, z0, z1, slot, inset=.0):
    """A sheet cut to an outline [(x, y)], domed: its rim at z0, its middle at z1."""
    cx, cy = sum(q[0] for q in pts) / len(pts), sum(q[1] for q in pts) / len(pts)
    loops = []
    for u, z in ((1.0, z0), (.8, z0 + (z1 - z0) * .62), (.45, z1)):
        loops.append([p.bm.verts.new((cx + (x - cx) * u, cy + (y - cy) * u, z)) for x, y in pts])
    mid = p.bm.verts.new((cx, cy, z1))
    faces = []
    n = len(pts)
    for a, b in zip(loops, loops[1:]):
        faces += [p.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)]
    faces += [p.bm.faces.new((loops[-1][i], loops[-1][(i + 1) % n], mid)) for i in range(n)]
    for f in faces:
        f.normal_update()
        if f.normal.z < 0:
            f.normal_flip()
        f.material_index = SLOTS.index(slot)
        f.smooth = True


def _leaf_top(x):
    """How high the leaf is, x metres from its hinge: a pointed arch with its fellow."""
    return 6.1 + 2.1 * math.sin(math.pi / 2 * x / 4.6) ** 1.25


def _leaf(p, s):
    """The hinge is at the origin and the leaf runs to x = 4.6 s. Its face is at z = +.2."""
    rng = random.Random(17 if s > 0 else 23)
    n = 9
    for i in range(n):                                                    # the planks, no two quite level
        x0, x1 = 4.56 * i / n, 4.56 * (i + 1) / n
        top = _leaf_top((x0 + x1) / 2) - .12 - rng.uniform(0, .1)
        z = rng.uniform(-.035, .035)
        p.box((s * (x0 + x1) / 2, top / 2 + .05, z), (x1 - x0 - .035, top - .1, .3), "timber", .02)
        p.box((s * (x0 + x1) / 2, top + .005, z), (x1 - x0 - .06, .02, .26), "endgrain", 0)
    p.box((s * 2.28, 3.4, -.05), (4.5, 6.4, .12), "dark", 0)              # no light through the joints
    arch = [(s * x, _leaf_top(x), 0) for x in (0, .6, 1.3, 2.0, 2.8, 3.6, 4.2, 4.56)]
    for a, b in zip(arch, arch[1:]):                                      # an iron rim round the top and down the meeting edge
        m = [(a[k] + b[k]) / 2 for k in range(3)]
        p.box(m, (math.dist(a, b) + .05, .2, .5), "iron", .02, rot=(0, 0, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))))
    p.box((s * 4.5, 4.1, 0), (.14, 8.1, .48), "iron", .015)
    p.box((s * .1, 3.05, 0), (.22, 6.1, .46), "iron", .02)
    for y in (.45, 5.55):                                                 # the great strap hinges: a knuckle, a bar, a forked end
        p.cyl((0, y - .34, 0), (0, y + .34, 0), .3, "iron", segs=12)
        p.cyl((0, y - .42, 0), (0, y - .34, 0), .22, "brass", segs=12)
        p.cyl((0, y + .34, 0), (0, y + .42, 0), .22, "brass", segs=12)
        p.box((s * 1.7, y, .2), (3.3, .32, .1), "iron", .02)
        _tube(p, [(s * 3.3, y, .22), (s * 3.75, y + .16, .22), (s * 4.0, y + .44, .22), (s * 3.86, y + .62, .22)], .085, .035, "iron")
        _tube(p, [(s * 3.3, y, .22), (s * 3.75, y - .16, .22), (s * 4.0, y - .4, .22)], .085, .035, "iron")
        for i in range(6):
            p.cyl((s * (.5 + .52 * i), y, .24), (s * (.5 + .52 * i), y, .33), .075, "brass", segs=7, r2=.04)
    # The wing case: from the shoulder by the lock, out and down to a point, with its ridges and its spots.
    rim = [(4.38, 5.35), (3.7, 5.6), (2.7, 5.35), (1.75, 4.65), (1.2, 3.6), (1.3, 2.55), (2.05, 1.7), (3.1, 1.2), (4.0, 1.05), (4.38, 1.02)]
    rim = _bend(rim, 3)
    _plate(p, [(s * x, y) for x, y in rim], .2, .46, "shell")
    _tube(p, [(s * x, y, .24) for x, y in rim], .12, .09, "brass", 7)
    for u in (.55, .78):
        ridge = [(4.38 + (x - 4.38) * u, 3.2 + (y - 3.2) * (u * .55 + .45)) for x, y in rim[2:-2]]
        _tube(p, [(s * x, y, .29 + .1 * (1 - abs(u - .5))) for x, y in ridge if math.hypot(x - 4.55, y - 3.4) > 1.3], .055, .035, "brass", 5)
    for x, y, r in ((2.5, 4.55, .2), (1.72, 3.3, .15), (2.6, 2.05, .18)):
        p.cyl((s * x, y, .26), (s * x, y, .42), r, "brass", segs=10, r2=r * .7)
    # Half its head, over the lock.
    head = _bend([(4.4, 6.35), (4.05, 6.3), (3.75, 6.0), (3.82, 5.65), (4.1, 5.5), (4.4, 5.48)], 3)
    _plate(p, [(s * x, y) for x, y in head], .22, .44, "shell")
    _tube(p, [(s * x, y, .24) for x, y in head], .07, .07, "brass", 6)
    p.cyl((s * 4.08, 5.92, .3), (s * 4.08, 5.92, .5), .13, "brass", segs=10, r2=.08)
    # Its legs and the long feeler, reaching over the planks.
    for pts in (((1.45, 4.35), (.85, 4.75), (.42, 4.5)), ((1.2, 3.3), (.7, 3.35), (.36, 2.95)), ((1.5, 2.2), (.95, 1.75), (.5, 1.75), (.36, 1.4))):
        _tube(p, [(s * x, y, .22) for x, y in _bend(pts, 2)], .085, .04, "brass")
    _tube(p, [(s * x, y, .24) for x, y in _bend(((3.95, 6.25), (3.65, 6.7), (3.1, 6.85), (2.5, 6.6), (2.25, 6.25), (2.5, 6.05)))], .06, .03, "brass")
    p.cyl((s * 2.5, 6.05, .2), (s * 2.5, 6.05, .3), .12, "brass", segs=8)
    for i in range(5):                                                    # barnacles and scars low down, where the sea stood
        lump(p, (s * rng.uniform(.6, 4.0), rng.uniform(.15, .8), .17), (.13, .11, .08), i * 2.3, "bone", sub=1)


def door_leaf_l(p):
    _leaf(p, 1)


def door_leaf_r(p):
    _leaf(p, -1)


def door_jamb(p):
    """A pillar of cut stone 7 m tall beside a leaf, bound in iron, with claws at its head for a great lamp (its middle: 7.55 up)."""
    rng = random.Random(41)
    y = -.1
    for i, h in enumerate((.9, 1.1, 1.0, 1.15, 1.0, 1.05, .85)):
        w = 1.75 - .07 * i
        p.box((rng.uniform(-.04, .04), y + h / 2, rng.uniform(-.04, .04)), (w, h - .05, w * .95), "rock", .09, rot=(0, rng.uniform(-3, 3), 0))
        y += h
    for yy, w in ((1.0, 1.76), (3.15, 1.62), (5.4, 1.48)):
        p.box((0, yy, 0), (w + .1, .2, w * .95 + .1), "iron", .025)
        for k in (-1, 0, 1):
            p.cyl((k * w * .34, yy, w * .475 + .03), (k * w * .34, yy, w * .475 + .13), .07, "brass", segs=7, r2=.035)
    # A drowned miner's lamp cut into each face, worn shallow.
    p.ring((0, 4.3, .78), .36, .08, .1, "brass", segs=16, axis="z")
    p.cyl((0, 4.3, .74), (0, 4.3, .84), .16, "brass", segs=8)
    p.cyl((0, y - .02, 0), (0, y + .16, 0), .62, "iron", segs=12, r2=.5)
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        pts = [(.36, y + .06), (.7, y + .22), (.78, y + .6), (.62, y + 1.0)]
        _tube(p, [(math.cos(a) * r, yy, math.sin(a) * r) for r, yy in pts], .095, .04, "iron")
    for k in range(7):
        a = math.tau * k / 7
        lump(p, (math.cos(a) * 1.0, 0, math.sin(a) * .95), (.42, .4, .4), k * 1.9 + 2, sub=1)


def door_lock(p):
    """The round lock over the meeting edge, the lamp in the beetle's belly: rings, eight bolts, a cradle. Centred; it turns about z."""
    p.cyl((0, 0, -.06), (0, 0, .12), 1.12, "iron", segs=28)
    p.ring((0, 0, .14), 1.02, .17, .16, "brass", segs=28, axis="z", bevel=.02)
    p.ring((0, 0, .16), .68, .09, .16, "brass", segs=24, axis="z")
    for k in range(8):
        a = math.tau * k / 8
        c, d = math.cos(a), math.sin(a)
        p.cyl((c * .72, d * .72, .13), (c * 1.42, d * 1.42, .13), .085, "iron", segs=7)
        p.cyl((c * 1.42, d * 1.42, .13), (c * 1.56, d * 1.56, .13), .12, "brass", segs=8, r2=.07)
        a += math.tau / 16
        p.cyl((math.cos(a) * .86, math.sin(a) * .86, .2), (math.cos(a) * .86, math.sin(a) * .86, .28), .06, "brass", segs=7, r2=.03)
    p.cyl((0, 0, .1), (0, 0, .2), .56, "dark", segs=20)
    for k in range(4):                                                    # the cradle that holds the lamp out
        a = math.tau * k / 4 + math.pi / 4
        _tube(p, [(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((.56, .16), (.6, .5), (.5, .82))], .06, .03, "iron")


def iron_scrap(p):
    """The mine's loose iron, dragged together by the lode: bent rails, a cart wheel, a length of chain. Centred, two metres long."""
    rng = random.Random(9)
    for i, (y, z, tilt) in enumerate(((.12, .1, .16), (-.16, -.08, -.22), (.02, -.24, .05))):
        pts = [(x, y + tilt * x + .16 * math.sin(x * 1.7 + i), z + .1 * math.cos(x * 2.1 + i * 2)) for x in (-1.15 + .1 * i, -.55, 0, .6, 1.2 - .15 * i)]
        for a, b in zip(pts, pts[1:]):
            m = [(a[k] + b[k]) / 2 for k in range(3)]
            ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
            for dy, h, w in ((-.055, .025, .13), (0, .1, .035), (.055, .04, .075)):
                p.box((m[0], m[1] + dy, m[2]), (math.dist(a, b) + .02, h, w), "iron", 0, rot=(0, 0, ang))
    p.ring((.42, .02, .3), .36, .07, .08, "iron", segs=18, axis="z")
    for k in range(6):
        a = math.tau * k / 6
        p.cyl((.42, .02, .3), (.42 + math.cos(a) * .33, .02 + math.sin(a) * .33, .3), .028, "iron", segs=5)
    p.cyl((.42, .02, .2), (.42, .02, .42), .075, "iron", segs=8)
    chain_links(p, (-.9, .2, .22), (.1, -.35, .3), 5, .1)
    for i in range(3):
        p.box((rng.uniform(-.8, .8), rng.uniform(-.2, .25), rng.uniform(-.15, .2)), (.42, .3, .03), "iron", .01, rot=(rng.uniform(-50, 50), rng.uniform(-40, 40), rng.uniform(-60, 60)))


def gate_bars(p):
    """The way in, shut behind you: iron bars as wide as one cell that come up out of the floor. Its foot is at y = 0."""
    for k in range(9):
        x = -2.4 + .6 * k; top = 3.0 + .22 * (k % 2)
        p.cyl((x, -.1, 0), (x, top, 0), .075, "iron", segs=6)
        p.cyl((x, top, 0), (x, top + .34, 0), .1, "iron", segs=6, r2=.012)
    for y in (.5, 1.65, 2.7):
        p.box((0, y, 0), (5.1, .16, .12), "iron", .012)
        for k in range(9):
            p.cyl((-2.4 + .6 * k, y, .04), (-2.4 + .6 * k, y, .11), .05, "brass", segs=6)


# --- Rock and glass ---------------------------------------------------------------------------

def _seam(p, seed, width, tall, n):
    """Deepglass bursting from a split in the wall at z = 0."""
    rng = random.Random(seed)
    for i in range(4):
        x = (i - 1.5) * width * .3
        lump(p, (x, rng.uniform(0, .25), .12), (.5, .42, .36), seed + i * 1.7, sub=1)
    for k in range(n):
        x = (k / max(n - 1, 1) - .5) * width
        cluster(p, (x, .25 + rng.uniform(0, .55), .15), 5, tall * rng.uniform(.6, 1.1), .16, seed * 7 + k, lean=(rng.uniform(-.25, .25), rng.uniform(.35, .75)), r=.12)


def seam_a(p):
    _seam(p, 3, 1.7, 1.25, 4)


def seam_b(p):
    _seam(p, 11, 2.4, .95, 5)


def seam_c(p):
    """A free-standing clump."""
    for i in range(3):
        a = math.tau * i / 3
        lump(p, (math.cos(a) * .32, 0, math.sin(a) * .32), (.36, .26, .34), 6.1 + i, sub=1)
    cluster(p, (0, .08, 0), 8, 1.15, .22, 17, r=.12)


def seam_cracked(p):
    """A blocked side passage (5 m wide): stacked slabs with glass light in the cracks. Blast it open."""
    rng = random.Random(33)
    for r in range(4):
        x = -2.4
        while x < 2.4:
            w = rng.uniform(.6, 1.15)
            lump(p, (x + w / 2, r * .72 + .15, rng.uniform(-.12, .12)), (w * .62, .5, .55), r * 9.1 + x, sub=1, flat=1.0)
            x += w
    for k, (x, y) in enumerate(((-1.4, .7), (-.3, 1.3), (.5, .6), (1.5, 1.5), (.1, 2.2))):
        cluster(p, (x, y, .3), 3, .42, .1, 40 + k, lean=(rng.uniform(-.5, .5), 1.1), r=.07)


def column(p):
    """A pillar left standing to hold the roof: waisted, banded rock."""
    rng = random.Random(2)
    prof = [(1.0, 0), (.82, .5), (.66, 1.2), (.62, 1.9), (.74, 2.6), (.98, 3.3), (1.1, 3.7)]
    n = 13
    rows = []
    for r, y in prof:
        rows.append([p.bm.verts.new((math.cos(math.tau * k / n) * r * (1 + .3 * noise.noise(Vector((k * .8, y * .9, 3)))), y + rng.uniform(-.07, .07),
                                     math.sin(math.tau * k / n) * r * (1 + .3 * noise.noise(Vector((k * .8, y * .9, 9)))))) for k in range(n)])
    faces = []
    for a, b in zip(rows, rows[1:]):
        for k in range(n):
            j = (k + 1) % n
            faces += [p.bm.faces.new([a[k], b[k], b[j]]), p.bm.faces.new([a[k], b[j], a[j]])]
    faces.append(p.bm.faces.new(rows[-1]))
    for f in faces:
        f.material_index = SLOTS.index("rock")
        f.smooth = False
    for k in range(6):
        a = math.tau * k / 6 + .3
        lump(p, (math.cos(a) * 1.0, 0, math.sin(a) * 1.0), (.34, .26, .32), k * 2.2, sub=1)


def stalagmites(p):
    rng = random.Random(6)
    for x, z, h, r in ((0, 0, 1.75, .34), (.52, .22, 1.05, .25), (-.46, .28, .8, .24), (.12, -.5, .62, .2), (-.35, -.35, 1.2, .24)):
        y0, r0 = -.08, r * 1.25
        for i in range(5):
            y1 = h * ((i + 1) / 5) ** .92
            r1 = r * (1 - (i + 1) / 5) ** .72 * rng.uniform(.88, 1.1) + .012
            p.cyl((x, y0, z), (x + rng.uniform(-.02, .02), y1, z), r0, "rock", segs=8, r2=r1, caps=i == 4)
            y0, r0 = y1, r1
    for i in range(4):
        lump(p, (rng.uniform(-.8, .8), 0, rng.uniform(-.7, .7)), (.2, .15, .2), i * 3.3, sub=1)


def rubble(p):
    rng = random.Random(19)
    for i in range(10):
        a, d = rng.uniform(0, math.tau), rng.uniform(0, 1.15) ** .8
        r = rng.uniform(.12, .4) * (1.25 - d * .6)
        lump(p, (math.cos(a) * d, 0, math.sin(a) * d * .8), (r, r * rng.uniform(.6, .95), r * rng.uniform(.8, 1.1)), i * 4.1, sub=1)


def boulder(p):
    lump(p, (0, .3, 0), (1.1, .95, 1.0), 14.0, sub=3)


def glowmoss(p):
    """A cushion of glowmoss on a stone, thread-stalked caps standing out of it."""
    rng = random.Random(27)
    lump(p, (0, 0, 0), (.5, .24, .42), 2.2, sub=1)
    for x, z, r in ((0, .02, .32), (.26, .12, .2), (-.25, -.08, .22)):
        lump(p, (x, .15, z), (r, r * .55, r), x * 9 + 3, "moss", sub=1, smooth=True)
    for i in range(12):
        a, d = rng.uniform(0, math.tau), rng.uniform(.05, .36)
        x, z, h = math.cos(a) * d, math.sin(a) * d, rng.uniform(.24, .5)
        t = (x * 1.3, .15 + h, z * 1.3)
        p.cyl((x, .15, z), t, .01, "moss", segs=3, caps=False)
        p.cyl((t[0], t[1] - .015, t[2]), (t[0], t[1] + .035, t[2]), .045, "moss", segs=5, r2=.012)


def ribs(p):
    """The ribs of something the sea buried, standing out of the silt (3.4 m long)."""
    for k in range(5):
        z = -1.5 + .75 * k
        f = (.72, .95, 1.0, .9, .66)[k]
        for s in (-1, 1):
            if (k, s) == (3, 1):
                p.cyl((1.2, .06, z + .2), (1.9, .1, z - .3), .07, "bone", segs=6, r2=.03)
                continue
            pts = [(.12, .06), (.75, .3), (1.05, .95), (.88, 1.6), (.45, 1.95)]
            for i, ((x0, y0), (x1, y1)) in enumerate(zip(pts, pts[1:])):
                p.cyl((s * x0 * f, y0 * f, z), (s * x1 * f, y1 * f, z + .04), .1 - .018 * i, "bone", segs=6, r2=.1 - .018 * (i + 1), caps=i in (0, 3))
    for k in range(9):
        lump(p, (0, .02, -1.9 + .46 * k), (.17, .16, .18), k * 1.1, "bone", sub=1)


def _jar(p, c, r=.085, slot="moss"):
    """A glowseed jar standing at c: a lump of living moss under brass and old glass."""
    x, y, z = c
    p.cyl((x, y, z), (x, y + .03, z), r * 1.05, "brass", segs=9)
    lump(p, (x, y + .03, z), (r * .7, r * 1.35, r * .7), x * 7 + z, slot, sub=1, smooth=True)
    p.cyl((x, y + .03, z), (x, y + r * 2.5, z), r, "pane", segs=9, caps=False)
    p.cyl((x, y + r * 2.5, z), (x, y + r * 2.5 + .045, z), r * 1.02, "brass", segs=9, r2=r * .5)


def _cap(p, c, k=1.0):
    """A blast cap standing at c: an iron pot with a brass lid and a stub of fuse."""
    x, y, z = c
    p.cyl((x, y, z), (x, y + .15 * k, z), .085 * k, "iron", segs=9, r2=.095 * k)
    p.ring((x, y + .075 * k, z), .098 * k, .014 * k, .022 * k, "brass", segs=9, axis="y")
    p.cyl((x, y + .15 * k, z), (x, y + .185 * k, z), .08 * k, "brass", segs=9, r2=.045 * k)
    rope(p, [(x, y + .18 * k, z), (x + .02 * k, y + .24 * k, z), (x + .07 * k, y + .27 * k, z + .02 * k)], .013 * k, segs=4)


def lamp_bench(p):
    """Marrow's bench, its back to a wall at z = 0: a lamp in pieces on it, jars of glowseed, caps in a crate, lamps on a rail."""
    beam(p, (-1.25, .93, .5), (1.25, .93, .5), .78, .1)
    for s in (-1, 1):
        beam(p, (1.02 * s, 0, .24), (1.02 * s, .9, .3), .13, .13)
        beam(p, (1.02 * s, 0, .8), (1.02 * s, .9, .72), .13, .13)
        beam(p, (1.02 * s, .32, .22), (1.02 * s, .32, .82), .08, .1, ends=False)
        beam(p, (1.2 * s, 0, .12), (1.17 * s, 2.35, .1), .15, .15)
    beam(p, (-1.0, .3, .5), (1.0, .3, .5), .5, .05)
    beam(p, (-1.45, 2.2, .14), (1.45, 2.2, .14), .13, .16)
    beam(p, (-1.15, 1.52, .16), (1.15, 1.52, .16), .26, .05)
    for x, lit in ((-.85, False), (-.1, True), (.72, False)):
        p.cyl((x, 2.2, .14), (x, 2.2, .44), .018, "iron", segs=5)
        chain_links(p, (x, 2.18, .42), (x, 2.05, .42), 2, .032)
        lantern(p, (x, 2.03, .42), .15, lit)
    for x in (-.92, -.66, -.4, .3, .58, .9):
        _jar(p, (x, 1.545, .17), .08)
    # The lamp he has open: its cage, its reservoir, the wick out on a rag.
    lump(p, (-.12, .97, .56), (.36, .02, .24), 3.1, "canvas", sub=2, smooth=True)
    p.cyl((-.2, .99, .54), (-.2, 1.1, .54), .11, "brass", segs=11, r2=.09)
    p.cyl((-.2, 1.1, .54), (-.2, 1.14, .54), .05, "brass", segs=9)
    p.ring((.1, 1.01, .62), .1, .02, .025, "brass", segs=11, axis="y")
    p.cyl((.02, 1.0, .42), (.2, 1.0, .38), .014, "iron", segs=5)
    p.cyl((-.02, 1.0, .74), (.17, 1.0, .72), .012, "iron", segs=5)
    p.box((.72, 1.06, .55), (.52, .16, .38), "timber", .015, rot=(0, 8, 0))
    p.box((.72, 1.125, .55), (.44, .05, .3), "dark", rot=(0, 8, 0))
    for x, z in ((.58, .5), (.74, .47), (.88, .52), (.64, .63), (.81, .64)):
        _cap(p, (x, 1.05, z), .78)
    p.cyl((-.82, .98, .5), (-.82, 1.02, .5), .16, "iron", segs=11)                 # a pan of coals under a kettle
    p.cyl((-.82, 1.02, .5), (-.82, 1.05, .5), .13, "wick", segs=11)
    for k in range(3):
        a = math.tau * k / 3
        p.cyl((-.82 + math.cos(a) * .14, 1.02, .5 + math.sin(a) * .14), (-.82 + math.cos(a) * .09, 1.13, .5 + math.sin(a) * .09), .012, "iron", segs=4)
    p.cyl((-.82, 1.12, .5), (-.82, 1.28, .5), .12, "brass", segs=11, r2=.08)
    p.cyl((-.72, 1.17, .5), (-.6, 1.27, .5), .022, "brass", segs=6, r2=.014)
    p.ring((-.82, 1.32, .5), .07, .014, .014, "iron", segs=9, axis="z")
    p.cyl((-.55, .33, .5), (-.55, .75, .5), .19, "timber", segs=11, r2=.21)          # under it: a keg, wick rope, a sack
    p.cyl((-.55, .5, .5), (-.55, .54, .5), .215, "iron", segs=11, caps=False)
    for k in range(3):
        p.ring((.05, .36 + .07 * k, .5), .19 - .012 * k, .06, .06, "rope", segs=12, axis="y")
    lump(p, (.62, .33, .5), (.28, .3, .24), 8.2, "canvas", sub=2, smooth=True)
    p.cyl((.25, 0, 1.3), (.25, .46, 1.3), .15, "timber", segs=9, r2=.18)             # what he sits on
    p.cyl((.25, .455, 1.3), (.25, .47, 1.3), .165, "endgrain", segs=9)


def glowseed(p):
    """Thrown for light: a fist of living moss in a brass claw, on a stub of stem."""
    lump(p, (0, .03, 0), (.12, .2, .12), 2.3, "moss", sub=2, smooth=True)
    p.cyl((0, 0, 0), (0, .05, 0), .07, "brass", segs=9, r2=.1)
    for k in range(4):
        a = math.tau * k / 4 + .4
        x, z = math.cos(a), math.sin(a)
        p.cyl((x * .09, .04, z * .09), (x * .15, .15, z * .15), .014, "brass", segs=5)
        p.cyl((x * .15, .15, z * .15), (x * .1, .26, z * .1), .014, "brass", segs=5, r2=.006)


def blast_cap(p):
    """Thrown to break rock: iron, brass and a stub of fuse."""
    _cap(p, (0, 0, 0), 1.5)


# --- The Crystal Galleries (step 422): milky quartz, taller than you, grown through the mine ----------------

def quartz_arch(p):
    """Two great crystals leaning together over the road, in place of a pit frame (same 5 m opening)."""
    for s in (-1, 1):
        shard(p, (2.62 * s, -.25, 0), (2.3 * s, 3.5, .08 * s), .38, "quartz", seed=3 + s)
        shard(p, (2.75 * s, 2.35, .12 * s), (.75 * s, 3.95 + .1 * s, -.1 * s), .22, "quartz", seed=8 + s)      # the middle stays open: the camera looks through it
        shard(p, (2.95 * s, -.2, .5), (3.35 * s, 2.1, 1.0), .26, "quartz", seed=13 + s)
        shard(p, (2.85 * s, -.2, -.5), (2.75 * s, 1.5, -1.1), .22, "quartz", seed=17 + s)
        shard(p, (2.5 * s, -.1, .42), (2.05 * s, .85, .85), .13, "quartz", seed=23 + s)
        lump(p, (2.75 * s, 0, .1), (.62, .34, .62), 4.0 + s, sub=1)


def quartz_half(p):
    """A fan of crystals bursting from the wall at z = 0."""
    for i, (x, y, tx, ty, tz, r) in enumerate(((0, .3, .1, 3.0, 1.0, .3), (-.5, .2, -1.0, 2.1, 1.25, .22), (.5, .25, 1.15, 1.9, 1.05, .2),
                                               (-.15, .1, -.3, 1.3, 1.6, .17), (.3, .05, .55, .9, 1.5, .13), (-.8, .1, -1.5, 1.1, .8, .13))):
        shard(p, (x, y, -.1), (tx, ty, tz), r, "quartz", seed=31 + i)
    for i, x in enumerate((-.6, .1, .7)):
        lump(p, (x, .05, .15), (.42, .36, .34), 7.3 + i, sub=1)


def quartz_column(p):
    """A bundle of prisms from floor to roof."""
    for i in range(9):
        a, d = math.tau * i * .618, .1 + .52 * math.sqrt(i / 8)
        x, z = math.cos(a) * d, math.sin(a) * d
        shard(p, (x, -.2, z), (x * 1.25, 4.1 - 2.3 * (d / .62) ** 2 * (.6 + .1 * (i % 4)), z * 1.25), .34 - .02 * i, "quartz", seed=41 + i)
    for k in range(5):
        a = math.tau * k / 5
        lump(p, (math.cos(a) * .92, 0, math.sin(a) * .92), (.3, .24, .3), k * 2.6, sub=1)


def quartz_cluster(p):
    cluster(p, (0, 0, 0), 9, 1.55, .3, 53, r=.17, slot="quartz")
    for ob_i in range(3):
        a = math.tau * ob_i / 3 + .4
        lump(p, (math.cos(a) * .45, 0, math.sin(a) * .45), (.3, .2, .28), ob_i * 3.1, sub=1)


def quartz_chips(p):
    rng = random.Random(61)
    for i in range(13):
        a, d = rng.uniform(0, math.tau), rng.uniform(.05, 1.1)
        x, z, t, ln = math.cos(a) * d, math.sin(a) * d, rng.uniform(0, math.tau), rng.uniform(.25, .75)
        shard(p, (x, .05, z), (x + math.cos(t) * ln, rng.uniform(.06, .3), z + math.sin(t) * ln), rng.uniform(.05, .13), "quartz", seed=62 + i)
    for i in range(5):
        a, d = rng.uniform(0, math.tau), rng.uniform(.2, .9)
        r = rng.uniform(.14, .32)
        lump(p, (math.cos(a) * d, 0, math.sin(a) * d), (r, r * .7, r), i * 4.7, sub=1)


def geode(p):
    """A split boulder, its hollow full of teeth."""
    lump(p, (0, .25, 0), (1.0, .8, .9), 23.0, sub=2)
    cluster(p, (.12, .72, .3), 9, .62, .24, 71, lean=(.15, .5), r=.1, slot="quartz")


def quartz_fang(p):
    """What lets go of the roof: a great crystal, point down, its tip driven into the floor at y = 0."""
    shard(p, (0, 3.1, 0), (0, -.5, 0), .62, "quartz", seed=95)
    for i, (x, z, ln, r) in enumerate(((.42, .2, 1.5, .27), (-.4, .26, 1.9, .3), (.05, -.46, 1.2, .24))):
        shard(p, (x, 3.0, z), (x * 1.35, 3.0 - ln, z * 1.35), r, "quartz", seed=96 + i)
    lump(p, (0, 3.05, 0), (.72, .34, .68), 9.0, sub=1)


def quartz_log(p):
    """A giant crystal, fallen and snapped."""
    shard(p, (-.1, .3, 1.75), (.25, .5, -.5), .46, "quartz", seed=81)
    shard(p, (.15, .28, -.65), (-.35, .34, -1.95), .4, "quartz", seed=82)
    for i, (x, z) in enumerate(((.6, -.4), (-.55, -.2), (.5, .9))):
        shard(p, (x, .05, z), (x * 1.6, .3, z + .4), .11, "quartz", seed=84 + i)
    lump(p, (.1, 0, 1.6), (.62, .3, .5), 6.0, sub=1)


# --- The Basalt Organ (step 446): stone cooled into six-sided pipes ----------------------------------------------

HEX = .5      # corner to middle; the cave's own columns are .62


def pipe(p, a, b, r=HEX, turn=0.0, cut=0.0, bevel=.045):
    """A basalt column from a to b, six-sided; `cut` tilts its broken top."""
    a, b = Vector(a), Vector(b)
    m = bp._align_z(b - a)
    lo, hi, rim = [], [], []
    ln = (b - a).length
    for k in range(6):
        t = math.radians(60 * k + turn)
        c, s = math.cos(t), math.sin(t)
        tip = ln + cut * c * r
        lo.append(p.bm.verts.new(a + m @ Vector((c * r, s * r, 0))))
        rim.append(p.bm.verts.new(a + m @ Vector((c * r, s * r, tip - bevel))))
        hi.append(p.bm.verts.new(a + m @ Vector((c * (r - bevel), s * (r - bevel), tip))))
    fs = [p.bm.faces.new(hi), p.bm.faces.new(list(reversed(lo)))]
    for k in range(6):
        j = (k + 1) % 6
        fs += [p.bm.faces.new([lo[k], lo[j], rim[j], rim[k]]), p.bm.faces.new([rim[k], rim[j], hi[j], hi[k]])]
    for f in fs:
        f.material_index = SLOTS.index("rock")
        f.smooth = False


def bundle(p, c, heights, r=HEX, seed=0, lean=(0, 0)):
    """Columns packed like honeycomb round c, one per height: the middle first, then round it."""
    rng = random.Random(seed)
    w = r * math.sqrt(3) * 1.015
    spots = [(0, 0)] + [(math.cos(math.radians(60 * k)) * w, math.sin(math.radians(60 * k)) * w) for k in range(6)]
    spots += [(math.cos(math.radians(60 * k + 30)) * w * math.sqrt(3), math.sin(math.radians(60 * k + 30)) * w * math.sqrt(3)) for k in range(6)]
    for (x, z), h in zip(spots, heights):
        if h > 0:
            q = (c[0] + x, c[1] - .2, c[2] + z)
            pipe(p, q, (q[0] + lean[0] * h, c[1] + h, q[2] + lean[1] * h), r, 30, rng.uniform(-.12, .12) if rng.random() < .4 else 0)


def pipe_arch(p):
    """Two stacks of columns, and one long one fallen across them, in place of a pit frame (same 5 m opening)."""
    for s in (-1, 1):
        bundle(p, (2.95 * s, 0, 0), (3.7, 3.35 if s > 0 else 2.6, 3.1, 2.7, 3.3 if s < 0 else 2.3, 1.7, 2.1), .44, 3 + s)
        for k in range(3):
            pipe(p, (2.35 * s + .12 * k * s, 0, .95 - .95 * k), (2.35 * s + .12 * k * s, .55 + .3 * ((k + s) % 2), .95 - .95 * k), .3, 30)
    pipe(p, (-3.3, 3.55, .25), (.35, 3.95, .1), .3, 12)
    pipe(p, (.4, 3.96, .1), (3.4, 3.72, -.05), .3, 20)
    pipe(p, (1.7, 3.3, -.55), (3.3, 3.45, -.6), .24, 5)


def pipe_half(p):
    """Steps of columns against the wall at z = 0."""
    w = HEX * math.sqrt(3) * .9
    for i, (x, z, h) in enumerate(((-1.35, .1, 1.9), (-.45, .1, 3.1), (.45, .1, 2.6), (1.35, .1, 1.3), (-.9, .88, 1.1), (0, .88, 1.95), (.9, .88, .75), (-.45, 1.66, .45), (.45, 1.66, .8))):
        pipe(p, (x, -.2, z), (x, h, z), HEX * .97 * w / (w or 1), 30, .1 if i % 4 == 1 else 0)


def pipe_column(p):
    """A bundle from floor to roof."""
    bundle(p, (0, 0, 0), (4.4, 4.1, 3.6, 4.2, 3.2, 3.9, 2.7), .42, 7)
    for k, h in enumerate((.9, .35, 1.3, .5, .75, .3)):
        a = math.radians(60 * k + 30)
        d = .42 * 3.05
        pipe(p, (math.cos(a) * d, -.2, math.sin(a) * d), (math.cos(a) * d, h, math.sin(a) * d), .4, 30)


def pipe_steps(p):
    bundle(p, (0, 0, 0), (1.35, .95, .6, 1.1, .35, .7, .5), .36, 13)


def _drum(p, c, r, ln, rot):
    """A length snapped off a column, lying anyhow."""
    m = bp._euler(rot)
    d = m @ Vector((0, ln / 2, 0))
    pipe(p, tuple(Vector(c) - d), tuple(Vector(c) + d), r, 10, .08)


def pipe_rubble(p):
    rng = random.Random(29)
    for i in range(9):
        a, d = rng.uniform(0, math.tau), rng.uniform(.1, 1.05)
        r = rng.uniform(.14, .3)
        flat = rng.random() < .5
        _drum(p, (math.cos(a) * d, r * (.55 if not flat else .8), math.sin(a) * d * .85), r, r * rng.uniform(1.0, 1.9), (rng.uniform(70, 100) if flat else rng.uniform(-14, 14), rng.uniform(0, 360), rng.uniform(-12, 12)))
    for i in range(5):
        a, d = rng.uniform(0, math.tau), rng.uniform(.3, 1.1)
        lump(p, (math.cos(a) * d, 0, math.sin(a) * d), (.14, .1, .13), i * 4.1, sub=1)


def pipe_drum(p):
    """One great drum, toppled, and the stump it came from."""
    _drum(p, (.25, .5, .1), .56, 1.35, (82, 35, 6))
    pipe(p, (-.75, -.1, -.35), (-.75, .5, -.35), .46, 30, .3)
    _drum(p, (-.35, .16, .75), .2, .4, (88, 100, 0))


def pipe_log(p):
    """A whole column, fallen, and broken where its joints were."""
    x, z = 0.0, 1.95
    for i, ln in enumerate((1.25, .95, 1.05, .5)):
        pipe(p, (x, .42 - .02 * i, z), (x + (.05, -.09, .12, .1)[i], .42 - .04 * i, z - ln), .43, 8 * i, .1)
        x += (.02, -.06, .1, 0)[i]
        z -= ln + (.05, .12, .07, 0)[i]
    lump(p, (.45, 0, .6), (.24, .16, .22), 3.3, sub=1)
    lump(p, (-.45, 0, -.9), (.2, .15, .22), 6.3, sub=1)


def pipe_fist(p):
    """What slams up out of the floor: a clenched bundle, tallest in the middle (2.6 m at most)."""
    bundle(p, (0, 0, 0), (2.5, 1.9, 2.15, 1.7, 2.05, 1.6, 2.2), .5, 19)


def pipe_vent(p):
    """Three short pipes lying side by side with their mouths to +z, where the sea breathes; a stub or two behind."""
    for i, x in enumerate((-.95, 0, .95)):
        r = .5
        pipe(p, (x, .36, -.75), (x, .36, .28), r, 0)
        p.cyl((x, .36, .2), (x, .36, .295), .33, "dark", segs=6)
        p.ring((x, .36, .29), .34, .07, .07, "rock", segs=6, axis="z")
    for x, z, h in ((-1.5, -.5, .75), (-.5, -.95, 1.15), (.5, -1.0, .9), (1.45, -.6, 1.05), (0, -1.55, 1.5)):
        pipe(p, (x, -.2, z), (x, h, z), .42, 30)


def pipe_organ(p):
    """The landmark: a wall of pipes bowed round like an organ's front, tallest in the middle, its bench of steps before it."""
    n = 11
    for i in range(n):
        u = (i - (n - 1) / 2) / ((n - 1) / 2)
        a = u * 1.05
        x, z = math.sin(a) * 2.5, 1.35 - math.cos(a) * 2.5
        h = 2.2 + 2.9 * (1 - abs(u)) ** .8 + (.18 if i % 2 else 0)
        pipe(p, (x, -.2, z), (x * 1.02, h, z - .1), .3, math.degrees(-a), 0)
        pipe(p, (x * 1.17, -.2, z - .45), (x * 1.2, h * .72, z - .55), .3, math.degrees(-a) + 30, .1)
        if i % 2 == 0:                                                     # the mouth in every other one, where the sea breathes
            f = Vector((-math.sin(a), 0, math.cos(a))) * .262
            p.box((x + f.x, .95, z + f.z), (.3, .17, .06), "dark", .01, rot=(0, math.degrees(-a), 0))
            p.box((x + f.x * 1.08, .82, z + f.z * 1.08), (.4, .07, .12), "rock", .015, rot=(0, math.degrees(-a), 0))
    for i in range(6):
        u = (i - 2.5) / 2.5
        pipe(p, (u * 1.5, -.1, .15 + .25 * abs(u)), (u * 1.5, .32 + .12 * (i % 2), .15 + .25 * abs(u)), .29, 30)


# --- The Fossil Beds (step 422): the leviathans' boneyard, dry and very old -------------------------------------

def _bone(p, pts, r0, r1, segs=7, slot="bone"):
    """One smooth bone swept along pts, a little knuckled, its ends closed."""
    pts = [Vector(v) for v in pts]
    n = len(pts) - 1
    side = None
    rows = []
    for i, c in enumerate(pts):
        d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
        if side is None:
            side = d.orthogonal().normalized()
        side = (side - d * side.dot(d)).normalized()      # carried along, so the tube never twists
        up = d.cross(side)
        r = (r0 + (r1 - r0) * i / n) * (1 + .07 * math.sin(i * 2.3 + r0 * 40))
        rows.append([p.bm.verts.new(c + (side * math.cos(math.tau * k / segs) + up * math.sin(math.tau * k / segs)) * r) for k in range(segs)])
    faces = []
    for a, b in zip(rows, rows[1:]):
        for k in range(segs):
            j = (k + 1) % segs
            faces.append(p.bm.faces.new([a[k], a[j], b[j], b[k]]))
    for f in faces:
        f.smooth = True
    ends = [p.bm.faces.new(list(reversed(rows[0]))), p.bm.faces.new(rows[-1])]
    for f in faces + ends:
        f.material_index = SLOTS.index(slot)


def _curve(ctrl, n):
    """Points along a Catmull-Rom curve through ctrl."""
    c = [Vector(v) for v in ctrl]
    c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    out = []
    for i in range(1, len(c) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * c[i] + (c[i + 1] - c[i - 1]) * t + (2 * c[i - 1] - 5 * c[i] + 4 * c[i + 1] - c[i + 2]) * t * t
                                   + (3 * c[i] - c[i - 1] - 3 * c[i + 1] + c[i + 2]) * t ** 3)))
    return out + [tuple(c[-2])]


def _vertebra(p, c, r, axis="z", seed=0.0):
    """A spool of bone with a spine and two wings, its hole along `axis` ("z" lies in a backbone, "y" stands in a stack)."""
    x, y, z = c
    def at(u, v, w):
        return (x + u, y + v, z + w) if axis == "z" else (x + u, y + w, z - v)
    p.cyl(at(0, 0, -.42 * r), at(0, 0, 0), .72 * r, "bone", segs=11, r2=.54 * r)
    p.cyl(at(0, 0, 0), at(0, 0, .42 * r), .54 * r, "bone", segs=11, r2=.72 * r)
    p.cyl(at(0, .4 * r, .05 * r), at(0, 1.25 * r, .3 * r), .2 * r, "bone", segs=6, r2=.08 * r)
    for s in (-1, 1):
        p.cyl(at(.45 * r * s, .2 * r, 0), at(1.15 * r * s, .38 * r, .12 * r), .17 * r, "bone", segs=6, r2=.08 * r)


def rib_arch(p):
    """Two pairs of ribs meeting over the road under a run of backbone, in place of a pit frame."""
    for z in (-.55, .55):
        for s in (-1, 1):
            _bone(p, _curve([(2.45 * s, -.15, z), (2.78 * s, 1.3, z), (2.4 * s, 2.75, z + .05), (1.3 * s, 3.7, z + .08), (.2 * s, 3.95, z + .1)], 3), .27, .13, 8)
            lump(p, (2.5 * s, 0, z), (.42, .26, .4), z * 3 + s, sub=1)
    for k in range(4):
        _vertebra(p, (0, 4.08, -1.05 + .7 * k), .42, seed=k)


def rib_half(p):
    """A rib and a stump against the wall at z = 0."""
    _bone(p, _curve([(-.05, -.1, 1.15), (0, 1.2, 1.35), (.03, 2.4, .85), (.05, 2.75, -.1), (.06, 2.2, -1.0), (.06, 1.0, -1.5)], 4), .24, .13, 8)
    _bone(p, _curve([(.75, -.1, .95), (.8, .75, 1.15), (.8, 1.35, 1.0)], 3), .21, .15, 8)
    lump(p, (0, 0, 1.15), (.42, .26, .4), 2.0, sub=1)
    lump(p, (.8, 0, .95), (.36, .22, .34), 5.0, sub=1)


def spine_column(p):
    """A backbone standing where the floor fell away from it, holding the roof."""
    y = .22
    for k in range(6):
        r = (.98, .9, .84, .82, .86, .96)[k]
        _vertebra(p, (.09 * math.sin(k * 1.7), y, .08 * math.cos(k * 2.1)), r * .92, "y", k)
        y += .84 * r * .8
    for k in range(6):
        a = math.tau * k / 6
        lump(p, (math.cos(a) * .95, 0, math.sin(a) * .95), (.34, .24, .32), k * 1.9, sub=1)


def tusks(p):
    """Teeth and tusks standing out of the silt."""
    for i, (x, z, h, lx, lz, r) in enumerate(((0, 0, 1.6, .45, .1, .2), (.5, .25, 1.05, .35, .2, .16), (-.45, .3, .8, -.2, .3, .15), (.1, -.5, .6, .1, -.2, .12), (-.4, -.32, 1.15, -.4, -.1, .17))):
        _bone(p, _curve([(x, -.1, z), (x + lx * .15, h * .5, z + lz * .15), (x + lx, h, z + lz)], 3), r, .02, 7)
    for i in range(4):
        a = i * 1.7
        lump(p, (math.cos(a) * .6, 0, math.sin(a) * .55), (.22, .14, .2), i * 2.9, sub=1)


def bone_rubble(p):
    rng = random.Random(91)
    for i in range(6):
        a, d = rng.uniform(0, math.tau), rng.uniform(0, 1.0)
        r = rng.uniform(.15, .38)
        lump(p, (math.cos(a) * d, 0, math.sin(a) * d * .8), (r, r * .6, r * .9), i * 3.7, sub=1)
    for i in range(6):
        a, d, t, ln = rng.uniform(0, math.tau), rng.uniform(.2, .95), rng.uniform(0, math.tau), rng.uniform(.2, .42)
        c, q = (math.cos(a) * d, .1, math.sin(a) * d), (math.cos(t) * ln, rng.uniform(0, .12), math.sin(t) * ln)
        a0, b0 = tuple(c[k] - q[k] for k in range(3)), tuple(c[k] + q[k] for k in range(3))
        p.cyl(a0, b0, .045, "bone", segs=6)
        for e in (a0, b0):
            lump(p, e, (.085, .08, .085), i * 1.3, "bone", sub=1)
    _vertebra(p, (.35, .18, .4), .26)


def vertebra(p):
    _vertebra(p, (0, .62, 0), 1.0)
    lump(p, (.1, 0, 0), (1.0, .26, .8), 3.3, sub=1)


def ammonite(p):
    """A coiled shell as wide as a cart, tilted out of the silt."""
    m = bp._euler((-58, 0, 14))
    turns, n = 2.35, 40
    pts = []
    for i in range(n + 1):
        t = i / n
        a, r = t * turns * math.tau, .16 + .84 * t ** 1.55
        pts.append((m @ Vector((math.cos(a) * r, 0, math.sin(a) * r)) + Vector((0, .82, 0)), .05 + .27 * t ** 1.4))
    for (a, r0), (b, r1) in zip(pts, pts[1:]):
        p.cyl(tuple(a), tuple(b), r0 * 1.1, "bone", segs=8, r2=r1 * .94, caps=False)      # each chamber steps in: the ribs
    a, r0 = pts[-1]
    p.cyl(tuple(a), tuple(a + (a - pts[-2][0]).normalized() * .02), r0 * .92, "dark", segs=8)
    lump(p, (0, 0, .1), (1.05, .28, .7), 8.8, sub=1)


def skull(p):
    """What the ribs belonged to: a long-jawed head, half sunk, looking down the road (+z)."""
    lump(p, (0, .95, -.75), (.98, .8, .85), 12.0, "bone", sub=2, flat=1.6)
    for i, (z, w, h, y) in enumerate(((-.15, .74, .5, .88), (.4, .56, .4, .76), (.9, .43, .32, .66), (1.32, .33, .25, .58))):
        lump(p, (0, y, z), (w, h, .48), 13.0 + i, "bone", sub=1, flat=1.6)
    for s in (-1, 1):
        _bone(p, _curve([(.95 * s, 1.0, -1.1), (1.05 * s, 1.12, -.55), (.78 * s, 1.18, -.05), (.4 * s, 1.0, .5)], 3), .17, .1, 7)      # brow
        p.cyl((.55 * s, 1.0, -.2), (.86 * s, 1.03, -.28), .27, "dark", segs=10, r2=.25)
        p.cyl((.1 * s, .8, 1.5), (.14 * s, .84, 1.66), .06, "dark", segs=6)
        _bone(p, _curve([(.92 * s, .5, -1.0), (.82 * s, .2, -.2), (.5 * s, .12, .8), (.16 * s, .16, 1.55)], 3), .17, .1, 7)      # jaw
        _bone(p, _curve([(.6 * s, 1.5, -.9), (1.0 * s, 2.0, -1.35), (1.15 * s, 2.15, -2.0)], 3), .17, .03, 7)      # horn
        for k in range(7):
            z, w = -.05 + .24 * k, .62 - .07 * k
            p.cyl((w * s, .62 - .02 * k, z), (w * s * .96, .3, z + .03), .065, "bone", segs=5, r2=.008)
    for k in range(6):
        a = math.tau * k / 6 + .3
        lump(p, (math.cos(a) * 1.0, 0, math.sin(a) * 1.15 - .1), (.4, .22, .38), k * 2.3, sub=1)


BUILDERS = {k: globals()[k] for k in BUDGET}


def tri_count(ob):
    return sum(len(q.vertices) - 2 for q in ob.data.polygons)


def build(pid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    p = bp.Prop(pid)
    BUILDERS[pid](p)
    ob = p.build()
    tris = tri_count(ob)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()   # Godot must not import the .blend files
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, pid + ".glb"), export_format="GLB",
                              export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False, use_selection=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, pid + ".blend"), compress=True)
    return tris


def main(ids):
    over = []
    for pid in ids or list(BUILDERS):
        tris = build(pid)
        mark = "" if tris <= BUDGET[pid] else "  OVER BUDGET %d" % BUDGET[pid]
        print("KIT %s: %d triangles%s" % (pid, tris, mark))
        if mark:
            over.append(pid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
