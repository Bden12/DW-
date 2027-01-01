"""Shared by build_armor_cores.py and build_armor_boards.py (docs/art/armor.md, "Carapace"): one armor family is
one glb of named PARTS, each built like a weapon (build_weapons.Weapon: slots, `tier`, `shape`, `plate`, `lathe`,
`tube`) plus the carapace primitives here: domed pauldron lames and shells ray-fitted to a form's own body.

Parts, and the space each is modelled in (Godot's: -z forward, +y up, metres):
    shoulder, cap, mark_l, mark_r   "pad space": the RIGHT shoulder's pivot at the origin, +x outward, at the size of a
                                    0.115 m wide upper arm. The game scales it by the form (ArmorShapes.FIT) and mirrors
                                    it. `shoulder` rides the torso (ArmorRoll), `cap` rides the arm.
    chest__<form>                   the hips joint: the collar yoke, fitted to that form
    back__<form>, mark__<form>      the hips joint: the board, fitted to that form's back
A part name without a form suffix is shared by every form. `python armor_kit.py` prints ArmorShapes.FIT.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402, I001 (bpy first: it makes bmesh importable)
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

import build_weapons as bw  # noqa: E402
import build_props as bp  # noqa: E402

OUT = os.path.join(bw.REPO, "art", "armor")
SRC = os.path.join(OUT, "src")
FORMS = ["cindrel", "pyrefang", "magmaul", "flarelock", "ashveil"]
UPPER_ARM_HALF = 0.115


def cr(ctrl, n):
    """Catmull-Rom through tuples, n samples."""
    m = len(ctrl)
    out = []
    for i in range(n):
        t = i / (n - 1) * (m - 1)
        k = min(int(t), m - 2)
        f = t - k
        p = [ctrl[max(k - 1, 0)], ctrl[k], ctrl[k + 1], ctrl[min(k + 2, m - 1)]]
        out.append(tuple(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
                         for a, b, c, d in zip(*p)))
    return out


# --- The forms' bodies ----------------------------------------------------------------------------

class Body:
    """One creature form, read from its glb: where its shoulders are and how far out its body reaches."""

    def __init__(self, form):
        self.form = form
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(bw.REPO, "art", "creatures", form + ".glb"))

        def godot(v):
            return Vector((v.x, v.z, -v.y))
        verts, polys, arm, joints = [], [], [], {}
        for o in bpy.data.objects:
            if o.type == "ARMATURE":
                for b in o.data.bones:
                    joints[b.name] = godot(o.matrix_world @ b.head_local)
            if o.type != "MESH":
                continue
            gs = [godot(o.matrix_world @ v.co) for v in o.data.vertices]
            if o.name in ("Hips__body", "Hips__mane"):
                off = len(verts)
                verts += gs
                polys += [[off + i for i in p.vertices] for p in o.data.polygons]
            if o.name in ("Arm0__arm", "Arm1__arm") and sum(v.x for v in gs) > 0:
                arm = gs
        self.verts = verts
        self.bvh = BVHTree.FromPolygons(verts, polys)
        self.hips = joints["Hips"]
        self.arm = joints["Arm0"] if joints["Arm0"].x > 0 else joints["Arm1"]
        top_y = max(v.y for v in arm)
        bot_y = min(v.y for v in arm)
        top = [v for v in arm if v.y > top_y - (top_y - bot_y) * 0.25]
        xs, zs = [v.x for v in top], [v.z for v in top]
        self.sx = (min(xs) + max(xs)) / 2
        self.sz = (min(zs) + max(zs)) / 2
        self.H = top_y
        self.S = top_y * 0.965
        self.k = min(max((max(xs) - min(xs)) / 2 / UPPER_ARM_HALF, 1.08), 1.75)
        self.pad = Vector((self.sx, self.S - 0.05 * self.k, self.sz))

    def zc(self, y):
        zs = [v.z for v in self.verts if abs(v.y - y) < 0.05]
        return (min(zs) + max(zs)) / 2 if zs else 0.0

    def radius(self, th, y, zc):
        d = Vector((math.sin(th), 0, math.cos(th)))
        o = Vector((0, y, zc))
        hit = self.bvh.ray_cast(o + d * 3.0, -d, 3.0)
        return 3.0 - hit[3] if hit[0] is not None else 0.06

    def back_z(self, y):
        zc = self.zc(y)
        return zc + self.radius(0.0, y, zc)


# --- Primitives ------------------------------------------------------------------------------------

class Piece(bw.Weapon):
    """A part: a weapon's bmesh with the carapace shapes."""

    def __init__(self, name, body=None, origin=(0, 0, 0)):
        super().__init__(name)
        self.body = body
        self.origin = Vector(origin)

    def grid(self, rows, slot, closed=False):
        vs = [[self.bm.verts.new(Vector(p) - self.origin) for p in r] for r in rows]
        n = len(vs[0])
        for i in range(len(vs) - 1):
            for j in range(n if closed else n - 1):
                k = (j + 1) % n
                self._face((vs[i][j], vs[i][k], vs[i + 1][k], vs[i + 1][j]), slot)

    def solid(self, outer, inner, slot, pipe="edge", pr=0.008, rim=None):
        """Two same-sized point grids closed into a slab, with a piping round its border."""
        rim = rim or slot   # one material, one draw
        self.grid(outer, slot)
        self.grid(inner, rim)

        def border(g):
            return [g[0][j] for j in range(len(g[0]))] + [g[i][-1] for i in range(1, len(g))] + \
                   [g[-1][j] for j in range(len(g[0]) - 2, -1, -1)] + [g[i][0] for i in range(len(g) - 2, 0, -1)]
        bo, bi = border(outer), border(inner)
        self.grid([bo, bi], rim, closed=True)
        if pipe:
            self.cord(bo, pr, pipe, closed=True)

    def cord(self, path, r, slot, closed=False, taper=False, segs=3):
        """A thin swept line (a piping or an inlay), in the same coordinates as the grids."""
        pts = []
        for p in path:
            p = Vector(p) - self.origin
            if not pts or (p - pts[-1]).length > 0.012:
                pts.append(p)
        n = len(pts)
        if n < 2:
            return
        radii = [r * (math.sin(math.pi * (0.1 + 0.8 * i / (n - 1))) ** 0.7 if taper else 1.0) for i in range(n)]
        self.tube(pts, radii, slot, segs=segs, closed=closed, cap=False)

    # domes: arcs lofted front to back. A station is (z, x, y, radius, a0, a1); angle 0 up, +90 outward.
    def dome_points(self, stations, drop, nu, nv, square):
        st = cr(stations, nu)

        def pt(s, j):
            z, x, y, r, a0, a1 = s
            a = math.radians(a0 + (a1 - a0) * j / (nv - 1))
            r = max(r, 0.006) - drop
            sn, cs = math.sin(a), math.cos(a)
            return Vector((x + math.copysign(abs(sn) ** square, sn) * r, y + math.copysign(abs(cs) ** square, cs) * r, z))
        return [[pt(s, j) for j in range(nv)] for s in st]

    def dome(self, stations, slot="metal", pipe="edge", pr=0.008, thick=0.02, square=1.0, nu=9, nv=7):
        """One smooth pauldron lame."""
        self.solid(self.dome_points(stations, 0.0, nu, nv, square), self.dome_points(stations, thick, nu, nv, square),
                   slot, pipe=pipe, pr=pr)

    def dome_line(self, stations, v, r=0.008, slot="glow", square=1.0, u0=0, u1=0):
        o = self.dome_points(stations, -0.01, 11, 13, square)
        j = int(round(v * 12))
        self.cord([row[j] for row in o[1 + u0:len(o) - 1 - u1]], r, slot, taper=True)

    # shells fitted to the torso: outlines are (degrees from the back toward +x, height) lines
    def wrap(self, top, bot, off, bulge, nu, nv):
        b = self.body
        t, o = cr(top, nu), cr(bot, nu)
        grid = [[(t[i][0] + (o[i][0] - t[i][0]) * j / (nv - 1), t[i][1] + (o[i][1] - t[i][1]) * j / (nv - 1))
                 for i in range(nu)] for j in range(nv)]
        zc = b.zc(sum(p[1] for r in grid for p in r) / (nu * nv))
        rad = [[b.radius(math.radians(a), y, zc) for a, y in r] for r in grid]
        raw = [r[:] for r in rad]
        for _ in range(8):   # fur's bumps smoothed away, never inside them
            rad = [[max(raw[j][i] * 0.97, (rad[j][i] * 2 + rad[max(j - 1, 0)][i] + rad[min(j + 1, nv - 1)][i] +
                    rad[j][max(i - 1, 0)] + rad[j][min(i + 1, nu - 1)]) / 6) for i in range(nu)] for j in range(nv)]

        def at(j, i, extra):
            a, y = grid[j][i]
            th = math.radians(a)
            r = rad[j][i] + off + extra + bulge * math.sin(math.pi * j / (nv - 1))
            return Vector((math.sin(th) * r, y, zc + math.cos(th) * r))
        return at

    def shell(self, top, bot, off=0.026, bulge=0.014, thick=0.022, slot="metal", pipe="edge", pr=0.008, nu=17, nv=5):
        at = self.wrap(top, bot, off, bulge, nu, nv)
        self.solid([[at(j, i, 0) for i in range(nu)] for j in range(nv)],
                   [[at(j, i, -thick) for i in range(nu)] for j in range(nv)], slot, pipe=pipe, pr=pr)

    def shell_line(self, top, bot, v, off=0.026, bulge=0.014, r=0.006, slot="glow", u0=0.1, u1=0.9):
        """An inlay line on a shell, a fraction v of the way from its top edge to its bottom one."""
        at = self.wrap(top, bot, off + 0.007, bulge, 17, 5)
        j = v * 4
        a, f = int(j), j - int(j)
        b = min(a + 1, 4)
        self.cord([at(a, i, 0).lerp(at(b, i, 0), f) for i in range(int(u0 * 16), int(u1 * 16) + 1)], r, slot, taper=True)

    def build(self, location=(0, 0, 0)):
        ob = super().build()
        ob.data.set_sharp_from_angle(angle=math.radians(48))
        return ob


