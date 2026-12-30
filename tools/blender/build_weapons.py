"""Builds EvoShard's held weapons in Blender: art/weapons/<family>.glb for the game and
art/weapons/src/<family>.blend to open by hand (art README §7, Weapon models; skill weapon-family).

    python build_weapons.py [id ...]          # with Blender's Python module (pip install bpy)

Hard-surface, hand-built in Godot coordinates in the weapon's own space: the grip at the origin,
-z along the blade or barrel, +y up when held at rest (worn fist weapons lie along -y, the arm).
Material slots are names only; `ModelLibrary.weapon_shape` swaps each for the game's material, so
the family's metal tint, the grade's trim and the elements' glow still come from data:
    metal  the family's steel (tinted by family)      edge   its bright, honed edges and bevels
    dark   guards, sockets, bands (the GRADE's metal) grip   leather and wood
    cloth  wraps, tassels, pennants (the weapon's colour, dulled)
    glow   aether: gems, lenses, vents (the weapon's colour, lit)   bone  horn and tusk accents
Primitives beyond build_props': `blade` (a lofted blade with real bevels, a fuller, curve and taper),
`plate` (a 2D outline made into a bevelled slab: axe heads, guards, stocks), `lathe` (pommels,
shafts, barrels, bells), `tube` (claws, hoses, chain links, swept bars) and `ball`.
Every weapon has a triangle budget (BUDGET, counted with every tier part on); the build fails if one goes over.
Tier parts (step 138, art README §7 The grade): geometry built inside `with w.tier(n):` gets slots named
"<slot>_g<n>" and shows only from grade n up (1 Beta ... 6 Omega); `ModelLibrary._weapon_mesh_at` drops
the rest. One small addition per grade, stacking; never past the family's reach or bounds.
Shapes (steps 625 and 630, art README §7 A model at every grade): geometry inside `with w.shape(g):` shows at
grade g alone (0 Alpha ... 6 Omega), `w.shape(a, b)` from a to b: slots "<slot>_g<from>to<to>". What stands
outside (the grip, the pommel) is shared by every grade. The budget holds for what one grade shows, not for the file.
"""
import contextlib
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402, I001 (bpy first: it makes bmesh importable)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import build_props as bp  # noqa: E402

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "weapons")
SRC = os.path.join(OUT, "src")

BASE_SLOTS = ["metal", "edge", "dark", "grip", "cloth", "glow", "bone"]
# Base slots, then each slot tagged with the grade its tier part first shows at (dark_g3: Delta up).
SLOTS = BASE_SLOTS + ["%s_g%d" % (s, g) for g in range(1, 7) for s in BASE_SLOTS]
# ... and the slots that also stop at a grade (metal_g3to4: Delta and Epsilon only).
SLOTS += ["%s_g%dto%d" % (s, a, b) for a in range(6) for b in range(a, 6) for s in BASE_SLOTS]
OMEGA = 6


def slot_tag(slot):
    """"metal_g3to4" -> ("metal", 3, 4); "dark_g3" -> ("dark", 3, 6); "edge" -> ("edge", 0, 6)."""
    base, _, tag = slot.partition("_g")
    lo, _, hi = tag.partition("to")
    return base, int(lo or 0), int(hi or OMEGA)


def slot_name(base, lo, hi):
    if hi == OMEGA:
        return "%s_g%d" % (base, lo) if lo else base
    return "%s_g%dto%d" % (base, lo, hi)


COLORS = {
    "metal": (0.62, 0.66, 0.72, 1), "edge": (0.9, 0.93, 0.98, 1), "dark": (0.22, 0.22, 0.25, 1),
    "grip": (0.3, 0.2, 0.12, 1), "cloth": (0.6, 0.25, 0.2, 1), "glow": (0.3, 0.85, 1.0, 1),
    "bone": (0.85, 0.8, 0.66, 1),
}
COLORS.update({s: COLORS[s.split("_g")[0]] for s in SLOTS if "_g" in s})
# build_props' Prop (bevelled boxes, cylinders, rings, wedges) is reused with the weapon slots.
bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)

# Triangle budgets: a weapon is held, drawn once or twice, but seen large in menus and the hand.
DEFAULT_BUDGET = 2200
# Per-weapon size trim applied about the model origin at build time (playtest 1: Breakers read too big).
SCALE = {"breakers": 0.85}
BUDGET = {"greatblade": 2800, "lance": 2800, "double_head_axe": 2600, "gauntlets": 2600, "breakers": 2600, "flail": 2400}

# --- Blade cross-sections: normalised (u across, v up) points and the slot of each segment ---
# e = the bright bevel, f = the flat, g = the groove of a fuller.


def section(kind, fd=0.55, fw=0.26):
    """The ring of a blade at one station. `fd` is the fuller's depth (0 = flush), `fw` its width."""
    if kind == "lens":
        return ([(-1, 0), (-.55, 1), (.55, 1), (1, 0), (.55, -1), (-.55, -1)], ["e", "f", "e", "e", "f", "e"])
    if kind == "fuller":
        v = 1 - fd * 0.8
        w = fw
        pts = [(-1, 0), (-.66, 1), (-w - .1, 1), (-w, v), (w, v), (w + .1, 1), (.66, 1), (1, 0),
               (.66, -1), (w + .1, -1), (w, -v), (-w, -v), (-w - .1, -1), (-.66, -1)]
        return (pts, ["e", "f", "g", "g", "g", "f", "e", "e", "f", "g", "g", "g", "f", "e"])
    if kind == "spine":     # single-edged: edge on the left, a thick flat spine on the right
        return ([(-1, 0), (-.15, 1), (.7, 1), (1, .55), (1, -.55), (.7, -1), (-.15, -1)],
                ["e", "f", "f", "f", "f", "f", "e"])
    if kind == "ridge":     # a thin needle or spear leaf: a raised midrib
        return ([(-1, 0), (-.2, .8), (0, 1), (.2, .8), (1, 0), (.2, -.8), (0, -1), (-.2, -.8)],
                ["e", "f", "f", "e", "e", "f", "f", "e"])
    raise KeyError(kind)


def S(z, hw, t, cx=0.0, cy=0.0, hl=None, fd=0.55, fw=0.26):
    """A blade station: position z along the blade, half-width (hl on the left if different),
    half-thickness t, the centre offset (cx, cy) for a curved blade, the fuller's depth and width."""
    return (z, hw if hl is None else hl, hw, t, cx, cy, fd, fw)


def _inset(poly, ks):
    """Each vertex of a CCW polygon moved inward by its own k (mitred)."""
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = poly[i - 1], poly[i], poly[(i + 1) % n]

        def inward(a, b):
            dx, dy = b[0] - a[0], b[1] - a[1]
            length = math.hypot(dx, dy) or 1.0
            return (-dy / length, dx / length)
        n1, n2 = inward(p0, p1), inward(p1, p2)
        mx, my = n1[0] + n2[0], n1[1] + n2[1]
        ml = math.hypot(mx, my)
        if ml < 1e-6:
            out.append(p1)
            continue
        mx, my = mx / ml, my / ml
        c = max(0.45, mx * n1[0] + my * n1[1])
        k = ks[i] / c
        out.append((p1[0] + mx * k, p1[1] + my * k))
    return out


def arc_line(ctrl, steps=4):
    """An arc_blade's control points smoothed: the line by Catmull-Rom, the widths straight between points
    (so they never overshoot)."""
    n = len(ctrl)
    pts = []
    for i in range(n - 1):
        p = [ctrl[max(i - 1, 0)], ctrl[i], ctrl[i + 1], ctrl[min(i + 2, n - 1)]]
        for k in range(steps):
            t = k / steps
            row = []
            for j in range(5):
                a, b, c, d = (q[j] for q in p)
                if j < 2:
                    row.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                                      + (3 * b - a - 3 * c + d) * t ** 3))
                else:
                    row.append(b + (c - b) * t)
            pts.append(row)
    pts.append(list(ctrl[-1]))
    return pts


