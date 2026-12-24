"""Three original takes on Cindrel, the starter fox (step 483), for the owner to choose from.

    blender --background --factory-startup --python tools/blender/cindrel_takes.py -- <out_dir> <spark|rogue|puff> [texture size]

Sculpted from nothing with hero_kit.py, from the written design only: white coat, black mask, big ears with
black backs and ember insides, ember core on the chest, black gauntlets and boots with ragged fur edges,
bushy tail ending in a flame. Each take changes the face, the proportions and the attitude.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hero_kit import Ear, Eye, Hero, Part, col, flat, lock, mix, ramp, smooth, spline, streaks, tube, unit, vnoise  # noqa: E402
from kit import Sculpt, ball, blob, limb, rbox  # noqa: E402

WHITE, CREAM, LILAC = col("d9d1c7"), col("ece0cc"), col("b5aec0")
BLACK, SOOT = col("242028"), col("453c49")
EMBER, HOT, DEEP = col("ff7d1c"), col("ffd05a"), col("c8380c")
MOUTH, TONGUE = col("5a1420"), col("f0707a")


# --- paint helpers -------------------------------------------------------------------------------

def coat(p, n):
    """White fur: warm on top, cooler underneath."""
    return mix(np.tile(LILAC, (len(p), 1)), WHITE, smooth(-0.9, 0.25, n[:, 1]))


def soot(p, n):
    return mix(np.tile(BLACK, (len(p), 1)), SOOT, smooth(0.0, 1.0, n[:, 1]))


def beyond(a, d):
    """Everything past point a in direction d."""
    a, d = np.array(a, float), unit(np.array(d, float))
    return lambda p: -((p - a) @ d)


def stroke(sc, a, b, ra, rb, middle=None):
    """A tapering brush stroke laid on the sculpt's surface from a to b: each point is dropped onto it, towards
    `middle` (a point inside) or, without one, straight in from behind (+z)."""
    rows = []
    for k in range(9):
        u = k / 8
        q = np.array(a, float) * (1 - u) + np.array(b, float) * u
        d = unit(q - np.array(middle, float)) if middle is not None else np.array([0, 0, 1.0])
        o = np.array(middle, float) if middle is not None else q * (1, 1, 0)
        t = np.linspace(0.45, 0.0, 180)
        line = o + d * t[:, None]
        i = int(np.argmax(sc.field(line) < 0))
        rows.append((*line[i], max((ra + (rb - ra) * u) * min(1.0, 0.35 + u * 4), 0.002)))
    return tube(rows, 14)


def onto(sc, p):
    """The point of the sculpt's surface straight out from its middle through p."""
    d = unit(np.array(p, float))
    t = np.linspace(0.5, 0.0, 400)
    return d * t[int(np.argmax(sc.field(d * t[:, None]) < 0))]


def union(shapes, k=0.02):
    def fn(p):
        d = shapes[0](p)
        for s in shapes[1:]:
            e = s(p)
            h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
            d = e + (d - e) * h - k * h * (1 - h)
        return d
    return fn


def along(path):
    """For points: how far along a spline path (0-1) they lie, and its direction there."""
    q = np.asarray(path)[:, :3]
    tan = unit(np.gradient(q, axis=0))

    def fn(p):
        d = ((p[:, None] - q[None]) ** 2).sum(2)
        w = np.exp(-(d - d.min(1)[:, None]) / 0.0012)
        w /= w.sum(1)[:, None]
        return w @ np.linspace(0, 1, len(q)), unit(w @ tan)
    return fn


def iris(eye, r, gaze=(0.0, 0.0), pupil=0.5, lidline=1.0, glint=(0.30, 0.38)):
    """The painted eye: white, a ringed ember iris lit from below, pupil, two highlights."""
    def fn(p, n):
        x, y, _ = eye.local(p)
        c = mix(np.tile(col("fffaf2"), (len(p), 1)), col("b9a9b8"), smooth(0.35, 1.0, y / eye.r[1] + 0.15) * 0.85)
        u, v = (x - gaze[0]) / r, (y - gaze[1]) / (r * 1.12)
        q = np.hypot(u, v)
        body = ramp(np.clip(0.5 - 0.5 * v, 0, 1), [(0.0, col("8a2106")), (0.4, col("f0620c")), (0.75, col("ffa62a")), (1.0, col("ffe07a"))])
        ray = 0.5 + 0.5 * np.sin(np.arctan2(v, u) * 23)
        body = body * (0.93 + 0.1 * ray * smooth(0.35, 0.9, q))[:, None]
        body = mix(body, col("4a1205"), smooth(0.80, 0.97, q))
        c = mix(c, body, smooth(1.03, 0.98, q))
        qp = np.hypot(u, v * 0.92) / pupil
        c = mix(c, col("170b10"), smooth(1.08, 0.94, qp))
        g1 = np.hypot((u + glint[0]) / 0.27, (v - glint[1]) / 0.31)
        g2 = np.hypot((u - 0.34) / 0.13, (v + 0.42) / 0.14)
        c = mix(c, np.ones(3), smooth(1.1, 0.9, g1))
        return mix(c, col("fff3d8"), smooth(1.15, 0.8, g2) * 0.9)
    return fn


def brushed_iris(eye, r, gaze, pupil, lid, side):
    """The final fox's eye, painted like its coat (the owner: the first ones looked like a picture stuck on): brushed fibres in muted
    amber, soft edges, the brow's shade across the top, an off-white that darkens into the fur, and one small soft highlight."""
    def fn(p, n):
        x, y, _ = eye.local(p)
        X, Y = x / eye.r[0], y / eye.r[1]
        grain = vnoise(p / 0.006 + 9.0, 21) - 0.5
        broad = vnoise(p / 0.02 + 5.0, 22) - 0.5
        c = np.tile(col("ddd0c2"), (len(p), 1)) * (1 + 0.10 * broad + 0.05 * grain)[:, None]
        u, v = (x - gaze[0]) / r, (y - gaze[1]) / (r * 1.12)
        a = np.arctan2(v, u)
        q = np.hypot(u, v) + 0.035 * broad
        ring = np.stack([np.cos(a), np.sin(a)], axis=1)
        fibre = 0.6 * vnoise(np.column_stack([ring * 7.0, q * 1.3]) + 30.0, 23) + 0.4 * vnoise(np.column_stack([ring * 17.0, q * 2.2]) + 30.0, 24) - 0.5
        body = ramp(np.clip(q + 0.16 * fibre, 0, 1), [(0.0, col("e3a848")), (0.52, col("eaae4c")), (0.72, col("db8226")), (0.88, col("a84a15")), (1.0, col("4d2012"))])
        body = body * (1 + 0.55 * fibre + 0.10 * grain)[:, None] * (0.98 - 0.20 * v)[:, None]
        c = mix(c, col("3a2220"), smooth(1.14, 0.99, q) * 0.6)
        c = mix(c, body, smooth(1.05, 0.90, q))
        c = mix(c, col("1d1115"), smooth(1.14, 0.90, np.hypot(u, v * 0.90) / pupil + 0.05 * fibre))
        hood = lid["top"] - side * lid.get("tilt", 0) * X + lid.get("curve", -0.18) * X ** 2 - Y      # how far below the upper lid
        c = c * (1 - 0.50 * smooth(0.42, 0.0, hood) - 0.10 * smooth(1.1, 0.4, hood))[:, None]
        if "low" in lid:
            sill = Y - (lid["low"] - side * lid.get("lowtilt", 0) * X + lid.get("lowcurve", 0.12) * X ** 2)       # how far above the lower lid
            c = c * (1 - 0.30 * smooth(0.22, 0.0, sill))[:, None]
        c = mix(c, col("2c2026"), smooth(0.89, 1.0, np.hypot(X, Y) + 0.04 * broad) * 0.85)            # into the fur round it
        g = np.hypot((u + 0.27) / 0.23, (v - 0.29) / 0.26) + 0.25 * broad + 0.10 * grain
        c = mix(c, col("f1ebe4"), smooth(1.25, 0.55, g) * 0.92)
        g2 = np.hypot((u - 0.34) / 0.30, (v + 0.46) / 0.17) + 0.3 * broad
        return np.clip(mix(c, col("f3c274"), smooth(1.3, 0.3, g2) * 0.38), 0, 1)
    return fn


