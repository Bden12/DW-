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

SLOTS = ["bark", "leaf", "grass", "cap", "pad", "leaves"]
BUDGET = {"tree_a": 700, "tree_b": 700, "tree_c": 700, "tuft_a": 25, "tuft_b": 25, "tuft_c": 25,
          "swamp_tree_a": 700, "swamp_tree_b": 700, "glowcap": 160, "lily_pad": 90, "cattail": 90,
          "sward_a": 45, "sward_b": 45, "heather": 60, "gorse": 60,
          "wind_tree_a": 1100, "wind_tree_b": 1100, "wind_tree_c": 1100, "fen_tree_a": 1100, "fen_tree_b": 1100, "fen_tree_c": 1100, "star_leaf_a": 1100, "star_leaf_b": 1100, "starbloom": 60, "ivy": 60, "moss": 60, "sedge": 60, "fern": 60, "drygrass": 60, "reed": 60}


def _mats():
    out = []
    for name, col in (("bark", (0.32, 0.24, 0.17, 1)), ("leaf", (0.3, 0.5, 0.2, 1)), ("grass", (0.4, 0.6, 0.25, 1)),
                      ("cap", (0.75, 0.95, 0.35, 1)), ("pad", (0.2, 0.3, 0.15, 1)), ("leaves", (0.35, 0.55, 0.22, 1))):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.diffuse_color = col
        out.append(m)
    return out


def srgb(x):
    """A shade as the colour layer stores it, so that the game reads back x itself (the exporter turns the layer to linear)."""
    x = max(0.0, min(1.0, x))
    return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


class Piece:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.color.new("Col")
        self.round = {}      # vertex -> the middle of its leaf clump: lit as a point on that ball, not as a loose leaf

    def shade(self, faces, fn, slot, smooth=True):
        """Colour each face corner with fn(vertex position) -> grey 0..1 and set the slot."""
        idx = SLOTS.index(slot)
        for f in faces:
            f.material_index = idx
            f.smooth = smooth
            for l in f.loops:
                g = srgb(fn(l.vert.co))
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

    def blade(self, root, height, width, lean_dir, lean, segs=2, slot="grass", dark=0.42):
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
        self.shade(faces, lambda p: dark + (1.0 - dark) * min(1.0, p.y / h), slot, smooth=False)
        # Blades are seen from both sides: the shader draws two-sided, so no back faces are needed.

    def strand(self, top, length, width, seed, slot="leaf"):
        """Hanging moss: a ribbon that falls from top, narrowing and drifting a little (two-sided
        shader, no back faces); dark at the root, paler at the tip."""
        rng = random.Random(seed)
        a = rng.uniform(0, math.tau)
        side = Vector((math.cos(a), 0, math.sin(a)))
        drift = Vector((-side.z, 0, side.x)) * rng.uniform(-0.12, 0.12)
        rows = []
        for i in range(4):
            t = i / 3
            c = Vector(top) + Vector((0, -length * t, 0)) + drift * t * t
            w = width * (1.0 - 0.75 * t) * 0.5
            rows.append([self.bm.verts.new(c - side * w), self.bm.verts.new(c + side * w)])
        faces = [self.bm.faces.new((rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0])) for i in range(3)]
        ty = top[1]
        self.shade(faces, lambda p: 0.45 + 0.4 * min(1.0, (ty - p.y) / length), slot, smooth=False)

    def dome(self, c, r, h, sides, slot, shade=lambda p: 1.0, notch=0.0, under=0.6):
        """A flat dome or disc (h ~ 0): a rim ring and a raised centre, closed underneath. With
        `notch`, a wedge of that many radians is cut from the rim (a lily pad's slit)."""
        c = Vector(c)
        rim = []
        for k in range(sides):
            ang = notch * 0.5 + (math.tau - notch) * k / (sides - 1 if notch else sides)
            rim.append(self.bm.verts.new(c + Vector((math.cos(ang) * r, 0, math.sin(ang) * r))))
        top = self.bm.verts.new(c + Vector((0, h, 0)))
        bot = self.bm.verts.new(c + Vector((0, -h * under, 0)))
        faces = []
        n = len(rim)
        for k in range(n if not notch else n - 1):
            k2 = (k + 1) % n
            faces.append(self.bm.faces.new((rim[k2], rim[k], top)))
            faces.append(self.bm.faces.new((rim[k], rim[k2], bot)))
        if notch:
            faces.append(self.bm.faces.new((rim[0], top, rim[-1])))
            faces.append(self.bm.faces.new((rim[-1], bot, rim[0])))
        self.shade(faces, shade, slot, smooth=True)
        return faces

    def build(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        # Godot (x, y, z) -> Blender (x, -z, y); the glTF exporter's +Y up turns it back.
        bmesh.ops.transform(self.bm, matrix=Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))),
                            verts=self.bm.verts)
        self.bm.verts.index_update()
        balls = {v.index: v.co - Vector((c.x, -c.z, c.y)) for v, c in self.round.items()}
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
        if balls:
            me.normals_split_custom_set([tuple(balls[l.vertex_index].normalized()) if l.vertex_index in balls
                                         else tuple(me.corner_normals[l.index].vector) for l in me.loops])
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


