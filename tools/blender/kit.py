"""Modelling kit for EvoShard's creatures, run inside Blender's Python (bpy).

Every creature is built on the rig the game animates (rig.json, written by tools/export_rig.gd):
one mesh object per joint (Hips, Head, Arm0, Leg1, Tail2 ...), named <joint>__<what>, modelled
in the joint's own space in Godot coordinates (x right, y up, -z forward, metres) exactly like
the GDScript recipes in scripts/visuals/model_library.gd.

Organic parts are sculpted: soft shapes blended together like clay (Sculpt.add), cut away
(carve) and painted with material slots (paint), then meshed with marching cubes and reduced to
a triangle budget with Blender's Decimate. Material slots are names only (main, belly, dark,
accent, glow, eye, sclera, pupil, glint, claw, metal); the game swaps in each creature's real
materials by name, so colours, variant tints and hit flashes stay data-driven (art README §5).
"""
import math

import bpy  # noqa: I001  (bpy first: it makes bmesh importable)
import bmesh
import numpy as np
try:
    from skimage.measure import marching_cubes
except ImportError:      # Blender's own Python has no skimage: people_kit.py brings its own mesher
    marching_cubes = None

SLOTS = ["main", "belly", "dark", "accent", "glow", "eye", "sclera", "pupil", "glint", "claw", "metal"]


# --- Shapes: signed distance functions over (N, 3) arrays of points ---------------------------

def _rot(deg):
    """Godot's euler (YXZ order, degrees) as a 3x3 matrix."""
    x, y, z = (math.radians(a) for a in deg)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


class Shape:
    def __init__(self, fn, lo, hi):
        self.fn = fn
        self.lo = np.array(lo, float)
        self.hi = np.array(hi, float)

    def __call__(self, p):
        return self.fn(p)

    def mirror(self):
        """The same shape on the other side (x flipped)."""
        lo = np.array([-self.hi[0], self.lo[1], self.lo[2]])
        hi = np.array([-self.lo[0], self.hi[1], self.hi[2]])
        fn = self.fn
        return Shape(lambda p: fn(p * np.array([-1.0, 1.0, 1.0])), lo, hi)


def ball(c, r):
    c = np.array(c, float)
    return Shape(lambda p: np.linalg.norm(p - c, axis=1) - r, c - r, c + r)


def fur(shape, amp=0.03, period=0.035, comb=(0, -1, 0), seed=0):
    """A paint region with a furry edge instead of a clean line (how Cindrel's painted coat reads):
    the border is pushed out into pointed tufts, `period` apart and up to `amp` long, combed so the
    tufts run along `comb`. Use for paint() only (gloves, boots, masks, tail tips)."""
    d = np.array(comb, float)
    d /= np.linalg.norm(d)
    a = np.array([1.0, 0.0, 0.0]) if abs(d[0]) < 0.9 else np.array([0.0, 0.0, 1.0])
    u = np.cross(d, a)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    rng = np.random.default_rng(seed)
    ph = rng.random(4)

    def tri(x):   # a triangle wave in [0, 1], sharpened into points
        return (1.0 - np.abs((x % 1.0) * 2.0 - 1.0)) ** 3

    def fn(p):
        x, y = p @ u, p @ v
        w = 0.6 * tri(x / period + ph[0]) + 0.4 * tri(y / (period * 1.37) + ph[1])
        w *= 0.75 + 0.25 * np.sin(x / (period * 2.9) * 6.283 + ph[2] * 6.283)   # uneven tuft lengths
        return shape(p) - amp * (w - 0.15)
    return Shape(fn, shape.lo - amp, shape.hi + amp)


def blob(c, radii, rot=(0, 0, 0)):
    """Ellipsoid with radii (x, y, z), turned by rot (degrees)."""
    c = np.array(c, float)
    r = np.array(radii, float)
    m = _rot(rot)
    big = r.max()

    def fn(p):
        q = (p - c) @ m          # into the ellipsoid's frame (m is orthonormal: p·m = mᵀp)
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    return Shape(fn, c - big, c + big)


def limb(a, b, ra, rb=None):
    """Capsule from a (radius ra) to b (radius rb), tapering between."""
    rb = ra if rb is None else rb
    a = np.array(a, float)
    b = np.array(b, float)
    ba = b - a
    bb = max(float(ba @ ba), 1e-12)

    def fn(p):
        pa = p - a
        h = np.clip(pa @ ba / bb, 0.0, 1.0)
        return np.linalg.norm(pa - h[:, None] * ba, axis=1) - (ra + (rb - ra) * h)
    big = max(ra, rb)
    return Shape(fn, np.minimum(a, b) - big, np.maximum(a, b) + big)


def tip(a, b, r):
    """A horn, claw or spike: a capsule narrowing to a point at b."""
    s = limb(a, b, r, r * 0.08)
    s.cone = (np.array(a, float), np.array(b, float), r)
    return s


def rbox(c, half, round_r=0.02, rot=(0, 0, 0)):
    """Box (half extents) with rounded edges."""
    c = np.array(c, float)
    hf = np.array(half, float) - round_r
    m = _rot(rot)
    big = float(np.linalg.norm(half))

    def fn(p):
        q = np.abs((p - c) @ m) - hf
        out = np.linalg.norm(np.maximum(q, 0.0), axis=1)
        inside = np.minimum(q.max(axis=1), 0.0)
        return out + inside - round_r
    return Shape(fn, c - big, c + big)