# --- head ------------------------------------------------------------------------------------------

def head(h, P):
    at, rot = P["at"], P["rot"]
    sc = Sculpt()
    for s, k in P["skull"]:
        sc.add(s, k=k)
        if abs(s.lo[0] + s.hi[0]) > 1e-6:
            sc.add(s.mirror(), k=k)
    for a, b, r, bend in P["tufts"]:
        q = lock(a, b, r, bend, n=P.get("fine", 8))
        sc.add(q, k=0.03)
        sc.add(q.mirror(), k=0.03)
    for a, b, r, bend in P["crown"]:
        sc.add(lock(a, b, r, bend, n=P.get("fine", 8)), k=0.022)
    for s, k in P.get("form", []):          # brow ridges, cheekbones: on both sides
        sc.add(s, k=k)
        sc.add(s.mirror(), k=k)
    eyes = []
    for s in (1.0, -1.0):
        e = P["eye"]
        eyes.append(Eye((e["pos"][0] * s, e["pos"][1], e["pos"][2]), e["r"], (e["look"][0] * s, e["look"][1], e["look"][2]), e.get("roll", 0) * s))
    ears = []
    for s in (1.0, -1.0):
        q = P["ear"] if s > 0 else P.get("ear2", P["ear"])
        ears.append(Ear((q["base"][0] * s, *q["base"][1:]), (q["tip"][0] * s, *q["tip"][1:]), (q["face"][0] * s, *q["face"][1:]),
                        q["w"], q.get("t", 0.022), q.get("cup", 0.05), q.get("bend", 0.0)))
    fluffs = []
    for ear in ears:
        sc.add(ear.shape(), k=0.035)
        for dx, ln, up in P.get("fluffs", ((-0.3, 0.42, 0.03), (0.0, 0.52, 0.04), (0.28, 0.38, 0.03))):   # white fluff at the root of each ear
            a = ear.a + ear.x * dx * ear.w + ear.z * 0.018 - ear.y * 0.01
            fluffs.append(lock(a, a + ear.y * ear.L * ln + ear.z * up - ear.x * dx * ear.w * P.get("fan", 0.5), 0.024 * P.get("fluff", 1.0), ear.z * 0.012))
            sc.add(fluffs[-1], k=P.get("fluffk", 0.008))
    for i, e in enumerate(eyes):
        s = 1.0 - 2 * i
        sc.carve(e.ball(0.003), k=0.008)
        u = P["lid"] if s > 0 else P.get("lid2", P["lid"])
        sc.add(e.lid(u["top"], -s * u.get("tilt", 0), P.get("lidthick", 0.0085), curve=u.get("curve", -0.18)), k=0.006)
        if "low" in u:
            sc.add(e.lid(u["low"], -s * u.get("lowtilt", 0), 0.007, lower=True, curve=u.get("lowcurve", 0.12)), k=0.006)
    # mouth: a cut for the open part, a drawn line for the smile
    M = P["mouth"]
    line = spline(M["line"], M.get("n", 26))

    def on_face(pt):    # out to the surface, straight at the viewer
        z = np.linspace(-0.45, 0.0, 180)
        q = np.stack([np.full(180, pt[0]), np.full(180, pt[1]), z], axis=1)
        d = sc.field(q)
        i = int(np.argmax(d < 0))
        return q[i]
    if len(line[0]) == 3:         # given in space: settle each point on the skin, so the smile wraps round the muzzle into the cheek
        drawn = np.array(line)
        for _ in range(12):
            d = sc.field(drawn)
            g = np.stack([sc.field(drawn + o) - sc.field(drawn - o) for o in np.eye(3) * 0.002], axis=1)
            drawn = drawn - d[:, None] * unit(g) * 0.8
            if _ < 9:            # and iron out the bumps it settled into
                drawn[1:-1] = drawn[1:-1] * 0.4 + (drawn[:-2] + drawn[2:]) * 0.3
    else:
        drawn = np.array([on_face(q) for q in line])
    lw = np.full(len(drawn), 0.0052) if "width" not in M else M["width"] * np.sin(np.linspace(0.12, math.pi - 0.12, len(drawn))) ** 0.6 + 0.0008
    lip = tube(np.column_stack([drawn, lw]), 40)
    if "open" in M:
        for s, k in M["open"]:
            sc.carve(s, k=k)
        for s, k in M.get("inside", []):
            sc.add(s, k=k)
    sc.carve(tube(np.column_stack([drawn + (0, 0, -0.003), lw * 1.06]), 40), k=0.006)
    cleft = None
    if "cleft" in M:        # the groove from the nose down to the lips
        a, b = M["cleft"]
        cleft = tube([(*on_face((0, a + (b - a) * u)), 0.0032) for u in np.linspace(0, 1, 5)], 12)
        sc.carve(cleft, k=0.006)

    nose = np.array(P["nose"][0], float)
    flow = lambda p: unit(p - nose + np.array([0, 0.0, -0.05])) + np.array([0, 0.0, 0.25])   # noqa: E731
    f = Part("head", sc, P.get("cell", 0.0052), P.get("tris", 9500), coat, flow, rot=rot, at=at, texel=P.get("texel", 1.5))
    f.ears, f.eyes, f.fluffs = ears, eyes, fluffs

    # blush, mask, brows
    if "blush" in P:
        c, r = P["blush"]
        for s in (1, -1):
            f.mark(ball((c[0] * s, c[1], c[2]), r), col("ff9a55"), soft=r * 0.8, alpha=P.get("blushed", 0.5))
    masks = []
    for i, e in enumerate(eyes):
        s = 1.0 - 2 * i
        mg = P["mask"]["margin"]
        masks.append(lambda p, e=e, mg=mg: (np.hypot(e.local(p)[0] / (e.r[0] + mg[0]), (e.local(p)[1] - mg[2]) / (e.r[1] + mg[1])) - 1) * (e.r[0] + mg[0])
                     + np.maximum(-0.09 - e.local(p)[2], 0) * 3)
        if "under" in P["mask"]:         # below the eye only a liner this wide, or the fox turns raccoon
            u, whole = P["lid"] if s > 0 else P.get("lid2", P["lid"]), masks.pop()

            def liner(p, e=e, u=u, whole=whole, s=s):
                x, y, _ = e.local(p)
                X = np.clip(x / e.r[0], -1.1, 1.1)
                return np.maximum(whole(p), (u["low"] - s * u.get("lowtilt", 0) * X + u.get("lowcurve", 0.12) * X ** 2) * e.r[1] - P["mask"]["under"] - y)
            masks.append(liner)
        for a, b, ra, rb in P["mask"]["wings"]:
            if P["mask"].get("swept"):       # a stroke that hugs the head, so it never sinks under the fur
                rows = [(*onto(sc, np.array(a) * (1 - u) * (s, 1, 1) + np.array(b) * u * (s, 1, 1)), ra + (rb - ra) * u) for u in np.linspace(0, 1, 6)]
                masks.append(tube(rows, 12))
                continue
            masks.append(limb((a[0] * s, *a[1:]), (b[0] * s, *b[1:]), ra, rb))
    f.mark(union(masks, 0.025), soot, tuft=P["mask"].get("tuft", 0.022), fine="under" in P["mask"])
    for a, b, ra, rb in P.get("brows", []):
        for s in (1, -1):
            f.mark(limb((a[0] * s, *a[1:]), (b[0] * s, *b[1:]), ra, rb), P.get("browcol", CREAM), tuft=0.002)
    for a, b, ra, rb in P.get("nape", []):    # strokes over the back of the head: the game camera sees these most
        f.mark(stroke(sc, a, b, ra, rb, (0, 0.02, 0)), soot, tuft=0.016)
        if a[0]:
            f.mark(stroke(sc, a, b, ra, rb, (0, 0.02, 0)).mirror(), soot, tuft=0.016)
    for c, r in P.get("freckles", []):
        for s in (1, -1):
            f.mark(ball((c[0] * s, c[1], c[2]), r), EMBER, soft=0.002)

    locks = [lock(a, b, r, bend) for a, b, r, bend in P["crown"]]

    def hair(p):
        return np.min([q(p) for q in locks], axis=0)

    # ears: black outside and rim, ember inside, white fluff
    for ear in ears:
        def back(p, ear=ear):
            x, u, z = ear.local(p)
            d = np.maximum(np.maximum(-(u - P.get("earline", 0.12)) * ear.L, (np.abs(x) - 1.12) * ear.w), np.abs(z) - 0.045)
            return np.maximum(d, ear.shape()(p) - 0.025 + 1.5 * np.maximum(0.03 - hair(p), 0)) if P.get("whitefluff") else d

        def inside(p, ear=ear):
            x, u, z = ear.local(p)
            w = np.hypot(np.abs(x) / 0.74, (u - 0.36) / 0.5) - 1
            return np.maximum(np.maximum(w * ear.w * 0.8, 0.001 - z), (0.015 - u) * ear.L)

        def glow(p, n, ear=ear):
            x, u, z = ear.local(p)
            c = ramp(np.clip(u + 0.12 * np.abs(x), 0, 1), [(0.0, col("8e230b")), (0.22, col("e2500f")), (0.5, col("ff8a24")), (0.85, col("ffb648"))])
            return c * (1 - 0.28 * smooth(0.35, 0.8, np.abs(x)))[:, None]

        def fluff(p, ear=ear):
            x, u, z = ear.local(p)
            return np.maximum(np.maximum((u - 0.13 + 0.10 * np.abs(x)) * ear.L, 0.004 - z), np.maximum((np.abs(x) - 0.8) * ear.w, (-0.03 - u) * ear.L))
        f.mark(back, soot, tuft=0.03)
        f.mark(inside, glow, tuft=0.008)
        f.mark(fluff, CREAM, tuft=0.015 if P.get("whitefluff") else 0.05)
    if P.get("whitefluff"):
        # a tuft is what lies nearer its own lock than the ear's cup: that gives a clean edge however they blend
        def tuft(p):
            d = np.min([q(p) for q in fluffs], axis=0)
            return np.maximum((d - np.min([e.shape()(p) for e in ears], axis=0)) * 0.5 + 0.002, d - 0.008)
        f.mark(tuft, CREAM)
    # mouth paint, nose
    if "open" in M:
        for s, k in M["open"]:
            f.mark(lambda p, s=s: s(p) - 0.0015, MOUTH)
        if "tongue" in M:
            f.mark(M["tongue"], TONGUE, soft=0.004)
        for t in M.get("teeth", []):
            f.mark(t, col("fffdf6"))
    f.mark(lip, col("2a1c22"), soft=0.0015)
    if cleft is not None:
        f.mark(cleft, col("4a3a40"), soft=0.002)
    h.add(f)

    for i, e in enumerate(eyes):
        q = P["eye"]
        s = 1.0 - 2 * i
        g = q.get("gaze", (0, 0))
        b = Sculpt()
        b.add(e.ball())
        look = (g[0] - s * q.get("cross", 0.0), g[1])
        lid = P["lid"] if s > 0 else P.get("lid2", P["lid"])
        paint = brushed_iris(e, q["iris"], look, q.get("pupil", 0.5), lid, s) if q.get("brushed") else iris(e, q["iris"], look, q.get("pupil", 0.5))
        h.add(Part("eye", b, 0.0055, P.get("eyetris", 620), paint, mat="eyes", rot=rot, at=at, streak=0, texel=2.4, shade=False))
    c, r = P["nose"]
    b = Sculpt()
    b.add(blob(c, r))
    b.add(blob((c[0], c[1] - r[1] * 0.45, c[2] + 0.004), (r[0] * 0.55, r[1] * 0.75, r[2] * 0.8)), k=0.01)
    if P.get("nostrils"):
        q = blob((c[0] + r[0] * 0.52, c[1] - r[1] * 0.18, c[2] - r[2] * 0.75), (r[0] * 0.20, r[1] * 0.26, r[2] * 0.5), (0, 0, 25))
        b.carve(q, k=0.004)
        b.carve(q.mirror(), k=0.004)

    def shiny(p, n, c=c, r=r):
        k = np.hypot((p[:, 0] - c[0]) / (r[0] * 0.5), (p[:, 1] - c[1] - r[1] * 0.45) / (r[1] * 0.28))
        return mix(np.tile(col("1a1318"), (len(p), 1)), col("8f7f8c"), smooth(1.1, 0.4, k) * (n[:, 2] < 0))
    h.add(Part("nose", b, 0.004, 320, shiny, mat="eyes", rot=rot, at=at, streak=0, shade=False))
    if "fang" in M:
        b = Sculpt()
        for a, t, r in M["fang"]:
            b.add(limb(a, t, r, r * 0.2), k=0.002)
        h.add(Part("fang", b, 0.0025, 200, P.get("ivory", col("fffdf4")), mat="eyes", rot=rot, at=at, streak=0, shade=False))


