"""The Lantern Deep's creatures (step 402, GDD 20). Same contract as monsters.py.

The Glimmerwick: a placid, wagon-sized burrowing beetle that lights the way. The game camera sees its back, so
the back is the character: two ridged wing cases hinged at their outer edge like a lantern's shutters, and
between them the lamp organ in a cage of ribs. A flared thorax hood, digging spades, big gentle eyes, and the
lampwright's harness (a strapped yoke, brass rings, moss panniers). Built open: the shutters swing in game.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, limb, rbox, tip, torus
from monsters import BONE, FUR, SHELL, chain, side, splay_bend

HIDE = ((.34, .3, .26), SHELL)
TONES = {"glimmerwick": {"main": ((.3, .34, .32), (7, 7, 7)), "belly": ((.46, .38, .32), (14, 14, 14)), "dark": HIDE,
                         "accent": ((.46, .38, .28), (12, 12, 12)), "metal": ((.42, .32, .22), (16, 16, 16)), "claw": BONE},
         "lode_warden": {"main": ((.42, .37, .31), (9, 9, 9)), "belly": ((.62, .42, .4), (16, 16, 16)), "dark": ((.38, .33, .3), FUR),
                         "accent": ((.4, .42, .48), (8, 8, 8)), "metal": ((.4, .28, .2), (14, 14, 14)), "claw": BONE},
         "wickgulper": {"main": ((.66, .62, .58), (8, 8, 8)), "belly": ((.56, .3, .33), (14, 14, 14)), "dark": ((.3, .26, .32), (10, 10, 10)),
                        "accent": ((.42, .34, .42), (12, 12, 12)), "metal": ((.4, .3, .24), (14, 14, 14)), "claw": BONE}}


def _rng(i, k):
    """0..1, the same on every rebuild."""
    return (math.sin(i * 12.9898 + k * 78.233) * 43758.5453) % 1.0


def _on(c, r, yaw, pitch):
    """A point on an ellipsoid: yaw round y from +z, pitch up from the horizon (degrees)."""
    a, b = math.radians(yaw), math.radians(pitch)
    return (c[0] + r[0] * math.sin(a) * math.cos(b), c[1] + r[1] * math.sin(b), c[2] + r[2] * math.cos(a) * math.cos(b))


def glimmerwick(c):
    c.detail = .82
    # --- Legs: a heavy thigh out of the body, a shin with a shell guard, a splayed three-hook foot
    for i in range(6):
        j = f"Leg{i}"; s = side(c, j); row = i // 2; fz = (-.16, .02, .2)[row]
        g = Sculpt("dark")
        g.add(limb((0, 0, 0), (.3 * s, .14, fz * .5), .12, .095))
        g.add(limb((.3 * s, .14, fz * .5), (.47 * s, -.3, fz), .085, .055), k=.03)
        g.add(limb((.47 * s, -.3, fz), (.52 * s, -.55, fz * 1.2), .052, .046), k=.02)
        g.add(blob((.17 * s, .1, fz * .25), (.19, .085, .13), (0, 0, 25 * s)), "main", k=.012)
        g.add(blob((.42 * s, -.05, fz * .8), (.075, .2, .1), (0, 0, 20 * s)), "main", k=.012)
        g.add(ball((.31 * s, .15, fz * .5), .1), "accent", k=.02)
        for k in range(3):
            a = math.radians(-50 + 50 * k)
            g.add(tip((.52 * s, -.55, fz * 1.2), ((.52 + .17 * math.cos(a)) * s, -.615, fz * 1.2 + .17 * math.sin(a) - .03), .04), "claw", k=.008)
        for k in range(3):
            g.add(tip((.45 * s, -.12 - .11 * k, fz * .9), (.55 * s, -.17 - .11 * k, fz * .9 + .05), .02), "claw", k=.005)
        c.sculpt(j, "leg", g, .008, 620); splay_bend(c, i, g, (.3*s, .14, fz*.5), (.55*s, -.615, fz*1.2))

    # --- Body: a segmented abdomen, the hollow the lamp sits in, the thorax hood
    b = Sculpt("dark")
    b.add(blob((0, .0, .42), (.72, .36, 1.12)))
    b.add(blob((0, .02, -.5), (.62, .4, .5)), k=.1)
    for k in range(6):                                        # belly segments, seen from the side
        z = -.1 + .24 * k; w = .74 * math.sqrt(max(.05, 1 - ((z - .42) / 1.2) ** 2))
        b.add(blob((0, -.05, z), (w + .03, .3, .1)), "belly", k=.02)
    b.add(torus((0, .17, .42), .6, .06), "accent", k=.03)   # the lamp's rim, a bone gasket
    H = (0, .1, -.62); R = (.8, .56, .52)                     # the hood
    b.add(blob(H, R, (-8, 0, 0)), "main", k=.02)
    b.add(blob((0, .02, -.86), (.86, .34, .22), (-14, 0, 0)), "main", k=.08)
    b.carve(blob((0, -.18, -1.08), (.5, .26, .32)), k=.04, slot="dark")          # where the head tucks in
    for k in range(13):                                       # a scalloped front lip
        a = math.radians(-78 + 13 * k)
        p = (.84 * math.sin(a), .16 + .2 * math.cos(a), -.86 - .2 * math.cos(a))
        b.add(blob(p, (.1, .042, .06), (18, -math.degrees(a), 0)), "accent", k=.012)
    for s in (1., -1.):                                       # hood keels, sweeping back to horns
        for yaw, ln in ((150, .3), (118, .24)):
            p = _on(H, R, yaw * s, 42)
            b.add(limb(_on(H, R, (yaw + 14) * s, 20), p, .035, .06), "accent", k=.04)
            b.add(tip(p, (p[0] + .16 * s, p[1] + .16, p[2] + ln), .07), "accent", k=.03)
    b.add(limb((0, .5, -.98), (0, .7, -.5), .05, .07), "main", k=.08)
    # The crook: a horn arching from the hood over the lamp, where the wick hangs
    chain(b, [(0, .62, -.5), (0, .98, -.36), (0, 1.2, -.06), (0, 1.21, .2)], [.1, .08, .058, .035], "accent", .05)
    b.add(tip((0, 1.21, .19), (0, 1.1, .36), .036), "accent", k=.02)
    for k in range(4):
        t = k / 3.; p = (0, .8 + .36 * t, -.46 + .36 * t)
        b.add(torus(p, .083 - .018 * k, .014, (55 - 34 * t, 0, 0)), "metal" if k in (1, 3) else "dark", k=.006)
    # Harness: two girth straps, brass rings, a pannier of glowmoss on each flank
    for s in (1., -1.):
        pts = [_on(H, (R[0] + .015, R[1] + .015, R[2] + .02), y * s, 8 + p) for y, p in ((96, -18), (94, 10), (92, 34), (90, 56), (90, 78))]
        chain(b, pts, [.034] * 5, "belly", .008)
        b.add(torus((.79 * s, .16, -.6), .075, .02, (0, 0, 90)), "metal", k=.006)
        x = .86 * s
        b.add(rbox((x, -.12, -.2), (.13, .17, .23), .06, (0, 0, -8 * s)), "belly", k=.012)
        b.add(rbox((x + .012 * s, .035, -.2), (.15, .035, .25), .03, (0, 0, -8 * s)), "belly", k=.006)
        for dz in (-.1, .1):
            b.add(rbox((x + .125 * s, -.08, -.2 + dz), (.02, .13, .024), .01, (0, 0, -8 * s)), "dark", k=.004)
            b.add(ball((x + .15 * s, -.1, -.2 + dz), .024), "metal", k=.003)
        b.add(limb((.74 * s, .24, -.5), (x, .06, -.24), .026, .026), "belly", k=.01)
    for n in range(9):                                        # barnacles and chips: it is old
        q = _on(H, R, 180 + (n - 4) * 26, 24 + 34 * _rng(n, 1)); r = .026 + .024 * _rng(n, 2)
        b.add(ball(q, r), "claw", k=.012); b.carve(ball((q[0], q[1] + r * .8, q[2]), r * .5), k=.004, slot="dark")
    c.sculpt("Hips", "body", b, .009, 6400)

    # --- The lamp: a ribbed organ in the cradle, kept apart (sac*) for its own shader
    L = (0, .3, .42)
    g = Sculpt("glow")
    g.add(blob(L, (.5, .46, .74)))
    for k in range(5):
        z = -.04 + .23 * k
        g.add(blob((0, .32, z), (.5 * math.sqrt(1 - ((z - .42) / .82) ** 2) + .02, .5 * math.sqrt(1 - ((z - .42) / .86) ** 2) + .02, .1)), k=.05)
    c.sculpt("Hips", "sac_lamp", g, .014, 1500)
    e = Sculpt("accent")                                      # the cage: five ribs and a keel
    for k in range(5):
        z = -.12 + .27 * k; f = math.sqrt(max(.1, 1 - ((z - .42) / .95) ** 2))
        for s in (1., -1.):
            pts = [(.66 * f * math.cos(math.radians(a)) * s, .16 + .68 * f * math.sin(math.radians(a)), z + .05 * math.sin(math.radians(a))) for a in (0, 24, 48, 70, 90)]
            chain(e, pts, [.046, .036, .03, .026, .03], "accent", .01)
    chain(e, [(0, .72, -.2), (0, .83, .15), (0, .85, .5), (0, .76, .85), (0, .5, 1.16)], [.03, .034, .036, .032, .02], "accent", .02)
    c.sculpt("Hips", "cage", e, .009, 1500, max_cell=.02)

    # --- The shutters: wing cases, ridged and mossy, scalloped where they meet
    for i in range(2):
        j = f"Wing{i}"; s = side(c, j)
        C = (-.72 * s, -.02, .02); O = (.86, .82, 1.2)
        w = Sculpt("main")
        w.add(blob(C, O))
        w.carve(blob(C, (O[0] - .07, O[1] - .07, O[2] - .07)), k=.012, slot="belly")
        w.carve(rbox((-1.72 * s, 0, 0), (1.035, 3, 3), .0), k=.02)              # past the middle line
        w.carve(rbox((0, -1.03, 0), (3, 1.0, 3), .0), k=.02)                    # below the hinge
        w.carve(blob((-.72 * s, .1, -1.3), (.92, 1.0, .62)), k=.03, slot="dark")  # room for the hood
        for ang in (24, 44, 64):                                                 # keels along its length
            a = math.radians(ang); pts = []
            for q in range(6):
                u = math.radians(-46 + 24 * q)
                pts.append((C[0] + O[0] * math.cos(a) * math.cos(u) * s, C[1] + O[1] * math.sin(a) * math.cos(u), C[2] + O[2] * math.sin(u)))
            chain(w, pts, [.03, .04, .044, .042, .034, .02], "main", .03)
            w.paint(limb(pts[4], pts[5], .05, .05), "accent")                      # worn pale at the tail end
        rim = []
        for q in range(8):                                                       # a pale lip along the opening
            u = math.radians(-38 + 16 * q)
            rim.append((C[0] + .06 * s, C[1] + (O[1] - .035) * math.cos(u), C[2] + O[2] * math.sin(u)))
        chain(w, rim, [.034] * 8, "accent", .015)
        for q in rim[1:7]:
            w.add(tip(q, (q[0] - .015 * s, q[1] + .1, q[2] + .07), .034), "accent", k=.015)
        for n in range(9):                                                       # barnacles, in two old clumps
            m = n // 5
            a, u = math.radians((24, 50)[m] + 13 * _rng(n + 20 * i, 3)), math.radians((34, -8)[m ^ i] + 17 * _rng(n + 20 * i, 4))
            q = (C[0] + O[0] * math.cos(a) * math.cos(u) * s, C[1] + O[1] * math.sin(a) * math.cos(u), C[2] + O[2] * math.sin(u))
            r = .024 + .026 * _rng(n, 5)
            w.add(ball(q, r), "claw", k=.014); w.carve(ball((q[0] + r * .4 * s, q[1] + r * .8, q[2]), r * .5), k=.004, slot="dark")
        w.add(cyl((-.03 * s, .0, -.32), (-.03 * s, .0, .5), .055), "metal", k=.01)   # the hinge
        c.sculpt(j, "shutter", w, .01, 2600, max_cell=.022)

    # --- Head: broad and soft, eyes like wet stones, feathered feelers
    h = Sculpt("dark")
    h.add(blob((0, .0, -.12), (.33, .22, .3)))
    h.add(blob((0, .12, -.14), (.31, .13, .27), (12, 0, 0)), "main", k=.02)
    h.add(blob((0, -.04, -.38), (.19, .12, .13)), "belly", k=.05)
    h.add(blob((.25, .08, -.24), (.13, .13, .12)), k=.03, sym=True)
    h.carve(limb((.1, -.1, -.47), (-.1, -.1, -.47), .012), k=.008, slot="dark")
    h.add(tip((.12, -.1, -.4), (.05, -.15, -.56), .04), "claw", k=.01, sym=True)
    h.add(limb((.07, -.08, -.42), (.1, -.2, -.47), .022, .016), "belly", k=.01, sym=True)      # palps
    c.sculpt("Head", "head", h, .008, 1700)
    c.balls("Head", "eyes", [((.285 * s, .1, -.3), (.105, .11, .1), "pupil") for s in (1, -1)]
            + [((.325 * s, .145, -.375), (.026, .028, .018), "glint") for s in (1, -1)]
            + [((.27 * s, .07, -.392), (.012, .012, .01), "glint") for s in (1, -1)], 14)
    f = Sculpt("accent")
    for s in (1., -1.):
        pts = [(.14 * s, .16, -.32), (.24 * s, .36, -.5), (.4 * s, .46, -.68), (.58 * s, .44, -.8)]
        chain(f, pts, [.026, .021, .018, .016], "accent", .01)
        for k in range(5):                                                       # the fan
            a = math.radians(-46 + 23 * k)
            t = (pts[-1][0] + .23 * math.cos(a) * s, pts[-1][1] + .23 * math.sin(a), pts[-1][2] - .08)
            f.add(limb(pts[-1], t, .013, .02), "accent", k=.008); f.add(ball(t, .032), "glow", k=.006)
    c.sculpt("Head", "feelers", f, .007, 900, max_cell=.012)

    # --- Digging spades
    for i in range(2):
        j = f"Arm{i}"; s = side(c, j); a = Sculpt("dark")
        a.add(limb((0, 0, 0), (.2 * s, .02, -.16), .13, .1))
        a.add(limb((.2 * s, .02, -.16), (.2 * s, -.3, -.34), .1, .085), k=.03)
        a.add(blob((.17 * s, .08, -.1), (.17, .09, .16), (0, 0, 20 * s)), "main", k=.012)
        a.add(blob((.2 * s, -.38, -.42), (.19, .11, .22), (28, 0, 0)), "main", k=.03)
        for k in range(5):
            x = .2 * s + (k - 2) * .085
            a.add(tip((x, -.42, -.52 + .02 * abs(k - 2)), (x + (k - 2) * .025, -.64, -.8 + .05 * abs(k - 2)), .055), "claw", k=.012)
        c.sculpt(j, "spade", a, .008, 950)
    c.paint_hide(TONES["glimmerwick"])


# --- The Lode Warden (step 428) -----------------------------------------------------------------

def _unit(v):
    v = np.array(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def _skin(sc, a, d, far=1.6):
    """Where a ray from inside a sculpt leaves it, and the surface's normal there."""
    a, d = np.array(a, float), _unit(d)
    t = np.linspace(0, far, 400)
    f = sc.field(a + d * t[:, None])
    out = np.nonzero(f > 0)[0]
    p = a + d * (t[out[0]] if len(out) else far)
    n = np.array([sc.field((p + e)[None])[0] - sc.field((p - e)[None])[0] for e in np.eye(3) * .01])
    return p, _unit(n)