def cyl(a, b, r, round_r=0.01):
    """Flat-ended cylinder from a to b, rim rounded by round_r."""
    a = np.array(a, float)
    b = np.array(b, float)
    ba = b - a
    ln = float(np.linalg.norm(ba))
    ax = ba / ln
    mid = (a + b) / 2

    def fn(p):
        q = p - mid
        y = q @ ax
        radial = np.linalg.norm(q - y[:, None] * ax, axis=1)
        dx = radial - (r - round_r)
        dy = np.abs(y) - (ln / 2 - round_r)
        out = np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2)
        return out + np.minimum(np.maximum(dx, dy), 0.0) - round_r
    big = max(r, ln / 2) + r
    return Shape(fn, mid - big, mid + big)


HIDE_HEADROOM = 0.8   # vertex colour of a plain lit spot, so worn edges can be brighter (the game divides it out)


def vnoise(p, seed=0):
    """Smooth value noise in [0, 1], the same every build."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                n = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 2147483647 + seed * 1274126177
                n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
                h = ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
                out = out + h * np.where(dx, f[:, 0], 1 - f[:, 0]) * np.where(dy, f[:, 1], 1 - f[:, 1]) * np.where(dz, f[:, 2], 1 - f[:, 2])
    return out


def ribbon(pts, widths, flat, thick=0.014):
    """A strip of cloth, leaf or ear along a path: `widths` half-widths per point, thin along `flat`."""
    pts = [np.array(q, float) for q in pts]
    fl = np.array(flat, float)
    fl /= np.linalg.norm(fl)
    sq = max(widths) / thick - 1.0
    segs = [limb(pts[i] + fl * (pts[i] @ fl) * sq, pts[i + 1] + fl * (pts[i + 1] @ fl) * sq, widths[i], widths[i + 1])
            for i in range(len(pts) - 1)]

    def fn(p):
        q = p + np.outer(p @ fl, fl) * sq
        d = np.min([s(q) for s in segs], axis=0)
        e = 0.002   # back to real distance: divide by the squash where the surface faces `flat`
        g = np.stack([np.min([s(q + o + fl * (o @ fl) * sq) for s in segs], axis=0) - d for o in np.eye(3) * e], axis=1) / e
        return d / np.maximum(np.linalg.norm(g, axis=1), 1.0)
    r = max(widths)
    out = Shape(fn, np.min(pts, axis=0) - r, np.max(pts, axis=0) + r)
    out.costly = True
    return out


def torus(c, R, r, rot=(0, 0, 0)):
    """Ring of radius R and thickness r, lying in the xz plane before rot."""
    c = np.array(c, float)
    m = _rot(rot)

    def fn(p):
        q = (p - c) @ m
        xz = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2) - R
        return np.sqrt(xz ** 2 + q[:, 1] ** 2) - r
    big = R + r
    return Shape(fn, c - big, c + big)


# --- Sculpt: blend, carve, paint ------------------------------------------------------------

class Sculpt:
    """One smooth surface. add() blends a shape in (k = how soft the join is, metres); carve()
    cuts one away (its walls take `slot` if given); paint() recolours what lies inside a shape.
    sym=True also adds the x-mirrored shape."""

    def __init__(self, slot="main"):
        self.slot = slot
        self.ops = []
        self.bone = None    # which bone the shapes added from here on belong to (a limb that bends, Creature.bend)

    def add(self, shape, slot=None, k=0.04, sym=False):
        shape.bone = self.bone
        self.ops.append(("add", shape, slot or self.slot, k))
        if sym:
            self.ops.append(("add", shape.mirror(), slot or self.slot, k))
            self.ops[-1][1].bone = self.bone
        return self

    def carve(self, shape, k=0.01, slot=None, sym=False):
        self.ops.append(("carve", shape, slot, k))
        if sym:
            self.ops.append(("carve", shape.mirror(), slot, k))
        return self

    def paint(self, shape, slot, sym=False):
        self.ops.append(("paint", shape, slot, 0.0))
        if sym:
            self.ops.append(("paint", shape.mirror(), slot, 0.0))
        return self

    def bounds(self):
        lo = np.full(3, np.inf)
        hi = np.full(3, -np.inf)
        for kind, s, _, k in self.ops:
            if kind == "add":
                lo = np.minimum(lo, s.lo - k)
                hi = np.maximum(hi, s.hi + k)
        return lo, hi

    def field(self, p):
        d = None
        for kind, s, _, k in self.ops:
            if d is not None and kind != "paint" and getattr(s, "costly", False):   # too far to touch the surface: skip
                gap = np.linalg.norm(np.maximum(np.maximum(s.lo - p, p - s.hi), 0.0), axis=1)
                near = gap < (d + k if kind == "add" else k - d)
                if not near.any():
                    continue
                e = np.full(len(p), 9.0)
                e[near] = s(p[near])
                s = lambda _p, e=e: e   # noqa: E731
            if kind == "add":
                e = s(p)
                if d is None:
                    d = e
                else:
                    h = np.clip(0.5 + 0.5 * (e - d) / k, 0.0, 1.0)
                    d = e + (d - e) * h - k * h * (1.0 - h)
            elif kind == "carve":
                e = s(p)
                h = np.clip(0.5 - 0.5 * (d + e) / k, 0.0, 1.0)
                d = d + (-e - d) * h + k * h * (1.0 - h)
        return d

    def labels(self, p):
        """Material slot per point: the nearest blended shape, then carve walls, then paint."""
        best = np.full(len(p), np.inf)
        lab = np.zeros(len(p), int)
        for kind, s, slot, k in self.ops:
            e = s(p)
            i = SLOTS.index(slot) if slot else -1
            if kind == "add":
                closer = e < best
                lab[closer] = i
                best = np.minimum(best, e)
            elif kind == "carve" and slot:
                lab[e < k * 0.6] = i
            elif kind == "paint":
                lab[e < 0.0] = i
        return lab

    def mesh(self, cell, labels=True):
        if marching_cubes is None:
            return self._mesh_nets(cell, labels)
        lo, hi = self.bounds()
        lo -= cell * 2
        hi += cell * 2
        n = np.ceil((hi - lo) / cell).astype(int) + 1
        xs = [lo[i] + np.arange(n[i]) * cell for i in range(3)]
        vol = np.empty(n, np.float32)
        gy, gz = np.meshgrid(xs[1], xs[2], indexing="ij")
        for i, x in enumerate(xs[0]):   # slab by slab keeps memory small
            pts = np.stack([np.full(gy.size, x), gy.ravel(), gz.ravel()], axis=1)
            vol[i] = self.field(pts).reshape(gy.shape)
        verts, faces, _, _ = marching_cubes(vol, 0.0, spacing=(cell, cell, cell))
        verts += lo
        if not labels:
            return verts, faces, None
        return verts, faces, self.labels(verts[faces].mean(axis=1))

    def _mesh_nets(self, cell, labels=True):
        """mesh() without skimage (Blender's own Python): the people kit's surface nets, with the field
        evaluated only in blocks near the surface."""
        from people_kit import surface_nets
        lo, hi = self.bounds()
        lo = lo - cell * 2
        B = 8
        n = (np.ceil((hi + cell * 2 - lo) / cell / B).astype(int) + 1) * B
        vol = np.full(n, 1.0, np.float32)
        bi = np.stack(np.meshgrid(*[np.arange(k // B) for k in n], indexing="ij"), -1).reshape(-1, 3)
        dm = self.field(lo + (bi * B + (B - 1) / 2) * cell)
        near = np.abs(dm) < B * cell * 1.5 + 0.03
        for q in bi[~near & (dm < 0)] * B:
            vol[q[0]:q[0] + B, q[1]:q[1] + B, q[2]:q[2] + B] = -1.0
        loc = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), -1).reshape(-1, 3)
        nb = bi[near] * B
        for i in range(0, len(nb), 400):
            idx = (nb[i:i + 400, None] + loc[None]).reshape(-1, 3)
            vol[idx[:, 0], idx[:, 1], idx[:, 2]] = self.field(lo + idx * cell)
        if not (vol < 0).any():
            raise ValueError("nothing inside the grid")
        v, f = surface_nets(vol)
        v = lo + v * cell
        f = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
        a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]   # face outwards, whatever the mesher's winding
        nor = np.cross(b - a, c - a)
        mid = (a + b + c) / 3
        e = cell * 0.5
        g = np.stack([self.field(mid + d) - self.field(mid - d) for d in np.eye(3) * e], axis=1)
        if ((nor * g).sum(1) < 0).mean() > 0.5:
            f = f[:, ::-1]
        return v, f, (self.labels(v[f].mean(axis=1)) if labels else None)


# --- Blender side ---------------------------------------------------------------------------

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def to_blender(v):
    """Godot (x, y, z) -> Blender (x, -z, y): the glTF exporter's +Y up turns it back."""
    v = np.asarray(v, float)
    return np.stack([v[..., 0], -v[..., 2], v[..., 1]], axis=-1)


_mats = {}


def material(slot, colors):
    if slot in _mats and _mats[slot].name in bpy.data.materials:
        return _mats[slot]
    m = bpy.data.materials.new(slot)
    c = colors.get(slot, [0.8, 0.8, 0.8, 1.0])
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = c
        if slot in ("glow", "eye", "glint"):
            bsdf.inputs["Emission Color"].default_value = c
            bsdf.inputs["Emission Strength"].default_value = 2.0
    m.diffuse_color = c
    _mats[slot] = m
    return m


def new_object(name, verts, faces, labels, origin, colors, smooth=True, sharp_deg=None):
    """A mesh object from Godot-space verts (joint-local), placed at the joint's origin."""
    me = bpy.data.meshes.new(name)
    me.from_pydata(to_blender(verts).tolist(), [], np.asarray(faces).tolist())
    used = sorted(set(int(i) for i in labels))
    for i in used:
        me.materials.append(material(SLOTS[i], colors))
    remap = {s: j for j, s in enumerate(used)}
    me.polygons.foreach_set("material_index", [remap[int(i)] for i in labels])
    me.update()
    if smooth:
        me.shade_smooth()
    if sharp_deg is not None:
        me.set_sharp_from_angle(angle=math.radians(sharp_deg))
    ob = bpy.data.objects.new(name, me)
    ob.location = to_blender(origin).tolist()
    bpy.context.scene.collection.objects.link(ob)
    return ob


def decimate(ob, tris):
    """Reduces ob to about `tris` triangles (Blender's collapse decimation)."""
    have = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if have <= tris:
        return ob
    mod = ob.modifiers.new("dec", "DECIMATE")
    mod.ratio = tris / have
    mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    new = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    old = ob.data
    ob.modifiers.clear()
    ob.data = new
    bpy.data.meshes.remove(old)
    new.name = ob.name
    return ob


def show_marks(sc, v, f, cell, size):
    """A painted mark lying wholly inside one decimated triangle is lost (split_borders looks along edges only): so every triangle a border runs through
    is, down to edges of `size`, cut in smaller ones first, midpoints on the surface. Opt in with `refine` on a sculpt with big marks on a flat sheet."""
    lattice = np.array([(i, j, 6 - i - j) for i in range(7) for j in range(7 - i)], float) / 6   # points spread over a triangle
    for _ in range(8):
        v, f = np.asarray(v, float), np.asarray(f, int)
        corner = sc.labels(v)[f]
        p = np.einsum("pc,tcx->tpx", lattice, v[f]).reshape(-1, 3)
        inside = sc.labels(p).reshape(len(f), len(lattice))
        hidden = (inside != corner[:, :1]).any(1)   # a border runs through it: two may, which split_borders cannot cut
        long = np.linalg.norm(v[f] - v[np.roll(f, -1, axis=1)], axis=2) > size
        cut = {tuple(sorted((int(t[e]), int(t[(e + 1) % 3])))) for t, h, l in zip(f, hidden, long) if h for e in range(3) if l[e]}
        if not cut:
            break
        keys = np.array(sorted(cut))
        mids = snap(sc, v[keys].mean(1), cell)
        at = {k: len(v) + n for n, k in enumerate(map(tuple, keys.tolist()))}
        v = np.concatenate([v, mids])
        faces = []
        for t in f.tolist():
            m = [at.get(tuple(sorted((t[e], t[(e + 1) % 3])))) for e in range(3)]
            n = sum(x is not None for x in m)
            if n == 0:
                faces.append(t)
                continue
            if n == 3:
                a, b, c = t
                faces += [[a, m[0], m[2]], [m[0], b, m[1]], [m[2], m[1], c], [m[0], m[1], m[2]]]
                continue
            # turn it so the first cut edge is a-b and, with two, the second b-c
            r = next(e for e in range(3) if m[e] is not None and (n == 1 or m[(e + 1) % 3] is not None))
            a, b, c = (t[(r + e) % 3] for e in range(3))
            ab, bc = m[r], m[(r + 1) % 3]
            faces += [[a, ab, c], [ab, b, c]] if n == 1 else [[ab, b, bc], [a, ab, bc], [a, bc, c]]
        f = np.array(faces)
    return v, f


def split_borders(sc, v, f, cell):
    """Cuts triangles along the borders between material slots, so painted regions end in
    clean lines instead of triangle steps: each edge whose ends differ is split where the slot
    changes (found by bisection), and the triangle is divided there. Returns verts, faces and
    a slot per face."""
    v = [tuple(x) for x in v]
    vl = list(sc.labels(np.array(v)))
    cut = {}
    fa = np.asarray(f)   # every crossing edge bisected at once (one at a time took minutes on fur marks)
    ed = np.sort(np.concatenate([fa[:, [0, 1]], fa[:, [1, 2]], fa[:, [2, 0]]]), axis=1)
    la_ = np.array(vl)
    ed = np.unique(ed[la_[ed[:, 0]] != la_[ed[:, 1]]], axis=0)
    if len(ed):
        va = np.array(v)
        a0, b0, l0 = va[ed[:, 0]], va[ed[:, 1]], la_[ed[:, 0]]
        lo, hi = np.zeros(len(ed)), np.ones(len(ed))
        for _ in range(7):
            mid = (lo + hi) / 2
            same = sc.labels(a0 + (b0 - a0) * mid[:, None]) == l0
            lo, hi = np.where(same, mid, lo), np.where(same, hi, mid)
        for key, q in zip(ed.tolist(), snap(sc, a0 + (b0 - a0) * ((lo + hi) / 2)[:, None], cell)):
            cut[tuple(key)] = len(v)
            v.append(tuple(q))
            vl.append(-1)

    def crossing(i, j):
        key = (min(i, j), max(i, j))
        if key in cut:
            return cut[key]
        a = np.array(v[key[0]])
        b = np.array(v[key[1]])
        la = vl[key[0]]
        lo, hi = 0.0, 1.0
        for _ in range(7):
            mid = (lo + hi) / 2
            if sc.labels((a + (b - a) * mid)[None])[0] == la:
                lo = mid
            else:
                hi = mid
        p = snap(sc, (a + (b - a) * (lo + hi) / 2)[None], cell)[0]
        v.append(tuple(p))
        vl.append(-1)
        cut[key] = len(v) - 1
        return cut[key]

    faces, labels = [], []
    for tri in f:
        i, j, k = (int(x) for x in tri)
        li, lj, lk = vl[i], vl[j], vl[k]
        if li == lj == lk:
            faces.append([i, j, k])
            labels.append(li)
            continue
        # rotate so the odd one out comes first (or, all three differ, split at the middle)
        if lj == lk:
            a, b, c = i, j, k
        elif li == lk:
            a, b, c = j, k, i
        elif li == lj:
            a, b, c = k, i, j
        else:
            m = len(v)
            cen = snap(sc, np.mean([v[i], v[j], v[k]], axis=0)[None], cell)[0]
            v.append(tuple(cen))
            vl.append(-1)
            ij, jk, ki = crossing(i, j), crossing(j, k), crossing(k, i)
            for corner, e1, e2, lab in ((i, ij, ki, li), (j, jk, ij, lj), (k, ki, jk, lk)):
                faces.append([corner, e1, m])
                labels.append(lab)
                faces.append([corner, m, e2])
                labels.append(lab)
            continue
        ab, ac = crossing(a, b), crossing(a, c)
        faces.append([a, ab, ac])
        labels.append(vl[a])
        faces.append([ab, b, c])
        labels.append(vl[b])
        faces.append([ab, c, ac])
        labels.append(vl[b])
    return np.array(v), faces, labels


def relabel(ob, sc, colors):
    """Paints each (decimated) triangle with the material slot the sculpt has at its centre,
    then evens out the borders: a triangle whose neighbours mostly disagree takes theirs."""
    me = ob.data
    n = len(me.polygons)
    cen = np.empty(n * 3)
    me.polygons.foreach_get("center", cen)
    b = cen.reshape(-1, 3)
    lab = sc.labels(np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1))
    edge_faces = {}
    for p in me.polygons:
        for ek in p.edge_keys:
            edge_faces.setdefault(ek, []).append(p.index)
    nbr = [[] for _ in range(n)]
    for fs in edge_faces.values():
        if len(fs) == 2:
            nbr[fs[0]].append(fs[1])
            nbr[fs[1]].append(fs[0])
    out = lab.copy()
    for i in range(n):
        ls = [lab[j] for j in nbr[i]]
        if ls and ls.count(lab[i]) == 0 and ls.count(ls[0]) >= 2:
            out[i] = ls[0]
    me.materials.clear()
    used = sorted(set(int(i) for i in out))
    for i in used:
        me.materials.append(material(SLOTS[i], colors))
    remap = {s: j for j, s in enumerate(used)}
    me.polygons.foreach_set("material_index", [remap[int(i)] for i in out])
    me.update()


