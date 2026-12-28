"""Hero modelling kit: smooth sculpted parts with a painted coat, for the starter creature (step 483).

Everything is made here from maths: shapes come from kit.py's signed distance functions, and the coat is
painted by this script into one texture, texel by texel, from the same shapes (marks with tufted fur edges,
fur strokes that follow a flow direction, contact shade). No outside mesh, picture or texture is read.

A part = Sculpt (its form) + marks (its colours) + flow (which way its fur runs). Godot space, metres,
+y up, forward is -z. Runs inside Blender: see cindrel_takes.py.
"""
import math
import time

import bpy
import numpy as np

from kit import Shape, Sculpt, blob, limb, snap, to_blender, vnoise, _rot

T0 = time.time()
# --- small maths ------------------------------------------------------------------------------


def col(h):
    """"ff8800" -> sRGB 0-1."""
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)
    return a + (b - a) * (t[:, None] if t.ndim == 1 else t)


def ramp(t, stops):
    """Colour ramp: stops = [(position, colour), ...]."""
    xs = [s[0] for s in stops]
    return np.stack([np.interp(t, xs, [s[1][k] for s in stops]) for k in range(3)], axis=1)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def leg_joints(K, C):
    """The bones below the hip, right then left: the shin from the knee, the foot from the ankle (or a grown fox's hock)."""
    return [(f"{b}{i}", f"{up}{i}", (q[0] * s, q[1], q[2])) for i, s in enumerate((1, -1)) for b, up, q in (("Shin", "Leg", K), ("Foot", "Shin", C))]


def fore_joints(E):
    """The bones below the elbow, right then left. E: the elbow of the right arm."""
    return [(f"Fore{i}", f"Arm{i}", (E[0] * s, E[1], E[2])) for i, s in enumerate((1, -1))]


def arm_weights(p, i, t, S, E, W, elbow):
    """One arm's weights. t: how much of each point is the arm's, not the body's; S E W: shoulder, elbow and wrist of this arm;
    elbow: how far either side of the joint the skin bends."""
    S, E, W = (np.array(q, float) for q in (S, E, W))
    f = smooth(-elbow, elbow, (p - E) @ unit(unit(E - S) + unit(W - E))) * t
    return {f"Arm{i}": t - f, f"Fore{i}": f, "Hips": 1 - t}


def leg_weights(w, p, H, K, C, A, knee, hock):
    """Shares each leg's weight out along it: thigh, shin, foot. H K C A: hip, knee, hock and ankle of the right leg (the
    points its shape was drawn through); knee, hock: how far either side of a joint the skin bends."""
    H, K, C, A = (np.array(q, float) for q in (H, K, C, A))
    q = np.abs(p * (1, 0, 0)) + p * (0, 1, 1)      # both legs measured on the right one
    a, b, c = unit(K - H), unit(C - K), unit(A - C)
    shin = smooth(-knee, knee, (q - K) @ unit(a + b))
    foot = smooth(-hock, hock, (q - C) @ unit(b + c)) * shin
    for i in (0, 1):
        g = w[f"Leg{i}"]
        w[f"Leg{i}"], w[f"Shin{i}"], w[f"Foot{i}"] = g * (1 - shin), g * (shin - foot), g * foot
    return w