# --- body -------------------------------------------------------------------------------------------

def frame(d, up):
    d = unit(np.array(d, float))
    s = unit(np.cross(d, np.array(up, float)))
    return d, s, np.cross(s, d)


def arm(h, name, S, E, W, D, palm, r=(0.06, 0.05, 0.046), fist=True, size=1.0, cuff=0.075, cufflen=0.09, tris=2100, shag=1.0):
    """One arm: shoulder, elbow, wrist, which way the hand points (D) and which way its palm looks. shag: the cuff's locks, times this."""
    S, E, W = (np.array(q, float) for q in (S, E, W))
    d, side, up = frame(D, palm)     # up = the palm's own direction
    fore = unit(W - E)
    sc = Sculpt()
    path = tube([(*S, r[0]), (*((S + E) / 2), r[0] * 0.96), (*E, r[1]), (*((E + W) / 2), r[1] * 1.02), (*W, r[2])], 18)
    sc.add(path)
    c0 = W - fore * cufflen            # the gauntlet's flared fur edge
    sc.add(limb(c0, W, cuff, r[2] * 1.12), k=0.02)
    a, s1, s2 = frame(fore, (0.3, 0.2, 1.0))
    edge = []
    for i in range(8):
        g = 2 * math.pi * (i + 0.25 * (i % 2)) / 8
        o = s1 * math.cos(g) + s2 * math.sin(g)
        edge.append(lock(c0 + o * cuff * 0.62 + fore * 0.03 * shag, c0 + o * cuff * (1.22 + 0.1 * (i % 3)) - fore * (0.06 + 0.022 * (i % 2)) * shag, 0.03 * shag, o * 0.012 * shag))
        sc.add(edge[-1], k=0.01)
    z = size
    pal = W + d * 0.045 * z
    sc.add(blob(pal, (0.05 * z,) * 3), k=0.03)
    if fist:
        for i in range(3):
            q = pal + side * (i - 1) * 0.041 * z + d * 0.028 * z
            sc.add(tube([(*(q - up * 0.024 * z), 0.021 * z), (*(q + d * 0.026 * z - up * 0.004), 0.0225 * z), (*(q + d * 0.010 * z + up * 0.034 * z), 0.021 * z), (*(q - d * 0.022 * z + up * 0.036 * z), 0.018 * z)], 9), k=0.003)
        q = pal + side * 0.040 * z * (1 if name.endswith("0") else -1)
        sc.add(tube([(*q, 0.021 * z), (*(q + d * 0.03 * z + up * 0.036 * z), 0.02 * z), (*(pal + d * 0.034 * z + up * 0.052 * z), 0.018 * z)], 8), k=0.01)
    else:
        for i in range(3):
            q = pal + side * (i - 1) * 0.034 * z
            o = side * (i - 1) * 0.022 * z
            sc.add(tube([(*(q + d * 0.012), 0.022 * z), (*(q + d * 0.05 * z + o), 0.022 * z), (*(q + d * 0.084 * z + o * 1.5 + up * 0.012 * z), 0.0165 * z)], 8), k=0.01)
        q = pal + side * 0.036 * z * (1 if name.endswith("0") else -1)
        o = side * (1 if name.endswith("0") else -1)
        sc.add(tube([(*q, 0.021 * z), (*(q + d * 0.02 * z + o * 0.03 * z + up * 0.01), 0.019 * z), (*(q + d * 0.045 * z + o * 0.042 * z + up * 0.018), 0.015 * z)], 8), k=0.01)
    ln = along(path.path)
    f = Part(name, sc, 0.005, tris, coat, lambda p: ln(p)[1])
    f.grip = pal + up * 0.018 * z
    f.mark(beyond(W - fore * (cufflen + 0.004), fore), soot, tuft=0.022)
    f.mark(lambda p: np.min([q(p) for q in edge], axis=0) - 0.0035, soot)
    for i in range(3):   # ember pads
        q = pal + side * (i - 1) * 0.034 * z + d * 0.02 * z + up * 0.046 * z
        if not fist:
            f.mark(ball(q + d * 0.045 * z, 0.0135 * z), EMBER, soft=0.003)
    if not fist:
        f.mark(blob(pal + up * 0.05 * z, (0.027 * z,) * 3), EMBER, soft=0.003)
    h.add(f)


