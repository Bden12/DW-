"""Builds the Aetherworks' lab kit in Blender: art/lab/<id>.glb for the game and art/lab/src/<id>.blend to
open and edit by hand (step 274; art README §6, docs/PLAN-region3.md "Palette").

    python build_lab_kit.py [id ...]                                 # with Blender's Python module (bpy)
    blender --background --python build_lab_kit.py -- [id ...]       # with the Blender app

A research station left to rot. Godot coordinates (x right, y up, +z into the room; z = 0 is the wall's
face and y = 0 the floor, walls are 2.5 m tall, a cell is 5 m). Inside (the Crucible): benches, specimen
tanks, server racks, consoles, pipe runs, bulkhead posts, dead lamps. Outside (the Grounds): building faces
the size of FieldKit's cliff faces (10 x 9 m, 1.3 m deep), cargo containers, tanks, barriers, the dome.
Material slots are names only; `LabKit` swaps each for the game's material by name:
    paint (worn enamel)  steel  dark  concrete  rust  stripe (worn ochre)  cable  paper  vine
    pane (clear, grimy glass)  fluid (sick violet-white aether)  lamp (failing white-cyan)  screen (dimmer)
Every piece has a triangle budget (BUDGET); the build fails if one goes over.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy first: it makes bmesh importable)
import bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402  (the camp's Prop class: bevelled boxes, cylinders, rings)

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "lab")
SRC = os.path.join(OUT, "src")

COLORS = {"paint": (0.5, 0.54, 0.51, 1), "steel": (0.2, 0.22, 0.22, 1), "dark": (0.03, 0.04, 0.04, 1),
          "concrete": (0.4, 0.41, 0.39, 1), "rust": (0.33, 0.19, 0.11, 1), "stripe": (0.55, 0.42, 0.16, 1),
          "cable": (0.07, 0.07, 0.07, 1), "paper": (0.6, 0.6, 0.54, 1), "vine": (0.16, 0.27, 0.12, 1),
          "pane": (0.6, 0.8, 0.76, 0.3), "fluid": (0.7, 0.6, 0.95, 1),
          "lamp": (0.62, 0.9, 0.84, 1), "screen": (0.4, 0.7, 0.65, 1)}
SLOTS = list(COLORS)
BUDGET = {"bench": 1400, "bench_tipped": 600, "tank": 900, "tank_broken": 900, "server": 1400, "server_fallen": 700,
          "console": 900, "gurney": 1100, "lockers": 700, "drums": 360, "debris": 700, "pipes": 1000, "cables": 1000,
          "vent": 800, "window": 500, "lamp": 160, "post": 500, "vines": 400, "litter": 200, "floor_cable": 400,
          "face_windows": 620, "face_vents": 620, "face_shutter": 620, "container": 1100, "barrier": 300,
          "chunk": 100, "silo": 1300, "dish": 900, "mast": 900, "rooftop": 900, "dome": 9000}

bp.SLOTS[:] = SLOTS
bp.COLORS.update(COLORS)


def quad(p, pts, slot):
    f = p.bm.faces.new([p.bm.verts.new(q) for q in pts])
    f.material_index = SLOTS.index(slot)


def hose(p, pts, r, slot="cable", segs=5):
    """A cable or pipe through the points."""
    for a, b in zip(pts, pts[1:]):
        p.cyl(a, b, r, slot, segs=segs, caps=False)


def sag(a, b, drop, n=5):
    out = []
    for i in range(n + 1):
        t = i / n
        out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - drop * 4 * t * (1 - t), a[2] + (b[2] - a[2]) * t))
    return out


def shards(p, rng, c, n, spread):
    for _ in range(n):
        x, z = c[0] + rng.uniform(-spread, spread), c[1] + rng.uniform(-spread, spread)
        a, s = rng.uniform(0, math.tau), rng.uniform(0.07, 0.2)
        quad(p, [(x + math.cos(a + k) * s * rng.uniform(0.5, 1.0), 0.025, z + math.sin(a + k) * s) for k in (4.2, 2.1, 0.0)], "pane")


def tangle(p, rng, x, y, z, w, slot="cable", n=3):
    """Torn cable ends hanging out of something."""
    for _ in range(n):
        x0 = x + rng.uniform(-w, w)
        ln = rng.uniform(0.3, 0.8)
        hose(p, [(x0, y, z), (x0 + rng.uniform(-0.1, 0.1), y - ln * 0.5, z + 0.12), (x0 + rng.uniform(-0.2, 0.2), y - ln, z + 0.06)], 0.018, slot, 4)


# --- Inside -----------------------------------------------------------------------------------

def bench(p):
    p.box((0, 0.88, 0.5), (2.8, 0.07, 0.9), "paint", 0.015)
    for x in (-1.0, 1.0):
        p.box((x, 0.43, 0.48), (0.7, 0.84, 0.78), "paint", 0.015)
        for y in (0.22, 0.5, 0.74):
            p.box((x, y, 0.89), (0.3, 0.03, 0.03), "steel", 0.0)
    p.box((0, 0.5, 0.12), (1.3, 0.7, 0.04), "steel", 0.0)
    p.box((0, 1.55, 0.14), (2.8, 0.05, 0.28), "steel", 0.0)                     # the shelf
    for x in (-1.35, 1.35):
        p.box((x, 1.22, 0.08), (0.05, 0.66, 0.05), "steel", 0.0)
    p.box((-0.75, 1.2, 0.42), (0.62, 0.44, 0.07), "steel", 0.02, rot=(-8, 14, 0))  # a monitor
    p.box((-0.74, 1.2, 0.462), (0.54, 0.36, 0.015), "screen", 0.0, rot=(-8, 14, 0))
    p.box((-0.75, 0.96, 0.4), (0.1, 0.12, 0.1), "steel", 0.0)
    p.cyl((0.55, 0.91, 0.5), (0.55, 1.12, 0.5), 0.11, "pane", segs=8, r2=0.03)      # flasks
    p.cyl((0.85, 0.91, 0.62), (0.85, 1.2, 0.62), 0.05, "pane", segs=6)
    p.cyl((0.85, 0.92, 0.62), (0.85, 1.02, 0.62), 0.04, "fluid", segs=6)
    p.cyl((1.1, 0.93, 0.4), (1.1, 1.14, 0.55), 0.05, "pane", segs=6)
    for x, h in ((-0.2, 0.2), (0.05, 0.28), (0.3, 0.16)):
        p.cyl((x, 1.57, 0.14), (x, 1.57 + h, 0.14), 0.06, "rust" if h < 0.2 else "pane", segs=6)
    p.box((0.2, 0.925, 0.55), (0.3, 0.012, 0.4), "paper", 0.0, rot=(0, 20, 0))


def bench_tipped(p):
    rng = random.Random(3)
    p.box((0, 0.6, 0.75), (2.5, 0.07, 0.9), "paint", 0.015, rot=(78, 12, 0))
    p.box((0.7, 0.42, 0.42), (0.7, 0.8, 0.7), "paint", 0.015, rot=(84, 12, 0))
    p.box((-0.8, 0.36, 0.4), (0.06, 0.06, 0.8), "steel", 0.0, rot=(0, 12, 0))
    p.box((-0.4, 0.22, 1.55), (0.62, 0.44, 0.07), "steel", 0.02, rot=(-62, 40, 8))
    p.box((-0.38, 0.262, 1.56), (0.5, 0.34, 0.02), "dark", 0.0, rot=(-62, 40, 8))
    for _ in range(7):
        p.box((rng.uniform(-1.3, 1.3), 0.02, rng.uniform(1.2, 2.2)), (0.21, 0.006, 0.3), "paper", 0.0, rot=(0, rng.uniform(0, 180), 0))
    shards(p, rng, (0.5, 1.6), 8, 0.5)


def _tank_base(p):
    p.cyl((0, 0, 0.95), (0, 0.32, 0.95), 0.86, "steel", segs=14, r2=0.8)
    p.ring((0, 0.36, 0.95), 0.72, 0.12, 0.1, "paint", segs=14, axis="y")
    p.box((0, 0.2, 1.78), (0.5, 0.26, 0.12), "paint", 0.02, rot=(-20, 0, 0))


def tank(p):
    _tank_base(p)
    p.cyl((0, 0.4, 0.95), (0, 2.3, 0.95), 0.68, "pane", segs=14, caps=False)
    p.cyl((0, 0.36, 0.95), (0, 1.5, 0.95), 0.6, "fluid", segs=14)
    p.cyl((0, 2.28, 0.95), (0, 2.62, 0.95), 0.8, "steel", segs=14, r2=0.62)
    p.ring((0, 1.34, 0.95), 0.7, 0.05, 0.08, "steel", segs=14, axis="y")
    for a in (35, 145, 270):
        x, z = math.cos(math.radians(a)) * 0.74, math.sin(math.radians(a)) * 0.74
        p.box((x, 1.3, 0.95 + z), (0.07, 2.0, 0.07), "steel", 0.0)
    for s in (-1, 1):
        hose(p, [(s * 0.35, 2.55, 0.8), (s * 0.55, 2.75, 0.35), (s * 0.6, 2.3, 0.04)], 0.06, "cable")


def tank_broken(p):
    rng = random.Random(9)
    _tank_base(p)
    n = 14
    for i in range(n):                                                        # the jagged stub of the glass
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        h0, h1 = rng.uniform(0.5, 1.5), rng.uniform(0.45, 1.3)
        quad(p, [(math.cos(a) * 0.68, y, 0.95 + math.sin(a) * 0.68) for a, y in ((a0, 0.38), (a0, h0), (a1, h1), (a1, 0.38))], "pane")
    p.cyl((0, 0.36, 0.95), (0, 0.42, 0.95), 0.6, "dark", segs=14)
    for a in (35, 270):
        x, z = math.cos(math.radians(a)) * 0.74, math.sin(math.radians(a)) * 0.74
        p.box((x, 1.3, 0.95 + z), (0.07, 2.0, 0.07), "steel", 0.0, rot=(0, 0, 4))
    p.cyl((0.15, 2.2, 0.8), (0.28, 2.5, 0.75), 0.8, "steel", segs=14, r2=0.62)    # its cap, hanging askew
    tangle(p, rng, 0.1, 2.2, 0.9, 0.3, n=4)
    shards(p, rng, (0, 1.9), 14, 0.9)
    quad(p, [(math.cos(a) * rng.uniform(0.6, 1.1), 0.02, 2.0 + math.sin(a) * rng.uniform(0.5, 0.9)) for a in [-math.tau * k / 9 for k in range(9)]], "dark")


def _rack(p, x, rot=(0, 0, 0), lean=0.0, lit=True):
    p.box((x + lean, 1.05, 0.42), (0.82, 2.1, 0.8), "steel", 0.02, rot=rot)
    for k in range(6):
        y = 0.3 + 0.3 * k
        out = 0.12 if k == 3 else 0.0
        p.box((x + lean * (y / 1.05), y, 0.8 + out), (0.7, 0.22, 0.08), "dark" if k % 2 else "paint", 0.0, rot=rot)
        if lit and k in (1, 4):
            p.box((x + lean * (y / 1.05) + 0.2, y, 0.85 + out), (0.16, 0.04, 0.02), "lamp", 0.0, rot=rot)


def server(p):
    rng = random.Random(4)
    _rack(p, -0.95)
    _rack(p, 0.0, lit=False)
    _rack(p, 0.98, rot=(0, 0, -5), lean=0.06)
    p.box((-1.5, 1.05, 1.1), (0.05, 1.9, 0.72), "paint", 0.0, rot=(0, 24, 0))    # a door hanging open
    tangle(p, rng, 0.0, 1.5, 0.86, 0.3, n=5)
    hose(p, sag((-0.95, 2.12, 0.4), (0.0, 2.12, 0.4), -0.2), 0.04)
    hose(p, sag((0.0, 2.12, 0.5), (1.1, 2.1, 0.5), -0.25), 0.04)


def server_fallen(p):
    rng = random.Random(6)
    p.box((0, 0.5, 1.1), (0.82, 0.8, 2.1), "steel", 0.02, rot=(-9, 24, 0))
    for k in range(5):
        p.box((-0.3 + 0.17 * k, 0.94 - 0.055 * k, 0.35 + 0.38 * k), (0.7, 0.08, 0.26), "dark" if k % 2 else "paint", 0.0, rot=(-9, 24, 0))
    hose(p, [(-0.4, 0.5, 0.3), (-0.8, 0.1, 0.9), (-0.7, 0.04, 1.6), (-1.2, 0.04, 2.0)], 0.04)
    hose(p, [(-0.3, 0.6, 0.2), (-0.9, 0.2, 0.4), (-1.4, 0.04, 1.0)], 0.04)
    for _ in range(4):
        p.box((rng.uniform(0.6, 1.4), 0.06, rng.uniform(0.6, 2.0)), (0.5, 0.06, 0.2), "dark", 0.0, rot=(0, rng.uniform(0, 180), 0))


def console(p):
    p.box((0, 0.4, 0.5), (2.6, 0.8, 0.7), "paint", 0.03)
    p.box((0, 0.92, 0.62), (2.6, 0.08, 0.7), "steel", 0.02, rot=(22, 0, 0))
    for i, x in enumerate((-0.85, 0.0, 0.85)):
        for k in range(3):
            p.box((x - 0.2 + 0.2 * k, 0.985, 0.6), (0.12, 0.03, 0.22), "dark" if (k + i) % 2 else "stripe", 0.0, rot=(22, 0, 0))
    p.box((0, 1.5, 0.22), (2.6, 1.0, 0.16), "steel", 0.03, rot=(-6, 0, 0))
    for x, slot in ((-0.82, "screen"), (0.0, "dark"), (0.82, "dark")):
        p.box((x, 1.5, 0.315), (0.74, 0.7, 0.02), slot, 0.0, rot=(-6, 0, 0))
    quad(p, [(0.6, 1.3, 0.35), (1.1, 1.42, 0.34), (0.95, 1.78, 0.32)], "pane")
    p.box((0, 0.1, 0.87), (2.6, 0.2, 0.04), "stripe", 0.0)
    tangle(p, random.Random(2), 0.9, 0.75, 0.86, 0.3, n=3)


def gurney(p):
    p.box((0, 0.82, 1.1), (0.85, 0.1, 2.1), "steel", 0.02)
    p.box((0, 0.91, 1.2), (0.76, 0.1, 1.5), "paper", 0.03)
    p.box((0, 1.05, 0.32), (0.76, 0.1, 0.62), "paper", 0.03, rot=(32, 0, 0))
    for z in (0.75, 1.2, 1.65):
        p.box((0, 0.97, z), (0.8, 0.03, 0.09), "cable", 0.0)
    p.box((0, 0.42, 1.1), (0.3, 0.76, 0.5), "paint", 0.02)
    p.box((0, 0.05, 1.1), (0.9, 0.1, 1.5), "steel", 0.02)
    hose(p, [(0.9, 0, 0.3), (0.9, 1.9, 0.3), (0.5, 2.25, 0.7), (0.15, 2.0, 1.1)], 0.04, "steel", 6)
    p.cyl((0.15, 2.02, 1.1), (0.12, 1.86, 1.14), 0.12, "paint", segs=12, r2=0.34)
    p.cyl((0.12, 1.87, 1.14), (0.118, 1.85, 1.145), 0.28, "lamp", segs=12)
    p.cyl((0.9, 0, 0.3), (0.9, 0.06, 0.3), 0.28, "steel", segs=10)
    p.cyl((-0.75, 0, 0.6), (-0.75, 1.7, 0.6), 0.025, "steel", segs=5)
    p.box((-0.75, 1.55, 0.66), (0.2, 0.32, 0.06), "pane", 0.0)
    hose(p, [(-0.75, 1.4, 0.66), (-0.68, 1.0, 0.75), (-0.4, 0.98, 0.9)], 0.015, "cable", 4)


def lockers(p):
    for i, x in enumerate((-1.05, -0.35, 0.35, 1.05)):
        p.box((x, 1.0, 0.28), (0.68, 2.0, 0.55), "paint" if i != 2 else "dark", 0.015)
        if i != 2:
            for y in (1.6, 1.68, 1.76):
                p.box((x, y, 0.56), (0.36, 0.025, 0.02), "dark", 0.0)
            p.box((x + 0.24, 1.05, 0.57), (0.04, 0.16, 0.04), "steel", 0.0)
    p.box((0.78, 0.94, 0.86), (0.04, 1.8, 0.64), "paint", 0.0, rot=(0, 18, 5))
    p.box((-0.4, 0.06, 1.0), (0.5, 0.1, 0.34), "stripe", 0.02, rot=(0, 30, 0))
    p.box((0.1, 2.14, 0.28), (0.6, 0.26, 0.4), "rust", 0.02, rot=(0, 12, 0))


def _drum(p, a, b, slot="stripe"):
    p.cyl(a, b, 0.3, slot, segs=10)
    for t in (0.35, 0.94):
        c = [a[k] + (b[k] - a[k]) * t for k in range(3)]
        d = [a[k] + (b[k] - a[k]) * (t + 0.035) for k in range(3)]
        p.cyl(c, d, 0.325, "steel", segs=10)


def drums(p):
    _drum(p, (-0.5, 0, 0.5), (-0.5, 0.9, 0.5))
    _drum(p, (0.2, 0, 0.42), (0.2, 0.9, 0.42), "paint")
    _drum(p, (0.75, 0.33, 1.0), (0.1, 0.33, 1.6), "rust")
    quad(p, [(0.0 + math.cos(a) * 0.6, 0.02, 1.95 + math.sin(a) * 0.4) for a in [-math.tau * k / 10 for k in range(10)]], "dark")


def debris(p):
    rng = random.Random(12)
    for i in range(9):                                                      # fallen ceiling tiles and framing
        a, d = rng.uniform(0, math.tau), rng.uniform(0, 0.9)
        p.box((math.cos(a) * d, 0.06 + 0.05 * i * (1 - d), 0.9 + math.sin(a) * d * 0.8), (0.6, 0.05, 0.6), "paint" if i % 3 else "concrete",
              0.0, rot=(rng.uniform(-22, 22), rng.uniform(0, 180), rng.uniform(-22, 22)))
    for _ in range(3):
        p.box((rng.uniform(-0.5, 0.5), 0.35, 0.9), (1.9, 0.06, 0.06), "steel", 0.0, rot=(0, rng.uniform(0, 180), rng.uniform(-18, 18)))
    hose(p, [(-0.9, 0.04, 0.4), (-0.3, 0.3, 0.8), (0.3, 0.1, 1.3), (1.0, 0.04, 1.2)], 0.035)
    p.box((0.5, 0.2, 1.4), (1.1, 0.1, 0.2), "steel", 0.0, rot=(8, 35, 10))      # a light fitting
    p.box((0.5, 0.145, 1.4), (1.0, 0.03, 0.14), "lamp", 0.0, rot=(8, 35, 10))


def pipes(p):
    for y, r, slot in ((2.05, 0.13, "rust"), (1.72, 0.09, "paint"), (0.32, 0.11, "steel")):
        p.cyl((-2.45, y, 0.2), (2.45, y, 0.2), r, slot, segs=8)
        for x in (-1.9, 0.0, 1.9):
            p.cyl((x - 0.05, y, 0.2), (x + 0.05, y, 0.2), r + 0.045, "steel", segs=8)
            p.box((x, y, 0.06), (0.08, 0.3, 0.12), "steel", 0.0)
    p.cyl((0.95, 0.32, 0.2), (0.95, 1.72, 0.2), 0.07, "steel", segs=8)
    p.ring((0.95, 1.05, 0.42), 0.2, 0.045, 0.045, "stripe", segs=12)
    p.box((0.95, 1.05, 0.42), (0.38, 0.04, 0.03), "stripe", 0.0)
    p.cyl((0.95, 1.05, 0.2), (0.95, 1.05, 0.44), 0.035, "steel", segs=6)
    p.cyl((-1.0, 0.32, 0.2), (-1.0, 1.15, 0.2), 0.09, "rust", segs=8)          # sheared off
    p.box((-1.0, 1.75, 0.3), (0.34, 0.3, 0.2), "steel", 0.02)


def cables(p):
    rng = random.Random(8)
    p.box((0, 2.18, 0.2), (4.9, 0.05, 0.34), "steel", 0.0)
    for s in (0.04, 0.36):
        p.box((0, 2.24, s), (4.9, 0.12, 0.03), "steel", 0.0)
    for k in range(3):
        hose(p, [(-2.4, 2.28, 0.1 + 0.09 * k), (0, 2.3, 0.12 + 0.09 * k), (2.4, 2.28, 0.1 + 0.09 * k)], 0.045, "cable" if k else "rust")
    hose(p, sag((-1.8, 2.15, 0.3), (-0.2, 2.15, 0.3), 0.75, 6), 0.04)
    hose(p, sag((-1.2, 2.15, 0.34), (0.9, 2.15, 0.34), 0.5, 6), 0.03, "stripe")
    tangle(p, rng, 1.6, 2.15, 0.25, 0.4, n=6)
    p.box((1.5, 1.2, 0.12), (0.7, 0.9, 0.22), "paint", 0.02)                  # a junction box, its lid gone
    p.box((1.5, 1.2, 0.235), (0.58, 0.76, 0.01), "dark", 0.0)
    tangle(p, rng, 1.5, 1.45, 0.24, 0.2, n=3)


def vent(p):
    p.box((0, 1.35, 0.1), (1.9, 1.7, 0.2), "steel", 0.03)
    p.ring((0, 1.35, 0.22), 0.68, 0.12, 0.08, "paint", segs=16)
    p.cyl((0, 1.35, 0.2), (0, 1.35, 0.215), 0.64, "dark", segs=16)
    for k in range(5):
        a = math.tau * k / 5
        p.box((math.cos(a) * 0.32, 1.35 + math.sin(a) * 0.32, 0.25), (0.6, 0.2, 0.02), "rust", 0.0, rot=(0, 0, math.degrees(a)))
    p.cyl((0, 1.35, 0.2), (0, 1.35, 0.3), 0.1, "steel", segs=8)
    p.box((0, 2.35, 0.3), (0.9, 0.5, 0.6), "paint", 0.02)
    p.box((-0.75, 0.06, 0.8), (0.9, 0.04, 0.5), "steel", 0.0, rot=(0, 25, 0))   # the grille, fallen off
    for k in range(5):
        p.box((-0.75 + (k - 2) * 0.15, 0.09, 0.8 - (k - 2) * 0.07), (0.04, 0.03, 0.46), "dark", 0.0, rot=(0, 25, 0))


def window(p):
    p.box((0, 1.5, 0.02), (3.9, 1.3, 0.04), "dark", 0.0)
    p.box((0, 2.2, 0.1), (4.1, 0.14, 0.2), "steel", 0.02)
    p.box((0, 0.8, 0.14), (4.1, 0.14, 0.28), "steel", 0.02)
    for x in (-2.0, -0.67, 0.67, 2.0):
        p.box((x, 1.5, 0.09), (0.12, 1.3, 0.18), "steel", 0.02)
    quad(p, [(-1.94, 0.87, 0.12), (-0.73, 0.87, 0.12), (-0.73, 2.13, 0.12), (-1.94, 2.13, 0.12)], "pane")
    quad(p, [(-0.61, 0.87, 0.12), (0.1, 0.87, 0.12), (-0.2, 1.3, 0.12), (-0.3, 1.9, 0.12), (-0.61, 2.13, 0.12)], "pane")
    quad(p, [(0.73, 0.87, 0.12), (1.94, 0.87, 0.12), (1.94, 1.6, 0.12), (1.4, 1.25, 0.12), (1.1, 1.5, 0.12)], "pane")
    p.box((-1.3, 1.9, 0.05), (0.9, 0.06, 0.02), "screen", 0.0)                  # something still on in there
    shards(p, random.Random(5), (0.5, 0.8), 7, 0.6)


def lamp(p):
    p.box((0, 2.1, 0.08), (1.5, 0.2, 0.16), "steel", 0.02)
    p.box((0, 2.07, 0.17), (1.36, 0.1, 0.05), "lamp", 0.0)
    for x in (-0.5, 0, 0.5):
        p.box((x, 2.07, 0.2), (0.03, 0.16, 0.03), "steel", 0.0)


def post(p):
    """A bulkhead post (1.4 m square, 3.2 m tall; its x faces carry the door slot and lamp)."""
    p.box((0, 1.5, 0), (1.2, 3.0, 1.2), "paint", 0.06)
    p.box((0, 0.2, 0), (1.4, 0.4, 1.4), "steel", 0.04)
    p.box((0, 3.1, 0), (1.5, 0.3, 1.5), "steel", 0.05)
    for s in (-1, 1):
        p.box((s * 0.62, 1.5, 0), (0.06, 2.2, 0.5), "dark", 0.0)              # the door's slot
        p.box((s * 0.66, 2.45, 0), (0.05, 0.12, 0.42), "lamp", 0.0)
        for k in range(4):                                                   # worn hazard chevrons, both faces
            p.box((-0.4 + 0.27 * k, 0.72, s * 0.602), (0.13, 0.42, 0.012), "stripe", 0.0, rot=(0, 0, -28))
    p.cyl((0.45, 0.4, 0.66), (0.45, 2.95, 0.66), 0.06, "rust", segs=6)


def vines(p):
    rng = random.Random(21)
    for k in range(9):
        x = (k - 4) * 0.5 + rng.uniform(-0.2, 0.2)
        ln = rng.uniform(0.7, 2.1)
        n = max(3, int(ln / 0.28))
        sway = rng.uniform(-0.3, 0.3)
        for s in range(n):
            t = (s + 0.5) / n
            y, xx = 2.62 - ln * t, x + sway * t * t
            w = 0.19 * (1.0 - 0.5 * t)
            for side in (-1, 1):
                q = [(xx, y + 0.1, 0.07), (xx + side * w, y + 0.07, 0.13), (xx + side * w * 1.1, y - 0.1, 0.14), (xx, y - 0.1, 0.07)]
                quad(p, q if side < 0 else q[::-1], "vine")


def litter(p):
    rng = random.Random(14)
    for _ in range(6):
        p.box((rng.uniform(-1, 1), 0.016, rng.uniform(-1, 1)), (0.21, 0.004, 0.3), "paper", 0.0, rot=(0, rng.uniform(0, 180), 0))
    shards(p, rng, (0.3, -0.4), 8, 0.6)


def floor_cable(p):
    pts = [(-2.4, 0.03, 0.3), (-1.7, 0.03, -0.2), (-0.8, 0.03, -0.3), (0.0, 0.03, 0.2), (0.9, 0.03, 0.4), (1.6, 0.03, -0.1), (2.4, 0.03, -0.2)]
    hose(p, pts, 0.045, "cable", 6)
    hose(p, [(x * 0.93, y, z * 0.4 + 0.12) for x, y, z in pts], 0.035, "rust", 6)


# --- Outside ----------------------------------------------------------------------------------

def _face_shell(p):
    p.box((0, 4.2, 0.45), (10.0, 8.4, 0.9), "concrete", 0.0)
    p.box((0, 0.45, 0.6), (10.0, 0.9, 1.2), "concrete", 0.0)
    p.box((0, 8.6, 0.6), (10.1, 0.6, 1.3), "steel", 0.0)                     # the parapet's flashing
    for x in (-4.8, 4.8):
        p.box((x, 4.4, 0.7), (0.6, 8.0, 1.2), "concrete", 0.0)


def _creep(p, rng, x, y, n=5):
    for _ in range(n):
        xx = x + rng.uniform(-1.1, 1.1)
        ln = rng.uniform(1.0, 3.2)
        for s in range(int(ln / 0.4)):
            yy, w = y - 0.4 * s, rng.uniform(0.2, 0.36)
            quad(p, [(xx - w, yy, 1.27), (xx - w * 0.5, yy - 0.42, 1.31), (xx + w, yy - 0.36, 1.27), (xx + w * 0.6, yy + 0.04, 1.32)], "vine")


def face_windows(p):
    rng = random.Random(31)
    _face_shell(p)
    for y in (2.6, 5.9):
        p.box((0, y, 0.92), (8.4, 1.7, 0.04), "dark", 0.0)
        p.box((0, y - 0.95, 1.0), (8.8, 0.16, 0.3), "steel", 0.0)
        p.box((0, y + 0.95, 1.0), (8.8, 0.16, 0.3), "steel", 0.0)
        for k in range(8):
            x = -4.2 + 1.2 * k
            p.box((x, y, 0.98), (0.1, 1.8, 0.14), "steel", 0.0)
            if k < 7:
                roll = rng.random()
                if roll < 0.45:
                    quad(p, [(x + 0.06, y - 0.85, 0.97), (x + 1.14, y - 0.85, 0.97), (x + 1.14, y + 0.85, 0.97), (x + 0.06, y + 0.85, 0.97)], "pane")
                elif roll < 0.75:
                    quad(p, [(x + 0.06, y - 0.85, 0.97), (x + 1.14, y - 0.85, 0.97), (x + 0.8, y - 0.2, 0.97), (x + 0.06, y + 0.5, 0.97)], "pane")
                else:
                    p.box((x + 0.6, y, 0.99), (1.12, 0.5, 0.04), "rust", 0.0, rot=(0, 0, rng.uniform(-14, 14)))
        p.box((rng.uniform(-3, 3), y + 0.6, 0.95), (0.9, 0.08, 0.02), "lamp", 0.0)
    p.cyl((-4.2, 0, 1.35), (-4.2, 8.6, 1.35), 0.13, "rust", segs=6, caps=False)
    p.box((0, 4.25, 1.0), (10.0, 0.5, 0.24), "stripe", 0.0)
    _creep(p, rng, 2.8, 8.6, 6)


def face_vents(p):
    rng = random.Random(33)
    _face_shell(p)
    for x in (-2.9, 0.0):
        p.box((x, 2.3, 0.98), (2.2, 2.3, 0.2), "steel", 0.0)
        p.box((x, 2.3, 1.085), (1.9, 2.0, 0.01), "dark", 0.0)
        for k in range(5):
            p.box((x, 1.5 + 0.4 * k, 1.12), (1.9, 0.06, 0.2), "paint" if k != 3 else "rust", 0.0, rot=(30, 0, 0 if k != 3 else 8))
    p.box((2.9, 4.1, 1.15), (1.3, 8.0, 0.9), "paint", 0.0)                   # a duct up the wall
    for y in (1.4, 3.4, 5.4, 7.4):
        p.box((2.9, y, 1.15), (1.42, 0.14, 1.02), "steel", 0.0)
    for y, r, s in ((5.0, 0.22, "rust"), (5.6, 0.15, "paint"), (6.0, 0.15, "steel")):
        p.cyl((-5.0, y, 1.15), (2.25, y, 1.15), r, s, segs=6, caps=False)
        for x in (-4.0, 1.0):
            p.box((x, y, 1.1), (0.14, r * 2 + 0.12, r * 2 + 0.1), "steel", 0.0)
    p.box((-2.9, 7.3, 0.96), (2.4, 0.9, 0.1), "stripe", 0.0)
    _creep(p, rng, -1.0, 8.6, 5)


def face_shutter(p):
    rng = random.Random(35)
    _face_shell(p)
    p.box((-0.8, 2.3, 0.95), (4.6, 4.4, 0.16), "steel", 0.0)
    for k in range(12):
        p.box((-0.8, 0.35 + 0.34 * k, 1.04), (4.0, 0.27, 0.06), "rust" if k in (2, 3) else "paint", 0.0, rot=(0, 0, 3 if k == 3 else 0))
    for s in (-1, 1):
        for k in range(5):
            p.box((-0.8 + s * 2.3, 0.5 + 0.85 * k, 1.06), (0.3, 0.42, 0.1), "stripe", 0.0, rot=(0, 0, 25))
    p.box((-0.8, 4.75, 1.3), (5.2, 0.16, 0.9), "steel", 0.0, rot=(8, 0, 0))     # its canopy
    p.box((-0.8, 4.55, 1.3), (0.9, 0.12, 0.2), "lamp", 0.0)
    p.box((3.1, 2.4, 0.95), (1.5, 1.6, 0.1), "dark", 0.0)
    quad(p, [(2.4, 1.65, 1.01), (3.8, 1.65, 1.01), (3.2, 2.4, 1.01), (2.4, 2.9, 1.01)], "pane")
    p.box((3.1, 1.55, 1.05), (1.7, 0.12, 0.3), "steel", 0.0)
    p.box((2.0, 6.6, 1.0), (2.6, 1.3, 0.22), "steel", 0.0)
    for k in range(4):
        p.box((2.0, 6.15 + 0.3 * k, 1.13), (2.3, 0.06, 0.08), "dark", 0.0)
    p.cyl((4.1, 0, 1.3), (4.1, 8.6, 1.3), 0.12, "rust", segs=6, caps=False)
    _creep(p, rng, -3.2, 8.6, 6)


def container(p):
    """4.6 x 2.6 x 4.6 m: two ISO boxes side by side, as the Dock's solid cells are."""
    for x, slot in ((-1.17, "paint"), (1.17, "rust")):
        p.box((x, 1.3, 0), (2.2, 2.44, 4.5), slot, 0.0)
        for s in (-1, 1):
            for y in (0.09, 2.5):
                p.box((x + s * 1.08, y, 0), (0.14, 0.18, 4.6), "steel", 0.0)
            for z in (-2.24, 2.24):
                p.box((x + s * 1.06, 1.3, z), (0.16, 2.6, 0.12), "steel", 0.0)
        for k in range(11):
            z = -2.0 + 0.4 * k
            p.box((x + (1.12 if x > 0 else -1.12), 1.3, z), (0.07, 2.2, 0.18), slot, 0.0)
            if k % 2:
                p.box((x, 2.55, z), (2.0, 0.06, 0.2), slot, 0.0)
        for s in (-0.5, 0.5):
            p.box((x + s, 1.3, 2.28), (0.96, 2.2, 0.06), slot, 0.0)
            p.cyl((x + s * 0.6, 0.2, 2.35), (x + s * 0.6, 2.4, 2.35), 0.03, "steel", segs=5)
    p.box((-0.75, 1.75, 2.325), (0.5, 0.35, 0.02), "paper", 0.0)
    p.box((1.17, 2.3, 2.325), (1.9, 0.16, 0.02), "stripe", 0.0)