# Saltmere's own trees (step 634, PLAN-environments EN4): bent one way by the sea wind (+x), crowns of leaves over a dark core.
# Only bark and core (`leaf`) cast shadows; the leaves themselves (`leaves`) are drawn once.

def _clump(p, c, radii, seed, leaves, size):
    """A ball of leaves: a dark 20-face core and pointed leaves lying over it like shingles, lighter towards the top."""
    rng = random.Random(seed)
    c = Vector(c)
    res = bmesh.ops.create_icosphere(p.bm, subdivisions=1, radius=1.0)
    for v in res["verts"]:
        n = v.co.normalized()
        k = 0.68 + 0.14 * noise.noise(n * 1.9 + Vector((seed, 0, 0)))
        v.co = c + Vector((n.x * radii[0] * k, n.y * radii[1] * k, n.z * radii[2] * k))
        p.round[v] = c
    faces = {f for v in res["verts"] for f in v.link_faces}
    p.shade(faces, lambda q: 0.5 + 0.2 * max(0.0, min(1.0, (q.y - c.y) / radii[1] * 0.5 + 0.5)), "leaf", smooth=True)
    for i in range(leaves):
        # Even over the ball (golden angle), none at the very bottom, where nobody looks.
        y = 1.0 - 1.6 * (i + 0.5) / leaves
        a = i * 2.39996 + rng.uniform(-0.3, 0.3)
        flat = math.sqrt(max(0.0, 1.0 - y * y))
        n = Vector((math.cos(a) * flat, y, math.sin(a) * flat))
        at = c + Vector((n.x * radii[0], n.y * radii[1], n.z * radii[2])) * rng.uniform(0.86, 1.02)
        down = Vector((0.55, -0.8, rng.uniform(-0.5, 0.5)))      # leaves trail downwind
        run = (down - n * down.dot(n))
        run = (run if run.length > 0.05 else Vector((1, 0, 0))).normalized()
        side = n.cross(run)
        s = size * rng.uniform(0.75, 1.25)
        vs = [p.bm.verts.new(at - run * s * 0.45 + side * s * 0.36), p.bm.verts.new(at - run * s * 0.45 - side * s * 0.36),
              p.bm.verts.new(at + run * s * 0.75 + n * s * 0.28)]
        tilt = c + Vector((rng.uniform(-1, 1), rng.uniform(-0.6, 0.6), rng.uniform(-1, 1))) * 0.45 * radii[0]     # each catches the light its own way
        for v in vs:
            p.round[v] = tilt
        g = 0.48 + 0.3 * (y * 0.5 + 0.5) + rng.uniform(-0.16, 0.2)
        p.shade([p.bm.faces.new(vs)], lambda q, g=g: min(1.0, g), "leaves", smooth=True)


