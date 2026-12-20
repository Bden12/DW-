"""Builds the Frontier Camp's prop kit in Blender: art/props/<id>.glb for the game and
art/props/src/<id>.blend to open and edit by hand (GDD 21 §2 C1, art README §6 Camp).

    python build_props.py [id ...]          # with Blender's Python module (pip install bpy)
    blender --background --python build_props.py -- [id ...]   # or with Blender itself

Hard-surface pieces, modelled in Godot coordinates (x right, y up, +z toward the front, the
side a stall serves from) with bevelled boxes, cylinders and swept rings, so they catch the low
sun on their chamfers. Material slots are names only; the game swaps each for its own material by
name (`PropKit`), so the alloy keeps the world-space panel shader and the stall's colour comes
from data:
    alloy  light plating (tech_panel)     alloy_dark  darker plating (tech_panel)
    trim   dark caps, posts and bolts     glow        aether blue light (blue: friendly)
    accent the stall's own colour, lit    cloth       the awning, the stall's colour, dulled
    crystal clear aether crystal          dark        recesses, vents and screens
    plate  clean painted metal            wood, canvas, brass, stone, leather: the stalls' warm goods
    lamp   the stall's own colour, softly lit: for anything wider than a strip
    water  a lit pool or trough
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

SLOTS = ["alloy", "alloy_dark", "trim", "glow", "accent", "cloth", "crystal", "dark", "meteor",
         "plate", "wood", "canvas", "brass", "stone", "leather",
         "lamp", "water"]
# Preview colours only (the game replaces every material by its slot name).
COLORS = {
    "alloy": (0.56, 0.6, 0.66, 1), "alloy_dark": (0.36, 0.4, 0.46, 1), "trim": (0.2, 0.22, 0.26, 1),
    "glow": (0.3, 0.75, 1.0, 1), "accent": (0.9, 0.6, 0.3, 1), "cloth": (0.5, 0.4, 0.3, 1),
    "crystal": (0.55, 0.85, 1.0, 1), "dark": (0.06, 0.07, 0.09, 1),
    "meteor": (0.17, 0.14, 0.13, 1), "plate": (0.66, 0.68, 0.7, 1), "wood": (0.42, 0.28, 0.17, 1),
    "canvas": (0.85, 0.82, 0.74, 1), "brass": (0.72, 0.56, 0.3, 1), "stone": (0.5, 0.52, 0.55, 1),
    "leather": (0.35, 0.22, 0.15, 1), "lamp": (0.9, 0.6, 0.3, 1), "water": (0.15, 0.5, 0.8, 1),
}
# Triangle budgets (art README §6, docs/perf): stalls are landmarks, the portal the centrepiece;
# small pieces are drawn many times through MultiMesh, so they stay tiny.
BUDGET = {
    "deck_plate": 200, "deck_kerb": 120, "deck_vent": 200,
    "crate_small": 500, "crate_long": 500, "canister": 500,
    "conduit": 300, "conduit_box": 300, "holo_frame": 500, "holo_rail": 300,
    "stall_disk_shop": 3500, "stall_chip_shop": 3500, "stall_armory": 3500,
    "stall_arms_dealer": 3500, "stall_forge": 3500, "stall_evolution": 3500,
    "stall_modes": 3500, "stall_shardkeeper": 4000, "stall_curio": 3500,
    "disk_holo": 500, "shrine_crystal": 500, "mode_halo": 500, "vault_wheel": 500, "curio_orb": 500,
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
        self.fixed = []   # canopy sheets: faces already looking the right way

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
        sheets = set(self.fixed)
        bmesh.ops.recalc_face_normals(self.bm, faces=[f for f in self.bm.faces if f not in sheets])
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
    """A shop sign (step 317): a dark glass board in a chamfered frame, brass at its corners, on a
    hinge it leans back from, a light in the stall's colour under its lip. The name is projected in
    front of the board by the game (HoloSign). 2 m wide; scaled in x. Origin = the hinge."""
    p.cyl((-1.08, 0.04, 0), (1.08, 0.04, 0), 0.05, "brass", 8)
    for x in (-0.72, 0.72):
        p.box((x, 0.06, 0), (0.16, 0.2, 0.2), "trim", 0.0)
    p.box((0, 0.8, -0.07), (2.0, 1.28, 0.05), "dark", 0.0)
    p.box((0, 0.15, -0.02), (2.14, 0.1, 0.2), "trim", 0.025)
    p.box((0, 1.48, -0.02), (2.14, 0.1, 0.2), "trim", 0.025)
    for x in (-1.03, 1.03):
        p.box((x, 0.81, -0.03), (0.09, 1.3, 0.15), "plate", 0.02)
        for y in (0.17, 1.46):
            p.box((x, y, -0.01), (0.2, 0.2, 0.24), "brass", 0.03)
    p.box((0, 0.21, 0.05), (1.8, 0.03, 0.05), "accent", 0.0)
    p.box((0, 1.42, 0.05), (1.8, 0.03, 0.05), "accent", 0.0)
    # A crest on the top edge.
    p.box((0, 1.56, -0.02), (0.5, 0.1, 0.14), "brass", 0.025)
    p.box((0, 1.56, 0.06), (0.14, 0.14, 0.03), "lamp", 0.0, rot=(0, 0, 45))


def holo_rail(p):
    """The rail a hanging sign is projected from (street banners, the portal): one at its top edge, one
    turned over at its bottom. 2 m wide; scaled in x. The panel starts at y 0 and goes down."""
    p.box((0, 0.05, 0), (2.1, 0.08, 0.14), "trim", 0.02)
    p.box((0, 0.005, 0.02), (1.9, 0.02, 0.06), "accent", 0.0)
    for x in (-1.04, 1.04):
        p.box((x, 0.03, 0), (0.12, 0.18, 0.2), "brass", 0.025)
    p.box((0, 0.1, 0), (0.4, 0.06, 0.1), "brass", 0.015)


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


# --- Stalls ----------------------------------------------------------------------------------
# Rebuilt in step 310. The game's camera looks down at 55 degrees, so what you see of a stall is its
# counter top, its canopy and its deck: goods lie on the counter or on trays tipped toward you, the
# canopies are striped and stop short of the counter's front, and each stall keeps a silhouette of its
# own. Everything stays inside the game's collision block (x to w / 2 + 0.45, z -1.4 to 0.8) but for
# light things at the corners. The keeper stands at (w / 2 + 0.75, 0.85): keep that corner clear.

TOP = 1.08   # the counter's top


def _deck(p, w):
    """A chamfered floor of two layers, studs at the corners and a lit line along the front."""
    p.box((0, 0.04, -0.2), (w + 0.9, 0.08, 2.5), "trim", 0.03)
    p.box((0, 0.09, -0.2), (w + 0.7, 0.08, 2.3), "alloy_dark", 0.03)
    p.box((0, 0.133, 0.86), (w + 0.3, 0.006, 0.04), "accent", 0.0)
    for x in (-w / 2 - 0.24, w / 2 + 0.24):
        for z in (-1.24, 0.84):
            p.cyl((x, 0.13, z), (x, 0.15, z), 0.05, "brass", 6)


def _counter(p, w, top="wood", bays=3):
    """A shopfront: a framed body with recessed bays, a kick plate, a foot rail, a thick top with a
    metal edge and the stall's light under its lip."""
    p.box((0, 0.56, 0.35), (w - 0.06, 0.84, 0.8), "dark", 0.0)
    p.box((0, 0.22, 0.35), (w, 0.2, 0.92), "trim", 0.025)
    p.box((0, 0.93, 0.35), (w, 0.1, 0.92), "plate", 0.02)
    bw = w / bays
    for i in range(bays + 1):
        x = max(-w / 2 + 0.06, min(w / 2 - 0.06, -w / 2 + i * bw))
        p.box((x, 0.57, 0.35), (0.12, 0.66, 0.92), "plate", 0.02)
    for i in range(bays):
        x = -w / 2 + (i + 0.5) * bw
        p.box((x, 0.57, 0.77), (bw - 0.26, 0.44, 0.04), "cloth", 0.02)
        p.box((x, 0.57, 0.795), (0.16, 0.16, 0.02), "brass", 0.0, rot=(0, 0, 45))
    p.box((0, 0.865, 0.83), (w - 0.1, 0.035, 0.03), "accent", 0.0)
    p.box((0, 1.0, 0.35), (w + 0.2, 0.06, 1.06), "trim", 0.015)
    p.box((0, TOP - 0.03, 0.35), (w + 0.12, 0.06, 0.98), top, 0.015)
    if top == "wood":
        for z in (0.12, 0.36, 0.6):   # the boards' joints
            p.box((0, TOP + 0.001, z), (w + 0.1, 0.004, 0.014), "dark", 0.0)
    p.cyl((-w / 2 + 0.1, 0.3, 0.93), (w / 2 - 0.1, 0.3, 0.93), 0.025, "brass", 6)