def barrier(p):
    p.box((0, 0.14, 0), (2.2, 0.28, 0.66), "concrete", 0.04)
    p.box((0, 0.5, 0), (2.2, 0.56, 0.3), "concrete", 0.05)
    for k in range(4):
        p.box((-0.75 + 0.5 * k, 0.55, 0.156), (0.2, 0.36, 0.012), "stripe", 0.0, rot=(0, 0, -25))


def chunk(p):
    rng = random.Random(17)
    for c, s, r in (((0, 0.22, 0), (1.0, 0.42, 0.8), (10, 20, -8)), ((0.35, 0.42, -0.1), (0.6, 0.3, 0.5), (-16, 50, 14)),
                    ((-0.45, 0.13, 0.35), (0.4, 0.26, 0.4), (5, 70, 12))):
        p.box(c, s, "concrete", 0.0, rot=r)
    for _ in range(4):
        a = rng.uniform(-0.5, 0.5)
        hose(p, [(a * 0.5, 0.4, 0), (a, 0.75, rng.uniform(-0.2, 0.2)), (a * 1.6, 0.85, rng.uniform(-0.4, 0.4))], 0.018, "rust", 3)


def silo(p):
    for s in (-1, 1):
        for z in (-1, 1):
            p.box((s * 1.2, 0.5, z * 1.2), (0.22, 1.0, 0.22), "steel", 0.0)
    p.cyl((0, 1.0, 0), (0, 5.6, 0), 1.75, "paint", segs=18)
    p.cyl((0, 5.6, 0), (0, 6.3, 0), 1.75, "paint", segs=18, r2=0.5)
    for y in (1.2, 2.7, 4.2, 5.5):
        p.ring((0, y, 0), 1.78, 0.1, 0.16, "rust" if y == 2.7 else "steel", segs=18, axis="y")
    for s in (-0.22, 0.22):
        p.box((s, 3.2, 1.98), (0.05, 5.6, 0.05), "steel", 0.0)
    for k in range(13):
        p.box((0, 0.7 + 0.42 * k, 1.98), (0.44, 0.04, 0.04), "steel", 0.0)
    hose(p, [(1.0, 6.0, 0), (2.3, 5.8, 0), (2.3, 0, 0)], 0.14, "rust", 8)