class Weapon(bp.Prop):
    """One weapon: a bmesh in Godot space; every face carries a slot."""

    def _face(self, verts, slot, smooth=True):
        uniq = []
        for v in verts:
            if v not in uniq:
                uniq.append(v)
        if len(uniq) < 3:
            return None
        try:
            f = self.bm.faces.new(uniq)
        except ValueError:
            return None
        f.material_index = SLOTS.index(slot)
        f.smooth = smooth
        return f

    @contextlib.contextmanager
    def _only(self, lo, hi):
        """Everything built in the block shows from grade `lo` to `hi`, within any block around or inside it."""
        before = set(self.bm.faces)
        yield
        for f in self.bm.faces:
            if f not in before:
                base, a, b = slot_tag(SLOTS[f.material_index])
                a, b = max(a, lo), min(b, hi)
                if a > b:
                    raise ValueError("%s: a part no grade shows (tier %d in a shape that ends at %d)" % (self.name, a, b))
                f.material_index = SLOTS.index(slot_name(base, a, b))

    def tier(self, grade):
        """Everything built in the block is a tier part: shown only from `grade` up (1 Beta .. 6 Omega)."""
        return self._only(grade, OMEGA)

    @contextlib.contextmanager
    def shape(self, first, last=None):
        """Everything built in the block belongs to one silhouette: shown at grade `first` alone, or up to `last`."""
        before = set(self.bm.verts)
        with self._only(first, first if last is None else last):
            yield
        self.__dict__.setdefault("shape_verts", []).append([v for v in self.bm.verts if v not in before])

    # --- blades ------------------------------------------------------------------------------
    def blade(self, stations, kind="fuller", flat="metal", edge="edge", groove="dark", caps=True):
        """A blade lofted along -z through its stations (z, half-width, half-thickness ...)."""
        n = len(section(kind)[0])
        rings = []
        for (z, hl, hr, t, cx, cy, fd, fw) in stations:
            pts, _ = section(kind, fd, fw)
            ring = []
            for (u, v) in pts:
                x = cx + (u * hr if u >= 0 else u * hl)
                ring.append(self.bm.verts.new((x, cy + v * t, z)))
            rings.append(ring)
        names = {"e": edge, "f": flat, "g": groove}
        segs = section(kind)[1]
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for k in range(n):
                self._face((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]), names[segs[k]])
        if caps:
            self._face(rings[0], flat, False)
            self._face(rings[-1], edge, False)

    def arc_blade(self, ctrl, kind="spine", steps=4, **kw):
        """A blade that may hook or bow sideways, which `blade` (rings square to z) can't: control points
        (x, z, left half-width, right half-width, half-thickness) smoothed into a curve lying flat (`arc_line`),
        each ring square to it. Left is -x for a blade heading along -z."""
        pts = arc_line(ctrl, steps)
        start = set(self.bm.verts)
        self.blade([S(-i, hr, t, hl=hl, fd=0.0) for i, (_, _, hl, hr, t) in enumerate(pts)], kind, **kw)
        for v in self.bm.verts:
            if v in start:
                continue
            i = int(round(-v.co.z))
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
            d = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            v.co = Vector((pts[i][0] - d.y * v.co.x, v.co.y, pts[i][1] + d.x * v.co.x))

    # --- plates ------------------------------------------------------------------------------
    def plate(self, poly, t, plane="zy", at=(0, 0, 0), slot="metal", edge="edge", k=0.03, smooth=False):
        """A 2D outline made a slab: an edge line at the middle, chamfered back by `k` (a number,
        or one per vertex: 0 leaves a blunt wall) to faces `t` either side. plane "zy" stands it
        in the weapon's side (thickness across x), "xz" lies it flat (thickness up), "xy" faces it
        forward (thickness along z)."""
        poly = [tuple(p) for p in poly]
        ks = [k] * len(poly) if not isinstance(k, (list, tuple)) else list(k)
        area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                   for i in range(len(poly)))
        if area < 0:
            poly.reverse()
            ks.reverse()
        inner = _inset(poly, ks)
        n = len(poly)

        def at3(p, d):
            a, b = p
            if plane == "zy":
                v = (d, b, a)
            elif plane == "xz":
                v = (a, d, b)
            else:
                v = (a, b, d)
            return (v[0] + at[0], v[1] + at[1], v[2] + at[2])
        e = [self.bm.verts.new(at3(p, 0.0)) for p in poly]
        top = [self.bm.verts.new(at3(p, t)) for p in inner]
        bot = [self.bm.verts.new(at3(p, -t)) for p in inner]
        for i in range(n):
            j = (i + 1) % n
            s = edge if max(ks[i], ks[j]) > 0.003 else slot
            self._face((e[i], e[j], top[j], top[i]), s, smooth)
            self._face((e[j], e[i], bot[i], bot[j]), s, smooth)
        self._face(top, slot, smooth)
        self._face(bot, slot, smooth)

    # --- round things ------------------------------------------------------------------------
    def _connect(self, rings, slot, closed=False, cap=True, smooth=True):
        count = len(rings)
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1 or len(b) == 1:
                one, many = (a[0], b) if len(a) == 1 else (b[0], a)
                for k in range(len(many)):
                    self._face((one, many[k], many[(k + 1) % len(many)]), slot, smooth)
                continue
            m = len(a)
            for k in range(m):
                self._face((a[k], a[(k + 1) % m], b[(k + 1) % m], b[k]), slot, smooth)
        if cap and not closed:
            for ring in (rings[0], rings[-1]):
                if len(ring) > 2:
                    self._face(ring, slot, False)

    def lathe(self, prof, slot="metal", segs=14, at=(0, 0, 0), d=(0, 0, -1), squash=1.0, twist=0.0,
              smooth=True, phase=0.0):
        """A solid of revolution: prof is [(s, r), ...] along the axis from `at` in direction d
        (s = 0 at `at`); squash flattens it (local y); twist spins the section per metre."""
        m = Matrix.Translation(Vector(at)) @ bp._align_z(Vector(d))
        rings = []
        for (s, r) in prof:
            if r < 1e-4:
                rings.append([self.bm.verts.new(m @ Vector((0, 0, s)))])
                continue
            ring = []
            for k in range(segs):
                a = phase + 2 * math.pi * k / segs + math.radians(twist) * s
                ring.append(self.bm.verts.new(m @ Vector((math.cos(a) * r, math.sin(a) * r * squash, s))))
            rings.append(ring)
        self._connect(rings, slot, smooth=smooth)

    def tube(self, path, radii, slot="metal", segs=8, closed=False, squash=1.0, smooth=True, cap=True):
        """A round bar swept along a polyline, its radius given per point (or one number)."""
        pts = [Vector(p) for p in path]
        n = len(pts)
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * n

        def tang(i):
            if closed:
                return (pts[(i + 1) % n] - pts[i - 1]).normalized()
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
            return (b - a).normalized()
        t0 = tang(0)
        ref = Vector((0, 1, 0)) if abs(t0.dot(Vector((0, 1, 0)))) < 0.95 else Vector((1, 0, 0))
        nrm = (ref - t0 * ref.dot(t0)).normalized()
        rings = []
        for i in range(n):
            t = tang(i)
            nrm = nrm - t * nrm.dot(t)
            nrm = nrm.normalized() if nrm.length > 1e-6 else Vector((0, 1, 0))
            b = t.cross(nrm)
            r = radii[i]
            if r < 1e-4:
                rings.append([self.bm.verts.new(pts[i])])
                continue
            ring = []
            for k in range(segs):
                a = 2 * math.pi * k / segs
                ring.append(self.bm.verts.new(pts[i] + nrm * math.cos(a) * r + b * math.sin(a) * r * squash))
            rings.append(ring)
        self._connect(rings, slot, closed=closed, cap=cap, smooth=smooth)

    def ball(self, c, r, slot="metal", scale=(1, 1, 1), segs=10, smooth=True, rot=(0, 0, 0)):
        m = (Matrix.Translation(Vector(c)) @ bp._euler(rot) @
             Matrix.Diagonal((r * scale[0], r * scale[1], r * scale[2], 1.0)))
        res = bmesh.ops.create_uvsphere(self.bm, u_segments=segs, v_segments=max(4, segs // 2 + 1),
                                        radius=1.0, matrix=m)
        for v in res["verts"]:
            for f in v.link_faces:
                f.material_index = SLOTS.index(slot)
                f.smooth = smooth

    def gem(self, c, r, h, slot="glow", segs=6, d=(0, 1, 0)):
        """A faceted crystal: a double pyramid along d."""
        self.lathe([(-h, 0), (0, r), (h, 0)], slot, segs=segs, at=c, d=d, smooth=False)

    def spike(self, a, b, r, slot="dark", segs=8, r2=0.0):
        """A cone (or taper) from a to b."""
        d = Vector(b) - Vector(a)
        self.lathe([(0, r), (d.length, r2)], slot, segs=segs, at=a, d=tuple(d))

    def placed(self, matrix, fn):
        """Build whatever `fn` makes in its own frame, then move it by `matrix` (flanges round a
        mace head, chain links turned in turn, claws spread across a hand)."""
        before = set(self.bm.verts)
        fn()
        new = [v for v in self.bm.verts if v not in before]
        bmesh.ops.transform(self.bm, matrix=matrix, verts=new)

    @contextlib.contextmanager
    def side(self):
        """What is built flat in the block (blade tools, plane "xz") stands upright instead: -x is the edge side
        and points down, +x the back and up. For axes, hammers and gun fins."""
        before = set(self.bm.verts)
        yield
        bmesh.ops.transform(self.bm, matrix=Matrix.Rotation(math.radians(90), 4, "Z"),
                            verts=[v for v in self.bm.verts if v not in before])

    def build(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        shaped = self.__dict__.get("shape_verts", [])      # welded apart: shapes overlap but never show together
        inside = {v for vs in shaped for v in vs}
        for vs in [[v for v in self.bm.verts if v not in inside]] + shaped:
            bmesh.ops.remove_doubles(self.bm, verts=vs, dist=1e-5)
        k = SCALE.get(self.name, 1.0)
        if k != 1.0:
            bmesh.ops.scale(self.bm, vec=(k, k, k), space=Matrix.Identity(4), verts=self.bm.verts)
        bmesh.ops.transform(self.bm, matrix=bp.TO_BLENDER, verts=self.bm.verts)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for s in SLOTS:
            me.materials.append(bp.material(s))
        me.set_sharp_from_angle(angle=math.radians(28))
        used = sorted({p.material_index for p in me.polygons})
        remap = {o: n for n, o in enumerate(used)}
        idx = [remap[p.material_index] for p in me.polygons]
        me.materials.clear()
        for o in used:
            me.materials.append(bp.material(SLOTS[o]))
        me.polygons.foreach_set("material_index", idx)
        me.update()
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def grip_wrap(w, z0, z1, r, slot="grip", step=0.012, bump=0.0035, segs=12, squash=0.9, at_x=0.0):
    """A wrapped grip: a ribbed lathe from z0 to z1 (z0 nearer the pommel)."""
    n = max(2, int(abs(z1 - z0) / step))
    prof = []
    for i in range(n + 1):
        s = i / n
        prof.append((s * abs(z1 - z0), r + (bump if i % 2 else 0.0)))
    w.lathe(prof, slot, segs=segs, at=(at_x, 0, z0), d=(0, 0, 1 if z1 > z0 else -1), squash=squash)


def _barb(w, root, tip, half=0.035, t=0.01):
    """A flat thorn from a blade's body (root, inside it) out to tip, in the plane of the blade."""
    d = Vector((tip[0] - root[0], tip[1] - root[1])).normalized()
    w.plate([(root[0] - d.y * half, root[1] + d.x * half), tip, (root[0] + d.y * half, root[1] - d.x * half)], t, "xz", k=0.007)


def _mirror(ctrl):
    return [(-x, z, hr, hl, t) for x, z, hl, hr, t in ctrl]


def _on_line(ctrl, z0, z1, off=0.0, half=0.006, flip=1):
    """A strip outline (x, z) riding an arc_blade's own curve from z0 to z1, `off` to the right of it."""
    line = []
    for p in arc_line(ctrl):
        if z1 <= p[1] <= z0:
            line.append((flip * (p[0] + off), p[1]))
        elif line:
            break                                 # a blade that curls back passes these heights again
    return [(x - half, z) for x, z in line] + [(x + half, z) for x, z in reversed(line)]


def _moon(cx, cz, r, a0, a1, hw, t=0.012, n=9):
    """An arc_blade line along a circle, fat in the middle and thin at both horns: angles in degrees, 0 = +x, 90 = -z."""
    out = []
    for i in range(n):
        u = i / (n - 1)
        a = math.radians(a0 + (a1 - a0) * u)
        f = math.sin(math.pi * u) ** 0.7 if 0 < i < n - 1 else 0.0
        out.append((cx + math.cos(a) * r, cz - math.sin(a) * r, hw * f + 0.002, hw * f + 0.002, 0.003 + (t - 0.003) * f))
    return out


def _slab(w, pts, t=0.022, k=0.03, slot="metal", sx=1, edge="edge"):
    """A flat bevelled plate in the plane of the blade; sx = -1 mirrors it."""
    w.plate([(x * sx, z) for x, z in pts], t, "xz", slot=slot, edge=edge, k=k)


def _strips(w, ctrl, z0, z1, off, half, slot="dark", y=0.0135):
    """The same inlay on both faces of an arc_blade (y: just above its flat)."""
    for s_ in (-1, 1):
        w.plate(_on_line(ctrl, z0, z1, off, half), 0.004, "xz", at=(0, s_ * y, 0), slot=slot, edge=slot, k=0.0)


# --- The weapons --------------------------------------------------------------------------------
# Each builder is written for the game's 1.6 m wielder and keeps its family's reach (the tests pin
# the orderings: greatblade > longblade > twinblades, the thin axe reaches furthest, the rifle is
# longer than the scattergun and the handcannon fatter than the rifle).


def longblade(w):
    """A knight's sword, a new blade at every grade on one ribbed grip and faceted pommel: arming sword, falchion,
    sabre with a knuckle bow, sword-breaker, winged partisan, lightning bolt, and Omega's halo sword."""
    with w.shape(0):
        st = [S(-0.14, 0.056, 0.012, fd=0.9, fw=0.2), S(-0.45, 0.053, 0.0115, fd=0.9, fw=0.2),
              S(-0.75, 0.045, 0.0105, fd=0.7, fw=0.18), S(-0.9, 0.036, 0.009, fd=0.3, fw=0.15),
              S(-1.0, 0.022, 0.007, fd=0.0), S(-1.07, 0.008, 0.004, fd=0.0), S(-1.1, 0.003, 0.002, fd=0.0)]
        w.blade(st, "fuller")
        # ricasso and guard
        w.box((0, 0, -0.135), (0.06, 0.03, 0.05), "dark", 0.008)
        for s in (-1, 1):
            w.tube([(s * 0.03, 0, -0.12), (s * 0.09, 0, -0.128), (s * 0.15, 0, -0.125), (s * 0.19, 0, -0.1),
                    (s * 0.205, 0, -0.07)], [0.02, 0.018, 0.015, 0.013, 0.011], "dark", segs=8)
            w.ball((s * 0.208, 0, -0.062), 0.022, "dark", segs=8)
        w.ball((0, 0, -0.12), 0.032, "dark", scale=(1, 0.8, 1), segs=10)
        w.gem((0, 0.027, -0.12), 0.013, 0.014, "glow", segs=6)
    with w.shape(1):
        w.arc_blade(LONG_FALCHION, "spine")
        w.box((0, 0, -0.125), (0.3, 0.036, 0.034), "dark", 0.008)
        for s_ in (-1, 1):
            w.ball((s_ * 0.155, 0, -0.125), 0.026, "dark", segs=8)
    with w.shape(2):
        w.arc_blade(LONG_SABRE, "spine")
        w.ball((0, 0, -0.12), 0.036, "dark", scale=(1.2, 0.8, 1), segs=10)
        w.tube([(-0.03, 0, -0.125), (-0.11, 0, -0.115), (-0.145, 0, -0.03), (-0.125, 0, 0.07), (-0.04, 0, 0.135)],
               [0.018, 0.016, 0.014, 0.013, 0.012], "dark", segs=8)                                    # the knuckle bow
        w.tube([(0.03, 0, -0.125), (0.1, 0, -0.12), (0.15, 0, -0.08)], [0.017, 0.015, 0.006], "dark", segs=8)
    with w.shape(3):
        w.blade([S(z, hr, t, hl=hl, fd=fd, fw=0.2) for z, hl, hr, t, fd in [
            (-0.14, 0.05, 0.05, 0.013, 0.8), (-0.86, 0.062, 0.035, 0.012, 0.8), (-0.98, 0.05, 0.03, 0.01, 0.3),
            (-1.1, 0.003, 0.003, 0.003, 0.0)]], "fuller")
        for i in range(6):                                                                             # the comb that catches blades
            z = -0.27 - i * 0.105
            w.plate([(0.02, z + 0.03), (0.135, z + 0.012), (0.15, z - 0.02), (0.13, z - 0.034), (0.02, z - 0.034)], 0.01, "xz", k=0.007)
        for s_ in (-1, 1):
            w.tube([(0, 0, -0.12), (s_ * 0.1, 0, -0.12), (s_ * 0.17, 0, -0.15), (s_ * 0.19, 0, -0.23)], [0.024, 0.02, 0.016, 0.003], "dark", segs=8)
    with w.shape(4):
        w.blade([S(-0.14, 0.04, 0.014), S(-0.6, 0.034, 0.013), S(-0.72, 0.05, 0.012), S(-0.84, 0.092, 0.012), S(-0.95, 0.07, 0.01),
                 S(-1.1, 0.003, 0.003)], "ridge")
        for line in (LONG_WING, _mirror(LONG_WING)):
            w.arc_blade(line, "lens", steps=3)
        w.lathe([(0, 0.042), (0.03, 0.048), (0.075, 0.042)], "dark", segs=8, at=(0, 0, -0.47), d=(0, 0, -1), smooth=False)
        w.box((0, 0, -0.125), (0.26, 0.036, 0.034), "dark", 0.008)
        w.box((0, 0, -0.19), (0.17, 0.034, 0.028), "dark", 0.007)
    with w.shape(5):
        w.plate(LONG_BOLT, 0.013, "xz", k=0.02)
        _wing_guard(w, 1.1, -0.03)
    with w.shape(6):
        w.blade([S(-0.12, 0.034, 0.013), S(-0.44, 0.036, 0.013), S(-0.58, 0.082, 0.013), S(-0.82, 0.066, 0.012), S(-1.1, 0.003, 0.003)], "lens")
        w.tube([(math.cos(a) * 0.175, 0, -0.31 + math.sin(a) * 0.175) for a in [k * math.pi / 12 for k in range(24)]], 0.017, "dark",
               segs=6, closed=True)                                                                     # the halo
        for a in (-20, 15, 50):                                                                         # its rays
            for s_ in (-1, 1):
                c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
                _barb(w, (s_ * c * 0.17, -0.31 - d * 0.17), (s_ * c * (0.31 + a * 0.0006), -0.31 - d * 0.31), 0.03, 0.011)
        w.ball((0, 0, -0.12), 0.036, "dark", scale=(1.2, 0.8, 1), segs=10)
    grip_wrap(w, 0.1, -0.1, 0.027)
    w.lathe([(0.0, 0.026), (0.02, 0.046), (0.045, 0.05), (0.07, 0.04), (0.08, 0.0)], "dark", segs=8,
            at=(0, 0, 0.1), d=(0, 0, 1), smooth=False)


# The lines of the later Longblades (arc_blade control points: x, z, left and right half-width, half-thickness).
LONG_FALCHION = [(0.0, -0.13, 0.04, 0.034, 0.013), (0.0, -0.4, 0.05, 0.034, 0.013), (-0.02, -0.68, 0.084, 0.04, 0.013),
                 (-0.025, -0.88, 0.118, 0.045, 0.012), (0.01, -1.01, 0.085, 0.032, 0.01), (0.05, -1.1, 0.002, 0.002, 0.003)]
LONG_SABRE = [(0.0, -0.13, 0.036, 0.03, 0.013), (-0.065, -0.34, 0.042, 0.03, 0.013), (-0.095, -0.58, 0.046, 0.03, 0.012),
              (-0.06, -0.8, 0.046, 0.028, 0.011), (0.035, -0.98, 0.034, 0.02, 0.009), (0.16, -1.1, 0.002, 0.002, 0.003)]
LONG_WING = [(-0.01, -0.5, 0.026, 0.026, 0.011), (-0.11, -0.52, 0.03, 0.03, 0.011), (-0.19, -0.61, 0.026, 0.026, 0.01),
             (-0.205, -0.75, 0.002, 0.002, 0.003)]
# The bolt is an outline (x, z), not a line: its steps are too sharp for arc_blade.
LONG_BOLT = [(-0.045, -0.13), (-0.12, -0.5), (0.0, -0.465), (-0.085, -0.82), (0.02, -0.785), (0.0, -1.1),
             (0.13, -0.69), (0.035, -0.725), (0.135, -0.37), (0.035, -0.405), (0.045, -0.13)]



def honed_axe(w):
    """A one-bladed battle axe, a new head at every grade on one ironbound haft: a bearded axe with a hammer poll, a
    butcher's cleaver, a bardiche, a wide dane axe, a wave-toothed blade, a dragon's three claws, and Omega's
    great moon with a wing behind it."""
    grip_wrap(w, 0.14, -0.2, 0.03)
    w.lathe([(0.0, 0.03), (0.6, 0.027)], "grip", segs=12, at=(0, 0, -0.2), d=(0, 0, -1))
    w.lathe([(0.0, 0.032), (0.025, 0.05), (0.06, 0.045), (0.08, 0.0)], "dark", segs=8, at=(0, 0, 0.14),
            d=(0, 0, 1), smooth=False)
    for sx in (-1, 1):                                    # langets
        w.box((sx * 0.03, 0, -0.5), (0.012, 0.03, 0.3), "dark", 0.004)
    w.tube([(0, 0, 0.2), (0, -0.07, 0.22), (0, -0.16, 0.22), (0, -0.25, 0.2)], [0.018, 0.02, 0.022, 0.012],
           "cloth", segs=6)
    with w.shape(0):
        w.box((0, 0.0, -0.64), (0.085, 0.13, 0.17), "dark", 0.012)                       # the eye
        blade = [(-0.70, -0.03), (-0.78, -0.07), (-0.86, -0.15), (-0.91, -0.26), (-0.93, -0.35), (-0.86, -0.405),
                 (-0.72, -0.435), (-0.58, -0.415), (-0.47, -0.365), (-0.41, -0.29), (-0.44, -0.23),
                 (-0.50, -0.17), (-0.56, -0.1), (-0.57, -0.03)]
        ks = [0, 0.02, 0.03, 0.04, 0.05, 0.055, 0.055, 0.055, 0.05, 0.04, 0.03, 0.025, 0.02, 0]
        w.plate(blade, 0.024, "zy", slot="metal", edge="edge", k=ks)
        # an engraved chevron on the blade
        w.plate([(-0.66, -0.22), (-0.72, -0.3), (-0.6, -0.3)], 0.03, "zy", slot="dark", k=0.0)
        # hammer poll, beak and top spike
        w.box((0, 0.1, -0.6), (0.08, 0.09, 0.12), "metal", 0.012)
        w.box((0, 0.1, -0.6), (0.084, 0.03, 0.125), "dark", 0.004)
        w.spike((0, 0.1, -0.54), (0, 0.1, -0.4), 0.032, "metal", 6, 0.006)
        w.spike((0, 0.14, -0.62), (0, 0.3, -0.62), 0.03, "edge", 6, 0.005)
    with w.side():
        with w.shape(1):
            w.box((0, 0, -0.66), (0.13, 0.085, 0.2), "dark", 0.012)
            _slab(w, [(-0.03, -0.57), (-0.12, -0.56), (-0.14, -0.4), (-0.4, -0.4), (-0.42, -0.47), (-0.42, -0.86), (-0.36, -0.93), (-0.03, -0.75)],
                  0.024, 0.03)
            w.box((0.1, 0, -0.66), (0.12, 0.07, 0.12), "metal", 0.012)
        with w.shape(2):
            w.arc_blade([(-0.03, -0.27, 0.004, 0.004, 0.004), (-0.13, -0.38, 0.04, 0.03, 0.018), (-0.19, -0.55, 0.075, 0.04, 0.022),
                         (-0.18, -0.74, 0.075, 0.04, 0.022), (-0.1, -0.87, 0.04, 0.025, 0.014), (0.03, -0.93, 0.003, 0.003, 0.004)], "spine")
            for z in (-0.47, -0.7):
                w.box((-0.06, 0, z), (0.18, 0.06, 0.07), "dark", 0.01)
            w.spike((0.02, 0, -0.7), (0.2, 0, -0.64), 0.03, "edge", 6, 0.004)
        with w.shape(3):
            w.box((0, 0, -0.66), (0.13, 0.085, 0.14), "dark", 0.012)
            _slab(w, [(-0.04, -0.61), (-0.18, -0.6), (-0.3, -0.5), (-0.37, -0.36), (-0.425, -0.5), (-0.44, -0.65), (-0.425, -0.8),
                      (-0.37, -0.93), (-0.3, -0.8), (-0.18, -0.71), (-0.04, -0.71)], 0.022, 0.028)
            _slab(w, [(0.04, -0.6), (0.22, -0.66), (0.04, -0.72)], 0.022, 0.02)
            studs(w, [(x, y, -0.66) for x in (-0.035, 0.035) for y in (-0.046, 0.046)], 0.016)
        with w.shape(4):
            w.box((0, 0, -0.62), (0.13, 0.085, 0.24), "dark", 0.012)
            _slab(w, [(-0.03, -0.52), (-0.18, -0.46), (-0.28, -0.34), (-0.31, -0.44), (-0.4, -0.45), (-0.36, -0.54), (-0.44, -0.59), (-0.38, -0.67),
                      (-0.44, -0.74), (-0.36, -0.79), (-0.38, -0.9), (-0.24, -0.86), (-0.12, -0.93), (-0.03, -0.72)], 0.024, 0.026)
            _slab(w, [(-0.08, -0.57), (-0.25, -0.5), (-0.27, -0.62), (-0.25, -0.76), (-0.08, -0.69)], 0.028, 0.0, "dark", edge="dark")
            for z in (-0.54, -0.7):
                w.spike((0.04, 0, z), (0.2, 0, z + 0.05), 0.03, "metal", 6, 0.004)
        with w.shape(5):
            w.box((0, 0, -0.64), (0.14, 0.09, 0.26), "dark", 0.014)
            for z, dz, r in ((-0.735, -0.165, 0.4), (-0.64, 0.0, 0.42), (-0.53, 0.12, 0.34)):                 # the claws
                w.arc_blade([(-0.03, z, 0.04, 0.04, 0.022), (-0.18, z + dz * 0.55 - 0.03, 0.045, 0.04, 0.022), (-r * 0.78, z + dz * 0.95 + 0.0, 0.034, 0.03, 0.018),
                             (-r, z + dz + 0.13, 0.003, 0.003, 0.004)], "lens")
            w.arc_blade([(0.03, -0.66, 0.035, 0.035, 0.02), (0.14, -0.7, 0.03, 0.03, 0.018), (0.24, -0.62, 0.003, 0.003, 0.004)], "lens")
            w.lathe([(0, 0.04), (0.05, 0.042), (0.09, 0.03), (0.13, 0.0)], "dark", segs=8, at=(0, 0, -0.8), d=(0, 0, -1))
            for y in (-1, 1):
                w.spike((0, y * 0.04, -0.6), (0, y * 0.09, -0.6), 0.018, "edge", 5, 0.002)
        with w.shape(6):
            w.box((0, 0, -0.64), (0.14, 0.09, 0.2), "dark", 0.014)
            w.arc_blade(_moon(-0.17, -0.64, 0.25, 70, 290, 0.055, 0.024, 11), "lens", steps=2)
            w.arc_blade(_moon(-0.17, -0.64, 0.245, 95, 265, 0.014, 0.03), "lens", steps=1, flat="glow", edge="glow")
            w.box((-0.2, 0, -0.64), (0.34, 0.036, 0.05), "dark", 0.008)
            w.gem((-0.17, 0, -0.64), 0.045, 0.04, "glow", segs=6)
            for i, (z, r) in enumerate(((-0.72, 0.3), (-0.64, 0.27), (-0.56, 0.22))):                       # the wing
                _barb(w, (0.04, z), (r, z + 0.13), 0.036, 0.014)
            w.spike((0, 0, -0.78), (0, 0, -0.93), 0.034, "edge", 8, 0.004)


def rifle(w):
    """A longrifle: wood stock and fore-end, a scope with an aether lens, a banded barrel ending
    in a muzzle brake, a lit seam along the receiver."""
    w.plate([(0.05, 0.05), (0.42, 0.075), (0.45, -0.1), (0.39, -0.145), (0.2, -0.075), (0.05, -0.03)],
            0.032, "zy", slot="grip", edge="grip", k=0.012)
    w.box((0, -0.07, 0.435), (0.06, 0.2, 0.03), "dark", 0.008)                       # butt pad
    w.box((0, -0.075, 0.025), (0.05, 0.15, 0.065), "grip", 0.012, rot=(-15, 0, 0))   # pistol grip
    w.box((0, 0.04, -0.1), (0.07, 0.1, 0.4), "metal", 0.012)                         # receiver
    w.box((0, 0.093, -0.1), (0.045, 0.015, 0.36), "dark", 0.004)                     # top rail
    for sx in (-1, 1):
        w.box((sx * 0.036, 0.04, -0.12), (0.004, 0.02, 0.22), "glow", 0.0)           # the lit seam
    w.box((0, -0.045, -0.12), (0.05, 0.1, 0.08), "dark", 0.01)                       # magazine
    w.box((0, -0.01, -0.46), (0.062, 0.07, 0.3), "grip", 0.01)                       # fore-end
    w.lathe([(0.0, 0.021), (0.55, 0.018)], "metal", segs=12, at=(0, 0.045, -0.3), d=(0, 0, -1))
    for z in (-0.44, -0.66, -0.8):
        w.lathe([(0.0, 0.026), (0.02, 0.026)], "dark", segs=12, at=(0, 0.045, z), d=(0, 0, -1))
    w.lathe([(0.0, 0.03), (0.07, 0.034), (0.075, 0.0)], "dark", segs=10, at=(0, 0.045, -0.88), d=(0, 0, -1))
    # scope on two mounts: ocular and objective bells, a lit lens
    w.lathe([(0.0, 0.028), (0.03, 0.036), (0.06, 0.03), (0.2, 0.03), (0.26, 0.045), (0.27, 0.045),
             (0.275, 0.0)], "metal", segs=14, at=(0, 0.145, 0.02), d=(0, 0, -1))
    w.lathe([(0.0, 0.04), (0.012, 0.04)], "glow", segs=14, at=(0, 0.145, -0.2525 - 0.0), d=(0, 0, -1))
    for z in (-0.04, -0.2):
        w.box((0, 0.108, z), (0.036, 0.05, 0.034), "dark", 0.006)


def gauntlets(w):
    """A plate gauntlet (worn: -y runs down the arm to the fist): a flared vambrace of two stacked
    bands over a cloth wrap, a heavy back-of-hand plate, four knuckle plates each with a spike,
    a thumb guard and an aether stone."""
    for i, (y, r) in enumerate([(0.34, 0.13), (0.24, 0.138)]):
        w.lathe([(0.0, r * 0.85), (0.02, r), (0.1, r * 0.92), (0.105, r * 0.82)],
                "dark" if i == 0 else "metal", segs=12, at=(0, y, 0), d=(0, -1, 0))
    w.lathe([(0.0, 0.105), (0.09, 0.1)], "cloth", segs=12, at=(0, 0.14, 0), d=(0, -1, 0))
    w.box((0, -0.06, 0.0), (0.27, 0.22, 0.25), "metal", 0.035)                       # the fist
    w.box((0, -0.01, 0.1), (0.2, 0.17, 0.06), "dark", 0.015)                         # back-of-hand plate
    for x in (-0.09, -0.03, 0.03, 0.09):
        w.box((x, -0.2, -0.01), (0.058, 0.09, 0.23), "metal", 0.014)
        w.box((x, -0.26, -0.0), (0.062, 0.05, 0.19), "edge", 0.016)
        w.spike((x, -0.285, -0.02), (x, -0.36, -0.02), 0.022, "edge", 6, 0.004)
    w.box((0.17, -0.06, -0.03), (0.08, 0.17, 0.1), "metal", 0.022, rot=(0, 0, -14))   # thumb
    w.box((0.18, -0.16, -0.04), (0.07, 0.07, 0.09), "edge", 0.018, rot=(0, 0, -14))
    w.gem((0, -0.04, 0.13), 0.03, 0.026, "glow", segs=6, d=(0, 0, 1))


def _short(ctrl, k):
    """The same line, k times as long from its root: a second prong."""
    return [(x, ctrl[0][1] + (z - ctrl[0][1]) * k, hl, hr, t) for x, z, hl, hr, t in ctrl]


def _wing_guard(w, k=1.0, dz=0.0):
    w.ball((0, 0, -0.1 + dz), 0.04, "dark", scale=(1.15, 0.75, 1), segs=10)
    for s_ in (-1, 1):
        w.plate([(s_ * 0.02, -0.125), (s_ * 0.1 * k, -0.12), (s_ * 0.19 * k, -0.03), (s_ * 0.09 * k, -0.07), (s_ * 0.02, -0.075)],
                0.013, "xz", at=(0, 0, dz), slot="dark", edge="dark", k=0.007)


def twinblades(w):
    """A pair of skirmishers (one in each hand), a new blade at every grade on one ringed, corded grip: kukri,
    leaf blade, wavy kris, hooked crescent, curled moon with a back hook, split fork, and Omega's feathered blade
    closed round a lit core."""
    with w.shape(0):
        st = []
        for z, hw in [(-0.08, 0.026), (-0.2, 0.036), (-0.34, 0.054), (-0.48, 0.064), (-0.6, 0.056),
                      (-0.69, 0.036), (-0.74, 0.014), (-0.765, 0.004)]:
            u = (-z - 0.08) / 0.7
            st.append(S(z, hw, 0.013, cx=0.16 * u * u, fd=0.0))
        w.blade(st, "spine")
        w.lathe([(0, 0.048), (0.014, 0.05)], "dark", segs=12, at=(0, 0, -0.075), d=(0, 0, -1))      # the guard disc
    with w.shape(1):
        w.blade([S(z, hw, t, fd=fd, fw=0.2) for z, hw, t, fd in [
            (-0.08, 0.03, 0.013, 0.8), (-0.18, 0.026, 0.013, 0.8), (-0.3, 0.05, 0.013, 0.8), (-0.44, 0.084, 0.013, 0.8),
            (-0.56, 0.082, 0.012, 0.6), (-0.67, 0.046, 0.01, 0.0), (-0.765, 0.003, 0.003, 0.0)]], "fuller")
        w.box((0, 0, -0.085), (0.17, 0.034, 0.028), "dark", 0.007)
        for s_ in (-1, 1):
            w.ball((s_ * 0.09, 0, -0.085), 0.021, "dark", segs=8)
    with w.shape(2):
        w.arc_blade(TWIN_KRIS, "lens")
        w.ball((0, 0, -0.085), 0.036, "dark", scale=(1.1, 0.75, 0.8), segs=10)
        for s_ in (-1, 1):                                                                              # an S of a guard
            w.tube([(0, 0, -0.085), (s_ * 0.06, 0, -0.088), (s_ * 0.1, 0, -0.085 - s_ * 0.025), (s_ * 0.11, 0, -0.085 - s_ * 0.07)],
                   [0.02, 0.017, 0.014, 0.004], "dark", segs=8)
    with w.shape(3):
        w.arc_blade(TWIN_HOOK, "spine")
        w.plate([(-0.085, -0.3), (-0.09, -0.41), (0.0, -0.33)], 0.011, "xz", k=0.007)    # a thorn on the back
        for s_ in (-1, 1):                                                                              # horns swept forward
            w.tube([(0, 0, -0.082), (s_ * 0.05, 0, -0.085), (s_ * 0.09, 0, -0.11), (s_ * 0.105, 0, -0.16)],
                   [0.024, 0.02, 0.015, 0.003], "dark", segs=8)
    with w.shape(4):
        w.arc_blade(TWIN_MOON, "spine")
        w.arc_blade(TWIN_BACK_HOOK, "lens", steps=3)
        w.ball((0, 0, -0.09), 0.038, "dark", scale=(1.1, 0.75, 1), segs=10)
        w.tube([(0, 0, -0.088), (0.07, 0, -0.09), (0.125, 0, -0.06), (0.14, 0, 0.0)], [0.022, 0.019, 0.014, 0.003], "dark", segs=8)
    with w.shape(5):
        w.arc_blade(TWIN_PRONG_L, "spine")
        w.arc_blade(_mirror(TWIN_PRONG_R), "lens")
        for x, z, dx in ((-0.185, -0.3, -0.06), (-0.195, -0.43, -0.055), (0.175, -0.28, 0.06)):          # barbs, swept back
            w.plate([(x + 0.034 * (1 if x < 0 else -1), z - 0.055), (x + dx, z + 0.045), (x + 0.034 * (1 if x < 0 else -1), z + 0.02)],
                    0.01, "xz", k=0.007)
        _wing_guard(w)
    with w.shape(6):
        w.arc_blade(TWIN_ALMOND, "spine", steps=3)
        w.arc_blade(_mirror(TWIN_ALMOND), "lens", steps=3)
        for s_ in (-1, 1):                                                                              # feathers, swept back
            for x, z, dx, dz in ((0.135, -0.27, 0.15, 0.12), (0.15, -0.39, 0.13, 0.13), (0.115, -0.52, 0.12, 0.13)):
                _barb(w, (s_ * x, z), (s_ * (x + dx), z + dz), 0.036, 0.011)
        w.blade([S(-0.1, 0.02, 0.012), S(-0.42, 0.018, 0.01), S(-0.6, 0.002, 0.003)], "lens", flat="glow", edge="glow")   # the core
        _wing_guard(w, 1.15)
    grip_wrap(w, 0.1, -0.07, 0.026)
    w.lathe([(0, 0.03), (0.02, 0.036), (0.035, 0.0)], "dark", segs=8, at=(0, 0, 0.1), d=(0, 0, 1), smooth=False)
    turns = [k * math.pi / 8 for k in range(16)]
    with w.shape(0):
        w.tube([(math.cos(a) * 0.036, math.sin(a) * 0.036, 0.175) for a in turns], 0.009, "dark", segs=6, closed=True)
        w.tube([(0, -0.03, 0.2), (0.02, -0.045, 0.27), (-0.015, -0.05, 0.34), (0.0, -0.045, 0.4)],
               [0.012, 0.012, 0.014, 0.006], "cloth", segs=6)
    with w.shape(1, OMEGA):                       # the ring lies flat with the blade: it meets the pommel and shows from above
        w.tube([(math.cos(a) * 0.036, 0, 0.168 + math.sin(a) * 0.036) for a in turns], 0.009, "dark", segs=6, closed=True)
        w.tube([(0, 0, 0.2), (0.02, -0.03, 0.27), (-0.015, -0.045, 0.34), (0.0, -0.045, 0.4)],
               [0.012, 0.012, 0.014, 0.006], "cloth", segs=6)


# The lines of the later Twinblades (arc_blade control points: x, z, left and right half-width, half-thickness).
TWIN_KRIS = [(0.0, -0.08, 0.03, 0.03, 0.013), (0.045, -0.18, 0.038, 0.038, 0.013), (-0.055, -0.3, 0.042, 0.042, 0.013),
             (0.055, -0.42, 0.042, 0.042, 0.013), (-0.045, -0.54, 0.038, 0.038, 0.012), (0.035, -0.655, 0.028, 0.028, 0.01),
             (0.0, -0.765, 0.002, 0.002, 0.003)]
TWIN_HOOK = [(0.0, -0.08, 0.026, 0.026, 0.013), (-0.04, -0.2, 0.036, 0.03, 0.013), (-0.105, -0.36, 0.052, 0.036, 0.014),
             (-0.115, -0.52, 0.066, 0.042, 0.014), (-0.035, -0.665, 0.066, 0.042, 0.013), (0.09, -0.715, 0.05, 0.03, 0.011),
             (0.195, -0.67, 0.024, 0.014, 0.008), (0.245, -0.61, 0.003, 0.003, 0.003)]
TWIN_MOON = [(0.0, -0.08, 0.026, 0.026, 0.013), (-0.045, -0.2, 0.034, 0.03, 0.013), (-0.11, -0.35, 0.044, 0.034, 0.014),
             (-0.12, -0.52, 0.056, 0.036, 0.014), (-0.035, -0.67, 0.058, 0.036, 0.013), (0.095, -0.715, 0.05, 0.03, 0.012),
             (0.205, -0.635, 0.04, 0.024, 0.011), (0.225, -0.51, 0.026, 0.016, 0.009), (0.155, -0.42, 0.002, 0.002, 0.003)]
TWIN_BACK_HOOK = [(-0.045, -0.205, 0.022, 0.022, 0.011), (-0.14, -0.26, 0.032, 0.032, 0.011), (-0.24, -0.21, 0.026, 0.026, 0.01),
                  (-0.27, -0.09, 0.002, 0.002, 0.003)]
TWIN_PRONG_L = [(-0.012, -0.09, 0.022, 0.022, 0.013), (-0.1, -0.17, 0.034, 0.024, 0.013), (-0.165, -0.31, 0.038, 0.024, 0.013),
                (-0.17, -0.48, 0.042, 0.022, 0.013), (-0.115, -0.64, 0.032, 0.018, 0.01), (-0.02, -0.765, 0.002, 0.002, 0.003)]
TWIN_PRONG_R = [(-0.012, -0.09, 0.022, 0.022, 0.013), (-0.1, -0.17, 0.032, 0.022, 0.013), (-0.155, -0.285, 0.034, 0.022, 0.013),
                (-0.15, -0.41, 0.028, 0.018, 0.011), (-0.095, -0.53, 0.002, 0.002, 0.003)]
TWIN_ALMOND = [(-0.012, -0.09, 0.022, 0.022, 0.013), (-0.11, -0.18, 0.034, 0.024, 0.013), (-0.16, -0.32, 0.038, 0.024, 0.013),
               (-0.14, -0.47, 0.038, 0.022, 0.013), (-0.075, -0.62, 0.034, 0.022, 0.012), (0.0, -0.765, 0.004, 0.004, 0.003)]


def greatblade(w):
    """A slab of a greatsword, a new blade at every grade on one long wrapped grip and heavy pommel, with horn in every
    guard: a stepped cleaver with a lit fuller, an executioner's flat-ended blade, a giant scimitar, a flame-edged
    blade, an axe-sword, a pair of toothed jaws, and Omega's three-bladed fan."""
    with w.shape(0):
        st = [S(-0.16, 0.085, 0.022, hl=0.085, fd=0.9, fw=0.26), S(-0.36, 0.13, 0.024, hl=0.14, fd=0.9, fw=0.26),
              S(-0.5, 0.15, 0.024, hl=0.15, fd=0.9, fw=0.26), S(-0.54, 0.125, 0.024, hl=0.15, fd=0.9, fw=0.26),
              S(-0.76, 0.125, 0.024, hl=0.15, fd=0.9, fw=0.26), S(-0.8, 0.15, 0.024, hl=0.15, fd=0.9, fw=0.26),
              S(-1.3, 0.15, 0.023, hl=0.15, fd=0.9, fw=0.26), S(-1.44, 0.13, 0.02, hl=0.07, fd=0.6, fw=0.2),
              S(-1.54, 0.05, 0.014, hl=0.015, fd=0.0), S(-1.58, 0.008, 0.006, hl=0.004, fd=0.0)]
        w.blade(st, "fuller", groove="glow")
        w.box((0, 0, -0.15), (0.14, 0.05, 0.08), "dark", 0.012)
        for s_ in (-1, 1):
            w.tube([(s_ * 0.06, 0, -0.15), (s_ * 0.14, 0, -0.16), (s_ * 0.22, 0.0, -0.13), (s_ * 0.27, 0.0, -0.06)],
                   [0.03, 0.026, 0.02, 0.006], "bone", segs=8)
            w.ball((s_ * 0.12, 0.0, -0.155), 0.028, "dark", segs=8)
    with w.shape(1):
        w.blade([S(z, hw, t, fd=0.9, fw=0.2) for z, hw, t in [(-0.16, 0.075, 0.022), (-0.34, 0.115, 0.024), (-0.9, 0.15, 0.024),
                 (-1.42, 0.215, 0.022), (-1.53, 0.2, 0.018), (-1.58, 0.13, 0.006)]], "fuller")
        w.box((0, 0, -0.15), (0.42, 0.055, 0.07), "dark", 0.014)
        for s_ in (-1, 1):
            w.spike((s_ * 0.2, 0, -0.15), (s_ * 0.29, 0, -0.15), 0.026, "bone", 8, 0.008)
    with w.shape(2):
        w.arc_blade(GREAT_SCIMITAR, "spine")
        _barb(w, (0.0, -0.8), (0.12, -0.67), 0.06, 0.016)
        w.ball((0, 0, -0.15), 0.06, "dark", scale=(1.2, 0.7, 0.9), segs=10)
        w.tube([(0.03, 0, -0.15), (0.15, 0, -0.16), (0.24, 0, -0.1), (0.27, 0, 0.02)], [0.032, 0.028, 0.02, 0.005], "bone", segs=8)
        w.tube([(-0.03, 0, -0.15), (-0.14, 0, -0.14), (-0.22, 0, -0.2), (-0.24, 0, -0.3)], [0.032, 0.028, 0.02, 0.005], "bone", segs=8)
    with w.shape(3):
        w.blade([S(-0.16, 0.08, 0.022, fd=0.9, fw=0.24)] + [S(-0.3 - i * 0.135, 0.175 if i % 2 else 0.095, 0.023, fd=0.9, fw=0.2) for i in range(9)]
                + [S(-1.58, 0.004, 0.005, fd=0.0)], "fuller")
        w.box((0, 0, -0.15), (0.16, 0.055, 0.08), "dark", 0.014)
        for s_ in (-1, 1):
            w.tube([(s_ * 0.06, 0, -0.15), (s_ * 0.17, 0, -0.16), (s_ * 0.25, 0, -0.22), (s_ * 0.27, 0, -0.33)], [0.032, 0.028, 0.02, 0.005], "bone", segs=8)
            w.ball((s_ * 0.13, 0, -0.157), 0.036, "dark", segs=8)
    with w.shape(4):
        w.blade([S(-0.16, 0.075, 0.024, fd=0.8, fw=0.24), S(-0.6, 0.085, 0.024, fd=0.8, fw=0.24), S(-1.3, 0.1, 0.022, fd=0.8, fw=0.24),
                 S(-1.44, 0.085, 0.018, fd=0.2), S(-1.58, 0.004, 0.005, fd=0.0)], "fuller")
        w.plate([(-0.05, -0.84), (-0.17, -0.8), (-0.3, -0.62), (-0.37, -0.8), (-0.395, -1.0), (-0.37, -1.2), (-0.3, -1.37), (-0.17, -1.2), (-0.05, -1.16)],
                0.018, "xz", k=[0, 0.02, 0.03, 0.05, 0.055, 0.05, 0.03, 0.02, 0])                       # the axe's crescent
        w.plate([(0.06, -0.92), (0.25, -0.98), (0.06, -1.1)], 0.018, "xz", k=0.014)                     # and its back spike
        w.box((0, 0, -0.15), (0.3, 0.055, 0.07), "dark", 0.014)
        for s_ in (-1, 1):
            w.tube([(s_ * 0.14, 0, -0.15), (s_ * 0.22, 0, -0.14), (s_ * 0.27, 0, -0.06)], [0.026, 0.022, 0.005], "bone", segs=8)
    with w.shape(5):
        w.arc_blade(GREAT_JAW, "spine")
        w.arc_blade(_mirror(_short(GREAT_JAW, 0.86)), "lens")
        for i, z in enumerate((-0.5, -0.68, -0.86, -1.04, -1.22)):                                      # teeth inside, by turns
            s_ = -1 if i % 2 == 0 else 1
            w.spike((s_ * (0.215 if z > -1.1 else 0.185), 0, z), (s_ * 0.03, 0, z - 0.07), 0.042, "bone", 6, 0.003)
        for s_, z in ((-1, -0.62), (-1, -0.95), (1, -0.72)):
            _barb(w, (s_ * 0.24, z), (s_ * 0.37, z + 0.14), 0.05, 0.016)
        w.box((0, 0, -0.16), (0.17, 0.06, 0.09), "dark", 0.016)
        for s_ in (-1, 1):
            w.tube([(s_ * 0.07, 0, -0.15), (s_ * 0.18, 0, -0.16), (s_ * 0.28, 0, -0.1), (s_ * 0.31, 0, 0.0)], [0.034, 0.03, 0.022, 0.005], "bone", segs=8)
    with w.shape(6):
        w.blade([S(-0.16, 0.08, 0.024, fd=0.9, fw=0.3), S(-0.5, 0.09, 0.024, fd=0.9, fw=0.3), S(-0.95, 0.15, 0.024, fd=0.9, fw=0.24),
                 S(-1.25, 0.13, 0.021, fd=0.8, fw=0.2), S(-1.58, 0.004, 0.005, fd=0.0)], "fuller", groove="glow")
        for line in (GREAT_FAN, _mirror(GREAT_FAN)):
            w.arc_blade(line, "spine" if line is GREAT_FAN else "lens")
        for s_ in (-1, 1):
            for z in (-0.5, -0.68):
                _barb(w, (s_ * 0.27, z), (s_ * 0.4, z + 0.17), 0.045, 0.014)
            w.tube([(s_ * 0.07, 0, -0.15), (s_ * 0.18, 0, -0.14), (s_ * 0.29, 0, -0.06), (s_ * 0.33, 0, 0.06)], [0.034, 0.03, 0.022, 0.005], "bone", segs=8)
        w.box((0, 0, -0.16), (0.19, 0.06, 0.09), "dark", 0.016)
    grip_wrap(w, 0.26, -0.1, 0.03)
    for z in (0.2, 0.0):
        w.lathe([(0, 0.034), (0.03, 0.034)], "cloth", segs=12, at=(0, 0, z), d=(0, 0, -1))
    w.lathe([(0, 0.03), (0.03, 0.06), (0.07, 0.065), (0.1, 0.04), (0.12, 0.0)], "dark", segs=6,
            at=(0, 0, 0.26), d=(0, 0, 1), smooth=False)


# The lines of the later Greatblades (arc_blade control points: x, z, left and right half-width, half-thickness).
GREAT_SCIMITAR = [(0.0, -0.15, 0.07, 0.06, 0.022), (-0.06, -0.45, 0.1, 0.075, 0.024), (-0.1, -0.8, 0.145, 0.095, 0.024),
                  (-0.07, -1.13, 0.18, 0.11, 0.022), (0.05, -1.4, 0.13, 0.075, 0.018), (0.24, -1.58, 0.003, 0.003, 0.004)]
GREAT_JAW = [(-0.03, -0.16, 0.05, 0.05, 0.024), (-0.17, -0.32, 0.07, 0.05, 0.024), (-0.235, -0.62, 0.085, 0.048, 0.024),
             (-0.225, -1.02, 0.09, 0.048, 0.023), (-0.16, -1.36, 0.065, 0.038, 0.018), (-0.045, -1.58, 0.003, 0.003, 0.004)]
GREAT_FAN = [(-0.03, -0.18, 0.045, 0.045, 0.021), (-0.17, -0.3, 0.055, 0.045, 0.021), (-0.26, -0.54, 0.06, 0.045, 0.02),
             (-0.28, -0.84, 0.05, 0.036, 0.017), (-0.235, -1.16, 0.003, 0.003, 0.004)]


def spear(w):
    """A war spear: a leaf head with a midrib and swept lugs, a ringed socket, a swallow-tailed
    pennon streaming from it, a wrapped grip and a butt spike."""
    st = [S(-1.5, 0.028, 0.014, fd=0.0), S(-1.58, 0.07, 0.018, fd=0.0), S(-1.68, 0.088, 0.019, fd=0.0),
          S(-1.78, 0.06, 0.016, fd=0.0), S(-1.86, 0.026, 0.01, fd=0.0), S(-1.9, 0.004, 0.004, fd=0.0)]
    w.blade(st, "ridge")
    w.lathe([(0, 0.03), (0.03, 0.04), (0.17, 0.034), (0.2, 0.046), (0.22, 0.03)], "dark", segs=10,
            at=(0, 0, -1.28), d=(0, 0, -1))
    for s_ in (-1, 1):                                                       # swept lugs
        w.plate([(s_ * 0.03, -1.49), (s_ * 0.1, -1.42), (s_ * 0.17, -1.33), (s_ * 0.1, -1.35), (s_ * 0.03, -1.4)],
                0.012, "xz", slot="metal", k=0.012)
    w.plate([(0.03, -1.3), (0.3, -1.2), (0.45, -1.12), (0.34, -1.08), (0.4, -0.98), (0.03, -1.1)], 0.005, "xz",
            slot="cloth", edge="cloth", k=0.0)
    w.lathe([(0.0, 0.02), (1.82, 0.019)], "grip", segs=10, at=(0, 0, -1.3), d=(0, 0, 1))
    grip_wrap(w, 0.15, -0.1, 0.024)
    w.lathe([(0, 0.022), (0.04, 0.036), (0.1, 0.0)], "dark", segs=8, at=(0, 0, 0.55), d=(0, 0, 1))
    w.spike((0, 0, 0.5), (0, 0, 0.62), 0.03, "dark", 8, 0.004)


def rapier(w):
    """A swept-hilt rapier: a long diamond needle, a cup guard, a knuckle bow and quillon arms
    ending in balls, a heavy faceted pommel with an aether stone."""
    st = [S(-0.15, 0.026, 0.013, fd=0.0), S(-0.6, 0.022, 0.011, fd=0.0), S(-1.0, 0.016, 0.008, fd=0.0),
          S(-1.09, 0.005, 0.004, fd=0.0), S(-1.12, 0.002, 0.002, fd=0.0)]
    w.blade(st, "ridge")
    w.lathe([(0.0, 0.085), (0.035, 0.07), (0.07, 0.04), (0.1, 0.012)], "dark", segs=14, at=(0, 0, -0.01),
            d=(0, 0, -1))
    w.lathe([(0, 0.03), (0.05, 0.018)], "metal", segs=8, at=(0, 0, -0.1), d=(0, 0, -1))       # ricasso
    w.tube([(0, -0.07, -0.02), (0, -0.1, 0.04), (0, -0.08, 0.1), (0, -0.04, 0.15)], [0.011] * 4, "dark", segs=6)
    for s_ in (-1, 1):
        w.tube([(s_ * 0.06, 0, -0.07), (s_ * 0.13, 0, -0.13), (s_ * 0.19, 0, -0.1), (s_ * 0.2, 0, -0.04)],
               [0.012] * 4, "dark", segs=6)
        w.ball((s_ * 0.2, 0, -0.035), 0.02, "dark", segs=8)
    grip_wrap(w, 0.14, 0.0, 0.019, bump=0.0025)
    w.lathe([(0, 0.02), (0.02, 0.045), (0.05, 0.045), (0.075, 0.0)], "dark", segs=6, at=(0, 0, 0.14),
            d=(0, 0, 1), smooth=False)
    w.gem((0, 0.0, 0.2), 0.014, 0.018, "glow", segs=6, d=(0, 0, 1))


def lance(w):
    """A knight's lance: a huge bell vamplate over the hand, a twist-fluted tapering shaft, an
    aether band at its root, a pennon flying toward the point."""
    w.lathe([(0.0, 0.075), (0.3, 0.06), (1.95, 0.012), (2.0, 0.0)], "metal", segs=8,
            at=(0, 0, -0.26), d=(0, 0, -1), twist=100, smooth=False)
    w.lathe([(0.0, 0.05), (0.04, 0.09), (0.12, 0.15), (0.2, 0.2), (0.215, 0.2), (0.215, 0.185),
             (0.0, 0.05)][:5], "dark", segs=16, at=(0, 0, 0.0), d=(0, 0, -1))
    w.lathe([(0.0, 0.2), (0.025, 0.2)], "edge", segs=16, at=(0, 0, -0.2), d=(0, 0, -1))
    w.lathe([(0.0, 0.082), (0.04, 0.082)], "glow", segs=12, at=(0, 0, -0.27), d=(0, 0, -1))
    w.lathe([(0.0, 0.082), (0.03, 0.078)], "dark", segs=12, at=(0, 0, -0.34), d=(0, 0, -1))
    grip_wrap(w, 0.36, 0.0, 0.032)
    w.lathe([(0, 0.032), (0.04, 0.06), (0.1, 0.05), (0.13, 0.0)], "dark", segs=8, at=(0, 0, 0.36), d=(0, 0, 1),
            smooth=False)
    w.plate([(0.01, -1.72), (0.3, -1.6), (0.5, -1.5), (0.38, -1.44), (0.44, -1.33), (0.01, -1.48)], 0.005, "xz",
            slot="cloth", edge="cloth", k=0.0)


def _axe_blade(w, half, zc, sign, ks):
    """One crescent bit of the double-headed axe: `half` is its outline as (distance along the
    haft from the centre, y) from the socket to the middle of the edge; mirrored about the centre."""
    front = [(zc - dz, sign * y) for dz, y in half]
    back = [(zc + dz, sign * y) for dz, y in reversed(half[:-1])]
    w.plate(front + back, 0.028, "zy", slot="metal", edge="edge", k=ks + list(reversed(ks[:-1])))


def double_head_axe(w):
    """A double-bit axe, a new pair of bits at every grade on one spiked haft: runed crescents, square cleavers, long
    beards, moons on slender necks, four stacked bits, bat wings, and Omega's sun of two rayed crescents."""
    zc = -0.74
    w.lathe([(0.0, 0.03), (1.0, 0.027)], "grip", segs=12, at=(0, 0, 0.1), d=(0, 0, -1))
    grip_wrap(w, 0.16, -0.12, 0.031)
    w.lathe([(0, 0.032), (0.03, 0.052), (0.07, 0.0)], "dark", segs=8, at=(0, 0, 0.16), d=(0, 0, 1), smooth=False)
    w.tube([(0, 0, 0.2), (0, -0.08, 0.22), (0, -0.17, 0.22), (0, -0.24, 0.2)], [0.018, 0.02, 0.02, 0.01],
           "cloth", segs=6)
    with w.shape(0):
        w.box((0, 0, zc), (0.1, 0.17, 0.21), "dark", 0.014)
        w.lathe([(0, 0.034), (0.02, 0.05)], "dark", segs=10, at=(0, 0, zc + 0.14), d=(0, 0, -1))
        half = [(0.0, 0.03), (0.06, 0.07), (0.12, 0.13), (0.19, 0.2), (0.22, 0.27), (0.19, 0.33), (0.11, 0.37), (0.0, 0.385)]
        ks = [0, 0.02, 0.03, 0.04, 0.05, 0.055, 0.055, 0.055]
        for sg in (-1, 1):
            _axe_blade(w, half, zc, sg, ks)
            w.plate([(zc, sg * 0.2), (zc - 0.045, sg * 0.25), (zc, sg * 0.31), (zc + 0.045, sg * 0.25)], 0.034, "zy",
                    slot="glow", edge="glow", k=0.0)
        w.spike((0, 0, zc - 0.1), (0, 0, zc - 0.24), 0.034, "edge", 8, 0.004)
    with w.shape(1, OMEGA):
        w.spike((0, 0, zc - 0.08), (0, 0, zc - 0.24), 0.034, "edge", 8, 0.004)
    with w.side():
        with w.shape(1):
            w.box((0, 0, zc), (0.17, 0.09, 0.2), "dark", 0.014)
            for s in (-1, 1):
                _slab(w, [(0.05, zc - 0.07), (0.17, zc - 0.08), (0.25, zc - 0.2), (0.35, zc - 0.21), (0.35, zc + 0.21),
                          (0.25, zc + 0.2), (0.17, zc + 0.08), (0.05, zc + 0.07)], 0.026, 0.028, sx=s)
        with w.shape(2):
            w.box((0, 0, zc), (0.17, 0.09, 0.16), "dark", 0.014)
            for s in (-1, 1):
                _slab(w, [(0.05, zc - 0.07), (0.15, zc - 0.1), (0.27, zc - 0.21), (0.36, zc - 0.12), (0.385, zc + 0.02), (0.36, zc + 0.2),
                          (0.29, zc + 0.36), (0.25, zc + 0.2), (0.17, zc + 0.08), (0.05, zc + 0.06)], 0.026, 0.028, sx=s)
                _barb(w, (s * 0.04, zc + 0.09), (s * 0.12, zc + 0.2), 0.025, 0.014)
        with w.shape(3):
            w.box((0, 0, zc), (0.2, 0.09, 0.13), "dark", 0.014)
            for s in (-1, 1):
                line = _moon(0.135, zc, 0.222, -100, 100, 0.05, 0.022)
                w.arc_blade(line if s > 0 else _mirror(line), "lens", steps=2)
                w.box((s * 0.2, 0, zc), (0.26, 0.035, 0.05), "dark", 0.008)
            studs(w, [(s * 0.06, y, zc) for s in (-1, 1) for y in (-0.045, 0.045)], 0.016)
        with w.shape(4):
            for z, r in ((zc - 0.08, 0.34), (zc + 0.17, 0.27)):
                w.box((0, 0, z), (0.15, 0.09, 0.12), "dark", 0.014)
                for s in (-1, 1):
                    _slab(w, [(0.05, z - 0.04), (0.16, z - 0.045), (r - 0.05, z - 0.12), (r, z - 0.06), (r + 0.015, z), (r, z + 0.06),
                              (r - 0.05, z + 0.12), (0.16, z + 0.045), (0.05, z + 0.04)], 0.024, 0.024, sx=s)
                    _slab(w, [(0.09, z - 0.03), (r - 0.09, z - 0.06), (r - 0.09, z + 0.06), (0.09, z + 0.03)], 0.028, 0.0, "dark", s, "dark")
        with w.shape(5):
            w.box((0, 0, zc), (0.17, 0.09, 0.2), "dark", 0.014)
            for s in (-1, 1):
                _slab(w, [(0.05, zc - 0.08), (0.2, zc - 0.13), (0.41, zc - 0.21), (0.34, zc - 0.09), (0.42, zc - 0.02), (0.33, zc + 0.07),
                          (0.38, zc + 0.17), (0.27, zc + 0.17), (0.25, zc + 0.3), (0.16, zc + 0.13), (0.05, zc + 0.08)], 0.024, 0.024, sx=s)
                for tip in ((0.35, zc - 0.17), (0.35, zc - 0.03), (0.3, zc + 0.13)):                      # the wing's bones
                    w.tube([(s * 0.06, 0, zc), (s * tip[0], 0, tip[1])], [0.03, 0.026], "dark", segs=6)
                w.spike((s * 0.05, 0, zc - 0.1), (s * 0.1, 0, zc - 0.2), 0.02, "edge", 5, 0.003)
        with w.shape(6):
            zo = zc + 0.067            # further down the haft, so the rays stay within the reach
            w.box((0, 0, zo), (0.15, 0.09, 0.2), "dark", 0.014)
            for s in (-1, 1):
                line = _moon(0.06, zo, 0.22, -112, 112, 0.05, 0.022)
                w.arc_blade(line if s > 0 else _mirror(line), "lens", steps=2)
                w.box((s * 0.14, 0, zo), (0.22, 0.034, 0.045), "dark", 0.008)
                for a in (-56, -28, 0, 28, 56):
                    c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
                    _barb(w, (s * (0.06 + c * 0.23), zo - d * 0.23), (s * (0.06 + c * 0.37), zo - d * 0.37), 0.032, 0.012)
                glow = _moon(0.06, zo, 0.215, -80, 80, 0.012, 0.027)
                w.arc_blade(glow if s > 0 else _mirror(glow), "lens", steps=1, flat="glow", edge="glow")
            w.gem((0, 0, zo), 0.05, 0.062, "glow", segs=6)


def thin_axe(w):
    """A long-hafted glaive-axe, a new head at every grade: a small hooked crescent under a spearpoint, a square
    halberd, a war scythe, three stacked beaks, a broad glaive, a saw-backed hook, and Omega's moon spade."""
    w.lathe([(0.0, 0.021), (1.35, 0.019)], "grip", segs=10, at=(0, 0, 0.1), d=(0, 0, -1))
    grip_wrap(w, 0.15, -0.1, 0.026)
    w.lathe([(0, 0.026), (0.03, 0.04), (0.07, 0.0)], "dark", segs=8, at=(0, 0, 0.15), d=(0, 0, 1), smooth=False)
    w.lathe([(0, 0.034), (0.1, 0.03), (0.11, 0.04), (0.14, 0.03)], "dark", segs=10, at=(0, 0, -1.02), d=(0, 0, -1))
    w.tube([(0, -0.03, -1.0), (0.02, -0.1, -0.98), (0.0, -0.17, -0.97)], [0.014, 0.016, 0.008], "cloth", segs=6)
    with w.shape(0):
        crescent = [(-1.02, -0.03), (-1.1, -0.05), (-1.19, -0.1), (-1.27, -0.18), (-1.3, -0.25), (-1.22, -0.22),
                    (-1.14, -0.2), (-1.07, -0.19), (-1.03, -0.12)]
        w.plate(crescent, 0.016, "zy", slot="metal", edge="edge", k=[0, 0.012, 0.02, 0.03, 0.03, 0.02, 0.014, 0.01, 0])
        st = [S(-1.2, 0.02, 0.011, fd=0.0), S(-1.28, 0.034, 0.013, fd=0.0), S(-1.4, 0.03, 0.012, fd=0.0),
              S(-1.5, 0.012, 0.008, fd=0.0), S(-1.54, 0.003, 0.003, fd=0.0)]
        w.blade(st, "ridge")
        w.spike((0, 0.02, -1.06), (0, 0.12, -0.96), 0.022, "edge", 6, 0.004)
    with w.side():
        with w.shape(1):
            _slab(w, [(-0.015, -1.04), (-0.09, -1.05), (-0.24, -0.99), (-0.25, -1.27), (-0.09, -1.2), (-0.015, -1.21)], 0.016, 0.02)
            _slab(w, [(0.015, -1.07), (0.15, -1.13), (0.015, -1.18)], 0.014, 0.014)
            w.blade([S(-1.18, 0.02, 0.011), S(-1.25, 0.026, 0.012), S(-1.54, 0.002, 0.003)], "ridge")
        with w.shape(2):
            w.arc_blade([(0.05, -1.2, 0.02, 0.02, 0.01), (-0.01, -1.36, 0.036, 0.024, 0.013), (-0.13, -1.483, 0.05, 0.03, 0.014), (-0.29, -1.47, 0.044, 0.026, 0.012),
                         (-0.4, -1.36, 0.028, 0.016, 0.009), (-0.45, -1.21, 0.002, 0.002, 0.003)][::-1], "spine")
            w.lathe([(0, 0.032), (0.18, 0.026)], "dark", segs=10, at=(0, 0, -1.1), d=(0, 0, -1))
        with w.shape(3):
            for z, r in ((-1.06, 0.3), (-1.19, 0.25), (-1.31, 0.19)):                                     # three beaks, one above the other
                w.arc_blade([(0.01, z, 0.034, 0.034, 0.014), (-r * 0.45, z - 0.045, 0.036, 0.036, 0.014), (-r * 0.85, z - 0.01, 0.026, 0.026, 0.011),
                             (-r, z + 0.09, 0.002, 0.002, 0.003)], "lens")
                w.box((0, 0, z - 0.005), (0.07, 0.055, 0.06), "dark", 0.008)
            w.blade([S(-1.18, 0.02, 0.012), S(-1.36, 0.036, 0.013), S(-1.54, 0.002, 0.003)], "ridge")
            studs(w, [(0.036, 0, z) for z in (-1.065, -1.195, -1.315)], 0.018)
        with w.shape(4):
            w.arc_blade([(0.0, -1.1, 0.03, 0.026, 0.014), (-0.035, -1.22, 0.075, 0.034, 0.015), (-0.04, -1.34, 0.095, 0.036, 0.014),
                         (0.0, -1.45, 0.06, 0.026, 0.011), (0.08, -1.54, 0.002, 0.002, 0.003)], "spine")
            _strips(w, [(0.0, -1.1, 0, 0, 0), (-0.035, -1.22, 0, 0, 0), (-0.04, -1.34, 0, 0, 0), (0.0, -1.45, 0, 0, 0)], -1.16, -1.42, 0.004, 0.008, y=0.0135)
            w.arc_blade([(0.01, -1.12, 0.022, 0.022, 0.011), (0.1, -1.15, 0.022, 0.022, 0.011), (0.16, -1.06, 0.002, 0.002, 0.003)], "lens")
        with w.shape(5):
            w.arc_blade([(0.0, -1.08, 0.028, 0.028, 0.014), (0.02, -1.26, 0.04, 0.034, 0.015), (-0.02, -1.42, 0.044, 0.034, 0.014), (-0.14, -1.505, 0.036, 0.026, 0.012),
                         (-0.26, -1.42, 0.002, 0.002, 0.003)], "lens")
            for z in (-1.14, -1.22, -1.3, -1.38):                                                          # the saw on its back
                _barb(w, (0.02, z), (0.12, z + 0.05), 0.028, 0.011)
            _slab(w, [(-0.01, -1.08), (-0.2, -1.0), (-0.14, -1.12), (-0.22, -1.19), (-0.01, -1.19)], 0.014, 0.014)
            w.spike((-0.02, 0, -1.4), (0.0, 0, -1.54), 0.024, "edge", 6, 0.002)
            for y in (-1, 1):
                w.spike((0, y * 0.02, -1.08), (0, y * 0.08, -1.12), 0.014, "edge", 5, 0.002)
        with w.shape(6):
            for sx in (1, -1):
                w.arc_blade([(0.0, -1.24, 0.03, 0.03, 0.014), (sx * 0.1, -1.26, 0.034, 0.034, 0.014), (sx * 0.185, -1.36, 0.028, 0.028, 0.012),
                             (sx * 0.17, -1.54, 0.002, 0.002, 0.003)], "lens")                              # the spade's horns
                for z, r in ((-1.02, 0.17), (-1.1, 0.21)):
                    _barb(w, (sx * 0.01, z - 0.02), (sx * r, z + 0.07), 0.028, 0.011)
            w.blade([S(-1.2, 0.022, 0.014), S(-1.34, 0.03, 0.013), S(-1.47, 0.002, 0.003)], "lens", flat="glow", edge="glow")
            w.lathe([(0, 0.036), (0.05, 0.046), (0.1, 0.034)], "dark", segs=8, at=(0, 0, -1.15), d=(0, 0, -1), smooth=False)


def warhammer(w):
    """A maul: a faceted drum head with a banded striking face below and a curved pick above,
    iron langets and a wrapped haft."""
    w.lathe([(0.0, 0.03), (1.2, 0.026)], "grip", segs=12, at=(0, 0, 0.18), d=(0, 0, -1))
    grip_wrap(w, 0.2, -0.12, 0.034)
    for sx in (-1, 1):
        w.box((sx * 0.03, 0, -0.78), (0.014, 0.034, 0.36), "dark", 0.005)
    w.lathe([(0, 0.032), (0.03, 0.05), (0.07, 0.0)], "dark", segs=8, at=(0, 0, 0.2), d=(0, 0, 1), smooth=False)
    zc = -1.04
    w.box((0, -0.07, zc), (0.2, 0.26, 0.26), "metal", 0.04)                         # the head block
    w.box((0, 0.07, zc), (0.17, 0.06, 0.22), "dark", 0.012)                         # its cap
    w.box((0, -0.19, zc), (0.235, 0.035, 0.295), "dark", 0.012)                     # the face's collar
    w.box((0, -0.24, zc), (0.27, 0.06, 0.33), "edge", 0.022)                        # the striking face
    for sx in (-1, 1):
        w.box((sx * 0.118, -0.06, zc), (0.04, 0.2, 0.18), "dark", 0.012)           # cheek plates
    w.tube([(0, 0.04, zc), (0, 0.2, zc - 0.03), (0, 0.33, zc - 0.11), (0, 0.38, zc - 0.2)],
           [0.075, 0.05, 0.025, 0.004], "metal", segs=6, smooth=False)
    w.gem((0, 0.0, zc - 0.175), 0.03, 0.028, "glow", segs=6, d=(0, 0, -1))


def mace(w):
    """A flanged mace: a ball head ringed with seven swept flanges and a top spike, a ringed
    collar, a wrapped haft with a cloth cord."""
    w.lathe([(0.0, 0.026), (0.6, 0.024)], "grip", segs=12, at=(0, 0, 0.1), d=(0, 0, -1))
    grip_wrap(w, 0.14, -0.14, 0.03)
    w.lathe([(0, 0.03), (0.03, 0.05), (0.07, 0.0)], "dark", segs=8, at=(0, 0, 0.14), d=(0, 0, 1), smooth=False)
    zc = -0.68
    w.ball((0, 0, zc), 0.075, "metal", segs=10)
    w.lathe([(0.0, 0.04), (0.03, 0.06), (0.05, 0.04)], "dark", segs=10, at=(0, 0, zc + 0.1), d=(0, 0, -1))
    flange = [(0.06, 0.04), (0.14, 0.12), (0.12, 0.19), (0.0, 0.2), (-0.1, 0.17), (-0.12, 0.08), (-0.07, 0.04)]
    # a flange: (along z from the head's centre, radial out)
    for k in range(7):
        a = k * 360.0 / 7
        w.placed(Matrix.Translation((0, 0, zc)) @ Matrix.Rotation(math.radians(a), 4, "Z"),
                 lambda: w.plate([(-d_, r_) for d_, r_ in flange], 0.016, "zy", slot="metal", edge="edge",
                                 k=[0.016, 0.02, 0.02, 0.02, 0.02, 0.02, 0.016]))
    w.spike((0, 0, zc - 0.08), (0, 0, zc - 0.22), 0.04, "edge", 8, 0.005)
    w.tube([(0, -0.03, 0.17), (0.03, -0.1, 0.19), (-0.01, -0.2, 0.19)], [0.011, 0.012, 0.006], "cloth", segs=6)


def flail(w):
    """A spiked flail: a wrapped handle with a guard ring, five iron chain links and a studded
    ball with fourteen spikes."""
    grip_wrap(w, 0.15, -0.2, 0.027)
    w.lathe([(0, 0.03), (0.03, 0.05), (0.07, 0.0)], "dark", segs=8, at=(0, 0, 0.15), d=(0, 0, 1), smooth=False)
    w.lathe([(0, 0.06), (0.02, 0.06)], "dark", segs=12, at=(0, 0, -0.2), d=(0, 0, -1))
    w.ball((0, 0, -0.27), 0.03, "dark", segs=8)
    n_links = 5
    for k in range(n_links):
        z = -0.33 - 0.095 * k
        y = -0.025 * k * k * 0.5
        loop = []
        for i in range(12):                       # a stadium: two half circles joined
            a = i * 2 * math.pi / 12
            sgn = 1 if math.sin(a) >= 0 else -1
            loop.append((math.cos(a) * 0.026, math.sin(a) * 0.026 + sgn * 0.03, 0))
        w.placed(Matrix.Translation((0, y, z)) @ Matrix.Rotation(math.radians(90 * (k % 2)), 4, "Z") @
                 Matrix.Rotation(math.radians(90), 4, "X"),
                 lambda loop=loop: w.tube(loop, 0.0095, "dark", segs=5, closed=True))
    bz, by = -0.9, -0.1
    w.ball((0, by, bz), 0.12, "metal", segs=12)
    dirs = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    dirs += [(sx, sy, sz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    for d in dirs:
        v = Vector(d).normalized()
        w.spike(Vector((0, by, bz)) + v * 0.1, Vector((0, by, bz)) + v * 0.23, 0.033, "edge", 5, 0.004)
    w.lathe([(0, 0.07), (0.01, 0.07)], "dark", segs=12, at=(0, by, bz + 0.0), d=(0, 0, -1))


def handcannon(w):
    """A heavy revolver: a fat steel cylinder with six chambers, a thick barrel with a rib and a
    lit seam, a hammer, a wooden grip with a brass cap, a trigger guard, a muzzle ring."""
    w.box((0, -0.09, 0.05), (0.07, 0.22, 0.1), "grip", 0.018, rot=(-14, 0, 0))
    w.box((0, -0.2, 0.075), (0.085, 0.035, 0.12), "dark", 0.012, rot=(-14, 0, 0))
    w.box((0, 0.06, 0.0), (0.12, 0.17, 0.24), "metal", 0.025)                         # frame
    w.lathe([(0.0, 0.118), (0.02, 0.124), (0.17, 0.124), (0.19, 0.114)], "metal", segs=12, at=(0, 0.07, -0.02),
            d=(0, 0, -1))
    w.lathe([(0.0, 0.126), (0.025, 0.126)], "dark", segs=12, at=(0, 0.07, -0.02), d=(0, 0, -1))
    for k in range(6):
        a = k * math.pi / 3
        w.lathe([(0.0, 0.032), (0.012, 0.032)], "dark", segs=8,
                at=(math.cos(a) * 0.075, 0.07 + math.sin(a) * 0.075, -0.212), d=(0, 0, -1))
    w.lathe([(0.0, 0.07), (0.34, 0.062)], "metal", segs=12, at=(0, 0.085, -0.2), d=(0, 0, -1))
    w.box((0, 0.158, -0.36), (0.034, 0.026, 0.34), "dark", 0.006)
    w.box((0, 0.139, -0.36), (0.014, 0.01, 0.3), "glow", 0.0)
    w.lathe([(0.0, 0.088), (0.04, 0.088)], "dark", segs=12, at=(0, 0.085, -0.5), d=(0, 0, -1))
    w.box((0, 0.17, 0.12), (0.036, 0.08, 0.045), "dark", 0.008, rot=(25, 0, 0))                # hammer
    w.tube([(0, -0.02, 0.01), (0, -0.075, -0.03), (0, -0.065, -0.11), (0, -0.01, -0.14)], [0.011] * 4, "dark", segs=6)


def scattergun(w):
    """A double-barrelled scattergun: two flared barrels with a rib, a pump fore-end, a hooked
    wooden stock, lit vents on the receiver."""
    w.plate([(0.05, 0.05), (0.32, 0.07), (0.34, -0.06), (0.28, -0.12), (0.12, -0.06), (0.05, -0.03)], 0.032,
            "zy", slot="grip", edge="grip", k=0.012)
    w.box((0, -0.07, 0.03), (0.055, 0.15, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    w.box((0, 0.04, -0.06), (0.13, 0.12, 0.26), "metal", 0.022)
    for sx in (-1, 1):
        w.box((sx * 0.067, 0.045, -0.07), (0.004, 0.03, 0.14), "glow", 0.0)
        w.lathe([(0.0, 0.035), (0.5, 0.033), (0.54, 0.042)], "dark", segs=10, at=(sx * 0.04, 0.075, -0.16), d=(0, 0, -1))
        w.lathe([(0.0, 0.043), (0.015, 0.043)], "metal", segs=10, at=(sx * 0.04, 0.075, -0.64), d=(0, 0, -1))
    w.box((0, 0.113, -0.42), (0.02, 0.015, 0.5), "dark", 0.004)
    w.box((0, 0.0, -0.36), (0.11, 0.07, 0.19), "grip", 0.02)
    w.tube([(0, -0.015, 0.0), (0, -0.06, -0.04), (0, -0.05, -0.12), (0, -0.01, -0.15)], [0.009] * 4, "dark", segs=6)


def launcher(w):
    """A shoulder launcher: a fat olive tube with a flared blast bell behind, banded, a shell's
    nose at the muzzle, a flip sight, two grips, aether rings."""
    w.box((0, -0.08, 0.02), (0.055, 0.18, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    w.box((0, -0.03, -0.3), (0.05, 0.12, 0.07), "grip", 0.012, rot=(8, 0, 0))
    w.lathe([(0.0, 0.11), (0.9, 0.11)], "metal", segs=14, at=(0, 0.1, 0.3), d=(0, 0, -1))
    w.lathe([(0.0, 0.11), (0.14, 0.17), (0.17, 0.19)], "dark", segs=14, at=(0, 0.1, 0.3), d=(0, 0, 1))
    for z in (0.05, -0.25, -0.5):
        w.lathe([(0.0, 0.118), (0.03, 0.118)], "dark", segs=14, at=(0, 0.1, z), d=(0, 0, -1))
    w.lathe([(0.0, 0.119), (0.012, 0.119)], "glow", segs=14, at=(0, 0.1, -0.12), d=(0, 0, -1))
    w.lathe([(0.0, 0.119), (0.012, 0.119)], "glow", segs=14, at=(0, 0.1, -0.4), d=(0, 0, -1))
    w.lathe([(0.0, 0.125), (0.04, 0.125)], "dark", segs=14, at=(0, 0.1, -0.6), d=(0, 0, -1))
    w.lathe([(0.0, 0.1), (0.06, 0.07), (0.15, 0.0)], "edge", segs=10, at=(0, 0.1, -0.62), d=(0, 0, -1))
    w.box((0, 0.225, -0.3), (0.03, 0.06, 0.14), "dark", 0.008)
    w.box((0, 0.26, -0.3), (0.05, 0.01, 0.1), "dark", 0.003)
    w.box((0, 0.195, 0.1), (0.05, 0.03, 0.2), "dark", 0.006)


def lobber(w):
    """A drum grenade launcher: a six-chamber revolving drum with lit shell caps, a short fat
    barrel with a flared muzzle, a wooden stock and a carry handle."""
    w.plate([(0.1, 0.04), (0.34, 0.06), (0.36, -0.07), (0.3, -0.12), (0.16, -0.07), (0.1, -0.03)], 0.034, "zy",
            slot="grip", edge="grip", k=0.012)
    w.box((0, -0.08, 0.03), (0.06, 0.18, 0.08), "grip", 0.014, rot=(-15, 0, 0))
    w.box((0, 0.06, -0.02), (0.14, 0.14, 0.26), "metal", 0.02)
    w.lathe([(0.0, 0.15), (0.2, 0.15)], "dark", segs=12, at=(0, 0.08, -0.03), d=(0, 0, -1))
    for k in range(6):
        a = k * math.pi / 3
        pos = (math.cos(a) * 0.095, 0.08 + math.sin(a) * 0.095, -0.23)
        w.lathe([(0.0, 0.05), (0.012, 0.05)], "metal", segs=10, at=pos, d=(0, 0, -1))
        w.lathe([(0.0, 0.03), (0.008, 0.03)], "glow", segs=8, at=(pos[0], pos[1], -0.238), d=(0, 0, -1))
    w.lathe([(0.0, 0.1), (0.3, 0.085), (0.36, 0.11)], "metal", segs=12, at=(0, 0.08, -0.2), d=(0, 0, -1))
    w.lathe([(0.0, 0.115), (0.035, 0.115)], "dark", segs=12, at=(0, 0.08, -0.5), d=(0, 0, -1))
    w.tube([(0, 0.17, 0.08), (0, 0.27, 0.0), (0, 0.27, -0.12), (0, 0.17, -0.2)], [0.014] * 4, "dark", segs=6)
    w.box((0, 0.2, -0.38), (0.03, 0.06, 0.05), "dark", 0.006)


def burner(w):
    """A flamethrower: a banded brass fuel tank slung underneath, a hose looping to the gun, a long
    nozzle flaring at the mouth with a pilot flame, a pressure gauge."""
    w.box((0, -0.08, 0.02), (0.055, 0.17, 0.07), "grip", 0.012, rot=(-15, 0, 0))
    w.lathe([(0.0, 0.0), (0.02, 0.07), (0.06, 0.1), (0.36, 0.1), (0.4, 0.07), (0.43, 0.0)], "metal", segs=12,
            at=(0, -0.13, 0.28), d=(0, 0, -1))
    for z in (0.18, 0.0):
        w.lathe([(0.0, 0.106), (0.03, 0.106)], "dark", segs=12, at=(0, -0.13, z), d=(0, 0, -1))
    w.box((0, 0.05, -0.1), (0.1, 0.12, 0.3), "dark", 0.02)
    w.tube([(0, -0.1, -0.1), (0.1, -0.12, -0.14), (0.12, -0.03, -0.12), (0.05, 0.02, -0.14)], [0.016] * 4, "cloth", segs=6)
    w.lathe([(0.0, 0.032), (0.55, 0.028)], "metal", segs=10, at=(0, 0.06, -0.24), d=(0, 0, -1))
    w.lathe([(0.0, 0.04), (0.12, 0.085)], "edge", segs=12, at=(0, 0.06, -0.79), d=(0, 0, -1))
    w.lathe([(0, 0.045), (0.03, 0.045)], "dark", segs=10, at=(0, 0.06, -0.4), d=(0, 0, -1))
    w.spike((0, 0.06, -0.9), (0, 0.06, -1.0), 0.028, "glow", 8, 0.002)
    w.lathe([(0, 0.04), (0.02, 0.04)], "dark", segs=10, at=(0, 0.13, -0.05), d=(0, 1, 0))
    w.lathe([(0, 0.028), (0.006, 0.028)], "glow", segs=10, at=(0, 0.152, -0.05), d=(0, 1, 0))


def talons(w):
    """Bracer claws (worn: -y runs down the arm): a ribbed bracer with a cloth wrap, a knuckle bar,
    three long hooked claws of different lengths and a thumb hook."""
    for i, y in enumerate((0.3, 0.2)):
        w.lathe([(0.0, 0.092), (0.02, 0.1), (0.09, 0.094)], "dark" if i == 0 else "metal", segs=12, at=(0, y, 0), d=(0, -1, 0))
    w.lathe([(0.0, 0.09), (0.09, 0.086)], "cloth", segs=12, at=(0, 0.11, 0), d=(0, -1, 0))
    w.box((0, -0.05, 0), (0.2, 0.17, 0.19), "grip", 0.03)
    w.box((0, -0.14, -0.0), (0.22, 0.05, 0.12), "dark", 0.016)
    for x, ln in ((-0.075, 0.9), (0.0, 1.0), (0.075, 0.85)):
        path = [(x, -0.14, 0.0), (x, -0.14 - 0.2 * ln, -0.02), (x, -0.14 - 0.36 * ln, -0.09 * ln),
                (x, -0.14 - 0.46 * ln, -0.2 * ln), (x, -0.14 - 0.48 * ln, -0.31 * ln)]
        w.tube(path, [0.052, 0.045, 0.032, 0.016, 0.003], "edge", segs=6, squash=0.6)
        w.ball((x, -0.17, 0.0), 0.05, "dark", segs=8)
    path = [(0.13, -0.04, 0.0), (0.19, -0.12, -0.03), (0.18, -0.21, -0.1), (0.14, -0.26, -0.19)]
    w.tube(path, [0.04, 0.03, 0.015, 0.003], "edge", segs=6, squash=0.6)


def breakers(w):
    """Bunker fists: a thick cuff with a hydraulic piston along the forearm, a block of a fist
    plated in layers, a studded striking plate and lit vents."""
    w.lathe([(0.0, 0.15), (0.03, 0.17), (0.3, 0.16), (0.32, 0.18)], "dark", segs=12, at=(0, 0.46, 0), d=(0, -1, 0))
    w.lathe([(0.0, 0.14), (0.1, 0.13)], "cloth", segs=12, at=(0, 0.16, 0), d=(0, -1, 0))
    w.lathe([(0.0, 0.05), (0.4, 0.05)], "metal", segs=10, at=(0, 0.46, 0.2), d=(0, -1, 0))
    w.lathe([(0.0, 0.07), (0.16, 0.07)], "dark", segs=10, at=(0, 0.46, 0.2), d=(0, -1, 0))
    w.box((0, -0.06, 0.0), (0.42, 0.34, 0.4), "metal", 0.05)
    w.box((0, 0.03, 0.17), (0.34, 0.22, 0.1), "dark", 0.025)
    for sx in (-1, 1):
        for k in range(3):
            w.box((sx * 0.213, -0.0 - 0.07 * k, 0.0), (0.012, 0.035, 0.26), "glow", 0.0)
    w.box((0, -0.28, 0.0), (0.46, 0.14, 0.36), "edge", 0.04)
    for sx in (-0.15, 0.0, 0.15):
        for sz in (-0.11, 0.11):
            w.ball((sx, -0.355, sz), 0.04, "dark", scale=(1, 0.6, 1), segs=8)
    w.box((0.24, -0.1, -0.06), (0.1, 0.22, 0.16), "dark", 0.03)


# --- Tier parts (step 138, art README §7 The grade) ---------------------------------------------
# One small addition per grade, stacking, with the same meaning in every family so the ladder reads
# anywhere: Beta bands on the grip or haft, Gamma a bright collar, Delta studs, Epsilon a dark plate
# or inlay, Zeta spurs, Omega aether lines. Nothing passes the family's reach (tests pin it).

def staff(w):
    """A halo staff (step 528, the owner's pick of three, staff_takes.py): a broken ring, thick below and sharp above, with a
    long crystal floating in the gap, a shard either side and a swept fin on each flank; a wrapped haft for two hands, an iron foot."""
    r, zc = 0.024, -1.3
    w.lathe([(0.0, r * 0.95), (1.6, r)], "grip", segs=10, at=(0, 0, 0.62), d=(0, 0, -1))
    grip_wrap(w, 0.12, -0.12, r + 0.005, "cloth", segs=10)
    grip_wrap(w, -0.38, -0.6, r + 0.005, "cloth", segs=10)
    w.lathe([(0, r), (0.03, r + 0.02), (0.09, r + 0.013), (0.14, 0.004)], "dark", segs=8, at=(0, 0, 0.6), d=(0, 0, 1),
            smooth=False)
    w.lathe([(0, 0.028), (0.03, 0.055), (0.07, 0.04), (0.14, 0.03)], "dark", segs=8, at=(0, 0, -0.88), d=(0, 0, -1),
            smooth=False)
    for s in (-1, 1):
        out, inn = [], []
        for i in range(12):
            a, k = math.radians(-90 + i * 13.6), i / 11
            hw = 0.05 * (1 - k) ** 0.7 + 0.004
            out.append((s * math.cos(a) * (0.27 + hw), zc - math.sin(a) * (0.27 + hw)))
            inn.append((s * math.cos(a) * (0.27 - hw), zc - math.sin(a) * (0.27 - hw)))
        w.plate(out + inn[::-1], 0.022, "xz", slot="metal", edge="edge", k=0.012)
        w.plate([(s * 0.3, zc + 0.06), (s * 0.43, zc + 0.02), (s * 0.31, zc - 0.05)], 0.014, "xz", slot="metal", edge="edge", k=0.01)
        w.gem((s * 0.13, 0, zc + 0.03), 0.022, 0.05, "glow", 5, (0, 0, 1))
    w.gem((0, 0, zc - 0.02), 0.06, 0.17, "glow", 6, (0, 0, 1))
    w.lathe([(0, 0.05), (0.02, 0.05)], "edge", segs=8, at=(0, 0, zc + 0.24), d=(0, 0, 1), smooth=False)


WAND_Z = -0.72                                                                # the star, ahead of the hand


def wand(w):
    """A star wand (step 535, the owner's pick of three, wand_takes.py), the staff's little sibling: a slim fluted rod, a small
    crescent laid across its end and a four-pointed star of light held between the horns; a wrapped grip for one hand."""
    r, zc = 0.026, WAND_Z
    w.lathe([(0.0, r), (0.26, r)], "grip", segs=10, at=(0, 0, 0.13), d=(0, 0, -1))
    grip_wrap(w, 0.11, -0.09, r + 0.005, "cloth", segs=10)
    w.lathe([(0, r), (0.025, r + 0.018), (0.06, r + 0.01), (0.1, 0.0)], "dark", segs=6, at=(0, 0, 0.12), d=(0, 0, 1), smooth=False)
    w.lathe([(0, r + 0.004), (0.02, r + 0.024), (0.05, r + 0.014), (0.07, r - 0.002)], "dark", segs=8, at=(0, 0, -0.1), d=(0, 0, -1),
            smooth=False)
    w.lathe([(0, 0.022), (0.3, 0.017), (0.34, 0.03), (0.37, 0.018), (0.44, 0.016)], "metal", segs=8, at=(0, 0, -0.14), d=(0, 0, -1),
            smooth=False)
    for s in (-1, 1):
        out, inn = [], []
        for i in range(10):
            a, k = math.radians(-90 + i * 13), i / 9
            hw = 0.036 * (1 - k) ** 0.75 + 0.003
            out.append((s * math.cos(a) * (0.165 + hw), zc - math.sin(a) * (0.165 + hw)))
            inn.append((s * math.cos(a) * (0.165 - hw * 0.8), zc - math.sin(a) * (0.165 - hw * 0.8)))
        w.plate(out + inn[::-1], 0.022, "xz", slot="metal", edge="edge", k=0.01)
    pts = []
    for i in range(8):                                                         # the star, its front point the longest
        a = math.radians(i * 45)
        rr = (0.16 if i == 0 else 0.105) if i % 2 == 0 else 0.034
        pts.append((math.sin(a) * rr, zc - math.cos(a) * rr))
    w.plate(pts, 0.05, "xz", slot="glow", edge="glow", k=0.022)


def band(w, at, r, d=(0, 0, -1), wd=0.012, slot="dark", segs=10):
    w.lathe([(0.0, r), (wd, r)], slot, segs=segs, at=at, d=d)


def studs(w, pts, r=0.012, slot="dark"):
    for p in pts:
        w.ball(p, r, slot, segs=6)


def radial(w, c, r0, r1, n, rad, off=0.0, dz=0.0, slot="edge"):
    """n spurs about the z axis through c, from radius r0 out to r1 (tips dz along z)."""
    for k in range(n):
        a = math.radians(off + k * 360.0 / n)
        ca, sa = math.cos(a), math.sin(a)
        w.spike((c[0] + ca * r0, c[1] + sa * r0, c[2]), (c[0] + ca * r1, c[1] + sa * r1, c[2] + dz), rad, slot, 5, 0.002)


def ring_pts(c, r, n, off=0.0, axis="z"):
    out = []
    for k in range(n):
        a = math.radians(off + k * 360.0 / n)
        u, v = math.cos(a) * r, math.sin(a) * r
        out.append((c[0] + u, c[1] + v, c[2]) if axis == "z" else (c[0] + u, c[1], c[2] + v))
    return out


def _stock_bands(w, rows):
    for z, yc, h in rows:
        w.box((0, yc, z), (0.038, h, 0.014), "dark", 0.003)


def t_longblade(w):
    with w.tier(1):
        for z in (0.05, -0.05):
            band(w, (0, 0, z), 0.033)
    with w.tier(2):
        band(w, (0, 0, 0.095), 0.036, d=(0, 0, 1), wd=0.01, slot="edge")
    with w.tier(5):
        radial(w, (0, 0, 0.15), 0.04, 0.066, 4, 0.008, off=45)
    with w.shape(1):
        _strips(w, LONG_FALCHION, -0.2, -0.9, 0.012, 0.01)
    with w.shape(2):
        _strips(w, LONG_SABRE, -0.2, -0.84, 0.008, 0.008, y=0.0125)
    with w.shape(3):
        studs(w, [(s, 0, -0.123) for s in (-0.12, 0.12)], 0.026)
    with w.shape(4):
        studs(w, [(s, 0, -0.125) for s in (-0.135, 0.135)], 0.026)
        for y in (-1, 1):
            w.plate([(-0.012, -0.24), (0.012, -0.24), (0.012, -0.46), (-0.012, -0.46)], 0.004, "xz", at=(0, y * 0.012, 0), slot="dark", edge="dark", k=0.0)
    with w.shape(5):
        studs(w, [(s, y, -0.138) for s in (-0.07, 0.07) for y in (-0.012, 0.012)], 0.014)
        line = [(0.0, -0.18), (-0.025, -0.43), (0.055, -0.49), (0.0, -0.74), (0.045, -0.79), (0.02, -0.95)]
        for y in (-0.0125, 0.0125):
            w.plate([(x - 0.009, z) for x, z in line] + [(x + 0.009, z) for x, z in reversed(line)], 0.004, "xz", at=(0, y, 0),
                    slot="dark", edge="dark", k=0.0)
    with w.shape(6):
        studs(w, [(s, 0, -0.31) for s in (-0.175, 0.175)], 0.03)
        for y in (-1, 1):
            w.plate([(-0.008, -0.2), (0.008, -0.2), (0.012, -0.6), (0.002, -0.92), (-0.002, -0.92), (-0.012, -0.6)], 0.004, "xz",
                    at=(0, y * 0.012, 0), slot="glow", edge="glow", k=0.0)


def t_twinblades(w):
    with w.tier(1):
        for z in (0.06, -0.02):
            band(w, (0, 0, z), 0.032)
    with w.tier(2):
        band(w, (0, 0, -0.09), 0.03, wd=0.012, slot="edge")
    # From Delta on each blade is its own, so its studs, inlay, spurs and lines are fitted to it.
    def spurs(k=1.0):
        for s_ in (-1, 1):
            w.spike((s_ * 0.085 * k, 0, -0.1), (s_ * 0.15 * k, 0, -0.15), 0.012, "edge", 5, 0.002)
    with w.shape(3):
        studs(w, [(s, 0, -0.1) for s in (-0.076, 0.076)], 0.027)
    with w.shape(4):
        studs(w, [(0.075, 0, -0.09)], 0.026)
        _strips(w, TWIN_MOON, -0.2, -0.56, 0.004, 0.012)
    with w.shape(5, OMEGA):
        studs(w, [(s, y, -0.108) for s in (-0.07, 0.07) for y in (-0.012, 0.012)], 0.013)
    with w.shape(5):
        _strips(w, TWIN_PRONG_L, -0.2, -0.48, 0.002, 0.011, y=0.0125)
        spurs()
    with w.shape(6):
        spurs(1.15)
        for line in (TWIN_ALMOND, _mirror(TWIN_ALMOND)):
            _strips(w, line, -0.2, -0.6, 0.0, 0.006, "glow", 0.0125)


def t_greatblade(w):
    with w.tier(1):
        for z in (0.1, -0.05):
            band(w, (0, 0, z), 0.036)
    with w.tier(2):
        band(w, (0, 0, 0.29), 0.068, d=(0, 0, 1), wd=0.012, slot="edge")
    with w.shape(2):
        _strips(w, GREAT_SCIMITAR, -0.3, -1.25, 0.03, 0.02, y=0.0225)
    with w.shape(3, 6):
        studs(w, [(x, y, -0.16) for x in (-0.05, 0.05) for y in (-0.028, 0.028)], 0.016)
    with w.shape(4):
        for y in (-1, 1):                                                                               # a dark crescent on the axe
            w.plate([(-0.13, -0.92), (-0.29, -0.8), (-0.315, -1.0), (-0.29, -1.2), (-0.13, -1.08)], 0.004, "xz", at=(0, y * 0.018, 0),
                    slot="dark", edge="dark", k=0.0)
    with w.shape(5):
        _strips(w, GREAT_JAW, -0.36, -1.25, 0.0, 0.018, y=0.0225)
    with w.tier(5):
        for y in (-1, 1):
            w.spike((0, y * 0.025, -0.15), (0, y * 0.07, -0.15), 0.016, "edge", 5, 0.002)
    with w.shape(6):
        for line in (GREAT_FAN, _mirror(GREAT_FAN)):
            _strips(w, line, -0.34, -0.92, 0.0, 0.009, "glow", 0.0185)


def t_double_head_axe(w):
    with w.tier(1):
        for z in (-0.25, -0.4):
            band(w, (0, 0, z), 0.033)
    with w.tier(2):
        band(w, (0, 0, -0.44), 0.036, wd=0.016, slot="edge")
    with w.tier(6):
        for z in (-0.5, -0.56):
            band(w, (0, 0, z), 0.031, wd=0.008, slot="glow")


def t_honed_axe(w):
    with w.tier(1):
        for z in (-0.25, -0.3):
            band(w, (0, 0, z), 0.034)
    with w.tier(2):
        band(w, (0, 0, 0.165), 0.05, d=(0, 0, 1), wd=0.012, slot="edge")
    with w.tier(6):
        for z in (-0.2, -0.36):
            band(w, (0, 0, z), 0.034, wd=0.008, slot="glow")


def t_thin_axe(w):
    with w.tier(1):
        for z in (-0.3, -0.6):
            band(w, (0, 0, z), 0.024)
    with w.tier(2):
        band(w, (0, 0, -0.95), 0.03, wd=0.015, slot="edge")
    with w.tier(6):
        for z in (-0.4, -0.5, -0.8):
            band(w, (0, 0, z), 0.024, wd=0.01, slot="glow")


def t_spear(w):
    with w.tier(1):
        for z in (-0.3, -0.6):
            band(w, (0, 0, z), 0.024)
    with w.tier(2):
        band(w, (0, 0, -1.25), 0.036, wd=0.015, slot="edge")
    with w.tier(3):
        studs(w, ring_pts((0, 0, -1.38), 0.038, 4), 0.011)
    with w.tier(4):
        for y in (-0.02, 0.02):
            w.plate([(0, -1.6), (0.03, -1.66), (0, -1.74), (-0.03, -1.66)], 0.004, "xz", at=(0, y, 0),
                    slot="dark", edge="dark", k=0.0)
    with w.tier(5):
        for s in (-1, 1):
            w.plate([(s * 0.035, -1.33), (s * 0.08, -1.28), (s * 0.12, -1.22), (s * 0.07, -1.25), (s * 0.035, -1.29)],
                    0.01, "xz", slot="edge", k=0.0)
    with w.tier(6):
        band(w, (0, 0, -1.44), 0.036, wd=0.008, slot="glow")


def t_rapier(w):
    with w.tier(1):
        for z in (0.04, 0.1):
            band(w, (0, 0, z), 0.023)
    with w.tier(2):
        band(w, (0, 0, -0.005), 0.088, wd=0.01, slot="edge", segs=14)
    with w.tier(3):
        studs(w, [(s, 0, -0.13) for s in (-0.13, 0.13)], 0.016)
    with w.tier(4):
        for s in (-1, 1):
            w.tube([(s * 0.03, 0, -0.11), (s * 0.065, 0, -0.16), (s * 0.03, 0, -0.205)], [0.007] * 3, "dark", segs=5)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.2, 0, -0.035), (s * 0.2, 0, 0.01), 0.01, "edge", 5, 0.002)
    with w.tier(6):
        for y in (-0.0115, 0.0115):
            w.box((0, y, -0.45), (0.004, 0.002, 0.5), "glow", 0.0)


def t_lance(w):
    with w.tier(1):
        for z in (0.12, 0.24):
            band(w, (0, 0, z), 0.037)
    with w.tier(2):
        band(w, (0, 0, -0.6), 0.064, wd=0.02, slot="edge")
    with w.tier(3):
        studs(w, ring_pts((0, 0, -0.1), 0.13, 6), 0.014)
    with w.tier(4):
        band(w, (0, 0, -1.0), 0.052, wd=0.03)
    with w.tier(5):
        radial(w, (0, 0, -2.0), 0.02, 0.05, 3, 0.008, dz=-0.06)
    with w.tier(6):
        band(w, (0, 0, -1.3), 0.042, wd=0.015, slot="glow")


def t_warhammer(w):
    zc = -1.04
    with w.tier(1):
        for z in (-0.25, -0.4):
            band(w, (0, 0, z), 0.036)
    with w.tier(2):
        band(w, (0, 0, -0.9), 0.042, wd=0.015, slot="edge")
    with w.tier(3):
        studs(w, [(x, -0.06, z) for x in (-0.14, 0.14) for z in (zc + 0.04, zc - 0.04)], 0.016)
    with w.tier(4):
        w.box((0, 0.12, zc - 0.01), (0.11, 0.04, 0.11), "dark", 0.008)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.138, -0.06, zc), (s * 0.2, -0.06, zc), 0.02, "edge", 5, 0.003)
    with w.tier(6):
        w.box((0, 0.101, zc), (0.02, 0.006, 0.18), "glow", 0.0)


def t_mace(w):
    zc = -0.68
    with w.tier(1):
        for z in (-0.2, -0.3):
            band(w, (0, 0, z), 0.029)
    with w.tier(2):
        band(w, (0, 0, -0.45), 0.032, wd=0.02, slot="edge")
    with w.tier(3):
        studs(w, ring_pts((0, 0, zc + 0.085), 0.058, 6))
    with w.tier(4):
        band(w, (0, 0, -0.52), 0.035, wd=0.03)
    with w.tier(5):
        radial(w, (0, 0, zc), 0.07, 0.135, 7, 0.014, off=360.0 / 14)
    with w.tier(6):
        band(w, (0, 0, zc - 0.085), 0.05, wd=0.008, slot="glow")


def t_flail(w):
    bz, by = -0.9, -0.1
    with w.tier(1):
        for z in (0.05, -0.1):
            band(w, (0, 0, z), 0.032)
    with w.tier(2):
        band(w, (0, 0, -0.225), 0.063, wd=0.01, slot="edge", segs=12)
    with w.tier(3):
        studs(w, ring_pts((0, 0, -0.21), 0.06, 4, 45))
    with w.tier(4):
        band(w, (-0.01, by, bz), 0.123, d=(1, 0, 0), wd=0.02, segs=14)
    with w.tier(5):
        for sx in (-1, 1):
            for sy in (-1, 1):
                v = Vector((sx, sy, 0)).normalized()
                c = Vector((0, by, bz))
                w.spike(c + v * 0.1, c + v * 0.19, 0.025, "edge", 5, 0.004)
    with w.tier(6):
        band(w, (0, by, bz + 0.006), 0.124, wd=0.012, slot="glow", segs=14)


def t_handcannon(w):
    with w.tier(1):
        for y in (-0.05, -0.13):
            w.box((0, y, 0.05 + 0.25 * (y + 0.09)), (0.076, 0.018, 0.106), "dark", 0.004, rot=(-14, 0, 0))
    with w.tier(2):
        band(w, (0, 0.085, -0.37), 0.07, wd=0.02, slot="edge", segs=12)
    with w.tier(3):
        studs(w, [(x, 0.06, z) for x in (-0.062, 0.062) for z in (0.05, -0.05)], 0.011)
    with w.tier(4):
        w.box((0, 0.2, -0.11), (0.04, 0.012, 0.16), "dark", 0.004)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.085, 0.085, -0.52), (s * 0.12, 0.085, -0.5), 0.015, "edge", 5, 0.003)
    with w.tier(6):
        band(w, (0, 0.085, -0.25), 0.069, wd=0.01, slot="glow", segs=12)


def t_rifle(w):
    with w.tier(1):
        _stock_bands(w, [(0.2, -0.004, 0.135), (0.3, -0.015, 0.16)])
    with w.tier(2):
        band(w, (0, 0.145, -0.15), 0.033, wd=0.012, slot="edge", segs=12)
    with w.tier(3):
        studs(w, [(x, 0.06, z) for x in (-0.037, 0.037) for z in (-0.02, -0.18)], 0.01)
    with w.tier(4):
        w.box((0, 0.07, 0.25), (0.036, 0.02, 0.16), "dark", 0.005)
    with w.tier(5):
        w.spike((0, 0.02, -0.72), (0, 0.02, -0.9), 0.01, "edge", 5, 0.002)
    with w.tier(6):
        for z in (-0.55, -0.73):
            band(w, (0, 0.045, z), 0.024, wd=0.01, slot="glow")


def t_scattergun(w):
    with w.tier(1):
        _stock_bands(w, [(0.15, -0.003, 0.125), (0.25, -0.017, 0.165)])
    with w.tier(2):
        for sx in (-1, 1):
            band(w, (sx * 0.04, 0.075, -0.5), 0.037, wd=0.012, slot="edge")
    with w.tier(3):
        studs(w, [(x, 0.0, z) for x in (-0.067, 0.067) for z in (-0.02, -0.12)], 0.01)
    with w.tier(4):
        w.box((0, 0.075, -0.27), (0.16, 0.08, 0.03), "dark", 0.006)
    with w.tier(5):
        w.spike((0, 0.122, -0.58), (0, 0.122, -0.66), 0.01, "edge", 5, 0.002)
    with w.tier(6):
        w.box((0, 0.122, -0.42), (0.008, 0.004, 0.36), "glow", 0.0)


def t_launcher(w):
    with w.tier(1):
        for z in (0.2, 0.25):
            band(w, (0, 0.1, z), 0.118, wd=0.012, segs=14)
    with w.tier(2):
        band(w, (0, 0.1, 0.455), 0.195, d=(0, 0, 1), wd=0.015, slot="edge", segs=14)
    with w.tier(3):
        studs(w, [(0, 0.212, z) for z in (0.0, -0.15, -0.45)])
    with w.tier(4):
        for s in (-1, 1):
            w.box((s * 0.112, 0.1, -0.15), (0.012, 0.1, 0.22), "dark", 0.004)
    with w.tier(5):
        radial(w, (0, 0.1, 0.4), 0.18, 0.23, 4, 0.015, off=45)
    with w.tier(6):
        for s in (-1, 1):
            w.box((s * 0.119, 0.1, -0.15), (0.003, 0.02, 0.2), "glow", 0.0)


def t_lobber(w):
    with w.tier(1):
        _stock_bands(w, [(0.2, -0.018, 0.135), (0.28, -0.028, 0.165)])
    with w.tier(2):
        band(w, (0, 0.08, -0.21), 0.153, wd=0.015, slot="edge", segs=12)
    with w.tier(3):
        studs(w, ring_pts((0, 0.08, -0.13), 0.15, 6, 30), 0.013)
    with w.tier(4):
        band(w, (0, 0.08, -0.35), 0.097, wd=0.03, segs=12)
    with w.tier(5):
        radial(w, (0, 0.08, -0.52), 0.112, 0.15, 4, 0.014, off=45)
    with w.tier(6):
        band(w, (0, 0.08, -0.42), 0.095, wd=0.01, slot="glow", segs=12)


def t_burner(w):
    with w.tier(1):
        for z in (0.09, -0.07):
            band(w, (0, -0.13, z), 0.106, wd=0.015, segs=12)
    with w.tier(2):
        band(w, (0, 0.06, -0.6), 0.034, wd=0.02, slot="edge")
    with w.tier(3):
        studs(w, [(x, 0.05, z) for x in (-0.052, 0.052) for z in (-0.02, -0.18)])
    with w.tier(4):
        w.box((0, 0.1, -0.5), (0.05, 0.012, 0.18), "dark", 0.004)
    with w.tier(5):
        radial(w, (0, 0.06, -0.84), 0.055, 0.1, 4, 0.012, off=45)
    with w.tier(6):
        for s in (-1, 1):
            w.box((s * 0.103, -0.13, 0.09), (0.004, 0.03, 0.25), "glow", 0.0)


def t_gauntlets(w):
    with w.tier(1):
        for y in (0.1, 0.07):
            band(w, (0, y, 0), 0.106, d=(0, -1, 0), wd=0.015, segs=12)
    with w.tier(2):
        band(w, (0, 0.245, 0), 0.141, d=(0, -1, 0), wd=0.012, slot="edge", segs=12)
    with w.tier(3):
        studs(w, [(x, y, 0.132) for x in (-0.06, 0.06) for y in (0.0, -0.05)], 0.013)
    with w.tier(4):
        w.box((0, 0.29, 0.14), (0.05, 0.1, 0.03), "dark", 0.008)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.13, 0.29, 0), (s * 0.19, 0.29, 0), 0.02, "edge", 5, 0.003)
    with w.tier(6):
        for s in (-1, 1):
            w.box((s * 0.095, -0.01, 0.131), (0.008, 0.15, 0.003), "glow", 0.0)


