"""Builds Saltmere's environment kit in Blender: art/field/<id>.glb for the game and
art/field/src/<id>.blend to open and edit by hand (GDD 21 §3 E1 and E2, art README §6 Field areas).

    python build_field_props.py [id ...]     # with Blender's Python module (pip install bpy)

Pieces (modelled in Godot coordinates: x right, y up, +z toward the front, the side the camera and
the open ground are on; ground at y = 0):
    boulder_s / boulder_m / boulder_l   faceted boulders in three sizes (about 0.7, 1.3 and 2.4 m
                                        across), flat at the foot so they sit in the grass
    cliff_a / cliff_b / cliff_c         cliff faces, 10 m wide and 9 m tall, 0..2 m deep, with a
                                        back that goes into the rock: columns, ledges, a fallen block
    spire_gate                          the Drowned Spire's gate front (E1): a drowned tower with a
                                        tall arched doorway, flanking arches, a broken stair, a
                                        crumbled top and kelp, 31 m wide and 24 m tall
Material slots are names only; the game swaps each for its own material by name (`FieldKit`):
    rock   the field's cliff shader (grass on the gentle ground, strata on the steep)
    stone  the old kingdom's dark stone (`EnvMaterials.stone_wall`, veins in aether blue)
    kelp   dark green fronds    glow  aether blue light    dark  the doorway's recess
Every piece has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402  (the camp's Prop class: bevelled boxes, cylinders, rings, wedges)

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "field")
SRC = os.path.join(OUT, "src")

SLOTS = ["rock", "stone", "kelp", "glow", "dark", "monolith", "wood", "bark", "thatch", "moss"]
COLORS = {"rock": (0.48, 0.46, 0.42, 1), "stone": (0.4, 0.41, 0.43, 1), "kelp": (0.12, 0.26, 0.14, 1),
          "glow": (0.3, 0.65, 1.0, 1), "dark": (0.03, 0.04, 0.05, 1), "monolith": (0.3, 0.33, 0.38, 1),
          "wood": (0.27, 0.23, 0.17, 1), "bark": (0.17, 0.15, 0.12, 1), "thatch": (0.33, 0.3, 0.18, 1),
          "moss": (0.2, 0.24, 0.12, 1)}
# Triangle budgets (docs/perf): boulders and faces are drawn many times through MultiMesh, the gate
# once.
BUDGET = {"boulder_s": 120, "boulder_m": 340, "boulder_l": 340,
          "cliff_a": 1100, "cliff_b": 1100, "cliff_c": 1100, "crag_a": 1500, "crag_b": 1500, "crag_c": 1500, "crag_d": 1500, "rim_a": 300, "rim_b": 300, "spire_gate": 11000, "waystone": 3200,
          "stilt_hut": 900, "stilt_hut_lamp": 1000, "sunk_log": 160, "stump": 140, "rope_walk": 500, "boardwalk_end": 200}

# The camp's Prop class reads these module lists: point them at this kit's slots.
bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)


def srgb(x):
    """A shade as the colour layer stores it, so that the game reads back x itself (the exporter turns the layer to linear)."""
    x = max(0.0, min(1.0, x))
    return 12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


# --- Rock ------------------------------------------------------------------------------------

def _ridged(p, seed, freq):
    """Ridged noise 0..1: sharp creases where the noise crosses zero (cracked, faceted stone)."""
    q = Vector((p.x * freq + seed, p.y * freq + seed * 0.7, p.z * freq - seed))
    return 1.0 - abs(noise.noise(q))


def boulder(p, subdiv, radii, seed, flat=0.55):
    """A faceted boulder: an icosphere stretched to radii, pushed in and out by ridged noise, its
    underside flattened (and sunk a little) so it sits in the ground."""
    res = bmesh.ops.create_icosphere(p.bm, subdivisions=subdiv, radius=1.0)
    rx, ry, rz = radii
    for v in res["verts"]:
        n = v.co.normalized()
        k = 0.78 + 0.34 * _ridged(n * 1.3, seed, 1.4) + 0.12 * noise.noise(n * 3.1 + Vector((seed, 0, 0)))
        v.co = Vector((n.x * rx * k, n.y * ry * k, n.z * rz * k))
        if v.co.y < -ry * flat:
            v.co.y = -ry * flat
        v.co.y += ry * flat * 0.7    # sits with the flat on the ground, its foot a little in
    p._finish(res["verts"], "monolith", 0.0, smooth=False)


def boulder_s(p):
    boulder(p, 2, (0.45, 0.32, 0.4), 3.1)


def boulder_m(p):
    boulder(p, 3, (0.85, 0.6, 0.75), 7.7)


def boulder_l(p):
    boulder(p, 3, (1.7, 1.15, 1.45), 12.3)


def cliff(p, seed, cols, ledges, block):
    """A cliff face: a grid patch 10 m wide and 9 m tall (x -5..5, y 0..9; the back plane at z = 0,
    the front pushed out to 2 m) with vertical columns, horizontal ledges and creases, tapering to
    nothing at its sides and top so it grows out of the heightfield; its back and a thick foot go
    into the rock. Optionally a fallen block at its foot."""
    nx, ny = 22, 14
    W, H = 10.0, 9.0
    rng = random.Random(seed)
    grid = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x = -W / 2 + W * i / nx
            y = -0.8 + (H + 0.8) * j / ny
            u = (x + W / 2) / W
            v = y / H
            # Fade to nothing at the sides and the top, and a little at the foot.
            edge = min(1.0, 4.0 * min(u, 1.0 - u)) * min(1.0, 5.0 * (1.0 - max(v, 0.0)))
            edge = max(edge, 0.0) ** 0.8
            colm = _ridged(Vector((x, 0, seed)), seed, cols)            # vertical columns
            ledge = (math.floor(y * ledges + seed) % 3) / 3.0           # stepped bands
            crease = _ridged(Vector((x * 0.7, y * 0.5, 0)), seed * 1.7, 0.9)
            d = 0.35 + 1.1 * colm * (0.6 + 0.4 * crease) + 0.45 * ledge + 0.25 * noise.noise(Vector((x * 0.6, y * 0.6, seed)))
            z = max(d, 0.0) * edge * 1.15
            if j == 0:
                z = max(z, 0.9)
            row.append(p.bm.verts.new((x, y, z)))
        grid.append(row)
    # The closing top is bare rock (vertex colour B 0): the shader grew grass on it, a green line along the cliff (step 629);
    # dropping it out of sight left a dark slit where a cliff faces sideways (step 640).
    back = [p.bm.verts.new((-W / 2, -0.8, -1.2)), p.bm.verts.new((W / 2, -0.8, -1.2)),
            p.bm.verts.new((W / 2, H - 0.4, -1.2)), p.bm.verts.new((-W / 2, H - 0.4, -1.2))]
    faces = []
    for j in range(ny):
        for i in range(nx):
            a, b, c, d2 = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            faces.append(p.bm.faces.new((a, b, c, d2)))
    # Close it: sides, top and bottom down to the back plane (as n-gons; they are buried in rock).
    left = [grid[j][0] for j in range(ny + 1)]
    right = [grid[j][nx] for j in range(ny + 1)]
    top = grid[ny]
    bottom = grid[0]
    p.bm.faces.new([back[0]] + left + [back[3]])
    p.bm.faces.new([back[1]] + right + [back[2]])
    lid = p.bm.faces.new([back[3], back[2]] + [top[i] for i in range(nx, -1, -1)])
    p.bm.faces.new([back[0]] + bottom + [back[1]])
    p.bm.faces.new((back[0], back[1], back[2], back[3]))
    layer = p.bm.loops.layers.color.new("Col")
    for f in p.bm.faces:
        for l in f.loops:
            l[layer] = (1.0, 1.0, 0.0 if f == lid else 1.0, 1.0)
    allv = [v for row in grid for v in row] + back
    p._finish(allv, "rock", 0.0, smooth=False)
    if block:
        # A fallen block and its smaller neighbour at the foot, in front of the face.
        for k, (bx, br) in enumerate(block):
            res = bmesh.ops.create_icosphere(p.bm, subdivisions=1, radius=1.0)
            for v in res["verts"]:
                n = v.co.normalized()
                f = 0.8 + 0.4 * _ridged(n, seed + k * 3.3, 1.6)
                v.co = Vector((n.x * br * 1.2 * f, max(n.y, -0.35) * br * 0.85 * f, n.z * br * f))
                v.co += Vector((bx, br * 0.5, 1.6 + rng.uniform(0, 0.6)))
            for v in res["verts"]:
                for l in v.link_loops:
                    l[layer] = (1.0, 1.0, 1.0, 1.0)
            p._finish(res["verts"], "monolith", 0.0, smooth=False)


def cliff_a(p):
    cliff(p, 2.3, 0.55, 0.9, [(-2.6, 0.9)])


def cliff_b(p):
    cliff(p, 9.1, 0.38, 1.3, [(2.9, 0.8), (3.9, 0.5)])


def cliff_c(p):
    cliff(p, 15.7, 0.8, 0.7, [])


# Saltmere's cliffs (step 629, PLAN-environments EN3): broken rock, not a curtain. Same frame as `cliff` (10 x 9 m, back plane at
# z = 0, front at most 2.2 m out), so FieldArea's fitting and colliders hold for both.

def _blocks(x, y, seed, w, h):
    """The jointed block a point lies in: (its own random numbers, how near its border 0..1)."""
    best = []
    row = math.floor(y / h)
    for j in (row - 1, row, row + 1):
        off = random.Random(seed * 1000 + j * 17).random()      # courses don't line up
        col = math.floor(x / w - off)
        for i in (col - 1, col, col + 1):
            r = random.Random((seed * 7919 + i * 131 + j * 1009) & 0xFFFFFF)
            cx = (i + off + 0.5 + r.uniform(-0.28, 0.28)) * w
            cy = (j + 0.5 + r.uniform(-0.22, 0.22)) * h
            dx, dy = (x - cx) / w, (y - cy) / h
            best.append((max(abs(dx) * 1.05, abs(dy)) + 0.25 * math.hypot(dx, dy), r.random(), r.uniform(-1, 1), r.uniform(-1, 1), dx, dy))
    best.sort(key=lambda b: b[0])
    return best[0], min(1.0, (best[1][0] - best[0][0]) * 4.0)


def crag(p, seed, w, h, steps):
    """A jointed crag: big blocks that stand out by different amounts, smaller ones on them, stepping back in `steps` ledges
    towards the top. Vertex colour carries baked light: R how open the spot is (1 = open), G 1 - how worn its edge is."""
    nx, ny = 30, 23
    W, H = 10.0, 9.0
    depth = []
    for j in range(ny + 1):
        y = -0.8 + (H + 0.8) * j / ny
        v = max(y, 0.0) / H
        line = []
        for i in range(nx + 1):
            x = -W / 2 + W * i / nx
            u = i / nx
            wx = x + 0.35 * noise.noise(Vector((x * 0.5, y * 0.5, seed)))
            wy = y + 0.3 * noise.noise(Vector((x * 0.4, y * 0.6, seed + 9.0)))
            (_, a, tx, ty, dx, dy), rim = _blocks(wx, wy, seed, w, h)
            (_, a2, _, _, _, _), rim2 = _blocks(wx + 3.3, wy, seed + 50, w * 0.5, h * 0.5)
            shelf = math.floor((1.0 - v) * steps + 0.35 * noise.noise(Vector((x * 0.25, 0, seed)))) / steps
            d = 0.25 + 0.95 * shelf + 0.8 * a + 0.35 * (tx * dx + ty * dy) + 0.14 * a2
            d -= 0.32 * (1.0 - min(1.0, rim * 1.6)) + 0.05 * (1.0 - min(1.0, rim2 * 2.0))      # joints
            d += 0.05 * noise.noise(Vector((x * 1.7, y * 1.7, seed)))
            edge = min(1.0, 5.0 * min(u, 1.0 - u)) * min(1.0, 6.0 * (1.0 - v))
            line.append(min(2.2, max(d, 0.05)) * max(edge, 0.0) ** 0.7)
        depth.append(line)
    depth[0] = [max(z, 0.9) for z in depth[0]]

    def mean(i, j, r):
        got = [depth[b][a] for b in range(max(0, j - r), min(ny, j + r) + 1) for a in range(max(0, i - r), min(nx, i + r) + 1)]
        return sum(got) / len(got)

    layer = p.bm.loops.layers.color.new("Col")
    tone = {}
    grid = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            z = depth[j][i]
            vert = p.bm.verts.new((-W / 2 + W * i / nx, -0.8 + (H + 0.8) * j / ny, z))
            hid = max(0.0, mean(i, j, 1) - z) * 1.3 + max(0.0, mean(i, j, 3) - z) * 0.8
            above = max([depth[min(ny, j + k)][i] - z for k in (1, 2, 3)])      # rock overhead shades it
            hid += max(0.0, above) * 0.45
            worn = max(0.0, z - mean(i, j, 1)) * 2.6
            tone[vert] = (max(0.0, 1.0 - hid), max(0.0, 1.0 - worn))
            row.append(vert)
        grid.append(row)
    back = [p.bm.verts.new((-W / 2, -0.8, -1.2)), p.bm.verts.new((W / 2, -0.8, -1.2)),
            p.bm.verts.new((W / 2, H - 0.4, -1.2)), p.bm.verts.new((-W / 2, H - 0.4, -1.2))]
    for j in range(ny):
        for i in range(nx):
            a, b, c, d2 = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            # Fold each square along its flatter diagonal, so block edges stay sharp.
            if abs(a.co.z - c.co.z) < abs(b.co.z - d2.co.z):
                p.bm.faces.new((a, b, c)); p.bm.faces.new((a, c, d2))
            else:
                p.bm.faces.new((a, b, d2)); p.bm.faces.new((b, c, d2))
    p.bm.faces.new([back[0]] + [grid[j][0] for j in range(ny + 1)] + [back[3]])
    p.bm.faces.new([back[1]] + [grid[j][nx] for j in range(ny + 1)] + [back[2]])
    lid = p.bm.faces.new([back[3], back[2]] + [grid[ny][i] for i in range(nx, -1, -1)])
    p.bm.faces.new([back[0]] + grid[0] + [back[1]])
    for f in p.bm.faces:
        for l in f.loops:
            r, g = (1.0, 1.0) if f == lid else tone.get(l.vert, (0.6, 1.0))
            l[layer] = (srgb(r), srgb(g), 0.0 if f == lid else 1.0, 1.0)
    p._finish([v for row in grid for v in row] + back, "rock", 0.0, smooth=False)


def crag_a(p):
    crag(p, 4, 3.4, 2.9, 3)


def crag_b(p):
    crag(p, 11, 2.3, 4.4, 2)      # tall columns


def crag_c(p):
    crag(p, 23, 4.6, 2.2, 4)      # long, low beds


def crag_d(p):
    crag(p, 37, 2.9, 3.4, 3)


def _rim(p, seed):
    """A broken ledge for a chasm's edge, 5.4 m along x: from the ground's edge (z = 0, y = 0) jutting out over the drop (+z) by
    uneven slabs, then down the wall. Vertex colour as the crags'; B 0: bare rock, no turf on it."""
    nx, ny = 18, 7
    layer = p.bm.loops.layers.color.new("Col")
    tone, grid = {}, []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x = -2.7 + 5.4 * i / nx
            (_, a, tx, _, dx, _), rim = _blocks(x, 0.5, seed, 1.25, 50.0)
            joint = 1.0 - min(1.0, rim * 1.5)
            out = (0.2 + 0.5 * a + 0.2 * tx * dx) * (1.0 - 0.45 * joint)
            drop = 0.02 + 0.3 * abs(tx) * a + 0.16 * joint
            bump = 0.06 * noise.noise(Vector((x * 2.0, j * 1.3, seed)))
            if j <= 2:
                z, y, r = out * j / 2 - (0.35 if j == 0 else 0.0), (-0.03 if j == 0 else -drop * j / 2 + bump), 1.0 - 0.5 * joint
            else:
                t = (j - 2) / (ny - 2)
                z = out * (1.0 - 0.75 * t) + 0.2 * noise.noise(Vector((x * 0.9, t * 3.0, seed + 4)))
                y, r = -drop - 2.4 * t + bump, 0.85 - 0.45 * t - 0.3 * joint
            vert = p.bm.verts.new((x, y, z))
            tone[vert] = (max(0.0, r), 0.45 if j == 2 else 1.0)
            row.append(vert)
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            for tri in ((a, d, c), (a, c, b)):
                p.fixed.append(p.bm.faces.new(tri))
    for f in p.bm.faces:
        for l in f.loops:
            l[layer] = (*(srgb(q) for q in tone[l.vert]), 0.0, 1.0)
    p._finish([v for row in grid for v in row], "rock", 0.0, smooth=False)