def dish(p):
    p.cyl((0, 0, 0), (0, 2.2, 0), 0.5, "concrete", segs=8, r2=0.3)
    p.box((0, 2.3, 0), (0.8, 0.5, 0.8), "steel", 0.04)
    t = math.radians(-38)
    rings = []
    for r, d in ((0.0, 0.0), (0.9, 0.12), (1.8, 0.5), (2.5, 1.0)):
        row = []
        for i in range(16):
            a = math.tau * i / 16
            x, y = math.cos(a) * r, math.sin(a) * r
            row.append((x, 3.1 + y * math.cos(t) - d * math.sin(t), 0.3 + y * math.sin(t) + d * math.cos(t)))
        rings.append(row)
    for k in range(3):
        for i in range(16):
            if k == 2 and i in (3, 4, 10):
                continue                                                    # panels gone
            j = (i + 1) % 16
            pts = [rings[k][i], rings[k + 1][i], rings[k + 1][j], rings[k][j]] if k else [rings[0][0], rings[1][i], rings[1][j]]
            quad(p, pts, "paint")
            quad(p, [(q[0], q[1] - 0.03, q[2] - 0.05) for q in reversed(pts)], "steel")
    tip = (0, 3.1 + 1.7 * math.sin(-t), 0.3 + 1.7 * math.cos(t))
    for i in (0, 5, 11):
        hose(p, [rings[2][i], tip], 0.035, "steel", 4)
    p.box(tip, (0.25, 0.25, 0.25), "rust", 0.0)


