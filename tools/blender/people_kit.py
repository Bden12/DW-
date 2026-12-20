"""Skinned people for ShardFall (step 301), run inside Blender:
    blender --background --factory-startup --python tools/blender/build_people.py -- [id ...]

Creatures are rigid parts hung on joints; a person is one soft body on a real skeleton (spine, elbows,
knees, fingers, jaw, eyelids, and spring bones for skirts, capes and hair), so it bends without gaps.

- Shapes are kit.py's signed distance shapes plus cloth (`skirt`, `cape`) and `moved`.
- `Part.add(shape, slot, k, bone)` blends a shape in and says which bone(s) carry it: a name, a
  {name: share} dict, or a function of the points. A vertex takes its weights from the shapes nearest to
  it, so joints bend smoothly by themselves. sym=True mirrors the shape and swaps R and L bones.
- Colour is baked: each slot is (sRGB colour, roughness, metallic, emission), painted per vertex with
  ambient occlusion, lighter worn edges and darker hems. Vertex colour = colour (alpha = emission),
  UV = (roughness, metallic), so a whole person is one surface with one shared material
  (scripts/visuals/person.gdshader) and one draw call.
- The .glb is written here directly: every joint's rest is a pure translation (its axes are the model's
  axes), which keeps the posing maths in PersonModel simple.

Godot coordinates throughout: x right, y up, -z forward, metres.
"""
import json
import math
import struct

import bpy
import numpy as np

from kit import Shape, _rot, ball, blob, cyl, limb, rbox, tip, torus  # noqa: F401  (re-exported)

ARM = 25.0   # degrees the arms stand away from the body in the rest pose


# --- Skeleton ---------------------------------------------------------------------------------

HEAD_SIZE, HEAD_DROP = 1.16, 0.04
HEAD_BONES = ("Head", "Jaw", "Beard", "Brow", "Hair0", "Hair1")


def skeleton(w=1.0):
    """{bone: (parent, position)} in model space. `w` widens the shoulders and hips."""
    sa, ca = math.sin(math.radians(ARM)), math.cos(math.radians(ARM))
    b = {
        "Root": (None, (0, 0, 0)),
        "Hips": ("Root", (0, 0.93, 0)),
        "Spine": ("Hips", (0, 1.02, 0.005)),
        "Chest": ("Spine", (0, 1.16, 0.01)),
        "Neck": ("Chest", (0, 1.395, 0.012)),
        "Head": ("Neck", (0, 1.475, 0.0)),
        "Jaw": ("Head", (0, 1.555, -0.03)),
        "Beard": ("Jaw", (0, 1.5, -0.095)),
        "Brow": ("Head", (0, 1.635, -0.1)),
        "Hair0": ("Head", (0, 1.62, 0.1)),
        "Hair1": ("Hair0", (0, 1.44, 0.14)),
        "SkirtF": ("Hips", (0, 0.93, -0.1)),
        "SkirtB": ("Hips", (0, 0.93, 0.1)),
        "Cape0": ("Chest", (0, 1.33, 0.1)),
        "Cape1": ("Cape0", (0, 1.03, 0.17)),
        "Cape2": ("Cape1", (0, 0.72, 0.2)),
        "Float": ("Root", (0, 1.05, -0.36)),
    }
    for s, n in ((1, "R"), (-1, "L")):
        sh = np.array([0.172 * w * s, 1.335, 0.005])
        el = sh + 0.25 * np.array([sa * s, -ca, 0.03])
        wr = el + 0.225 * np.array([sa * s, -ca, -0.06])
        h = lambda x, y, z, wr=wr, s=s: tuple(wr + _rot((0, 0, ARM * s)) @ np.array([x * s, y, z]))
        b["UpperArm" + n] = ("Chest", tuple(sh))
        b["ForeArm" + n] = ("UpperArm" + n, tuple(el))
        b["Hand" + n] = ("ForeArm" + n, tuple(wr))
        b["FingA" + n] = ("Hand" + n, h(0, -0.088, 0))
        b["FingB" + n] = ("FingA" + n, h(-0.004, -0.125, 0))
        b["Thumb" + n] = ("Hand" + n, h(-0.01, -0.035, -0.034))
        b["Thigh" + n] = ("Hips", (0.088 * w * s, 0.9, 0))
        b["Shin" + n] = ("Thigh" + n, (0.098 * w * s, 0.5, -0.012))
        b["Foot" + n] = ("Shin" + n, (0.104 * w * s, 0.1, 0.015))
        b["Eye" + n] = ("Head", (0.041 * s, 1.598, -0.087))
        b["Lid" + n] = ("Head", (0.041 * s, 1.598, -0.087))
        b["Skirt" + n] = ("Hips", (0.13 * w * s, 0.93, 0))
    return b


