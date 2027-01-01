"""Rough mock armor, fitted per form. Coordinates are Godot's (x right, y up, z back)."""
import math, sys, os
import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

REPO = "/home/user/DW-"
OUT = os.path.dirname(os.path.abspath(__file__)) + "/out"
SLOTS = ["metal", "edge", "grip", "glow", "accent"]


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


class Body:
    def __init__(self, form):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath="%s/art/creatures/%s.glb" % (REPO, form))
        verts, polys, arms = [], [], {1: [], -1: []}
        for o in bpy.data.objects:
            if o.type != "MESH":
                continue
            ws = [o.matrix_world @ v.co for v in o.data.vertices]
            gs = [Vector((v.x, v.z, -v.y)) for v in ws]
            if o.name in ("Hips__body", "Hips__mane"):
                off = len(verts)
                verts += gs
                polys += [[off + i for i in p.vertices] for p in o.data.polygons]
            if o.name in ("Arm0__arm", "Arm1__arm"):
                side = 1 if sum(v.x for v in gs) > 0 else -1
                arms[side] = gs
        self.verts = verts
        self.bvh = BVHTree.FromPolygons(verts, polys)
        a = arms[1]
        self.arm_top = max(v.y for v in a)
        self.arm_bot = min(v.y for v in a)
        top = [v for v in a if v.y > self.arm_top - (self.arm_top - self.arm_bot) * 0.25]
        xs = [v.x for v in top]
        zs = [v.z for v in top]
        self.sx = (min(xs) + max(xs)) / 2
        self.sz = (min(zs) + max(zs)) / 2
        self.sw = (max(xs) - min(xs)) / 2
        self.S = self.arm_top - self.arm_top * 0.035   # shoulder height
        self.H = self.arm_top                          # the form's unit of size
        self.k = max(0.75, self.sw / 0.115)
        self.k = min(self.k, 2.2)
        bpy.ops.wm.read_factory_settings(use_empty=True)

    def zc(self, y):
        zs = [v.z for v in self.verts if abs(v.y - y) < 0.05]
        return (min(zs) + max(zs)) / 2 if zs else 0.0

    def radius(self, th, y, zc):
        d = Vector((math.sin(th), 0, math.cos(th)))
        o = Vector((0, y, zc))
        hit = self.bvh.ray_cast(o + d * 3.0, -d, 3.0)
        return 3.0 - hit[3] if hit[0] is not None else 0.06


