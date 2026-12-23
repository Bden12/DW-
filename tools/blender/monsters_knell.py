"""The Knellborn (step 427, docs/PLAN-knellborn.md): what grew round the four pieces of the great sky bell.

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space). `spun` turns a
profile round an axis (a bell); a part named "bellpiece" stays its own mesh, so the fight can break it off.
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
"""
import math

import numpy as np

from kit import Sculpt, Shape, _rot, ball, blob, cyl, limb, rbox, ribbon, tip, torus
from monsters import BONE, SHELL, chain, side
from monsters_wild import cs, eyes, sn, tup

V = np.array
BRONZE = (6, 3, 6)
TONES = {
    "tolmarrow": {"main": ((.34, .4, .36), BRONZE), "belly": ((.5, .42, .38), (14, 14, 14)), "dark": ((.42, .46, .5), SHELL),
                  "accent": ((.5, .42, .3), BRONZE), "metal": ((.42, .36, .3), (26, 6, 26)), "claw": BONE},
}


def spun(prof, base=(0, 0, 0), rot=(0, 0, 0)):
    """A closed outline [(radius, height), ...] spun round +Y at `base`, then turned by `rot`."""
    q = V(prof, float)
    a, b = q, np.roll(q, -1, axis=0)
    base = V(base, float)
    m = _rot(rot)

    def fn(p):
        l = (p - base) @ m
        s = np.stack([np.sqrt(l[:, 0]**2 + l[:, 2]**2), l[:, 1]], 1)
        d = np.full(len(p), 9e9)
        ins = np.zeros(len(p), bool)
        for i in range(len(a)):
            e = b[i] - a[i]
            w = s - a[i]
            t = np.clip((w @ e)/max(float(e @ e), 1e-12), 0, 1)
            d = np.minimum(d, ((w - t[:, None]*e)**2).sum(1))
            c = (a[i][1] > s[:, 1]) != (b[i][1] > s[:, 1])
            with np.errstate(divide="ignore", invalid="ignore"):
                x = a[i][0] + (s[:, 1] - a[i][1])*(e[0]/(e[1] if e[1] else 1e-12))
            ins ^= c & (s[:, 0] < x)
        return np.sqrt(d)*np.where(ins, -1., 1.)
    r = float(np.hypot(q[:, 0].max(), np.abs(q[:, 1]).max()))
    return Shape(fn, base - r, base + r)


def both(a, b):
    """Where the two shapes overlap."""
    return Shape(lambda p: np.maximum(a(p), b(p)), np.maximum(a.lo, b.lo), np.minimum(a.hi, b.hi))


def scaled(q, f):
    """The same shape, `f` times as large from the joint."""
    out = Shape(lambda p: q(p/f)*f, q.lo*f, q.hi*f)
    if hasattr(q, "cone"):
        a, b, r = q.cone
        out.cone = (a*f, b*f, r*f)
    return out


# The great bell's own outline (lip radius 1, 1.55 tall): every Knellborn wears a piece of this one.
BELL = [(.0, 1.5), (.2, 1.49), (.42, 1.4), (.57, 1.22), (.64, .98), (.7, .68), (.78, .4), (.9, .16), (1., .02), (.98, -.03), (.92, -.02),
        (.8, .12), (.68, .4), (.6, .68), (.54, .96), (.47, 1.16), (.34, 1.3), (.0, 1.38)]


def wall(h):
    """The bell's outer radius at height h."""
    o = BELL[1:9]
    return float(np.interp(h, [y for _, y in o][::-1], [r for r, _ in o][::-1]))


