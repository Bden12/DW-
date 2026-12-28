"""What the fox's grown forms share (step 505): head, arms, tail, flames and core put on a skeleton.

Used by pyrefang_hero.py and magmaul_hero.py; the shapes come from cindrel_takes.py and flarelock_takes.py. Each form gives
its measures and its JOINTS, which are the ones ModelLibrary._r_<form> makes: change both together.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cindrel_hero import lids  # noqa: E402
from cindrel_takes import EMBER, HOT, arm, frame, mix, soot, tail  # noqa: E402
from flarelock_takes import face, look  # noqa: E402
from hero_kit import arm_weights, Part, col, lock, ramp, smooth, streaks, tube, unit  # noqa: E402
from kit import Sculpt, Shape, blob, limb, tip  # noqa: E402


def only(bone):
    return lambda p: {bone: np.ones(len(p))}


def hit(sc, a, b):
    """The first point of the sculpt on the way from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    q = a + (b - a) * np.linspace(0, 1, 600)[:, None]
    inside = sc.field(q) < 0
    assert inside.any(), f"nothing between {a} and {b}"
    return q[int(np.argmax(inside))]


def drag(sc, points, ra, rb, side=1.0, n=10):
    """A tapering stroke through (x, y) points, laid on the sculpt from behind (side 1) or in front (-1)."""
    path = np.array(points, float)
    rows = []
    for u in np.linspace(0, 1, n):
        x, y = (np.interp(u * (len(path) - 1), np.arange(len(path)), path[:, k]) for k in (0, 1))
        rows.append((*hit(sc, (x, y, 1.2 * side), (x, y, 0)), max((ra + (rb - ra) * u) * min(1.0, 0.35 + u * 4), 0.002)))
    return tube(rows, 14)


def both(f, shape, colour, tuft):
    """The same mark on both sides."""
    f.mark(shape, colour, tuft=tuft)
    f.mark(shape.mirror(), colour, tuft=tuft)


def add_locks(sc, rows, k=0.016):
    """Locks of fur, mirrored unless they lie on the middle line."""
    for a, b, r, bend in rows:
        q = lock(a, b, r, bend, n=9)
        sc.add(q, k=k)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=k)


def head_on(h, at, size, spec):
    """The grown face with its lids, ears on their own bones. Returns the head part; the rest of its parts are weighted too."""
    P = look(at=at, **spec)
    n = len(h.parts)
    f = face(h, at, size, **spec)
    crown = [lock(*c) for c in P["crown"]]

    def weights(p):
        q = f.local(p)
        w = {}
        hair = np.min([c(q) for c in crown], axis=0)
        half = len(f.fluffs) // 2
        for i, ear in enumerate(f.ears):
            d = np.min([ear.shape()(q)] + [k(q) for k in f.fluffs[half * i:half * (i + 1)]], axis=0)
            w[f"Ear{i}"] = smooth(0.04, 0.42, ear.local(q)[1]) * ((d < 0.015) & (d < hair) & (q[:, 0] * (1 - 2 * i) > 0.06))
        w["Head"] = 1 - w["Ear0"] - w["Ear1"]
        return w
    f.group, f.weights = "Head__head", weights
    for k in h.parts[n + 1:]:
        k.group, k.weights = "Head__eyes", only("Head")
    lids(h, f, P)
    return f


def ear_joints(at, size, spec):
    b = np.array(look(**spec)["ear"]["base"]) * size
    return [(f"Ear{i}", "Head", (at[0] + b[0] * s, at[1] + b[1], at[2] + b[2])) for i, s in enumerate((1, -1))]


def core_on(h, c, r):
    """The ember in the chest."""
    c = np.array(c, float)
    b = Sculpt()
    b.add(blob(c, (r, r * 1.12, r * 0.8)))
    b.add(limb(c + (0, r * 0.6, 0), c + (0, r * 1.75, r * 0.25), r * 0.62, r * 0.06), k=0.03)

    def lit(p, n):
        q = np.hypot((p[:, 0] - c[0]) / r, (p[:, 1] - c[1] + r * 0.15) / (r * 1.35))
        return ramp(np.clip(q, 0, 1), [(0, col("fff6c8")), (0.35, col("ffd65c")), (0.7, col("ff8a1e")), (1.0, col("e04a0a"))])
    k = h.add(Part("core", b, max(0.005, r * 0.1), 320, lit, mat="glow", streak=0, shade=False))
    k.group, k.weights = "Hips__core", only("Hips")