def leg(h, name, H, K, A, toe, r=(0.09, 0.075, 0.062), boot=1.0, cuff_y=0.2):
    """One leg: hip, knee, ankle, and a chunky boot pointing along `toe` (flat on the ground)."""
    H, K, A = (np.array(q, float) for q in (H, K, A))
    sc = Sculpt()
    path = tube([(*H, r[0]), (*K, r[1]), (*A, r[2])], 10)
    sc.add(path)
    t = unit(np.array([toe[0], 0, toe[1]], float))
    s = np.array([-t[2], 0, t[0]])
    b = boot
    y0 = A[1] - 0.075 * b
    foot = A * (1, 0, 1)
    sc.add(blob((*(foot + t * 0.01)[[0]], 0.06 * b, (foot + t * 0.01)[2]), (0.075 * b, 0.07 * b, 0.085 * b)), k=0.04)
    q = foot + t * 0.085 * b
    sc.add(blob((q[0], 0.05 * b, q[2]), (0.088 * b, 0.066 * b, 0.092 * b)), k=0.045)
    for i in (-1, 0, 1):
        q = foot + t * (0.15 - 0.018 * abs(i)) * b + s * i * 0.055 * b
        sc.add(blob((q[0], 0.041 * b, q[2]), (0.038 * b, 0.041 * b, 0.044 * b)), k=0.014)
    edge = []
    for i in range(9):   # ragged boot tops
        g = 2 * math.pi * (i + 0.3 * (i % 2)) / 9
        o = np.array([math.cos(g), 0, math.sin(g)])
        c = np.array([np.interp(cuff_y, [A[1], K[1]], [A[0], K[0]]), cuff_y - 0.03, np.interp(cuff_y, [A[1], K[1]], [A[2], K[2]])])
        rr = r[2] * 1.05
        edge.append(lock(c + o * rr * 0.85, c + o * rr * 1.6 + np.array([0, 0.075 + 0.025 * (i % 2), 0]), 0.031, o * 0.01))
        sc.add(edge[-1], k=0.01)
    sc.carve(rbox((0, -0.1, 0), (2, 0.1, 2), 0.0), k=0.01)
    f = Part(name, sc, 0.0055, 1800, coat, (0, -1, 0.05))
    f.mark(lambda p: p[:, 1] - cuff_y + 0.01, soot, tuft=0.03)
    f.mark(lambda p: np.min([q(p) for q in edge], axis=0) - 0.0035, soot)
    f.mark(lambda p: p[:, 1] - 0.014, col("3a2f38"))
    h.add(f)


