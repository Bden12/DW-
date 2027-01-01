"""Shared by build_armor_cores.py and build_armor_boards.py (docs/art/armor.md): one armor family is one glb
of named PARTS, each built like a weapon (build_weapons.Weapon: the same primitives, slots, `tier` and `shape`).

A family's builder gets an `Armor`; `a.part(name)` gives that part's Weapon, made on first use:

    def bark_plate(a):
        w = a.part("chest")
        with w.shape(0):
            w.plate(...)

The part's name says which joint it hangs from and what its origin is (ArmorShapes.PARTS mirrors this):
    chest     the spine, at shoulder height; modelled round the reference torso below
    shoulder  the RIGHT shoulder joint, +x outward; the game mirrors it for the left
    belt      the hips joint
A new part name needs its row in ArmorShapes.PARTS. Coordinates are Godot's: -z forward, +y up, metres.

Reference torso (Cindrel's; ArmorShapes.FIT scales it to the other forms): half-width 0.20, front z -0.17,
back z +0.17, shoulders at y 0, hips at y -0.26, shoulder joints at x ±0.21.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402, I001 (bpy first: it makes bmesh importable)

import build_weapons as bw  # noqa: E402
import build_props as bp  # noqa: E402

OUT = os.path.join(bw.REPO, "art", "armor")
SRC = os.path.join(OUT, "src")

HALF_W = 0.20
DEPTH = 0.17
HIPS_Y = -0.26


class Armor:
    """The parts of one family, in the order they were first asked for."""

    def __init__(self, name):
        self.name = name
        self.parts = {}

    def part(self, name):
        if name not in self.parts:
            self.parts[name] = bw.Weapon(name)
        return self.parts[name]


def build(fid, builder):
    """Builds one family to art/armor/<fid>.glb; returns the triangles shown at each grade (all parts together,
    the shoulder and cap counted twice)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    a = Armor(fid)
    builder(a)
    tris = [0] * (bw.OMEGA + 1)
    for name, w in a.parts.items():
        ob = w.build()
        if name.startswith("mark"):   # Deep gear only, and small: outside the budget
            continue
        for g, n in enumerate(bw.shown_tris(ob)):
            tris[g] += n * (2 if name in ("shoulder", "cap") else 1)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()   # Godot must not import the .blend files
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fid + ".glb"), export_format="GLB",
                              export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, fid + ".blend"), compress=True)
    return tris


def main(builders, ids, budget):
    over = []
    for fid in ids or list(builders):
        tris = build(fid, builders[fid])
        mark = "" if max(tris) <= budget else "  OVER BUDGET %d" % budget
        print("%s: %d triangles at most (Alpha to Omega: %s)%s" % (fid, max(tris), " ".join(map(str, tris)), mark))
        if mark:
            over.append(fid)
    if over:
        sys.exit("over budget: " + ", ".join(over))