def mast(p):
    for s in (-1, 1):
        for z in (-1, 1):
            hose(p, [(s * 0.5, 0, z * 0.5), (s * 0.16, 7.0, z * 0.16)], 0.05, "steel", 4)
    for k in range(7):
        w = 0.5 - 0.34 * k / 7
        w2 = 0.5 - 0.34 * (k + 1) / 7
        for s in (-1, 1):
            hose(p, [(s * w, k, -w), (s * w2, k + 1, w2)], 0.028, "rust", 3)
            hose(p, [(-w, k, s * w), (w2, k + 1, s * w2)], 0.028, "rust", 3)
    p.box((0, 7.1, 0), (1.8, 0.12, 0.5), "steel", 0.0)
    for x in (-0.6, 0.0, 0.6):
        p.box((x, 7.3, 0.2), (0.45, 0.32, 0.2), "steel", 0.0, rot=(25, 0, 0))
        p.box((x, 7.26, 0.32), (0.38, 0.24, 0.03), "lamp", 0.0, rot=(25, 0, 0))


def rooftop(p):
    p.box((0, 0.8, 0), (2.6, 1.6, 1.8), "paint", 0.05)
    p.ring((0, 1.64, 0), 0.62, 0.1, 0.12, "steel", segs=14, axis="y")
    p.cyl((0, 1.58, 0), (0, 1.62, 0), 0.58, "dark", segs=14)
    for k in range(4):
        p.box((0, 1.68, 0), (1.1, 0.02, 0.16), "rust", 0.0, rot=(0, 45 * k, 0))
    for k in range(5):
        p.box((0, 0.35 + 0.25 * k, 0.92), (2.2, 0.05, 0.08), "dark", 0.0)
    hose(p, [(1.3, 0.6, 0), (2.3, 0.6, 0), (2.3, 0.25, 0.1), (2.3, 0.25, 2.4)], 0.16, "rust", 8)
    p.cyl((-2.1, 0, 0.3), (-2.1, 1.5, 0.3), 0.3, "steel", segs=10)
    p.cyl((-2.1, 1.5, 0.3), (-2.1, 1.9, 0.3), 0.55, "steel", segs=10, r2=0.1)


