"""Builds the sieges' kit in Blender (GDD 19): art/siege/<id>.glb for the game and art/siege/src/<id>.blend to open
and edit by hand (step 413: plinth and wards; step 414: the Rotbloom; step 415: the Lockdown Siege).

    blender --background --factory-startup --python build_siege_kit.py -- [id ...]

One file holds several named parts (a ward's t1, t2 and its two forks, each with a "<state>_head" that moves in
game); `SiegeKit` loads them by "<id>/<part>". Godot coordinates (x right, y up, -z forward), feet at y = 0.
Material slots are names only; `SiegeKit` swaps each for the game's. Friendly things (wards) are pale stone, silver
and blue-white crystal; the Rotbloom is dark flesh with an ember throat; the lab's pieces use LabKit's slots.
Every part has a triangle budget (BUDGET, by id); the build fails if one goes over.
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
import build_props as bp  # noqa: E402
import kit  # noqa: E402

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "siege")
SRC = os.path.join(OUT, "src")

COLORS = {"stone": (0.5, 0.53, 0.58, 1), "stone_dark": (0.25, 0.27, 0.31, 1), "rune": (0.3, 0.65, 1.0, 1),
          "silver": (0.6, 0.65, 0.72, 1), "brass": (0.62, 0.47, 0.25, 1), "crystal": (0.55, 0.85, 1.0, 1),
          "glow": (0.7, 0.9, 1.0, 1), "bark": (0.45, 0.45, 0.36, 1), "leaf": (0.3, 0.5, 0.4, 1), "cloth": (0.15, 0.35, 0.65, 1),
          "dark": (0.03, 0.035, 0.05, 1),
          "fire": (0.7, 0.9, 1.0, 1), "charge": (0.7, 0.9, 1.0, 1), "mail": (0.2, 0.29, 0.42, 1),
          "rot": (0.16, 0.2, 0.09, 1), "rot_pale": (0.45, 0.42, 0.26, 1), "vein": (0.3, 0.1, 0.3, 1), "sac": (0.5, 0.7, 0.2, 1),
          "throat": (0.9, 0.3, 0.1, 1), "root": (0.14, 0.1, 0.07, 1), "tooth": (0.6, 0.55, 0.42, 1),
          "petal": (0.4, 0.2, 0.2, 1), "core": (0.9, 0.3, 0.1, 1), "sap": (0.6, 0.9, 0.25, 1),
          "paint": (0.5, 0.54, 0.51, 1), "steel": (0.2, 0.22, 0.22, 1), "concrete": (0.4, 0.41, 0.39, 1), "stripe": (0.55, 0.42, 0.16, 1),
          "cable": (0.07, 0.07, 0.07, 1), "amber": (1.0, 0.72, 0.25, 1)}
SLOTS = list(COLORS)
BUDGET = {"plinth": 1600, "ward_frost": 5000, "ward_spark": 5000, "ward_ember": 5000, "ward_thorn": 5000, "ward_beacon": 5000,
          "ward_sentinel": 5000, "crust": 3000,
          "rot_maw": 7500, "rot_heart": 7500, "rot_cache": 3200, "sap_pod": 2600,
          "door_core": 4500, "drop_pod": 3600, "lane_fence": 1600, "fence_switch": 900, "lab_hatch": 3200, "lab_cache": 1600}

bp.SLOTS[:] = SLOTS
bp.COLORS.clear()
bp.COLORS.update(COLORS)
kit.SLOTS[:] = SLOTS
kit.material = lambda slot, colors: bp.material(slot)   # sculpted and hard parts share one material per slot


# --- Shapes -----------------------------------------------------------------------------------

def pol(a, r, y=0.0):
    """A point r metres from the middle at angle a (degrees)."""
    return (math.cos(math.radians(a)) * r, y, math.sin(math.radians(a)) * r)


def curve(pts, n):
    """Catmull-Rom through the points, n steps a span."""
    q = [Vector(v) for v in pts]
    q = [q[0] * 2 - q[1]] + q + [q[-1] * 2 - q[-2]]
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [q[-2]]


def tube(p, pts, r0, r1, slot, segs=7, n=4, rough=0.0, seed=0):
    """A tapering tube along a smooth path; it ends in a point when r1 is about nothing."""
    path = curve(pts, n)
    d = (path[1] - path[0]).normalized()
    u = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((1, 0, 0))).normalized()
    rows, last = [], len(path) - 1
    for i, c in enumerate(path):
        d = (path[min(i + 1, last)] - path[max(i - 1, 0)]).normalized()
        u = (u - d * u.dot(d)).normalized()
        w = d.cross(u)
        r = r0 + (r1 - r0) * i / last
        if rough:
            r *= 1 + rough * noise.noise(c * 5 + Vector((seed, 0, 0)))
        if i == last and r1 < .012:
            rows.append([p.bm.verts.new(c)])
        else:
            rows.append([p.bm.verts.new(c + (u * math.cos(math.tau * k / segs) + w * math.sin(math.tau * k / segs)) * r) for k in range(segs)])
    faces = [p.bm.faces.new(rows[0])]
    for a, b in zip(rows, rows[1:]):
        for k in range(segs):
            j = (k + 1) % segs
            faces.append(p.bm.faces.new([a[k], a[j], b[0]] if len(b) == 1 else [a[k], a[j], b[j], b[k]]))
    if len(rows[-1]) > 1:
        faces.append(p.bm.faces.new(rows[-1]))
    for f in faces:
        f.material_index = SLOTS.index(slot)
        f.smooth = True


def lathe(p, prof, slot, segs=16, c=(0, 0, 0), smooth=True):
    """A turned shape: (radius, height) pairs from the bottom up, closed at both ends; walk back down for a bowl."""
    rows = []
    for r, y in prof:
        if r < .004:
            rows.append([p.bm.verts.new(Vector(c) + Vector((0, y, 0)))])
        else:
            rows.append([p.bm.verts.new(Vector(c) + Vector((math.cos(math.tau * k / segs) * r, y, math.sin(math.tau * k / segs) * r))) for k in range(segs)])
    faces = []
    for a, b in zip(rows, rows[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for k in range(segs):
            j = (k + 1) % segs
            faces.append(p.bm.faces.new([a[0], b[k], b[j]] if len(a) == 1 else ([a[k], a[j], b[0]] if len(b) == 1 else [a[k], a[j], b[j], b[k]])))
    for row in (rows[0], rows[-1]):
        if len(row) > 1:
            faces.append(p.bm.faces.new(row))
    for f in faces:
        f.material_index = SLOTS.index(slot)
        f.smooth = smooth


def shard(p, foot, tip, r, slot="crystal", segs=6, seed=0, both=False):
    """A crystal from foot to tip: an uneven prism with a chisel point (`both`: pointed at each end)."""
    a, b = Vector(foot), Vector(tip)
    d = b - a
    m, ln = bp._align_z(d), d.length
    rng = random.Random(seed)
    rad = [r * rng.uniform(.76, 1.12) for _ in range(segs)]

    def row(t, k, wob=0.0):
        return [p.bm.verts.new(a + m @ Vector((math.cos(math.tau * i / segs) * rad[i] * k, math.sin(math.tau * i / segs) * rad[i] * k,
                                               ln * (t + rng.uniform(-wob, wob))))) for i in range(segs)]
    low, up = row(.3 if both else 0, 1 if both else .8), row(.72, 1, .06)
    top, faces = p.bm.verts.new(b), []
    foot_v = p.bm.verts.new(a) if both else None
    for i in range(segs):
        j = (i + 1) % segs
        faces.append(p.bm.faces.new([low[i], low[j], up[j], up[i]]))
        faces.append(p.bm.faces.new([up[i], up[j], top]))
        if both:
            faces.append(p.bm.faces.new([low[j], low[i], foot_v]))
    if not both:
        faces.append(p.bm.faces.new(list(reversed(low))))
    for f in faces:
        f.material_index = SLOTS.index(slot)
        f.smooth = False


def lump(p, c, radii, seed, slot="stone", sub=1, smooth=False):
    """A rough stone or swelling sitting at c."""
    res = bmesh.ops.create_icosphere(p.bm, subdivisions=sub, radius=1.0)
    for v in res["verts"]:
        n = v.co.normalized()
        k = .92 + .2 * noise.noise(n * 1.6 + Vector((seed, seed * .7, -seed)))
        v.co = Vector((n.x * radii[0] * k, max(n.y, -.35) * radii[1] * k, n.z * radii[2] * k)) + Vector(c)
    p._finish(res["verts"], slot, 0.0, smooth=smooth)


def slab(p, a0, a1, r0, r1, y0, y1, slot="stone", bevel=.025, lift=0.0):
    """A paving wedge of a ring, degrees a0..a1, radii r0..r1; `lift` tips its outer edge."""
    n = max(1, round((a1 - a0) / 15))
    lo, hi = [], []
    ring = [(a0 + (a1 - a0) * i / n, r1) for i in range(n + 1)] + ([(a1 - (a1 - a0) * i / n, r0) for i in range(n + 1)] if r0 > .01 else [(a0, 0)])
    for a, r in ring:
        up = lift * (r - r0) / max(r1 - r0, .01)
        lo.append(p.bm.verts.new(pol(a, r, y0)))
        hi.append(p.bm.verts.new(pol(a, r, y1 + up)))
    p.bm.faces.new(lo)
    p.bm.faces.new(list(reversed(hi)))
    for i in range(len(lo)):
        j = (i + 1) % len(lo)
        p.bm.faces.new([lo[i], hi[i], hi[j], lo[j]])
    p._finish(lo + hi, slot, bevel)


def clay(k, sc, cell, tris):
    """A sculpted (kit.Sculpt) shape as part of the piece being built."""
    v, f, _ = sc.mesh(cell, labels=False)
    v = kit.snap(sc, v, cell)
    if len(f) > tris:
        tmp = kit.new_object("tmp", v, f, [0] * len(f), kit.np.zeros(3), COLORS)
        kit.decimate(tmp, tris)
        me = tmp.data
        co = kit.np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        b = co.reshape(-1, 3)
        v = kit.snap(sc, kit.np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1), cell)
        f = kit.np.array([list(q.vertices) for q in me.polygons])
        bpy.data.objects.remove(tmp)
    v, f, lab = kit.split_borders(sc, v, f, cell)
    ob = kit.new_object("clay", v, f, lab, kit.np.zeros(3), COLORS)
    kit.surface_normals(ob, sc, cell)
    k.clay.append(ob)


# --- Plinth (GDD 19: a cracked stone circle with a blue rune) -------------------------------------

def plinth(k):
    p = k.part("stone")
    rng = random.Random(7)
    a = 4.0
    for w in (52, 38, 61, 44, 57, 40, 60):                          # the outer slabs, worn to different heights
        slab(p, a, a + w - 2.2, 1.02, 1.56 + rng.uniform(-.05, .05), -.1, .22 + rng.uniform(-.035, .03), lift=rng.uniform(-.04, .01))
        a += 360 / 352 * w
    slab(p, 100, 131, 1.6, 1.8, -.1, .1)                             # a broken edge
    lump(p, pol(160, 1.72), (.2, .14, .16), 2.0)
    lump(p, pol(171, 1.66), (.11, .1, .12), 4.0)
    lump(p, pol(305, 1.7), (.17, .13, .2), 6.0)
    for a0, a1 in ((0, 118), (121, 236), (239, 357)):                # the middle, split in three
        slab(p, a0, a1, .0, .84, -.1, .235, "stone_dark", .018)
    p.ring((0, .1, 0), .93, .2, .24, "dark", segs=28, axis="y")
    r = k.part("rune")
    for i in range(4):                                               # the ring, broken where the glyphs sit
        r.ring((0, .225, 0), .93, .075, .03, "rune", segs=36, a0=90 * i + 12, a1=90 * i + 78, axis="y")
        c = pol(90 * i, .93, .235)
        r.box(c, (.13, .03, .13), "rune", 0, rot=(0, 45 - 90 * i, 0))
        c = pol(90 * i + 45, .5, .24)
        r.box(c, (.3, .025, .045), "rune", 0, rot=(0, -(90 * i + 45), 0))
        c = pol(90 * i + 45, .42, .24)
        r.box(c, (.045, .025, .2), "rune", 0, rot=(0, -(90 * i + 45), 0))


# --- Wards ------------------------------------------------------------------------------------

STATES = ("t1", "t2")


def footing(p, tier, r=.6):
    """Every ward's foot: a stepped collar, and the tier as lit standing stones round the plinth (one, two, three)."""
    for i in range(6):
        slab(p, 60 * i + 1.5, 60 * i + 58.5, r * .3, r, 0, .2, "stone", .02)
    if tier > 1:
        for i in range(6):
            slab(p, 60 * i + 31, 60 * i + 89, r * .3, r * .78, .2, .36, "stone", .02)
    if tier > 2:
        p.ring((0, .2, 0), r * 1.0, .05, .07, "silver", segs=24, axis="y")
    for i in range(tier):
        a = 90 + 120 * i
        lump(p, pol(a, 1.27, .0), (.23, .13, .23), i + 3.0, "stone_dark")
        shard(p, pol(a, 1.27, .05), pol(a, 1.33, .72), .13, "glow", 5, i)