def torso(h, blobs, ruff, core, flame, extra=(), back=(), tris=5200):
    sc = Sculpt()
    for s, k in blobs:
        sc.add(s, k=k)
        if abs(s.lo[0] + s.hi[0]) > 1e-6:
            sc.add(s.mirror(), k=k)
    c, r = np.array(core[0], float), core[1]
    for a, b, rr, bend in ruff:
        q = lock(a, b, rr, bend, n=9)
        sc.add(q, k=0.016)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=0.016)
    for a, b, rr, bend in extra:
        q = lock(a, b, rr, bend)
        sc.add(q, k=0.025)
        if abs(a[0]) + abs(b[0]) > 1e-6:
            sc.add(q.mirror(), k=0.025)
    sc.carve(blob(c, (r * 1.12, r * 1.25, r * 1.0)), k=0.012)
    f = Part("torso", sc, 0.0058, tris, coat, lambda p: np.array([0, -1.0, 0]) + unit(p * (1, 0, 1)) * 0.3)
    f.mark(union([blob(q, w, (0, 0, z)) for q, w, z in flame], 0.012), soot, tuft=0.009)
    for a, e, ra, rb in back:     # strokes down the back
        f.mark(stroke(sc, a, e, ra, rb), soot, tuft=0.016)
        if a[0] or e[0]:
            f.mark(stroke(sc, a, e, ra, rb).mirror(), soot, tuft=0.016)
    h.add(f)
    b = Sculpt()
    b.add(blob(c, (r, r * 1.12, r * 0.8)))
    b.add(limb(c + (0, r * 0.6, 0), c + (0, r * 1.75, r * 0.25), r * 0.62, r * 0.06), k=0.03)

    def lit(p, n, c=c, r=r):
        q = np.hypot((p[:, 0] - c[0]) / r, (p[:, 1] - c[1] + r * 0.15) / (r * 1.35))
        return ramp(np.clip(q, 0, 1), [(0, col("fff6c8")), (0.35, col("ffd65c")), (0.7, col("ff8a1e")), (1.0, col("e04a0a"))])
    h.add(Part("core", b, 0.005, 420, lit, mat="glow", streak=0, shade=False))


def tail(h, rows, tufts, flames, band=(0.8, 0.045), strokes=((-100, 0.36), (-30, 0.24), (40, 0.32), (110, 0.2), (180, 0.3)), tris=4300, deep=0.5, flametris=1500, neat=False):
    """A bushy tail along rows, tufts [(u, angle, length, r)], a black end with ragged edges, then the flame."""
    sc = Sculpt()
    path = tube(rows, 26)
    sc.add(path)
    q = path.path
    tan = unit(np.gradient(q[:, :3], axis=0))
    for u, ang, ln, r in tufts or [(0.16 + 0.115 * a, 90 * b + 40 * a, 0.2 + 0.03 * ((a + b) % 2), 0.5) for a in range(6) for b in range(4)]:
        i = u * (len(q) - 1)
        c = np.array([np.interp(i, np.arange(len(q)), q[:, k]) for k in range(4)])
        t = unit(np.array([np.interp(i, np.arange(len(q)), tan[:, k]) for k in range(3)]))
        _, s1, s2 = frame(t, (1.0, 0.1, 0.2))
        o = s1 * math.cos(math.radians(ang)) + s2 * math.sin(math.radians(ang))
        r = r * c[3] if r > 0.2 else r
        i2 = min(i + ln / 0.045, len(q) - 1)
        c2, t2 = (np.array([np.interp(i2, np.arange(len(q)), a[:, k]) for k in range(a.shape[1])]) for a in (q, tan))
        o2 = unit(o - t2 * (o @ t2))
        out = c2[3] * 1.10 + 0.012 if neat else c2[3] * 1.18 + 0.03
        sc.add(lock(c[:3] + o * c[3] * deep, c2[:3] + o2 * out + t2 * 0.02, r, o * 0.012, n=10, belly=0.42), k=0.022 if neat else 0.035)
    ln = along(q)
    h.tail_along = ln
    f = Part("tail", sc, 0.0062, tris, coat, lambda p: ln(p)[1])
    L = np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1).sum()
    f.mark(lambda p: (band[0] - ln(p)[0]) * L, soot, tuft=band[1] * 2.2)
    for ang, reach in strokes if neat else ():      # the same strokes by angle round the tail, so locks standing proud don't break them
        def band_at(p, g=math.radians(ang), reach=reach):
            u = ln(p)[0]
            i = u * (len(q) - 1)
            c, t = (np.stack([np.interp(i, np.arange(len(q)), a[:, k]) for k in range(3)], 1) for a in (q, tan))
            s1 = unit(np.cross(unit(t), np.array([1.0, 0.1, 0.2])))
            s2 = np.cross(s1, unit(t))
            o = p - c
            a = np.arctan2((o * s2).sum(1), (o * s1).sum(1)) - g
            a = np.abs((a + math.pi) % (2 * math.pi) - math.pi)
            k = np.clip((band[0] + 0.03 - u) / (reach + 0.03), 0, 1.2)
            return a * np.linalg.norm(o, axis=1) - 0.046 * (1 - k)
        f.mark(band_at, soot, tuft=0.018)
    for ang, reach in () if neat else strokes:      # black strokes running down the tail into the end
        rows2 = []
        for k in range(6):
            i = (band[0] + 0.03 - (reach + 0.03) * k / 5) * (len(q) - 1)
            c = np.array([np.interp(i, np.arange(len(q)), q[:, a]) for a in range(4)])
            t = unit(np.array([np.interp(i, np.arange(len(q)), tan[:, a]) for a in range(3)]))
            _, s1, s2 = frame(t, (1.0, 0.1, 0.2))
            g = math.radians(ang + 5 * k)
            rows2.append((*(c[:3] + (s1 * math.cos(g) + s2 * math.sin(g)) * c[3] * 1.05), 0.042 * (1 - k / 5) + 0.004))
        f.mark(tube(rows2, 12), soot, tuft=0.02)
    h.add(f)
    b = Sculpt()
    for i, r in enumerate(flames):
        b.add(tube(r, 14), k=0.03)
    base = np.array(flames[0][0][:3], float)
    top = max(np.linalg.norm(np.array(r[-1][:3]) - base) for r in flames)

    def fire(p, n):
        d = np.linalg.norm(p - base, axis=1) / top
        w = streaks(p, np.tile(unit(np.array(flames[0][-1][:3]) - base), (len(p), 1)), 0.03, 0.2, 5) - 0.5
        return ramp(np.clip(d + 0.16 * w, 0, 1), [(0.0, col("ffe58a")), (0.2, col("ffc93f")), (0.42, col("ff9a22")), (0.7, col("fb6410")), (1.0, col("d93406"))])
    h.add(Part("flame", b, 0.006, flametris, fire, mat="glow", streak=0, shade=False))


# --- the takes ---------------------------------------------------------------------------------------