def wind_tree(p, seed, height, lean, clumps, leaves, size):
    """`clumps`: (how far up the trunk its branch leaves it, reach x, rise, reach z, radii)."""
    rng = random.Random(seed)
    pts = []
    for i in range(6):
        t = i / 5.0
        pts.append(Vector((lean * t ** 2.1 + (0.03 * math.sin(t * 7.0 + seed) if i else 0.0), height * t, 0.09 * math.sin(t * 5.0 + seed) if i else 0.0)))
    pts[0].y = -0.08
    p.tube(pts, [0.28, 0.19, 0.17, 0.14, 0.11, 0.07], 6, shade=lambda q: 0.6 + 0.4 * min(1.0, max(0.0, q.y / height)))
    for j, (t, dx, dy, dz, radii) in enumerate(clumps):
        i = min(4, int(t * 5))
        start = pts[i].lerp(pts[i + 1], t * 5 - i)
        end = start + Vector((dx, dy, dz))
        if Vector((dx, dy, dz)).length > 0.5:
            mid = start.lerp(end, 0.5) + Vector((0, -0.08 * dy, rng.uniform(-0.1, 0.1)))
            p.tube([start, mid, end], [0.09, 0.065, 0.035], 4, shade=lambda q: 0.75, cap_end=False)
        _clump(p, end, radii, seed * 7 + j, leaves, size)


def wind_tree_a(p):      # a broad thorn: a flat, combed crown
    wind_tree(p, 5, 2.3, 0.7, [(0.99, 0.1, 0.35, 0.0, (1.0, 0.6, 0.95)), (0.8, 0.95, 0.75, 0.55, (0.95, 0.5, 0.8)),
                               (0.75, 0.75, 0.6, -0.85, (0.9, 0.5, 0.75)), (0.6, -0.7, 0.85, 0.35, (0.75, 0.5, 0.7)),
                               (0.9, 1.6, 0.55, -0.1, (0.8, 0.4, 0.7))], 165, 0.31)


def wind_tree_b(p):      # taller, in tiers
    wind_tree(p, 8, 3.3, 0.85, [(0.99, 0.1, 0.4, 0.0, (0.75, 0.6, 0.7)), (0.78, 0.85, 0.35, 0.35, (0.85, 0.42, 0.75)),
                                (0.6, 0.75, 0.3, -0.65, (0.8, 0.4, 0.7)), (0.65, -0.6, 0.4, 0.3, (0.65, 0.42, 0.6)),
                                (0.45, 0.6, 0.3, 0.75, (0.7, 0.36, 0.6))], 160, 0.29)


def wind_tree_c(p):      # low and old, leaning hard
    wind_tree(p, 13, 1.8, 1.0, [(0.99, 0.25, 0.4, 0.0, (1.0, 0.55, 0.9)), (0.85, 1.15, 0.55, 0.5, (0.9, 0.45, 0.75)),
                                (0.8, 0.95, 0.4, -0.75, (0.85, 0.45, 0.7)), (0.55, -0.45, 0.8, -0.15, (0.75, 0.5, 0.75))], 200, 0.31)


# Gloamfen's trees (step 640): crooked, thin-crowned, with moss hanging off the pads.

def fen_tree(p, seed, height, lean, clumps, leaves, size, moss):
    wind_tree(p, seed, height, lean, clumps, leaves, size)
    rng = random.Random(seed * 3)
    ends = []
    for t, dx, dy, dz, radii in clumps:      # the same pads as wind_tree puts there
        x = lean * t ** 2.1
        ends.append((Vector((x + dx, height * t + dy, dz)), radii))
    for i in range(moss):
        c, r = ends[i % len(ends)]
        a = rng.uniform(0, math.tau)
        top = c + Vector((math.cos(a) * r[0] * 0.85, -r[1] * 0.1, math.sin(a) * r[2] * 0.85))
        p.strand(top, min(rng.uniform(0.6, 1.4), top.y - 0.9), rng.uniform(0.14, 0.26), seed * 50 + i, slot="leaves")