def t_talons(w):
    with w.tier(1):
        for y in (0.08, 0.05):
            band(w, (0, y, 0), 0.094, d=(0, -1, 0), wd=0.015, segs=12)
    with w.tier(2):
        band(w, (0, 0.205, 0), 0.102, d=(0, -1, 0), wd=0.01, slot="edge", segs=12)
    with w.tier(3):
        studs(w, [(x, -0.14, 0.065) for x in (-0.075, 0.0, 0.075)], 0.013)
    with w.tier(4):
        w.box((0, -0.05, 0.1), (0.16, 0.12, 0.02), "dark", 0.005)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.05, 0.27, 0.08), (s * 0.07, 0.3, 0.15), 0.018, "edge", 5, 0.003)
    with w.tier(6):
        w.box((0, -0.05, 0.112), (0.1, 0.008, 0.004), "glow", 0.0)
        studs(w, [(x, -0.17, 0.05) for x in (-0.075, 0.0, 0.075)], 0.012, "glow")


def t_breakers(w):
    with w.tier(1):
        for y in (0.12, 0.08):
            band(w, (0, y, 0), 0.142, d=(0, -1, 0), wd=0.015, segs=12)
    with w.tier(2):
        band(w, (0, 0.16, 0), 0.182, d=(0, -1, 0), wd=0.012, slot="edge", segs=12)
    with w.tier(3):
        studs(w, ring_pts((0, 0.3, 0), 0.165, 4, 45, axis="y"), 0.016)
    with w.tier(4):
        w.box((0, 0.03, 0.23), (0.26, 0.16, 0.02), "dark", 0.006)
    with w.tier(5):
        for s in (-1, 1):
            w.spike((s * 0.1, -0.02, 0.24), (s * 0.1, -0.02, 0.3), 0.02, "edge", 5, 0.003)
    with w.tier(6):
        w.box((0, -0.28, 0.181), (0.3, 0.02, 0.004), "glow", 0.0)


