"""The Lantern Deep's creatures (step 402, GDD 20). Same contract as monsters.py.

The Glimmerwick: a placid, wagon-sized burrowing beetle that lights the way. The game camera sees its back, so
the back is the character: two ridged wing cases hinged at their outer edge like a lantern's shutters, and
between them the lamp organ in a cage of ribs. A flared thorax hood, digging spades, big gentle eyes, and the
lampwright's harness (a strapped yoke, brass rings, moss panniers). Built open: the shutters swing in game.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, limb, rbox, tip, torus
from monsters import BONE, SHELL, chain, side

HIDE = ((.34, .3, .26), SHELL)
TONES = {"glimmerwick": {"main": ((.3, .34, .32), (7, 7, 7)), "belly": ((.46, .38, .32), (14, 14, 14)), "dark": HIDE,
                         "accent": ((.46, .38, .28), (12, 12, 12)), "metal": ((.42, .32, .22), (16, 16, 16)), "claw": BONE}}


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
        c.sculpt(j, "leg", g, .008, 620)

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