def _posts(p, w, h=3.0, front=2.5):
    for x in (-w / 2 - 0.12, w / 2 + 0.12):
        p.box((x, h / 2, -1.15), (0.14, h, 0.14), "trim", 0.025)
        p.box((x, 0.28, -1.15), (0.24, 0.3, 0.24), "trim", 0.03)
        p.box((x, h * 0.62, -1.15), (0.18, 0.08, 0.18), "brass", 0.015)
        if front:
            p.cyl((x, 0.12, 0.08), (x, front + 0.1, 0.08), 0.04, "trim", 8)
            p.cyl((x, 0.12, 0.08), (x, 0.3, 0.08), 0.075, "trim", 8)
    p.box((0, h - 0.04, -1.15), (w + 0.5, 0.14, 0.18), "trim", 0.025)


def _awning(p, w, n=9, y0=3.0, y1=2.58, z0=-1.25, z1=0.22):
    """A striped canopy in two slopes with a scalloped edge and a lit rail under it."""
    full = w + 0.6
    s = full / n
    zm = z0 + (z1 - z0) * 0.55
    ym = y0 - (y0 - y1) * 0.34
    for i in range(n):
        x = -full / 2 + (i + 0.5) * s
        slot = "cloth" if i % 2 == 0 else "canvas"
        for (za, ya, zb, yb) in ((z0, y0, zm, ym), (zm, ym, z1, y1)):
            p.box((x, (ya + yb) / 2, (za + zb) / 2), (s + 0.002, 0.045, math.hypot(zb - za, yb - ya) + 0.02),
                  slot, 0.0, rot=(math.degrees(math.atan2(ya - yb, zb - za)), 0, 0))
        p.box((x, y1 - 0.1, z1 + 0.01), (s - 0.01, 0.2, 0.035), slot, 0.0)
        p.cyl((x, y1 - 0.2, z1 - 0.008), (x, y1 - 0.2, z1 + 0.028), s / 2 - 0.005, slot, 8)
    p.cyl((-full / 2, y1 - 0.02, z1 - 0.05), (full / 2, y1 - 0.02, z1 - 0.05), 0.025, "accent", 6)


def _tray(p, c, w, d, tilt=28.0, slot="trim"):
    """A display tray tipped toward the front. Returns at(u, v, h): a point u across, v up the slope
    and h off its face; and the face's normal."""
    t = math.radians(tilt)
    n = Vector((0, math.cos(t), math.sin(t)))
    up = Vector((0, math.sin(t), -math.cos(t)))
    c = Vector(c) + Vector((0, math.sin(t) * d / 2 + 0.03, 0))
    p.box(c, (w, 0.05, d), slot, 0.012, rot=(tilt, 0, 0))
    p.box(c + n * 0.027, (w - 0.08, 0.004, d - 0.08), "dark", 0.0, rot=(tilt, 0, 0))
    back = c + up * (d / 2 - 0.05)
    for x in (-w / 2 + 0.06, w / 2 - 0.06):
        p.box((back.x + x, (back.y + TOP) / 2, back.z), (0.04, back.y - TOP, 0.04), slot, 0.0)

    def at(u, v, h=0.03):
        return c + Vector((u, 0, 0)) + up * v + n * h
    return at, n


def _till(p, x, z=0.2, turn=0.0):
    """A shop terminal: a foot and a leaning screen in the stall's colour."""
    p.box((x, TOP + 0.02, z), (0.28, 0.04, 0.24), "trim", 0.01, rot=(0, turn, 0))
    p.box((x, TOP + 0.17, z - 0.04), (0.34, 0.26, 0.04), "trim", 0.012, rot=(-24, turn, 0))
    p.box((x, TOP + 0.178, z - 0.015), (0.28, 0.19, 0.008), "lamp", 0.0, rot=(-24, turn, 0))


def _book(p, x, z, turn=12.0):
    """A ledger lying open."""
    t = math.radians(turn)
    p.box((x, TOP + 0.02, z), (0.46, 0.03, 0.3), "leather", 0.006, rot=(0, turn, 0))
    for s in (-1, 1):
        p.box((x + s * 0.108 * math.cos(t), TOP + 0.045, z - s * 0.108 * math.sin(t)), (0.2, 0.025, 0.26),
              "canvas", 0.006, rot=(0, turn, s * -5))


def _lantern(p, x, y, z, r=0.09):
    p.cyl((x, y + r * 1.5, z), (x, y + r * 4.5, z), 0.01, "trim", 4)
    p.cyl((x, y + r, z), (x, y + r * 1.6, z), r * 0.9, "brass", 6, r2=r * 0.3)
    p.cyl((x, y - r, z), (x, y + r, z), r * 0.75, "lamp", 6)
    p.cyl((x, y - r * 1.3, z), (x, y - r, z), r * 0.9, "brass", 6)