def swap(name):
    if isinstance(name, dict):
        return {swap(k): v for k, v in name.items()}
    if not isinstance(name, str):
        fn = name

        def mirrored(p):
            return {swap(k): v for k, v in fn(p * np.array([-1.0, 1.0, 1.0])).items()}
        return mirrored
    pairs = ("UpperArm", "ForeArm", "Hand", "FingA", "FingB", "Thumb", "Thigh", "Shin", "Foot", "Eye", "Lid", "Skirt")
    if name[:-1] in pairs and name[-1] in "RL":
        return name[:-1] + ("L" if name[-1] == "R" else "R")
    return name


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def torso(p):
    """Hips → Spine → Chest up the trunk."""
    y = p[:, 1]
    a, b = step(0.93, 1.06, y), step(1.08, 1.24, y)
    return {"Hips": 1 - a, "Spine": a * (1 - b), "Chest": a * b}


def skirtw(p, top=0.95, depth=0.32):
    """Coat skirts and robes: the hips at the belt, the four skirt springs toward the hem."""
    t = step(top, top - depth, p[:, 1])
    r2 = np.maximum(p[:, 0] ** 2 + p[:, 2] ** 2, 1e-6)
    x2, z2 = p[:, 0] ** 2 / r2, p[:, 2] ** 2 / r2
    return {"Hips": 1 - t, "SkirtR": t * x2 * (p[:, 0] > 0), "SkirtL": t * x2 * (p[:, 0] <= 0),
            "SkirtF": t * z2 * (p[:, 2] < 0), "SkirtB": t * z2 * (p[:, 2] >= 0)}


def coatw(p):
    """A long coat or robe: the torso above the belt, skirts below it."""
    up = torso(p)
    lo = skirtw(p)
    t = step(0.9, 0.97, p[:, 1])
    out = {k: v * t for k, v in up.items()}
    for k, v in lo.items():
        out[k] = out.get(k, 0) + v * (1 - t)
    return out


def capew(p):
    y = p[:, 1]
    a, b, c = step(1.36, 1.16, y), step(1.1, 0.9, y), step(0.82, 0.6, y)
    return {"Chest": 1 - a, "Cape0": a * (1 - b), "Cape1": a * b * (1 - c), "Cape2": a * b * c}


def hairw(p):
    y = p[:, 1]
    a, b = step(1.62, 1.5, y), step(1.48, 1.34, y)
    return {"Head": 1 - a, "Hair0": a * (1 - b), "Hair1": a * b}


def beardw(p):
    t = step(1.53, 1.42, p[:, 1])
    return {"Jaw": 1 - t, "Beard": t}


# --- More shapes --------------------------------------------------------------------------------

def moved(shape, rot=(0, 0, 0), at=(0, 0, 0)):
    """shape turned by rot (degrees, about its own origin), then moved to `at`."""
    m = _rot(rot) if not isinstance(rot, np.ndarray) else rot
    at = np.array(at, float)
    cs = np.array([[x, y, z] for x in (shape.lo[0], shape.hi[0]) for y in (shape.lo[1], shape.hi[1])
                   for z in (shape.lo[2], shape.hi[2])]) @ m.T + at
    return Shape(lambda p: shape((p - at) @ m), cs.min(0), cs.max(0))