def rim_a(p):
    _rim(p, 5)


def rim_b(p):
    _rim(p, 19)


# --- The Spire's gate ------------------------------------------------------------------------

def _arch(p, cx, base_y, half_w, rise_h, depth, z, slot="stone", seg=9, thick=0.9):
    """A pointed-arch ring of voussoirs (boxes along a half circle), springing at base_y."""
    for i in range(seg):
        a0 = math.pi * i / seg
        a1 = math.pi * (i + 1) / seg
        am = (a0 + a1) / 2
        r = half_w
        cxp = cx + math.cos(am) * r
        cyp = base_y + math.sin(am) * r * (rise_h / half_w)
        chord = 2 * r * math.sin(math.pi / (2 * seg)) * 1.05
        p.box((cxp, cyp, z), (thick, chord, depth), slot, 0.05, rot=(0, 0, math.degrees(am) - 90 + 90))


def _ogive_pts(cx, base_y, hw, rise, n=10):
    """Points up the right side of a pointed (ogive) arch: vertical at the springing, meeting the
    other side at the apex. x = hw * (1 - t^1.6): the same curve as the void shader's mask."""
    return [(cx + hw * (1.0 - (i / n) ** 1.6), base_y + rise * i / n) for i in range(n + 1)]


def _ogive(p, cx, base_y, hw, rise, depth, z, slot="stone", n=10, thick=0.9):
    """A pointed arch ring of voussoirs along the ogive curve, both sides, springing at base_y."""
    pts = _ogive_pts(cx, base_y, hw, rise, n)
    for side in (-1, 1):
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            x0 = cx + (x0 - cx) * side
            x1 = cx + (x1 - cx) * side
            dx, dy = x1 - x0, y1 - y0
            ln = math.hypot(dx, dy)
            ang = math.degrees(math.atan2(dy, dx)) - 90.0
            p.box(((x0 + x1) / 2, (y0 + y1) / 2, z), (thick, ln * 1.08, depth), slot, 0.05, rot=(0, 0, ang))


