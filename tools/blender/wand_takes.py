"""Three looks for the wand, for the owner to pick from (step 533, docs/PLAN-new-forms.md row SP6).
$BPY tools/blender/wand_takes.py <out_dir>   writes wand_a.glb .. wand_c.glb, in the slots of build_weapons.py.
One hand at the origin, the tip about 0.8 ahead; the head lies in the xz plane, so the steep game camera sees its outline."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_weapons as bw                                                    # noqa: E402
from build_weapons import grip_wrap                                           # noqa: E402


def _grip(w, r=0.026):
    """A wrapped handle for one hand, a faceted pommel behind it and a collar before it."""
    w.lathe([(0.0, r), (0.26, r)], "grip", segs=10, at=(0, 0, 0.13), d=(0, 0, -1))
    grip_wrap(w, 0.11, -0.09, r + 0.005, "cloth")
    w.lathe([(0, r), (0.025, r + 0.018), (0.06, r + 0.01), (0.1, 0.0)], "dark", segs=6, at=(0, 0, 0.12), d=(0, 0, 1), smooth=False)
    w.lathe([(0, r + 0.004), (0.02, r + 0.024), (0.05, r + 0.014), (0.07, r - 0.002)], "dark", segs=8, at=(0, 0, -0.1), d=(0, 0, -1),
            smooth=False)


def wand_a(w):
    """Star: a slim silver rod with a crescent laid across its end and a four-pointed star of light held in the horns."""
    _grip(w)
    w.lathe([(0, 0.022), (0.3, 0.017), (0.34, 0.03), (0.37, 0.018), (0.44, 0.016)], "metal", segs=8, at=(0, 0, -0.14), d=(0, 0, -1), smooth=False)
    zc = -0.72
    for s in (-1, 1):
        out, inn = [], []
        for i in range(10):
            a, k = math.radians(-90 + i * 13), i / 9
            hw = 0.036 * (1 - k) ** 0.75 + 0.003
            out.append((s * math.cos(a) * (0.165 + hw), zc - math.sin(a) * (0.165 + hw)))
            inn.append((s * math.cos(a) * (0.165 - hw * 0.8), zc - math.sin(a) * (0.165 - hw * 0.8)))
        w.plate(out + inn[::-1], 0.022, "xz", slot="metal", edge="edge", k=0.01)
    pts = []
    for i in range(8):                                              # the star, its front point the longest
        a = math.radians(i * 45)
        rr = (0.16 if i == 0 else 0.105) if i % 2 == 0 else 0.034
        pts.append((math.sin(a) * rr, zc - math.cos(a) * rr))
    w.plate(pts, 0.05, "xz", slot="glow", edge="glow", k=0.022)


def wand_b(w):
    """Sprig: a living twig, twisted, that buds into three leaves of light, with small leaves down the stem."""
    path, radii = [], []
    for i in range(13):
        z = 0.16 - i * 0.06
        amp = 0.004 if z > -0.12 else 0.018
        path.append((math.cos(i * 1.1) * amp, math.sin(i * 1.1) * amp, z))
        radii.append(0.03 - 0.009 * i / 12 + (0.005 if i % 4 == 2 else 0))
    w.tube(path, radii, "grip", segs=8)
    w.ball((0, 0, 0.17), 0.04, "grip", segs=7, smooth=False)
    grip_wrap(w, 0.11, -0.09, 0.039, "cloth")

    def leaf(root, ang, ln, wd, slot, t):
        a = math.radians(ang)
        ux, uz = math.sin(a), -math.cos(a)
        prof = [(0, 0.08), (0.2, 0.7), (0.42, 1.0), (0.7, 0.68), (1.0, 0.0), (0.7, -0.68), (0.42, -1.0), (0.2, -0.7), (0, -0.08)]
        w.plate([(root[0] + ux * p * ln - uz * q * wd, root[1] + uz * p * ln + ux * q * wd) for p, q in prof], t, "xz", slot=slot,
                edge="glow" if slot == "glow" else "edge", k=0.012 if slot == "glow" else 0.004)
    base = (0.0, -0.56)
    leaf(base, 0, 0.3, 0.075, "glow", 0.04)
    for s in (-1, 1):
        leaf((s * 0.012, -0.55), s * 52, 0.24, 0.058, "glow", 0.034)
        w.tube([(0, 0, -0.5), (s * 0.05, 0.0, -0.53), (s * 0.12, 0, -0.52), (s * 0.17, 0, -0.46)], [0.02, 0.017, 0.012, 0.002], "grip", segs=6)
    leaf((0.02, -0.3), 62, 0.13, 0.036, "cloth", 0.012)
    leaf((-0.02, -0.4), -62, 0.12, 0.034, "cloth", 0.012)
    leaf((-0.02, -0.2), -58, 0.1, 0.03, "cloth", 0.012)


def wand_c(w):
    """Quill: one great silver feather with a spine of light, its barbs split and swept back to a sharp tip."""
    _grip(w)
    w.lathe([(0, 0.024), (0.1, 0.015), (0.72, 0.004)], "glow", segs=6, at=(0, 0, -0.15), d=(0, 0, -1), smooth=False)
    for s, wide in ((-1, 0.16), (1, 0.115)):                       # one vane wider than the other, as on a flight feather
        n = 7
        for i in range(n):                                          # each barb sweeps forward to its own point
            z0 = -0.22 - i * 0.08
            hw = wide * (0.6, 0.88, 1.0, 1.0, 0.86, 0.62, 0.3)[i]
            w.plate([(s * 0.006, z0), (s * hw * 0.55, z0 - 0.035), (s * hw, z0 - 0.13), (s * hw * 0.45, z0 - 0.105), (s * 0.006, z0 - 0.088)],
                    0.022 - 0.0015 * i, "xz", slot="metal", edge="edge", k=0.006)
    for s in (-1, 1):                                               # down at the root
        w.spike((s * 0.02, 0, -0.19), (s * 0.09, 0, -0.12), 0.014, "edge", 5, 0.002)


if __name__ == "__main__":
    bw.OUT = sys.argv[1]
    bw.SRC = os.path.join(sys.argv[1], "src")
    for f in (wand_a, wand_b, wand_c):
        bw.BUILDERS[f.__name__] = f
        print(f.__name__, bw.build(f.__name__), "triangles")
