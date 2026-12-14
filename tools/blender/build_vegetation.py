"""Builds the field's trees and grass in Blender: art/field/<id>.glb (and art/field/src/<id>.blend).

    blender -b -P build_vegetation.py -- [id ...]      # or `python build_vegetation.py [id ...]` with bpy

Pieces (Godot coordinates: x right, y up, +z front; ground at y = 0, the trunk's axis on x = z = 0):
    tree_a / tree_b / tree_c   a broadleaf tree: a tapered, slightly bent trunk with root flare, three
                               to five branches that carry layered leaf lobes (a: round, b: tall and
                               narrow, c: wide and leaning). About 5 m tall at scale 1; the trunk is
                               0.28 m radius at the foot (FieldArea collider is 0.28 * scale).
    tuft_a / tuft_b / tuft_c   a grass tuft: 7-9 tapered, curved blades of different heights, dark at
                               the root and light at the tip (vertex colour), about 0.5 m tall
Material slots are names only (`FieldKit` swaps them): bark (plain bark), leaf (the foliage shader,
tinted per instance by the theme; the vertex colour is a plain shade: dark inside, light on top),
grass (the same foliage shader, blades).
Every piece has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "field")
SRC = os.path.join(OUT, "src")

SLOTS = ["bark", "leaf", "grass"]
BUDGET = {"tree_a": 700, "tree_b": 700, "tree_c": 700, "tuft_a": 25, "tuft_b": 25, "tuft_c": 25}


def _mats():
    out = []
    for name, col in (("bark", (0.32, 0.24, 0.17, 1)), ("leaf", (0.3, 0.5, 0.2, 1)), ("grass", (0.4, 0.6, 0.25, 1))):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.diffuse_color = col
        out.append(m)
    return out


class Piece:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.color.new("Col")

    def shade(self, faces, fn, slot, smooth=True):
        """Colour each face corner with fn(vertex position) -> grey 0..1 and set the slot."""
        idx = SLOTS.index(slot)
        for f in faces:
            f.material_index = idx
            f.smooth = smooth
            for l in f.loops:
                g = fn(l.vert.co)
                l[self.col] = (g, g, g, 1.0)

    def tube(self, pts, radii, sides, slot="bark", shade=lambda p: 1.0, cap_end=True):
        """A tapered tube along pts (list of Vector) with a radius at each point."""
        rings = []
        for i, p in enumerate(pts):
            if i == 0:
                t = pts[1] - pts[0]
            elif i == len(pts) - 1:
                t = pts[-1] - pts[-2]
            else:
                t = pts[i + 1] - pts[i - 1]
            t.normalize()
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            a = t.cross(ref).normalized()
            b = t.cross(a).normalized()
            ring = []
            for k in range(sides):
                ang = math.tau * k / sides
                ring.append(self.bm.verts.new(p + (a * math.cos(ang) + b * math.sin(ang)) * radii[i]))
            rings.append(ring)
        faces = []
        for i in range(len(rings) - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                faces.append(self.bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k])))
        if cap_end:
            faces.append(self.bm.faces.new(rings[-1][::-1]))
        self.shade(faces, shade, slot, smooth=True)
        return faces

    def lobe(self, c, radii, seed, lump=0.28, base=0.55):
        """A leaf lobe: an icosphere stretched to radii, pushed by noise, dark underneath."""
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=2, radius=1.0)
        for v in res["verts"]:
            n = v.co.normalized()
            k = 1.0 + lump * noise.noise(n * 1.7 + Vector((seed, seed * 0.5, 0)))
            v.co = Vector(c) + Vector((n.x * radii[0] * k, n.y * radii[1] * k, n.z * radii[2] * k))
        faces = set()
        for v in res["verts"]:
            faces.update(v.link_faces)
        cy = c[1]
        top = radii[1]
        self.shade(faces, lambda p: max(0.0, min(1.0, base + (1.0 - base) * ((p.y - cy) / top * 0.5 + 0.5))),
                   "leaf", smooth=True)

    def blade(self, root, height, width, lean_dir, lean, segs=2):
        """A tapered blade bent along lean_dir: dark at the root, light at the tip."""
        rows = []
        up = Vector((0, 1, 0))
        side = Vector((-lean_dir.z, 0, lean_dir.x)).normalized()
        for i in range(segs + 1):
            t = i / segs
            p = Vector(root) + lean_dir * (lean * t * t) + up * (height * t * (1.0 - 0.25 * t * t))
            w = width * (1.0 - t) * 0.5
            if i == segs:
                rows.append([self.bm.verts.new(p)])
            else:
                rows.append([self.bm.verts.new(p - side * w), self.bm.verts.new(p + side * w)])
        faces = []
        for i in range(segs):
            a, b = rows[i], rows[i + 1]
            if len(b) == 1:
                faces.append(self.bm.faces.new((a[0], a[1], b[0])))
            else:
                faces.append(self.bm.faces.new((a[0], a[1], b[1], b[0])))
        h = height
        self.shade(faces, lambda p: 0.42 + 0.58 * min(1.0, p.y / h), "grass", smooth=False)
        # Blades are seen from both sides: the shader draws two-sided, so no back faces are needed.

    def build(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        # Godot (x, y, z) -> Blender (x, -z, y); the glTF exporter's +Y up turns it back.
        bmesh.ops.transform(self.bm, matrix=Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))),
                            verts=self.bm.verts)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        mats = _mats()
        used = sorted({q.material_index for q in me.polygons})
        idx = [used.index(q.material_index) for q in me.polygons]
        for o in used:
            me.materials.append(mats[o])
        me.polygons.foreach_set("material_index", idx)
        me.update()
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# --- Trees --------------------------------------------------------------------------------------

def _trunk_path(rng, height, bend):
    """Points up a trunk that leans and curves a little."""
    dirx = rng.uniform(0, math.tau)
    pts = []
    for i in range(6):
        t = i / 5.0
        off = bend * t * t
        pts.append(Vector((math.cos(dirx) * off, height * t, math.sin(dirx) * off)))
    return pts, dirx


def tree(p, seed, height, bend, branch_count, canopy_r, canopy_h, lobes):
    rng = random.Random(seed)
    pts, dirx = _trunk_path(rng, height, bend)
    # Root flare: the first ring is wide and sunk a little, so the trunk grows out of the ground.
    pts[0].y = -0.08
    radii = [0.3, 0.2, 0.17, 0.14, 0.1, 0.06]
    p.tube(pts, radii, 6, shade=lambda q: 0.7 + 0.3 * min(1.0, max(0.0, q.y / height)))
    # Branches off the upper trunk, reaching out and up; each one carries a leaf lobe.
    anchors = []
    for b in range(branch_count):
        t = 0.45 + 0.5 * (b + 0.5) / branch_count
        i = min(4, int(t * 5))
        f = t * 5 - i
        start = pts[i].lerp(pts[i + 1], f)
        a = dirx + math.tau * (b / branch_count) + rng.uniform(-0.4, 0.4)
        reach = canopy_r * rng.uniform(0.55, 0.95) * (1.0 - 0.3 * (t - 0.45))
        rise = rng.uniform(0.5, 1.0) * canopy_h * 0.5
        end = start + Vector((math.cos(a) * reach, rise, math.sin(a) * reach))
        mid = start.lerp(end, 0.5) + Vector((0, rise * 0.15, 0))
        r0 = 0.1 * (1.1 - 0.4 * t)
        p.tube([start, mid, end], [r0, r0 * 0.7, r0 * 0.4], 5, shade=lambda q: 0.8)
        anchors.append(end)
    # Layered canopy: lobes round the branch tips, a crown on top, a few drooping low.
    top = pts[-1]
    centres = []
    for e in anchors:
        centres.append(e + Vector((0, canopy_h * 0.15, 0)))
    centres.append(top + Vector((0, canopy_h * 0.35, 0)))
    for _ in range(max(0, lobes - len(centres))):
        e = rng.choice(anchors)
        centres.append(e + Vector((rng.uniform(-0.6, 0.6), rng.uniform(0.2, canopy_h * 0.55), rng.uniform(-0.6, 0.6))))
    for j, c in enumerate(centres):
        rr = canopy_r * rng.uniform(0.38, 0.55)
        p.lobe(c, (rr, rr * rng.uniform(0.6, 0.8), rr), seed * 7 + j)


def tree_a(p):
    tree(p, 11, 2.3, 0.25, 4, 1.8, 1.8, 6)


def tree_b(p):
    tree(p, 23, 2.9, 0.2, 4, 1.3, 2.3, 6)


def tree_c(p):
    tree(p, 37, 2.0, 0.6, 4, 2.2, 1.4, 6)


# --- Grass --------------------------------------------------------------------------------------

def tuft(p, seed, blades, tall, spread):
    rng = random.Random(seed)
    for i in range(blades):
        a = math.tau * i / blades + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), 0, math.sin(a)))
        root = d * rng.uniform(0.0, spread * 0.35)
        h = tall * rng.uniform(0.55, 1.0) * (1.0 if i % 3 else 1.2)
        p.blade(root, h, rng.uniform(0.09, 0.14), d, rng.uniform(0.08, spread) * h / tall + 0.05)


def tuft_a(p):
    tuft(p, 5, 6, 0.5, 0.35)


def tuft_b(p):
    tuft(p, 9, 5, 0.62, 0.28)


def tuft_c(p):
    tuft(p, 14, 7, 0.42, 0.45)


BUILDERS = {f.__name__: f for f in (tree_a, tree_b, tree_c, tuft_a, tuft_b, tuft_c)}


def tri_count(ob):
    return sum(len(q.vertices) - 2 for q in ob.data.polygons)


def build(pid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p = Piece(pid)
    BUILDERS[pid](p)
    ob = p.build()
    tris = tri_count(ob)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()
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
    argv = sys.argv
    main(argv[argv.index("--") + 1:] if "--" in argv else argv[1:])