def _spandrel(p, hw, base_y, rise, top_y, z0, z1, slot="monolith"):
    """The stone between a pointed arch and the square it sits in (the doorway's corners and the
    wall above the apex up to top_y), as one prism from z0 to z1, so the doorway is the arch's
    shape and nothing else."""
    outline = [(-(hw * (1.0 - (i / 10) ** 1.6)), base_y + rise * i / 10) for i in range(10)] + [(0.0, base_y + rise)]
    outline += [(hw * (1.0 - ((10 - i) / 10) ** 1.6), base_y + rise * (10 - i) / 10) for i in range(1, 11)]
    outline += [(hw, top_y), (-hw, top_y)]
    front = [p.bm.verts.new((x, y, z1)) for (x, y) in outline]
    back = [p.bm.verts.new((x, y, z0)) for (x, y) in outline]
    faces = [p.bm.faces.new(front), p.bm.faces.new(back[::-1])]
    n = len(outline)
    for i in range(n):
        faces.append(p.bm.faces.new((front[i], back[i], back[(i + 1) % n], front[(i + 1) % n])))
    idx = SLOTS.index(slot)
    for f in faces:
        f.material_index = idx


def _kelp(p, x, y_top, length, z, rng, n=3):
    """Hanging kelp: a few long flat blades, slightly curled, dark green."""
    for k in range(n):
        xo = x + (k - (n - 1) / 2) * 0.28 + rng.uniform(-0.08, 0.08)
        ln = length * rng.uniform(0.7, 1.15)
        sway = rng.uniform(-0.4, 0.4)
        prev = None
        steps = 3
        for s in range(steps + 1):
            t = s / steps
            w = 0.16 * (1.0 - 0.5 * t)
            pos = (xo + sway * t * t, y_top - ln * t, z + 0.08 * math.sin(t * 3.0 + k))
            v0 = p.bm.verts.new((pos[0] - w, pos[1], pos[2]))
            v1 = p.bm.verts.new((pos[0] + w, pos[1], pos[2]))
            if prev:
                f = p.bm.faces.new((prev[0], prev[1], v1, v0))
                f.material_index = SLOTS.index("kelp")
            prev = (v0, v1)