def skirt(y0, y1, r0, r1, squash=0.75, folds=9, amp=0.012, round_r=0.012, seed=0.0, flare=1.4, c=(0, 0), split=None):
    """Draped cloth from y0 (top, radius r0) to y1 (hem, r1), solid inside: folds deepen toward the
    hem. `squash` flattens it front to back; split=(x, width) opens it down the front."""
    def fn(p):
        x, z = p[:, 0] - c[0], (p[:, 2] - c[1]) / squash
        rho = np.sqrt(x * x + z * z)
        th = np.arctan2(x, -z)
        t = np.clip((y0 - p[:, 1]) / (y0 - y1), 0.0, 1.0)
        wave = np.sin(folds * th + seed + 0.6 * np.sin(2 * th + seed)) + 0.35 * np.sin((folds * 2 - 1) * th + 1.7 * seed)
        r = r0 + (r1 - r0) * t ** flare + amp * t * wave
        d = (rho - r) * squash * 0.9
        if split is not None:
            d = np.maximum(d, np.where(p[:, 2] < 0, split[1] * (0.15 + t) - np.abs(x - split[0]), -1.0) * 0.9)
        cap = np.abs(p[:, 1] - (y0 + y1) / 2) - (y0 - y1) / 2
        a, b = d + round_r, cap + round_r
        return np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) + np.minimum(np.maximum(a, b), 0) - round_r
    big = max(r0, r1) + amp * 1.4
    return Shape(fn, (c[0] - big, y1, c[1] - big), (c[0] + big, y0, c[1] + big))


def cape(y0, y1, r0, r1, arc0=80, arc1=62, thick=0.011, folds=8, amp=0.016, z0=0.0, squash=0.8, seed=0.0, ragged=0.0):
    """A cloth shell hanging behind: `arc` is half its opening in degrees round the back (top, hem)."""
    def fn(p):
        x, z = p[:, 0], (p[:, 2] - z0) / squash
        rho = np.sqrt(x * x + z * z)
        th = np.arctan2(x, z)
        t = np.clip((y0 - p[:, 1]) / (y0 - y1), 0.0, 1.0)
        r = r0 + (r1 - r0) * t + amp * (0.25 + t) * np.sin(folds * th + seed + 0.5 * np.sin(3 * th))
        arc = np.radians(arc0 + (arc1 - arc0) * t)
        hem = y1 + ragged * (0.5 + 0.5 * np.sin(th * 13 + seed)) * (0.6 + 0.4 * np.sin(th * 29))
        a = np.abs(rho - r) * squash - thick
        b = (np.abs(th) - arc) * np.maximum(rho, 0.05)
        cc = np.maximum(p[:, 1] - y0, hem - p[:, 1])
        q = np.stack([a, b, cc], axis=1) + 0.006
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.006
    big = max(r0, r1) + amp * 1.5 + thick
    return Shape(fn, (-big, y1, -big), (big, y0, big))


def brim(c, r0, r1, lift=None, thick=0.009, ragged=0.0, seed=0.0):
    """A hat's brim round `c`, from inside r0 out to r1 (a number, or a function of the angle from the
    front); lift(angle) is how far its edge rises."""
    c = np.array(c, float)
    edge = r1 if callable(r1) else (lambda th: np.full(len(th), float(r1)))
    up = lift or (lambda th: np.zeros(len(th)))

    def fn(p):
        x, z = p[:, 0] - c[0], p[:, 2] - c[2]
        rho, th = np.sqrt(x * x + z * z), np.arctan2(x, -z)
        R = edge(th) - ragged * (0.5 + 0.5 * np.sin(th * 9 + seed)) * (0.6 + 0.4 * np.sin(th * 23))
        t = np.clip((rho - r0) / (R - r0), 0.0, 1.0)
        a = np.abs(p[:, 1] - c[1] - up(th) * t ** 1.4) * 0.9 - thick * (1.15 - 0.4 * t)
        q = np.stack([a, rho - R], axis=1) + 0.005
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.005
    a = np.linspace(-math.pi, math.pi, 73)
    m, u = edge(a).max() + 0.01, up(a)
    return Shape(fn, c + (-m, min(u.min(), 0) - thick * 1.5, -m), c + (m, max(u.max(), 0) + thick * 1.5, m))