def _blade(p, a, b, w=0.09):
    """A sword lying from pommel a to point b, flat side up."""
    a, b = Vector(a), Vector(b)
    length = (b - a).length
    d = (b - a).normalized()
    rot = (-math.degrees(math.asin(d.y)), math.degrees(math.atan2(d.x, d.z)), 0)
    mid = a + d * (0.28 + (length - 0.34) / 2)
    p.box(mid, (w, 0.022, length - 0.34), "plate", 0.008, rot=rot)
    p.box(mid + Vector((0, 0.012, 0)), (w * 0.2, 0.008, (length - 0.34) * 0.8), "lamp", 0.0, rot=rot)
    p.box(a + d * (length - 0.06), (w * 0.7, 0.02, w * 0.7), "plate", 0.0, rot=(rot[0], rot[1] + 45, 0))
    p.box(a + d * 0.27, (w * 3.0, 0.045, 0.05), "brass", 0.01, rot=rot)
    p.cyl(a + d * 0.04, a + d * 0.25, 0.022, "leather", 6)
    p.cyl(a, a + d * 0.05, 0.035, "brass", 6)


def _sheet(p, pts, slot):
    """A thin two-sided canopy panel through pts: a face looking up and one looking down under it."""
    for up in (True, False):
        vs = [p.bm.verts.new(Vector(q) - Vector((0, 0.0 if up else 0.012, 0))) for q in pts]
        f = p.bm.faces.new(vs)
        f.normal_update()
        if (f.normal.y > 0) != up:
            f.normal_flip()
        f.material_index = SLOTS.index(slot)
        p.fixed.append(f)


def stall_disk_shop(p):
    """Disk Shop: a tipped tray of disks on the counter, two tall racks behind, a player for the
    turning disk (disk_holo, added by the game)."""
    w = 2.6
    _deck(p, w)
    _counter(p, w)
    _posts(p, w)
    _awning(p, w)
    at, n = _tray(p, (-0.5, TOP, 0.42), 1.36, 0.62)
    for r in range(2):
        for c in range(4):
            a = at(-0.48 + c * 0.32, -0.14 + r * 0.28)
            odd = (r + c) % 2
            p.cyl(a, a + n * 0.03, 0.125, "plate" if odd else "lamp", 12)
            p.cyl(a + n * 0.03, a + n * 0.036, 0.05, "lamp" if odd else "trim", 8)
    p.cyl((0.78, TOP, 0.42), (0.78, TOP + 0.1, 0.42), 0.27, "trim", 16)
    p.ring((0.78, TOP + 0.105, 0.42), 0.2, 0.04, 0.02, "lamp", 16, axis="y")
    for x in (-0.85, 0.85):
        p.box((x, 1.2, -0.85), (0.8, 2.15, 0.4), "wood", 0.025)
        for i in range(4):
            y = 0.62 + i * 0.46
            p.box((x, y - 0.16, -0.62), (0.72, 0.04, 0.14), "trim", 0.0)
            for k in range(3):
                p.cyl((x - 0.22 + k * 0.22, y, -0.64), (x - 0.22 + k * 0.22, y, -0.6), 0.12,
                      ("lamp", "plate", "canvas")[(i + k) % 3], 8)


def stall_chip_shop(p):
    """Chip Shop: a cabinet of lit chips under a circuit-traced roof with a dish, a tray of chips and
    a lens on an arm over the work mat."""
    w = 2.6
    _deck(p, w)
    _counter(p, w, top="plate")
    _posts(p, w, 2.75, 0)
    p.box((0, 1.35, -0.85), (2.3, 2.5, 0.42), "trim", 0.03)
    for r in range(5):
        for c in range(6):
            x, y = -0.85 + c * 0.34, 0.6 + r * 0.4
            p.box((x, y, -0.63), (0.25, 0.25, 0.03), "plate" if (r * 5 + c * 3) % 7 == 0 else "dark", 0.0)
            p.box((x, y, -0.61), (0.15, 0.15, 0.02), "lamp" if (r + c) % 3 else "glow", 0.0)
    # The roof: a board with traces running to a chip in its middle.
    t = math.radians(6)

    def roof(x, v):
        return Vector((x, 2.78 + 0.052 * math.cos(t) - v * math.sin(t), -0.62 + v * math.cos(t) + 0.052 * math.sin(t)))
    p.box((0, 2.78, -0.62), (w + 0.7, 0.1, 1.5), "trim", 0.03, rot=(6, 0, 0))
    p.box(roof(-0.35, 0.05), (0.62, 0.08, 0.62), "dark", 0.015, rot=(6, 0, 0))
    p.box(roof(-0.35, 0.05), (0.34, 0.11, 0.34), "lamp", 0.0, rot=(6, 0, 0))
    for i in range(4):
        v = -0.5 + i * 0.34
        for s in (-1, 1):
            p.box(roof(-0.35 + s * 0.66, v), (0.68, 0.016, 0.03), "lamp", 0.0, rot=(6, 0, 0))
            p.cyl(roof(-0.35 + s * 1.02, v), roof(-0.35 + s * 1.02, v) + Vector((0, 0.02, 0)), 0.045, "brass", 6)
    p.cyl((1.25, 2.8, -0.9), (1.25, 3.35, -0.9), 0.05, "trim", 8)
    p.cyl((1.25, 3.35, -0.9), (1.25, 3.55, -0.7), 0.06, "plate", 16, r2=0.48)
    p.cyl((1.25, 3.45, -0.8), (1.25, 3.74, -0.51), 0.02, "brass", 6)
    p.cyl((1.25, 3.72, -0.53), (1.25, 3.78, -0.47), 0.05, "glow", 6)
    at, n = _tray(p, (-0.55, TOP, 0.42), 1.26, 0.6)
    for r in range(3):
        for c in range(6):
            a = at(-0.5 + c * 0.2, -0.18 + r * 0.18)
            p.box(a, (0.13, 0.03, 0.13), "plate" if (r + c) % 4 else "brass", 0.0, rot=(28, 0, 0))
            p.box(a + n * 0.016, (0.07, 0.01, 0.07), "lamp", 0.0, rot=(28, 0, 0))
    # The work mat with the lens over it.
    p.box((0.72, TOP + 0.008, 0.45), (0.7, 0.016, 0.56), "leather", 0.0)
    p.box((0.72, TOP + 0.03, 0.48), (0.22, 0.03, 0.22), "dark", 0.0)
    p.box((0.72, TOP + 0.05, 0.48), (0.11, 0.012, 0.11), "lamp", 0.0)
    p.cyl((1.1, TOP, 0.12), (1.1, TOP + 0.42, 0.12), 0.02, "brass", 6)
    p.cyl((1.1, TOP + 0.42, 0.12), (0.84, TOP + 0.4, 0.36), 0.018, "brass", 6)
    p.ring((0.76, TOP + 0.39, 0.44), 0.13, 0.03, 0.03, "brass", 14, axis="y")
    p.cyl((0.76, TOP + 0.385, 0.44), (0.76, TOP + 0.395, 0.44), 0.115, "crystal", 14)