def fen_tree_a(p):
    fen_tree(p, 21, 2.9, 0.75, [(0.99, 0.2, 0.3, 0.1, (0.95, 0.34, 0.85)), (0.75, 0.95, 0.45, 0.6, (0.85, 0.3, 0.75)),
                                (0.7, -0.95, 0.5, -0.4, (0.8, 0.3, 0.75)), (0.85, 0.3, 0.35, -1.1, (0.75, 0.28, 0.7))], 130, 0.3, 22)


def fen_tree_b(p):
    fen_tree(p, 27, 3.7, -0.6, [(0.99, -0.1, 0.25, 0.0, (0.8, 0.32, 0.75)), (0.7, 0.85, 0.3, -0.45, (0.8, 0.28, 0.7)),
                                (0.55, -0.9, 0.35, 0.4, (0.75, 0.28, 0.65)), (0.8, -0.5, 0.2, 0.85, (0.65, 0.26, 0.6))], 125, 0.28, 22)


def fen_tree_c(p):
    fen_tree(p, 33, 2.2, 1.25, [(0.99, 0.35, 0.3, 0.0, (1.0, 0.34, 0.9)), (0.8, 0.5, 0.6, 0.95, (0.85, 0.3, 0.75)),
                                (0.6, -0.7, 0.75, -0.5, (0.8, 0.3, 0.7))], 170, 0.3, 20)


# The Skyreach's (step 656): upright, tiered, long pointed leaves of star-glass.

def star_leaf_a(p):
    wind_tree(p, 44, 4.3, 0.15, [(0.99, 0.0, 0.35, 0.0, (0.6, 0.75, 0.6)), (0.82, 0.55, 0.25, 0.4, (0.75, 0.4, 0.7)),
                                 (0.72, -0.65, 0.2, -0.3, (0.8, 0.4, 0.75)), (0.58, 0.35, 0.15, -0.8, (0.8, 0.36, 0.75)),
                                 (0.5, -0.5, 0.15, 0.75, (0.8, 0.36, 0.75))], 145, 0.36)


def star_leaf_b(p):
    wind_tree(p, 52, 3.0, -0.35, [(0.99, 0.0, 0.4, 0.0, (1.0, 0.6, 0.95)), (0.8, 0.95, 0.5, 0.45, (0.85, 0.45, 0.8)),
                                  (0.75, -1.0, 0.45, 0.3, (0.85, 0.45, 0.8)), (0.7, 0.1, 0.45, -1.05, (0.85, 0.45, 0.8))], 175, 0.36)


def starbloom(p):
    """Star flowers: a silver rosette and six five-pointed flowers (cap) on short stalks, facing up; about 0.3 m."""
    rng = random.Random(71)
    for i in range(14):
        a = i * 2.39996
        out = Vector((math.cos(a), 0, math.sin(a)))
        p.blade(out * 0.03, rng.uniform(0.08, 0.16) / 0.75, 0.07, out, rng.uniform(0.18, 0.3), segs=1, dark=0.5)
    for i in range(6):
        a, d = i * 2.4 + 0.4, 0.26 * math.sqrt((i + 0.4) / 6)
        c = Vector((math.cos(a) * d, rng.uniform(0.2, 0.3), math.sin(a) * d))
        p.blade(Vector((c.x * 0.5, 0, c.z * 0.5)), c.y / 0.75, 0.02, Vector((math.cos(a), 0, math.sin(a))), d * 0.5, segs=1, dark=0.5)
        r, turn = rng.uniform(0.07, 0.1), rng.uniform(0, math.tau)
        for k in range(5):
            b = turn + math.tau * k / 5
            tip = c + Vector((math.cos(b) * r, 0.02, math.sin(b) * r))
            s = Vector((-math.sin(b), 0, math.cos(b))) * r * 0.3
            vs = [p.bm.verts.new(c - s), p.bm.verts.new(c + s), p.bm.verts.new(tip)]
            p.shade([p.bm.faces.new(vs)], lambda q, c=c, r=r: 0.7 + 0.3 * min(1.0, (q - c).length / r), "cap", smooth=False)