def spark():
    """A - Spark, the plucky kid: round head, open grin, one bent ear tip, fist up, tail flicked high."""
    h = Hero()
    head(h, dict(
        at=(0.0, 1.14, -0.02), rot=(-4, -7, -6),
        skull=[(blob((0, 0.03, 0.0), (0.28, 0.24, 0.245)), 0.05), (blob((0.118, -0.062, -0.075), (0.132, 0.108, 0.132)), 0.07),
               (limb((0, -0.065, -0.2), (0, -0.088, -0.285), 0.082, 0.05), 0.06), (blob((0, -0.145, -0.16), (0.085, 0.045, 0.095)), 0.05)],
        tufts=[((0.17, -0.06, -0.02), (0.405, -0.115, 0.04), 0.07, (0, -0.022, 0)), ((0.14, -0.12, -0.03), (0.30, -0.245, 0.0), 0.06, (0.015, -0.01, 0)),
               ((0.19, 0.0, 0.03), (0.38, -0.005, 0.12), 0.06, (0, -0.015, 0))],
        crown=[((0.0, 0.215, -0.02), (0.125, 0.41, -0.115), 0.05, (-0.035, 0.03, -0.01)), ((-0.03, 0.215, -0.03), (-0.005, 0.40, -0.16), 0.042, (-0.035, 0.02, 0)),
               ((0.04, 0.215, 0.0), (0.17, 0.335, -0.03), 0.04, (-0.02, 0.03, 0))],
        nape=[((0.0, 0.25, 0.06), (0.0, 0.06, 0.25), 0.042, 0.004), ((0.075, 0.22, 0.12), (0.07, 0.08, 0.23), 0.024, 0.003)],
        ear=dict(base=(0.165, 0.19, 0.02), tip=(0.335, 0.555, 0.05), face=(0.25, 0.0, -1), w=0.118, cup=0.055, bend=-0.02),
        eye=dict(pos=(0.119, 0.018, -0.194), r=(0.079, 0.1, 0.05), look=(0.42, 0.05, -1), iris=0.068, gaze=(0.0, -0.002), cross=-0.004, pupil=0.55),
        lid=dict(top=0.86, tilt=0.10), mask=dict(margin=(0.026, 0.030, 0.020), tuft=0.022, wings=[((0.02, 0.035, -0.25), (0.11, 0.03, -0.22), 0.026, 0.05), ((0.16, 0.06, -0.18), (0.255, 0.155, -0.05), 0.05, 0.02)]),
        brows=[((0.082, 0.137, -0.22), (0.112, 0.148, -0.205), 0.0135, 0.0165)], browcol=HOT,
        blush=((0.185, -0.075, -0.185), 0.05),
        nose=((0, -0.053, -0.337), (0.029, 0.021, 0.02)),
        mouth=dict(line=[(-0.108, -0.082), (-0.085, -0.108), (-0.045, -0.108), (0.0, -0.092), (0.045, -0.108), (0.085, -0.108), (0.108, -0.082)],
                   open=[(blob((0, -0.130, -0.275), (0.054, 0.034, 0.06)), 0.012)],
                   inside=[(blob((0, -0.158, -0.25), (0.036, 0.018, 0.04)), 0.008)], tongue=blob((0, -0.158, -0.255), (0.037, 0.021, 0.05)),
                   fang=[((0.034, -0.106, -0.302), (0.032, -0.131, -0.302), 0.009), ((-0.034, -0.106, -0.302), (-0.032, -0.131, -0.302), 0.009)])))
    torso(h, [(blob((0, 0.47, 0.01), (0.165, 0.17, 0.145)), 0.05), (blob((0, 0.66, 0.0), (0.145, 0.15, 0.125)), 0.08), (blob((0, 0.83, 0.0), (0.1, 0.12, 0.095)), 0.06), (blob((0.12, 0.72, 0.0), (0.07, 0.06, 0.065)), 0.05)],
          ruff=[((0.0, 0.85, -0.09), (0.0, 0.70, -0.185), 0.05, (0, 0, -0.02)), ((0.06, 0.85, -0.08), (0.085, 0.72, -0.17), 0.048, (0.01, 0, -0.02)), ((0.105, 0.85, -0.05), (0.165, 0.745, -0.10), 0.046, (0.015, 0, -0.01)),
                ((0.12, 0.85, 0.02), (0.195, 0.765, 0.03), 0.045, (0.01, 0.0, 0)), ((0.06, 0.86, 0.07), (0.1, 0.745, 0.145), 0.05, (0, 0, 0.015)), ((0.0, 0.86, 0.08), (0.0, 0.71, 0.16), 0.05, (0, 0, 0.015))],
          core=((0, 0.60, -0.128), 0.036),
          flame=[((0, 0.585, -0.13), (0.068, 0.07, 0.1), 0), ((0.03, 0.66, -0.13), (0.02, 0.06, 0.1), -14), ((-0.03, 0.66, -0.13), (0.02, 0.06, 0.1), 14), ((0, 0.68, -0.13), (0.02, 0.08, 0.1), 0), ((0.058, 0.63, -0.13), (0.015, 0.045, 0.1), -26), ((-0.058, 0.63, -0.13), (0.015, 0.045, 0.1), 26), ((0, 0.51, -0.13), (0.028, 0.06, 0.1), 0)],
          extra=[((0.14, 0.42, 0.05), (0.205, 0.33, 0.09), 0.045, (0.01, 0, 0))],
          back=[((0, 0.70, 0.13), (0, 0.47, 0.155), 0.03, 0.006), ((0.055, 0.64, 0.12), (0.14, 0.54, 0.09), 0.018, 0.003)])
    arm(h, "arm1", (-0.15, 0.76, 0.0), (-0.30, 0.70, 0.0), (-0.385, 0.865, -0.09), (-0.15, 1, -0.12), (0.55, 0, -1), size=1.2)              # fist up
    arm(h, "arm0", (0.15, 0.76, 0.0), (0.275, 0.62, 0.05), (0.225, 0.49, -0.055), (-0.55, -0.45, -0.25), (-0.6, 0.1, 0.6), size=1.2)      # fist on the hip
    leg(h, "leg0", (0.085, 0.42, 0.0), (0.125, 0.27, -0.025), (0.14, 0.13, 0.01), (0.32, -1), boot=1.12, cuff_y=0.2)
    leg(h, "leg1", (-0.085, 0.42, 0.0), (-0.115, 0.27, -0.01), (-0.125, 0.13, 0.03), (-0.3, -1), boot=1.12, cuff_y=0.2)
    tail(h, [(0, 0.44, 0.1, 0.055), (0.05, 0.36, 0.26, 0.085), (0.17, 0.42, 0.42, 0.13), (0.27, 0.62, 0.47, 0.155), (0.31, 0.84, 0.42, 0.135), (0.33, 1.0, 0.37, 0.07)],
         [],
         [[(0.325, 0.97, 0.375, 0.05), (0.345, 1.08, 0.35, 0.078), (0.31, 1.2, 0.34, 0.055), (0.35, 1.33, 0.31, 0.02), (0.41, 1.39, 0.29, 0.002)],
          [(0.36, 1.02, 0.37, 0.045), (0.425, 1.1, 0.35, 0.036), (0.44, 1.2, 0.33, 0.004)], [(0.29, 1.02, 0.38, 0.045), (0.245, 1.1, 0.37, 0.034), (0.245, 1.19, 0.36, 0.004)], [(0.33, 1.02, 0.42, 0.04), (0.33, 1.12, 0.45, 0.03), (0.34, 1.2, 0.45, 0.004)]], band=(0.8, 0.05))
    return h


