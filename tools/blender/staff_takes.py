"""Three looks for the staff, for the owner to pick from (step 528, docs/PLAN-new-forms.md row SP5).
$BPY tools/blender/staff_takes.py <out_dir>   writes staff_a.glb .. staff_c.glb, in the slots of build_weapons.py.
The head lies in the xz plane, so the steep game camera sees its outline."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_weapons as bw                                                    # noqa: E402
from build_weapons import bp, bpy, grip_wrap, ring_pts                        # noqa: E402


def _haft(w, top, slot="grip", r=0.024):
    """The haft from the butt (0.62 behind the hand) up to `top`, wrapped where both hands go."""
    w.lathe([(0.0, r * 0.95), (0.62 - top, r)], slot, segs=10, at=(0, 0, 0.62), d=(0, 0, -1))
    grip_wrap(w, 0.12, -0.12, r + 0.005, "cloth")
    grip_wrap(w, -0.38, -0.6, r + 0.005, "cloth")
    w.lathe([(0, r), (0.03, r + 0.018), (0.09, r + 0.012), (0.13, 0.0)], "dark", segs=8, at=(0, 0, 0.6), d=(0, 0, 1),
            smooth=False)


def staff_a(w):
    """Lantern: a shepherd's crook of dark metal with a caged aether light hanging in the hook."""
    _haft(w, -0.95)
    w.lathe([(0, 0.03), (0.02, 0.044), (0.08, 0.036), (0.1, 0.03)], "dark", segs=10, at=(0, 0, -0.86), d=(0, 0, -1))
    path, radii = [(0, 0, -0.93)], [0.03]
    cx, cz, r = 0.2, -1.3, 0.24
    for i in range(15):                                             # up the left side, over the top, down the right
        a = math.radians(200 - i * 16.5)
        k = i / 14
        rr = r * (1.0 - 0.18 * k)
        path.append((cx + math.cos(a) * rr, 0, cz - math.sin(a) * rr))
        radii.append(0.034 - 0.02 * k)
    w.tube(path, radii, "metal", segs=8)
    w.ball(path[-1], 0.024, "edge", segs=8)
    for i, s in ((4, 1.0), (7, 1.0), (10, 0.8)):                    # thorns on the outside of the bend
        p, c = path[i], (cx, 0, cz)
        d = math.hypot(p[0] - c[0], p[2] - c[2])
        u = ((p[0] - c[0]) / d, 0, (p[2] - c[2]) / d)
        w.spike(p, (p[0] + u[0] * 0.09 * s, 0, p[2] + u[2] * 0.09 * s), 0.018, "metal", 5, 0.002)
    lx, lz = 0.2, -1.27                                             # the lantern
    w.tube([(lx, 0, cz - 0.19), (lx, 0, lz - 0.11)], 0.007, "dark", segs=5)
    w.lathe([(0, 0.0), (0.03, 0.05), (0.05, 0.085), (0.06, 0.085)], "dark", segs=6, at=(lx, 0, lz - 0.12), d=(0, 0, 1),
            smooth=False)
    w.lathe([(0, 0.085), (0.02, 0.085), (0.05, 0.03), (0.07, 0.0)], "dark", segs=6, at=(lx, 0, lz + 0.09), d=(0, 0, 1),
            smooth=False)
    for x, y, z in ring_pts((lx, 0, lz), 0.078, 6):
        w.tube([(x, y, lz - 0.065), (x, y, lz + 0.095)], 0.008, "edge", segs=4)
    w.lathe([(-0.075, 0.0), (-0.03, 0.05), (0.03, 0.05), (0.075, 0.0)], "glow", segs=6, at=(lx, 0, lz + 0.013), d=(0, 0, 1),
            smooth=False)
    w.plate([(-0.02, -0.86), (-0.16, -0.76), (-0.2, -0.6), (-0.13, -0.66), (-0.1, -0.54), (-0.02, -0.76)], 0.005, "xz",
            slot="cloth", edge="cloth", k=0.0)