def snap(sc, v, cell, steps=2):
    """Moves vertices onto the surface (Newton steps along the distance gradient)."""
    e = cell * 0.25
    for _ in range(steps):
        d = sc.field(v)
        g = np.stack([sc.field(v + o) - sc.field(v - o) for o in np.eye(3) * e], axis=1) / (2 * e)
        gn = np.maximum((g * g).sum(1), 1e-9)
        v = v - g * np.clip(d / gn, -cell, cell)[:, None]
    return v


def folded(ob, sc, cell):
    """Share of triangles facing against the sculpt's surface (folds left by decimation)."""
    me = ob.data
    n = len(me.polygons)
    cen = np.empty(n * 3)
    nor = np.empty(n * 3)
    me.polygons.foreach_get("center", cen)
    me.polygons.foreach_get("normal", nor)
    b = cen.reshape(-1, 3)
    p = np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1)
    e = cell * 0.5
    g = np.stack([sc.field(p + d) - sc.field(p - d) for d in np.eye(3) * e], axis=1)
    return float(((to_blender(g) * nor.reshape(-1, 3)).sum(1) < 0).mean())


def surface_normals(ob, sc, cell):
    """Shades ob with the sculpt's own surface normals (the distance field's gradient at each
    vertex), so shading stays smooth whatever shape the decimated triangles have."""
    me = ob.data
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    b = co.reshape(-1, 3)
    p = np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1)   # back to Godot space
    e = cell * 0.5
    g = np.stack([sc.field(p + d) - sc.field(p - d) for d in np.eye(3) * e], axis=1)
    g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12)
    me.normals_split_custom_set_from_vertices(to_blender(g).tolist())


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