def frost(k, name, tier, fork):
    p = k.part(name)
    footing(p, tier, .66)
    h = (0, 2.0, 2.65, 3.1)[tier]
    shard(p, (0, .1, 0), (0, h, 0), (0, .27, .33, .36)[tier], seed=tier)
    n = (0, 4, 6, 7)[tier]
    for i in range(n):
        a = 360 * i / n + 20
        ln = h * (.52 if i % 2 else .36)
        shard(p, pol(a, .3, .08), pol(a, .3 + ln * .42, ln), .13 + .015 * tier, seed=i + 9)
    for i in range(5):
        lump(p, pol(72 * i, .5, .18), (.17, .13, .15), i * 1.7, "stone")
    if fork == "rime":                                               # a great snowflake, flat to the sky
        for i in range(6):
            a = 60 * i + 10
            shard(p, pol(a, .2, 1.5), pol(a, 1.5, 1.62), .13, segs=4, seed=i)
            for s in (-1, 1):
                b = pol(a, .85, 1.56)
                t = Vector(b) + Vector(pol(a + 52 * s, .5, .06))
                shard(p, b, t, .075, segs=4, seed=i + 20)
    q = k.part(name + "_head")
    if fork == "hail":                                               # a ring of darts, all pointing out
        for i in range(12):
            a, y = 30 * i, (1.25, 1.75, 2.2)[i % 3]
            shard(q, pol(a, .62, y), pol(a, 1.3, y + .22), .085, segs=5, seed=i, both=True)
    else:
        n = tier + 2
        for i in range(n):
            a, y = 360 * i / n, 1.15 + .3 * (i % 2) + .25 * (tier - 1)
            shard(q, pol(a, .72, y - .24), pol(a, .74, y + .3), .075, segs=5, seed=i + 4, both=True)


def coil(p, c, y0, y1, r, turns, thick=.035):
    pts = []
    n = int(turns * 7)
    for i in range(n + 1):
        t = i / n
        q = pol(360 * turns * t, r * (1 - .25 * t), y0 + (y1 - y0) * t)
        pts.append((c[0] + q[0], q[1], c[2] + q[2]))
    tube(p, pts, thick, thick, "brass", 5, 1)


def ball(p, c, r, slot="charge", segs=14):
    lathe(p, [(r * math.sin(math.pi * i / 8), r * -math.cos(math.pi * i / 8)) for i in range(9)], slot, segs, c)