def _rock_mass(p, c, size, seed, amp=0.22, keep_x=0.0, cuts=3):
    """A rough-hewn mass of rock: a box cut into a grid and pushed in and out by ridged noise, so
    it reads as a hewn cliff, not a brick wall. Vertices nearer the doorway than keep_x (the
    jambs) and the foot stay put, so the opening and the ground line stay clean."""
    before = set(p.bm.verts)
    m = Matrix.Translation(Vector(c)) @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(p.bm, size=1.0, matrix=m)
    edges = {e for v in res["verts"] for e in v.link_edges}
    bmesh.ops.subdivide_edges(p.bm, edges=list(edges), cuts=cuts, use_grid_fill=True)
    p.bm.normal_update()
    verts = [v for v in p.bm.verts if v not in before]
    for v in verts:
        if abs(v.co.x) < keep_x or v.co.y < 0.4:
            continue
        k = (_ridged(v.co, seed, 0.55) - 0.55) * 2.0 + noise.noise(v.co * 1.7 + Vector((seed, 0, 0))) * 0.5
        v.co += v.normal * amp * k
    p._finish(verts, "monolith", 0.0, smooth=False)


def _obelisk(p, base, top, r, seed):
    """A tall, tapering shard of carved stone leaning from base to top, a glow vein up its face and
    an aether point on the tip."""
    base, top = Vector(base), Vector(top)
    p.cyl(base, top, r, "monolith", 5, r2=r * 0.28, bevel=0.03)
    d = (top - base)
    for k, t in enumerate((0.2, 0.42, 0.64)):
        a = base + d * t
        b = base + d * (t + 0.12)
        off = Vector((0.0, 0.0, r * (1.0 - 0.6 * t) * 0.92))
        p.cyl(a + off, b + off, 0.07, "glow", 4)
    p.cyl(top, top + d.normalized() * 1.6, r * 0.28, "glow", 5, r2=0.0)


def _shard(p, c, size, rot):
    """A floating aether shard: a double point, tilted."""
    c = Vector(c)
    q = Euler_axis(rot)
    up = q @ Vector((0, size, 0))
    p.cyl(c - up * 0.5, c + up * 0.5, size * 0.28, "glow", 4, r2=0.0)
    p.cyl(c - up * 0.5, c - up * 1.0, size * 0.28, "glow", 4, r2=0.0)


def Euler_axis(rot):
    from mathutils import Euler
    return Euler(tuple(math.radians(a) for a in rot)).to_matrix()