def both(ctrl):
    """A centred outline given for the right half (from the spine out), mirrored to run left to right."""
    return [(-a, y) for a, y in ctrl[:0:-1]] + ctrl


# --- Building a family -----------------------------------------------------------------------------

class Armor:
    """The parts of one family, in the order they were first asked for."""

    def __init__(self, name, bodies):
        self.name = name
        self.bodies = bodies
        self.parts = {}

    def part(self, name, form=None):
        key = name + ("__" + form if form else "")
        if key not in self.parts:
            body = self.bodies.get(form)
            self.parts[key] = Piece(key, body, body.hips if body else (0, 0, 0))
        return self.parts[key]


def read_bodies():
    return {f: Body(f) for f in FORMS}


def build(fid, builder, bodies):
    """Builds one family to art/armor/<fid>.glb; returns the triangles Cindrel shows at each grade (all parts together,
    the shoulder and cap counted twice)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    a = Armor(fid, bodies)
    builder(a)
    tris = [0] * (bw.OMEGA + 1)
    for name, w in a.parts.items():
        ob = w.build()
        part, _, form = name.partition("__")
        if part.startswith("mark") or form not in ("", "cindrel"):   # Deep gear's mark is outside the budget
            continue
        for g, n in enumerate(bw.shown_tris(ob)):
            tris[g] += n * (2 if part in ("shoulder", "cap") else 1)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()   # Godot must not import the .blend files
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fid + ".glb"), export_format="GLB",
                              export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, fid + ".blend"), compress=True)
    return tris


def main(builders, ids, budget):
    bodies = read_bodies()
    over = []
    for fid in ids or list(builders):
        tris = build(fid, builders[fid], bodies)
        mark = "" if max(tris) <= budget else "  OVER BUDGET %d" % budget
        print("%s: %d triangles at most (Alpha to Omega: %s)%s" % (fid, max(tris), " ".join(map(str, tris)), mark))
        if mark:
            over.append(fid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    for f, b in read_bodies().items():
        p, c = b.pad - b.hips, b.pad - b.arm
        print('\t&"%s": {"k": %.2f, "pad": Vector3(%.3f, %.3f, %.3f), "cap": Vector3(%.3f, %.3f, %.3f)},' % (f, b.k, *p, *c))