def spark(k, name, tier, fork):
    p = k.part(name)
    footing(p, tier)
    h = (0, 1.55, 2.05, 2.25)[tier]
    lathe(p, [(.3, .15), (.26, .5), (.15, .62), (.13, h - .15), (.2, h - .1), (.2, h - .02), (.09, h)], "stone_dark", 10)
    coil(p, (0, 0, 0), .58, h - .2, .27, 5 + tier, .036)
    for i in range(3):
        a = 120 * i + 30
        tube(p, [pol(a, .42, .15), pol(a, .5, .7), pol(a, .34, h * .72), pol(a, .3, h - .1)], .055, .035, "silver", 5, 3)
    r = (0, .2, .25, .28)[tier] if fork != "overload" else .46
    top = h + r * .9
    ball(p, (0, top, 0), r)
    if fork == "chain":                                              # three lesser coils linked to the first
        for i in range(3):
            a = 120 * i + 90
            c = pol(a, 1.0)
            lathe(p, [(.13, .0), (.12, .3), (.06, .36), (.06, 1.35), (.09, 1.4)], "stone_dark", 8, c)
            coil(p, c, .36, 1.3, .15, 5, .025)
            ball(p, (c[0], 1.52, c[2]), .15, segs=10)
            tube(p, [pol(a, .95, 1.6), pol(a, .62, 2.1), pol(a, .15, h - .05)], .03, .03, "brass", 5, 4)
    if fork == "overload":
        for i in range(4):                                           # claws holding one great charge
            a = 90 * i + 45
            tube(p, [pol(a, .15, h - .2), pol(a, .62, h + .05), pol(a, .66, h + .6), pol(a, .34, h + 1.0)], .075, .008, "brass", 6, 4)
    q = k.part(name + "_head")
    n = 1 if tier == 1 else 2
    for i in range(n):
        rr = r + .15 + .12 * i
        s = 28
        pts = [(math.cos(math.tau * j / s) * rr, top + math.sin(math.tau * j / s) * rr * (.45 if i else .8), math.sin(math.tau * j / s) * rr * (-.9 if i else .6)) for j in range(s)]
        for j in range(s):
            q.cyl(pts[j], pts[(j + 1) % s], .024, "brass", segs=4, caps=False)
        for j in (0, s // 2):
            ball(q, pts[j], .06, "glow", 6)


def flame(p, c, r, h, seed=0, n=5):
    """Blue-white fire: tongues twisting up out of a hot bed."""
    rng = random.Random(seed)
    for i in range(n):
        a = 360 * i / n + rng.uniform(-15, 15)
        q = r * (.55 if i else 0)
        ln = h * (1 if i == 0 else rng.uniform(.5, .78))
        pts = [Vector(c) + Vector(pol(a, q, 0)), Vector(c) + Vector(pol(a + 25, q * 1.15, ln * .35)),
               Vector(c) + Vector(pol(a + 70, q * .75, ln * .7)), Vector(c) + Vector(pol(a + 120, q * .5, ln))]
        tube(p, pts, r * (.5 if i == 0 else .34), .004, "fire", 7, 3)


def bowl(p, c, r, h, slot="stone_dark", segs=16):
    x, y, z = c
    lathe(p, [(r * .3, y), (r * .75, y + h * .35), (r, y + h * .85), (r * 1.06, y + h), (r * .94, y + h), (r * .84, y + h * .75), (.0, y + h * .6)], slot, segs, (x, 0, z))
    p.ring((x, y + h * .86, z), r * 1.02, .05, .07, "silver", segs=segs, axis="y")


def ember(k, name, tier, fork):
    p = k.part(name)
    q = k.part(name + "_head")
    footing(p, tier)
    if fork == "kiln":                                               # a closed beehive with one great chimney
        lathe(p, [(.98, .1), (1.0, .35), (.95, .8), (.74, 1.3), (.42, 1.62), (.34, 1.7), (.34, 2.25), (.42, 2.3), (.42, 2.42), (.28, 2.42), (.26, 2.2), (0, 2.1)], "stone", 18)
        for y, r in ((.42, 1.0), (1.05, .86)):
            p.ring((0, y, 0), r, .07, .08, "silver", segs=24, axis="y")
        for i in range(3):
            a = 120 * i + 90
            p.box(pol(a, .93, .55), (.16, .56, .5), "stone_dark", .04, rot=(0, -a, 0))
            p.box(pol(a, .98, .52), (.12, .38, .32), "glow", .05, rot=(0, -a, 0))
        flame(q, (0, 2.2, 0), .32, 1.0, 5, 4)
        return
    y, r = (0, .85, 1.2, 1.35)[tier], (0, .55, .68, .78)[tier]
    lathe(p, [(.3, .15), (.16, .4), (.14, y - .1), (.26, y + .05)], "stone", 10)
    bowl(p, (0, y, 0), r, .45)
    for i in range(3 + (tier > 1)):
        a = 360 * i / (3 + (tier > 1)) + 30
        tube(p, [pol(a, .62, .1), pol(a, .5, y * .5), pol(a, r * .85, y + .15), pol(a, r + .16, y + .55), pol(a, r + .05, y + .5 + .22 * tier)], .055, .008, "silver", 5, 3)
    flame(q, (0, y + .3, 0), r * .62, (0, .85, 1.15, 1.25)[tier], tier)
    if fork == "wildfire":                                           # the fire carried out on three arms
        for i in range(3):
            a = 120 * i + 90
            c = pol(a, 1.3, 1.0)
            tube(p, [pol(a, .12, .7), pol(a, .7, .62), pol(a, 1.3, 1.02)], .07, .05, "silver", 6, 4)
            bowl(p, c, .3, .26, segs=10)
            flame(p, (c[0], c[1] + .16, c[2]), .17, .6, i + 9, 3)


def bramble(p, pts, r, seed, thorns=5, tris=6):
    """A pale living vine with thorns whose tips glow."""
    tube(p, pts, r, .008, "bark", tris, 4, .25, seed)
    path = curve(pts, 4)
    rng = random.Random(seed)
    for i in range(thorns):
        j = 2 + int((len(path) - 5) * i / max(thorns - 1, 1))
        c = path[j]
        d = (path[j + 1] - path[j - 1]).normalized()
        out = d.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
        rr = r * (1 - j / len(path))
        p.cyl(c + out * rr * .6, c + out * (rr + .16), .035, "glow", segs=4, r2=.002, caps=False)


def thorn(k, name, tier, fork):
    p = k.part(name)
    footing(p, tier, .62)
    n = (0, 5, 7, 7)[tier]
    h = (0, 1.15, 1.5, 1.6)[tier]
    if fork == "bramble":                                            # a low thicket, arching out and back to the earth
        for i in range(11):
            a = 360 * i / 11
            w = 1.52 if i % 2 else 1.3
            t = 1.35 if i % 2 else 1.75
            bramble(p, [pol(a, .15, .1), pol(a + 8, .4, t * .85), pol(a + 24, w * .75, t), pol(a + 40, w, t * .5), pol(a + 46, w * 1.0, .0)], .085, i, 5, 5)
    else:
        for i in range(n):                                           # a ring of claws, held open like a trap
            a = 360 * i / n
            bramble(p, [pol(a, .34, .05), pol(a + 6, .78, h * .35), pol(a + 12, .92, h * .75), pol(a + 18, .55, h * 1.12)], .1 + .01 * tier, i, 4)
    if fork == "spike":                                              # one braided lance
        for i in range(3):
            tube(p, [pol(120 * i + 70 * j, .24 * (1 - j / 6.5), .1 + .5 * j) for j in range(6)] + [(0, 3.3, 0)], .15, .006, "bark", 6, 3, .15, i)
        shard(p, (0, 2.5, 0), (0, 3.6, 0), .12, "glow", 5)
        for i in range(8):
            a = 45 * i
            p.cyl(pol(a, .3, .5), pol(a, 1.35, 1.0 if i % 2 else .55), .08, "bark", segs=5, r2=.002)
    q = k.part(name + "_head")
    y = .95 if fork != "spike" else 1.9
    if fork != "spike":
        shard(q, (0, y - .42, 0), (0, y + .42, 0), .19, segs=6, seed=3, both=True)
    for i in range(3):
        a = 120 * i
        r = .3 if fork != "spike" else .5
        shard(q, pol(a, r, y - .12), pol(a, r + .25, y + .22), .06, "leaf", 4, i, both=True)


def beacon(k, name, tier, fork):
    p = k.part(name)
    footing(p, tier)
    h = (0, 1.35, 1.85, 2.1)[tier]
    lathe(p, [(.4, .15), (.36, .3), (.24, .4), (.2, h - .12), (.36, h - .04), (.36, h + .04), (.0, h + .04)], "stone", 8, smooth=False)
    for i in range(4):
        a = 90 * i + 45
        if tier > 1:
            p.box(pol(a, .42, .55), (.42, .62, .09), "stone_dark", .02, rot=(0, -a, 0))
            shard(p, pol(a, .55, .8), pol(a, .58, 1.35), .06, segs=5, seed=i)
        tube(p, [pol(a, .28, h), pol(a, .4, h + .3), pol(a, .3, h + .72), pol(a, .1, h + .95)], .03, .025, "silver", 5, 3)
        for y in (.55, 1.0) + ((1.45,) if tier > 1 else ()):         # light threaded up the shaft
            p.box(pol(a, .225 - .025 * y, y), (.02, .22, .05), "glow", 0, rot=(0, -a, 0))
    lathe(p, [(.0, h + .9), (.24, h + .92), (.1, h + 1.04), (.0, h + 1.28)], "silver", 8, smooth=False)
    if fork == "lens":                                               # great rings that throw the light further
        for r, w in ((1.0, .07), (.74, .045)):
            p.ring((0, h + .5, 0), r, w, .08, "silver", segs=32)
        p.ring((0, h + .5, 0), .87, .05, .03, "glow", segs=32)
        for i in range(4):
            a = math.radians(90 * i + 45)
            p.cyl((math.cos(a) * .45, h + .5 + math.sin(a) * .45, 0), (math.cos(a) * 1.0, h + .5 + math.sin(a) * 1.0, 0), .025, "silver", segs=5)
        tube(p, [(-.95, h + .2, 0), (-.6, h - .5, 0), (0, h - .75, 0), (.6, h - .5, 0), (.95, h + .2, 0)], .05, .05, "silver", 6, 3)
    if fork == "rally":                                              # three standards round the light
        for i in range(3):
            a = 120 * i + 30
            x, _, z = pol(a, 1.02)
            p.cyl((x, 0, z), (x, 2.75, z), .035, "silver", segs=6)
            shard(p, (x, 2.7, z), (x, 3.05, z), .06, segs=4, seed=i)
            t = Vector(pol(a + 90, 1))
            p.cyl(Vector((x, 2.6, z)) - t * .04, Vector((x, 2.6, z)) + t * .66, .022, "silver", segs=5)
            rows = []
            for u in range(5):                                       # the cloth, bellied by the wind, swallow-tailed
                b = Vector(pol(a, .1 * math.sin(u * 1.1)))
                y = 2.58 - .3 * u
                rows.append([Vector((x, y, z)) + t * .06 + b, Vector((x, y + (.22 if u == 4 else 0), z)) + t * .34 + b * 1.6, Vector((x, y, z)) + t * .62 + b])
            for r0, r1 in zip(rows, rows[1:]):
                for j in (0, 1):
                    f = p.bm.faces.new([p.bm.verts.new(v) for v in (r0[j], r0[j + 1], r1[j + 1], r1[j])])
                    f.material_index = SLOTS.index("cloth")
            p.box(Vector((x, 2.05, z)) + t * .34 + Vector(pol(a, .16)), (.03, .24, .24), "glow", 0, rot=(45, -a, 0))
    q = k.part(name + "_head")
    shard(q, (0, h + .12, 0), (0, h + .86, 0), (0, .17, .2, .22)[tier], "glow", 6, 1, both=True)


def guard(p, a, r, s, kind):
    """A shard sentinel standing guard, facing out from the post: stone plates over a crystal body."""
    before = set(p.bm.verts)
    for x in (-.13, .13):
        p.box((x, .22, 0), (.15, .44, .18), "mail", .03)
        p.box((x, .05, -.05), (.17, .1, .28), "stone_dark", .02)
    shard(p, (0, .38, 0), (0, 1.0, 0), .17, "crystal", 6, 2)
    p.box((0, .5, 0), (.36, .14, .24), "stone_dark", .03)
    p.box((0, .84, -.02), (.48, .32, .32), "mail", .06)
    p.box((0, .84, -.18), (.12, .16, .03), "glow", .0, rot=(0, 0, 45))
    for x in (-1, 1):
        lump(p, (.32 * x, .95, 0), (.2, .17, .2), x + 5.0, "silver")
        p.box((.36 * x, .7, -.08), (.12, .34, .13), "mail", .03, rot=(18, 0, 0))
    p.box((0, 1.14, -.01), (.25, .27, .27), "silver", .05)
    p.box((0, 1.15, -.135), (.19, .05, .02), "glow", 0)
    p.wedge((0, 1.35, .03), (.06, .2, .34), "crystal", "z")
    p.cyl((.4, .05, -.2), (.4, 1.55, -.2), .025, "silver", segs=6)
    shard(p, (.4, 1.45, -.2), (.4, 2.0, -.2), .075, "crystal", 4, 6, both=True)
    if kind == "shield":
        old = set(p.bm.verts)
        lathe(p, [(0, -.04), (.27, -.03), (.29, .01), (.12, .06), (0, .07)], "silver", 12)
        for v in p.bm.verts:
            if v not in old:                                         # turned upright, onto the left arm
                x, y, z = v.co
                v.co = Vector((x - .36, z + .72, -.3 - y))
    if kind == "tower":                                              # a wall of a shield
        p.box((-.22, .72, -.36), (.66, 1.3, .1), "silver", .04)
        p.box((-.22, .72, -.42), (.52, 1.14, .04), "mail", .02)
        p.box((-.22, .78, -.45), (.2, .2, .03), "glow", 0, rot=(0, 0, 45))
    m = bp._euler((0, -90 - a, 0))
    c = Vector(pol(a, r))
    for v in p.bm.verts:
        if v not in before:
            v.co = m @ (v.co * s) + c


def sentinel(k, name, tier, fork):
    p = k.part(name)
    footing(p, tier, .55)
    h = (0, 1.1, 1.35, 1.5)[tier]
    lathe(p, [(.42, .15), (.36, .3), (.3, h - .12), (.42, h - .05), (.42, h + .06), (.2, h + .1), (0, h + .1)], "stone", 4 if fork != "bulwark" else 6, smooth=False)
    for i in range(4):
        a = 90 * i + 45
        p.box(pol(a, .27, h * .55), (.05, h * .4, .2), "silver", .02, rot=(0, -a, 0))
        p.box(pol(a, .305, h * .6), (.03, .13, .13), "glow", 0, rot=(45, -a, 0))
    if fork == "garrison":
        for i in range(3):
            guard(p, 120 * i + 30, 1.0, 1.12, "shield")
    elif fork == "bulwark":
        for a in (0, 180):
            guard(p, a, .98, 1.42, "tower")
    else:
        for a in (0, 180):
            guard(p, a, 1.0, (.98 if tier == 1 else 1.12), "spear" if tier == 1 else "shield")
    q = k.part(name + "_head")                                       # a blade of light over the post
    y = h + .35
    shard(q, (0, y + .55, 0), (0, y - .2, 0), .13, "crystal", 4, 2)
    q.box((0, y + .58, 0), (.44, .07, .1), "silver", .02)
    q.cyl((0, y + .58, 0), (0, y + .86, 0), .035, "silver", segs=6)
    ball(q, (0, y + .9, 0), .06, "glow", 8)


def ward(fn, forks):
    def make(k):
        fn(k, "t1", 1, "")
        fn(k, "t2", 2, "")
        for f in forks:
            fn(k, f, 3, f)
    return make


def crust(k):
    """The rot that chokes a ward: roots strangling it, blisters between them. `cables`: the Door Core's."""
    p = k.part("cables")
    for i in range(8):
        a = 45 * i
        tube(p, [pol(a, 1.25, -.05), pol(a + 25, .95, .5), pol(a + 60, .8, 1.15), pol(a + 95, .6, 1.75), pol(a + 125, .22, 2.15)], .08, .06, "cable", 6, 4)
        if i % 2:
            q = pol(a + 42, .88, .8)
            p.box(q, (.2, .22, .3), "steel", .03, rot=(0, -a - 42, 20))
            p.box((q[0] * 1.1, q[1], q[2] * 1.1), (.08, .1, .16), "throat", 0, rot=(0, -a - 42, 20))
    p = k.part("crust")
    for i in range(8):
        a = 45 * i
        tube(p, [pol(a, 1.25, -.05), pol(a + 25, .95, .5), pol(a + 60, .8, 1.15), pol(a + 95, .6, 1.75), pol(a + 125, .22, 2.15)], .15, .05, "rot", 7, 4, .4, i)
        if i % 2:
            tube(p, [pol(a, 1.2, .0), pol(a - 30, .92, .7), pol(a - 70, .74, 1.3)], .09, .01, "root", 6, 4, .3, i)
    for i in range(9):
        a = 137 * i
        lump(p, pol(a, .86 - .05 * (i % 3), .4 + .17 * i), (.2, .2, .2), i, "throat" if i % 3 == 0 else "rot", 2, True)


# --- The Rotbloom -------------------------------------------------------------------------------

def sheet(p, at, nu, nv, thick, out, inner):
    """A leaf of flesh: at(u, v) with u 0..1 from root to tip and v -1..1 across, given two faces and a rim."""
    e = 1e-3
    top, low = [], []
    for i in range(nu + 1):
        u = i / nu
        a, b = [], []
        for j in range(nv + 1):
            v = -1 + 2 * j / nv
            c = Vector(at(u, v))
            n = (Vector(at(min(u + e, 1), v)) - Vector(at(max(u - e, 0), v))).cross(Vector(at(u, min(v + e, 1))) - Vector(at(u, max(v - e, -1))))
            n = n.normalized() * thick * (1 - .7 * abs(v) ** 3) * (1 - .6 * u)
            a.append(p.bm.verts.new(c + n * .5))
            b.append(p.bm.verts.new(c - n * .5))
        top.append(a)
        low.append(b)

    def face(vs, slot, flip=False):
        f = p.bm.faces.new(vs[::-1] if flip else vs)
        f.material_index = SLOTS.index(slot)
        f.smooth = True
        p.fixed.append(f)   # wound by hand: Blender's guess turns a thin curved leaf inside out
    for i in range(nu):
        for j in range(nv):
            face([top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]], out)
            face([low[i][j], low[i][j + 1], low[i + 1][j + 1], low[i + 1][j]], inner)
        for j in (0, nv):
            face([top[i][j], low[i][j], low[i + 1][j], top[i + 1][j]], out, j == nv)
    for i in (0, nu):
        for j in range(nv):
            face([top[i][j], top[i][j + 1], low[i][j + 1], low[i][j]], out, i == nu)