def spire_gate(p):
    """The Drowned Spire's gate front (redesigned, step 76 E2): the drowned kingdom's waystone
    gate, grown out of the cliff. Two hewn rock piers carry a pointed doorway ringed in carved
    stone and aether runes; a leaning obelisk spire crowns each pier (the Spire itself), shards of
    aether hang round the apex over a crystal keystone, barnacled stone and kelp climb from the
    old waterline, a wing on each side (the left broken), and a broken stair up the right one.
    31 m wide, 26 m to the tallest tip. z = 0 is the plane the wings' fronts stand on; ground y = 0.
    The pointed doorway (7.4 m wide, springing at 8 m, 4.6 m rise) matches DungeonDoor's void."""
    rng = random.Random(7)
    S = "stone"
    door_w = 7.4
    hw = door_w / 2
    # Plinth left and right of the doorway only: the way in is open ground, flush with the field.
    for s in (-1, 1):
        p.box((s * 9.35, 0.5, -0.4), (11.3, 1.0, 3.4), S, 0.12)
        p.box((s * 8.85, 1.2, -0.3), (10.3, 0.5, 3.0), S, 0.1)
    p.box((0, 0.025, 0.4), (door_w, 0.05, 3.6), S, 0.0)    # a threshold paving, flush with the ground
    # The piers: hewn rock, the inner faces (the doorway's jambs) kept flat.
    for s in (-1, 1):
        _rock_mass(p, (s * 6.0, 8.2, -0.6), (4.6, 16.4, 3.0), 3 + s, 0.22, keep_x=hw + 0.1)
        # Carved bands round the pier: wave-scrolls cut into proud stone, glow set in the groove.
        for k, y in enumerate((3.0, 6.4, 9.8)):
            p.box((s * 6.0, y, 1.0), (4.9, 0.55, 0.3), S, 0.08)
            p.box((s * 6.0, y, 1.17), (4.2, 0.06, 0.05), "glow", 0.0)
        # A column of runes down the face, short and long cuts, in aether blue.
        y = 2.0
        for k in range(8):
            ln = rng.choice((0.5, 0.9, 0.5, 1.3))
            p.box((s * 6.0 + (0.7 if k % 2 else -0.7), y + ln / 2 + 0.6, 1.25), (0.1, ln, 0.06), "glow", 0.0)
            y += ln + 0.55
    # The lintel: a hewn block that joins the piers over the arch.
    _rock_mass(p, (0, 16.9, -0.6), (13.4, 3.6, 3.0), 9, 0.2, keep_x=0.0)
    # The doorway: the stone between arch and corners, then the carved rings, the aether rim.
    _spandrel(p, hw, 8.0, 4.6, 14.7, -1.9, 0.9)
    _ogive(p, 0, 8.0, hw + 0.55, 4.9, 3.0, -0.4, S, 10, 1.1)
    _ogive(p, 0, 8.2, hw + 2.0, 5.7, 3.4, -0.5, S, 12, 1.1)
    _ogive(p, 0, 8.0, hw + 0.02, 4.62, 0.12, 1.0, "glow", 10, 0.16)
    # Runes along the outer ring: little glow cuts at even steps.
    pts = _ogive_pts(0, 8.2, hw + 2.0, 5.7, 12)
    for side in (-1, 1):
        for i in range(1, 12, 2):
            x, y = pts[i]
            p.box((side * x, y, 1.12), (0.12, 0.5, 0.06), "glow", 0.0, rot=(0, 0, side * (20 + 6 * i)))
    # The keystone: a crystal cluster, bigger than the arch it crowns.
    p.cyl((0, 13.4, 1.2), (0, 16.4, 1.5), 0.55, "glow", 6, r2=0.0)
    p.cyl((-0.5, 13.5, 1.1), (-1.5, 15.2, 1.3), 0.32, "glow", 5, r2=0.0)
    p.cyl((0.5, 13.5, 1.1), (1.5, 15.0, 1.3), 0.32, "glow", 5, r2=0.0)
    # Aether glow strips down the jambs.
    for s in (-1, 1):
        p.box((s * (hw + 0.02), 4.0, 1.0), (0.16, 8.0, 0.12), "glow", 0.0)
    # The Spire: a leaning obelisk off each pier, the left tall and a little broken, the right shorter.
    _obelisk(p, (-6.0, 15.5, -0.6), (-7.0, 25.2, -0.9), 1.5, 1)
    _obelisk(p, (6.0, 15.5, -0.6), (5.2, 22.0, -0.7), 1.3, 2)
    p.box((-8.6, 15.8, -0.6), (1.6, 1.0, 1.4), S, 0.1, rot=(10, 20, 18))   # a fallen cap
    # Shards of aether hanging round the apex.
    for x, y, z, sz, rot in ((-2.6, 15.2, 1.6, 0.9, (15, 0, 20)), (2.9, 16.2, 1.8, 0.7, (-10, 0, -25)),
                             (-4.4, 13.8, 2.1, 0.55, (20, 0, 35)), (4.7, 14.4, 2.2, 0.6, (5, 0, -40)),
                             (0.6, 18.9, 1.9, 0.5, (0, 0, 10))):
        _shard(p, (x, y, z), sz, rot)
    # A dark recess behind the void and the doorway.
    p.box((0, 6.0, -3.2), (door_w + 0.6, 12.0, 0.3), "dark", 0.0)
    # Side wings: hewn outcrops with a carved niche each; the right one whole, the left broken.
    for s in (-1, 1):
        cx = s * 11.2
        h = 9.0 if s > 0 else 5.2
        _rock_mass(p, (cx, h / 2 + 0.9, -0.7), (8.6, h, 2.8), 20 + s, 0.25)
        _ogive(p, cx, 3.6 if s > 0 else 2.6, 1.9, 2.2, 1.6, 0.8, S, 6, 0.6)
        p.box((cx, 2.6 if s > 0 else 1.9, 0.76), (3.2, 4.2 if s > 0 else 2.6, 0.2), "dark", 0.0)
        if s > 0:
            p.box((cx + 0.2, h + 0.4, -0.7), (3.0, 0.5, 2.0), S, 0.08, rot=(0, 10, 0))
    # The left wing's broken edge, and the spill of fallen blocks in front of it.
    for k in range(6):
        p.box((-8.4 - k * 1.4, 6.6 - k * 0.55 + rng.uniform(-0.2, 0.2), -0.7), (1.5, 1.4 + rng.uniform(0, 1.0), 2.6),
              S, 0.1, rot=(rng.uniform(-6, 6), rng.uniform(-10, 10), rng.uniform(-14, 14)))
    for k in range(9):
        p.box((rng.uniform(-14.5, -7.0), 0.5 + rng.uniform(0, 0.5), rng.uniform(1.5, 4.5)),
              (rng.uniform(0.8, 1.7), rng.uniform(0.6, 1.1), rng.uniform(0.8, 1.5)), S, 0.08,
              rot=(rng.uniform(-15, 15), rng.uniform(0, 90), rng.uniform(-15, 15)))
    # Barnacles and coral-crust: low lumps on the plinth and the pier feet, where the sea stood.
    for k in range(34):
        side = rng.choice((-1, 1))
        x = side * rng.uniform(3.9, 15.0)
        y = rng.uniform(0.2, 2.6) if rng.random() < 0.6 else rng.uniform(1.0, 4.0)
        r = rng.uniform(0.12, 0.34)
        res = bmesh.ops.create_icosphere(p.bm, subdivisions=1, radius=r,
                                         matrix=Matrix.Translation((x, y, 1.45 + rng.uniform(0, 0.25))))
        p._finish(res["verts"], "monolith", 0.0, smooth=False)
    # The broken stair: climbs the right wing's face from the pocket's edge to a landing at 8 m
    # that stops short of the tower (its last flight is gone), on a solid core.
    steps = 17
    for i in range(steps):
        t = i / steps
        x = 17.0 - t * 8.2
        y = 0.35 + t * 7.2
        p.box((x, y, 1.9), (0.95, 0.4, 2.2), S, 0.04)
        p.box((x, y / 2 - 0.2, 1.7), (0.6, y, 1.6), S, 0.03)
    p.box((7.7, 7.9, 1.6), (3.0, 0.5, 2.6), S, 0.06)               # landing, ends in air
    p.box((5.4, 7.2, 2.2), (1.2, 0.5, 1.0), S, 0.06, rot=(0, 25, 12))    # a fallen step beyond it
    p.box((7.7, 8.8, 0.5), (0.4, 1.4, 0.4), S, 0.04)               # a rail post, snapped
    # Broken pillar stumps either side of the way in, a blue cap on the near one.
    for x, h in ((-5.8, 2.6), (5.6, 1.4)):
        p.cyl((x, 1.0, 4.0), (x, 1.0 + h, 4.0), 0.7, S, 10, r2=0.62)
    p.cyl((-5.8, 3.6, 4.0), (-5.8, 3.62, 4.0), 0.5, "glow", 10)
    # Kelp: from the lintel, the sills, the landing and the wings.
    for x, y, ln in ((-3.2, 13.0, 5.0), (0.6, 13.2, 6.5), (3.4, 12.8, 4.5), (7.2, 9.0, 4.0), (14.0, 9.4, 6.0),
                     (-11.8, 7.4, 4.5), (-4.2, 12.6, 5.5), (5.2, 12.4, 5.0), (-14.0, 6.4, 3.5), (9.8, 5.2, 3.0)):
        _kelp(p, x, y, ln, 1.0, rng, 3)
    # Kelp creeping up the plinth and over the fallen blocks.
    for x in (-8.0, -2.4, 3.0, 8.6):
        _kelp(p, x, 3.4, 2.8, 1.05, rng, 2)


