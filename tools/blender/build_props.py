"""Builds the Frontier Camp's prop kit in Blender: art/props/<id>.glb for the game and
art/props/src/<id>.blend to open and edit by hand (GDD 21 §2 C1, art README §6 Camp).

    python build_props.py [id ...]          # with Blender's Python module (pip install bpy)

Hard-surface pieces, modelled in Godot coordinates (x right, y up, +z toward the front, the
side a stall serves from) with bevelled boxes, cylinders and swept rings, so they catch the low
sun on their chamfers. Material slots are names only; the game swaps each for its own material by
name (`PropKit`), so the alloy keeps the world-space panel shader and the stall's colour comes
from data:
    alloy  light plating (tech_panel)     alloy_dark  darker plating (tech_panel)
    trim   dark caps, posts and bolts     glow        aether blue light (blue: friendly)
    accent the stall's own colour, lit    cloth       the awning, the stall's colour, dulled
    crystal clear aether crystal          dark        recesses, vents and screens
Every prop has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "props")
SRC = os.path.join(OUT, "src")

SLOTS = ["alloy", "alloy_dark", "trim", "glow", "accent", "cloth", "crystal", "dark", "meteor"]
# Preview colours only (the game replaces every material by its slot name).
COLORS = {
    "alloy": (0.56, 0.6, 0.66, 1), "alloy_dark": (0.36, 0.4, 0.46, 1), "trim": (0.2, 0.22, 0.26, 1),
    "glow": (0.3, 0.75, 1.0, 1), "accent": (0.9, 0.6, 0.3, 1), "cloth": (0.5, 0.4, 0.3, 1),
    "crystal": (0.55, 0.85, 1.0, 1), "dark": (0.06, 0.07, 0.09, 1),
    "meteor": (0.17, 0.14, 0.13, 1),
}
# Triangle budgets (art README §6, docs/perf): stalls are landmarks, the portal the centrepiece;
# small pieces are drawn many times through MultiMesh, so they stay tiny.
BUDGET = {
    "deck_plate": 200, "deck_kerb": 120, "deck_vent": 200,
    "crate_small": 500, "crate_long": 500, "canister": 500,
    "conduit": 300, "conduit_box": 300, "holo_frame": 400,
    "stall_disk_shop": 3500, "stall_chip_shop": 3500, "stall_armory": 3500,
    "stall_arms_dealer": 3500, "stall_forge": 3500, "stall_evolution": 3500,
    "stall_modes": 3500, "stall_shardkeeper": 4000,
    "chest_body": 1000, "chest_lid": 800,
    "portal_ring": 7000,
}

# Godot (x, y, z) -> Blender (x, -z, y); the glTF exporter's +Y up turns it back.
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


class Prop:
    """One prop: a bmesh in Godot space; every primitive gets a material slot."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()

    def _new_faces(self, before):
        return [f for f in self.bm.faces if f.index == -1 or f not in before]

    def _finish(self, verts, slot, bevel=0.0, smooth=False):
        faces = set()
        for v in verts:
            faces.update(v.link_faces)
        if bevel > 0.0:
            edges = set()
            for f in faces:
                edges.update(f.edges)
            res = bmesh.ops.bevel(self.bm, geom=list(edges) + list(verts), offset=bevel, segments=1,
                                  affect="EDGES", profile=0.5, clamp_overlap=True)
            faces.update(res["faces"])
            for f in list(faces):
                if not f.is_valid:
                    faces.discard(f)
            # Bevel faces adjoin the originals: collect everything connected.
            stack = list(faces)
            seen = set(faces)
            while stack:
                f = stack.pop()
                for e in f.edges:
                    for g in e.link_faces:
                        if g not in seen:
                            seen.add(g)
                            stack.append(g)
            faces = seen
        idx = SLOTS.index(slot)
        for f in faces:
            f.material_index = idx
            f.smooth = smooth
        return faces

    def box(self, c, size, slot="alloy", bevel=0.02, rot=(0, 0, 0)):
        """A box centred on c with full size, edges chamfered by `bevel` metres."""
        m = Matrix.Translation(Vector(c)) @ _euler(rot) @ Matrix.Diagonal((*size, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        return self._finish(res["verts"], slot, min(bevel, min(size) * 0.45))

    def cyl(self, a, b, r, slot="alloy", segs=12, r2=None, caps=True, bevel=0.0):
        """A cylinder (or cone with r2) from point a to point b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        m = Matrix.Translation((a + b) * 0.5) @ _align_z(d)
        res = bmesh.ops.create_cone(self.bm, cap_ends=caps, cap_tris=False, segments=segs,
                                    radius1=r, radius2=r if r2 is None else r2, depth=d.length, matrix=m)
        faces = self._finish(res["verts"], slot, bevel, smooth=True)
        # Caps stay flat: their edges are sharp by angle anyway.
        return faces

    def ring(self, c, radius, width, depth, slot="alloy", segs=24, a0=0.0, a1=360.0, axis="z", bevel=0.0):
        """A swept rectangular ring (or arc from a0 to a1 degrees) round c: `width` across the
        ring, `depth` along its axis. axis "z" stands it upright facing +z; "y" lays it flat."""
        arc = a1 - a0
        closed = abs(arc - 360.0) < 1e-6
        n = segs if closed else max(2, int(round(segs * arc / 360.0)))
        steps = n if closed else n + 1
        prof = [(-width / 2, -depth / 2), (width / 2, -depth / 2), (width / 2, depth / 2), (-width / 2, depth / 2)]
        rings = []
        for i in range(steps):
            t = math.radians(a0 + arc * i / n)
            dirv = Vector((math.cos(t), math.sin(t), 0.0))
            row = []
            for (w, h) in prof:
                p = dirv * (radius + w) + Vector((0, 0, h))
                if axis == "y":
                    p = Vector((p.x, p.z, -p.y))
                row.append(self.bm.verts.new(Vector(c) + p))
            rings.append(row)
        made = []
        for i in range(steps if closed else steps - 1):
            r0, r1 = rings[i], rings[(i + 1) % steps]
            for k in range(4):
                made.append(self.bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k])))
        if not closed:
            made.append(self.bm.faces.new(list(reversed(rings[0]))))
            made.append(self.bm.faces.new(rings[-1]))
        verts = [v for row in rings for v in row]
        return self._finish(verts, slot, bevel)

    def wedge(self, c, size, slot="alloy", slope="z"):
        """A ramp: full height at -z, zero at +z (rotate it with box-style placement)."""
        x, y, z = (s / 2 for s in size)
        pts = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, -z), (x, y, -z)]
        vs = [self.bm.verts.new(Vector(c) + Vector(p)) for p in pts]
        for f in ((0, 1, 2, 3), (0, 4, 5, 1), (1, 5, 2), (0, 3, 4), (3, 2, 5, 4)):
            self.bm.faces.new([vs[i] for i in f])
        return self._finish(vs, slot)

    def build(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-5)
        bmesh.ops.transform(self.bm, matrix=TO_BLENDER, verts=self.bm.verts)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for s in SLOTS:
            me.materials.append(material(s))
        me.set_sharp_from_angle(angle=math.radians(40))
        # Drop unused slots, so each prop draws only the surfaces it has.
        used = sorted({p.material_index for p in me.polygons})
        remap = {o: n for n, o in enumerate(used)}
        idx = [remap[p.material_index] for p in me.polygons]
        me.materials.clear()
        for o in used:
            me.materials.append(material(SLOTS[o]))
        me.polygons.foreach_set("material_index", idx)
        me.update()
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


_mats = {}


def material(slot):
    if slot in _mats and _mats[slot].name in bpy.data.materials:
        return _mats[slot]
    m = bpy.data.materials.new(slot)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = COLORS[slot]
        bsdf.inputs["Roughness"].default_value = 0.45
        if slot in ("glow", "accent", "crystal"):
            bsdf.inputs["Emission Color"].default_value = COLORS[slot]
            bsdf.inputs["Emission Strength"].default_value = 2.0
    _mats[slot] = m
    return m


def _euler(rot):
    rx, ry, rz = (math.radians(a) for a in rot)
    return (Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z"))


def _align_z(d):
    """A rotation taking +z (the cone's axis) onto direction d."""
    d = d.normalized()
    z = Vector((0, 0, 1))
    if (d - z).length < 1e-6:
        return Matrix.Identity(4)
    if (d + z).length < 1e-6:
        return Matrix.Rotation(math.pi, 4, "X")
    axis = z.cross(d).normalized()
    return Matrix.Rotation(z.angle(d), 4, axis)


# --- Deck pieces -----------------------------------------------------------------------------

def deck_plate(p):
    """A 2 x 2 m raised alloy plate (daises, stall floors, landing pads): chamfered slab, a lit
    inset seam and four bolts."""
    p.box((0, 0.06, 0), (2.0, 0.12, 2.0), "alloy", 0.03)
    p.box((0, 0.121, 0), (1.5, 0.004, 0.04), "glow", 0.0)
    for x in (-0.82, 0.82):
        for z in (-0.82, 0.82):
            p.box((x, 0.125, z), (0.09, 0.02, 0.09), "trim", 0.0)


def deck_kerb(p):
    """A 2 m kerb for walkway edges: a dark chamfered lip with a conduit light along its top."""
    p.box((0, 0.07, 0), (2.0, 0.14, 0.22), "trim", 0.03)
    p.box((0, 0.142, 0), (1.9, 0.008, 0.05), "glow", 0.0)


def deck_vent(p):
    """A 1 x 1 m floor grate: frame and five slats over a dark well."""
    p.box((0, 0.02, 0), (1.0, 0.04, 1.0), "trim", 0.015)
    p.box((0, 0.041, 0), (0.86, 0.002, 0.86), "dark", 0.0)
    for i in range(5):
        p.box((-0.34 + 0.17 * i, 0.05, 0), (0.06, 0.02, 0.84), "alloy_dark", 0.0)


# --- Cargo and services ----------------------------------------------------------------------

def _crate(p, w, h, d):
    p.box((0, h / 2, 0), (w, h, d), "alloy_dark", 0.04)
    # Corner posts and bands in trim, a panel inset on each long side, a status light.
    for x in (-w / 2, w / 2):
        for z in (-d / 2, d / 2):
            p.box((x, h / 2, z), (0.09, h + 0.02, 0.09), "trim", 0.015)
    p.box((0, h - 0.1, 0), (w + 0.03, 0.08, d + 0.03), "trim", 0.01)
    p.box((0, 0.1, 0), (w + 0.03, 0.08, d + 0.03), "trim", 0.01)
    for z in (-d / 2, d / 2):
        p.box((0, h / 2, z), (w * 0.6, h * 0.45, 0.03), "alloy", 0.01)
    p.box((w * 0.3, h * 0.72, d / 2 + 0.02), (0.14, 0.07, 0.02), "glow", 0.0)


def crate_small(p):
    _crate(p, 1.0, 0.9, 1.0)


def crate_long(p):
    _crate(p, 1.6, 0.8, 0.9)


def canister(p):
    """An upright aether canister: banded drum with a lit window and a capped top."""
    p.cyl((0, 0, 0), (0, 1.1, 0), 0.38, "alloy_dark", 14)
    for y in (0.12, 0.98):
        p.cyl((0, y - 0.05, 0), (0, y + 0.05, 0), 0.41, "trim", 14)
    p.box((0, 0.55, 0.36), (0.18, 0.5, 0.06), "glow", 0.01)
    p.cyl((0, 1.1, 0), (0, 1.2, 0), 0.22, "trim", 10)


def conduit(p):
    """A 2 m pipe run along x on two floor brackets, with a lit band (laid by walls and into the
    portal)."""
    p.cyl((-1.0, 0.22, 0), (1.0, 0.22, 0), 0.11, "alloy", 10)
    for x in (-0.7, 0.7):
        p.box((x, 0.12, 0), (0.12, 0.24, 0.3), "trim", 0.02)
        p.cyl((x - 0.07, 0.22, 0), (x + 0.07, 0.22, 0), 0.135, "trim", 10)
    p.cyl((-0.08, 0.22, 0), (0.08, 0.22, 0), 0.125, "glow", 10)


def conduit_box(p):
    """A junction box where conduits meet: a cabinet with a lit gauge."""
    p.box((0, 0.5, 0), (0.7, 1.0, 0.45), "alloy_dark", 0.04)
    p.box((0, 1.02, 0), (0.78, 0.06, 0.52), "trim", 0.02)
    p.box((0, 0.6, 0.23), (0.4, 0.3, 0.02), "dark", 0.0)
    p.box((0, 0.6, 0.245), (0.3, 0.05, 0.01), "glow", 0.0)
    p.cyl((-0.25, 0.22, 0), (-0.25, 0.22, 0.45), 0.08, "alloy", 8)
    p.cyl((0.25, 0.22, 0), (0.25, 0.22, 0.45), 0.08, "alloy", 8)


def holo_frame(p):
    """The frame a holo sign is projected in: a base, two slim posts, a cap and an emitter bar
    (the sign itself is a quad the game adds between the posts). 2 m wide; scaled in x."""
    p.box((0, 0.04, 0), (2.1, 0.08, 0.3), "trim", 0.02)
    for x in (-1.0, 1.0):
        p.box((x, 0.75, 0), (0.08, 1.5, 0.1), "alloy_dark", 0.015)
    p.box((0, 1.53, 0), (2.1, 0.07, 0.14), "trim", 0.02)
    p.box((0, 0.13, 0), (1.9, 0.04, 0.1), "glow", 0.0)
    p.box((0, 1.48, 0), (1.9, 0.03, 0.08), "glow", 0.0)



# --- The starfall chest ------------------------------------------------------------------------
# A treasure chest of fallen-star tech: a scorched meteoric-iron shell (slot "meteor") on four
# flared feet, lit through its seams in the accent (star gold, RewardFx.GOLD), crystal shards
# grown out of the corners and a crystal core as the lock. Body 1.2 x 0.7 x 0.8 with the front at
# -z; the lid is its own piece, hinge at its origin (the back edge), reaching 0.8 m towards -z.

def chest_body(p):
    # Lower hull: a heavy meteoric block, with a lighter plated belt and four flared feet.
    p.box((0, 0.3, 0), (1.14, 0.46, 0.76), "meteor", 0.05)
    p.box((0, 0.5, 0), (1.2, 0.2, 0.8), "trim", 0.04)
    for x in (-0.54, 0.54):
        for z in (-0.34, 0.34):
            p.box((x, 0.09, z), (0.2, 0.18, 0.2), "trim", 0.03, rot=(0, 0, 0))
    # The mouth: a raised rim round a glowing hollow (the light you see once the lid is up).
    for z, d in ((-0.35, 0.1), (0.35, 0.1)):
        p.box((0, 0.68, z), (1.2, 0.08, d), "trim", 0.02)
    for x in (-0.55, 0.55):
        p.box((x, 0.68, 0), (0.1, 0.08, 0.6), "trim", 0.02)
    p.box((0, 0.62, 0), (1.0, 0.04, 0.6), "accent", 0.0)
    # Star-gold seams: along the belt, down the front corners, and two slits flanking the lock.
    p.box((0, 0.6, -0.405), (1.22, 0.03, 0.02), "accent", 0.0)
    p.box((0, 0.6, 0.405), (1.22, 0.03, 0.02), "accent", 0.0)
    for x in (-0.6, 0.6):
        p.box((x, 0.4, -0.405), (0.03, 0.4, 0.02), "accent", 0.0)
    for x in (-0.3, 0.3):
        p.box((x, 0.3, -0.385), (0.05, 0.26, 0.02), "accent", 0.0)
        p.box((x * 1.9, 0.3, -0.385), (0.05, 0.16, 0.02), "accent", 0.0)
    # The lock: a crystal core in a dark socket, with a gold collar.
    p.ring((0, 0.5, -0.41), 0.1, 0.05, 0.04, "trim", 12)
    p.ring((0, 0.5, -0.43), 0.06, 0.03, 0.02, "accent", 12)
    p.cyl((0, 0.5, -0.42), (0, 0.5, -0.5), 0.07, "crystal", 6, r2=0.025)
    # Crystal shards grown out of the back corners and the front feet (star metal, aimed outwards).
    p.cyl((-0.52, 0.55, 0.3), (-0.78, 1.15, 0.45), 0.11, "crystal", 5, r2=0.0)
    p.cyl((0.52, 0.55, 0.3), (0.74, 1.02, 0.48), 0.09, "crystal", 5, r2=0.0)
    p.cyl((-0.58, 0.2, -0.3), (-0.86, 0.6, -0.46), 0.09, "crystal", 5, r2=0.0)
    p.cyl((0.58, 0.2, -0.3), (0.84, 0.52, -0.46), 0.08, "crystal", 5, r2=0.0)


def chest_lid(p):
    # A domed lid: a slab, a stepped crown, rounded end caps, all in meteoric iron.
    p.box((0, 0.07, -0.4), (1.26, 0.14, 0.84), "meteor", 0.05)
    p.box((0, 0.19, -0.4), (1.1, 0.1, 0.66), "alloy_dark", 0.04)
    p.box((0, 0.27, -0.4), (0.84, 0.08, 0.44), "trim", 0.03)
    for x in (-0.64, 0.64):
        p.box((x, 0.1, -0.4), (0.06, 0.2, 0.7), "trim", 0.02)
    # A gold seam round the lip, and a ridge line along the crown.
    p.box((0, 0.015, -0.82), (1.22, 0.03, 0.02), "accent", 0.0)
    for x in (-0.62, 0.62):
        p.box((x, 0.015, -0.4), (0.02, 0.03, 0.78), "accent", 0.0)
    p.box((0, 0.325, -0.4), (0.6, 0.02, 0.1), "accent", 0.0)
    # Hinge barrels at the back, so the lid has a visible axis to turn on.
    for x in (-0.42, 0.42):
        p.cyl((x - 0.1, 0.02, 0.0), (x + 0.1, 0.02, 0.0), 0.06, "trim", 8)
    # The crown crystal: a tall star shard with two small ones leaning off it.
    p.cyl((0, 0.3, -0.4), (0, 0.75, -0.4), 0.13, "crystal", 6, r2=0.0)
    p.cyl((-0.2, 0.3, -0.34), (-0.38, 0.56, -0.3), 0.07, "crystal", 5, r2=0.0)
    p.cyl((0.2, 0.3, -0.46), (0.36, 0.52, -0.52), 0.065, "crystal", 5, r2=0.0)


# --- Stall frames ----------------------------------------------------------------------------
# Every stall: a deck plate to stand on, a counter facing +z with a light strip in the stall's
# colour, back posts and an awning; then a silhouette of its own above and behind the counter,
# so you know each one by shape across the camp.

def _stall_base(p, w=2.6, awning=True, posts=True):
    p.box((0, 0.06, -0.2), (w + 0.8, 0.12, 2.4), "alloy_dark", 0.03)
    p.box((0, 0.121, -0.2), (w + 0.6, 0.004, 0.04), "glow", 0.0)
    # The counter: alloy body, dark kick plate, a capped top, the stall's light strip.
    p.box((0, 0.56, 0.35), (w, 0.88, 0.9), "alloy", 0.04)
    p.box((0, 0.2, 0.81), (w - 0.1, 0.16, 0.04), "trim", 0.01)
    p.box((0, 1.03, 0.35), (w + 0.14, 0.08, 1.02), "trim", 0.02)
    p.box((0, 0.82, 0.81), (w - 0.3, 0.05, 0.02), "accent", 0.0)
    if posts:
        for x in (-w / 2 - 0.1, w / 2 + 0.1):
            p.box((x, 1.5, -1.15), (0.16, 3.0, 0.16), "trim", 0.03)
        p.box((0, 3.0, -1.15), (w + 0.5, 0.16, 0.22), "trim", 0.03)
    if awning:
        # A sloped canopy over the counter on two arms, its edge lit in the stall's colour.
        for x in (-w / 2 - 0.1, w / 2 + 0.1):
            p.box((x, 2.9, -0.6), (0.1, 0.1, 1.2), "trim", 0.02, rot=(-12, 0, 0))
        p.box((0, 2.84, -0.4), (w + 0.5, 0.06, 1.45), "cloth", 0.02, rot=(-12, 0, 0))
        p.box((0, 2.69, 0.31), (w + 0.5, 0.05, 0.05), "accent", 0.0, rot=(-12, 0, 0))


def stall_disk_shop(p):
    """Disk Shop: two tall racks of stacked disks either side, a disk on a turntable."""
    _stall_base(p)
    for x in (-1.15, 1.15):
        p.box((x, 1.1, -0.7), (0.6, 2.0, 0.5), "alloy_dark", 0.03)
        for i in range(6):
            p.cyl((x, 0.35 + i * 0.3, -0.45), (x, 0.35 + i * 0.3, -0.38), 0.22, "accent", 14)
    p.cyl((0.6, 1.07, 0.35), (0.6, 1.12, 0.35), 0.22, "trim", 14)
    p.cyl((0.6, 1.12, 0.35), (0.6, 1.15, 0.35), 0.18, "accent", 14)
    # A big disk badge on the beam.
    p.cyl((0, 3.15, -1.0), (0, 3.15, -0.9), 0.45, "trim", 18)
    p.cyl((0, 3.15, -0.9), (0, 3.15, -0.86), 0.36, "accent", 18)


def stall_chip_shop(p):
    """Chip Shop: a cabinet of lit chip slots behind the counter and a dish antenna on top."""
    _stall_base(p, awning=False)
    p.box((0, 1.35, -0.75), (2.2, 2.5, 0.5), "alloy_dark", 0.04)
    for r in range(4):
        for c in range(5):
            p.box((-0.8 + c * 0.4, 0.75 + r * 0.42, -0.49), (0.26, 0.2, 0.04), "accent" if (r + c) % 3 else "glow", 0.0)
    p.box((0, 2.66, -0.75), (2.35, 0.12, 0.6), "trim", 0.03)
    # The dish: a mast and a shallow cone tipped back.
    p.cyl((0.7, 2.7, -0.8), (0.7, 3.5, -0.8), 0.05, "trim", 8)
    p.cyl((0.7, 3.5, -0.8), (0.7, 3.75, -0.55), 0.06, "alloy", 16, r2=0.55)
    p.cyl((0.7, 3.68, -0.63), (0.7, 3.9, -0.4), 0.025, "glow", 6)


def stall_armory(p):
    """Armory: two armour stands at the corners, a shield on the back board."""
    _stall_base(p)
    p.box((0, 1.8, -1.05), (2.5, 2.2, 0.1), "alloy_dark", 0.02)
    p.cyl((0, 1.9, -0.98), (0, 1.9, -0.9), 0.55, "accent", 6)
    p.cyl((0, 1.9, -0.9), (0, 1.9, -0.84), 0.38, "trim", 6)
    p.box((0, 1.9, -0.82), (0.08, 0.6, 0.04), "glow", 0.0)
    for x in (-1.65, 1.65):
        p.cyl((x, 0.12, 0.15), (x, 0.2, 0.15), 0.3, "trim", 10)
        p.cyl((x, 0.2, 0.15), (x, 1.0, 0.15), 0.04, "trim", 6)
        p.box((x, 1.3, 0.15), (0.55, 0.6, 0.32), "accent", 0.08)          # breastplate
        for s in (-1, 1):
            p.box((x + s * 0.34, 1.55, 0.15), (0.22, 0.16, 0.36), "alloy", 0.06, rot=(0, 0, s * -20))
        p.cyl((x, 1.62, 0.15), (x, 1.68, 0.15), 0.08, "trim", 6)
        p.box((x, 1.85, 0.15), (0.3, 0.3, 0.32), "alloy", 0.08)            # helm
        p.box((x, 1.84, 0.315), (0.2, 0.05, 0.02), "dark", 0.0)


def stall_arms_dealer(p):
    """Arms Dealer: a weapon wall behind the counter (crossed blades, a hammer, a rifle) and a
    barrel of spears."""
    _stall_base(p)
    p.box((0, 1.85, -1.05), (2.6, 2.3, 0.1), "alloy_dark", 0.02)
    for s in (-1, 1):
        p.box((s * 0.35, 1.95, -0.96), (0.09, 1.6, 0.04), "alloy", 0.015, rot=(0, 0, s * 35))
        p.box((s * 0.35 + s * -0.45, 1.36, -0.95), (0.3, 0.07, 0.06), "trim", 0.015, rot=(0, 0, s * 35))
    p.box((-1.0, 1.9, -0.96), (0.08, 1.3, 0.05), "trim", 0.015)            # hammer haft
    p.box((-1.0, 2.5, -0.94), (0.4, 0.24, 0.16), "alloy", 0.03)
    p.box((1.0, 1.95, -0.96), (0.12, 1.4, 0.08), "trim", 0.015)            # rifle
    p.box((1.0, 2.2, -0.94), (0.2, 0.5, 0.1), "alloy", 0.02)
    p.box((1.0, 2.3, -0.9), (0.05, 0.2, 0.02), "accent", 0.0)
    # Spear barrel at the front corner.
    p.cyl((1.75, 0.12, 0.45), (1.75, 0.82, 0.45), 0.26, "alloy_dark", 12)
    p.cyl((1.75, 0.75, 0.45), (1.75, 0.82, 0.45), 0.28, "trim", 12)
    for i, (dx, dz) in enumerate(((-0.1, -0.05), (0.08, 0.06), (0.02, -0.1), (-0.06, 0.1))):
        top = 2.0 + 0.12 * i
        p.cyl((1.75 + dx, 0.5, 0.45 + dz), (1.75 + dx * 2.2, top, 0.45 + dz * 2.2), 0.025, "trim", 6)
        p.cyl((1.75 + dx * 2.2, top, 0.45 + dz * 2.2), (1.75 + dx * 2.35, top + 0.28, 0.45 + dz * 2.35),
              0.05, "alloy", 6, r2=0.0)


def stall_forge(p):
    """Forge: a chimney stack with lit vents, a firebox glowing in the stall's colour, an anvil."""
    _stall_base(p, awning=False)
    p.box((-0.75, 0.75, -0.7), (1.3, 1.3, 1.0), "alloy_dark", 0.05)        # firebox
    p.box((-0.75, 0.75, -0.19), (0.7, 0.45, 0.04), "accent", 0.0)
    p.box((-0.75, 0.48, -0.18), (0.9, 0.08, 0.06), "trim", 0.01)
    p.cyl((-0.75, 1.4, -0.75), (-0.75, 4.6, -0.75), 0.36, "alloy", 14)     # chimney
    for y in (1.6, 2.8, 4.0):
        p.cyl((-0.75, y, -0.75), (-0.75, y + 0.12, -0.75), 0.42, "trim", 14)
    p.cyl((-0.75, 4.6, -0.75), (-0.75, 4.85, -0.75), 0.5, "trim", 14, r2=0.42)
    p.cyl((-0.75, 3.3, -0.75 + 0.34), (-0.75, 3.3, -0.75 + 0.4), 0.12, "accent", 10)
    # Anvil on a block at the front right.
    p.box((1.55, 0.4, 0.55), (0.45, 0.6, 0.45), "trim", 0.04)
    p.box((1.55, 0.8, 0.55), (0.75, 0.2, 0.32), "alloy", 0.04)
    p.cyl((1.15, 0.85, 0.55), (0.95, 0.85, 0.55), 0.09, "alloy", 8, r2=0.0)
    # Bellows / quench tank behind on the right.
    p.box((0.75, 0.7, -0.8), (0.9, 1.2, 0.7), "alloy_dark", 0.05)
    p.box((0.75, 1.32, -0.8), (0.8, 0.04, 0.6), "glow", 0.0)


def stall_evolution(p):
    """Evolution Shrine: no roof; two curved crystal pylons arch over a floating crystal on a
    pedestal (the silhouette that reads as 'shrine')."""
    _stall_base(p, awning=False, posts=False)
    p.ring((0, 0.6, -0.75), 1.75, 0.22, 0.3, "alloy", 24, a0=0, a1=72)
    p.ring((0, 0.6, -0.75), 1.75, 0.22, 0.3, "alloy", 24, a0=108, a1=180)
    p.ring((0, 0.6, -0.75), 1.63, 0.03, 0.32, "accent", 24, a0=2, a1=70)
    p.ring((0, 0.6, -0.75), 1.63, 0.03, 0.32, "accent", 24, a0=110, a1=178)
    for x in (-1.75, 1.75):
        p.box((x, 0.36, -0.75), (0.5, 0.5, 0.5), "trim", 0.05)
    p.cyl((0, 0.12, -0.75), (0, 1.1, -0.75), 0.28, "alloy_dark", 8, r2=0.2)
    p.cyl((0, 1.1, -0.75), (0, 1.2, -0.75), 0.34, "trim", 8)
    p.cyl((0, 1.55, -0.75), (0, 2.05, -0.75), 0.24, "crystal", 6, r2=0.0)
    p.cyl((0, 1.55, -0.75), (0, 1.35, -0.75), 0.24, "crystal", 6, r2=0.0)
    for s in (-1, 1):
        p.cyl((s * 0.55, 1.25, -0.75), (s * 0.62, 1.75, -0.75), 0.08, "crystal", 5, r2=0.0)


def stall_modes(p):
    """Mode Stone: a tall monolith with a lit glyph, held in an alloy cradle, no awning."""
    _stall_base(p, awning=False, posts=False)
    p.box((0, 0.3, -0.75), (1.6, 0.36, 0.9), "trim", 0.05)
    p.box((0, 2.0, -0.75), (1.0, 3.2, 0.42), "alloy_dark", 0.08, rot=(0, 0, 3))
    for s in (-1, 1):
        p.box((s * 0.62, 1.05, -0.75), (0.16, 1.3, 0.6), "alloy", 0.03)
        p.box((s * 0.62, 1.72, -0.75), (0.24, 0.08, 0.66), "trim", 0.02)
    p.box((0, 2.3, -0.53), (0.12, 1.4, 0.02), "accent", 0.0)
    p.box((0, 2.3, -0.53), (0.6, 0.1, 0.02), "accent", 0.0)
    p.cyl((0, 2.3, -0.54), (0, 2.3, -0.52), 0.22, "accent", 12, caps=True)
    p.box((0, 3.66, -0.75), (0.7, 0.1, 0.3), "glow", 0.0)


def stall_shardkeeper(p):
    """Shardkeeper: a long banker's counter, a round vault door behind it and a case of
    shards on the counter."""
    _stall_base(p, w=3.4, awning=False)
    p.box((0, 1.9, -1.0), (3.6, 2.4, 0.3), "alloy_dark", 0.04)
    p.cyl((0, 1.75, -0.86), (0, 1.75, -0.72), 0.95, "alloy", 20)
    p.ring((0, 1.75, -0.7), 0.82, 0.1, 0.06, "glow", 20)
    for a in range(0, 360, 60):
        t = math.radians(a)
        p.box((math.cos(t) * 0.45, 1.75 + math.sin(t) * 0.45, -0.68), (0.5, 0.07, 0.05), "trim", 0.01,
              rot=(0, 0, a))
    p.cyl((0, 1.75, -0.71), (0, 1.75, -0.6), 0.14, "trim", 10)
    p.box((0, 3.18, -1.0), (3.8, 0.16, 0.4), "trim", 0.03)
    # The shard case on the counter: alloy frame, crystals inside.
    p.box((0.9, 1.11, 0.35), (0.9, 0.08, 0.5), "trim", 0.02)
    for i, h in enumerate((0.35, 0.5, 0.3)):
        x = 0.62 + i * 0.28
        p.cyl((x, 1.15, 0.35), (x, 1.15 + h, 0.35), 0.08, "crystal", 6, r2=0.0)


# --- The Realm Portal ------------------------------------------------------------------------

def portal_ring(p):
    """The camp's centrepiece: a stepped octagonal dais, an upright ring of twelve alloy segments
    with lit gaps, two finned pylons and conduits running into its base. Faces +z; the game adds
    the aether sheet inside the ring and its lights. Ring centre at y 2.25, radius 1.75."""
    # Dais: two octagonal steps and a top.
    # Shallow, so feet don't sink on the walked outer step (the top step is solid in the game).
    p.cyl((0, 0, 0), (0, 0.06, 0), 3.4, "alloy_dark", 8)
    p.cyl((0, 0.06, 0), (0, 0.13, 0), 2.7, "alloy", 8)
    p.ring((0, 0.135, 0), 2.45, 0.08, 0.01, "glow", 32, axis="y")
    p.ring((0, 0.065, 0), 3.15, 0.08, 0.01, "glow", 32, axis="y")
    # Base cradle holding the ring.
    p.box((0, 0.5, 0), (2.4, 0.74, 1.0), "alloy_dark", 0.06)
    p.box((0, 0.86, 0), (2.6, 0.08, 1.1), "trim", 0.02)
    # The ring: twelve segments with small lit gaps, a dark inner lip.
    c = (0, 2.25, 0)
    for i in range(12):
        a0 = i * 30 + 2.5
        p.ring(c, 1.95, 0.42, 0.5, "alloy", 36, a0=a0, a1=a0 + 25, bevel=0.03)
    p.ring(c, 1.95, 0.3, 0.38, "glow", 48)
    p.ring(c, 1.7, 0.06, 0.56, "trim", 48)
    # Keystones at the top and sides.
    for a in (90, 0, 180):
        t = math.radians(a)
        at = (math.cos(t) * 2.2, 2.25 + math.sin(t) * 2.2, 0)
        p.box(at, (0.5, 0.5, 0.7), "trim", 0.05, rot=(0, 0, a - 90))
        p.box((at[0] * 1.06, at[1] if a != 90 else at[1] + 0.13, 0.36), (0.18, 0.18, 0.02), "glow", 0.0,
              rot=(0, 0, a - 90))
    # Pylons either side, with fins and light strips.
    for s in (-1, 1):
        x = s * 3.0
        p.box((x, 1.7, 0), (0.55, 3.4, 0.7), "alloy", 0.05)
        p.box((x, 3.5, 0), (0.7, 0.2, 0.85), "trim", 0.04)
        p.cyl((x, 3.6, 0), (x, 4.3, 0), 0.12, "trim", 8, r2=0.03)
        p.box((x - s * 0.29, 1.8, 0), (0.03, 2.8, 0.14), "glow", 0.0)
        for y in (0.9, 1.7, 2.5):
            p.wedge((x + s * 0.45, y, 0), (0.35, 0.5, 0.08), "trim")
        p.box((x, 0.25, 0), (0.85, 0.5, 0.95), "trim", 0.05)
    # Conduits from the pylons into the cradle.
    for s in (-1, 1):
        p.cyl((s * 2.7, 0.55, -0.25), (s * 1.2, 0.55, -0.25), 0.1, "alloy", 8)
        p.cyl((s * 2.0, 0.55, -0.25), (s * 1.85, 0.55, -0.25), 0.12, "glow", 8)


BUILDERS = {f.__name__: f for f in (
    deck_plate, deck_kerb, deck_vent, crate_small, crate_long, canister, conduit, conduit_box,
    holo_frame, stall_disk_shop, stall_chip_shop, stall_armory, stall_arms_dealer, stall_forge,
    stall_evolution, stall_modes, stall_shardkeeper, portal_ring, chest_body, chest_lid)}


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def build(pid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    p = Prop(pid)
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