def _armour(p, x, z):
    """A dressed armour stand."""
    p.cyl((x, 0.13, z), (x, 0.2, z), 0.28, "trim", 10)
    p.cyl((x, 0.2, z), (x, 1.05, z), 0.04, "wood", 6)
    p.cyl((x, 0.95, z), (x, 1.2, z), 0.2, "leather", 8, r2=0.24)
    p.box((x, 1.38, z), (0.52, 0.46, 0.34), "plate", 0.08)
    p.box((x, 1.4, z + 0.16), (0.2, 0.2, 0.06), "lamp", 0.02, rot=(0, 0, 45))
    for s in (-1, 1):
        p.cyl((x + s * 0.22, 1.58, z), (x + s * 0.46, 1.46, z), 0.2, "plate", 8, r2=0.12)
        p.cyl((x + s * 0.2, 1.6, z), (x + s * 0.26, 1.57, z), 0.21, "brass", 8)
    p.cyl((x, 1.66, z), (x, 1.88, z), 0.17, "plate", 10, r2=0.15)
    p.cyl((x, 1.88, z), (x, 2.0, z), 0.15, "plate", 10, r2=0.05)
    p.box((x, 1.79, z + 0.15), (0.2, 0.045, 0.04), "dark", 0.0)
    p.box((x, 2.0, z - 0.03), (0.05, 0.16, 0.34), "cloth", 0.015)


def stall_armory(p):
    """Armory: dressed armour at both corners, shields on the back board and on the counter,
    gauntlets, a helm and rolls of leather."""
    w = 2.6
    _deck(p, w)
    _counter(p, w)
    _posts(p, w, front=0)
    _awning(p, w, z1=0.02)
    p.box((0, 1.75, -1.02), (2.5, 2.2, 0.1), "wood", 0.02)
    for x, r, sl in ((-0.78, 0.36, "plate"), (0.0, 0.46, "cloth"), (0.78, 0.36, "plate")):
        p.cyl((x, 1.75, -0.97), (x, 1.75, -0.9), r, "brass", 12)
        p.cyl((x, 1.75, -0.9), (x, 1.75, -0.86), r * 0.86, sl, 12, r2=r * 0.7)
        p.cyl((x, 1.75, -0.86), (x, 1.75, -0.8), r * 0.25, "lamp", 6, r2=r * 0.12)
    _armour(p, -1.68, 0.12)
    _armour(p, 1.68, -0.15)
    p.box((-0.95, TOP + 0.04, 0.4), (0.36, 0.08, 0.36), "trim", 0.015)
    p.cyl((-0.95, TOP + 0.08, 0.4), (-0.95, TOP + 0.26, 0.4), 0.17, "plate", 12, r2=0.15)
    p.cyl((-0.95, TOP + 0.26, 0.4), (-0.95, TOP + 0.38, 0.4), 0.15, "plate", 12, r2=0.04)
    p.box((-0.95, TOP + 0.36, 0.38), (0.04, 0.16, 0.36), "lamp", 0.01)
    p.box((-0.95, TOP + 0.19, 0.56), (0.2, 0.04, 0.03), "dark", 0.0)
    for x, r in ((-0.36, 14), (-0.08, -8)):
        p.box((x, TOP + 0.06, 0.5), (0.15, 0.1, 0.2), "plate", 0.03, rot=(0, r, 0))
        p.cyl((x, TOP + 0.06, 0.42), (x - 0.02, TOP + 0.07, 0.18), 0.07, "leather", 8, r2=0.1)
    at, n = _tray(p, (0.45, TOP, 0.45), 0.56, 0.56, 32, "wood")
    a = at(0, 0)
    p.cyl(a, a + n * 0.05, 0.24, "brass", 12)
    p.cyl(a + n * 0.05, a + n * 0.09, 0.2, "cloth", 12, r2=0.15)
    p.cyl(a + n * 0.09, a + n * 0.13, 0.06, "lamp", 8, r2=0.03)
    for i, (z, y) in enumerate(((0.28, 0.085), (0.46, 0.085), (0.37, 0.23))):
        p.cyl((0.86, TOP + y, z), (1.28, TOP + y, z), 0.085, ("leather", "cloth", "canvas")[i], 10)


def stall_arms_dealer(p):
    """Arms Dealer: blades laid out on a cloth, a weapon wall, a grindstone and a barrel of spears."""
    w = 2.6
    _deck(p, w)
    _counter(p, w)
    _posts(p, w, front=0)
    _awning(p, w, z1=-0.1)
    p.box((0, 1.75, -1.02), (2.6, 2.2, 0.1), "wood", 0.02)
    for s in (-1, 1):
        p.box((s * 0.3, 1.9, -0.94), (0.1, 1.3, 0.03), "plate", 0.012, rot=(0, 0, s * 35))
        p.box((s * -0.1, 1.36, -0.93), (0.34, 0.06, 0.05), "brass", 0.012, rot=(0, 0, s * 35))
        p.cyl((s * -0.12, 1.34, -0.93), (s * -0.26, 1.14, -0.93), 0.025, "leather", 6)
    p.box((-0.98, 1.75, -0.94), (0.07, 1.4, 0.05), "wood", 0.012)           # hammer
    p.box((-0.98, 2.32, -0.92), (0.46, 0.26, 0.18), "plate", 0.035)
    p.box((0.98, 1.6, -0.94), (0.09, 1.2, 0.07), "wood", 0.015)             # rifle
    p.box((0.98, 1.95, -0.92), (0.16, 0.6, 0.12), "plate", 0.02)
    p.box((0.98, 2.05, -0.85), (0.05, 0.3, 0.02), "lamp", 0.0)
    p.box((-0.3, TOP + 0.006, 0.42), (1.75, 0.012, 0.8), "cloth", 0.0)
    for x in (-1.16, 0.56):
        p.box((x, TOP + 0.01, 0.42), (0.05, 0.014, 0.8), "canvas", 0.0)
    for i, x in enumerate((-0.88, -0.5, -0.12)):
        _blade(p, (x + 0.12, TOP + 0.04, 0.78), (x - 0.04, TOP + 0.05, 0.02 - 0.04 * i), 0.1 - 0.018 * i)
    p.cyl((0.18, TOP + 0.04, 0.76), (0.4, TOP + 0.04, 0.08), 0.025, "wood", 6)   # an axe
    p.box((0.4, TOP + 0.05, 0.2), (0.3, 0.04, 0.2), "plate", 0.015, rot=(0, 18, 0))
    p.box((0.54, TOP + 0.05, 0.155), (0.05, 0.03, 0.27), "lamp", 0.0, rot=(0, 18, 0))
    for z in (0.28, 0.56):   # the grindstone
        p.box((0.98, TOP + 0.14, z), (0.3, 0.28, 0.05), "wood", 0.012)
    p.cyl((0.98, TOP + 0.26, 0.34), (0.98, TOP + 0.26, 0.5), 0.23, "stone", 16)
    p.cyl((0.98, TOP + 0.26, 0.2), (0.98, TOP + 0.26, 0.66), 0.03, "brass", 6)
    # Spears, at the corner away from the dealer.
    p.cyl((-1.72, 0.13, 0.35), (-1.72, 0.85, 0.35), 0.25, "wood", 12, r2=0.28)
    for y in (0.28, 0.7):
        p.cyl((-1.72, y, 0.35), (-1.72, y + 0.06, 0.35), 0.285, "brass", 12)
    p.cyl((-1.72, 0.85, 0.35), (-1.72, 0.86, 0.35), 0.25, "dark", 12)
    for i, (dx, dz) in enumerate(((-0.1, -0.05), (0.08, 0.06), (0.02, -0.1), (-0.06, 0.1))):
        b = Vector((-1.72 + dx * 2.2, 1.8 + 0.14 * i, 0.35 + dz * 2.2))
        p.cyl((-1.72 + dx, 0.5, 0.35 + dz), b, 0.022, "wood", 6)
        p.cyl(b, b + Vector((dx * 0.2, 0.32, dz * 0.2)), 0.06, "plate", 4, r2=0.0)
        p.cyl(b - Vector((0, 0.05, 0)), b, 0.04, "lamp", 6)