def waystone(p):
    """The field Waystone (step 77): a hewn monolith leaning out of a low cracked, stepped base.
    Two steps of dark stone ring the foot (rubble and roots where they have slipped), a tapering
    standing stone leans 5 degrees toward the gate, three carved rune bands each hold a glow groove,
    an aether crystal core shows through a cleft near the top, barnacles and kelp climb from the
    old waterline, moss-green kelp at the foot. Glow is its own slot so the game wakes it when
    attuned. About 2.2 m across at the foot, 4.6 m tall; ground y = 0, standing stone centred."""
    rng = random.Random(11)
    S = "stone"
    # Stepped base, an octagon-ish of boxes: two tiers, cracked (one corner slumped).
    p.box((0, 0.14, 0), (2.5, 0.28, 2.5), S, 0.07, rot=(0, 8, 0))
    p.box((0, 0.4, 0), (1.9, 0.26, 1.9), S, 0.06, rot=(0, -6, 0))
    p.box((1.2, 0.08, 0.9), (0.9, 0.16, 0.7), S, 0.05, rot=(0, 25, 4))     # slipped slab
    p.box((-1.25, 0.1, -0.8), (0.7, 0.2, 0.9), S, 0.05, rot=(0, -20, -5))
    # Rubble and roots round the foot.
    for k in range(7):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(1.35, 1.9)
        s = rng.uniform(0.18, 0.38)
        p.box((math.cos(a) * r, s * 0.4, math.sin(a) * r), (s, s * 0.8, s * 1.1), "monolith", 0.04,
              rot=(rng.uniform(-10, 10), rng.uniform(0, 90), rng.uniform(-10, 10)))
    for k in range(5):
        a = rng.uniform(0, 2 * math.pi)
        p.cyl((math.cos(a) * 1.75, 0.05, math.sin(a) * 1.75), (math.cos(a) * 0.95, 0.5, math.sin(a) * 0.95),
              0.07, "kelp", 5, r2=0.03)
    # The standing stone: a rough hewn mass leaning toward +z, tapering up.
    lean = math.radians(5.0)
    def at(y, dz=0.0):
        return Vector((0.0, y, y * math.tan(lean) + dz))
    base_y = 0.5
    p.cyl(at(base_y), at(4.2), 0.72, "monolith", 6, r2=0.4, bevel=0.04)
    p.cyl(at(4.15), at(4.75), 0.42, "monolith", 6, r2=0.1, bevel=0.03)        # the broken-off tip
    # Hewn lumps to break the cylinder: noise-pushed slabs on the faces.
    for k in range(6):
        y = 0.9 + k * 0.6
        a = rng.uniform(0, 2 * math.pi)
        c = at(y) + Vector((math.cos(a) * 0.5, 0, math.sin(a) * 0.5))
        p.box(c, (0.5, 0.45, 0.4), "monolith", 0.05, rot=(rng.uniform(-12, 12), math.degrees(-a), rng.uniform(-12, 12)))
    # Rune bands: proud rings, a glow groove set in the front of each.
    for y, w in ((1.2, 0.82), (2.2, 0.68), (3.2, 0.56)):
        p.cyl(at(y - 0.1), at(y + 0.1), w * 1.0, S, 6, bevel=0.03)
        p.box(at(y, w * 0.9 - 0.02), (w * 0.9, 0.06, 0.08), "glow", 0.0)
        for dx in (-0.22, 0.22):
            p.box(at(y + 0.2, w * 0.82), (0.05, 0.22, 0.06), "glow", 0.0, rot=(0, 0, 18 * (1 if dx > 0 else -1)))
    # The core: a crystal showing through a cleft near the top, set in a frame of stone lips.
    cz = at(3.75, 0.36)
    p.box(cz + Vector((0, 0, 0.0)), (0.3, 0.9, 0.18), "glow", 0.0, rot=(-8, 0, 0))
    p.box(cz + Vector((-0.22, 0, -0.02)), (0.12, 1.0, 0.2), S, 0.03)
    p.box(cz + Vector((0.22, 0, -0.02)), (0.12, 1.0, 0.2), S, 0.03)
    # A vein of glow running down from the core to the first band.
    p.box(at(2.65, 0.62), (0.06, 1.0, 0.06), "glow", 0.0)
    # The old waterline: barnacle bumps and hanging kelp low on the stone.
    for k in range(10):
        a = rng.uniform(0, 2 * math.pi)
        y = rng.uniform(0.6, 1.5)
        rr = 0.7 - (y - 0.5) * 0.08
        c = at(y) + Vector((math.cos(a) * rr, 0, math.sin(a) * rr))
        p.cyl(c, c + Vector((math.cos(a), 0, math.sin(a))) * 0.1, rng.uniform(0.05, 0.1), S, 5)
    for k in range(3):
        a = k * 2.1 + 0.6
        x, z = math.cos(a) * 0.72, math.sin(a) * 0.72 + 0.06
        for j in range(3):
            xo = x + (j - 1) * 0.1
            p.box((xo, 1.15 - j * 0.0, z * 1.0 + 0.03), (0.09, 1.0 + 0.2 * j, 0.03), "kelp", 0.0,
                  rot=(0, math.degrees(-a) + 90, rng.uniform(-8, 8)))


