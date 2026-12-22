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
          "paint": (0.5, 0.54, 0.51, 1), "steel": (0.2, 0.22, 0.22, 1), "stripe": (0.55, 0.42, 0.16, 1),
          "cable": (0.07, 0.07, 0.07, 1), "amber": (1.0, 0.72, 0.25, 1), "lamp": (0.62, 0.9, 0.84, 1)}
SLOTS = list(COLORS)
BUDGET = {"plinth": 1600, "ward_frost": 5000, "ward_spark": 5000, "ward_ember": 5000, "ward_thorn": 5000, "ward_beacon": 5000,
          "ward_sentinel": 5000, "crust": 3000}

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
    """The rot that chokes a ward: roots strangling it, blisters between them."""
    p = k.part("crust")
    for i in range(8):
        a = 45 * i
        tube(p, [pol(a, 1.25, -.05), pol(a + 25, .95, .5), pol(a + 60, .8, 1.15), pol(a + 95, .6, 1.75), pol(a + 125, .22, 2.15)], .15, .05, "rot", 7, 4, .4, i)
        if i % 2:
            tube(p, [pol(a, 1.2, .0), pol(a - 30, .92, .7), pol(a - 70, .74, 1.3)], .09, .01, "root", 6, 4, .3, i)
    for i in range(9):
        a = 137 * i
        lump(p, pol(a, .86 - .05 * (i % 3), .4 + .17 * i), (.2, .2, .2), i, "throat" if i % 3 == 0 else "rot", 2, True)


BUILDERS = {"plinth": plinth, "ward_frost": ward(frost, ("rime", "hail")), "ward_spark": ward(spark, ("chain", "overload")),
            "ward_ember": ward(ember, ("wildfire", "kiln")), "ward_thorn": ward(thorn, ("bramble", "spike")),
            "ward_beacon": ward(beacon, ("lens", "rally")), "ward_sentinel": ward(sentinel, ("garrison", "bulwark")), "crust": crust}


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