def stall_forge(p):
    """Forge: an open hearth of coals with a hood and chimney at its back, an anvil, a quench trough,
    tools on a rail, ingots and a blade still hot on the counter."""
    w = 2.6
    _deck(p, w)
    _counter(p, w, top="plate")
    p.box((-0.55, 0.62, -0.72), (1.6, 1.0, 1.05), "stone", 0.05)
    p.box((-0.55, 1.16, -0.72), (1.7, 0.1, 1.14), "trim", 0.025)
    p.box((-0.55, 1.2, -0.62), (1.36, 0.06, 0.78), "lamp", 0.0)
    for i in range(16):
        a = i * 2.4
        r = 0.1 + 0.035 * i
        p.box((-0.55 + math.cos(a) * r, 1.24, -0.62 + math.sin(a) * r * 0.5), (0.15, 0.1, 0.13),
              "dark" if i % 3 else "accent", 0.025, rot=(i * 31 % 40, i * 47, i * 17 % 30))
    p.box((-0.55, 0.6, -0.19), (0.9, 0.4, 0.04), "accent", 0.0)
    for k in range(5):
        p.box((-0.9 + k * 0.175, 0.6, -0.17), (0.045, 0.46, 0.04), "trim", 0.0)
    # The hood over the back of it, and the chimney.
    p.cyl((-0.55, 1.95, -1.0), (-0.55, 2.6, -1.0), 0.72, "brass", 8, r2=0.36)
    p.cyl((-0.55, 1.9, -1.0), (-0.55, 1.97, -1.0), 0.76, "trim", 8)
    for s in (-1, 1):
        p.box((-0.55 + s * 0.6, 1.55, -1.2), (0.1, 0.8, 0.1), "trim", 0.015)
    p.cyl((-0.55, 2.55, -1.0), (-0.55, 4.5, -1.0), 0.3, "plate", 12)
    for y in (2.6, 3.4, 4.2):
        p.cyl((-0.55, y, -1.0), (-0.55, y + 0.1, -1.0), 0.35, "trim", 12)
    p.cyl((-0.55, 4.5, -1.0), (-0.55, 4.7, -1.0), 0.42, "trim", 12, r2=0.34)
    p.cyl((-0.55, 4.69, -1.0), (-0.55, 4.71, -1.0), 0.26, "dark", 12)
    # The quench trough.
    p.box((0.95, 0.5, -0.75), (0.9, 0.74, 0.8), "wood", 0.03)
    for z in (-1.02, -0.48):
        p.box((0.95, 0.5, z), (0.94, 0.78, 0.07), "trim", 0.01)
    p.box((0.95, 0.895, -0.75), (0.76, 0.02, 0.44), "water", 0.0)
    # A tool rail behind it.
    p.box((0.95, 1.95, -1.22), (1.1, 0.07, 0.06), "brass", 0.012)
    for s in (-1, 1):
        p.box((0.95 + s * 0.52, 1.0, -1.22), (0.08, 1.9, 0.08), "trim", 0.012)
    for i, x in enumerate((0.6, 0.85, 1.1, 1.3)):
        p.cyl((x, 1.92, -1.16), (x, 1.4, -1.16), 0.02, "wood" if i % 2 else "trim", 6)
        p.box((x, 1.38, -1.15), (0.2 if i % 2 else 0.08, 0.1, 0.1), "plate", 0.015)
    # On the counter: ingots in a stack, a blade still hot, a hammer, the till.
    for i, (x, y, z) in enumerate(((-1.0, 0.045, 0.3), (-0.76, 0.045, 0.3), (-0.88, 0.13, 0.3),
                                   (-1.0, 0.045, 0.6), (-0.76, 0.045, 0.6))):
        p.box((x, TOP + y, z), (0.2, 0.08, 0.26), "brass" if i % 2 else "plate", 0.02)
    p.box((-0.15, TOP + 0.02, 0.42), (0.6, 0.04, 0.72), "leather", 0.01)
    _blade(p, (-0.02, TOP + 0.06, 0.8), (-0.24, TOP + 0.06, 0.02), 0.11)
    p.box((-0.19, TOP + 0.075, 0.2), (0.09, 0.02, 0.36), "accent", 0.0, rot=(0, 16, 0))
    p.cyl((0.34, TOP + 0.06, 0.74), (0.5, TOP + 0.06, 0.28), 0.028, "wood", 6)
    p.box((0.52, TOP + 0.07, 0.24), (0.32, 0.14, 0.14), "trim", 0.025, rot=(0, 19, 0))
    _till(p, 1.0, 0.36)
    # The anvil on its stump, at the corner away from the smith.
    p.cyl((-1.72, 0.13, 0.35), (-1.72, 0.55, 0.35), 0.27, "wood", 10, r2=0.24)
    p.cyl((-1.72, 0.48, 0.35), (-1.72, 0.54, 0.35), 0.265, "trim", 10)
    p.box((-1.72, 0.6, 0.35), (0.28, 0.1, 0.4), "trim", 0.02)
    p.box((-1.72, 0.69, 0.35), (0.18, 0.1, 0.26), "trim", 0.02)
    p.box((-1.72, 0.8, 0.33), (0.26, 0.14, 0.54), "plate", 0.02)
    p.cyl((-1.72, 0.82, 0.59), (-1.72, 0.85, 0.86), 0.09, "plate", 8, r2=0.01)