def crawl(p, a, r0, r1, thick, slot, seed, y=.1, n=5, tris=7, end=.01):
    """A root creeping out over the ground from r0 to r1, dipping under and out again."""
    rng = random.Random(seed)
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(pol(a + rng.uniform(-10, 10) * (t > 0), r0 + (r1 - r0) * t, y * (1 - t) + rng.uniform(-.04, .1) * (0 < i < n) - .06 * t))
    tube(p, pts, thick, end, slot, tris, 3, .5, seed)
    return pts


def rot_maw(k):
    """A maw: a squat fleshy pod with a burning throat, ringed by teeth, hooked limbs arching over it."""
    p = k.part("maw")
    sc = kit.Sculpt("rot")
    sc.add(kit.blob((0, .3, 0), (1.62, .95, 1.62)))
    for i in range(9):
        a = 40 * i + 6 * (i % 2)
        sc.add(kit.limb(pol(a, .95, 1.05), pol(a, 1.72, .05), .2, .36), k=.12)
    sc.add(kit.torus((0, 1.12, 0), 1.0, .17), "petal", .1)
    sc.carve(kit.blob((0, 1.25, 0), (.86, 1.0, .86)), .05, "throat")
    clay(k, sc, .05, 3000)
    for i in range(13):
        a = 360 * i / 13
        p.cyl(pol(a, 1.02, 1.2), pol(a + 9, .6 + .1 * (i % 2), 1.5 + .12 * (i % 3)), .085, "tooth", segs=5, r2=.004)
    for i in range(5):                                               # the hooks
        a = 72 * i + 20
        tube(p, [pol(a, 1.45, .25), pol(a + 4, 1.95, 1.0), pol(a + 10, 1.85, 1.95 + .2 * (i % 2)), pol(a + 18, 1.05, 2.35 + .25 * (i % 2)), pol(a + 24, .62, 2.05)], .2, .012, "rot", 8, 4, .35, i)
        for j, (r, y) in enumerate(((2.02, 1.25), (1.7, 2.12))):
            q = Vector(pol(a + 7 + 5 * j, r, y))
            p.cyl(q, q + Vector(pol(a, .22, .16)), .05, "tooth", segs=4, r2=.003)
    for i in range(8):
        crawl(p, 45 * i + 12, 1.5, 2.9 + .5 * (i % 3), .19, "root", i, .16)
    for i in range(7):
        a = 137 * i
        lump(p, pol(a, 1.5, .55 - .05 * (i % 3)), (.17, .17, .17), i, "sac", 2, True)