def _frame(n, back, lift=0.):
    n = _unit(n); b = _unit(np.array(back, float) - n * np.dot(back, n)); b = _unit(b + n * lift); u = _unit(np.cross(n, b))
    return u, np.cross(b, u), b


def scale(c, n, back, w, ln, th=.03, lift=.0):
    """A pangolin's scale at c: a keeled shield, its point along `back`, lying on the normal n. Corner points (their hull is the scale)."""
    u, n, b = _frame(n, back, lift); c = np.array(c, float); out = []
    for z, x, y in ((-1., .5, 0), (-.45, .95, .25), (.1, 1., .3), (.55, .74, .1), (.86, .36, -.1)):
        for s in (1, -1):
            out.append(c + b * z * ln + u * s * x * w + n * (y - .9) * th)
            out.append(c + b * z * ln + u * s * x * w * .42 + n * (y + .55) * th)
        out.append(c + b * z * ln + n * (y + 1.) * th)
    out.append(c + b * ln * 1.08 - n * th * .5)
    return out


def crystal(a, d, ln, r, seed=0, sides=5):
    """A stout magnetite crystal: a flaring shaft under an off-centre point."""
    u, d, b = _frame(d, (.3, .1, 1)); a = np.array(a, float); out = []
    for k in range(sides):
        t = 2 * math.pi * (k + .5 * _rng(seed, k)) / sides; e = u * math.cos(t) + b * math.sin(t)
        out += [a + e * r * .82, a + e * r * (.9 + .16 * _rng(seed, k + 9)) + d * ln * (.42 + .24 * _rng(seed, k + 20))]
    out.append(a + d * ln + (u * (_rng(seed, 3) - .5) + b * (_rng(seed, 4) - .5)) * r * .7)
    return out