class Creature:
    """Collects a creature's parts on its rig, then writes .glb (for the game) and .blend."""

    def __init__(self, rig, colors):
        self.rig = rig
        self.colors = colors
        self.joint = {j["name"]: j for j in rig["joints"]}
        self.objects = []
        self.detail = 1.0
        self.held = {}      # a part (object name) -> the bone it hangs on whole, though its joint's limb bends: what a hand holds
        self.bends = {}     # joint -> (its bones, vertex weights): the limbs that bend
        self.sculpts = []   # (joint origin, sculpt) of every part, for paint_hide's contact shadows
        reset()
        _mats.clear()

    def origin(self, joint):
        if joint == "":
            return np.zeros(3)
        return np.array(self.joint[joint]["xform"][:3])

    def sculpt(self, joint, what, sc, cell, tris, max_cell=None, spikes=(), refine=None):
        """Meshes a sculpt for a joint at about `tris` triangles. The grid is as coarse as the
        budget allows (but no finer than `cell`, no coarser than `max_cell`), vertices are
        snapped onto the exact surface and shaded with its normals. Claws and teeth (the
        "claw" slot) are meshed apart on the fine grid so small points stay sharp. `spikes`: more
        slots whose tips become crisp low-poly cones (mane tufts, shell spikes) instead of clay."""
        self.sculpts.append((self.origin(joint), sc))
        tris = int(tris * self.detail)   # step 319: finer grids for the redrawn monsters
        cell /= math.sqrt(self.detail)
        max_cell = max_cell / math.sqrt(self.detail) if max_cell else None
        detail = Sculpt("claw")
        body = Sculpt(sc.slot)
        for op in sc.ops:
            apart = op[2] == "claw" and sc.slot != "claw" or op[2] in spikes and getattr(op[1], "cone", None) is not None
            (detail if op[0] == "add" and apart else body).ops.append(op)
        if not any(op[0] == "add" for op in body.ops):
            body, detail = detail, Sculpt("claw")
        max_cell = max_cell or 0.06
        probe = 0.03
        while True:   # thin parts (wire frames, spectacles) have no inside on a coarse probe grid
            try:
                n0 = len(body.mesh(probe, labels=False)[1])
                break
            except ValueError:
                probe /= 2
                if probe < cell / 2:
                    raise
        use = float(np.clip(probe * math.sqrt(n0 / max(tris, 1)), cell, max_cell))
        ob = self._mesh(joint, what, body, use, tris, refine)
        cones = [op for op in detail.ops if getattr(op[1], "cone", None) is not None]
        rest = Sculpt("claw")
        rest.ops = [op for op in detail.ops if getattr(op[1], "cone", None) is None]
        if cones:
            self.objects.append(self._cones(joint, what + "_claws", cones))
        if any(op[0] == "add" for op in rest.ops):
            self.objects.append(self._mesh(joint, what + "_teeth", rest, min(cell, 0.006), 300))
        self.objects.append(ob)
        return ob

    def _mesh(self, joint, what, sc, cell, tris, refine=None):
        v, f, _ = sc.mesh(cell, labels=False)
        v = snap(sc, v, cell)
        if len(f) > tris * 1.5:   # thin sheets need a fine grid: bring them down to budget
            tmp = new_object("tmp", v, f, np.zeros(len(f), int), np.zeros(3), self.colors)
            decimate(tmp, tris)
            me = tmp.data
            co = np.empty(len(me.vertices) * 3)
            me.vertices.foreach_get("co", co)
            b = co.reshape(-1, 3)
            v = snap(sc, np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1), cell)
            f = np.array([list(p.vertices) for p in me.polygons])
            bpy.data.objects.remove(tmp)
            bpy.data.meshes.remove(me)
        if refine:
            v, f = show_marks(sc, v, f, cell, refine)
        v, f, lab = split_borders(sc, v, f, cell)
        ob = new_object(f"{joint or 'Root'}__{what}", v, f, lab, self.origin(joint), self.colors)
        surface_normals(ob, sc, cell)
        return ob

    def _cones(self, joint, what, ops, segs=7):
        """Claws, teeth and spikes as low-poly cones (a ring and a point, slightly domed base)."""
        verts, faces, labels = [], [], []
        for _, shape, slot, _ in ops:
            a, b, r = shape.cone
            ax = b - a
            ln = np.linalg.norm(ax)
            ax = ax / ln
            u = np.cross(ax, [0.0, 1.0, 0.0] if abs(ax[1]) < 0.9 else [1.0, 0.0, 0.0])
            u /= np.linalg.norm(u)
            w = np.cross(ax, u)
            base = len(verts)
            for k in range(segs):
                ang = 2 * math.pi * k / segs
                verts.append(a + (u * math.cos(ang) + w * math.sin(ang)) * r)
            verts.append(b)
            verts.append(a - ax * r * 0.6)
            for k in range(segs):
                k2 = (k + 1) % segs
                faces.append([base + k, base + k2, base + segs])
                faces.append([base + k2, base + k, base + segs + 1])
                labels += [SLOTS.index(slot)] * 2
        ob = new_object(f"{joint or 'Root'}__{what}", np.array(verts), faces, labels, self.origin(joint),
                        self.colors)
        me = ob.data
        me.normals_split_custom_set([(0, 0, 0)] * len(me.loops))   # recompute below
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(50))
        return ob

    def bend(self, joint, sc, soft=0.02, line=None):
        """The parts of `joint` are drawn as one skin that bends at the joints under it (step 610): each vertex follows the bones
        whose shapes (Sculpt.bone, set before each add) it is nearest, blended over about `soft` metres where they meet. The
        recipe must have those joints (ModelLibrary.hock), and rig.json must know them. `line` = {bone: (from, to)}, joint space:
        each shape without a bone goes to the one it lies nearest, for a limb built by one call (roots)."""
        if line:
            def far(m, a, b):
                a, b = np.array(a, float), np.array(b, float)
                return np.linalg.norm(m - a - (b - a) * np.clip(np.dot(m - a, b - a) / np.dot(b - a, b - a), 0, 1))
            for kind, s, _, _ in sc.ops:
                if kind == "add" and s.bone is None:
                    m = (np.array(s.lo) + np.array(s.hi)) / 2
                    s.bone = min(line, key=lambda k: far(m, *line[k]))
        shapes = {}
        for kind, s, _, _ in sc.ops:
            if kind == "add":
                shapes.setdefault(s.bone or joint, []).append(s)
        missing = [b for b in shapes if b not in self.joint]
        if missing:
            raise ValueError(f"no joints {missing} in rig.json: run tools/export_rig.gd after changing the recipe")
        self.bends[joint] = (list(shapes), lambda p: self._share(shapes, p, soft))

    def bend_along(self, joint, stops):
        """The same for something long that bends smoothly (a wing, a worm, a hem: step 617): `stops` = [(bone, point), ...] in joint
        space; from one stop to the next, along the line from the first to the last, each vertex goes over from bone to bone (none
        between two stops of one bone, for a limb with a joint at each end of it)."""
        if missing := [b for b, _ in stops if b not in self.joint]:
            raise ValueError(f"no joints {missing} in rig.json: run tools/export_rig.gd after changing the recipe")
        pts = np.array([p for _, p in stops], float)
        way = (pts[-1] - pts[0]) / np.linalg.norm(pts[-1] - pts[0])
        at = (pts - pts[0]) @ way

        def share(p):
            x = (p - pts[0]) @ way
            w = np.zeros((len(p), len(stops)))
            w[:, 0] = 1.0
            for k in range(1, len(stops)):
                t = np.clip((x - at[k - 1]) / (at[k] - at[k - 1]), 0, 1)
                t = t * t * (3 - 2 * t)
                w[:, k] = w[:, k - 1] * t
                w[:, k - 1] *= 1 - t
            return np.stack([w[:, [n for n, (b, _) in enumerate(stops) if b == bone]].sum(axis=1) for bone in bones], axis=1)
        bones = list(dict.fromkeys(b for b, _ in stops))
        self.bends[joint] = (bones, share)

    @staticmethod
    def _share(shapes, p, soft):
        d = np.stack([np.min([s(p) for s in ss], axis=0) for ss in shapes.values()], axis=1)
        w = np.exp(-(d - d.min(axis=1, keepdims=True)) / soft)
        w[w < 0.03] = 0.0
        return w / w.sum(axis=1, keepdims=True)

    def _armature(self):
        """The bones of the limbs that bend, one skeleton for all of them; everything else stays rigid under its joint."""
        names = {b for bones, _ in self.bends.values() for b in bones} | set(self.held.values())
        parent = {j["name"]: j["parent"] for j in self.rig["joints"]}
        while more := {parent[b] for b in names} - names - {""}:   # a bone needs its parents too: a shoulder rides on the hips
            names |= more
        arm = bpy.data.armatures.new("Limbs")
        rig = bpy.data.objects.new("Limbs", arm)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for j in self.rig["joints"]:
            if j["name"] in names:
                e = arm.edit_bones.new(j["name"])
                at = self.origin(j["name"])
                e.head = to_blender(at).tolist()
                e.tail = to_blender(at + (0, 0.08, 0)).tolist()
                if j["parent"] in names:
                    e.parent = arm.edit_bones[j["parent"]]
        bpy.ops.object.mode_set(mode="OBJECT")
        for ob in self.objects:
            joint = ob.name.split("__")[0]
            if joint not in self.bends:
                continue
            bones, share = self.bends[joint] if ob.name not in self.held else ([self.held[ob.name]], lambda p: np.ones((len(p), 1)))
            me = ob.data
            co = np.empty(len(me.vertices) * 3)
            me.vertices.foreach_get("co", co)
            b = co.reshape(-1, 3)
            w = share(np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1))
            for k, bone in enumerate(bones):
                vg = ob.vertex_groups.new(name=bone)
                for i in np.nonzero(w[:, k])[0]:
                    vg.add([int(i)], float(w[i, k]), "REPLACE")
            ob.parent = rig
            ob.modifiers.new("rig", "ARMATURE").object = rig
        return names

    def crystals(self, joint, what, shapes, segs=6):
        """Faceted glowing crystals from `tip` shapes."""
        self.objects.append(self._cones(joint, what, [("add", s, "glow", 0) for s in shapes], segs))

    def balls(self, joint, what, items, segs=16):
        """Low-poly spheres (eyes and the like): [(centre, radii, slot), ...] in joint space."""
        verts, faces, labels = [], [], []
        for c, radii, slot in items:
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=max(6, segs // 2), radius=1.0)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            bm.verts.index_update()
            base = len(verts)
            verts += [(v.co.x * radii[0] + c[0], v.co.y * radii[1] + c[1], v.co.z * radii[2] + c[2])
                      for v in bm.verts]
            for f in bm.faces:
                faces.append([base + v.index for v in f.verts])
                labels.append(SLOTS.index(slot))
            bm.free()
        ob = new_object(f"{joint or 'Root'}__{what}", np.array(verts), faces, labels, self.origin(joint),
                        self.colors)
        self.objects.append(ob)
        return ob

    def eyes(self, joint, r, pos, look=(0, 0, -1), lid=0.0, lid_slot="main", iris=0.62, segs=16,
             pupil=0.5, iris_slot="eye"):
        """A pair of eyes like ModelLibrary.eyes: white, iris, pupil, glint, optional lid."""
        items = []
        for side in (1.0, -1.0):
            at = np.array([pos[0] * side, pos[1], pos[2]])
            d = np.array([look[0] * side, look[1], look[2]], float)
            d /= np.linalg.norm(d)
            up = np.array([0.0, 1.0, 0.0])
            xr = np.cross(up, -d)
            xr /= np.linalg.norm(xr)
            yu = np.cross(-d, xr)

            def put(local):  # local: x right, y up, z back (-z = looking direction)
                return at + xr * local[0] + yu * local[1] - d * local[2]
            items.append((at, (r, r, r), "sclera"))
            items.append((put((0, 0, -0.62 * r)), (r * iris, r * iris, r * iris * 0.55), iris_slot))
            items.append((put((0, 0, -0.9 * r)), (r * iris * pupil, r * iris * pupil, r * iris * 0.22), "pupil"))
            items.append((put((0.22 * r * side, 0.24 * r, -0.92 * r)), (r * 0.15,) * 3, "glint"))
            if lid > 0.0:
                items.append((put((0, r * (2.05 - 2.0 * lid), 0)), (r * 1.12, r * 1.12, r * 1.08), lid_slot))
        # spheres here are axis-aligned ellipsoids: fine for round eye parts
        return self.balls(joint, "eyes", items, segs)

    def paint_hide(self, tones):
        """Step 319: bakes shading into a vertex colour that multiplies the slot's own colour in game
        (ModelLibrary.HIDES turns it on): contact shadow between all parts, worn edges, a little
        darkness towards the ground and the slot's mottling. tones = {slot: (dark tint rgb 0-1,
        (x, y, z) noise frequency)}; the colour runs from the tint to white. Call it after the last part."""
        parts = [(o, s) + tuple(np.array(x) for x in s.bounds()) for o, s in self.sculpts]

        def field(p):
            d = np.full(len(p), 9.0)
            for o, s, lo, hi in parts:
                q = p - o
                gap = np.linalg.norm(np.maximum(np.maximum(lo - q, q - hi), 0), axis=1)
                m = gap < np.minimum(d, 0.2)
                if m.any():
                    d[m] = np.minimum(d[m], s.field(q[m]))
            return d

        for ob in self.objects:
            me = ob.data
            nv = len(me.vertices)
            co = np.empty(nv * 3)
            me.vertices.foreach_get("co", co)
            b = co.reshape(-1, 3)
            p = np.stack([b[:, 0], b[:, 2], -b[:, 1]], axis=1) + self.origin(ob.name.split("__")[0])
            e = 0.004
            n = np.stack([field(p + d) - field(p - d) for d in np.eye(3) * e], axis=1)
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            ao = np.zeros(nv)
            for h, w in ((0.02, 0.3), (0.06, 0.4), (0.15, 0.3)):
                ao += w * np.clip(1 - field(p + n * h) / h, 0, 1)
            e = 0.014
            edge = np.mean([field(p + d) for d in np.concatenate([np.eye(3), -np.eye(3)]) * e], axis=0) / e
            edge = np.clip((edge - 0.08) * 1.6, -0.5, 0.5)
            shade = (1 - 0.7 * np.clip(ao, 0, 1)) * (1 + 0.6 * edge)
            shade *= 0.8 + 0.2 * np.clip(p[:, 1] / 0.9, 0, 1)
            nl = len(me.loops)
            vi = np.empty(nl, int)
            me.loops.foreach_get("vertex_index", vi)
            slot = np.empty(nl, int)
            for pl in me.polygons:
                slot[pl.loop_start:pl.loop_start + pl.loop_total] = pl.material_index
            out = np.ones((nl, 4), np.float32)
            for k, m in enumerate(me.materials):
                if m.name not in tones:
                    continue
                low, freq = tones[m.name]
                sel = slot == k
                q = p[vi[sel]]
                f = np.array(freq, float)
                t = sum(vnoise(q * f * 2 ** i, i) * 0.5 ** i for i in range(3)) / 1.75
                t = np.clip((t - 0.5) * 2.4 + 0.5, 0, 1)[:, None]
                out[sel, :3] = np.clip((np.array(low) * (1 - t) + t) * shade[vi[sel], None] * HIDE_HEADROOM, 0, 1)
            at = me.color_attributes.new("Hide", "FLOAT_COLOR", "CORNER")
            at.data.foreach_set("color", out.ravel())
            me.color_attributes.active_color = at
        self.painted = True
        self._merge()

    def _merge(self):
        """One mesh per joint (eyes stay apart: they cast no shadow; a crown, a sac and an array too: they break off; held things so the hitbox audit measures the body), so spikes and claws cost no draw calls."""
        groups = {}
        for ob in self.objects:
            joint, what = ob.name.split("__", 1)
            groups.setdefault((joint, next((w for w in ("eyes", "bellpiece", "crown", "sac1", "sac2", "sac3", "sac4", "sac5", "sac", "array", "mane", "antlers", "staff", "banner", "shield", "disk", "gem_sun", "gem_moon", "gem_star") if what.startswith(w)), "body")), []).append(ob)
        self.objects = []
        for (joint, what), obs in groups.items():
            bpy.ops.object.select_all(action="DESELECT")
            for ob in obs:
                ob.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            if len(obs) > 1:
                bpy.ops.object.join()
            obs[0].name = f"{joint}__{what}"
            self.objects.append(obs[0])

    def write(self, glb_path, blend_path=None):
        # Joint empties for the .blend (and readable hierarchy in the glb).
        empties = {}
        bent = self._armature() if self.bends else set()
        for j in self.rig["joints"]:
            if j["name"] in bent:   # a bone, not an empty
                continue
            e = bpy.data.objects.new(j["name"], None)
            e.empty_display_size = 0.08
            e.location = to_blender(self.origin(j["name"])).tolist()
            bpy.context.scene.collection.objects.link(e)
            empties[j["name"]] = e
        bpy.context.view_layer.update()
        for j in self.rig["joints"]:
            if j["parent"] in empties and j["name"] in empties:
                ch = empties[j["name"]]
                mw = ch.matrix_world.copy()
                ch.parent = empties[j["parent"]]
                ch.matrix_world = mw
        bpy.context.view_layer.update()
        for ob in self.objects:
            jn = ob.name.split("__")[0]
            if jn in empties:
                mw = ob.matrix_world.copy()
                ob.parent = empties[jn]
                ob.matrix_world = mw
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", export_yup=True,
                                  export_apply=True, export_animations=False, export_cameras=False,
                                  export_lights=False, **({"export_vertex_color": "ACTIVE"} if getattr(self, "painted", False) else {}))
        if blend_path:
            bpy.context.preferences.filepaths.save_version = 0   # no .blend1 backups
            bpy.ops.wm.save_as_mainfile(filepath=blend_path, compress=True)
        return sum(tri_count(o) for o in self.objects)