def ivy(p):
    """A creeping mat of ivy, flat on the ground: small leaves along five runners; about 1.3 m across, 0.1 m high (step 643)."""
    rng = random.Random(61)
    for k in range(5):
        a = math.tau * k / 5 + rng.uniform(-0.3, 0.3)
        at, n = Vector((0, 0, 0)), rng.randint(10, 12)
        for i in range(n):
            a += rng.uniform(-0.35, 0.35)
            d = Vector((math.cos(a), 0, math.sin(a)))
            at = at + d * 0.06
            s = 0.11 * (1.0 - 0.45 * i / n) * rng.uniform(0.8, 1.25)
            out = Vector((-d.z, 0, d.x)) * (1 if i % 2 else -1)
            run = (out + d * rng.uniform(-0.2, 0.7)).normalized()
            side = Vector((-run.z, 0, run.x))
            y = rng.uniform(0.02, 0.09)
            root = at + Vector((0, y, 0))
            vs = [p.bm.verts.new(root + run * s * 0.2 + side * s * 0.75), p.bm.verts.new(root + run * s * 0.2 - side * s * 0.75),
                  p.bm.verts.new(root + run * s * 1.7 + Vector((0, rng.uniform(-0.015, 0.03), 0)))]
            g = rng.uniform(0.6, 1.0)
            p.shade([p.bm.faces.new(vs)], lambda q, g=g: g, "grass", smooth=False)


def moss(p):
    """A low cushion of moss: three overlapping humps with a few spore stalks (cap)."""
    rng = random.Random(47)
    for x, z, r, h in ((0.0, 0.0, 0.3, 0.24), (0.27, 0.14, 0.2, 0.17), (-0.18, 0.23, 0.18, 0.15)):
        p.dome((x, -0.01, z), r, h, 7, "grass", shade=lambda q, h=h: 0.3 + 0.7 * min(1.0, max(0.0, q.y / h)), under=0.0)
    for i in range(9):
        a, d = i * 2.4, 0.26 * math.sqrt((i + 0.5) / 9)
        p.blade(Vector((math.cos(a) * d, 0.09, math.sin(a) * d)), rng.uniform(0.14, 0.2) / 0.75, 0.035,
                Vector((math.cos(a), 0, math.sin(a))), 0.05, segs=1, slot="cap", dark=0.6)


def sedge(p):
    """A sedge tussock: arching blades from a tight crown, straw tips (cap); about 0.55 m."""
    rng = random.Random(53)
    for i in range(30):
        a = i * 2.39996
        out = Vector((math.cos(a), 0, math.sin(a)))
        r = 0.12 * math.sqrt((i + 0.5) / 30)
        if i % 4 == 3:
            p.blade(out * r, rng.uniform(0.5, 0.66) / 0.75, 0.05, out, rng.uniform(0.1, 0.22), segs=1, slot="cap", dark=0.6)
        else:
            p.blade(out * r, rng.uniform(0.32, 0.52), 0.06, out, rng.uniform(0.25, 0.45), segs=1 if i % 2 else 2, dark=0.36)


# --- Tall plants (step 634) ------------------------------------------------------------------------

def fern(p):
    """Eleven arching fronds from one root, each a folded strip; about 1 m across, 0.45 m tall."""
    rng = random.Random(17)
    for i in range(11):
        a = math.tau * i / 11 + rng.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-d.z, 0, d.x))
        ln, h = rng.uniform(0.42, 0.7), rng.uniform(0.3, 0.46)
        rows = []
        for t, w in ((0.0, 0.03), (0.35, 0.085), (0.75, 0.055), (1.0, 0.0)):
            m = d * ln * t + Vector((0, h * math.sin(t * 2.2), 0))
            rows.append([p.bm.verts.new(m - side * w), p.bm.verts.new(m + side * w)] if w else [p.bm.verts.new(m)])
        fs = [p.bm.faces.new((rows[k][0], rows[k][1], rows[k + 1][1], rows[k + 1][0])) for k in (0, 1)]
        fs.append(p.bm.faces.new((rows[2][0], rows[2][1], rows[3][0])))
        g = rng.uniform(-0.08, 0.08)
        p.shade(fs, lambda q, g=g: 0.32 + g + 0.55 * min(1.0, math.hypot(q.x, q.z) / 0.55), "grass", smooth=False)