def hulls(c, joint, what, items, sharp=28):
    """Crisp convex pieces as one mesh: items are (corner points, slot). They still throw contact shadow in paint_hide."""
    import bmesh
    import bpy
    from kit import SLOTS, new_object
    verts, faces, labels = [], [], []
    for pts, slot in items:
        bm = bmesh.new()
        for q in pts:
            bm.verts.new(tuple(q))
        r = bmesh.ops.convex_hull(bm, input=bm.verts[:])
        bmesh.ops.delete(bm, geom=[v for v in r["geom_interior"] + r["geom_unused"] if isinstance(v, bmesh.types.BMVert)], context="VERTS")
        bmesh.ops.triangulate(bm, faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.verts.index_update()
        base = len(verts); verts += [tuple(v.co) for v in bm.verts]
        for f in bm.faces:
            faces.append([base + v.index for v in f.verts]); labels.append(SLOTS.index(slot))
        bm.free()
    ob = new_object(f"{joint}__{what}", np.array(verts), faces, labels, c.origin(joint), c.colors)
    ob.data.normals_split_custom_set([(0, 0, 0)] * len(ob.data.loops)); ob.data.shade_smooth()
    ob.data.set_sharp_from_angle(angle=math.radians(sharp))
    c.objects.append(ob)
    shade = Sculpt("main")
    for pts, _slot in items:
        q = np.array(pts); shade.add(blob(tuple((q.min(0) + q.max(0)) / 2), tuple(np.maximum((q.max(0) - q.min(0)) * .36, .012))), k=.002)
    c.sculpts.append((c.origin(joint), shade))


def rods(c, joint, what, items):
    """Clean swept bars as one mesh: items are (points, half sizes (across, up), up hint, slot, sides, closed)."""
    from kit import SLOTS, new_object
    verts, faces, labels = [], [], []
    shade = Sculpt("metal")
    for pts, size, up, slot, sides, closed in items:
        P = [np.array(q, float) for q in pts]; n = len(P); base = len(verts)
        sizes = size if isinstance(size, list) else [size] * n
        for i, q in enumerate(P):
            a, b = (P[(i - 1) % n], P[(i + 1) % n]) if closed else (P[max(i - 1, 0)], P[min(i + 1, n - 1)])
            t = _unit(b - a); h = np.array(up[i] if isinstance(up, list) else up, float); w = _unit(np.cross(t, h)); v = np.cross(w, t)
            for k in range(sides):
                g = 2 * math.pi * (k + .5) / sides; f = 1.414 if sides == 4 else 1.
                verts.append(tuple(q + w * math.cos(g) * sizes[i][0] * f + v * math.sin(g) * sizes[i][1] * f))
            if i:
                shade.add(limb(tuple(P[i - 1]), tuple(q), min(sizes[i]), min(sizes[i])), k=.002)
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            for k in range(sides):
                k2 = (k + 1) % sides; A, B, C, D = base + i * sides + k, base + i * sides + k2, base + j * sides + k2, base + j * sides + k
                faces += [[A, C, B], [A, D, C]]; labels += [SLOTS.index(slot)] * 2
        if not closed:
            for k in range(1, sides - 1):
                e = base + (n - 1) * sides
                faces += [[base, base + k, base + k + 1], [e, e + k + 1, e + k]]; labels += [SLOTS.index(slot)] * 2
    ob = new_object(f"{joint}__{what}", np.array(verts), faces, labels, c.origin(joint), c.colors)
    ob.data.normals_split_custom_set([(0, 0, 0)] * len(ob.data.loops)); ob.data.shade_smooth()
    ob.data.set_sharp_from_angle(angle=math.radians(40))
    c.objects.append(ob); c.sculpts.append((c.origin(joint), shade))


def lode_warden(c):
    """The Drowned Gate's boss: a blind burrower, half mole, half pangolin, that ate the miners' great lamps. Low and very
    wide. Bone-pale plates over sooty fur (it must read in the dark), digging hands like barn doors, a star of feelers for a
    face, and on its back the lode: black magnetite, the lamps burning in it, the mine's iron stuck to it."""
    c.detail = 1.0
    # --- Body: a mountain of shoulder falling away to narrow hips
    b = Sculpt("dark")
    b.add(blob((0, .1, -.34), (.84, .56, .7)))
    b.add(blob((0, .22, -.2), (.62, .56, .6)), k=.2)
    b.add(blob((0, -.02, .5), (.56, .42, .74)), k=.25)
    b.add(blob((0, .0, -.82), (.56, .42, .34)), k=.2)
    b.add(blob((0, -.02, 1.02), (.36, .27, .3)), k=.15)
    hide = b                                                       # the bare hide: where scales sit
    plates = []
    for row in range(11):                                          # overlapping rows, laid from the tail forward
        z = 1.08 - .185 * row; n = 7 if row > 2 else 5
        for k in range(n + row % 2):
            m = n + row % 2; a = math.radians((k - (m - 1) / 2) * (206. / m))
            p, nm = _skin(hide, (0, .02, z), (math.sin(a), math.cos(a), 0))
            w = (.15 if row > 2 else .115) + .03 * math.cos(a) + .012 * (_rng(k, row) - .5)
            plates.append((scale(p + nm * .03, nm, (0, -.1, 1), w, w * 1.3, .03, .2), "main"))
    b = Sculpt("dark"); b.ops = list(hide.ops)
    for k in range(26):                                            # rags of fur under the plates
        s = 1. if k % 2 else -1.; z = -.85 + .16 * (k // 2)
        p, nm = _skin(hide, (0, -.02, z), (s, -.42 - .2 * _rng(k, 1), 0))
        b.add(tip(p - nm * .05, (p[0] + .05 * s, p[1] - .1 - .08 * _rng(k, 2), p[2] + .12), .1), "dark", k=.03)
    c.sculpt("Hips", "body", b, .012, 4200)
    hulls(c, "Hips", "plates", plates)

    # --- The lode: magnetite crags bursting out of the hump, and the lamps it swallowed
    top = lambda x, z: _skin(hide, (0, .0, z), (x, .62, 0))
    rocks = []
    q = Sculpt("accent")
    crags = [(.0, -.3, .62, .2, 0, -10), (.24, -.12, .5, .17, 22, 8), (-.26, -.16, .54, .18, -24, 4), (.1, .16, .44, .16, 10, 26), (-.14, .2, .38, .15, -14, 30),
             (.42, -.38, .36, .14, 42, -12), (-.44, -.42, .34, .14, -44, -14), (.12, -.62, .4, .15, 10, -34), (-.18, -.64, .34, .13, -18, -36), (.34, .2, .26, .12, 38, 26),
             (-.38, .16, .28, .12, -40, 22), (.0, .46, .24, .11, 2, 40)]
    for i, (x, z, ln, r, roll, pitch) in enumerate(crags):
        p, nm = top(x, z)
        d = _unit((math.sin(math.radians(roll)), 1, math.sin(math.radians(pitch))))
        rocks.append((crystal(p - d * .1, d, ln + .1, r * .86, i), "accent"))
        q.add(blob(p - nm * .02, (r * 1.25, r * .7, r * 1.25)), k=.03)
        for j in range(3):                                          # smaller crystals at each one's foot
            t = 2.1 * j + i; o = np.array((math.cos(t), 0, math.sin(t))) * r * 1.0
            e = _unit(d + o * 3.2)
            rocks.append((crystal(p + o * .8 - e * .06, e, ln * (.4 + .22 * _rng(i, j)), r * .42, i * 7 + j), "accent"))
    hulls(c, "Hips", "crown_crags", rocks, 12)
    c.sculpt("Hips", "crown_bed", q, .012, 900)
    lamps = [((.02, -.02), .17, .13), ((.27, -.42), .13, .1), ((-.3, -.44), .12, .09), ((-.3, .06), .13, .09), ((.27, .08), .11, .08)]
    for k, ((x, z), r, up) in enumerate(lamps):                     # a mesh each: they break off one at a time (LodeWarden)
        p, nm = top(x, z); c.balls("Hips", f"sac{k + 1}", [(tuple(p + nm * up), (r, r * 1.08, r), "glow")], 14)
    g = Sculpt("metal")
    for (x, z), r, up in lamps:                                     # what is left of their brass: a cap and bent bars
        p, nm = top(x, z); o = p + nm * up
        g.add(cyl(o + nm * r * .92, o + nm * r * 1.2, r * .55), "metal", k=.004)
        g.add(torus(o + nm * r * 1.32, r * .22, r * .07, (90, 0, 30)), "metal", k=.004)
        for j in range(4):
            t = math.radians(90 * j + 30); e = np.array((math.cos(t), 0, math.sin(t)))
            chain(g, [tuple(o + nm * r * 1.0 + e * r * .4), tuple(o + e * r * 1.08 + nm * r * .3), tuple(o + e * r * 1.05 - nm * r * .6)], [.014] * 3, "metal", .004)
    c.sculpt("Hips", "crown_brass", g, .008, 1500, max_cell=.013)

    # --- The mine's iron, dragged on by the lode's pull
    iron = []

    def lies(z, ang, up=.07):                                       # a spot on the plates: ang round from the top
        a = math.radians(ang); p, nm = _skin(hide, (0, .02, z), (math.sin(a), math.cos(a), 0)); return p + nm * up, nm

    def bend(keys, n=11):                                           # a smooth bent path of (z, angle, lift) keys over its back
        q = np.array(keys, float); t = np.linspace(0, len(q) - 1, n); at = [lies(*(np.interp(x, np.arange(len(q)), q[:, k]) for k in range(3))) for x in t]
        P = [a for a, _n in at]
        for _ in range(2):
            P = [P[0]] + [(P[i - 1] + P[i] * 2 + P[i + 1]) / 4 for i in range(1, n - 1)] + [P[-1]]
        return P, [m for _a, m in at]
    for keys in (((1.18, 34, .26), (.75, 52, .12), (.2, 62, .11), (-.3, 56, .11), (-.8, 40, .14), (-1.12, 50, .34)),
                 ((.86, -24, .22), (.4, -48, .12), (-.02, -64, .11), (-.5, -66, .11), (-.86, -52, .3))):       # two rails, bent round it
        P, N = bend(keys)
        iron.append(([a - m * .034 for a, m in zip(P, N)], (.05, .011), N, "metal", 4, False))                  # foot, web and head: a real rail
        iron.append((P, (.012, .03), N, "metal", 4, False))
        iron.append(([a + m * .034 for a, m in zip(P, N)], (.026, .015), N, "metal", 4, False))
    W, ax = lies(.6, -66, .13); ax = _unit(ax + (0, 0, .25)); u = _unit(np.cross(ax, (0, 0, 1))); v = np.cross(ax, u)       # a cart wheel
    on = lambda t, r: W + (u * math.cos(t) + v * math.sin(t)) * r
    iron.append(([on(2 * math.pi * k / 18, .27) for k in range(18)], (.045, .022), [_unit(on(2 * math.pi * k / 18, 1.) - W) for k in range(18)], "metal", 4, True))
    iron.append(([on(2 * math.pi * k / 18, .3) - ax * .045 for k in range(18)], (.014, .035), [_unit(on(2 * math.pi * k / 18, 1.) - W) for k in range(18)], "metal", 4, True))
    for k in range(6):
        t = math.pi * k / 3 + .3; iron.append(([on(t, .03), on(t, .15), on(t, .26)], [(.034, .02), (.022, .014), (.032, .018)], ax, "metal", 4, False))
    iron.append(([W - ax * .07, W + ax * .06, W + ax * .1], [(.075, .075), (.07, .07), (.04, .04)], u, "metal", 8, False))
    P0, n0 = lies(.72, 22, .1); P1, n1 = lies(.3, 36, .11); e = _unit(np.cross(P1 - P0, n1))                                # a pick, flat on its back
    iron.append(([P0, (P0 + P1) / 2 + n1 * .015, P1 + (P1 - P0) * .08], (.02, .026), n1, "dark", 6, False))
    iron.append(([P1 + e * x - n1 * x * x * 1.3 + n1 * .015 for x in (-.27, -.16, -.05, .05, .16, .27)], [(.004, .006), (.022, .022), (.036, .034), (.036, .034), (.022, .022), (.004, .006)], n1, "metal", 4, False))
    L = [lies(-.42 + .075 * k, 58 + 5.5 * k, .1 + .02 * math.sin(k)) for k in range(12)]                                    # a length of chain down the flank
    for k in range(11):
        a, b = L[k][0], L[k + 1][0]; d = _unit(b - a); m = L[k][1] if k % 2 else np.cross(d, L[k][1]); o = np.cross(d, m); q = (a + b) / 2
        iron.append(([q + d * math.cos(t) * .062 + m * math.sin(t) * .034 for t in np.linspace(0, 2 * math.pi, 9)[:-1]], (.012, .012), o, "metal", 4, True))
    rods(c, "Hips", "array_iron", iron)

    # --- Head: a plated shovel, eyes long since closed, the star
    h = Sculpt("dark")
    h.add(blob((0, .02, -.1), (.42, .3, .36)))
    h.add(blob((0, -.02, -.4), (.27, .19, .34)), k=.12)
    h.add(blob((0, -.17, -.3), (.24, .09, .3), (-6, 0, 0)), k=.04)      # lower jaw
    skull = Sculpt("dark"); skull.ops = list(h.ops); plates = []
    for row in range(4):
        z = .1 - .15 * row; n = (5, 5, 4, 3)[row]
        for k in range(n):
            a = math.radians((k - (n - 1) / 2) * (38, 36, 36, 34)[row])
            p, nm = _skin(skull, (0, .0, z), (math.sin(a), math.cos(a), 0)); w = (.13, .125, .105, .085)[row]
            plates.append((scale(p + nm * .024, nm, (0, 0, 1), w, w * 1.3, .026, .16), "main"))
    h.add(blob((0, .1, -.6), (.12, .07, .12), (20, 0, 0)), "main", k=.03)
    h.carve(limb((.2, -.13, -.42), (-.2, -.13, -.42), .03, .03), k=.02, slot="belly")
    h.carve(blob((0, -.135, -.56), (.17, .045, .14)), k=.02, slot="belly")
    for s in (1., -1.):
        h.add(blob((.285 * s, .07, -.33), (.05, .035, .07), (0, 12 * s, -14 * s)), "belly", k=.02)               # a sealed eye
        h.paint(limb((.33 * s, .065, -.38), (.325 * s, .07, -.27), .012, .012), "dark")
        for k in range(4):
            x = (.17 - .022 * k) * s; z = -.4 - .075 * k
            h.add(tip((x, -.11, z), (x * 1.04, -.2 - .02 * (k == 2), z - .02), .024), "claw", k=.004)
            h.add(tip((x * .94, -.19, z + .035), (x * .98, -.1, z + .02), .02), "claw", k=.004)
        h.add(limb((.17 * s, -.2, -.4), (.36 * s, -.24, -.62), .055, .045), "claw", k=.01); h.add(limb((.36 * s, -.24, -.62), (.44 * s, -.06, -.86), .045, .008), "claw", k=.012)                             # tusks, like a boar's
    c.sculpt("Head", "head", h, .008, 2600)
    hulls(c, "Head", "plates", plates)
    c.balls("Head", "eyes", [((.31 * s, .085, -.345), (.018, .012, .02), "glint") for s in (1, -1)], 8)
    st = Sculpt("belly")                                            # the star: twenty-two feelers, two short ones in the middle
    N = (0, -.01, -.73)
    st.add(blob(N, (.12, .1, .07)))
    st.carve(blob((.045, -.015, -.8), (.02, .026, .04)), k=.01, slot="dark", sym=True)
    for k in range(22):
        t = 2 * math.pi * (k + .5) / 22; ln = .25 + .05 * math.sin(t * 2 + .6) + .03 * _rng(k, 7); e = np.array((math.cos(t), math.sin(t), 0))
        p0 = np.array(N) + e * np.array((.095, .08, 0)); p1 = p0 + e * ln * .55 + (0, 0, -.09); p2 = p0 + e * ln + (0, 0, -.05 - .06 * _rng(k, 8))
        st.add(limb(tuple(p0), tuple(p1), .03, .027), k=.012); st.add(limb(tuple(p1), tuple(p2), .027, .012), k=.01)
    c.sculpt("Head", "mane_star", st, .007, 2300, max_cell=.012)

    # --- Digging hands: palms turned out, five claws as long as your arm
    for i in range(2):
        j = f"Arm{i}"; s = side(c, j); a = Sculpt("dark")
        a.add(blob((.08 * s, .04, 0), (.3, .32, .34)))
        a.add(limb((.12 * s, .0, -.02), (.42 * s, -.22, -.12), .25, .19), k=.06)
        a.add(limb((.42 * s, -.22, -.12), (.46 * s, -.5, -.3), .18, .16), k=.05)
        arm = Sculpt("dark"); arm.ops = list(a.ops); plates = []
        for k, (o, d, w) in enumerate((((.08, .04, .0), (.3, 1, .25), .18), ((.08, .04, .0), (.55, 1, -.55), .16), ((.24, -.08, -.05), (.7, 1, .1), .17), ((.3, -.12, -.08), (.8, 1, -.7), .15),
                                       ((.42, -.22, -.12), (1, .55, .2), .16), ((.42, -.24, -.14), (.9, .6, -.8), .14), ((.44, -.38, -.2), (1, .2, .1), .14), ((.44, -.4, -.22), (.8, .2, -1), .12))):
            p, nm = _skin(arm, (o[0] * s, o[1], o[2]), (d[0] * s, d[1], d[2]))
            plates.append((scale(p + nm * .026, nm, (.5 * s, -1, .35), w, w * 1.3, .03, .16), "main"))
        a.add(blob((.48 * s, -.58, -.42), (.29, .09, .28), (22, -12 * s, 0)), "belly", k=.04)
        a.add(blob((.49 * s, -.655, -.36), (.17, .045, .12), (22, -12 * s, 0)), "belly", k=.015)                   # pads for a palm
        for k in range(4):
            a.add(blob(((.48 + (k - 1.5) * .125) * s, -.64 + .012 * abs(k - 1.5), -.55), (.052, .035, .06), (22, 0, 0)), "belly", k=.012)
        a.carve(limb((.27 * s, -.67, -.47), (.7 * s, -.67, -.47), .016), k=.012, slot="dark")
        a.add(blob((.47 * s, -.5, -.42), (.27, .1, .25), (24, -12 * s, 0)), "dark", k=.03)
        for k in range(5):
            x = .48 + (k - 2) * .125; z = -.6 - .05 * (2 - abs(k - 2)); f = 1 - .1 * abs(k - 2)
            a.add(limb((x * s, -.55, z + .1), ((x + (k - 2) * .02) * s, -.55, z - .04), .072, .062), "belly", k=.02)
            p0 = ((x + (k - 2) * .02) * s, -.53, z - .02); p1 = ((x + (k - 2) * .045) * s, -.56, z - .26 * f); p2 = ((x + (k - 2) * .06) * s, -.75, z - .46 * f)
            a.add(limb(p0, p1, .058, .045), "claw", k=.006); a.add(limb(p1, p2, .045, .008), "claw", k=.012)
        c.sculpt(j, "arm", a, .009, 2500); c.bend(f"Arm{i}", a, .04, {f"Arm{i}": ((.12*s, 0, -.02), (.42*s, -.22, -.12)), f"Fore{i}": ((.42*s, -.22, -.12), (.46*s, -.5, -.3)), f"Paw{i}": ((.47*s, -.6, -.4), (.47*s, -.6, -.9))})
        hulls(c, j, "plates", plates)

    # --- Hind legs: short, tucked under
    for i in range(2):
        j = f"Leg{i}"; s = side(c, j); g = Sculpt("dark")
        g.add(blob((.03 * s, .0, .0), (.22, .28, .29)))
        g.add(limb((.08 * s, -.12, -.06), (.11 * s, -.38, .02), .14, .1), k=.05)
        g.add(blob((.12 * s, -.45, -.1), (.13, .065, .2)), "belly", k=.04)
        leg = Sculpt("dark"); leg.ops = list(g.ops); plates = []
        for o, d, w in (((.03, .0, .0), (1, .7, .1), .15), ((.05, -.06, -.02), (1, .1, -.3), .14), ((.08, -.2, -.02), (1, .0, .1), .11)):
            p, nm = _skin(leg, (o[0] * s, o[1], o[2]), (d[0] * s, d[1], d[2]))
            plates.append((scale(p + nm * .024, nm, (.2 * s, -.6, 1), w, w * 1.3, .028, .16), "main"))
        for k in range(4):
            x = (.12 + (k - 1.5) * .06) * s
            g.add(tip((x, -.45, -.25), (x * 1.08, -.505, -.43), .032), "claw", k=.006)
        c.sculpt(j, "leg", g, .009, 900); c.bend(f"Leg{i}", g, .04, {f"Leg{i}": ((.03*s, .05, 0), (.09*s, -.2, -.07)), f"Shin{i}": ((.1*s, -.26, -.05), (.12*s, -.5, -.3))})
        hulls(c, j, "plates", plates)

    # --- Tail: a plated paddle
    for n, (w0, w1, ln) in enumerate(((.33, .24, .56), (.23, .05, .72))):
        t = Sculpt("dark"); plates = []
        t.add(blob((0, -.02, .0), (w0, .19 - .06 * n, .2)))
        t.add(limb((0, -.02, .0), (0, -.09, ln), w0 * .55, max(w1 * .55, .03)), k=.08)
        rows = 4 if n == 0 else 5
        for r in range(rows):
            u = 1 - r / (rows - .4); z = ln * u - .02; w = w0 + (w1 - w0) * u
            for k in (-1, 1, 0):
                plates.append((scale((k * w * .62, .12 - .035 * n - .06 * u - .06 * abs(k), z), (k * .8, 1, .1), (k * .22, -.1, 1), w * .5 + .035, .17, .028, .12), "main"))
        c.sculpt(f"Tail{n}", "tail", t, .01, 420)
        hulls(c, f"Tail{n}", "plates", plates)
    c.paint_hide(TONES["lode_warden"])


# --- The Wickgulper (step 464) -------------------------------------------------------------------

def _fan(c, joint, what, root, tips, r=.03, sag=.16, slot="accent", th=.008):
    """A ragged fin: a ray to each of `tips`, thin web between them, its edge torn in between the rays."""
    root = np.array(root, float); T = [np.array(t, float) for t in tips]
    g = Sculpt("dark")
    for i, t in enumerate(T):
        m = root + (t - root) * .5 + np.array((0, .03, 0))
        g.add(limb(tuple(root), tuple(m), r, r * .72), k=.012)
        g.add(tip(tuple(m), tuple(t), r * .74), k=.008)
    c.sculpt(joint, what + "_rays", g, .009, 520, max_cell=.014)
    webs = []
    for i in range(len(T) - 1):
        a, b = root + (T[i] - root) * .9, root + (T[i + 1] - root) * .9
        mid = root + ((a + b) / 2 - root) * (1 - sag * (.7 + .8 * _rng(i, 5)))
        n = _unit(np.cross(a - root, b - root)) * th
        for u, v in ((a, mid), (mid, b)):
            webs.append(([root + n, root - n, u + n, u - n, v + n, v - n], slot))
    hulls(c, joint, what + "_web", webs, 40)


def wickgulper(c):
    """The endless Deep's colossus: a cave angler as big as a cart, bone-pale and nearly blind, that crawls on its fins and eats light.
    All mouth: a jaw like an open grave, turned up so you see the teeth from above. Behind it the gullet, a skin you can see through,
    slung either side of the spine behind a cage of gill bars. Over the mouth, a lamp on a stalk, a fair copy of the beetle's."""
    c.detail = .74
    # --- Body: a high thin spine, a heavy shoulder, a belly skirt; the gullet bulges out between them
    b = Sculpt("main")
    b.add(blob((0, .24, -.02), (.26, .24, .78)))
    b.add(blob((0, .1, -.46), (.6, .34, .24)), k=.12)                 # the shoulder girdle
    b.add(blob((0, .04, .82), (.36, .3, .48)), k=.16)                  # the root of the tail
    b.add(blob((0, -.34, .14), (.62, .12, .74)), "belly", k=.06)       # what it drags along the floor
    for k in range(9):                                                 # the knuckles of its back
        z = -.52 + .19 * k
        b.add(ball((0, .44 - .012 * (k - 3) ** 2, z), .075 - .004 * abs(k - 3)), "main", k=.05)
    for s in (1., -1.):
        for k in range(7):                                             # a line of sunken pores down the tail, one a hand wide
            p = (.33 * s * (1 - .05 * k), .12 - .02 * k, .52 + .1 * k)
            b.carve(ball(p, .032), k=.012, slot="dark")
        for k in range(8):                                             # rags of skin
            z = -.4 + .2 * k; x = (.6 - .03 * k) * s
            b.add(tip((x * .9, -.34, z), (x * 1.12, -.5 - .05 * _rng(k, 2), z + .12), .05), "belly", k=.03)
    c.sculpt("Hips", "body", b, .011, 4300)

    g = Sculpt("glow")                                                 # the gullet: its own mesh, its own see-through skin
    g.add(blob((0, -.03, .1), (.76, .33, .56)))
    for s in (1., -1.):
        g.add(blob((.44 * s, -.02, .3), (.32, .27, .34)), k=.12)
    c.sculpt("Hips", "sac_throat", g, .016, 1500)

    e = Sculpt("dark")                                                 # gill bars over it, spine to skirt
    for k in range(5):
        z = -.26 + .2 * k; w = .79 * math.sqrt(max(.2, 1 - ((z - .14) / .72) ** 2)) + .035
        for s in (1., -1.):
            pts = [(.16 * s, .36, z - .04), (w * .66 * s, .3, z), (w * .97 * s, .08, z + .05), (w * .98 * s, -.14, z + .07), (w * .74 * s, -.33, z + .05)]
            chain(e, pts, [.045, .036, .03, .028, .036], "main", .012)
    c.sculpt("Hips", "cage", e, .009, 1500, max_cell=.018)

    back = [(0, .8 - .02 * (k - 2) ** 2, -.42 + .24 * k + .16) for k in range(6)]       # the back fin: spines leaning aft, torn web
    d = Sculpt("dark")
    webs = []
    for k, t in enumerate(back):
        r0 = np.array((0, .42 - .012 * (k * 1.2 - 3) ** 2, -.48 + .24 * k)); t = np.array(t)
        d.add(tip(tuple(r0), tuple(t), .034), k=.01)
        if k:
            m = (q0 + (p0 - q0) * .8 + r0 + (t - r0) * .8) / 2 - np.array((0, .09 + .06 * _rng(k, 7), 0)); n = np.array((.007, 0, 0))
            a, z = q0 + (p0 - q0) * .82, r0 + (t - r0) * .82
            webs += [([q0 + n, q0 - n, a + n, a - n, m + n, m - n], "accent"), ([q0 + n, q0 - n, r0 + n, r0 - n, m + n, m - n], "accent"), ([r0 + n, r0 - n, z + n, z - n, m + n, m - n], "accent")]
        q0, p0 = r0, t
    c.sculpt("Hips", "fin_spines", d, .009, 600, max_cell=.014)
    hulls(c, "Hips", "fin_web", webs, 40)

    # --- Head: a flat broad skull that is only a lid for the mouth
    h = Sculpt("main")
    h.add(blob((0, .1, -.12), (.58, .22, .36)))
    h.add(blob((0, .16, .06), (.42, .24, .28)), k=.12)
    lip = [(.64 * math.sin(math.radians(a)), .03 + .05 * math.cos(math.radians(a)), -.08 - .44 * math.cos(math.radians(a))) for a in range(-96, 97, 16)]
    chain(h, lip, [.06] * len(lip), "main", .05)
    h.carve(blob((0, -.12, -.16), (.52, .17, .36)), k=.04, slot="belly")
    for s in (1., -1.):
        h.add(blob((.36 * s, .27, -.18), (.13, .1, .15), (0, 20 * s, -18 * s)), "main", k=.05)          # brows
        h.carve(ball((.415 * s, .25, -.27), .066), k=.02, slot="dark")
        h.add(tip((.4 * s, .34, -.12), (.52 * s, .5, .1), .05), "claw", k=.02)                              # a broken horn over each eye
        for k in range(5):                                                                                 # wattles along the cheek
            h.add(tip((.62 * s, .04, .0 + .06 * k), (.76 * s, -.04 - .05 * _rng(k, 1), .07 + .07 * k), .035), "belly", k=.02)
    for n in range(12):
        a = -80 + 14 * n; p = _on((0, .1, -.12), (.57, .21, .35), 180 + a, 40 + 20 * _rng(n, 3))
        h.add(ball(p, .022 + .02 * _rng(n, 4)), "main", k=.02)
    c.sculpt("Head", "skull", h, .01, 2300)
    c.balls("Head", "eyes", [((.425 * s, .255, -.285), (.044, .044, .042), "sclera") for s in (1, -1)], 9)      # milk-white: it has no use for them
    teeth = []
    for k in range(15):                                                                                    # needles, long and short by turns
        a = math.radians(-84 + 12 * k); ln = (.3, .17, .23)[k % 3] * (.8 + .4 * _rng(k, 6))
        p = (.61 * math.sin(a), .0, -.09 - .42 * math.cos(a))
        teeth.append(("add", tip(p, (p[0] * .9 + .03 * (_rng(k, 8) - .5), -ln, p[2] + .05), .034), "claw", 0))
    c._cones("Head", "fangs", teeth, segs=6)

    # --- Jaw: a scoop that juts past the skull and turns up
    j = Sculpt("main")
    j.add(blob((0, -.1, -.3), (.68, .24, .5)))
    j.add(blob((0, -.17, .02), (.5, .16, .3)), k=.1)
    j.carve(blob((0, .13, -.32), (.57, .28, .42)), k=.03, slot="belly")
    rim = [(.68 * math.sin(math.radians(a)), .03 + .07 * math.cos(math.radians(a)), -.27 - .52 * math.cos(math.radians(a))) for a in range(-100, 101, 20)]
    chain(j, rim, [.058] * len(rim), "main", .04)
    j.add(blob((0, -.06, -.42), (.24, .06, .28), (8, 0, 0)), "belly", k=.05)                                  # a tongue like a doormat
    for k in range(9):                                                                                     # chin tassels
        a = math.radians(-70 + 17.5 * k); p = (.6 * math.sin(a), -.2, -.3 - .44 * math.cos(a))
        j.add(tip(p, (p[0] * 1.12, -.4 - .12 * _rng(k, 9), p[2] - .05), .036), "belly", k=.02)
    c.sculpt("Jaw", "jaw", j, .011, 2300)
    teeth = []
    for k in range(17):
        a = math.radians(-92 + 11.5 * k); ln = (.24, .42, .3)[k % 3] * (.8 + .4 * _rng(k, 11))
        p = (.67 * math.sin(a), .07, -.28 - .51 * math.cos(a))
        teeth.append(("add", tip(p, (p[0] * .93 + .05 * (_rng(k, 12) - .5), .07 + ln, p[2] + .02 - .1 * math.cos(a)), .042), "claw", 0))
    c._cones("Jaw", "fangs", teeth, segs=6)

    # --- The lure: a stalk off the brow, and on its end a lamp that is not one
    k = Sculpt("dark")
    chain(k, [(0, 0, 0), (0, .3, -.03), (0, .58, -.2), (0, .72, -.46), (0, .7, -.7), (0, .6, -.84)], [.062, .046, .036, .03, .026, .03], "main", .03)
    for i, (y, z) in enumerate(((.16, 0.), (.45, -.11), (.66, -.33))):
        k.add(torus((0, y, z), .05 - .006 * i, .014, (12 + 26 * i, 0, 0)), "main", k=.01)
    c.sculpt("Stalk", "crown_stalk", k, .008, 800, max_cell=.014)
    c.balls("Stalk", "sac_lure", [((0, .45, -.88), (.125, .15, .125), "glow")], 16)
    m = Sculpt("dark")                                                                                    # the cap, and claws of skin round the light: a lantern's cage, near enough
    m.add(blob((0, .575, -.87), (.085, .05, .085)), "main")
    for i in range(6):
        a = math.radians(60 * i + 15); x, z = math.cos(a), math.sin(a)
        chain(m, [(.06 * x, .57, -.88 + .06 * z), (.145 * x, .49, -.88 + .145 * z), (.14 * x, .38, -.88 + .14 * z), (.03 * x, .24 - .06 * _rng(i, 2), -.88 + .03 * z)], [.02, .015, .012, .007], "main", .006)
    c.sculpt("Stalk", "crown_cap", m, .007, 800, max_cell=.01)

    # --- Fins it walks on: an elbow out of water, a hand of spines
    for i in range(2):
        J = f"Arm{i}"; s = side(c, J); a = Sculpt("main")
        a.add(limb((0, 0, 0), (.34 * s, .1, -.02), .16, .11))
        a.add(limb((.34 * s, .1, -.02), (.52 * s, -.24, -.14), .11, .085), k=.03)
        a.add(tip((.34 * s, .16, .0), (.4 * s, .34, .14), .05), "claw", k=.02)
        a.add(blob((.55 * s, -.32, -.17), (.13, .07, .13)), k=.03)
        c.sculpt(J, "arm", a, .01, 900); c.bend(f"Arm{i}", a, .03, {f"Arm{i}": ((0, 0, 0), (.34*s, .1, -.02)), f"Fore{i}": ((.34*s, .1, -.02), (.55*s, -.32, -.17))})
        _fan(c, J, "hand", (.55 * s, -.32, -.17), [(.55 * s + .5 * math.sin(math.radians(t)) * s, -.4, -.17 - .5 * math.cos(math.radians(t))) for t in (-28, 0, 28, 58, 90, 124)])
        J = f"Leg{i}"; s = side(c, J); a = Sculpt("main")
        a.add(limb((0, 0, 0), (.24 * s, -.02, .04), .12, .08)); a.add(limb((.24 * s, -.02, .04), (.34 * s, -.26, .0), .08, .055), k=.02)
        c.sculpt(J, "leg", a, .01, 420); c.bend(f"Leg{i}", a, .03, {f"Leg{i}": ((0, 0, 0), (.24*s, -.02, .04)), f"Shin{i}": ((.24*s, -.02, .04), (.34*s, -.26, 0))})
        _fan(c, J, "foot", (.35 * s, -.28, .0), [(.35 * s + .34 * math.sin(math.radians(t)) * s, -.34, -.34 * math.cos(math.radians(t))) for t in (10, 48, 86, 124)], .022)

    # --- Tail: an eel's, with a torn fan down each side so it reads from above
    t = Sculpt("main")
    t.add(limb((0, 0, -.05), (0, -.02, .62), .27, .17))
    for i in range(4):
        t.add(ball((0, .22 - .03 * i, .04 + .16 * i), .055), k=.04)
    c.sculpt("Tail0", "tail", t, .011, 900)
    for s in (1., -1.):
        _fan(c, "Tail0", f"side{int(s > 0)}", (.16 * s, -.02, .1), [(.5 * s, -.06, .1), (.54 * s, -.08, .3), (.46 * s, -.08, .5), (.3 * s, -.06, .64)], .02)
    t = Sculpt("main")
    t.add(limb((0, 0, -.03), (0, -.03, .5), .17, .06))
    c.sculpt("Tail1", "tail", t, .01, 500)
    _fan(c, "Tail1", "fluke", (0, -.03, .42), [(.5 * math.sin(math.radians(q)), -.03 + .1 * math.cos(math.radians(q * 2)), .42 + .56 * math.cos(math.radians(q))) for q in (-78, -52, -26, 0, 26, 52, 78)], .024, .22)
    c.paint_hide(TONES["wickgulper"])