def t_staff(w):
    zc = -1.3
    with w.tier(1):
        for z in (-0.68, -0.76):
            band(w, (0, 0, z), 0.03)
    with w.tier(2):
        band(w, (0, 0, -0.84), 0.036, wd=0.018, slot="edge")
    with w.tier(3):
        studs(w, [(s * 0.27 * math.cos(math.radians(a)), y, zc - 0.27 * math.sin(math.radians(a)))
                  for s in (-1, 1) for a in (-62, -30) for y in (-0.024, 0.024)], 0.012)
    with w.tier(4):
        for y in (-0.024, 0.024):                                      # a dark inlay on the ring's foot
            w.plate([(0, zc + 0.31), (0.05, zc + 0.27), (0, zc + 0.23), (-0.05, zc + 0.27)], 0.004, "xz", at=(0, y, 0),
                    slot="dark", edge="dark", k=0.0)
    with w.tier(5):
        for s in (-1, 1):                                              # a second, smaller fin above the first
            w.plate([(s * 0.3, zc - 0.07), (s * 0.38, zc - 0.13), (s * 0.27, zc - 0.17)], 0.012, "xz", slot="edge", k=0.0)
    with w.tier(6):
        for s in (-1, 1):                                              # light along the inside of the horns
            pts = [(s * math.cos(math.radians(a)) * 0.213, 0, zc - math.sin(math.radians(a)) * 0.213) for a in (-70, -45, -20, 5, 25)]
            w.tube(pts, [0.004, 0.008, 0.008, 0.008, 0.003], "glow", segs=4)