def drygrass(p):
    """Tall dry grass: thin blades leaning downwind (+x) with pale seed heads (cap), about 0.9 m."""
    rng = random.Random(29)
    for i in range(26):
        a, d = i * 2.4, 0.3 * math.sqrt((i + 0.5) / 26)
        root = Vector((math.cos(a) * d, 0, math.sin(a) * d))
        h = rng.uniform(0.6, 0.95)
        lean = Vector((1.0, 0, rng.uniform(-0.7, 0.7))).normalized()
        out = rng.uniform(0.12, 0.34)
        p.blade(root, h / 0.75, rng.uniform(0.04, 0.06), lean, out, segs=1, dark=0.45)
        if i % 2 == 0:
            p.blade(root + lean * out * 0.62 + Vector((0, h * 0.76, 0)), h * 0.32 / 0.75, 0.055, lean, 0.09, segs=1, slot="cap", dark=0.8)


def reed(p):
    """A reed clump: tall blades and three bulrush heads (bark), about 1.3 m."""
    rng = random.Random(41)
    for i in range(24):
        a, d = i * 2.4, 0.34 * math.sqrt((i + 0.5) / 24)
        lean = Vector((math.cos(a) + 0.6, 0, math.sin(a))).normalized()
        p.blade(Vector((math.cos(a) * d, 0, math.sin(a) * d)), rng.uniform(0.75, 1.25) / 0.75, rng.uniform(0.05, 0.08), lean,
                rng.uniform(0.08, 0.3), segs=1, dark=0.38)
    for i in range(3):
        a = i * 2.1 + 0.4
        top = Vector((math.cos(a) * 0.15 + 0.12, rng.uniform(1.15, 1.35), math.sin(a) * 0.15))
        p.blade(Vector((math.cos(a) * 0.12, 0, math.sin(a) * 0.12)), top.y / 0.75, 0.03, Vector((1, 0, 0)), 0.1, segs=1, dark=0.5)
        p.tube([top - Vector((0, 0.24, 0)), top], [0.045, 0.04], 4, slot="bark", shade=lambda q: 0.9, cap_end=True)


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


# --- Saltmere's moor (step 628, docs/PLAN-environments.md EN1) ----------------------------------

def _sward(p, seed, blades, r, tall):
    """A low patch of grass: many short one-triangle blades spread over a disc, thinner at its rim."""
    rng = random.Random(seed)
    for i in range(blades):
        a, d = math.tau * (i * 0.618 + rng.uniform(-0.1, 0.1)), r * ((i + 0.5) / blades) ** 0.6
        lean = rng.uniform(0, math.tau)
        p.blade(Vector((math.cos(a) * d, 0, math.sin(a) * d)), tall * (1.0 - 0.4 * d / r) * rng.uniform(0.6, 1.0) / 0.75,
                rng.uniform(0.032, 0.055), Vector((math.cos(lean), 0, math.sin(lean))), rng.uniform(0.04, 0.12), segs=1, dark=0.86)


def sward_a(p):
    _sward(p, 31, 42, 0.5, 0.27)


def sward_b(p):
    _sward(p, 37, 34, 0.4, 0.23)


def _bush(p, seed, stems, spikes, r, tall, wide):
    """A cushion of stiff one-triangle sprigs (grass slot) with small upright flower spikes (cap slot) through its top."""
    rng = random.Random(seed)
    for i in range(stems + spikes):
        flower = i >= stems
        k = (i - stems + 0.5) / spikes if flower else (i + 0.5) / stems
        a, d = math.tau * i * 0.618, r * math.sqrt(k)
        out = Vector((math.cos(a), 0, math.sin(a)))
        dome = tall * (1.0 - 0.5 * (d / r) ** 2)
        if flower:
            p.blade(out * d * 1.05 + Vector((0, dome * 0.55, 0)), dome * rng.uniform(0.3, 0.45) / 0.75, wide * 0.6, out, d * 0.12 + 0.01,
                    segs=1, slot="cap", dark=0.6)
        else:
            p.blade(out * d * 0.75, dome * rng.uniform(0.75, 0.95) / 0.75, wide, out, d * 0.35 + 0.02, segs=1, dark=0.35)


