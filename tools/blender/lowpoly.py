"""Hand-modelled low-poly parts: faceted tubes (rings of a few vertices along a hand-placed path), fins and
points, flat shaded. Coordinates are Godot space in WORLD (ground y=0, forward -z); emit() makes them
joint-local. Every plane is chosen, none is blended: this is the crisp, designed look the soft SDF sculpts
could not give."""
import math

import bmesh
import numpy as np

from kit import SLOTS, new_object


def _unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


class Part:
    def __init__(self):
        self.v = []
        self.f = []
        self.lab = []

    def _vert(self, p):
        self.v.append(tuple(float(x) for x in p))
        return len(self.v) - 1

    def tube(self, pts, rad, n=8, up=(0, 0, 1), slot="main", slot_fn=None, cap0=True, cap1=True,
             tip1=None, tip0=None, cap0_slot=None, cap1_slot=None, roll=0.0, phase=0.0):
        """A faceted tube through `pts`; rad[i] = (a, b) half sizes of the ring (a along the side axis,
        b along the other). slot_fn(segment, outward_direction) -> slot name picks each face's colour."""
        pts = [np.asarray(p, float) for p in pts]
        m = len(pts)
        rings = []
        dirs = []
        r = math.radians(roll)
        for i, p in enumerate(pts):
            t = _unit(pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)])
            s = np.cross(t, up)
            if np.linalg.norm(s) < 1e-6:
                s = np.cross(t, (1, 0, 0))
            s = _unit(s)
            u = _unit(np.cross(s, t))
            s, u = s * math.cos(r) + u * math.sin(r), -s * math.sin(r) + u * math.cos(r)
            a, b = rad[i]
            ring = []
            dr = []
            for k in range(n):
                th = phase + 2 * math.pi * k / n
                ring.append(self._vert(p + s * a * math.cos(th) + u * b * math.sin(th)))
                dr.append(s * math.cos(th) + u * math.sin(th))
            rings.append(ring)
            dirs.append(dr)

        def pick(i, k, default):
            if slot_fn is None:
                return default
            d = _unit(dirs[i][k] + dirs[i][(k + 1) % n] + dirs[i + 1][k] + dirs[i + 1][(k + 1) % n])
            return slot_fn(i, d)
        for i in range(m - 1):
            for k in range(n):
                k2 = (k + 1) % n
                self.f.append([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]])
                self.lab.append(SLOTS.index(pick(i, k, slot)))
        if cap0 and tip0 is None:
            self.f.append(list(rings[0]))
            self.lab.append(SLOTS.index(cap0_slot or slot))
        if cap1 and tip1 is None:
            self.f.append(list(reversed(rings[-1])))
            self.lab.append(SLOTS.index(cap1_slot or slot))
        if tip1 is not None:
            ap = self._vert(tip1)
            for k in range(n):
                self.f.append([rings[-1][k], rings[-1][(k + 1) % n], ap])
                self.lab.append(SLOTS.index(cap1_slot or pick(m - 2, k, slot)))
        if tip0 is not None:
            ap = self._vert(tip0)
            for k in range(n):
                self.f.append([rings[0][(k + 1) % n], rings[0][k], ap])
                self.lab.append(SLOTS.index(cap0_slot or pick(0, k, slot)))
        return self

    def mirror_of(self, other):
        for face, lab in zip(other.f, other.lab):
            base = len(self.v)
            self.f.append([base + i for i in face])
            self.lab.append(lab)
        for p in other.v:
            self.v.append((-p[0], p[1], p[2]))
        return self


def emit(c, joint, what, part, smooth=False):
    """Adds the part to the creature on `joint` (world coords in the part, converted to joint-local)."""
    o = c.origin(joint)
    verts = np.array(part.v, float) - o
    ob = new_object(f"{joint}__{what}", verts, part.f, part.lab, o, c.colors, smooth=smooth)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
    c.objects.append(ob)
    return ob