def rot_heart(k):
    """The heart, in the parts the fight moves: the bulb (its middle at the origin), the core in its crown, one
    petal (hinged at the origin, +x is out), one root (along -z), a sac (its middle at the origin) and its stalk."""
    p = k.part("bulb")
    sc = kit.Sculpt("rot")
    sc.add(kit.blob((0, -.35, 0), (1.42, 1.5, 1.42)))
    for i in range(9):
        a = 40 * i
        sc.add(kit.limb(pol(a, 1.62, -1.65), pol(a, 1.42, -.3), .3, .2), k=.14)
        sc.add(kit.limb(pol(a, 1.42, -.3), pol(a + 8, .8, 1.05), .2, .13), k=.14)
    sc.add(kit.torus((0, 1.1, 0), .72, .16), "petal", .12)
    sc.carve(kit.blob((0, 1.35, 0), (.6, .9, .6)), .05, "throat")
    clay(k, sc, .05, 3400)
    for i in range(9):
        a = 40 * i + 20
        tube(p, [pol(a, 1.5, -1.55), pol(a - 4, 1.46, -.7), pol(a + 5, 1.4, -.05), pol(a - 2, 1.12, .6), pol(a + 3, .84, 1.02)], .06, .025, "vein", 6, 3, .3, i)
    for i in range(8):
        a = 137 * i + 30
        lump(p, pol(a, 1.42, -1.1 + .14 * i), (.15, .15, .15), i, "sac", 1, True)
    p = k.part("core")                                               # a heart, beating in the crown
    sc = kit.Sculpt("core")
    sc.add(kit.blob((.12, 1.5, 0), (.5, .62, .48), (0, 0, 14))).add(kit.blob((-.22, 1.62, .05), (.36, .46, .4), (0, 0, -20)), k=.08)
    sc.add(kit.blob((.05, 1.1, .02), (.34, .45, .34)), k=.12)
    for a, r, y in ((40, .3, 1.97), (170, .38, 1.95), (280, .24, 1.99)):   # stubs: longer ones read as a hand (step 574)
        sc.add(kit.limb(pol(a, .15, 1.8), pol(a, r, y), .15, .1), k=.06)
    clay(k, sc, .04, 1100)
    p = k.part("petal")

    def at(u, v):
        w = .3 + .72 * math.sin(math.pi * min(u * .95 + .12, 1)) ** .8
        w = w * (1 - max(u - .8, 0) * 3.6) + .05 * noise.noise(Vector((u * 9, 3 if v > 0 else 7, 0))) * abs(v)
        x = .0 + .62 * math.sin(math.pi * u * .82) - .95 * u ** 2.6
        return (x - .34 * v * v * w - .03 * math.cos(v * 9), 3.45 * u - .25 * u * v * v, v * w)
    sheet(p, at, 14, 10, .16, "rot", "petal")
    for v in (-.55, 0, .55):
        tube(p, [Vector(at(u, v * (1 - .5 * u))) + Vector((.07 * (1 - u), 0, 0)) for u in (.02, .25, .5, .75, .97)], .07 if v == 0 else .045, .008, "vein", 6, 3, .3)
    for i in range(6):                                               # a fringe of hooks down each edge
        for s in (-1, 1):
            u = .36 + .11 * i
            c = Vector(at(u, s))
            p.cyl(c, c + Vector((-.13, .12, .13 * s)), .038, "tooth", segs=4, r2=.003)
    p = k.part("root")
    tube(p, [(0, .18, -1.1), (.14, .28, -1.9), (-.16, .14, -2.8), (.12, .2, -3.8), (-.05, .06, -4.8), (.02, -.1, -5.7)], .33, .02, "root", 8, 4, .45, 3)
    tube(p, [(-.1, .16, -2.5), (-.5, .16, -3.2), (-.75, .05, -4.0), (-.7, -.08, -4.6)], .16, .01, "root", 6, 3, .4, 5)
    tube(p, [(.08, .18, -3.3), (.45, .16, -3.9), (.55, -.06, -4.6)], .13, .01, "root", 6, 3, .4, 6)
    p = k.part("sac")
    sc = kit.Sculpt("sac")
    sc.add(kit.blob((0, -.04, 0), (.78, .82, .78)))
    for i in range(8):
        a, y = 137 * i, -.45 + .13 * i
        sc.add(kit.blob(pol(a, .52, y), (.3, .32, .3)), k=.07)
    clay(k, sc, .04, 1300)
    for i in range(6):                                               # the membrane that holds it, gathered at the foot
        a = 60 * i
        tube(p, [pol(a, .55, -1.0), pol(a + 8, .8, -.55), pol(a + 16, .9, 0), pol(a + 22, .68, .5), pol(a + 30, .15, .88)], .07, .03, "vein", 6, 3, .3, i)
    p = k.part("stalk")                                              # along y, 2.2 m, gnarled
    tube(p, [(0, -1.1, 0), (.12, -.5, .06), (-.1, .1, -.05), (.06, .6, .05), (0, 1.1, 0)], .2, .12, "rot", 8, 4, .5, 2)
    tube(p, [(.15, -1.0, 0), (-.12, -.3, .15), (.14, .4, .1), (-.05, 1.1, 0)], .06, .05, "vein", 5, 3, .3, 4)