def curve(pts, r0, r1=None, n=10):
    """A smooth tube through `pts` (Catmull-Rom), tapering from r0 to r1: hair locks, straps, handles."""
    r1 = r0 if r1 is None else r1
    P = np.array([pts[0], *pts, pts[-1]], float)
    out = []
    for i in range(1, len(P) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-2])
    Q = np.array(out)
    R = np.linspace(r0, r1, len(Q))

    def fn(p):
        best = np.full(len(p), np.inf)
        for i in range(len(Q) - 1):
            ba = Q[i + 1] - Q[i]
            h = np.clip((p - Q[i]) @ ba / max(ba @ ba, 1e-12), 0, 1)
            best = np.minimum(best, np.linalg.norm(p - Q[i] - h[:, None] * ba, axis=1) - (R[i] + (R[i + 1] - R[i]) * h))
        return best
    m = max(r0, r1)
    return Shape(fn, Q.min(0) - m, Q.max(0) + m)


# --- Parts ----------------------------------------------------------------------------------------

class Part:
    """One smooth surface (see the module notes). `cell` is its grid, `tris` its budget."""

    def __init__(self, name, cell, tris, slot="cloth", bone="Hips", soft=0.016):
        self.name, self.cell, self.tris = name, cell, tris
        self.slot, self.bone, self.soft = slot, bone, soft
        self.ops = []
        self.tints = []

    def add(self, shape, slot=None, k=0.02, bone=None, sym=False):
        bone = bone or self.bone
        self.ops.append(("add", shape, slot or self.slot, k, bone))
        if sym:
            self.ops.append(("add", shape.mirror(), slot or self.slot, k, swap(bone)))
        return self

    def carve(self, shape, slot=None, k=0.01, sym=False):
        self.ops.append(("carve", shape, slot, k, None))
        if sym:
            self.ops.append(("carve", shape.mirror(), slot, k, None))
        return self

    def paint(self, shape, slot, sym=False):
        self.ops.append(("paint", shape, slot, 0.0, None))
        if sym:
            self.ops.append(("paint", shape.mirror(), slot, 0.0, None))
        return self

    def tint(self, shape, color, amount=0.5, soft=0.03, sym=False):
        """A soft wash of colour inside a shape (blush, stubble, soot), fading over `soft`."""
        self.tints.append((shape, color, amount, soft))
        if sym:
            self.tints.append((shape.mirror(), color, amount, soft))
        return self

    def field(self, p):
        d = None
        for kind, s, _, k, _ in self.ops:
            if kind == "paint":
                continue
            e = s(p)
            if kind == "add":
                if d is None:
                    d = e
                    continue
                h = np.clip(0.5 + 0.5 * (e - d) / k, 0.0, 1.0)
                d = e + (d - e) * h - k * h * (1.0 - h)
            else:
                h = np.clip(0.5 - 0.5 * (d + e) / k, 0.0, 1.0)
                d = d + (-e - d) * h + k * h * (1.0 - h)
        return d

    def labels(self, p, slots):
        best = np.full(len(p), np.inf)
        lab = np.zeros(len(p), int)
        for kind, s, slot, k, _ in self.ops:
            if kind == "carve" and not slot:
                continue
            e = s(p)
            i = slots.index(slot)
            if kind == "add":
                closer = e < best
                lab[closer] = i
                best = np.minimum(best, e)
            else:
                lab[e < (k * 0.6 if kind == "carve" else 0.0)] = i
        return lab

    def weights(self, p, bones):
        ds = [(s(p), bone) for kind, s, _, _, bone in self.ops if kind == "add"]
        lo = np.min([d for d, _ in ds], axis=0)
        w = np.zeros((len(p), len(bones)))
        for d, bone in ds:
            share = np.exp(-np.maximum(d - lo, 0) / self.soft)
            share[share < 0.02] = 0
            bw = {bone: 1.0} if isinstance(bone, str) else (bone if isinstance(bone, dict) else bone(p))
            for b, v in bw.items():
                w[:, bones.index(b)] += share * v
        return w

    def bounds(self):
        a = [op for op in self.ops if op[0] == "add"]
        return np.min([o[1].lo for o in a], 0) - 0.02, np.max([o[1].hi for o in a], 0) + 0.02

    def mesh(self):
        """Surface nets on a grid evaluated only near the surface (blocks far from it are skipped)."""
        c = self.cell
        lo, hi = self.bounds()
        B = 8
        n = (np.ceil((hi - lo) / c / B).astype(int) + 1) * B
        vol = np.full(n, 1.0, np.float32)
        bi = np.stack(np.meshgrid(*[np.arange(k // B) for k in n], indexing="ij"), -1).reshape(-1, 3)
        mid = lo + (bi * B + (B - 1) / 2) * c
        dm = self.field(mid)
        near = np.abs(dm) < B * c * 1.5 + 0.02
        for q in bi[~near & (dm < 0)] * B:
            vol[q[0]:q[0] + B, q[1]:q[1] + B, q[2]:q[2] + B] = -1.0
        loc = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), -1).reshape(-1, 3)
        nb = bi[near] * B
        for i in range(0, len(nb), 400):
            idx = (nb[i:i + 400, None] + loc[None]).reshape(-1, 3)
            vol[idx[:, 0], idx[:, 1], idx[:, 2]] = self.field(lo + idx * c)
        v, f = surface_nets(vol)
        return self.snap(lo + v * c), f

    def grad(self, p, e):
        return np.stack([self.field(p + o) - self.field(p - o) for o in np.eye(3) * e], axis=1) / (2 * e)

    def snap(self, v, steps=2):
        for _ in range(steps):
            d = self.field(v)
            g = self.grad(v, self.cell * 0.3)
            v = v - g * np.clip(d / np.maximum((g * g).sum(1), 0.05), -self.cell, self.cell)[:, None]
        return v


def surface_nets(vol):
    s = vol < 0
    n = np.array(vol.shape)
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cnt = sum(s[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k].astype(np.int8) for i, j, k in corners)
    cells = np.argwhere((cnt > 0) & (cnt < 8))
    index = np.full(n, -1, int)
    index[tuple(cells.T)] = np.arange(len(cells))
    acc, num = np.zeros((len(cells), 3)), np.zeros(len(cells))
    for a in corners:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            va = vol[tuple((cells + a).T)].astype(float)
            vb = vol[tuple((cells + b).T)].astype(float)
            x = (va < 0) != (vb < 0)
            t = np.where(x, va / np.where(x, va - vb, 1), 0)
            pt = np.tile(np.array(a, float), (len(cells), 1))
            pt[:, ax] += t
            acc[x] += pt[x]
            num[x] += 1
    verts = cells + acc / num[:, None]
    faces = []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        sl0 = [slice(1, None)] * 3
        sl1 = [slice(1, None)] * 3
        sl0[ax], sl1[ax] = slice(0, -1), slice(1, None)
        a, b = s[tuple(sl0)], s[tuple(sl1)]
        e = np.argwhere(a != b)
        inside = a[tuple(e.T)]
        base = e + 1
        base[:, ax] -= 1
        du, dw = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w]
        q = np.stack([index[tuple((base - o).T)] for o in (du + dw, dw, 0 * du, du)], axis=1)
        q[~inside] = q[~inside][:, ::-1]
        faces.append(q)
    return verts, np.concatenate(faces)


def decimate(v, f, tris):
    """Blender's collapse decimation, down to about `tris` triangles. Returns triangles."""
    me = bpy.data.meshes.new("t")
    me.from_pydata(v.tolist(), [], f.tolist())
    ob = bpy.data.objects.new("t", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("dec", "DECIMATE")
    mod.ratio = min(1.0, 0.72 * tris / (len(f) * 2))   # cutting the colour borders adds the rest back
    mod.use_collapse_triangulate = True
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    out.calc_loop_triangles()
    co = np.empty(len(out.vertices) * 3)
    out.vertices.foreach_get("co", co)
    t = np.empty(len(out.loop_triangles) * 3, int)
    out.loop_triangles.foreach_get("vertices", t)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(out)
    return co.reshape(-1, 3), t.reshape(-1, 3)


def split_borders(part, v, f, slots):
    """Cuts triangles along the line between two slots, so colours end cleanly (kit.split_borders, in bulk).
    Returns verts, faces and the slot of every vertex; verts on a border exist once per slot."""
    lab = part.labels(v, slots)
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)
    e = e[lab[e[:, 0]] != lab[e[:, 1]]]
    a, b = v[e[:, 0]], v[e[:, 1]]
    lo, hi = np.zeros(len(e)), np.ones(len(e))
    for _ in range(7):
        m = (lo + hi) / 2
        same = part.labels(a + (b - a) * m[:, None], slots) == lab[e[:, 0]] if len(e) else m > 0
        lo, hi = np.where(same, m, lo), np.where(same, hi, m)
    cut = part.snap(a + (b - a) * np.clip((lo + hi) / 2, 0.04, 0.96)[:, None], 1) if len(e) else np.zeros((0, 3))
    at = {(int(i), int(j)): len(v) + n for n, (i, j) in enumerate(e)}
    pos = [v, cut]
    total = len(v) + len(cut)
    tris, tl, mids = [], [], []
    for i, j, k in f:
        li, lj, lk = lab[i], lab[j], lab[k]
        if li == lj == lk:
            tris.append((i, j, k)); tl.append(li)
            continue
        if li != lj and lj != lk and li != lk:
            m = total + len(mids)
            mids.append((v[i] + v[j] + v[k]) / 3)
            x = [at[min(p, q), max(p, q)] for p, q in ((i, j), (j, k), (k, i))]
            for c, p, q, l in ((i, x[0], x[2], li), (j, x[1], x[0], lj), (k, x[2], x[1], lk)):
                tris += [(c, p, m), (c, m, q)]; tl += [l, l]
            continue
        if li == lk:
            i, j, k = j, k, i
        elif li == lj:
            i, j, k = k, i, j
        p, q = at[min(i, j), max(i, j)], at[min(i, k), max(i, k)]
        tris += [(i, p, q), (p, j, k), (p, k, q)]
        tl += [lab[i], lab[j], lab[j]]
    if mids:
        pos.append(part.snap(np.array(mids), 1))
    pos = np.concatenate(pos)
    tris, tl = np.array(tris), np.array(tl)
    key = tris * len(slots) + tl[:, None]
    uniq, inv = np.unique(key, return_inverse=True)
    return pos[uniq // len(slots)], inv.reshape(-1, 3), uniq % len(slots)


def srgb(c):
    if isinstance(c, str):
        c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return np.array(c, float)


def hashn(p, f):
    """Cheap smooth noise in -1..1, the same every build."""
    q = p * f
    return (np.sin(q[:, 0] * 1.7 + 2 * np.sin(q[:, 1] * 1.1)) + np.sin(q[:, 1] * 2.1 + 2 * np.sin(q[:, 2] * 1.3))
            + np.sin(q[:, 2] * 1.9 + 2 * np.sin(q[:, 0] * 0.9))) / 3


class Person:
    def __init__(self, palette, w=1.0, scale=1.0):
        self.palette = palette
        self.slots = list(palette)
        self.w, self.scale = w, scale
        self.skel = skeleton(w)
        self.bones = list(self.skel)
        self.parts = []
        self.balls = []      # (centre, radii, slot, bone, segs, axis, lat) low-poly spheres (eyes, lids, gems)

    def part(self, *a, **k):
        p = Part(*a, **k)
        self.parts.append(p)
        return p

    def at(self, bone):
        return np.array(self.skel[bone][1], float)

    def hand(self, side, shape):
        """A prop shape modelled for a hanging arm (wrist at the origin, fingers down, palm inward,
        thumb forward), moved into the rest pose of that hand."""
        s = 1 if side == "R" else -1
        return moved(shape, (0, 0, ARM * s), self.at("Hand" + side))

    def ball(self, c, radii, slot, bone, segs=10, axis=(0, 1, 0), lat=(0, 180)):
        """A low-poly sphere, or the cap / band of it between two angles (degrees) from `axis`."""
        self.balls.append((np.array(c, float), np.array(radii if np.ndim(radii) else (radii,) * 3, float), slot, bone, segs, axis, lat))

    def _shade(self, part, v, n, lab):
        """Colour per vertex: slot colour × occlusion, worn edges, darker hems, a little mottling."""
        pal = [self.palette[s] for s in self.slots]
        col = np.array([srgb(p[0]) for p in pal])[lab]
        rough = np.array([p[1] for p in pal])[lab]
        metal = np.array([p[2] for p in pal])[lab]
        glow = np.array([p[3] for p in pal])[lab]
        for shape, c, amount, soft in (part.tints if part else []):
            t = np.clip(1 - np.maximum(shape(v), 0) / soft, 0, 1)[:, None] * amount
            col = col * (1 - t) + srgb(c) * t
        ao = np.zeros(len(v))
        for h, w in ((0.015, 0.3), (0.045, 0.4), (0.11, 0.3)):
            q = v + n * h
            d = np.min([pt.field(q) for pt in self.parts], axis=0)
            ao += w * np.clip(1 - d / h, 0, 1)
        skin = np.isin(lab, [self.slots.index(s) for s in ("skin", "lip")])
        ao = 1 - np.where(skin, 0.34, 0.58) * np.clip(ao, 0, 1)
        edge = 0.0
        if part:
            e = 0.011
            edge = np.mean([part.field(v + o) for o in np.concatenate([np.eye(3), -np.eye(3)]) * e], axis=0) / e
            edge = np.clip(edge * 1.5, -0.5, 0.5)
        shade = ao * (1 + edge * np.where(metal > 0.3, 0.55, 0.3)) * (1 + 0.035 * hashn(v, 23.0) + 0.025 * hashn(v, 61.0))
        shade = shade * (0.8 + 0.2 * step(0.0, 1.1, v[:, 1]))
        shade = np.where(glow > 0, 1.0, shade)
        # Shadows lean cool, lit edges warm (a painted look rather than grey dirt).
        tone = np.stack([shade ** 1.06, shade ** 1.02, shade ** 0.92], axis=1)
        return np.concatenate([np.clip(col * tone, 0, 1), glow[:, None]], axis=1), np.stack([rough, metal], axis=1)

    def build(self):
        V, N, C, U, W, F = [], [], [], [], [], []
        base = 0
        report = []
        for p in self.parts:
            v, f = p.mesh()
            v, f = decimate(v, f, p.tris)
            v = p.snap(v)
            v, f, lab = split_borders(p, v, f, self.slots)
            n = p.grad(v, p.cell * 0.6)
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            col, uv = self._shade(p, v, n, lab)
            self._put(V, N, C, U, W, F, v, n, col, uv, p.weights(v, self.bones), f, base)
            base += len(v)
            report.append(f"{p.name} {len(f)}")
        for c, r, slot, bone, segs, axis, lat in self.balls:
            rings = max(2, round(segs * (lat[1] - lat[0]) / 300))
            z = np.array(axis, float) / np.linalg.norm(axis)
            x = np.cross(z, (1, 0, 0) if abs(z[0]) < 0.9 else (0, 1, 0))
            x /= np.linalg.norm(x)
            y = np.cross(z, x)
            th = np.radians(np.linspace(lat[0], lat[1], rings + 1))
            ph = np.linspace(0, 2 * math.pi, segs + 1)
            d = np.array([x * math.sin(t) * math.cos(a) + y * math.sin(t) * math.sin(a) + z * math.cos(t) for t in th for a in ph])
            q = np.array([(i * (segs + 1) + j) for i in range(rings) for j in range(segs)])
            f = np.concatenate([np.stack([q, q + segs + 1, q + segs + 2], 1), np.stack([q, q + segs + 2, q + 1], 1)])
            v = c + d * r
            nn = d / r
            nn /= np.linalg.norm(nn, axis=1, keepdims=True)
            f = f[np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) > 1e-10]
            flip = (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nn[f[:, 0]]).sum(1) < 0
            f[flip] = f[flip][:, ::-1]
            lab = np.full(len(v), self.slots.index(slot))
            pal = self.palette[slot]
            col = np.tile(np.append(srgb(pal[0]), pal[3]), (len(v), 1))
            w = np.zeros((len(v), len(self.bones)))
            w[:, self.bones.index(bone)] = 1
            self._put(V, N, C, U, W, F, v, nn, col, np.tile([pal[1], pal[2]], (len(v), 1)), w, f, base)
            base += len(v)
        self.data = [np.concatenate(x) for x in (V, N, C, U, W, F)]
        self._bigger_head()
        return len(self.data[5]), report

    def _bigger_head(self):
        """Heads are modelled life-size, then set lower on the neck and enlarged: the game's camera is high
        and far, and a face has to read from there. Hair, hats and eyes go with it."""
        own = [self.bones.index(b) for b in self.bones if b in HEAD_BONES or b[:-1] in ("Eye", "Lid")]
        pivot = self.at("Head")
        v, w = self.data[0], self.data[4]
        share = w[:, own].sum(1) / np.maximum(w.sum(1), 1e-9)
        share = (share + 0.4 * w[:, self.bones.index("Neck")] / np.maximum(w.sum(1), 1e-9))[:, None]
        self.data[0] = v + share * ((v - pivot) * (HEAD_SIZE - 1) - (0, HEAD_DROP, 0))
        for i in own:
            parent, pos = self.skel[self.bones[i]]
            self.skel[self.bones[i]] = (parent, tuple(pivot + (np.array(pos) - pivot) * HEAD_SIZE - (0, HEAD_DROP, 0)))

    @staticmethod
    def _put(V, N, C, U, W, F, v, n, c, u, w, f, base):
        V.append(v); N.append(n); C.append(c); U.append(u); W.append(w); F.append(f + base)

    def write(self, path):
        v, n, c, u, w, f = self.data
        v = v * self.scale
        top = np.argsort(-w, axis=1)[:, :4]
        tw = np.take_along_axis(w, top, 1)
        tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
        top[tw <= 0] = 0
        blob_, views, acc = bytearray(), [], []

        def put(arr, ctype, kind, target=None, minmax=False, norm=False):
            while len(blob_) % 4:
                blob_.append(0)
            raw = arr.tobytes()
            view = {"buffer": 0, "byteOffset": len(blob_), "byteLength": len(raw)}
            if target:
                view["target"] = target
            views.append(view)
            blob_.extend(raw)
            a = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr) if kind != "SCALAR" else arr.size, "type": kind}
            if minmax:
                a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
            if norm:
                a["normalized"] = True
            acc.append(a)
            return len(acc) - 1
        at = {"POSITION": put(v.astype("<f4"), 5126, "VEC3", 34962, True),
              "NORMAL": put(n.astype("<f4"), 5126, "VEC3", 34962),
              "COLOR_0": put(np.round(c * 255).astype("u1"), 5121, "VEC4", 34962, norm=True),
              "TEXCOORD_0": put(u.astype("<f4"), 5126, "VEC2", 34962),
              "JOINTS_0": put(top.astype("<u2"), 5123, "VEC4", 34962),
              "WEIGHTS_0": put(tw.astype("<f4"), 5126, "VEC4", 34962)}
        idx = put(f.astype("<u4").ravel(), 5125, "SCALAR", 34963)
        inv = np.tile(np.eye(4), (len(self.bones), 1, 1))
        nodes = []
        for i, b in enumerate(self.bones):
            parent, pos = self.skel[b]
            pos = np.array(pos) * self.scale
            inv[i, 3, :3] = -pos     # column-major
            off = pos - (np.array(self.skel[parent][1]) * self.scale if parent else 0)
            kids = [j for j, k in enumerate(self.bones) if self.skel[k][0] == b]
            nodes.append({"name": b, "translation": off.tolist(), **({"children": kids} if kids else {})})
        ib = put(inv.astype("<f4").reshape(-1, 16), 5126, "MAT4")
        nodes.append({"name": "Body", "mesh": 0, "skin": 0})
        g = {"asset": {"version": "2.0", "generator": "ShardFall people_kit"}, "scene": 0,
             "scenes": [{"nodes": [0, len(nodes) - 1]}], "nodes": nodes,
             "meshes": [{"name": "Body", "primitives": [{"attributes": at, "indices": idx, "material": 0}]}],
             "materials": [{"name": "person"}],
             "skins": [{"joints": list(range(len(self.bones))), "skeleton": 0, "inverseBindMatrices": ib}],
             "buffers": [{"byteLength": len(blob_)}], "bufferViews": views, "accessors": acc}
        js = json.dumps(g, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        blob_.extend(b"\0" * (-len(blob_) % 4))
        with open(path, "wb") as fh:
            fh.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob_)))
            fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            fh.write(struct.pack("<II", len(blob_), 0x004E4942) + bytes(blob_))