def rogue():
    """B - Rogue, the cocky hero: wedge-shaped face, half-shut eyes, a smirk with a fang, swept ears, big gauntlets."""
    h = Hero()
    head(h, dict(
        at=(0.0, 1.20, -0.035), rot=(2, -9, 5),
        skull=[(blob((0, 0.035, 0.01), (0.235, 0.2, 0.225)), 0.05), (blob((0.125, -0.045, -0.05), (0.125, 0.1, 0.13)), 0.07),
               (limb((0, -0.045, -0.12), (0, -0.085, -0.285), 0.105, 0.052), 0.07), (limb((0, -0.12, -0.1), (0, -0.125, -0.23), 0.07, 0.04), 0.04)],
        tufts=[((0.16, -0.03, -0.02), (0.385, -0.035, 0.05), 0.068, (0, -0.025, 0)), ((0.15, -0.09, -0.02), (0.31, -0.155, 0.03), 0.06, (0.01, -0.02, 0)),
               ((0.11, -0.125, -0.03), (0.205, -0.235, -0.01), 0.05, (0.01, -0.005, 0))],
        crown=[((0.0, 0.2, -0.06), (-0.10, 0.315, -0.19), 0.045, (0.01, 0.045, 0.0)), ((0.045, 0.205, -0.03), (-0.01, 0.35, -0.10), 0.04, (0.02, 0.03, 0)),
               ((-0.05, 0.2, -0.01), (-0.17, 0.275, -0.06), 0.036, (0, 0.03, 0))],
        nape=[((0.05, 0.21, 0.09), (0.045, 0.0, 0.225), 0.032, 0.004), ((0.12, 0.13, 0.15), (0.11, -0.03, 0.2), 0.022, 0.003)],
        ear=dict(base=(0.135, 0.165, 0.05), tip=(0.30, 0.52, 0.235), face=(0.45, 0.15, -1), w=0.10, cup=0.06, bend=-0.03),
        eye=dict(pos=(0.104, 0.018, -0.178), r=(0.066, 0.068, 0.045), look=(0.42, 0.02, -1), iris=0.046, gaze=(0.008, 0.0), cross=0.0, pupil=0.46, roll=-10),
        lid=dict(top=0.36, tilt=0.30, curve=-0.12), lid2=dict(top=0.46, tilt=0.26, curve=-0.12),
        mask=dict(margin=(0.024, 0.02, 0.0), tuft=0.026, wings=[((0.0, 0.0, -0.225), (0.1, 0.012, -0.21), 0.028, 0.045), ((0.14, 0.04, -0.17), (0.262, 0.125, 0.0), 0.048, 0.012), ((0.12, -0.03, -0.2), (0.185, -0.085, -0.13), 0.03, 0.006)]),
        nose=((0, -0.062, -0.335), (0.027, 0.020, 0.02)),
        mouth=dict(line=[(-0.05, -0.108), (-0.025, -0.121), (0.0, -0.113), (0.03, -0.125), (0.062, -0.118), (0.088, -0.092), (0.098, -0.072)],
                   fang=[((0.05, -0.116, -0.262), (0.047, -0.143, -0.262), 0.009)])))
    torso(h, [(blob((0, 0.52, 0.01), (0.125, 0.13, 0.11)), 0.05), (blob((0, 0.74, -0.005), (0.155, 0.16, 0.125)), 0.08), (blob((0, 0.9, 0.0), (0.085, 0.13, 0.085)), 0.06), (blob((0.14, 0.82, 0.0), (0.075, 0.065, 0.07)), 0.05)],
          ruff=[((0.0, 0.97, -0.08), (0.0, 0.80, -0.20), 0.05, (0, 0, -0.025)), ((0.06, 0.97, -0.075), (0.09, 0.815, -0.18), 0.05, (0.015, 0, -0.02)), ((0.105, 0.96, -0.04), (0.20, 0.845, -0.10), 0.05, (0.02, 0.01, -0.01)),
                ((0.11, 0.96, 0.02), (0.245, 0.885, 0.045), 0.05, (0.01, 0.01, 0)), ((0.06, 0.97, 0.07), (0.12, 0.83, 0.17), 0.052, (0, 0, 0.02)), ((0.0, 0.97, 0.08), (0.0, 0.79, 0.18), 0.052, (0, 0, 0.02))],
          core=((0, 0.70, -0.128), 0.034),
          flame=[((0, 0.69, -0.13), (0.075, 0.062, 0.1), 0), ((0.045, 0.76, -0.13), (0.02, 0.07, 0.1), -24), ((-0.045, 0.76, -0.13), (0.02, 0.07, 0.1), 24), ((0, 0.79, -0.13), (0.02, 0.09, 0.1), 0), ((0.085, 0.735, -0.12), (0.016, 0.06, 0.1), -42), ((-0.085, 0.735, -0.12), (0.016, 0.06, 0.1), 42), ((0, 0.59, -0.12), (0.03, 0.10, 0.1), 0)],
          extra=[((0.10, 0.5, 0.05), (0.165, 0.40, 0.11), 0.042, (0.01, 0, 0))],
          back=[((0, 0.75, 0.125), (0.12, 0.83, 0.10), 0.022, 0.003), ((0, 0.66, 0.12), (0.13, 0.74, 0.085), 0.02, 0.003), ((0, 0.57, 0.12), (0.11, 0.64, 0.08), 0.017, 0.003)])
    arm(h, "arm0", (0.165, 0.84, 0.0), (0.315, 0.72, 0.075), (0.235, 0.575, -0.045), (-0.55, -0.5, -0.2), (-0.6, 0.1, 0.6), r=(0.054, 0.046, 0.05), size=1.35, cuff=0.09, cufflen=0.13)
    arm(h, "arm1", (-0.165, 0.84, 0.0), (-0.285, 0.70, 0.03), (-0.335, 0.64, -0.135), (-0.12, 0.35, -1), (0.75, 0.5, 0.2), r=(0.054, 0.046, 0.05), size=1.35, cuff=0.09, cufflen=0.13)
    leg(h, "leg0", (0.075, 0.5, 0.0), (0.135, 0.33, -0.04), (0.165, 0.15, 0.0), (0.45, -1), r=(0.08, 0.064, 0.054), boot=1.22, cuff_y=0.25)
    leg(h, "leg1", (-0.075, 0.5, 0.0), (-0.10, 0.33, -0.01), (-0.105, 0.15, 0.04), (-0.12, -1), r=(0.08, 0.064, 0.054), boot=1.22, cuff_y=0.25)
    tail(h, [(0, 0.5, 0.08, 0.045), (0.05, 0.41, 0.23, 0.075), (0.18, 0.37, 0.40, 0.12), (0.36, 0.43, 0.50, 0.145), (0.5, 0.60, 0.50, 0.12), (0.55, 0.74, 0.47, 0.06)],
         [],
         [[(0.545, 0.72, 0.475, 0.045), (0.57, 0.83, 0.46, 0.07), (0.545, 0.97, 0.44, 0.05), (0.6, 1.11, 0.42, 0.02), (0.68, 1.19, 0.40, 0.002)],
          [(0.58, 0.77, 0.47, 0.04), (0.66, 0.85, 0.45, 0.034), (0.71, 0.97, 0.43, 0.004)], [(0.52, 0.78, 0.48, 0.04), (0.46, 0.88, 0.47, 0.03), (0.455, 0.99, 0.46, 0.004)]], band=(0.74, 0.07))
    return h