def rot_cache(k):
    """What a beaten maw leaves round its cache: a split husk and roots, sap-lit, or grown with clear crystal (a clean lane)."""
    p = k.part("husk")
    for i in range(7):
        a = 360 * i / 7 + 14
        t = Vector(pol(a + 90, 1))
        h = .5 + .14 * (i % 3)

        def at(u, v, a=a, t=t, h=h):
            w = .42 * math.sin(math.pi * min(u * .8 + .2, 1)) ** .7 * (1 - max(u - .75, 0) * 3.4)
            r = .86 + .42 * math.sin(u * 2.3) - .06 * v * v
            return Vector(pol(a, r, h * u - .05)) + t * v * w
        sheet(p, at, 6, 4, .08, "rot", "petal")
    for i in range(7):
        crawl(p, 360 * i / 7 + 40, .8, 1.7 + .3 * (i % 2), .1, "root", i + 30, .08, 4, 6)
    p = k.part("sap")
    for i in range(9):
        a = 40 * i + 8
        lump(p, pol(a, 1.06 + .16 * (i % 2), .1), (.13, .17, .13), i, "sap", 2, True)
    p = k.part("clean")
    for i in range(9):
        a = 40 * i + 8
        for j in range(2):
            shard(p, pol(a + 9 * j, 1.08 + .1 * j, -.03), pol(a + 12 * j, 1.22 + .14 * j, .55 - .22 * j + .12 * (i % 3)), .085, "crystal", 5, i * 3 + j)


def sap_pod(k):
    """Three swollen bulbs of sap in torn sepals: something to gather. And `drop`, the bead over a swollen walker."""
    p = k.part("pod")
    rng = random.Random(3)
    for i in range(3):
        a, r = 120 * i, .5 - .09 * i
        c = Vector(pol(a, .43, 0))
        lean = Vector(pol(a, .16, 0))
        prof = [(.0, .02), (r * .62, .1), (r * .98, r * .7), (r * .92, r * 1.15), (r * .5, r * 1.75), (r * .16, r * 2.1), (0, r * 2.35)]
        old = set(p.bm.verts)
        lathe(p, prof, "sap", 14)
        for v in p.bm.verts:
            if v not in old:
                v.co = v.co + c + lean * (v.co.y / r)
        for j in range(5):                                           # sepals, peeling back
            b = 72 * j + 20 * i
            t = Vector(pol(b + 90, 1))

            def at(u, v, b=b, t=t, r=r, c=c):
                w = r * .52 * math.sin(math.pi * min(u * .75 + .25, 1)) ** .8
                return c + Vector(pol(b, r * (.45 + .72 * math.sin(u * 1.75) + .2 * u * u), r * 1.3 * u - .02)) + t * v * w
            sheet(p, at, 5, 3, .05, "rot", "petal")
    for i in range(6):
        crawl(p, 60 * i + rng.uniform(-9, 9), .3, 1.15, .075, "root", i + 9, .06, 4, 5)
    p = k.part("jars")                                               # region 3: the lab bottled it
    p.box((0, .08, 0), (1.25, .16, .95), "steel", .03)
    for x, z, h in ((-.36, .08, .95), (.34, -.14, .8), (.1, .28, .55)):
        p.cyl((x, .16, z), (x, .26, z), .25, "paint", segs=10)
        lathe(p, [(.17, .26), (.2, .3), (.2, h - .05), (.15, h)], "sap", 12, (x, 0, z))
        p.cyl((x, h, z), (x, h + .1, z), .22, "steel", segs=10, r2=.17)
        for j in range(3):
            q = pol(120 * j + 40, .235)
            p.box((x + q[0], (h + .26) / 2, z + q[2]), (.04, h - .24, .04), "steel", 0)
    tube(p, [(-.36, 1.05, .08), (-.2, 1.25, -.1), (.2, 1.15, -.2), (.34, .9, -.14)], .04, .04, "cable", 5, 3)
    p = k.part("drop")
    lathe(p, [(0, -.28), (.17, -.23), (.27, -.06), (.24, .1), (.1, .3), (0, .44)], "sap", 12)


# --- The Lockdown Siege (region 3, docs/PLAN-region3.md: worn enamel, steel, ochre; light only from amber lamps) ----

def panel(p, a, r, y, size, slot, tilt=0.0, bevel=.03):
    """A plate standing on a circle, facing out: size is (thickness, height, width)."""
    p.box(pol(a, r, y), size, slot, bevel, rot=(0, -a, tilt))


