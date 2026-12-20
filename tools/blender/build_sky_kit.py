"""Builds the Skyreach Isles' look kit in Blender: art/sky/<id>.glb for the game and art/sky/src/<id>.blend to
open and edit by hand (step 299, plan row R4-05; art README §6, docs/PLAN-region4.md "Palette").

    python build_sky_kit.py [id ...]                                 # with Blender's Python module (bpy)
    blender --background --python build_sky_kit.py -- [id ...]       # with the Blender app

Natural celestial wild, never tech: white stone with gold-veined crystal, star-glass trees, hanging rock under
every isle, a cloud sea, aurora ribbons, and the blue-white star anchor glyph. Godot coordinates (x right,
y up; y = 0 is the isle's top, the underside hangs below 0). Material slots are names only; `SkyKit` swaps each
for the game's material by name:
    stone (sunlit white)  stone_shade (cool grey-white strata)  vein (gold seam, aether)  crystal (clear gold-white)
    turf (pale high meadow)  trunk (pale bark)  glass (star-glass leaf)  glyph (blue-white, safe)  cloud  aurora
Every piece has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402  (the camp's Prop class: bevelled boxes, cylinders, rings)

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "sky")
SRC = os.path.join(OUT, "src")

COLORS = {"stone": (0.82, 0.81, 0.76, 1), "stone_shade": (0.55, 0.58, 0.64, 1), "vein": (0.95, 0.72, 0.25, 1),
          "crystal": (0.98, 0.9, 0.62, 0.8), "turf": (0.52, 0.64, 0.4, 1), "trunk": (0.72, 0.66, 0.56, 1),
          "glass": (0.93, 0.9, 0.78, 0.85), "glyph": (0.7, 0.88, 1.0, 1), "cloud": (0.96, 0.96, 0.98, 1),
          "aurora": (0.5, 0.95, 0.75, 0.5)}
SLOTS = list(COLORS)
BUDGET = {"isle_rock": 1300, "isle_spire": 500, "isle_cliff": 900, "vein_crystal": 500, "star_tree_a": 1500,
          "star_tree_b": 2000, "star_sapling": 400, "star_anchor": 800, "cloud_bank": 900, "aurora_curtain": 400}

bmesh.ops.recalc_face_normals = lambda *a, **k: None   # faces here are wound outward by construction
bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)


def tri(p, pts, slot, away=None):
    """One face. `away` (a point, or a function of the face centre) says which way is out: the face is wound so
    its normal points away from it. These lumps are open shells, so Blender cannot guess their inside."""
    if away is not None:
        cen = [sum(q[k] for q in pts) / len(pts) for k in range(3)]
        ref = away(cen) if callable(away) else away
        a, b, c = (Vector(q) for q in pts[:3])
        if (b - a).cross(c - a).dot(Vector(cen) - Vector(ref)) < 0:
            pts = list(reversed(pts))
    f = p.bm.faces.new([p.bm.verts.new(q) for q in pts])
    f.material_index = SLOTS.index(slot)
    f.smooth = False


def blob(p, c, r, slot, rng, jit=0.18, squash=1.0, subs=1, keep=None):
    """A faceted lump: a jittered icosphere centred on c (`squash` scales its height; `keep(y)` drops faces)."""
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=subs, radius=1.0)
    for v in tmp.verts:
        k = 1.0 + rng.uniform(-jit, jit)
        v.co = Vector((v.co.x * r * k, v.co.y * r * k * squash, v.co.z * r * k))
    for f in tmp.faces:
        pts = [(c[0] + v.co.x, c[1] + v.co.y, c[2] + v.co.z) for v in f.verts]
        if keep is not None and not keep(sum(q[1] for q in pts) / 3):
            continue
        tri(p, pts, slot, c)
    tmp.free()


def cone_rock(p, c, r, depth, slot, rng, rings=5, segs=9, vein_every=0):
    """An inverted lump hanging down from y = c[1]: stacked rings that narrow and wander, strata by colour."""
    axis = lambda q: (c[0], q[1], c[2])  # noqa: E731
    layers = []
    for i in range(rings + 1):
        t = i / rings
        rad = r * (1.0 - t) ** 0.8 * (1.0 + rng.uniform(-0.12, 0.12)) + 0.05
        cx = c[0] + rng.uniform(-0.25, 0.25) * r * t
        cz = c[2] + rng.uniform(-0.25, 0.25) * r * t
        y = c[1] - depth * t
        layers.append([(cx + math.cos(a) * rad * (1 + rng.uniform(-0.2, 0.2)), y, cz + math.sin(a) * rad * (1 + rng.uniform(-0.2, 0.2)))
                       for a in (math.tau * k / segs for k in range(segs))])
    for i in range(rings):
        s = slot if i % 2 == 0 else "stone_shade"
        for k in range(segs):
            a, b = layers[i][k], layers[i][(k + 1) % segs]
            c2, d = layers[i + 1][(k + 1) % segs], layers[i + 1][k]
            if vein_every and (k + i) % vein_every == 0 and i in (1, 2):
                tri(p, [a, d, c2], "vein", axis)
                tri(p, [a, c2, b], s, axis)
            else:
                tri(p, [a, d, c2], s, axis)
                tri(p, [a, c2, b], s, axis)
    tip = (c[0], c[1] - depth - 0.15 * depth, c[2])
    last = layers[-1]
    for k in range(segs):
        tri(p, [last[k], tip, last[(k + 1) % segs]], "stone_shade", axis)


def crystal(p, c, h, r, slot="crystal", tilt=(0, 0), segs=5):
    """A tall six-ish sided shard standing on c, leaning by tilt (x, z) metres at the tip."""
    axis = lambda q: (c[0], q[1], c[2])  # noqa: E731
    base = [(c[0] + math.cos(a) * r, c[1], c[2] + math.sin(a) * r) for a in (math.tau * k / segs for k in range(segs))]
    mid = [(c[0] + math.cos(a) * r * 0.9 + tilt[0] * 0.55, c[1] + h * 0.7, c[2] + math.sin(a) * r * 0.9 + tilt[1] * 0.55)
           for a in (math.tau * k / segs for k in range(segs))]
    tip = (c[0] + tilt[0], c[1] + h, c[2] + tilt[1])
    for k in range(segs):
        k2 = (k + 1) % segs
        tri(p, [base[k], base[k2], mid[k2]], slot, axis)
        tri(p, [base[k], mid[k2], mid[k]], slot, axis)
        tri(p, [mid[k], mid[k2], tip], slot, axis)


# --- Terrain ----------------------------------------------------------------------------------

def isle_rock(p):
    """What hangs under an isle: a tapering mass of white and grey strata, gold seams, a few crystal stalactites."""
    rng = random.Random(51)
    cone_rock(p, (0, 0, 0), 3.6, 9.0, "stone", rng, rings=5, segs=10, vein_every=4)
    cone_rock(p, (2.6, 0, 1.0), 1.5, 4.2, "stone", rng, rings=3, segs=7)
    cone_rock(p, (-2.4, 0, -1.4), 1.2, 3.4, "stone", rng, rings=3, segs=7)
    for x, z, d in ((0.8, 0.4, 0.9), (-1.2, 0.9, 0.7)):
        crystal(p, (x, -3.4, z), -d, 0.14, "crystal", segs=4)


def isle_spire(p):
    """A cluster of hanging crystal-veined stalactites, for the underside of bridges and ledges."""
    rng = random.Random(8)
    for x, z, h in ((0, 0, 3.2), (0.7, 0.3, 2.0), (-0.6, 0.4, 2.4), (0.2, -0.7, 1.5)):
        cone_rock(p, (x, 0, z), 0.5, h, "stone", rng, rings=3, segs=6)
    crystal(p, (0.1, -1.6, 0.1), -1.0, 0.1, "crystal", segs=4)


def isle_cliff(p):
    """A cliff face the size of FieldKit's (10 x 9 m, 1.3 m deep, z = 0 at the face's back): white strata, a gold seam, turf cap."""
    rng = random.Random(33)
    bands = [("stone", 0.0, 2.2), ("stone_shade", 2.2, 3.4), ("stone", 3.4, 5.6), ("stone_shade", 5.6, 6.6), ("stone", 6.6, 8.6)]
    edges = [-5.0]
    while edges[-1] < 5.0 - 0.9:                                   # columns of uneven width
        edges.append(min(5.0, edges[-1] + rng.uniform(1.0, 2.2)))
    edges[-1] = 5.0
    for slot, y0, y1 in bands:
        for x0, x1 in zip(edges, edges[1:]):
            lo, hi = y0 + (rng.uniform(-0.35, 0.35) if y0 > 0 else 0), y1 + (rng.uniform(-0.35, 0.35) if y1 < 8.6 else 0)
            d = 1.3 * rng.uniform(0.35, 1.0)                          # how far this slab juts out
            p.box(((x0 + x1) / 2, (lo + hi) / 2, d / 2), (x1 - x0 + 0.06, hi - lo, d), slot, 0.0,
                  rot=(rng.uniform(-2, 2), rng.uniform(-3, 3), rng.uniform(-2.5, 2.5)))
    for x, y in ((-3.4, 3.4), (1.6, 5.7), (3.6, 2.3)):             # ledges and fallen blocks
        p.box((x, y, 0.95), (rng.uniform(1.0, 1.8), 0.25, 0.7), "stone", 0.0, rot=(0, rng.uniform(-8, 8), rng.uniform(-3, 3)))
    for k, (x, y) in enumerate(((-3.0, 4.4), (0.5, 3.0), (3.2, 5.0))):                  # the gold seams
        p.box((x, y, 1.18 - 0.1 * k), (rng.uniform(1.6, 2.6), 0.07, 0.12), "vein", 0.0, rot=(0, 0, rng.uniform(-8, 8)))
    p.box((0, 8.7, 0.62), (10.2, 0.26, 1.35), "turf", 0.1)
    for x in (-3.6, 2.4):
        crystal(p, (x, 8.8, 0.9), 0.9, 0.1, "crystal", tilt=(0.1, 0.2), segs=4)


def vein_crystal(p):
    """A standing gold-veined crystal cluster: a tall shard, leaning companions, a stone footing."""
    rng = random.Random(5)
    blob(p, (0, 0.0, 0), 1.1, "stone", rng, jit=0.16, squash=0.45, keep=lambda y: y > -0.05)
    crystal(p, (0, 0.18, 0), 2.5, 0.26, tilt=(0.25, 0.1))
    for ang, h, r in ((0.4, 1.6, 0.18), (2.2, 1.3, 0.16), (3.9, 1.8, 0.17), (5.2, 1.0, 0.14)):
        crystal(p, (math.cos(ang) * 0.55, 0.12, math.sin(ang) * 0.55), h, r, tilt=(math.cos(ang) * 0.4, math.sin(ang) * 0.4))
    p.box((0, 0.5, 0.45), (0.9, 0.05, 0.05), "vein", 0.0, rot=(0, 20, 12))


# --- Trees (star-glass: a pale bark, lobes of faceted translucent glass that catch the light) ------

def _trunk(p, pts, r0, r1, segs=6):
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        t = i / max(1, len(pts) - 1)
        p.cyl(a, b, r0 + (r1 - r0) * t, "trunk", segs=segs, r2=r0 + (r1 - r0) * (t + 1 / len(pts)))


def star_tree_a(p):
    """Tall and slender: a leaning trunk, three tiers of glass lobes narrowing to a spire, a gold seam up the bark."""
    rng = random.Random(61)
    pts = [(0, 0, 0), (0.15, 1.6, 0.1), (0.05, 3.2, 0.25), (0.25, 4.8, 0.2), (0.3, 6.2, 0.3)]
    _trunk(p, pts, 0.28, 0.1)
    for y, r, n in ((2.6, 1.5, 5), (4.0, 1.2, 4), (5.3, 0.85, 3)):
        for k in range(n):
            a = math.tau * k / n + rng.uniform(-0.3, 0.3)
            blob(p, (pts[2][0] + math.cos(a) * r * 0.7, y, pts[2][2] + math.sin(a) * r * 0.7), r * 0.55, "glass", rng, jit=0.2, squash=0.8)
    crystal(p, (0.3, 6.2, 0.3), 1.2, 0.08, "crystal", segs=4)
    p.box((0.12, 1.4, 0.3), (0.04, 2.2, 0.03), "vein", 0.0, rot=(4, 0, 3))


def star_tree_b(p):
    """Broad and bent by the high wind: a heavy low trunk, one great canopy of lobes with gold-white glints."""
    rng = random.Random(77)
    pts = [(0, 0, 0), (-0.3, 1.0, 0.1), (-0.8, 2.0, 0.2), (-1.0, 2.9, 0.3)]
    _trunk(p, pts, 0.42, 0.18, segs=7)
    p.cyl((-0.1, 1.3, 0.0), (1.1, 2.7, 0.2), 0.16, "trunk", segs=5, r2=0.08)
    for c, r in (((-1.1, 3.4, 0.3), 1.5), ((0.4, 3.1, -0.6), 1.2), ((1.3, 3.5, 0.3), 1.1), ((-0.2, 4.2, 0.4), 1.1), ((-2.0, 3.1, -0.5), 0.9)):
        blob(p, c, r, "glass", rng, jit=0.2, squash=0.75, subs=2)
    for c in ((-0.6, 4.9, 0.4), (1.0, 4.4, 0.0)):
        crystal(p, c, 0.5, 0.06, "crystal", segs=4)


def star_sapling(p):
    """A young star-glass tree and a little turf mound, for dressing."""
    rng = random.Random(9)
    blob(p, (0, 0, 0), 0.8, "turf", rng, jit=0.12, squash=0.35, keep=lambda y: y > -0.02)
    _trunk(p, [(0, 0.1, 0), (0.1, 0.9, 0.05), (0.05, 1.7, 0.1)], 0.09, 0.04, segs=5)
    for c, r in (((0.0, 1.9, 0.1), 0.55), ((0.35, 1.4, -0.1), 0.38), ((-0.3, 1.5, 0.2), 0.34)):
        blob(p, c, r, "glass", rng, jit=0.2, squash=0.85)


# --- The star anchor, cloud and aurora -----------------------------------------------------------

def star_anchor(p):
    """The Starhook target (plan: blue-white, steady, blue = safe): a white-stone plinth and a ring that
    holds an eight-point star glyph. Never red, never gold: the glyph is the safe colour."""
    p.cyl((0, 0, 0), (0, 0.25, 0), 0.9, "stone", segs=10, r2=0.8)
    p.cyl((0, 0.25, 0), (0, 0.9, 0), 0.34, "stone_shade", segs=8, r2=0.26)
    p.ring((0, 1.9, 0), 0.75, 0.1, 0.12, "stone", segs=20, axis="z")
    for k in range(8):                                                           # eight points, long and short alternating
        a = math.tau * k / 8
        ln = 0.7 if k % 2 == 0 else 0.42
        tip = (math.cos(a) * ln, 1.9 + math.sin(a) * ln, 0.0)
        l0 = (math.cos(a - 0.38) * 0.14, 1.9 + math.sin(a - 0.38) * 0.14, 0.0)
        r0 = (math.cos(a + 0.38) * 0.14, 1.9 + math.sin(a + 0.38) * 0.14, 0.0)
        tri(p, [l0, tip, r0], "glyph")
        tri(p, [r0, tip, l0], "glyph")                                  # both faces: it is seen from either side
    p.cyl((0, 1.9, -0.06), (0, 1.9, 0.06), 0.1, "glyph", segs=8)
    for s in (-1, 1):                                                            # short stone stays to the plinth
        p.cyl((s * 0.7, 1.2, 0), (s * 0.3, 0.3, 0), 0.05, "stone_shade", segs=4)


def cloud_bank(p):
    """The cloud sea's building block: overlapping puffs with flat undersides (one drawn many times)."""
    rng = random.Random(21)
    for c, r in (((0, 0.5, 0), 3.2), ((3.4, 0.2, 0.8), 2.4), ((-3.3, 0.2, -0.6), 2.6), ((1.2, 0.9, -2.0), 2.0), ((-1.0, 0.7, 2.2), 2.1)):
        blob(p, c, r, "cloud", rng, jit=0.1, squash=0.45, subs=2, keep=lambda y: y > -0.1)


def aurora_curtain(p):
    """One aurora ribbon: a tall curtain 40 m long that waves along its length; the shader fades its edges."""
    n, h = 16, 14.0
    rows = []
    for i in range(n + 1):
        x = -20 + 40 * i / n
        z = math.sin(i * 0.9) * 2.2 + math.sin(i * 0.37) * 3.0
        rows.append(((x, 0.0, z), (x * 1.02, h, z + math.sin(i * 0.6) * 1.2)))
    for (a0, a1), (b0, b1) in zip(rows, rows[1:]):
        f = p.bm.faces.new([p.bm.verts.new(q) for q in (a0, b0, b1, a1)])
        f.material_index = SLOTS.index("aurora")
        g = p.bm.faces.new([p.bm.verts.new(q) for q in (a0, a1, b1, b0)])   # both sides (no culling)
        g.material_index = SLOTS.index("aurora")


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
    if "--" in sys.argv:
        main(sys.argv[sys.argv.index("--") + 1:])
    else:
        main([] if "blender" in os.path.basename(sys.argv[0]).lower() else sys.argv[1:])