def heather(p):
    _bush(p, 41, 26, 30, 0.32, 0.29, 0.1)


def gorse(p):
    _bush(p, 43, 32, 24, 0.45, 0.6, 0.15)


# --- Gloamfen (step 142, docs/PLAN-region2.md "Gloamfen look") ----------------------------------

def swamp_tree(p, seed, height, lean, limbs, moss, crown=0):
    """A dead, cypress-like swamp tree: a buttressed foot (root flare sunk into the mud), a trunk
    that leans and narrows fast, a few bare crooked limbs, hanging moss strands off the limbs
    (leaf slot: tinted olive/khaki by the theme), shelf fungus on the trunk and, with `crown`, a
    thin ragged crown. The trunk is 0.28 m radius at 0.4 m up (FieldArea's collider)."""
    rng = random.Random(seed)
    pts, dirx = _trunk_path(rng, height, lean)
    pts[0].y = -0.15
    radii = [0.62, 0.3, 0.2, 0.15, 0.1, 0.05]
    p.tube(pts, radii, 7, shade=lambda q: 0.55 + 0.45 * min(1.0, max(0.0, q.y / height)))
    # Buttress roots: short tubes flaring out and down into the mud.
    for k in range(4):
        a = dirx + math.tau * k / 4 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), 0, math.sin(a)))
        p.tube([Vector((0, 0.7, 0)) + d * 0.1, d * 0.6 + Vector((0, 0.15, 0)), d * 1.0 + Vector((0, -0.12, 0))],
               [0.14, 0.1, 0.04], 4, shade=lambda q: 0.5)
    anchors = []
    for b in range(limbs):
        t = 0.5 + 0.45 * (b + 0.5) / limbs
        i = min(4, int(t * 5))
        start = pts[i].lerp(pts[i + 1], t * 5 - i)
        a = dirx + math.tau * b / limbs + rng.uniform(-0.5, 0.5)
        reach = rng.uniform(1.0, 1.8)
        d = Vector((math.cos(a), 0, math.sin(a)))
        mid = start + d * reach * 0.5 + Vector((0, rng.uniform(0.1, 0.5), 0))
        end = start + d * reach + Vector((0, rng.uniform(-0.3, 0.4), 0))
        p.tube([start, mid, end], [0.08, 0.05, 0.02], 4, shade=lambda q: 0.7, cap_end=False)
        anchors += [mid, end]
    for j in range(moss):
        a = anchors[j % len(anchors)]
        b = anchors[(j * 3 + 1) % len(anchors)]
        top = a.lerp(b, rng.uniform(0.0, 0.3)) if j % 2 else a
        p.strand(top, rng.uniform(0.7, 1.7), rng.uniform(0.18, 0.3), seed * 13 + j)
    # Shelf fungus: flat half-domes on the trunk's sunny side.
    for j in range(3):
        y = height * (0.18 + 0.12 * j)
        a = dirx + math.pi + rng.uniform(-0.8, 0.8)
        d = Vector((math.cos(a), 0, math.sin(a)))
        r = 0.32 if y < 0.6 else 0.25
        p.dome(pts[0].lerp(pts[-1], y / height) + d * r * 0.9 + Vector((0, y - pts[0].lerp(pts[-1], y / height).y, 0)),
               0.22 - 0.03 * j, 0.05, 6, "leaf", shade=lambda q: 0.9)
    for j in range(crown):
        c = pts[-1] + Vector((rng.uniform(-0.6, 0.6), 0.2 + 0.3 * j, rng.uniform(-0.6, 0.6)))
        p.lobe(c, (0.9, 0.45, 0.9), seed * 5 + j, lump=0.45, base=0.35)