def door_core(k):
    """The Door Core, in RotHeart's parts: a reactor drum, its charge in the crown, shutters, conduits, capacitors, the relay coil."""
    p = k.part("bulb")
    lathe(p, [(1.78, -1.7), (1.78, -1.4), (1.45, -1.25), (1.28, -.2), (1.05, .75), (.95, 1.0), (.62, 1.05), (.55, .6), (0, .5)], "steel", 12, smooth=False)
    for i in range(12):
        a = 30 * i + 15
        panel(p, a, 1.42, -.75, (.14, .85, .62), "paint" if i % 3 else "steel", 8)
        panel(p, a, 1.17, .3, (.12, .78, .5), "paint", 13)
        if i % 3 == 0:                                               # vents with a light behind the slats
            for j in range(4):
                panel(p, a, 1.48 - .02 * j, -1.0 + .17 * j, (.06, .05, .46), "amber" if j in (1, 2) else "dark", 8, 0)
    p.ring((0, -1.32, 0), 1.72, .1, .1, "stripe", segs=24, axis="y")
    p.ring((0, -.24, 0), 1.36, .14, .12, "steel", segs=24, axis="y")
    p.ring((0, 1.0, 0), .86, .2, .16, "stripe", segs=24, axis="y", bevel=.02)
    p.ring((0, 1.06, 0), .68, .07, .1, "amber", segs=24, axis="y")
    for i in range(6):                                               # the hinges its shutters swing on
        a = 60 * i
        p.box(pol(a, 1.3, -.35), (.3, .28, .62), "steel", .04, rot=(0, -a, 0))
        p.box(pol(a + 30, 1.62, -1.5), (.4, .3, .4), "paint", .05, rot=(0, -a - 30, 0))
    p = k.part("core")
    ball(p, (0, 1.55, 0), .52, "core", 16)
    for r in ((90, 0, 0), (90, 60, 0), (90, 120, 0)):
        m = bp._euler((0, r[1], 0))
        s = 20
        for j in range(s):
            q0, q1 = (m @ Vector((math.cos(math.tau * t / s) * .66, math.sin(math.tau * t / s) * .66, 0)) + Vector((0, 1.55, 0)) for t in (j, j + 1))
            p.cyl(q0, q1, .035, "steel", segs=4, caps=False)
    p.cyl((0, 2.15, 0), (0, 2.42, 0), .1, "steel", segs=8, r2=.05)
    p = k.part("petal")                                              # a shutter of two plates and its ram
    for (x0, y0), (x1, y1), w0, w1 in (((.0, .05), (.42, 1.7), 1.2, 1.3), ((.42, 1.74), (-.5, 3.2), 1.26, .36)):
        a0, a1 = Vector((x0, y0, 0)), Vector((x1, y1, 0))
        n = Vector((y1 - y0, x0 - x1, 0)).normalized()
        for slot, t0, t1, inset in (("paint", .02, .13, 0), ("steel", -.08, .02, .05), ("amber", -.1, -.08, .62)):
            b = [a0 + n * t + Vector((0, 0, z * (w0 / 2 - inset * .8))) for t in (t0, t1) for z in (-1, 1)]
            c = [a1 + n * t + Vector((0, 0, z * max(w1 / 2 - inset * .4, .07))) for t in (t0, t1) for z in (-1, 1)]
            v = [p.bm.verts.new(q) for q in b + c]
            for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6), (0, 4, 5, 1)):
                p.bm.faces.new([v[i] for i in f])
            p._finish(v, slot, .025 if slot == "paint" else 0)
        c = (a0 + a1) / 2 + n * .15
        p.box(c, (.05, .16, w0 * .72), "stripe", .01, rot=(0, 0, math.degrees(math.atan2(-(x1 - x0), y1 - y0))))
        for z in (-1, 1):
            q = a0.lerp(a1, .2) + n * .13 + Vector((0, 0, z * w0 * .38))
            p.cyl(q, q + n * .06, .06, "steel", segs=6)
    p.cyl((.42, 1.72, -.6), (.42, 1.72, .6), .1, "steel", segs=8)
    p.cyl((.24, .1, 0), (.52, 1.3, 0), .08, "steel", segs=8)
    p = k.part("root")                                               # a conduit run to a floor socket
    for i, x in enumerate((-.2, 0, .2)):
        tube(p, [(x, .25, -1.3), (x * 1.3 + .08, .12, -2.2), (x - .1, .1, -3.4), (x * .8 + .05, .1, -4.6), (x, .12, -5.5)], .1 if i == 1 else .075, .075, "cable", 6, 3)
    for z in (-1.9, -3.2, -4.5):
        p.box((0, .1, z), (.72, .2, .2), "steel", .03)
        p.box((0, .205, z), (.5, .02, .1), "stripe", 0)
    p.box((0, .12, -5.6), (.8, .3, .5), "paint", .04)
    p.box((0, .28, -5.6), (.3, .03, .12), "amber", 0)
    p = k.part("sac")                                                # a capacitor
    lathe(p, [(.62, -1.0), (.7, -.9), (.62, -.78), (.5, -.74), (.5, .5), (.62, .54), (.66, .66), (.5, .78), (.24, .84), (.2, 1.0), (0, 1.0)], "steel", 14)
    for i in range(6):
        a = 60 * i
        panel(p, a, .54, -.12, (.12, 1.05, .34), "paint", 0)
        panel(p, a + 30, .52, -.12, (.05, .9, .13), "amber", 0, 0)
    p.ring((0, .6, 0), .66, .08, .1, "stripe", segs=20, axis="y")
    ball(p, (0, 1.02, 0), .15, "amber", 8)
    p = k.part("coil")                                               # the relay coil: break it before the ring fills
    lathe(p, [(.6, -1.0), (.6, -.82), (.26, -.72), (.2, .5), (.0, .55)], "steel", 12)
    for i in range(5):
        lathe(p, [(.0, -.62 + .24 * i), (.52 - .05 * i, -.6 + .24 * i), (.52 - .05 * i, -.52 + .24 * i), (0, -.5 + .24 * i)], "stripe" if i % 2 else "paint", 14)
        p.ring((0, -.43 + .24 * i, 0), .34 - .03 * i, .06, .07, "amber", segs=14, axis="y")
    ball(p, (0, .82, 0), .27, "core", 12)
    for i in range(3):
        a = 120 * i
        tube(p, [pol(a, .15, .45), pol(a, .42, .65), pol(a, .4, .95), pol(a, .16, 1.15)], .04, .02, "steel", 5, 3)
    p = k.part("stalk")
    for i in range(3):
        a = 120 * i
        tube(p, [pol(a, .1, -1.1), pol(a + 60, .14, -.4), pol(a + 130, .1, .3), pol(a + 190, .08, 1.1)], .06, .06, "cable", 5, 3)
    for y in (-.6, .1, .8):
        p.cyl((0, y - .06, 0), (0, y + .06, 0), .2, "steel", segs=8)


def _shell(p, a, hinge=0.0):
    """One third of the pod's hull at angle a, swung open by `hinge` degrees about its foot."""
    old = set(p.bm.verts)
    prof = [(.92, .55), (1.22, 1.0), (1.28, 1.7), (1.08, 2.45), (.62, 2.95)]

    def at(u, v):
        i = min(int(u * 4), 3)
        t = u * 4 - i
        r, y = (prof[i][j] + (prof[i + 1][j] - prof[i][j]) * t for j in (0, 1))
        return Vector(pol(57 * v, r, y))
    sheet(p, at, 8, 8, .16, "paint", "dark")
    for y, r in ((1.05, 1.26), (2.3, 1.18)):
        for j in range(6):
            q0, q1 = pol(-54 + 18 * j, r, y), pol(-36 + 18 * j, r, y)
            p.cyl(q0, q1, .05, "steel", segs=4)
    panel(p, 0, 1.33, 1.7, (.06, .75, .42), "stripe", 0, .02)
    panel(p, 0, 1.37, 1.7, (.04, .4, .16), "amber", 0, 0)
    m = bp._euler((0, -a, 0)) @ bp.Matrix.Translation(Vector((.92, .5, 0))) @ bp._euler((0, 0, -hinge)) @ bp.Matrix.Translation(Vector((-.92, -.5, 0)))
    for v in p.bm.verts:
        if v not in old:
            v.co = m @ v.co


def _pod_base(p):
    lathe(p, [(0, -.12), (.45, -.02), (.92, .3), (1.0, .5), (.9, .6), (0, .6)], "steel", 16)
    p.ring((0, .5, 0), 1.0, .1, .12, "stripe", segs=24, axis="y")
    for i in range(3):                                               # splayed feet
        a = 120 * i + 60
        tube(p, [pol(a, .85, .5), pol(a, 1.35, .75), pol(a, 1.62, .05)], .09, .09, "steel", 6, 3)
        p.cyl(pol(a, 1.62, -.02), pol(a, 1.62, .1), .26, "steel", segs=8, r2=.18)


def drop_pod(k):
    """A drop pod: shut as it falls, its three hull plates thrown open once it lands."""
    p = k.part("pod")
    _pod_base(p)
    for i in range(3):
        _shell(p, 120 * i)
    lathe(p, [(.7, 2.85), (.6, 3.05), (.3, 3.2), (0, 3.24)], "steel", 14)
    for i in range(3):
        panel(p, 120 * i + 60, 1.0, 2.75, (.55, .62, .07), "steel", -18, .01)
    p = k.part("open")
    _pod_base(p)
    for i in range(3):
        _shell(p, 120 * i, 78)
    p.cyl((0, .6, 0), (0, 1.9, 0), .14, "steel", segs=8)             # the rack its walkers hung on
    for y in (1.0, 1.55):
        for i in range(3):
            p.cyl((0, y, 0), pol(120 * i, .55, y + .08), .05, "steel", segs=5)
    p.cyl((0, 1.9, 0), (0, 2.05, 0), .24, "amber", segs=10)
    p.cyl((0, .6, 0), (0, .64, 0), .42, "amber", segs=16)