def stall_evolution(p):
    """Evolution Shrine: two curved pylons arch over the crystal (shrine_crystal, added by the game) in
    a lit basin; offering bowls on a pale altar, crystal growing up round the feet."""
    w = 2.6
    _deck(p, w)
    # The altar: a pale block with a waist, not a shop counter.
    p.box((0, 0.24, 0.35), (w, 0.24, 0.94), "stone", 0.04)
    p.box((0, 0.6, 0.35), (w - 0.36, 0.52, 0.72), "trim", 0.04)
    p.box((0, 0.97, 0.35), (w + 0.1, 0.2, 1.0), "stone", 0.05)
    p.box((0, TOP - 0.005, 0.35), (w - 0.2, 0.02, 0.76), "trim", 0.0)
    for k in range(5):
        p.box((-0.88 + k * 0.44, 0.6, 0.72), (0.2, 0.2, 0.02), "lamp", 0.0, rot=(0, 0, 45))
    p.box((0, TOP + 0.01, 0.35), (0.5, 0.02, 1.02), "cloth", 0.0)
    p.box((0, 0.86, 0.857), (0.5, 0.42, 0.015), "cloth", 0.0)
    p.box((0, 0.84, 0.868), (0.17, 0.17, 0.01), "lamp", 0.0, rot=(0, 0, 45))
    for x in (-0.82, 0.82):
        p.cyl((x, TOP, 0.38), (x, TOP + 0.06, 0.38), 0.08, "brass", 8, r2=0.05)
        p.cyl((x, TOP + 0.06, 0.38), (x, TOP + 0.18, 0.38), 0.07, "brass", 12, r2=0.2)
        p.cyl((x, TOP + 0.15, 0.38), (x, TOP + 0.185, 0.38), 0.17, "lamp", 12)
    for x, h in ((-0.45, 0.26), (0.42, 0.2), (1.12, 0.3), (-1.12, 0.22)):   # candles of crystal
        p.cyl((x, TOP, 0.16), (x, TOP + 0.04, 0.16), 0.06, "brass", 6)
        p.cyl((x, TOP + 0.04, 0.16), (x, TOP + h, 0.16), 0.035, "crystal", 5, r2=0.01)
    # The basin.
    p.cyl((0, 0.12, -0.75), (0, 0.5, -0.75), 0.62, "stone", 12, r2=0.5)
    p.cyl((0, 0.5, -0.75), (0, 0.66, -0.75), 0.5, "stone", 12, r2=0.66)
    p.ring((0, 0.68, -0.75), 0.6, 0.1, 0.08, "brass", 16, axis="y")
    p.cyl((0, 0.62, -0.75), (0, 0.67, -0.75), 0.55, "water", 16)
    # The arch: each side three plates with lit joints, tapering to a claw.
    for a0, a1 in ((0, 24), (26, 48), (50, 72)):
        wd = 0.3 - a0 * 0.0026
        p.ring((0, 0.6, -0.75), 1.75, wd, 0.34, "stone", 36, a0=a0, a1=a1, bevel=0.025)
        p.ring((0, 0.6, -0.75), 1.75, wd, 0.34, "stone", 36, a0=180 - a1, a1=180 - a0, bevel=0.025)
    for a0, a1 in ((0, 74), (106, 180)):
        p.ring((0, 0.6, -0.75), 1.75, 0.1, 0.26, "lamp", 30, a0=a0, a1=a1)
        p.ring((0, 0.6, -0.75), 1.9, 0.05, 0.12, "brass", 24, a0=a0, a1=a1)
    for s in (-1, 1):
        p.box((s * 1.72, 0.36, -0.75), (0.54, 0.46, 0.6), "stone", 0.05)
        for dx, dz, h, r, lean in ((0.12, 0.42, 0.7, 0.12, 0.1), (-0.14, 0.5, 0.42, 0.09, -0.1), (0.2, -0.36, 0.5, 0.1, 0.12)):
            x = s * (1.6 + dx)
            p.cyl((x, 0.1, -0.75 + dz), (x + s * lean, 0.1 + h, -0.75 + dz * 1.15), r, "crystal", 5, r2=0.0)


def stall_modes(p):
    """Mode Stone: the monolith in its cradle, runes on every face (mode_halo turns round it, added by
    the game); on the counter a row of smaller stones, each taller than the last: the modes."""
    w = 2.6
    _deck(p, w)
    _counter(p, w, top="stone")
    p.cyl((0, 0.12, -0.72), (0, 0.3, -0.72), 0.85, "stone", 8, r2=0.78)
    p.cyl((0, 0.3, -0.72), (0, 0.46, -0.72), 0.66, "trim", 8, r2=0.6)
    p.ring((0, 0.31, -0.72), 0.72, 0.05, 0.02, "lamp", 24, axis="y")
    # A four-sided shaft cut to a point, its faces square to the stall.
    for y0, y1, r0, r1, slot in ((0.46, 3.0, 0.72, 0.58, "meteor"), (3.0, 3.5, 0.58, 0.0, "meteor"),
                                 (0.95, 1.03, 0.73, 0.73, "brass"), (2.75, 2.83, 0.63, 0.63, "brass")):
        _shaft(p, (0, 0, -0.72), y0, y1, r0, r1, slot)
    for k in range(4):
        t = math.radians(90 * k)
        for i, (y, sz) in enumerate(((1.32, 0.2), (1.66, 0.12), (2.02, 0.26), (2.42, 0.14))):
            r = (0.72 - 0.14 * (y - 0.46) / 2.54) / 2
            p.box((math.sin(t) * r, y, -0.72 + math.cos(t) * r), (sz, sz, 0.025), "lamp", 0.0,
                  rot=(0, 90 * k, 45 if i % 2 == 0 else 0))
    for s in (-1, 1):
        p.box((s * 0.98, 0.75, -0.72), (0.16, 1.26, 0.34), "plate", 0.03, rot=(0, 0, s * 12))
        p.box((s * 0.7, 1.34, -0.72), (0.42, 0.1, 0.4), "brass", 0.02, rot=(0, 0, s * 12))
    for i in range(5):
        x = -0.96 + i * 0.4
        h = 0.2 + i * 0.1
        p.box((x, TOP + 0.03, 0.44), (0.28, 0.06, 0.28), "trim", 0.012)
        _shaft(p, (x, 0, 0.44), TOP + 0.06, TOP + h, 0.17, 0.13, "meteor")
        _shaft(p, (x, 0, 0.44), TOP + h, TOP + h + 0.1, 0.13, 0.0, "lamp")
    _book(p, 1.02, 0.42, -10)