class Mesh:
    def __init__(self, body):
        self.b = body
        self.bm = bmesh.new()

    def face(self, pts, slot):
        try:
            f = self.bm.faces.new(pts)
        except ValueError:
            return
        f.material_index = SLOTS.index(slot)
        f.smooth = True

    def grid(self, rows, slot, closed=False):
        vs = [[self.bm.verts.new(p) for p in r] for r in rows]
        n = len(vs[0])
        for i in range(len(vs) - 1):
            for j in range(n if closed else n - 1):
                k = (j + 1) % n
                self.face((vs[i][j], vs[i][k], vs[i + 1][k], vs[i + 1][j]), slot)
        return vs

    def solid(self, outer, inner, slot, rim="grip", pipe="edge", pr=0.008):
        """Two same-sized point grids closed into a slab, with a piping round its border."""
        self.grid(outer, slot)
        self.grid(inner, rim)
        def border(g):
            return [g[0][j] for j in range(len(g[0]))] + [g[i][-1] for i in range(1, len(g))] + \
                   [g[-1][j] for j in range(len(g[0]) - 2, -1, -1)] + [g[i][0] for i in range(len(g) - 2, 0, -1)]
        bo, bi = border(outer), border(inner)
        self.grid([bo, bi], rim, closed=True)
        if pipe:
            self.tube(bo, pr * self.b.k, pipe, closed=True)

    def tube(self, path, r, slot, closed=False, segs=5, taper=False):
        pts = []
        for p in path:
            p = Vector(p)
            if not pts or (p - pts[-1]).length > 0.004:
                pts.append(p)
        n = len(pts)
        rings = []
        nrm = None
        for i in range(n):
            a = pts[i - 1] if (closed or i > 0) else pts[i]
            c = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
            t = (c - a)
            t = t.normalized() if t.length > 1e-6 else Vector((0, 0, 1))
            if nrm is None:
                nrm = t.orthogonal()
            nrm = (nrm - t * nrm.dot(t)).normalized()
            bi = t.cross(nrm)
            rr = r * (math.sin(math.pi * (0.08 + 0.84 * i / (n - 1))) ** 0.6 if taper else 1.0)
            rings.append([pts[i] + (nrm * math.cos(2 * math.pi * k / segs) + bi * math.sin(2 * math.pi * k / segs)) * rr
                          for k in range(segs)])
        if closed:
            rings.append(rings[0])
        self.grid(rings, slot, closed=True)

    # --- fitted to the torso: (theta degrees from the back toward +x, height) ---
    def wrap_points(self, top, bot, off, bulge, nu=28, nv=7):
        t = cr(top, nu)
        o = cr(bot, nu)
        grid = [[(t[i][0] + (o[i][0] - t[i][0]) * j / (nv - 1), t[i][1] + (o[i][1] - t[i][1]) * j / (nv - 1))
                 for i in range(nu)] for j in range(nv)]
        zc = self.b.zc(sum(p[1] for r in grid for p in r) / (nu * nv))
        R = [[self.b.radius(math.radians(a), y, zc) for a, y in r] for r in grid]
        raw = [r[:] for r in R]
        for _ in range(8):
            R = [[max(raw[j][i] * 0.97, (R[j][i] * 2 + R[max(j - 1, 0)][i] + R[min(j + 1, nv - 1)][i] +
                  R[j][max(i - 1, 0)] + R[j][min(i + 1, nu - 1)]) / 6) for i in range(nu)] for j in range(nv)]
        def at(j, i, extra):
            a, y = grid[j][i]
            th = math.radians(a)
            r = R[j][i] + off + extra + bulge * math.sin(math.pi * j / (nv - 1))
            return Vector((math.sin(th) * r, y, zc + math.cos(th) * r))
        return at, nu, nv

    def shell(self, top, bot, off=0.028, bulge=0.012, thick=0.022, slot="metal", pipe="edge", pr=0.008):
        at, nu, nv = self.wrap_points(top, bot, off, bulge)
        self.solid([[at(j, i, 0) for i in range(nu)] for j in range(nv)],
                   [[at(j, i, -thick) for i in range(nu)] for j in range(nv)], slot, pipe=pipe, pr=pr)

    def line(self, top, bot, v, off=0.028, bulge=0.012, r=0.009, slot="glow", u0=0.06, u1=0.94):
        """A light line on a shell, at fraction v between its edges."""
        at, nu, nv = self.wrap_points(top, bot, off + 0.006, bulge)
        j = v * (nv - 1)
        a, f = int(j), j - int(j)
        b = min(a + 1, nv - 1)
        self.tube([at(a, i, 0).lerp(at(b, i, 0), f) for i in range(int(u0 * nu), int(u1 * nu))], r * self.b.k, slot, taper=True)

    # --- domes: arcs lofted front to back. station = (z, x, y, radius, a0, a1); angle 0 up, +90 outward ---
    def dome_points(self, side, stations, thick, nu=22, nv=10):
        st = cr(stations, nu)
        def pt(s, j, dr):
            z, x, y, r, a0, a1 = s
            a = math.radians(a0 + (a1 - a0) * j / (nv - 1))
            r = max(r, 0.004) - dr
            return Vector((side * (x + math.sin(a) * r), y + math.cos(a) * r, z))
        return ([[pt(s, j, 0) for j in range(nv)] for s in st], [[pt(s, j, thick) for j in range(nv)] for s in st])

    def dome(self, side, stations, thick=0.018, slot="metal", pipe="edge", pr=0.008):
        o, i = self.dome_points(side, stations, thick)
        self.solid(o, i, slot, pipe=pipe, pr=pr)

    def dome_line(self, side, stations, v, r=0.009, slot="glow"):
        o, _ = self.dome_points(side, stations, -0.008)
        j = v * (len(o[0]) - 1)
        a, f = int(j), j - int(j)
        b = min(a + 1, len(o[0]) - 1)
        self.tube([row[a].lerp(row[b], f) for row in o[1:-1]], r * self.b.k, slot, taper=True)

    # --- free blades: a lens-section ribbon along a spine ---
    def blade(self, ctrl, widths, up=(0, 1, 0), t=0.014, slot="metal", line=0.0, edge=True, n=24):
        pts = [Vector(p) for p in cr(ctrl, n)]
        ws = [w[0] for w in cr([(w, 0) for w in widths], n)]
        up = Vector(up).normalized()
        rings, lead, trail, mid = [], [], [], []
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            s = d.cross(up).normalized()
            u = s.cross(d).normalized()
            w = max(ws[i], 0.002)
            tk = t * min(1.0, w / 0.03) * self.b.k
            rings.append([p + s * w, p + s * w * 0.4 + u * tk, p - s * w * 0.4 + u * tk, p - s * w,
                          p - s * w * 0.4 - u * tk, p + s * w * 0.4 - u * tk])
            lead.append(p + s * w)
            trail.append(p - s * w)
            mid.append(p + u * (tk + 0.004))
        self.grid(rings, slot, closed=True)
        if edge:
            self.tube(lead, 0.007 * self.b.k, "edge", taper=True)
            self.tube(trail, 0.007 * self.b.k, "edge", taper=True)
        if line:
            self.tube(mid[2:int(n * line)], 0.008 * self.b.k, "glow", taper=True)

    def export(self, name):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        for v in self.bm.verts:
            v.co = Vector((v.co.x, -v.co.z, v.co.y))
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        for s in SLOTS:
            me.materials.append(bpy.data.materials.get(s) or bpy.data.materials.new(s))
        me.set_sharp_from_angle(angle=math.radians(40))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return sum(len(p.vertices) - 2 for p in me.polygons)


exec(open(os.path.dirname(os.path.abspath(__file__)) + "/designs.py").read())

if __name__ == "__main__":
    forms = sys.argv[1].split(",")
    dirs = sys.argv[2].split(",")
    for form in forms:
        body = Body(form)
        for d in dirs:
            for top in (False, True):
                bpy.ops.wm.read_factory_settings(use_empty=True)
                tris = []
                for part, fn in zip(("core", "board"), DESIGNS[d]):
                    m = Mesh(body)
                    fn(m, body, top)
                    tris.append(m.export(part))
                bpy.ops.export_scene.gltf(filepath="%s/%s_%s_%d.glb" % (OUT, d, form, top), export_format="GLB",
                                          export_yup=True, export_animations=False)
                print("TRIS", form, d, int(top), tris)