def lane_fence(k):
    """One pylon of the laser fence (its emitters face +x, across the lane) and its lamps, lit apart."""
    p = k.part("post")
    p.box((0, .12, 0), (.95, .24, .95), "concrete", .05)
    p.box((-.06, 1.6, 0), (.36, 2.9, .5), "paint", .05)
    p.box((-.06, 3.1, 0), (.5, .22, .62), "steel", .05)
    for z in (-1, 1):
        p.box((-.02, 1.6, .29 * z), (.3, 2.7, .08), "steel", .02)
        p.box((-.2, .5, .34 * z), (.3, .7, .08), "steel", .02, rot=(24 * z, 0, 0))
    p.box((-.06, .55, 0), (.42, .22, .56), "stripe", .02)
    p.box((-.06, 2.75, 0), (.42, .16, .56), "stripe", .02)
    for y in (.6, 1.4, 2.2):
        p.cyl((.08, y, 0), (.3, y, 0), .13, "steel", segs=10, r2=.09)
    tube(p, [(-.3, .1, .2), (-.34, 1.0, .12), (-.28, 2.2, .1), (-.2, 2.9, .05)], .045, .045, "cable", 5, 3)
    p = k.part("lamp")
    for y in (.6, 1.4, 2.2):
        p.cyl((.28, y, 0), (.33, y, 0), .075, "amber", segs=10)
    p.cyl((-.06, 3.2, 0), (-.06, 3.42, 0), .14, "amber", segs=10, r2=.09)


def fence_switch(k):
    """The lane's switch: a leaning pedestal with a hooded lamp (a part of its own: it dims while the fence recharges)."""
    p = k.part("base")
    p.box((0, .06, 0), (1.0, .12, .8), "concrete", .03)
    p.box((0, .5, -.05), (.6, .85, .42), "paint", .05)
    p.box((0, .98, .02), (.86, .16, .62), "steel", .03, rot=(18, 0, 0))
    p.box((0, 1.07, .05), (.74, .03, .48), "stripe", .01, rot=(18, 0, 0))
    p.cyl((0, 1.06, .02), (0, 1.16, 0), .24, "steel", segs=14)
    for x in (-.3, .3):
        p.box((x, .5, .18), (.07, .7, .05), "steel", .01)
    tube(p, [(.25, .3, -.25), (.45, .1, -.4), (.5, .03, -.8)], .05, .05, "cable", 5, 3)
    tube(p, [(-.33, 1.05, -.18), (-.3, 1.5, -.2), (0, 1.62, -.16), (.3, 1.5, -.2), (.33, 1.05, -.18)], .035, .035, "steel", 5, 3)
    p = k.part("lamp")
    lathe(p, [(.2, 1.14), (.2, 1.24), (.14, 1.36), (0, 1.41)], "amber", 14)


def lab_hatch(k):
    """Region 3's maw: a floor hatch forced from below, its leaves bent up round a shaft that glows ember."""
    p = k.part("maw")
    rng = random.Random(5)
    p.ring((0, .1, 0), 1.75, .55, .34, "steel", segs=24, axis="y", bevel=.04)
    for i in range(12):
        if i in (3, 8):
            continue
        slab(p, 30 * i + 3, 30 * i + 17, 1.55, 1.98, .26, .3, "stripe", .005)
    lathe(p, [(1.45, .2), (1.2, -.05), (1.1, .02), (1.0, .06), (0, .08)], "throat", 20)
    for i in range(6):                                               # the leaves, torn up at different angles
        a = 60 * i + 14
        old = set(p.bm.verts)
        sheet(p, lambda u, v: Vector((1.5 - 1.25 * u + .12 * math.sin(u * 3), .0, v * (.72 - .66 * u))), 4, 3, .13, "paint", "steel")
        tilt = rng.uniform(62, 118)
        m = bp._euler((0, -a, 0)) @ bp.Matrix.Translation(Vector((1.5, .28, 0))) @ bp._euler((0, 0, -tilt)) @ bp.Matrix.Translation(Vector((-1.5, 0, 0)))
        for v in p.bm.verts:
            if v not in old:
                v.co = m @ v.co
    for i in range(6):                                               # what came up with it
        a = 60 * i + 40
        tube(p, [pol(a, 1.0, .0), pol(a + 8, 1.35, .75), pol(a + 14, 1.95, .5), pol(a + rng.uniform(5, 30), 2.7 + .4 * (i % 2), .03)], .075, .05, "cable", 6, 4)
    for i in range(5):
        a = 72 * i
        lump(p, pol(a, 2.1 + .2 * (i % 2)), (.26, .2, .22), i, "concrete")
    for a in (105, 255):                                             # its warning lamps still turning over
        p.cyl(pol(a, 1.76, .25), pol(a, 1.76, .5), .13, "throat", segs=8, r2=.1)


def lab_cache(k):
    """Region 3's cache: the hatch's scrap raked round the chest, lamp-lit (a clean lane grows rot_cache/clean instead)."""
    p = k.part("husk")
    rng = random.Random(8)
    for i in range(7):
        a = 360 * i / 7 + 14
        p.box(pol(a, 1.12, .22), (.07, .5 + .12 * (i % 3), .62), "paint" if i % 2 else "steel", .02, rot=(rng.uniform(-14, 14), -a, -24 - 6 * (i % 3)))
    for i in range(5):
        a = 72 * i + 30
        tube(p, [pol(a, .9, .05), pol(a + 14, 1.3, .22), pol(a + 30, 1.6, .03)], .06, .05, "cable", 5, 3)
    p.box(pol(200, 1.35, .1), (.5, .16, .34), "stripe", .02, rot=(0, 40, 8))
    p = k.part("sap")
    for i in range(5):
        a = 72 * i + 50
        p.cyl(pol(a, 1.18, .0), pol(a, 1.2, .26), .09, "amber", segs=8, r2=.06)


BUILDERS = {"plinth": plinth, "ward_frost": ward(frost, ("rime", "hail")), "ward_spark": ward(spark, ("chain", "overload")),
            "ward_ember": ward(ember, ("wildfire", "kiln")), "ward_thorn": ward(thorn, ("bramble", "spike")),
            "ward_beacon": ward(beacon, ("lens", "rally")), "ward_sentinel": ward(sentinel, ("garrison", "bulwark")), "crust": crust,
            "rot_maw": rot_maw, "rot_heart": rot_heart, "rot_cache": rot_cache, "sap_pod": sap_pod,
            "door_core": door_core, "drop_pod": drop_pod, "lane_fence": lane_fence, "fence_switch": fence_switch,
            "lab_hatch": lab_hatch, "lab_cache": lab_cache}


class Kit:
    """The parts of one file: hard shapes gather in a Prop, sculpted ones join it at the end."""

    def __init__(self):
        self.parts = []
        self.clay = []

    def part(self, name):
        self.close()
        self.parts.append([bp.Prop(name), None])
        return self.parts[-1][0]

    def close(self):
        if self.parts and self.parts[-1][1] is None:
            self.parts[-1][1], self.clay = self.clay, []


def build(pid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    k = Kit()
    BUILDERS[pid](k)
    k.close()
    made, worst = [], 0
    for p, clays in k.parts:
        name = p.name
        obs = ([p.build()] if len(p.bm.faces) else []) + clays
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        if len(obs) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = ob.data.name = name
        made.append(ob)
        t = bp.tri_count(ob)
        worst = max(worst, t)
        print("%s/%s: %d triangles" % (pid, name, t))
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()
    for o in made:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, pid + ".glb"), export_format="GLB", export_yup=True, export_apply=True,
                              export_animations=False, export_cameras=False, export_lights=False, use_selection=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, pid + ".blend"), compress=True)
    return worst


def main(ids):
    over = []
    for pid in ids or list(BUILDERS):
        worst = build(pid)
        if worst > BUDGET[pid]:
            over.append("%s %d > %d" % (pid, worst, BUDGET[pid]))
    if over:
        print("OVER BUDGET: " + ", ".join(over))
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