def _shaft(p, c, y0, y1, w0, w1, slot):
    """A square shaft standing at c from y0 to y1, w0 wide at the foot and w1 at the top (0: a point)."""
    c = Vector(c)
    lo = [p.bm.verts.new(c + Vector((sx * w0 / 2, y0, sz * w0 / 2))) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    p.bm.faces.new(lo)
    if w1 <= 0.0:
        tip = p.bm.verts.new(c + Vector((0, y1, 0)))
        for i in range(4):
            p.bm.faces.new((lo[i], lo[(i + 1) % 4], tip))
        return p._finish(lo + [tip], slot)
    hi = [p.bm.verts.new(c + Vector((sx * w1 / 2, y1, sz * w1 / 2))) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    p.bm.faces.new(hi)
    for i in range(4):
        p.bm.faces.new((lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]))
    return p._finish(lo + hi, slot)


def stall_shardkeeper(p):
    """Shardkeeper: a banker's counter with a brass grille, deposit boxes round a great vault door
    (vault_wheel turns on it, added by the game), a case of shards and a pair of scales."""
    w = 3.4
    _deck(p, w)
    _counter(p, w, top="stone", bays=4)
    p.box((0, 1.7, -1.05), (w + 0.3, 3.1, 0.34), "stone", 0.04)
    p.box((0, 3.26, -0.98), (w + 0.6, 0.16, 0.6), "trim", 0.03)
    p.box((0, 3.36, -0.98), (w + 0.36, 0.1, 0.46), "brass", 0.02)
    p.box((0, 3.1, -0.7), (w + 0.1, 0.05, 0.04), "lamp", 0.0)
    for s in (-1, 1):
        x = s * (w / 2 + 0.08)
        p.cyl((x, 0.3, -0.78), (x, 3.1, -0.78), 0.14, "plate", 10)
        for y in (0.23, 3.06):
            p.box((x, y, -0.78), (0.4, 0.2, 0.4), "trim", 0.03)
        for r in range(6):   # deposit boxes
            for c in range(2):
                bx, by = s * (1.2 + c * 0.28), 0.72 + r * 0.4
                p.box((bx, by, -0.86), (0.25, 0.35, 0.06), "brass" if (r + c + (s > 0)) % 4 == 0 else "plate", 0.015)
                p.box((bx, by, -0.82), (0.06, 0.06, 0.02), "lamp" if (r * 2 + c) % 5 == 0 else "trim", 0.0)
    p.cyl((0, 1.75, -0.9), (0, 1.75, -0.8), 1.02, "trim", 28)
    p.ring((0, 1.75, -0.78), 0.94, 0.12, 0.1, "brass", 28)
    p.cyl((0, 1.75, -0.8), (0, 1.75, -0.7), 0.84, "plate", 24)
    p.ring((0, 1.75, -0.7), 0.74, 0.05, 0.03, "glow", 28)
    for a in range(0, 360, 45):
        t = math.radians(a + 22.5)
        at = Vector((math.cos(t) * 0.94, 1.75 + math.sin(t) * 0.94, -0.74))
        p.cyl(at, at + Vector((0, 0, 0.04)), 0.04, "trim", 6)
    # The grille at the counter's middle: an arch of bars with an opening you are served through.
    for i in range(7):
        x = -0.42 + i * 0.14
        h = 0.52 + 0.16 * math.cos((x / 0.42) * math.pi / 2)
        p.cyl((x, TOP + (0.22 if 1 < i < 5 else 0.0), 0.12), (x, TOP + h, 0.12), 0.014, "brass", 5)
    p.box((0, TOP + 0.5, 0.12), (0.92, 0.035, 0.035), "brass", 0.0)
    p.box((0, TOP + 0.22, 0.12), (0.46, 0.03, 0.03), "brass", 0.0)
    p.box((0, TOP + 0.008, 0.5), (0.56, 0.016, 0.4), "leather", 0.0)
    # The shard case: shards bedded in cloth.
    p.box((1.05, TOP + 0.06, 0.4), (0.96, 0.12, 0.62), "brass", 0.02)
    p.box((1.05, TOP + 0.122, 0.4), (0.84, 0.01, 0.5), "cloth", 0.0)
    for i in range(8):
        x, z = 0.75 + (i % 4) * 0.2, 0.28 + (i // 4) * 0.24
        h = 0.16 + 0.09 * ((i * 5) % 4) / 3.0
        p.cyl((x, TOP + 0.12, z), (x + 0.02, TOP + 0.14 + h, z - 0.02), 0.055, "crystal", 6, r2=0.0)
    # The scales.
    p.cyl((-0.98, TOP, 0.36), (-0.98, TOP + 0.05, 0.36), 0.13, "brass", 10)
    p.cyl((-0.98, TOP + 0.05, 0.36), (-0.98, TOP + 0.5, 0.36), 0.02, "brass", 6)
    p.box((-0.98, TOP + 0.48, 0.36), (0.62, 0.03, 0.03), "brass", 0.0, rot=(0, 0, 6))
    for s, dy in ((-1, -0.03), (1, 0.03)):
        x = -0.98 + s * 0.3
        p.cyl((x, TOP + 0.2 + dy, 0.36), (x, TOP + 0.47 + dy, 0.36), 0.008, "brass", 4)
        p.cyl((x, TOP + 0.15 + dy, 0.36), (x, TOP + 0.2 + dy, 0.36), 0.07, "brass", 10, r2=0.14)
    p.cyl((-1.28, TOP + 0.16, 0.36), (-1.28, TOP + 0.36, 0.36), 0.05, "crystal", 5, r2=0.0)


def stall_curio(p):
    """Curio Trader: a round tent of striped panels on a mast, lanterns at its rim, crowded shelves, and
    a counter heaped with finds: jars, an astrolabe (curio_orb turns in it), books, a small chest."""
    w = 2.6
    _deck(p, w)
    _counter(p, w)
    c = Vector((0, 0, -0.72))
    n, r0, y0, y1, sq = 12, 1.62, 2.45, 3.5, 0.62   # sq: flattened front to back, to stay over the stall

    def rim(i, k, y):
        a = 2 * math.pi * i / n
        return c + Vector((math.cos(a) * r0 * k, y, math.sin(a) * r0 * k * sq))
    for i in range(n):
        slot = "cloth" if i % 2 == 0 else "canvas"
        e0, e1 = rim(i, 1.0, y0), rim(i + 1, 1.0, y0)
        m0, m1 = rim(i, 0.42, y0 + 0.42), rim(i + 1, 0.42, y0 + 0.42)
        _sheet(p, [e0, e1, m1, m0], slot)
        _sheet(p, [m0, m1, c + Vector((0, y1, 0))], slot)
        # Its scallop, leaning out a little.
        out = 1.05
        _sheet(p, [e0, rim(i, out, y0 - 0.16), rim(i + 0.5, out, y0 - 0.28), rim(i + 1, out, y0 - 0.16), e1], slot)
    p.cyl(c + Vector((0, 0.12, 0)), c + Vector((0, y1 + 0.3, 0)), 0.05, "wood", 8)
    p.cyl(c + Vector((0, y1 + 0.3, 0)), c + Vector((0, y1 + 0.5, 0)), 0.09, "lamp", 6, r2=0.0)
    p.cyl(c + Vector((0, y1 + 0.3, 0)), c + Vector((0, y1 + 0.2, 0)), 0.09, "lamp", 6, r2=0.0)
    for s in (-1, 1):
        p.cyl((s * 1.4, 0.12, -1.2), (s * 1.3, 2.5, -1.05), 0.04, "wood", 6)
        p.cyl((s * 1.42, 0.12, -0.2), (s * 1.3, 2.5, -0.38), 0.04, "wood", 6)
        _lantern(p, s * 1.28, 1.9, -0.12, 0.1)
        _lantern(p, s * 0.5, 1.9, 0.16, 0.085)
    # Shelves at the back, crowded.
    for y in (0.7, 1.2, 1.7):
        p.box((0, y, -1.2), (2.5, 0.05, 0.32), "wood", 0.01)
        for i in range(7):
            x = -1.08 + i * 0.36
            k = (i * 3 + int(y * 10)) % 5
            h = 0.16 + 0.05 * k
            if k % 2:
                p.box((x, y + h / 2 + 0.02, -1.18), (0.18, h, 0.2), ("leather", "brass", "cloth")[k % 3], 0.015)
            else:
                p.cyl((x, y + 0.02, -1.18), (x, y + h, -1.18), 0.085, ("crystal", "plate", "stone")[k % 3], 7, r2=0.05)
    # The counter: a fringed runner and the finds.
    p.box((0, TOP + 0.006, 0.36), (0.9, 0.012, 1.0), "cloth", 0.0)
    for s in (-1, 1):
        p.box((s * 0.41, TOP + 0.01, 0.36), (0.05, 0.014, 1.0), "brass", 0.0)
    p.cyl((0, TOP, 0.4), (0, TOP + 0.08, 0.4), 0.17, "wood", 10, r2=0.1)
    p.ring((0, TOP + 0.36, 0.4), 0.27, 0.03, 0.04, "brass", 20)
    for i, (x, z, r, h) in enumerate(((-1.12, 0.2, 0.1, 0.28), (-0.9, 0.38, 0.08, 0.2), (-1.14, 0.56, 0.09, 0.22))):
        p.cyl((x, TOP, z), (x, TOP + h, z), r, ("crystal", "lamp", "plate")[i], 8)
        p.cyl((x, TOP + h, z), (x, TOP + h + 0.04, z), r * 0.8, "brass", 8)
    for i in range(4):
        p.box((-0.64, TOP + 0.03 + i * 0.055, 0.26), (0.26, 0.05, 0.34), ("leather", "cloth", "brass", "leather")[i],
              0.008, rot=(0, (12, -9, 20, 4)[i], 0))
    p.box((0.86, TOP + 0.1, 0.3), (0.5, 0.2, 0.34), "wood", 0.02)
    p.cyl((0.61, TOP + 0.2, 0.3), (1.11, TOP + 0.2, 0.3), 0.165, "wood", 10)
    for x in (0.66, 0.86, 1.06):
        p.cyl((x - 0.02, TOP + 0.2, 0.3), (x + 0.02, TOP + 0.2, 0.3), 0.175, "brass", 10)
    p.box((0.86, TOP + 0.17, 0.48), (0.1, 0.12, 0.03), "lamp", 0.0)
    for i in range(7):   # spilled coins
        x, z = 0.78 + math.cos(i * 2.4) * 0.05 * i, 0.68 + math.sin(i * 2.4) * 0.02 * i
        p.cyl((x, TOP, z), (x, TOP + 0.02 + 0.01 * (i % 3), z), 0.045, "brass", 8)


# --- Moving pieces (the game turns them: Vendor.MOVING). Origin = the point they turn about. ----

def disk_holo(p):
    p.cyl((0, -0.015, 0), (0, 0.015, 0), 0.26, "lamp", 20)
    p.ring((0, 0.0, 0), 0.26, 0.04, 0.05, "brass", 20, axis="y")
    for a in (0, 120, 240):
        p.ring((0, 0.018, 0), 0.17, 0.05, 0.01, "dark", 24, a0=a, a1=a + 70, axis="y")
    p.cyl((0, -0.03, 0), (0, 0.03, 0), 0.05, "trim", 8)


def shrine_crystal(p):
    p.cyl((0, 0, 0), (0, 0.78, 0), 0.3, "crystal", 6, r2=0.0)
    p.cyl((0, 0, 0), (0, -0.42, 0), 0.3, "crystal", 6, r2=0.0)
    p.ring((0, 0, 0), 0.46, 0.035, 0.05, "brass", 24, axis="y")
    for i in range(4):
        t = math.radians(90 * i + 45)
        a = Vector((math.cos(t) * 0.62, 0.05, math.sin(t) * 0.62))
        p.cyl(a, a + Vector((0, 0.2, 0)), 0.06, "crystal", 5, r2=0.0)
        p.cyl(a, a - Vector((0, 0.12, 0)), 0.06, "crystal", 5, r2=0.0)


def mode_halo(p):
    for i in range(6):
        p.ring((0, 0, 0), 0.82, 0.09, 0.05, "brass", 36, a0=i * 60 + 5, a1=i * 60 + 55, axis="y")
        t = math.radians(i * 60)
        p.box((math.cos(t) * 0.82, 0, math.sin(t) * 0.82), (0.1, 0.1, 0.1), "lamp", 0.0, rot=(45, -i * 60, 45))


def vault_wheel(p):
    p.cyl((0, 0, -0.04), (0, 0, 0.1), 0.13, "brass", 12)
    p.cyl((0, 0, 0.1), (0, 0, 0.13), 0.07, "glow", 8)
    p.ring((0, 0, 0.05), 0.44, 0.06, 0.06, "brass", 24)
    for a in range(0, 180, 60):
        t = math.radians(a)
        d = Vector((math.cos(t), math.sin(t), 0)) * 0.54
        p.cyl(-d + Vector((0, 0, 0.05)), d + Vector((0, 0, 0.05)), 0.028, "trim", 6)


def curio_orb(p):
    p.cyl((0, -0.13, 0), (0, 0.0, 0), 0.07, "lamp", 8, r2=0.15)
    p.cyl((0, 0.0, 0), (0, 0.13, 0), 0.15, "lamp", 8, r2=0.07)
    p.ring((0, 0, 0), 0.21, 0.02, 0.03, "brass", 18, axis="y")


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
    holo_frame, holo_rail, stall_disk_shop, stall_chip_shop, stall_armory, stall_arms_dealer, stall_forge,
    stall_evolution, stall_modes, stall_shardkeeper, stall_curio, disk_holo, shrine_crystal,
    mode_halo, vault_wheel, curio_orb, portal_ring, chest_body, chest_lid)}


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
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
