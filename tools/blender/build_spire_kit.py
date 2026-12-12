"""Builds the Drowned Spire's wall kit in Blender: art/spire/<id>.glb for the game and
art/spire/src/<id>.blend to open and edit by hand (GDD 21 §3 E3, art README §6).

    python build_spire_kit.py [id ...]     # with Blender's Python module (pip install bpy)

Pieces (Godot coordinates: x right, y up, +z toward the room; z = 0 is the wall's face, the floor
is y = 0; walls are 2.5 m tall and a cell is 5 m wide):
    wall_trim    a 5 m wall section: plinth, a recessed panel and a cornice (laid over a plain wall)
    wall_broken  the same, collapsed: a gap in the cornice, a fallen course, rubble at the foot
    pillar       a 0.9 m column with a base, a banded shaft and a capital, 2.5 m tall
    arch         a 5 m blind arch against the wall (the shrine's alcove), a glow line in its soffit
    rubble       a heap of fallen blocks about 1.6 m across
    chain        a 2.4 m chain hanging from the cornice, links alternately edge-on
    kelp         a clump of hanging fronds 2 m long (two-sided in game)
Material slots are names only; `SpireKit` swaps each for the dungeon's own material by name:
    wall (the wall shader)   trim (the trim stone)   kelp (the theme's weed)   iron   glow (aether vein)
Every piece is drawn many times through MultiMesh, so each has a small triangle budget (BUDGET);
the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh  # noqa: F401

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402  (the camp's Prop class: bevelled boxes, cylinders, rings)

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "spire")
SRC = os.path.join(OUT, "src")

SLOTS = ["wall", "trim", "kelp", "iron", "glow"]
COLORS = {"wall": (0.3, 0.31, 0.35, 1), "trim": (0.28, 0.29, 0.32, 1), "kelp": (0.16, 0.3, 0.14, 1),
          "iron": (0.12, 0.11, 0.1, 1), "glow": (0.3, 0.65, 1.0, 1)}
BUDGET = {"wall_trim": 260, "wall_broken": 320, "pillar": 260, "arch": 420, "rubble": 160,
          "chain": 200, "kelp": 120}

bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)


def wall_trim(p):
    p.box((0, 0.17, 0.12), (4.9, 0.34, 0.24), "trim", 0.03)            # plinth
    p.box((0, 1.25, 0.05), (3.9, 1.5, 0.1), "wall", 0.04)               # recessed panel, proud of the wall
    p.box((0, 1.25, 0.12), (4.1, 0.08, 0.06), "trim", 0.0)              # its lower and upper frame
    p.box((0, 2.0, 0.12), (4.1, 0.08, 0.06), "trim", 0.0)
    p.box((0, 2.38, 0.14), (4.9, 0.24, 0.28), "trim", 0.04)             # cornice
    for s in (-1, 1):
        p.box((s * 2.0, 1.25, 0.1), (0.14, 1.5, 0.12), "trim", 0.02)    # panel stiles


def wall_broken(p):
    p.box((0, 0.17, 0.12), (4.9, 0.34, 0.24), "trim", 0.03)
    p.box((-1.2, 0.95, 0.05), (2.3, 1.1, 0.1), "wall", 0.04)            # panel, half of it left
    p.box((-1.2, 1.55, 0.12), (2.5, 0.08, 0.06), "trim", 0.0)
    p.box((-1.95, 2.38, 0.14), (2.0, 0.24, 0.28), "trim", 0.04)         # cornice, one end only
    p.box((-2.0, 1.25, 0.1), (0.14, 1.5, 0.12), "trim", 0.02)
    p.box((1.3, 0.55, 0.3), (0.9, 0.3, 0.5), "wall", 0.05, rot=(0, 18, 0))   # fallen courses
    p.box((0.4, 0.2, 0.55), (0.7, 0.26, 0.45), "wall", 0.05, rot=(0, -25, 0))
    p.box((1.9, 0.18, 0.7), (0.55, 0.3, 0.4), "trim", 0.05, rot=(0, 40, 6))


def pillar(p):
    p.box((0, 0.12, 0), (1.3, 0.24, 1.3), "trim", 0.03)
    p.cyl((0, 0.24, 0), (0, 2.26, 0), 0.42, "wall", segs=10, r2=0.36)
    for y in (0.7, 1.7):
        p.cyl((0, y - 0.05, 0), (0, y + 0.05, 0), 0.46, "trim", segs=10)
    p.box((0, 2.38, 0), (1.3, 0.24, 1.3), "trim", 0.03)


def arch(p):
    p.box((0, 0.17, 0.12), (4.9, 0.34, 0.24), "trim", 0.03)
    for s in (-1, 1):
        p.box((s * 2.05, 1.1, 0.1), (0.7, 2.2, 0.2), "wall", 0.04)      # piers
        p.box((s * 1.7, 2.1, 0.12), (0.18, 0.14, 0.22), "trim", 0.0)    # impost blocks
    p.ring((0, 1.55, 0.07), 1.55, 0.3, 0.2, "trim", segs=14, a0=0, a1=180)
    p.ring((0, 1.55, 0.02), 1.4, 0.08, 0.1, "glow", segs=14, a0=0, a1=180)   # aether line in the soffit
    p.box((0, 2.38, 0.14), (4.9, 0.24, 0.28), "trim", 0.04)
    p.box((0, 1.05, 0.02), (3.1, 2.1, 0.04), "wall", 0.0)               # the recess behind the arch


def rubble(p):
    rng = random.Random(11)
    for i in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.0, 0.62)
        s = rng.uniform(0.22, 0.5)
        p.box((math.cos(a) * d, s * 0.3, math.sin(a) * d), (s, s * 0.6, s * rng.uniform(0.7, 1.2)),
              "wall" if i % 3 else "trim", 0.0, rot=(rng.uniform(-12, 12), rng.uniform(0, 180), rng.uniform(-12, 12)))


def chain(p):
    n = 12
    for i in range(n):
        y = 2.4 - 0.18 * i
        p.box((0, y, 0), (0.05, 0.2, 0.12) if i % 2 == 0 else (0.12, 0.2, 0.05), "iron", 0.0)
    p.box((0, 2.44, 0), (0.22, 0.1, 0.22), "iron", 0.0)                 # the staple
    p.box((0, 0.1, 0), (0.18, 0.2, 0.18), "iron", 0.02)                 # the hook weight


def kelp(p):
    rng = random.Random(5)
    for k in range(5):
        xo = (k - 2) * 0.22 + rng.uniform(-0.05, 0.05)
        ln = 2.0 * rng.uniform(0.6, 1.0)
        sway = rng.uniform(-0.3, 0.3)
        prev = None
        for s in range(4):
            t = s / 3
            w = 0.1 * (1.0 - 0.5 * t)
            x = xo + sway * t * t
            z = 0.05 + 0.1 * math.sin(t * 3 + k)
            v0 = p.bm.verts.new((x - w, 2.4 - ln * t, z))
            v1 = p.bm.verts.new((x + w, 2.4 - ln * t, z))
            if prev:
                f = p.bm.faces.new((prev[0], prev[1], v1, v0))
                f.material_index = SLOTS.index("kelp")
            prev = (v0, v1)


BUILDERS = {f.__name__: f for f in (wall_trim, wall_broken, pillar, arch, rubble, chain, kelp)}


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
        print("%s: %d triangles%s" % (pid, tris, mark))
        if mark:
            over.append(pid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    main(sys.argv[1:])