def swamp_tree_a(p):
    swamp_tree(p, 41, 4.2, 0.4, 4, 9)


def swamp_tree_b(p):
    swamp_tree(p, 53, 5.0, 0.7, 3, 7, crown=2)


def glowcap(p):
    """A cluster of glowcaps: pale stems (grass slot) under round caps (cap slot: sickly yellow-green
    light below the glow threshold), one big, two middling, two buttons; about 0.6 m across."""
    rng = random.Random(7)
    for i, (h, r) in enumerate(((0.42, 0.17), (0.3, 0.12), (0.26, 0.11), (0.14, 0.07), (0.12, 0.06))):
        a = i * 2.4
        base = Vector((math.cos(a), 0, math.sin(a))) * (0.0 if i == 0 else rng.uniform(0.16, 0.3))
        tip = base + Vector((rng.uniform(-0.04, 0.04), h, rng.uniform(-0.04, 0.04)))
        p.tube([base + Vector((0, -0.02, 0)), tip], [r * 0.32, r * 0.22], 5, slot="grass",
               shade=lambda q: 0.7, cap_end=False)
        p.dome(tip - Vector((0, r * 0.15, 0)), r, r * 0.75, 8, "cap",
               shade=lambda q, ty=tip.y: 0.6 + 0.4 * min(1.0, max(0.0, (q.y - ty) / (r * 0.6) + 0.5)), under=0.3)


def lily_pad(p):
    """Floating lily pads: three notched discs at the water line, one bud."""
    rng = random.Random(3)
    for i, (x, z, r) in enumerate(((0.0, 0.0, 0.42), (0.62, 0.3, 0.3), (-0.4, 0.55, 0.24))):
        p.dome((x, 0.0, z), r, 0.025, 10, "pad", shade=lambda q: 0.75 + 0.25 * rng.random(), notch=0.45, under=0.4)
    p.dome((0.25, 0.0, -0.4), 0.08, 0.12, 5, "cap", shade=lambda q: 0.8, under=0.1)


def cattail(p):
    """Cattails: reed blades (grass slot, dark at the root) round three stalks with brown heads (bark)."""
    rng = random.Random(19)
    tuft(p, 23, 6, 1.1, 0.3)
    for i in range(3):
        a = i * 2.1 + rng.uniform(-0.3, 0.3)
        base = Vector((math.cos(a), 0, math.sin(a))) * 0.12
        h = rng.uniform(1.2, 1.55)
        top = base + Vector((rng.uniform(-0.08, 0.08), h, rng.uniform(-0.08, 0.08)))
        p.tube([base, top], [0.015, 0.012], 3, slot="grass", shade=lambda q: 0.6, cap_end=False)
        p.tube([top - Vector((0, 0.28, 0)), top - Vector((0, 0.02, 0))], [0.045, 0.04], 5, slot="bark",
               shade=lambda q: 1.0)


BUILDERS = {f.__name__: f for f in (tree_a, tree_b, tree_c, tuft_a, tuft_b, tuft_c, swamp_tree_a, swamp_tree_b,
                                    glowcap, lily_pad, cattail, sward_a, sward_b, heather, gorse,
                                    wind_tree_a, wind_tree_b, wind_tree_c, fen_tree_a, fen_tree_b, fen_tree_c, star_leaf_a, star_leaf_b, starbloom, ivy, moss, sedge, fern, drygrass, reed)}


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
    # Only the painted colours, as COLOR_0 (step 640): the exporter's default put plain white there and ours in COLOR_1, which the
    # game never reads. Pieces built before step 640 and not rebuilt since still show no shading: rebuilding one darkens it.
    me = ob.data
    if me.color_attributes:
        me.color_attributes.active_color_index = 0
        me.color_attributes.render_color_index = 0
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, pid + ".glb"), export_format="GLB",
                              export_yup=True, export_apply=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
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