def t_wand(w):
    zc = WAND_Z
    with w.tier(1):
        for z in (-0.2, -0.24):
            band(w, (0, 0, z), 0.028)
    with w.tier(2):
        band(w, (0, 0, -0.3), 0.03, wd=0.016, slot="edge")
    with w.tier(3):
        studs(w, [(s * 0.165 * math.cos(math.radians(a)), y, zc - 0.165 * math.sin(math.radians(a)))
                  for s in (-1, 1) for a in (-60, -28) for y in (-0.018, 0.018)], 0.01)
    with w.tier(4):
        for y in (-0.018, 0.018):                                      # a dark inlay on the crescent's foot
            w.plate([(0, zc + 0.196), (0.034, zc + 0.166), (0, zc + 0.138), (-0.034, zc + 0.166)], 0.004, "xz", at=(0, y, 0),
                    slot="dark", edge="dark", k=0.0)
    with w.tier(5):
        for s in (-1, 1):                                              # a fin on each flank, as the staff has
            w.plate([(s * 0.18, zc + 0.05), (s * 0.255, zc + 0.02), (s * 0.18, zc - 0.03)], 0.012, "xz", slot="edge", k=0.0)
    with w.tier(6):
        for s in (-1, 1):                                              # light along the inside of the horns
            pts = [(s * math.cos(math.radians(a)) * 0.128, 0, zc - math.sin(math.radians(a)) * 0.128) for a in (-66, -42, -18, 6, 22)]
            w.tube(pts, [0.003, 0.006, 0.006, 0.006, 0.002], "glow", segs=4)