def puff():
    """C - Puff, the cuddly cub: a big soft head low on a tiny body, wide wondering eyes, huge drooping ears, a mane of fluff."""
    h = Hero()
    head(h, dict(
        at=(0.0, 0.98, -0.05), rot=(-3, -8, 9),
        skull=[(blob((0, 0.03, 0.0), (0.315, 0.262, 0.265)), 0.05), (blob((0.16, -0.095, -0.065), (0.17, 0.13, 0.155)), 0.08),
               (blob((0, -0.10, -0.232), (0.082, 0.056, 0.066)), 0.045), (blob((0, -0.145, -0.17), (0.09, 0.05, 0.085)), 0.05)],
        tufts=[((0.24, -0.09, -0.02), (0.405, -0.155, 0.02), 0.075, (0.01, -0.01, 0)), ((0.18, -0.16, -0.05), (0.28, -0.255, -0.04), 0.065, (0.015, 0.0, 0)),
               ((0.25, -0.02, 0.03), (0.40, -0.045, 0.10), 0.065, (0, 0.0, 0))],
        crown=[((0.0, 0.23, -0.03), (-0.045, 0.43, -0.20), 0.052, (0.035, 0.02, 0.0)), ((0.055, 0.225, -0.02), (0.17, 0.36, -0.10), 0.042, (-0.02, 0.03, 0)),
               ((-0.055, 0.225, -0.01), (-0.185, 0.335, -0.05), 0.04, (0.015, 0.03, 0))],
        nape=[((0.0, 0.25, 0.08), (0.0, 0.15, 0.24), 0.045, 0.012)],
        ear=dict(base=(0.215, 0.165, 0.03), tip=(0.60, 0.30, 0.07), face=(0.05, -0.12, -1), w=0.145, cup=0.06, bend=-0.05), fluff=1.25,
        ear2=dict(base=(0.215, 0.165, 0.03), tip=(0.585, 0.36, 0.07), face=(0.05, -0.12, -1), w=0.145, cup=0.06, bend=-0.05),
        eye=dict(pos=(0.138, -0.012, -0.205), r=(0.078, 0.094, 0.048), look=(0.42, 0.04, -1), iris=0.072, gaze=(0.0, 0.002), cross=-0.004, pupil=0.60),
        lid=dict(top=1.0, tilt=-0.08), mask=dict(margin=(0.024, 0.022, 0.0), tuft=0.018, wings=[((0.15, 0.03, -0.21), (0.225, 0.13, -0.12), 0.06, 0.028), ((0.15, -0.08, -0.21), (0.17, -0.145, -0.185), 0.03, 0.004)]),
        brows=[((0.105, 0.148, -0.232), (0.128, 0.153, -0.222), 0.0165, 0.018)], browcol=EMBER,
        blush=((0.215, -0.105, -0.185), 0.058),
        nose=((0, -0.072, -0.292), (0.027, 0.019, 0.017)),
        mouth=dict(line=[(-0.052, -0.112), (-0.036, -0.126), (-0.015, -0.123), (0.0, -0.108), (0.015, -0.123), (0.036, -0.126), (0.052, -0.112)],
                   open=[(blob((0, -0.133, -0.262), (0.021, 0.016, 0.04)), 0.008)], tongue=blob((0, -0.143, -0.262), (0.015, 0.010, 0.04)))))
    ruff = []
    for ring, (y, y1, r0, r1, rad) in enumerate(((0.76, 0.60, 0.11, 0.205, 0.062), (0.80, 0.69, 0.12, 0.245, 0.06))):
        for i in range(5):
            g = math.radians(-90 + 40 * i + 20 * ring)
            if math.cos(g) < 0.02 and ring == 0 and i:
                continue
            c, s = max(math.cos(g), 0.0) if abs(math.cos(g)) > 0.02 else 0.0, math.sin(g)
            ruff.append(((c * r0, y, s * r0), (c * r1, y1 - 0.02 * (i % 2), s * r1 * 0.95), rad, (c * 0.015, 0, s * 0.02)))
    torso(h, [(blob((0, 0.38, 0.01), (0.175, 0.165, 0.155)), 0.05), (blob((0, 0.56, 0.0), (0.14, 0.13, 0.125)), 0.08), (blob((0, 0.70, 0.0), (0.11, 0.1, 0.1)), 0.06)],
          ruff=ruff, core=((0, 0.485, -0.142), 0.036),
          flame=[((0, 0.475, -0.14), (0.066, 0.066, 0.1), 0), ((0.03, 0.545, -0.14), (0.02, 0.05, 0.1), -14), ((-0.03, 0.545, -0.14), (0.02, 0.05, 0.1), 14), ((0, 0.56, -0.14), (0.02, 0.07, 0.1), 0), ((0, 0.40, -0.14), (0.026, 0.05, 0.1), 0)],
          extra=[((0.15, 0.36, 0.04), (0.215, 0.27, 0.07), 0.048, (0.01, 0, 0))],
          back=[((0, 0.52, 0.13), (0, 0.42, 0.165), 0.035, 0.012)])
    arm(h, "arm0", (0.14, 0.62, -0.02), (0.25, 0.525, 0.0), (0.315, 0.445, -0.075), (0.5, -0.45, -0.5), (-0.5, -0.6, 0.1), r=(0.06, 0.054, 0.05), size=1.15, cuff=0.08, fist=False)
    arm(h, "arm1", (-0.14, 0.62, -0.02), (-0.25, 0.55, -0.03), (-0.335, 0.66, -0.13), (-0.25, 1, -0.2), (0.1, 0.1, -1), r=(0.06, 0.054, 0.05), size=1.15, cuff=0.08, fist=False)
    leg(h, "leg0", (0.09, 0.32, 0.0), (0.12, 0.21, -0.02), (0.125, 0.11, 0.0), (0.12, -1), r=(0.095, 0.08, 0.068), boot=1.18, cuff_y=0.165)
    leg(h, "leg1", (-0.09, 0.32, 0.0), (-0.12, 0.21, -0.02), (-0.125, 0.11, 0.0), (0.18, -1), r=(0.095, 0.08, 0.068), boot=1.18, cuff_y=0.165)
    tail(h, [(0, 0.34, 0.11, 0.065), (0.06, 0.27, 0.27, 0.11), (0.22, 0.32, 0.42, 0.17), (0.38, 0.53, 0.44, 0.195), (0.43, 0.77, 0.36, 0.165), (0.40, 0.95, 0.27, 0.08)],
         [],
         [[(0.41, 0.92, 0.285, 0.055), (0.395, 1.03, 0.24, 0.082), (0.43, 1.14, 0.22, 0.055), (0.40, 1.25, 0.18, 0.02), (0.34, 1.29, 0.16, 0.002)],
          [(0.37, 0.97, 0.26, 0.045), (0.31, 1.05, 0.23, 0.036), (0.305, 1.13, 0.21, 0.004)], [(0.44, 0.97, 0.28, 0.045), (0.495, 1.06, 0.26, 0.036), (0.50, 1.15, 0.24, 0.004)]], band=(0.82, 0.045), tris=4800)
    return h


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    globals()[args[1]]().build(os.path.join(args[0], args[1]), int(args[2]) if len(args) > 2 else 2048)