def dome(p):
    """The containment dome, radius 28: a geodesic frame with many of its panes broken or gone."""
    rng = random.Random(40)
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=3, radius=28.0)

    def gd(v):
        return (v.co.x, v.co.z, -v.co.y)
    for e in tmp.edges:
        a, b = gd(e.verts[0]), gd(e.verts[1])
        if min(a[1], b[1]) < -0.5:
            continue
        p.cyl(a, b, 0.26, "steel" if rng.random() < 0.8 else "rust", segs=5, caps=False)
    for f in tmp.faces:
        pts = [gd(v) for v in f.verts]
        if min(q[1] for q in pts) < -0.5:
            continue
        roll = rng.random()
        if roll < 0.62:
            quad(p, pts, "pane")
        elif roll < 0.8:                                                    # a jagged corner left in the frame
            m = [pts[0][k] * 0.6 + pts[1][k] * 0.4 for k in range(3)]
            n = [pts[0][k] * 0.45 + pts[2][k] * 0.55 for k in range(3)]
            quad(p, [pts[0], m, n], "pane")
    tmp.free()
    p.ring((0, 0.0, 0), 28.2, 1.4, 1.8, "concrete", segs=48, axis="y")


BUILDERS = {k: globals()[k] for k in BUDGET}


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
        print("KIT %s: %d triangles%s" % (pid, tris, mark))
        if mark:
            over.append(pid)
    if over:
        sys.exit("over budget: " + ", ".join(over))


if __name__ == "__main__":
    if "--" in sys.argv:
        main(sys.argv[sys.argv.index("--") + 1:])
    else:
        main([] if "blender" in os.path.basename(sys.argv[0]).lower() else sys.argv[1:])