TIERS = {f.__name__[2:]: f for f in (
    t_longblade, t_twinblades, t_greatblade, t_spear, t_rapier, t_lance, t_double_head_axe, t_honed_axe,
    t_thin_axe, t_warhammer, t_mace, t_flail, t_handcannon, t_rifle, t_scattergun, t_launcher, t_lobber,
    t_burner, t_gauntlets, t_talons, t_breakers, t_staff, t_wand)}


BUILDERS = {f.__name__: f for f in (
    longblade, twinblades, greatblade, spear, rapier, lance, double_head_axe, honed_axe, thin_axe,
    warhammer, mace, flail, handcannon, rifle, scattergun, launcher, lobber, burner, gauntlets,
    talons, breakers, staff, wand)}


def shown_tris(ob):
    """The triangles each grade shows, Alpha to Omega."""
    out = [0] * (OMEGA + 1)
    for p in ob.data.polygons:
        _, lo, hi = slot_tag(ob.data.materials[p.material_index].name)
        for g in range(lo, hi + 1):
            out[g] += len(p.vertices) - 2
    return out


def build(wid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    w = Weapon(wid)
    BUILDERS[wid](w)
    if wid in TIERS:
        TIERS[wid](w)
    ob = w.build()
    tris = shown_tris(ob)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()   # Godot must not import the .blend files
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, wid + ".glb"), export_format="GLB",
                              export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False, use_selection=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, wid + ".blend"), compress=True)
    return tris


def main(ids):
    over = []
    for wid in ids or list(BUILDERS):
        tris = build(wid)
        budget = BUDGET.get(wid, DEFAULT_BUDGET)
        mark = "" if max(tris) <= budget else "  OVER BUDGET %d" % budget
        print("%s: %d triangles at most (Alpha to Omega: %s)%s" % (wid, max(tris), " ".join(map(str, tris)), mark))
        if mark:
            over.append(wid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    main(sys.argv[1:])