def tolmarrow(c):
    """A crab grown colossal inside a drowned bell: green bronze, a claw that has swallowed the clapper, the sea still in its cracks."""
    c.detail = .96
    for i in range(6):
        jn = f"Leg{i}"; s = side(c, jn); g = Sculpt("dark")
        g.add(limb((0, .02, 0), (.62*s, .2, 0), .115, .1)); g.add(limb((.62*s, .2, 0), (.86*s, -.26, .0), .098, .066), k=.03)
        g.add(limb((.86*s, -.25, 0), (.93*s, -.42, 0), .062, .04), k=.02)
        g.add(blob((.34*s, .17, 0), (.27, .075, .13), (0, 0, 17*s)), "belly", k=.012)
        g.add(blob((.77*s, .0, 0), (.075, .22, .105), (0, 0, 27*s)), "belly", k=.012)
        for k in range(3): g.add(tip(((.5 + .1*k)*s, .25 - .03*k, 0), ((.58 + .13*k)*s, .42 - .06*k, .02), .045), "claw", k=.012)
        g.add(tip((.92*s, -.38, 0), (.96*s, -.56, 0), .06), "claw", k=.006)
        c.sculpt(jn, "leg", g, .008, 620)
    at = (0, -.1, .1); lean = (-9, 0, 0); m = _rot(lean)                                 # the bell sits on it, tipped a little back

    def on(h, ang, out=.0):   # a point on the bell's wall: ang 0 = front, + = its right
        r = wall(h) + out
        return tup(V(at) + m @ V((sn(ang)*r, h, -cs(ang)*r)))
    bite = [ball(on(1.0, -40), .36), ball(on(.66, -62), .27), ball(on(1.26, -72), .24), ball(on(.8, -18), .2)]   # the piece that breaks off
    bell = spun(BELL, at, lean)
    b = Sculpt("main"); b.add(bell)
    for h, r in ((.2, .03), (.27, .018), (1.05, .024), (1.12, .015)): b.add(torus(tup(V(at) + m @ V((0, h, 0))), wall(h) + .004, r, lean), "accent", k=.008)
    b.add(torus(tup(V(at) + m @ V((0, .015, 0))), .97, .042, lean), "accent", k=.012)
    b.add(cyl(tup(V(at) + m @ V((0, 1.44, 0))), tup(V(at) + m @ V((0, 1.58, 0))), .16, .02), "accent", k=.02)
    for a in (0, 60, 120): b.add(torus(tup(V(at) + m @ V((0, 1.66, 0))), .12, .034, (90, a, 0)), "accent", k=.02)   # crown loops
    b.carve(blob(tup(V(at) + m @ V((0, .12, -.93))), (.52, .5, .42)), k=.02, slot="dark")   # the broken front it looks out of
    for (x, y) in ((-.46, .42), (.32, .56), (.52, .24), (-.12, .63), (-.55, .14)): b.carve(tip((x*.9, y - .12, -.8), (x*1.25, y + .16, -.72), .1), k=.01, slot="dark")
    for q in bite: b.carve(q, k=.008, slot="accent")
    for (h0, a0, h1, a1) in ((.5, 18, .92, 34), (.92, 34, 1.0, 62), (.92, 34, 1.3, 26), (.3, -100, .75, -118), (.75, -118, 1.0, -104), (.75, -118, .95, -146), (.35, 150, .8, 168), (.8, 168, 1.1, 150)):
        b.paint(limb(on(h0, a0), on(h1, a1), .03, .02), "glow")                         # the crack, and what still rings in it
    for k in range(9):                                                                    # a frieze of waves between the bands
        a = 60 + 27*k
        b.add(torus(on(.66, a, -.01), .07, .015, (90, -a, 0)), "accent", k=.006)
    for (h, a, r) in ((.42, 74, .075), (.34, 88, .055), (.5, 90, .05), (.3, -132, .07), (.4, -140, .05), (.86, 112, .05), (.24, 175, .07), (.33, 188, .05), (1.2, 130, .045)):   # barnacles
        o = V(on(h, a)); u = o - V(on(h, a, -.3)); u /= np.linalg.norm(u)
        b.add(cyl(tup(o - u*.03), tup(o + u*r*1.2), r, .02), "belly", k=.02); b.carve(ball(tup(o + u*r*1.35), r*.55), k=.008, slot="dark")
    for (h, a, sc) in ((1.02, 142, 1.), (.98, 100, .8), (.62, -160, .9)):                 # branching coral
        o = V(on(h, a)); u = o - V(on(h, a, -.3)); u /= np.linalg.norm(u)
        for (dx, dz, hh) in ((0, 0, .3), (.12, .04, .22), (-.1, .06, .24), (.02, -.12, .19)):
            e = o + u*hh*sc*.75 + V((dx*sc, hh*sc*.8, dz*sc)); chain(b, [tup(o), tup((o + e)/2 + V((dx*.3, .02, dz*.3))), tup(e)], [.045*sc, .035*sc, .028*sc], "belly", .015)
            b.add(ball(tup(e), .036*sc), "belly", k=.012)
    c.sculpt("Hips", "bell", b, .008, 9000)
    p = Sculpt("main")                                                                    # the plate over the bite, proud of the wall
    q = Shape(lambda x: np.min([s(x) for s in bite], axis=0) + .012, np.min([s.lo for s in bite], axis=0), np.max([s.hi for s in bite], axis=0))
    p.add(both(spun([(r + .028, y) for r, y in BELL], at, lean), q))
    p.add(both(torus(tup(V(at) + m @ V((0, 1.05, 0))), wall(1.05) + .03, .028, lean), q), "accent", k=.008)
    p.paint(limb(on(.66, -62, .03), on(1.0, -44, .03), .022), "glow"); p.paint(limb(on(1.0, -44, .03), on(1.22, -62, .03), .02), "glow"); p.paint(limb(on(1.0, -44, .03), on(.9, -20, .03), .018), "glow")
    c.sculpt("Hips", "bellpiece", p, .008, 1500)
    k = Sculpt("dark")                                                                    # the crab under it
    k.add(blob((0, .0, -.05), (.66, .2, .66))); k.add(blob((0, .2, .1), (.5, .3, .5)), k=.08)
    k.add(blob((0, .1, -.62), (.42, .15, .2), (-14, 0, 0)), "belly", k=.03)
    for s in (1., -1.):
        for j in range(3): k.add(tip(((.12 + .13*j)*s, .16, -.74), ((.15 + .17*j)*s, .26 - .03*j, -.92 + .05*j), .05), "claw", k=.012)
    c.sculpt("Hips", "crab", k, .012, 1700)
    w = Sculpt("metal")                                                                   # weed and a parted rope off the crown
    top = V(at) + m @ V((0, 1.66, 0))
    chain(w, [tup(top + V((.1, .03, 0))), tup(top + V((.26, -.02, .08))), on(1.2, 112, .05), on(.86, 128, .05), on(.55, 130, .07), on(.3, 126, .1)], [.034, .034, .034, .032, .03, .036], "metal", .02)
    for j in range(4): w.add(tip(on(.3, 126 + 2*j, .1), on(.1 + .02*j, 118 + 6*j, .12), .02), "metal", k=.006)
    for (h, a, ln) in ((.2, 40, .34), (.2, 58, .42), (.2, -84, .4), (.22, -110, .3), (.2, 160, .45), (.2, 200, .36)):
        o = V(on(h, a, .03)); f = V((sn(a), 0, -cs(a)))
        w.add(ribbon([tup(o), tup(o + f*.05 + V((0, -ln*.4, 0))), tup(o + f*.03 + V((.03, -ln, .02)))], (.045, .05, .012), tup(f), .013), "belly", k=.006)
    c.sculpt("Hips", "weed", w, .006, 1500, max_cell=.014)
    h = Sculpt("dark")
    h.add(blob((0, 0, .02), (.3, .15, .2))); h.add(blob((0, .09, -.06), (.33, .07, .16), (12, 0, 0)), "belly", k=.012)
    for j in range(5): h.add(tip(((j - 2)*.12, .12, -.14), ((j - 2)*.14, .19, -.3 + .03*abs(j - 2)), .042), "claw", k=.012)
    for s in (1., -1.):
        chain(h, [(.14*s, .05, -.1), (.19*s, .2, -.17), (.2*s, .34, -.2)], [.048, .038, .05], "dark", .02)
        h.add(blob((.2*s, .425, -.18), (.075, .036, .085), (16, 0, -12*s)), "belly", k=.01)   # a heavy lid
        for j in range(3): chain(h, [((.05 + .06*j)*s, -.05, -.16), ((.06 + .065*j)*s, -.18, -.26), ((.03 + .05*j)*s, -.29, -.24)], [.034, .027, .013], "belly", .008)
        chain(h, [(.1*s, .0, -.17), (.3*s, .1, -.36), (.52*s, .02, -.55)], [.015, .011, .005], "accent", .006)
    h.carve(blob((0, -.07, -.2), (.08, .055, .06)), k=.01, slot="pupil")
    h.carve(ball((.2, .385, -.215), .055), k=.01, slot="pupil", sym=True)
    c.sculpt("Head", "head", h, .006, 1900)
    eyes(c, "Head", [(.2, .385, -.217, .052)])
    a = Sculpt("belly")                                                                   # the great claw, closed round the clapper
    a.add(limb((0, 0, 0), (.16, .1, -.26), .16, .15), "dark"); a.add(blob((.1, .13, -.14), (.17, .1, .19), (0, -25, 0)), k=.012)
    a.add(blob((.16, .1, -.62), (.31, .27, .4), (0, 6, 0)), k=.05)
    for (y, r, z) in ((.02, .3, -.52), (.13, .31, -.6), (.24, .26, -.66)): a.add(blob((.17, y + .07, z), (r, .07, .3), (-8, 6, 0)), k=.01)
    a.add(limb((.3, .1, -.86), (.36, .06, -1.2), .15, .1), k=.05); a.add(tip((.36, .07, -1.18), (.18, .03, -1.4), .1), "claw", k=.03)
    a.add(limb((.03, .06, -.86), (-.08, .02, -1.14), .12, .085), k=.05); a.add(tip((-.08, .02, -1.12), (.06, -.01, -1.34), .085), "claw", k=.03)
    a.add(blob((.15, .03, -1.08), (.17, .17, .2)), "accent", k=.01)                       # the clapper's ball
    a.add(cyl((.16, .05, -.95), (.17, .22, -.7), .05, .01), "accent", k=.01)
    a.paint(torus((.15, .03, -1.08), .172, .016, (90, 0, 0)), "glow"); a.paint(torus((.15, .03, -1.08), .172, .013, (0, 0, 0)), "glow")
    for j in range(5): a.add(tip((.34 - .03*j, .3 - .015*abs(j - 2), -.42 - .1*j), (.4 - .02*j, .46 - .03*abs(j - 2), -.4 - .1*j), .05), "claw", k=.014)
    for (x, y, z, r) in ((.42, .2, -.5, .05), (.44, .1, -.62, .04), (-.1, .22, -.56, .045)):
        a.add(cyl((x, y, z), (x*1.12, y + .05, z), r, .015), "main", k=.015)
    for (p0, p1) in (((.02, .34, -.5), (.24, .36, -.78)), ((.1, .36, -.46), (.32, .34, -.66))): a.carve(limb(p0, p1, .013, .02), k=.012, slot="dark")
    big = Sculpt("belly")                                                                 # drawn at 1, worn at 1.25
    big.ops = [(kind, scaled(q, 1.25), slot, k*1.25) for kind, q, slot, k in a.ops]
    c.sculpt("Arm0", "claw", big, .009, 3600)
    n = Sculpt("dark")
    n.add(limb((0, 0, 0), (-.04, -.06, -.28), .1, .078)); n.add(blob((-.02, .02, -.15), (.09, .07, .15), (-14, 0, 0)), "belly", k=.01)
    n.add(blob((-.05, -.05, -.42), (.12, .105, .17)), "belly", k=.02)
    n.add(limb((.0, -.02, -.54), (.02, .0, -.68), .055, .038), "belly", k=.02); n.add(tip((.02, .0, -.67), (-.03, -.03, -.84), .038), "claw", k=.012)
    n.add(limb((-.1, -.09, -.54), (-.12, -.1, -.65), .044, .03), "belly", k=.02); n.add(tip((-.12, -.1, -.64), (-.06, -.08, -.8), .03), "claw", k=.01)
    for j in range(2): n.add(tip((-.1, .03, -.38 - .09*j), (-.17, .12, -.35 - .09*j), .034), "claw", k=.01)
    c.sculpt("Arm1", "pincer", n, .006, 900)
    c.paint_hide(TONES["tolmarrow"])