def arms_on(h, joints, S, E, W, soft, elbow, **kw):
    """Both arms hanging, palms in. soft: how far down the arm the shoulder bends; elbow: how far either side of it the elbow does. Prints where the fist grips from its joint."""
    at = {b: np.array(q) for b, _, q in joints}
    out = []
    for i, s in enumerate((1.0, -1.0)):
        m = np.array((s, 1, 1))
        n = len(h.parts)
        arm(h, f"arm{i}", S * m, E * m, W * m, (0.02 * s, -1, -0.18), (-1.0 * s, 0.0, 0.0), **kw)
        a, d = h.parts[n], unit((np.array(E) - S) * m)

        def weights(p, i=i, S=S * m, d=d, m=m):
            return arm_weights(p, i, smooth(-0.02, soft, (p - S) @ d), S, E * m, W * m, elbow)
        a.group, a.weights = f"Arm{i}__arm", weights
        print(f"  hand {i} grips {np.round(a.grip - at[f'Arm{i}'], 3)} from its joint")
        out.append(a)
    return out


def boulder(c, radii, seed, faces=15, soft=0.045):
    """A rock with worn, flat faces."""
    rng = np.random.default_rng(seed)
    n = rng.normal(size=(faces, 3))
    n = np.vstack([n / np.linalg.norm(n, axis=1)[:, None], np.eye(3), -np.eye(3)])
    o = np.concatenate([rng.uniform(0.74, 0.96, faces), np.ones(6)])
    c, radii = np.array(c, float), np.array(radii, float)

    def fn(p):
        d = ((p - c) / radii) @ n.T - o
        m = d.max(axis=1)
        return (m + soft * np.log(np.exp((d - m[:, None]) / soft).sum(axis=1))) * radii.min()
    return Shape(fn, c - radii * 1.05, c + radii * 1.05)


def lava(p, n):
    """Lit from inside: for seams between rocks."""
    return ramp(np.clip(0.5 + 6 * (p[:, 1] - p[:, 1].mean()), 0, 1), [(0, col("ff7a16")), (1, col("ffcf52"))])


def seam(h, name, group, bone, rows, tris):
    g = Sculpt()
    g.add(tube(rows, 6))
    k = h.add(Part(name, g, 0.006, tris, lava, mat="glow", streak=0, shade=False))
    k.group, k.weights = group, only(bone)


def claws_on(h, name, group, bone, rows, tris=130):
    """Claws: rows of (root, point, radius), dark at the root."""
    b = Sculpt()
    for a, e, r in rows:
        b.add(tip(a, e, r), k=0.0)
    ends = [(np.array(a, float), np.array(e, float)) for a, e, _ in rows]

    def paint(p, n):
        along = np.array([(p - a) @ (e - a) / ((e - a) @ (e - a)) for a, e in ends])
        away = np.array([np.linalg.norm(p - a - np.outer(np.clip(t, 0, 1), e - a), axis=1) for (a, e), t in zip(ends, along)])
        u = along[away.argmin(axis=0), np.arange(len(p))]
        return ramp(np.clip(u, 0, 1), [(0, col("5a4a48")), (0.45, col("b9a888")), (1, col("efe4cc"))])
    k = h.add(Part(name, b, 0.0032, tris, paint, streak=0))
    k.group, k.weights = group, only(bone)


def foot_claws(h, i, ankle, toe, boot, length=0.055):
    """Three claws out of the toes of a hind_shape foot."""
    t = unit(np.array([toe[0], 0, toe[1]], float))
    s = np.array([-t[2], 0, t[0]])
    foot = np.array(ankle, float) * (1, 0, 1)
    rows = []
    for j in (-1, 0, 1):
        q = foot + t * (0.180 - 0.018 * abs(j)) * boot + s * j * 0.056 * boot + (0, 0.040 * boot, 0)
        rows.append((q, q + t * length * boot - (0, 0.026 * boot, 0), 0.017 * boot))
    claws_on(h, f"toes{i}", "Hips__body", f"Foot{i}", rows)