def staff_b(w):
    """Halo: a broken ring, wide as a shield boss, with a long crystal floating in the gap and two shards beside it."""
    _haft(w, -0.98)
    zc = -1.3
    w.lathe([(0, 0.028), (0.03, 0.055), (0.07, 0.04), (0.14, 0.03)], "dark", segs=8, at=(0, 0, -0.88), d=(0, 0, -1),
            smooth=False)
    for s in (-1, 1):                                               # two horns of the ring, thick below, sharp above
        out, inn = [], []
        for i in range(12):
            a = math.radians(-90 + i * 13.6)
            k = i / 11
            hw = 0.05 * (1 - k) ** 0.7 + 0.004
            out.append((s * math.cos(a) * (0.27 + hw), zc - math.sin(a) * (0.27 + hw)))
            inn.append((s * math.cos(a) * (0.27 - hw), zc - math.sin(a) * (0.27 - hw)))
        w.plate(out + inn[::-1], 0.022, "xz", slot="metal", edge="edge", k=0.012)
        w.plate([(s * 0.3, zc + 0.06), (s * 0.43, zc + 0.02), (s * 0.31, zc - 0.05)], 0.014, "xz", slot="metal", edge="edge", k=0.01)
        w.gem((s * 0.13, 0, zc + 0.03), 0.022, 0.05, "glow", 5, (0, 0, 1))
    w.gem((0, 0, zc - 0.02), 0.06, 0.17, "glow", 6, (0, 0, 1))
    w.lathe([(0, 0.05), (0.02, 0.05)], "edge", segs=8, at=(0, 0, zc + 0.24), d=(0, 0, 1), smooth=False)


def staff_c(w):
    """Rootwood: a living branch, twisted, whose fingers have grown round a rough crystal; cloth strips and bone charms."""
    pts, radii = [], []
    for i in range(16):
        z = 0.62 - i * 0.107
        a = i * 0.9
        amp = 0.004 if -0.65 < z < 0.2 else 0.02
        pts.append((math.cos(a) * amp, math.sin(a) * amp, z))
        radii.append(0.017 + 0.016 * i / 15 + (0.005 if i % 4 == 1 else 0))
    w.tube(pts, radii, "grip", segs=8)
    grip_wrap(w, 0.12, -0.12, 0.031, "cloth")
    grip_wrap(w, -0.38, -0.6, 0.033, "cloth")
    base = (0, 0, -0.96)
    for k, (ang, reach, curl) in enumerate(((0, 1.0, 0.03), (180, 0.92, 0.05), (90, 0.8, 0.0), (270, 0.72, 0.0), (35, 0.62, 0.09))):
        a = math.radians(ang)
        c, s = math.cos(a), math.sin(a)
        prof = [(0.0, 0.0), (0.1, 0.05), (0.19, 0.14), (0.2, 0.27), (0.13 - curl, 0.42), (0.03 - curl, 0.5)]
        path = [(c * p * (1.0 if k < 2 else 0.6), s * p * (1.0 if k < 2 else 0.6), base[2] - q * reach) for p, q in prof]
        w.tube(path, [0.034, 0.03, 0.026, 0.02, 0.012, 0.003], "grip", segs=6)
    for a, b in (((0.19, 0, -1.12), (0.31, 0.02, -1.2)), ((-0.18, 0, -1.1), (-0.29, 0, -1.09)), ((0.02, 0, -0.8), (-0.1, 0.02, -0.9))):
        w.spike(a, b, 0.015, "grip", 5, 0.002)                      # twigs
    w.gem((0, 0, -1.2), 0.085, 0.17, "glow", 7, (0.12, 0.1, 1))
    w.gem((0.06, 0.02, -1.12), 0.035, 0.09, "glow", 5, (0.6, 0.1, 1))
    w.gem((-0.06, -0.01, -1.1), 0.03, 0.07, "glow", 5, (-0.7, 0.1, 1))
    grip_wrap(w, -0.86, -0.95, 0.037, "cloth")
    w.plate([(0.03, -0.9), (0.14, -0.78), (0.16, -0.6), (0.1, -0.66), (0.07, -0.56), (0.02, -0.8)], 0.005, "xz", slot="cloth",
            edge="cloth", k=0.0)
    for x, y, z in ((-0.05, 0, -0.82), (-0.08, 0.01, -0.76), (-0.1, 0, -0.69)):
        w.lathe([(-0.025, 0.004), (0, 0.016), (0.03, 0.002)], "bone", segs=6, at=(x, y, z), d=(-0.3, 0, 1))
    w.lathe([(0, 0.02), (0.05, 0.026), (0.12, 0.0)], "dark", segs=6, at=(0, 0, 0.58), d=(0, 0, 1), smooth=False)


if __name__ == "__main__":
    bw.OUT = sys.argv[1]
    bw.SRC = os.path.join(sys.argv[1], "src")
    for f in (staff_a, staff_b, staff_c):
        bw.BUILDERS[f.__name__] = f
        print(f.__name__, bw.build(f.__name__), "triangles")
