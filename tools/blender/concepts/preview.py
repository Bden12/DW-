"""Traces the production builders (monsters*.py) without Blender.

Usage: OUT=<dir> python tools/blender/concepts/preview.py <id ...> [small|big]
(3/4 front, side, 3/4 back, game camera). Shapes only: judge colour in the game (screenshot_field kinds).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tracer  # noqa: E402  (stubs bpy before kit loads)
from tracer import VIEWS, render, sheet  # noqa: E402
from designs import P  # noqa: E402
import numpy as np  # noqa: E402
from kit import Sculpt  # noqa: E402


class Dry(tracer.C):
    detail = 1.0

    def paint_hide(self, tones):
        pass

    def _cones(self, joint, what, ops, segs=7):
        q = Sculpt("accent")
        for o in ops:
            q.add(o[1], o[2], k=0.002)
        self.parts.append((self.o(joint), q))

    def crystals(self, joint, what, shapes, segs=6):
        q = Sculpt("glow")
        for a in shapes:
            q.add(a, k=0.002)
        self.parts.append((self.o(joint), q))


def one(job):
    import monsters, monsters_deep, monsters_knell, monsters_gloam, monsters_guard, monsters_lab, monsters_sky, monsters_wild
    cid, view, size = job
    c = Dry(cid)
    next(getattr(m, cid) for m in (monsters, monsters_knell, monsters_deep, monsters_wild, monsters_guard, monsters_gloam, monsters_lab, monsters_sky) if hasattr(m, cid))(c)
    pal = P(("6a6a66", "a8a69c"), ("a89880", "d8ccb4"), ("2c2a2c", "55504c"), ("6a6050", "9c9078"), ("40e8e0", "90fff0"), "shell", "shell", "cloth")
    lo = np.min([o + np.array(q.bounds()[0]) for o, q in c.parts], axis=0)
    hi = np.max([o + np.array(q.bounds()[1]) for o, q in c.parts], axis=0)
    span = float(max(hi[1] - lo[1], (hi[0] - lo[0]) * 1.05, (hi[2] - lo[2]) * 0.95))
    return render(c, pal, view, size, tuple((lo + hi) / 2), span)


if __name__ == "__main__":
    from multiprocessing import Pool
    ids = [a for a in sys.argv[1:] if a not in ("big", "small")]
    size = (560, 560) if "big" in sys.argv else (150, 150) if "small" in sys.argv else (320, 320)
    with Pool(8) as p:
        r = p.map(one, [(i, v, size) for i in ids for v in VIEWS], chunksize=1)
    for n, i in enumerate(ids):
        sheet(i, r[n * 4:n * 4 + 4], size)