def fist_claws(h, a, i, size, length=0.045, r=0.012):
    """Three claws over the knuckles of a fist."""
    s = 1 - 2 * i
    d, side, up = frame((0.02 * s, -1, -0.18), (-1.0 * s, 0.0, 0.0))
    pal = a.grip - up * 0.018 * size
    rows = []
    for j in (-1, 0, 1):
        q = pal + side * j * 0.041 * size + d * 0.040 * size - up * 0.030 * size
        rows.append((q, q + unit(d - up * 0.5) * length * size, r * size))
    claws_on(h, f"claws{i}", f"Arm{i}__arm", f"Fore{i}", rows)


def blaze(h, name, bone, rows, tris):
    """Flame tongues on a bone. The game's flame shader makes them lick upwards."""
    b = Sculpt()
    for r in rows:
        b.add(tube(r, 14), k=0.03)
    base = np.array(rows[0][0][:3], float)
    top = max(np.linalg.norm(np.array(r[-1][:3]) - base) for r in rows)
    way = unit(np.array(rows[0][-1][:3]) - base)

    def up(p):
        return np.clip(np.linalg.norm(p - base, axis=1) / top, 0, 1)

    def paint(p, n):
        w = streaks(p, np.tile(way, (len(p), 1)), 0.03, 0.2, 5) - 0.5
        return ramp(np.clip(up(p) + 0.16 * w, 0, 1), [(0.0, col("ffe58a")), (0.2, col("ffc93f")), (0.42, col("ff9a22")), (0.7, col("fb6410")), (1.0, col("d93406"))])
    k = h.add(Part(name, b, 0.006, tris, paint, mat="glow", streak=0, shade=False))
    k.group, k.weights, k.fire = f"{bone}__flame", only(bone), up


def tail_on(h, rows, flames, at, soft=0.11, **kw):
    """The tail, bending over its joints (`at`: how far along it each one sits, 0-1), and the flame on its last."""
    n = len(h.parts)
    tail(h, rows, [], flames, neat=True, deep=0.3, **kw)
    t, fl = h.parts[n], h.parts[n + 1]
    ln, last = h.tail_along, len(at) - 1

    def weights(p):
        u = ln(p)[0]
        step = [smooth(a - soft, a + soft, u) for a in at]
        step[0] = smooth(-0.02, 0.10, u)
        w = {"Hips": 1 - step[0]}
        for j in range(last + 1):
            w[f"Tail{j}"] = step[j] * (1 - step[j + 1] if j < last else 1)
        w[f"Tail{last}"] = w[f"Tail{last}"] + np.maximum(1 - sum(w.values()), 0)
        return w
    t.group, t.weights = "Tail0__tail", weights
    a = np.array(flames[0][0][:3], float)
    top = max(np.linalg.norm(np.array(r[-1][:3]) - a) for r in flames)
    fl.group, fl.weights = f"Tail{last}__flame", only(f"Tail{last}")
    fl.fire = lambda p: np.clip(np.linalg.norm(p - a, axis=1) / top, 0, 1)
    return t


def singed(f, ends, reach, ember=False):
    """Locks of the head whose ends are black, or glow like embers."""
    pts = [np.array((x * s, y, z)) for x, y, z in ends for s in (1, -1)]

    def near(p):
        return np.min([np.linalg.norm(p - q, axis=1) for q in pts], axis=0)
    f.mark(lambda p: near(p) - reach, (lambda p, n: mix(np.tile(EMBER, (len(p), 1)), HOT, smooth(reach, 0.0, near(p)))) if ember else soot, tuft=reach * 0.4)


def write(name, make, joints):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    art = os.path.join(os.path.dirname(os.path.dirname(HERE)), "art", "creatures")
    out = args[0] if args else os.path.join(art, name + ".glb")
    make().build_rigged(name, joints, out, None if args else os.path.join(art, "src", name + ".blend"), int(args[1]) if len(args) > 1 else 2048)