# --- Gloamfen (step 142, docs/PLAN-region2.md "Gloamfen look") ----------------------------------

def stilt_hut(p, lamp=False):
    """Stilthome's stilt hut: four crooked stilts with cross bracing, a plank floor 3.6 m square at
    2.4 m (the field's collider stops you under it), plank walls with gaps and a door, a hipped
    reed-thatch roof, a ladder down the front (+z) and a broken porch board. `lamp`: one aether-blue
    lantern by the door (safe light; the shrine hut)."""
    rng = random.Random(61)
    F = 2.4
    for dx in (-1.4, 1.4):
        for dz in (-1.4, 1.4):
            foot = (dx * 1.12 + rng.uniform(-0.1, 0.1), -0.3, dz * 1.12 + rng.uniform(-0.1, 0.1))
            p.cyl(foot, (dx, F, dz), 0.13, "bark", segs=6, r2=0.1)
    for dz in (-1.4, 1.4):   # X braces on the two long sides
        p.cyl((-1.5, 0.4, dz), (1.5, F - 0.25, dz), 0.05, "wood", segs=4)
        p.cyl((1.5, 0.5, dz), (-1.5, F - 0.3, dz), 0.05, "wood", segs=4)
    p.cyl((-1.45, 1.0, -1.45), (-1.45, 1.1, 1.45), 0.05, "wood", segs=4)
    for i in range(5):   # floor planks with gaps
        x = -1.44 + i * 0.72
        p.box((x, F, rng.uniform(-0.05, 0.05)), (0.68, 0.14, 3.7 + rng.uniform(-0.1, 0.15)), "wood", bevel=0.0)
    H = 1.75
    for side in range(4):   # plank walls, a door gap in the front
        for i in range(7):
            t = -1.5 + i * 0.5
            if side == 0 and abs(t) < 0.4:
                continue
            h = H + rng.uniform(-0.15, 0.1)
            if side < 2:
                z = 1.65 if side == 0 else -1.65
                p.box((t, F + h * 0.5, z), (0.46, h, 0.07), "wood", bevel=0.0, rot=(0, 0, rng.uniform(-3, 3)))
            else:
                x = 1.65 if side == 2 else -1.65
                p.box((x, F + h * 0.5, t), (0.07, h, 0.46), "wood", bevel=0.0, rot=(rng.uniform(-3, 3), 0, 0))
    # Hipped thatch roof: a low square pyramid with a ragged second layer.
    p.cyl((0, F + H - 0.1, 0), (0, F + H + 1.5, 0), 2.75, "thatch", segs=4, r2=0.12)
    p.cyl((0, F + H + 0.15, 0), (0, F + H + 1.2, 0), 2.35, "thatch", segs=4, r2=0.3)
    # Layered shingle rows (darker bundles) and ragged eave tufts hanging past the roof edge.
    for lv in range(3):
        y = F + H + 0.05 + lv * 0.42
        r = 2.5 - lv * 0.7
        p.cyl((0, y, 0), (0, y + 0.16, 0), r, "bark", segs=4, r2=r - 0.18, caps=False)
    for k in range(8):
        side = k % 4
        t = -1.6 + (k // 4) * 2.4 + rng.uniform(-0.2, 0.2)
        d = 2.2 + rng.uniform(-0.05, 0.18)
        c = [(t, 0, d), (t, 0, -d), (d, 0, t), (-d, 0, t)][side]
        p.box((c[0], F + H - 0.28, c[2]), (0.1, 0.5 + rng.uniform(0, 0.25), 0.1), "thatch", bevel=0.0,
              rot=(rng.uniform(-10, 10), 0, rng.uniform(-10, 10)))
    # A fishing net slung over the porch rail: a coarse grid of cord with floats.
    for i in range(5):
        x = 0.55 + i * 0.22
        p.box((x, F + 0.55, 1.82), (0.02, 0.8, 0.02), "dark", bevel=0.0)
    for j in range(4):
        p.box((1.0, F + 0.25 + j * 0.2, 1.82), (0.95, 0.02, 0.02), "dark", bevel=0.0)
    p.box((0.6, F + 0.1, 1.82), (0.09, 0.07, 0.05), "moss", bevel=0.0)
    p.box((1.35, F + 0.12, 1.82), (0.09, 0.07, 0.05), "moss", bevel=0.0)
    # Ladder down the front, and a broken porch board.
    for x in (-0.3, 0.3):
        p.cyl((x, -0.1, 2.6), (x, F + 0.1, 1.85), 0.04, "wood", segs=4)
    for k in range(5):
        y = 0.35 + k * 0.45
        z = 2.6 - (y + 0.1) / (F + 0.2) * 0.75
        p.box((0, y, z), (0.7, 0.05, 0.07), "wood", bevel=0.0)
    p.box((1.05, F - 0.25, 2.25), (0.55, 0.08, 1.2), "wood", bevel=0.0, rot=(-22, 0, 0))
    if lamp:
        p.cyl((-0.75, F + 1.6, 1.75), (-0.75, F + 1.9, 1.75), 0.02, "dark", segs=4)
        p.box((-0.75, F + 1.42, 1.75), (0.22, 0.3, 0.22), "dark", bevel=0.0)
        p.box((-0.75, F + 1.42, 1.75), (0.16, 0.24, 0.26), "glow", bevel=0.0)
        p.box((-0.75, F + 1.42, 1.75), (0.26, 0.24, 0.16), "glow", bevel=0.0)


def rope_walk(p):
    """A sagging rope walkway 8 m along x between two huts at floor height: plank slats threaded on two
    ropes with posts at both ends, three slats missing. Decorative (no collider), hangs above head."""
    rng = random.Random(77)
    L = 8.0
    n = 18
    def sag(x):
        return -0.55 * (1 - (2 * x / L) ** 2)
    for i in range(n):
        x = -L / 2 + 0.25 + i * (L - 0.5) / (n - 1)
        if i in (6, 11, 12):
            continue
        p.box((x, sag(x), 0), (0.34, 0.05, 1.0 + rng.uniform(-0.05, 0.1)), "wood", bevel=0.0,
              rot=(0, rng.uniform(-4, 4), 0))
    for zz in (-0.5, 0.5):
        for i in range(5):
            x0 = -L / 2 + i * L / 5
            x1 = x0 + L / 5
            p.cyl((x0, sag(x0) + 0.9, zz), (x1, sag(x1) + 0.9, zz), 0.025, "dark", segs=4)
        for i in (0, 4, 9, 14, 17):
            x = -L / 2 + 0.25 + i * (L - 0.5) / (n - 1)
            p.cyl((x, sag(x), zz), (x, sag(x) + 0.9, zz), 0.02, "dark", segs=3)
    for sx in (-1, 1):
        p.cyl((sx * L / 2, -0.1, -0.5), (sx * L / 2, 1.1, -0.5), 0.07, "bark", segs=5)
        p.cyl((sx * L / 2, -0.1, 0.5), (sx * L / 2, 1.1, 0.5), 0.07, "bark", segs=5)


def boardwalk_end(p):
    """The snapped end of a boardwalk: two rotten bearers, planks stopping short at ragged lengths,
    one plank hanging by a nail, two bare stubs of post, a moss tuft."""
    rng = random.Random(83)
    for z in (-0.55, 0.55):
        p.cyl((-1.6, -0.05, z), (0.9, -0.12, z), 0.07, "bark", segs=5, r2=0.05)
    for i in range(6):
        x = -1.5 + i * 0.4
        ln = 1.3 + (rng.uniform(-0.1, 0.1) if i < 4 else -0.35 * (i - 3))
        p.box((x, 0.04, 0), (0.34, 0.06, ln), "wood", bevel=0.0, rot=(0, rng.uniform(-3, 3), 0))
    p.box((0.9, -0.1, 0.35), (0.34, 0.05, 1.0), "wood", bevel=0.0, rot=(0, 8, -32))
    for z in (-0.6, 0.6):
        p.cyl((-1.7, -0.2, z), (-1.7, 0.55, z), 0.07, "bark", segs=5, r2=0.05)
    p.box((-0.6, 0.09, 0.2), (0.5, 0.05, 0.3), "moss", bevel=0.02)


def stilt_hut_lamp(p):
    stilt_hut(p, lamp=True)


def sunk_log(p):
    """A half-sunk log, 3.2 m along x with its middle at the water line: bark, two snapped branch
    stubs, a strip of moss along the top."""
    p.cyl((-1.6, -0.12, 0), (1.6, -0.05, 0.08), 0.3, "bark", segs=7, r2=0.26)
    p.cyl((-0.4, 0.05, 0.05), (-0.2, 0.45, 0.35), 0.07, "bark", segs=4, r2=0.04)
    p.cyl((0.8, 0.05, -0.05), (1.05, 0.35, -0.35), 0.06, "bark", segs=4, r2=0.03)
    p.box((0.1, 0.18, 0.02), (2.2, 0.06, 0.3), "moss", bevel=0.02)


def stump(p):
    """A rotted stump about 0.5 m tall: a flared bark ring, a jagged broken top and a moss cap."""
    rng = random.Random(29)
    p.cyl((0, -0.1, 0), (0, 0.42, 0), 0.5, "bark", segs=8, r2=0.36)
    for k in range(5):
        a = math.tau * k / 5 + rng.uniform(-0.2, 0.2)
        h = rng.uniform(0.12, 0.32)
        p.box((math.cos(a) * 0.27, 0.42 + h * 0.5, math.sin(a) * 0.27), (0.14, h, 0.1), "bark", bevel=0.0,
              rot=(0, -math.degrees(a), rng.uniform(-8, 8)))
    p.cyl((0.05, 0.4, -0.02), (0.05, 0.45, -0.02), 0.26, "moss", segs=7)


BUILDERS = {f.__name__: f for f in (boulder_s, boulder_m, boulder_l, cliff_a, cliff_b, cliff_c, crag_a, crag_b, crag_c, crag_d, rim_a, rim_b, spire_gate, waystone,
                                    stilt_hut, stilt_hut_lamp, sunk_log, stump, rope_walk, boardwalk_end)}


def tri_count(ob):
    return sum(len(q.vertices) - 2 for q in ob.data.polygons)


def build(pid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bp._mats.clear()
    p = bp.Prop(pid)
    BUILDERS[pid](p)
    ob = p.build()
    tris = tri_count(ob)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "a").close()   # Godot must not import the .blend files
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
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