def spline(pts, n):
    """Catmull-Rom through pts (any width of rows), n samples."""
    p = np.asarray(pts, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for t in np.linspace(0, len(p) - 3 - 1e-9, n):
        i = int(t)
        f = t - i
        a, b, c, d = p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


# --- extra shapes ------------------------------------------------------------------------------

def tube(rows, n=14, blend=0.0):
    """A smooth tube through rows of (x, y, z, radius): tails, arms, curled tufts, flame tongues."""
    s = spline(rows, n)
    s[:, 3] = np.maximum(s[:, 3], 0.0008)
    a, b = s[:-1, :3], s[1:, :3]
    ra, rb = s[:-1, 3], s[1:, 3]

    def fn(p):
        d = np.full(len(p), 9.0)
        for i in range(len(a)):
            ba = b[i] - a[i]
            pa = p - a[i]
            h = np.clip(pa @ ba / max(ba @ ba, 1e-12), 0, 1)
            e = np.sqrt(((pa - h[:, None] * ba) ** 2).sum(1)) - (ra[i] + (rb[i] - ra[i]) * h)
            d = np.minimum(d, e)
        return d
    r = s[:, 3].max()
    out = Shape(fn, s[:, :3].min(0) - r, s[:, :3].max(0) + r)
    out.costly = True
    out.path = s
    return out


def lock(base, end, r, bend=(0, 0, 0), n=8, belly=0.35):
    """A lock of fur: a soft tuft that swells a little, bends and ends in a point."""
    a, b, k = np.array(base, float), np.array(end, float), np.array(bend, float)
    rows = [np.append(a, r * 0.86), np.append(a + (b - a) * belly + k * 0.75, r),
            np.append(a + (b - a) * 0.72 + k * 0.8, r * 0.52), np.append(b, r * 0.03)]
    return tube(rows, n)


def flat(shape, c, axis, squash):
    """Presses a shape flat along `axis` through c (squash < 1)."""
    ax = unit(np.array(axis, float))
    c = np.array(c, float)
    k = 1 / squash - 1
    big = np.maximum(np.abs(shape.lo - c), np.abs(shape.hi - c)).max()

    def fn(p):
        q = p - c
        q = q + np.outer(q @ ax, ax) * k + c
        return shape(q) * squash ** 0.35
    out = Shape(fn, np.maximum(shape.lo, c - big), np.minimum(shape.hi, c + big))
    out.costly = True
    return out


class Ear:
    """A cupped leaf-shaped ear. base and tip are points, face the way the open side looks."""

    def __init__(self, base, tip, face, width, thick=0.02, cup=0.05, bend=0.0,
                 prof=((-0.25, 0.7), (0.0, 0.86), (0.25, 1.0), (0.5, 0.86), (0.75, 0.5), (0.92, 0.19), (1.0, 0.04), (1.1, 0.0))):
        self.a = np.array(base, float)
        b = np.array(tip, float)
        self.L = float(np.linalg.norm(b - self.a))
        self.y = unit(b - self.a)
        f = np.array(face, float)
        self.z = unit(f - self.y * (f @ self.y))       # towards the open side
        self.x = np.cross(self.y, self.z)
        self.w, self.t, self.cup, self.bend = width, thick, cup, bend
        q = spline(prof, 60)
        self.pu, self.pw = q[:, 0], np.maximum(q[:, 1], 0.02)

    def local(self, p):
        """(across -1..1 of the half width, along 0..1, depth in metres towards the open side)."""
        q = p - self.a
        u = q @ self.y / self.L
        x = q @ self.x
        w = self.w * np.interp(u, self.pu, self.pw)
        z = q @ self.z - self.bend * np.clip(u, 0, 1.2) ** 2 - self.cup * np.clip(np.abs(x) / self.w, 0, 1.3) ** 2 + self.cup * 0.4
        return x / w, u, z

    def shape(self):
        def raw(p):
            x, u, z = self.local(p)
            w = self.w * np.interp(u, self.pu, self.pw)
            t = self.t * (0.45 + 0.55 * np.clip(1 - u, 0, 1))
            k = np.sqrt((x ** 2) + (z / t) ** 2)
            d = (k - 1) * np.minimum(w, t)
            return np.maximum(d, np.maximum((u - 1.02) * self.L, (-0.22 - u) * self.L))

        def fn(p):
            d = raw(p)
            e = 0.003
            g = np.stack([raw(p + o) - raw(p - o) for o in np.eye(3) * e], axis=1) / (2 * e)
            return d / np.maximum(np.linalg.norm(g, axis=1), 0.6)
        c = np.stack([self.a - self.y * self.L * 0.25, self.a + self.y * self.L * 1.05 + self.z * self.bend])
        m = self.w * 1.3
        out = Shape(fn, c.min(0) - m, c.max(0) + m)
        out.costly = True
        return out


class Eye:
    """A big painted eye: an egg-shaped ball set in the face, looking along `look`, with lids to sculpt over it."""

    def __init__(self, pos, radii, look, roll=0.0):
        self.c = np.array(pos, float)
        self.r = np.array(radii, float)
        z = unit(np.array(look, float))
        x = unit(np.cross(np.array([0, 1.0, 0]), z))      # viewer's side to side
        y = np.cross(z, x)
        a = math.radians(roll)
        self.x, self.y, self.z = x * math.cos(a) + y * math.sin(a), y * math.cos(a) - x * math.sin(a), z

    def local(self, p):
        q = p - self.c
        return q @ self.x, q @ self.y, q @ self.z

    def ball(self, grow=0.0):
        r = self.r + grow
        big = r.max()

        def fn(p):
            q = np.stack(self.local(p), axis=1)
            k0 = np.linalg.norm(q / r, axis=1)
            k1 = np.linalg.norm(q / (r * r), axis=1)
            return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
        return Shape(fn, self.c - big, self.c + big)

    def lid(self, level, slope=0.0, grow=0.012, lower=False, curve=0.0):
        """The part of a slightly bigger ball above a tilted line (level in half heights, slope: + rises to +x)."""
        b = self.ball(grow)
        sg = -1.0 if lower else 1.0

        def fn(p):
            x, y, _ = self.local(p)
            cut = (level + slope * x / self.r[0] + curve * (x / self.r[0]) ** 2) * self.r[1]
            return np.maximum(b(p), sg * (cut - y))
        return Shape(fn, b.lo, b.hi)


# --- parts and painting ------------------------------------------------------------------------

class Part:
    """One smooth surface with its paint. rot/at place it in the model (a tilted head, say)."""

    def __init__(self, name, sculpt, cell, tris, base, flow=(0, -1, 0), mat="fur", rot=(0, 0, 0), at=(0, 0, 0),
                 streak=0.1, texel=1.0, shade=True):
        self.name, self.sc, self.cell, self.tris = name, sculpt, cell, tris
        self.base, self.mat, self.streak, self.texel, self.shade = base, mat, streak, texel, shade
        self.R, self.at = _rot(rot), np.array(at, float)
        self.flow = flow if callable(flow) else (lambda p, f=unit(np.array(flow, float)): np.tile(f, (len(p), 1)))
        self.marks = []
        self.group = self.weights = None     # rigged builds: which mesh it goes to, and bone weights of points
        self.ghost = False                   # casts no contact shade (a closed eyelid)
        self.scale = 1.0                     # size in the model: a grown form wears the same head smaller

    def mark(self, shape, colour, tuft=0.0, soft=0.0025, alpha=1.0, fine=None):
        """Paint inside `shape` (a Shape or any function of points). tuft: how far fur ends reach past the edge."""
        self.marks.append((shape, colour, tuft, soft, alpha, fine))
        return self

    def world(self, p):
        return p @ self.R.T * self.scale + self.at

    def local(self, p):
        return (p - self.at) @ self.R / self.scale

    # colour of surface points (part space)
    def paint(self, p, n, seed=0):
        t = self.flow(p)
        t = unit(t - n * (t * n).sum(1)[:, None])
        fine = streaks(p, t, 0.0052, 0.034, 3 + seed)
        broad = streaks(p, t, 0.015, 0.075, 11 + seed)
        c = self.base(p, n) if callable(self.base) else np.tile(self.base, (len(p), 1))
        dark = np.zeros(len(p))
        for shape, colour, tuft, soft, alpha, fn in self.marks:
            d = shape(p)
            if tuft:
                w = np.clip(0.62 * broad + 0.38 * fine, 0, 1)
                if fn:      # hair by hair instead of torn patches
                    w = 0.4 * w + 0.6 * streaks(p, t, 0.0046, 0.050, 5 + seed)
                d = d - tuft * (w ** 1.5 * 1.7 - 0.45)
            a = smooth(soft, -soft, d) * alpha
            k = colour(p, n) if callable(colour) else colour
            c = mix(c, k, a)
            dark = dark * (1 - a) + a * (np.mean(k, axis=-1) < 0.3)
        s = (0.65 * fine + 0.35 * broad - 0.5) * 2
        self.height = (s if self.streak else s * 0) * (1 + 0.4 * dark)
        amt = self.streak * (1 + 1.6 * dark)
        return np.clip(c * (1 + amt * s)[:, None] + (dark * np.clip(s, 0, 1) * 0.05 * (self.streak > 0))[:, None], 0, 1)


RELIEF = 0.0011     # metres the fur strokes stand proud, for the normal map


def have0(face):
    return face >= 0


def streaks(p, t, width, length, seed):
    """Fur strokes: fine noise smeared along the flow (0-1, contrast stretched)."""
    k = 9
    out = np.zeros(len(p))
    for s in np.linspace(-0.5, 0.5, k):
        out += vnoise((p + t * (s * length)) / width + 50.0, seed)
    out = out / k
    return np.clip((out - 0.5) * 2.6 + 0.5, 0, 1)


def mesh_part(part):
    if hasattr(part, "ready"):
        return part.ready
    sc = part.sc
    v, f, _ = sc._mesh_nets(part.cell, labels=False)
    v = snap(sc, v, part.cell)
    if len(f) > part.tris * 1.02:
        me = bpy.data.meshes.new("t")
        me.from_pydata(v.tolist(), [], f.tolist())
        ob = bpy.data.objects.new("t", me)
        bpy.context.scene.collection.objects.link(ob)
        m = ob.modifiers.new("dec", "DECIMATE")
        m.ratio = part.tris / len(f)
        m.use_collapse_triangulate = True
        out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        out.calc_loop_triangles()
        co = np.empty(len(out.vertices) * 3)
        out.vertices.foreach_get("co", co)
        tri = np.empty(len(out.loop_triangles) * 3, int)
        out.loop_triangles.foreach_get("vertices", tri)
        v, f = co.reshape(-1, 3), tri.reshape(-1, 3)
        bpy.data.objects.remove(ob)
        v = snap(sc, v, part.cell)
    e = part.cell * 0.6
    n = unit(np.stack([sc.field(v + d) - sc.field(v - d) for d in np.eye(3) * e], axis=1))
    return v, f, n


def unfold(F, uv):
    """Texture islands that fold over themselves would show each other's paint: cut them so that no two triangles share a
    place. F (n, 3) vertex indices, uv (n, 3, 2) per corner. Returns the uv with every cut piece moved off its island."""
    edges = {}
    near = [[] for _ in F]
    for t in range(len(F)):
        for k in range(3):
            i, j = k, (k + 1) % 3
            if F[t][i] > F[t][j]:
                i, j = j, i
            edges.setdefault((F[t][i], F[t][j]), []).append((t, uv[t, i], uv[t, j]))
    for sides in edges.values():
        for a in range(len(sides)):
            for b in range(a):
                if np.abs(sides[a][1] - sides[b][1]).max() < 1e-6 and np.abs(sides[a][2] - sides[b][2]).max() < 1e-6:
                    near[sides[a][0]].append(sides[b][0])
                    near[sides[b][0]].append(sides[a][0])
    mid = uv.mean(axis=1, keepdims=True)
    q = (uv - mid) * 0.97 + mid            # a little smaller, so neighbours do not count
    e = np.roll(q, -1, axis=1) - q
    axes = np.stack([-e[..., 1], e[..., 0]], axis=-1)
    lo, hi = q.min(axis=1), q.max(axis=1)
    area = np.abs(e[:, 0, 0] * e[:, 1, 1] - e[:, 0, 1] * e[:, 1, 0])

    def clash(t, on):
        c = on[((lo[on] < hi[t]) & (hi[on] > lo[t])).all(axis=1)]
        if not len(c):
            return False
        apart = np.zeros(len(c), bool)
        for k in range(3):
            m, o = q[t] @ axes[t, k], q[c] @ axes[t, k]
            apart |= (o.min(axis=1) >= m.max()) | (o.max(axis=1) <= m.min())
            m, o = axes[c, k] @ q[t].T, np.einsum("nij,nj->ni", q[c], axes[c, k])
            apart |= (o.min(axis=1) >= m.max(axis=1)) | (o.max(axis=1) <= m.min(axis=1))
        return not apart.all()
    piece = np.full(len(F), -1)
    n = 0
    for seed in np.argsort(-area):
        if piece[seed] >= 0:
            continue
        on, k = np.empty(len(F), int), 1
        on[0], piece[seed] = seed, n
        at = 0
        while at < k:
            for t in near[on[at]]:
                if piece[t] < 0 and not clash(t, on[:k]):
                    piece[t], on[k] = n, t
                    k += 1
            at += 1
        n += 1
    side = math.ceil(math.sqrt(n))
    print(f"  {n} texture pieces, none folded over itself", flush=True)
    return uv + np.stack([piece % side, piece // side], axis=1)[:, None, :] * 1.5


class Hero:
    def __init__(self):
        self.parts = []

    def add(self, part):
        self.parts.append(part)
        return part

    def field(self, p, reach=0.2):
        d = np.full(len(p), 9.0)
        for part in self.parts:
            if part.mat == "glow" or part.ghost:
                continue
            q = part.local(p)
            lo, hi = part.sc.bounds()
            gap = np.linalg.norm(np.maximum(np.maximum(lo - q, q - hi), 0), axis=1) * part.scale
            m = gap < np.minimum(d, reach)
            if m.any():
                d[m] = np.minimum(d[m], part.sc.field(q[m]) * part.scale)
        return d

    def surface(self, ground=True):
        """Meshes every part: vertices, faces, normals (model space), the part of each face, the same in part space, contact shade."""
        V, F, N, PL, own, base = [], [], [], [], [], 0
        for i, part in enumerate(self.parts):
            v, f, n = mesh_part(part)
            print(f"  {part.name}: {len(f)} triangles {time.time() - T0:.0f}s", flush=True)
            PL.append((v, n))
            V.append(part.world(v))
            N.append(n @ part.R.T)
            F.append(f + base)
            own.append(np.full(len(f), i))
            base += len(v)
        V, F, N, own = np.concatenate(V), np.concatenate(F), np.concatenate(N), np.concatenate(own)
        L, LN = np.concatenate([a for a, _ in PL]), np.concatenate([b for _, b in PL])
        # contact shade, per vertex
        ao = np.zeros(len(V))
        for h, w in ((0.015, 0.22), (0.045, 0.33), (0.11, 0.3), (0.2, 0.15)):
            d = self.field(V + N * h, 0.3)
            if ground:
                d = np.minimum(d, np.maximum((V + N * h)[:, 1], 0) + 0.02)
            ao += w * np.clip(1 - d / h, 0, 1)
        ao = np.clip(ao * 1.15, 0, 1)
        return V, F, N, own, L, LN, ao

    def build(self, path, size=2048, ground=True):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        V, F, N, own, L, LN, ao = self.surface(ground)
        me = bpy.data.meshes.new("Cindrel")
        me.from_pydata(to_blender(V).tolist(), [], F.tolist())
        mats = ["fur", "eyes", "glow"]
        for m in mats:
            me.materials.append(bpy.data.materials.new("fox_" + m))
        me.polygons.foreach_set("material_index", [mats.index(self.parts[i].mat) for i in own])
        me.shade_smooth()
        me.normals_split_custom_set_from_vertices(to_blender(N).tolist())
        ob = bpy.data.objects.new("Cindrel", me)
        bpy.context.scene.collection.objects.link(ob)
        uv = self._unwrap(ob, own)
        print(f"  unwrapped {time.time() - T0:.0f}s", flush=True)
        img, _ = self._bake(uv, F, own, L, LN, ao, size)
        im = bpy.data.images.new("cindrel_coat", size, size)
        im.pixels.foreach_set(np.concatenate([img, np.ones((size, size, 1))], axis=2).astype(np.float32).ravel())
        im.filepath_raw = path + "_coat.png"
        im.file_format = "PNG"
        im.save()
        for m, rough, emit in (("fur", 0.82, 0), ("eyes", 0.12, 0.22), ("glow", 0.8, 1.25)):
            mt = bpy.data.materials["fox_" + m]
            mt.use_nodes = True
            nt = mt.node_tree
            bsdf = nt.nodes.get("Principled BSDF")
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = im
            if m == "glow":      # light of its own: the sun must not wash the flame out
                bsdf.inputs["Base Color"].default_value = (0.02, 0.01, 0.005, 1)
            else:
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = rough
            if emit:
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = emit
        bpy.ops.export_scene.gltf(filepath=path + ".glb", export_format="GLB", export_yup=True, export_animations=False)
        print(f"{path}: {len(F)} triangles, {V[:, 1].max():.2f} m tall", flush=True)

    def _unwrap(self, ob, own):
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(80), island_margin=0.0, area_weight=0.3)
        bpy.ops.object.mode_set(mode="OBJECT")
        lay = ob.data.uv_layers.active.data
        uv = np.empty(len(lay) * 2)
        lay.foreach_get("uv", uv)
        uv = uv.reshape(-1, 3, 2)
        uv = unfold(np.array([list(q.vertices) for q in ob.data.polygons]), uv)
        # more texels where people look: scale each part's islands, then pack again
        uv *= np.array([p.texel for p in self.parts])[own][:, None, None]
        lay.foreach_set("uv", uv.ravel())
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.0025)
        bpy.ops.object.mode_set(mode="OBJECT")
        lay = ob.data.uv_layers.active.data
        uv = np.empty(len(lay) * 2)
        lay.foreach_get("uv", uv)
        return uv.reshape(-1, 3, 2)

    def _bake(self, uv, F, own, L, LN, ao, size):
        px = uv * size - 0.5
        face = np.full((size, size), -1, np.int32)
        bary = np.zeros((size, size, 3), np.float32)
        lo = np.clip(np.floor(px.min(1)).astype(int), 0, size - 1)
        hi = np.clip(np.ceil(px.max(1)).astype(int), 0, size - 1)
        for t in range(len(F)):
            a, b, c = px[t]
            den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(den) < 1e-9:
                continue
            x, y = np.meshgrid(np.arange(lo[t, 0], hi[t, 0] + 1), np.arange(lo[t, 1], hi[t, 1] + 1))
            w0 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / den
            w1 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / den
            w2 = 1 - w0 - w1
            m = (w0 > -0.02) & (w1 > -0.02) & (w2 > -0.02)
            if m.any():
                face[y[m], x[m]] = t
                bary[y[m], x[m]] = np.stack([w0[m], w1[m], w2[m]], axis=1)
        ys, xs = np.nonzero(face >= 0)
        ft, bw = face[ys, xs], bary[ys, xs][:, :, None]
        p = (L[F[ft]] * bw).sum(1)
        n = unit((LN[F[ft]] * bw).sum(1))
        sh = np.clip((ao[F[ft]] * bw[:, :, 0]).sum(1), 0, 1)     # just below 0 at a triangle's edge would turn NaN: a black speck
        out = np.zeros((len(p), 3))
        hgt = np.zeros(len(p))
        pi = own[ft]
        for i, part in enumerate(self.parts):
            idx = np.nonzero(pi == i)[0]
            for s in range(0, len(idx), 200000):
                k = idx[s:s + 200000]
                q = snap(part.sc, p[k], part.cell, 1) if part.mat != "fur" else p[k]
                c = part.paint(q, n[k])
                hgt[k] = part.height
                if part.shade:
                    a = sh[k]
                    c = c * mix(np.ones(3), np.array([0.62, 0.56, 0.62]), a ** 1.15)
                out[k] = c
        img = np.zeros((size, size, 3))
        have = face >= 0
        img[ys, xs] = out
        # fur relief: the strokes' height as a normal map, worked out in texture space inside each island
        ab, ac = L[F[:, 1]] - L[F[:, 0]], L[F[:, 2]] - L[F[:, 0]]
        area = np.linalg.norm(np.cross(ab, ac), axis=1)
        ua, ub = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
        mpt = np.sqrt(area / np.maximum(np.abs(ua[:, 0] * ub[:, 1] - ua[:, 1] * ub[:, 0]), 1e-12)) / size
        H, P = np.zeros((size, size)), np.full((size, size, 3), 9.0)
        H[ys, xs], P[ys, xs] = hgt, p
        nm = np.zeros((size, size, 3))
        nm[:, :, 2] = 1
        per = np.ones((size, size))
        per[ys, xs] = np.clip(mpt[ft], 1e-4, 0.01)
        for ax, ch in ((1, 0), (0, 1)):
            f1, b1 = np.roll(H, -1, ax), np.roll(H, 1, ax)
            near = (np.abs(np.roll(P, -1, ax) - P).max(2) < 0.008) & (np.abs(np.roll(P, 1, ax) - P).max(2) < 0.008) & have0(face)
            nm[:, :, ch] = np.where(near, -(f1 - b1) / 2 * RELIEF / per, 0)
        nm /= np.linalg.norm(nm, axis=2, keepdims=True)
        for _ in range(8):   # bleed past the seams
            acc, cnt = np.zeros_like(img), np.zeros((size, size))
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                h = np.roll(have, (dy, dx), (0, 1))
                acc += np.roll(img, (dy, dx), (0, 1)) * h[:, :, None]
                cnt += h
            new = ~have & (cnt > 0)
            img[new] = acc[new] / cnt[new][:, None]
            have |= new
        return img, nm * 0.5 + 0.5

    # --- the game's model: one skeleton, one mesh per region ------------------------------------------

    def build_rigged(self, name, joints, out_glb, out_blend, size=2048):
        """joints = [(bone, parent or "", (x, y, z)), ...] in model space. Every part needs .group (its mesh's name) and
        .weights(points) -> {bone: 0-1}. A part with .open (points) gets a shape key "blink" from open to its own form."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        V, F, N, own, L, LN, ao = self.surface()
        me = bpy.data.meshes.new("all")
        me.from_pydata(to_blender(V).tolist(), [], F.tolist())
        ob = bpy.data.objects.new("all", me)
        bpy.context.scene.collection.objects.link(ob)
        uv = self._unwrap(ob, own)
        bpy.data.objects.remove(ob)
        print(f"  unwrapped {time.time() - T0:.0f}s", flush=True)
        img, nrm = self._bake(uv, F, own, L, LN, ao, size)
        ims = {}
        for key, px, space in (("coat", img, "sRGB"), ("fur_n", nrm, "Non-Color")):
            im = ims[key] = bpy.data.images.new(f"{key}", size, size)
            im.colorspace_settings.name = space
            im.pixels.foreach_set(np.concatenate([px, np.ones((size, size, 1))], axis=2).astype(np.float32).ravel())
            im.filepath_raw = out_glb[:-4] + f"_{key}.tmp.png"
            im.file_format = "PNG"
            im.save()
            im.pack()
        mats = {m: self._material(f"fox_{m}", m, ims) for m in ("fur", "eyes", "glow")}

        arm = bpy.data.armatures.new(name)
        rig = bpy.data.objects.new(name, arm)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for b, parent, at in joints:
            e = arm.edit_bones.new(b)
            e.head = to_blender(np.array(at, float)).tolist()
            e.tail = to_blender(np.array(at, float) + (0, 0.08, 0)).tolist()
            if parent:
                e.parent = arm.edit_bones[parent]
        bpy.ops.object.mode_set(mode="OBJECT")

        groups = {}
        for i, part in enumerate(self.parts):
            groups.setdefault(part.group, []).append(i)
        total = 0
        for g, idx in groups.items():
            sel = np.isin(own, idx)
            f, fu, fo = F[sel], uv[sel], own[sel]
            used, inv = np.unique(f, return_inverse=True)
            inv = inv.reshape(-1, 3)
            who = np.zeros(len(V), int)
            who[F.ravel()] = np.repeat(own, 3)
            vp = who[used]
            m = bpy.data.meshes.new(g)
            m.from_pydata(to_blender(V[used]).tolist(), [], inv.tolist())
            kinds = sorted({self.parts[i].mat for i in idx})
            for k in kinds:
                m.materials.append(mats[k])
            m.polygons.foreach_set("material_index", [kinds.index(self.parts[i].mat) for i in fo])
            lay = m.uv_layers.new(name="UVMap")
            lay.data.foreach_set("uv", fu.ravel())
            m.shade_smooth()
            m.normals_split_custom_set_from_vertices(to_blender(N[used]).tolist())
            o = bpy.data.objects.new(g, m)
            bpy.context.scene.collection.objects.link(o)
            wt = {}
            for i in idx:
                k = np.nonzero(vp == i)[0]
                for b, w in self.parts[i].weights(V[used[k]]).items():
                    wt.setdefault(b, np.zeros(len(used)))[k] += w
            tot = np.maximum(sum(wt.values()), 1e-9)
            for b, w in wt.items():
                vg = o.vertex_groups.new(name=b)
                for j in np.nonzero(w / tot > 0.004)[0]:
                    vg.add([int(j)], float(w[j] / tot[j]), "REPLACE")
            if any(hasattr(self.parts[i], "fire") for i in idx):    # how far up the flame: the game's flame shader reads it
                at = m.color_attributes.new("Fire", "FLOAT_COLOR", "POINT")
                k = np.zeros((len(used), 4), np.float32)
                k[:, 3] = 1
                for i in idx:
                    sel2 = vp == i
                    k[sel2, 0] = self.parts[i].fire(V[used[sel2]])
                at.data.foreach_set("color", k.ravel())
                m.color_attributes.active_color = at
            if any(hasattr(self.parts[i], "open") for i in idx):
                o.shape_key_add(name="Basis")
                key = o.shape_key_add(name="blink")
                shut = V[used]
                wide = shut.copy()
                for i in idx:
                    wide[vp == i] = self.parts[i].open
                o.data.shape_keys.key_blocks["Basis"].data.foreach_set("co", to_blender(wide).astype(np.float32).ravel())
                key.data.foreach_set("co", to_blender(shut).astype(np.float32).ravel())
                m.vertices.foreach_set("co", to_blender(wide).astype(np.float32).ravel())
            o.parent = rig
            md = o.modifiers.new("rig", "ARMATURE")
            md.object = rig
            total += len(f)
            print(f"  {g}: {len(f)} triangles, bones {sorted(wt)}", flush=True)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_yup=True, export_animations=False, export_skins=True,
                                  export_morph=True, export_morph_normal=False, export_def_bones=False, export_tangents=False,
                                  export_vertex_color="ACTIVE", export_all_influences=False)
        if out_blend:
            bpy.context.preferences.filepaths.save_version = 0
            bpy.ops.wm.save_as_mainfile(filepath=out_blend, compress=True)
        import os
        for key in ims:
            os.remove(out_glb[:-4] + f"_{key}.tmp.png")
        print(f"{name}: {total} triangles, {len(groups)} meshes, {V[:, 1].max():.2f} m tall", flush=True)

    def _material(self, mname, kind, ims):
        mt = bpy.data.materials.new(mname)
        mt.use_nodes = True
        nt = mt.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = ims["coat"]
        bsdf.inputs["Roughness"].default_value = {"fur": 0.82, "eyes": 0.42, "glow": 0.8}[kind]
        if kind == "glow":
            bsdf.inputs["Base Color"].default_value = (0.02, 0.01, 0.005, 1)
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if kind != "fur":
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = {"eyes": 0.05, "glow": 1.25}[kind]
        else:
            nn = nt.nodes.new("ShaderNodeTexImage")
            nn.image = ims["fur_n"]
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(nn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        return mt
