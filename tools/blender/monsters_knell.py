"""The Knellborn (step 427, docs/PLAN-knellborn.md): what grew round the four pieces of the great sky bell.

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space). `spun` turns a
profile round an axis (a bell); a part named "bellpiece" stays its own mesh, so the fight can break it off.
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
"""
import math

import numpy as np

from kit import Sculpt, Shape, _rot, ball, blob, cyl, limb, rbox, ribbon, tip, torus
from monsters import BONE, FUR, SHELL, chain, side, splay_bend
from monsters_gloam import drip, jit, roots, shroom
from monsters_wild import cs, eyes, sn, tup

V = np.array
BRONZE = (6, 3, 6)
TONES = {
    "tolmarrow": {"main": ((.34, .4, .36), BRONZE), "belly": ((.5, .42, .38), (14, 14, 14)), "dark": ((.42, .46, .5), SHELL),
                  "accent": ((.5, .42, .3), BRONZE), "metal": ((.42, .36, .3), (26, 6, 26)), "claw": BONE},
    "bellwether": {"main": ((.5, .47, .38), FUR), "belly": ((.36, .29, .25), FUR), "dark": ((.2, .19, .17), FUR), "accent": ((.5, .44, .33), SHELL),
                   "metal": ((.44, .4, .24), BRONZE), "claw": BONE},
    "klaxon": {"main": ((.36, .35, .355), SHELL), "belly": ((.42, .41, .4), SHELL), "dark": ((.17, .175, .19), SHELL), "accent": ((.46, .3, .17), SHELL),
               "metal": ((.44, .4, .24), BRONZE), "claw": ((.52, .53, .54), SHELL)},
    "vesper": {"main": ((.2, .215, .37), FUR), "belly": ((.5, .47, .6), FUR), "dark": ((.095, .095, .17), FUR), "accent": ((.7, .75, .87), SHELL),
               "metal": ((.44, .4, .24), BRONZE), "claw": ((.9, .9, .91), SHELL)},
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
        c.sculpt(jn, "leg", g, .008, 620); splay_bend(c, i, g, (.62*s, .2, 0), (.95*s, -.55, 0))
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


def horn(g, s):
    """One great curled horn: up off the brow, back, down, forward and out, ridged all the way."""
    P, R = [], []
    for i in range(19):
        t = i/18; a = -35 + 480*t; r = .47*(1 - .5*t)
        P.append(V((s*(.14 + .98*t**.95), -.02 + r*cs(a), .02 + r*sn(a)))); R.append(.15*(1 - t)**.7*min(1., .7 + 4*t) + .016)
    chain(g, [tup(p) for p in P], R, "accent", .02)
    for i in range(1, 15):   # ridges
        u = P[i + 1] - P[i - 1]; u /= np.linalg.norm(u)
        g.add(cyl(tup(P[i] - u*.014), tup(P[i] + u*.014), R[i]*1.13, .01), "claw" if i % 4 == 0 else "accent", k=.012)


def bellwether(c):
    """The ram that led its flock down and never let it leave: wool gone to felt and root, ribs open on a cold light, the bell still yoked on its shoulders."""
    c.detail = 1.0

    def wool(g, n, at, R, seed, r=.1, y0=-.1, skip=None):   # matted locks over an ellipsoid
        for j in range(n):
            a = jit(j, seed)*360; h = y0 + jit(j, seed + 1)*(.99 - y0); w = math.sqrt(max(0, 1 - h*h))
            d = V((sn(a)*w, h, cs(a)*w)); p = V(at) + d*V(R)
            if skip and skip(p): continue
            q = r*(.75 + .6*jit(j, seed + 2))
            g.add(blob(tup(p), (q, q*.78, q*1.05), (0, a, 0)), k=.03)
            if j % 3 == 0: g.add(tip(tup(p), tup(p + V((d[0]*.12, -.2 - .1*jit(j, seed + 3), d[2]*.12))), q*.6), k=.04)
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(blob((.0, .04, .02), (.2, .33, .3))); g.add(limb((.02*s, -.14, -.06), (.03*s, -.36, .02), .16, .1), k=.06)
        g.add(limb((.03*s, -.34, .04), (.03*s, -.46, .13), .085, .066), "dark", k=.03); g.add(limb((.03*s, -.46, .13), (.03*s, -.72, .0), .066, .058), "dark", k=.02)
        g.add(tip((.03*s, -.44, .13), (.03*s, -.4, .28), .05), "claw", k=.01)
        for j in range(7): a = 51*j; g.add(tip((.02*s + sn(a)*.1, -.26, .0 + cs(a)*.12), (.03*s + sn(a)*.15, -.5 - .05*(j % 2), .03 + cs(a)*.17), .07), k=.03)
        for e in (1., -1.): g.add(tip((.03*s + .045*e, -.7, .03), (.03*s + .055*e, -.88, -.13), .1), "dark", k=.012)
        g.carve(rbox((0, -.96, 0), (.5, .1, .5), 0.), k=.005); c.sculpt(f"Leg{i}", "leg", g, .009, 1500); c.bend(f"Leg{i}", g, .03, {f"Leg{i}": ((0, .04, .02), (.03*s, -.45, .12)), f"Shin{i}": ((.03*s, -.47, .12), (.03*s, -.86, -.05))})
        s = side(c, f"Arm{i}"); a_ = Sculpt("main")
        a_.add(blob((.0, .0, .02), (.19, .32, .25))); a_.add(limb((0, -.16, .0), (.02*s, -.46, -.03), .14, .085), k=.06); a_.add(ball((.02*s, -.48, -.05), .088), "dark", k=.02)
        a_.add(limb((.02*s, -.48, -.03), (.02*s, -.88, .02), .068, .06), "dark", k=.02)
        for j in range(7): a = 51*j; a_.add(tip((.01*s + sn(a)*.09, -.28, cs(a)*.1), (.02*s + sn(a)*.14, -.52 - .05*(j % 2), cs(a)*.15), .07), k=.03)
        for e in (1., -1.): a_.add(tip((.02*s + .045*e, -.83, .03), (.02*s + .055*e, -1.03, -.13), .1), "dark", k=.012)
        a_.carve(rbox((0, -1.11, 0), (.5, .09, .5), 0.), k=.005); c.sculpt(f"Arm{i}", "arm", a_, .009, 1500); c.bend(f"Arm{i}", a_, .03, {f"Arm{i}": ((0, 0, 0), (.02*s, -.46, -.04)), f"Fore{i}": ((.02*s, -.5, -.04), (.02*s, -1., -.05))})
    b = Sculpt("main")
    b.add(blob((0, .06, .32), (.48, .47, .58))); b.add(blob((0, .16, -.34), (.54, .56, .54)), k=.12); b.add(blob((0, .5, -.34), (.4, .28, .4)), k=.1)
    b.add(limb((0, .3, -.6), (0, .4, -.92), .32, .22), "dark", k=.08)
    b.add(blob((0, -.22, .02), (.4, .24, .75)), "belly", k=.05)
    bare = lambda p: p[0] > .2 and -.3 < p[2] < .42 and p[1] < .42                   # its right flank is open
    wool(b, 44, (0, .16, -.34), (.55, .57, .52), 3, .12, -.2, bare); wool(b, 38, (0, .08, .34), (.49, .48, .56), 11, .115, -.25, bare); wool(b, 12, (0, .52, -.36), (.38, .28, .38), 23, .12, .1)
    b.carve(blob((.56, .06, .08), (.26, .31, .34)), k=.02, slot="dark"); b.add(blob((.26, .04, .08), (.12, .22, .27)), "glow", k=.01)
    for k in range(5):                                                                # ribs over the light
        z = -.2 + .135*k; chain(b, [(.36, .4, z), (.52, .22, z - .01), (.54, -.0, z + .01), (.42, -.24, z + .03)], [.042, .04, .036, .026], "claw", .012)
    for k in range(5): b.add(tip((0, .66 - .035*k**1.3, -.08 + .2*k), (0, .84 - .05*k, .0 + .22*k), .075), "claw", k=.02)   # the spine through the wool
    roots(b, [(-.44, .42, -.62), (-.56, .3, -.2), (-.46, .5, .2), (-.12, .6, .46), (.2, .46, .74)], [.06, .075, .07, .06, .03], 3, slots=("belly", "dark"))
    roots(b, [(.3, .74, -.62), (.1, .84, -.36), (-.26, .72, -.1), (-.5, .36, .1), (-.46, -.1, .3)], [.045, .06, .06, .05, .025], 3, slots=("belly", "dark"))
    for (p, r, h) in (((-.34, .62, -.34), .1, .12), ((-.24, .72, -.5), .07, .1), ((-.44, .5, -.12), .075, .1), ((.22, .5, .4), .09, .11), ((.1, .54, .56), .065, .09), ((.32, .42, .52), .06, .08)):
        shroom(b, p, r, h, (p[0]*.6, 1, p[2]*.2), "accent")
    for j in range(12): a = 30*j + 9; drip(b, (sn(a)*.42, -.18, cs(a)*.72), .22 + .16*jit(j, 5), .05, "belly" if j % 3 else "dark", (sn(a)*.05, 0, cs(a)*.05))
    c.sculpt("Hips", "body", b, .011, 7500)
    k, o = Sculpt("belly"), V((-.3, -.04, .38))                                       # the shepherd's crook, still in its back behind the bell, a lantern on it
    q = lambda *p: tup(V(p) + o)
    chain(k, [(-.14, .56, .24), q(-.2, 1.02, .16), q(-.27, 1.36, .26)], [.042, .04, .038], "belly", .01)
    chain(k, [q(-.27 - .13 + .13*cs(a), 1.36 + .15*sn(a), .26 + .05*sn(a)) for a in range(0, 226, 45)], [.038, .037, .036, .034, .03, .024], "belly", .01)
    k.add(limb(q(-.5, 1.3, .24), q(-.5, 1.12, .24), .008, .008), "dark", k=.004); k.add(rbox(q(-.5, 1.03, .24), (.062, .085, .062), .012), "metal", k=.004)
    for a in range(4): k.carve(rbox(q(-.5 + .06*sn(90*a), 1.03, .24 + .06*cs(90*a)), (.036, .058, .036), .004), k=.004, slot="dark")
    k.add(ball(q(-.5, 1.02, .24), .042), "glow", k=.002); k.add(tip(q(-.5, 1.1, .24), q(-.5, 1.18, .24), .07), "metal", k=.004)
    c.sculpt("Hips", "crook", k, .006, 1100, max_cell=.01)
    at, lean = (0, 1.02, -.2), (-6, 0, 0); m = _rot(lean); F = .5                   # the bell, high on its shoulders where the camera sees it from every side (step 653)
    big = Shape(lambda p: spun(BELL)(((p - V(at)) @ m)/F)*F, V(at) - 1.1, V(at) + 1.1)
    on = lambda h, a, out=0.: tup(V(at) + m @ (V((sn(a)*(wall(h) + out), h, -cs(a)*(wall(h) + out)))*F))
    bite = [ball(on(.12, 48), .15), ball(on(.42, 62), .1), ball(on(.05, 82), .12)]
    p = Sculpt("metal"); p.add(big)
    for h, r in ((.2, .02), (.29, .012), (1.05, .017)): p.add(torus(tup(V(at) + m @ V((0, h*F, 0))), wall(h)*F + .003, r, lean), "metal", k=.006)
    p.add(torus(tup(V(at) + m @ V((0, .01, 0))), .97*F, .03, lean), "metal", k=.01)
    for a in (0, 90): p.add(torus(tup(V(at) + m @ V((0, 1.6*F, 0))), .085, .026, (90, a, 0)), "metal", k=.012)
    for q in bite: p.carve(q, k=.006, slot="dark")
    for (h0, a0, h1, a1) in ((.12, 38, .5, 22), (.5, 22, .78, 34), (.5, 22, .92, 4), (.2, -34, .6, -46), (.6, -46, .95, -30)): p.paint(limb(on(h0, a0), on(h1, a1), .021, .014), "glow")
    for k_ in range(9): a = -72 + 18*k_; p.add(torus(on(.62, a, -.01), .036, .01, (90, -a, 0)), "metal", k=.004)
    p.add(limb(tup(V(at) + m @ V((0, .7*F, 0))), tup(V(at) + m @ V((0, .05*F, 0))), .025, .03), "dark", k=.004); p.add(ball(tup(V(at) + m @ V((0, -.02, 0))), .11), "dark", k=.02)
    c.sculpt("Hips", "bellpiece", p, .0085, 5200)
    w, top = Sculpt("belly"), at[1] + 1.58*F                                          # the yoke that carries it: stays, empty, when the bell breaks
    for s in (1., -1.):
        w.add(limb((.46*s, .46, -.24), (.6*s, top, at[2] - .07), .07, .055))
        w.add(limb((.5*s, .7, -.28), (.34*s, .6, .12), .045, .04), k=.02)             # a brace back to the spine
        w.add(torus((.6*s, top, at[2] - .07), .07, .028, (0, 0, 90)), "dark", k=.008)  # lashed
        w.add(torus((.51*s, .85, -.26), .075, .026, (0, 0, -12*s)), "dark", k=.008)
    w.add(limb((-.76, top, at[2] - .07), (.76, top, at[2] - .07), .065, .065), k=.02)
    c.sculpt("Hips", "yoke", w, .008, 1100)
    y = Sculpt("belly")                                                               # its collar: rope and wood, too tight for years
    y.add(torus((0, .22, -.78), .36, .075, (62, 0, 0)), "belly"); y.add(torus((0, .22, -.78), .39, .034, (62, 0, 0)), "dark", k=.02)
    for a in range(0, 360, 45): y.add(tip((sn(a)*.38, .22 + cs(a)*.18, -.8 + cs(a)*.33), (sn(a)*.5, .22 + cs(a)*.26, -.84 + cs(a)*.42), .035), "claw", k=.008)
    c.sculpt("Hips", "collar", y, .008, 1000)
    h = Sculpt("dark")
    h.add(blob((0, .02, .0), (.24, .23, .26))); h.add(limb((0, .02, -.14), (0, -.16, -.5), .19, .115), k=.05); h.add(blob((0, -.18, -.52), (.115, .095, .1)), "belly", k=.03)
    h.add(limb((0, -.1, -.1), (0, -.24, -.42), .12, .07), "belly", k=.03)
    h.add(ribbon([(0, .24, -.06), (0, .17, -.24), (0, .02, -.42), (0, -.08, -.56)], (.13, .13, .085, .06), (0, 1, -.75), .035), "claw", k=.012)   # the face worn to bone
    h.carve(blob((0, -.205, -.52), (.12, .013, .13), (-22, 0, 0)), k=.008, slot="pupil"); h.carve(ball((.045, -.1, -.61), .024), k=.01, slot="pupil", sym=True)
    for s in (1., -1.):
        h.add(blob((.16*s, .11, -.22), (.085, .042, .09), (18, -14*s, -26*s)), "claw", k=.014)                                                     # a heavy brow
        h.add(ribbon([(.2*s, .0, .04), (.4*s, -.1, .02), (.52*s, -.26, .0)], (.05, .075, .012), (0, .5, -1), .02), "main", k=.012)
        for j in range(3): h.add(tip((.05*s*j, -.27, -.4 + .05*j), (.05*s*j, -.44 + .04*j, -.36 + .06*j), .035), "main", k=.012)                       # beard
    h.carve(ball((.175, .035, -.27), .062), k=.012, slot="pupil", sym=True)
    for j in range(7): a = -90 + 30*j; h.add(blob((sn(a)*.15, .22 + .05*cs(a), .02 + .05*(j % 2)), (.09, .075, .09)), "main", k=.03)                   # forelock
    c.sculpt("Head", "head", h, .0075, 3000); eyes(c, "Head", [(.172, .035, -.275, .042)])
    n = Sculpt("accent")
    for s in (1., -1.): horn(n, s)
    c.sculpt("Head", "horns", n, .008, 4200)
    t = Sculpt("main"); t.add(blob((0, -.06, .04), (.12, .2, .12))); [t.add(tip((sn(72*j)*.06, -.1, .05 + cs(72*j)*.05), (sn(72*j)*.09, -.36 - .05*(j % 2), .08 + cs(72*j)*.08), .06), k=.03) for j in range(5)]
    c.sculpt("Tail0", "tail", t, .009, 400)
    c.paint_hide(TONES["bellwether"])


def rivets(c, joint, pts, r=.024, slot="claw"):
    """Rivet heads as six-sided balls (a sculpted one costs ten times as much and crumbles)."""
    c.balls(joint, "rivets", [(tup(V(p, float)), (r, r, r), slot) for p in pts], 6)


def hose(g, pts, r, slot="dark"):
    """A ribbed hose sagging through pts."""
    chain(g, pts, [r]*len(pts), slot, .01)
    for a, b in zip(pts, pts[1:]):
        a, b = V(a, float), V(b, float); u = (b - a)/np.linalg.norm(b - a); n = max(1, int(np.linalg.norm(b - a)/(r*3)))
        for i in range(n): m = a + (b - a)*(i + .5)/n; g.add(cyl(tup(m - u*r*.4), tup(m + u*r*.4), r*1.3, r*.3), slot, k=.004)


def flare(base, to, r0, r1, wall=.02):
    """A horn's bell mouth from `base` out to `to`."""
    b, t = V(base, float), V(to, float); L = float(np.linalg.norm(t - b)); u = (t - b)/L
    prof = [(r0 + (r1 - r0)*q**2.4, L*q) for q in np.linspace(0, 1, 8)]
    return spun(prof + [(max(r - wall, .004), y) for r, y in reversed(prof)], base, (math.degrees(math.atan2(math.hypot(u[0], u[2]), u[1])), math.degrees(math.atan2(u[0], u[2])), 0))


def klaxon(c):
    """An iron scorpion the works built to strike bells: rolled plate and rivets, siren horns at its brow, shears for hands, and a sledge for a sting."""
    c.detail = .78
    for i in range(6):   # girder legs on pistons, the feet spiked into the deck
        s = side(c, f"Leg{i}"); g = Sculpt("main"); f = (-.13, 0., .15)[i//2]
        g.add(ball((0, .02, 0), .15), "dark"); g.add(cyl((0, .02, -.1), (0, .02, .1), .11, .02), "belly", k=.01)
        g.add(rbox((.25*s, .17, f*.4), (.27, .085, .075), .02, (0, -f*55*s, 30*s)), k=.02); g.add(rbox((.25*s, .17, f*.4), (.2, .03, .092), .01, (0, -f*55*s, 30*s)), "accent", k=.006)
        kn = V((.5*s, .27, f)); g.add(cyl(tup(kn - V((0, 0, .1))), tup(kn + V((0, 0, .1))), .098, .02), "dark", k=.012); g.add(cyl(tup(kn - V((0, 0, .118))), tup(kn + V((0, 0, .118))), .05, .01), "belly", k=.006)
        g.add(tip(tup(kn + V((0, .04, 0))), tup(kn + V((.1*s, .2, 0))), .07), "dark", k=.02)
        ft = V((.72*s, -.57, f*1.7)); mid = kn*.45 + ft*.55
        g.add(limb(tup(kn), tup(mid), .075, .062), k=.02); g.add(limb(tup(mid), tup(ft*.97 + kn*.03 + V((0, .05, 0))), .056, .044), "belly", k=.008); g.add(cyl(tup(mid*1.04 - kn*.04), tup(mid*.93 + kn*.07), .076, .014), "accent", k=.008)
        g.add(tip(tup(ft + V((0, .13, 0))), tup(ft + V((.05*s, -.03, 0))), .085), "dark", k=.014)
        g.add(limb((.2*s, .02, f*.4), tup(kn*.62 + ft*.38 + V((-.05*s, 0, 0))), .036, .03), "belly", k=.006)
        c.sculpt(f"Leg{i}", "leg", g, .0085, 740); splay_bend(c, i, g, tup(kn), (.75*s, -.6, f*1.7))
    b = Sculpt("main")
    b.add(blob((0, .0, .05), (.56, .25, .86))); b.add(blob((0, .04, -.5), (.56, .23, .42)), k=.08)
    b.add(blob((0, -.17, .0), (.42, .14, .8)), "belly", k=.04)
    rv = []
    for k in range(5):   # rolled plates lapping back over one another
        z = -.62 + .33*k; w = (.56, .635, .65, .59, .46)[k]; h = (.24, .275, .27, .245, .2)[k]
        q = both(blob((0, .03, z), (w, h + .03, .4)), rbox((0, .22, z + .02), (.8, .3, .165), .012, (-7, 0, 0)))
        b.add(q, k=.008)
        b.paint(both(q, rbox((0, .22, z + .155), (.8, .4, .036), 0.)), "accent")
        rv += [(sn(a)*w*.99, .03 + cs(a)*(h + .03), z + .05) for a in (-66, -46, 46, 66)]
    for s in (1., -1.):
        b.add(limb((.6*s, .0, -.62), (.57*s, -.02, .66), .05, .045), "dark", k=.012)                      # a bus bar down each flank
        for k in range(5): b.add(cyl((.61*s, 0, -.5 + .25*k), (.61*s, 0, -.42 + .25*k), .066, .012), "accent", k=.006)
        hose(b, [(.3*s, .24, .5), (.46*s, .36, .38), (.5*s, .24, .16)], .034)
        for k in range(3): b.add(cyl((.26*s + .09*k*s, .2, .72 - .06*k), (.3*s + .1*k*s, .42 - .05*k, .84 - .05*k), .044, .008), "accent", k=.008); b.carve(cyl((.29*s + .1*k*s, .37 - .05*k, .82 - .05*k), (.31*s + .1*k*s, .46 - .05*k, .86 - .05*k), .03, .004), k=.004, slot="pupil")   # exhausts
    b.add(cyl((0, .1, .6), (0, .13, .84), .2, .03), "dark", k=.03)                                         # the tail's socket
    b.carve(rbox((0, -.31, 0), (.2, .06, .5), .01), k=.01, slot="glow")
    c.sculpt("Hips", "body", b, .0105, 2750); rivets(c, "Hips", rv)
    F, at, lean = .5, (0, .3, .1), (5, 0, 0); m = _rot(lean)
    big = Shape(lambda p: spun(BELL)(((p - V(at)) @ m)/F)*F, V(at) - 1.0, V(at) + 1.0)
    on = lambda h, a, out=0.: tup(V(at) + m @ (V((sn(a)*(wall(h) + out), h, -cs(a)*(wall(h) + out)))*F))
    bite = [ball(on(.1, -58), .13), ball(on(.34, -74), .09), ball(on(.06, -92), .1)]
    p = Sculpt("metal"); p.add(big)
    for h, r in ((.2, .017), (.29, .01), (1.05, .014)): p.add(torus(tup(V(at) + m @ V((0, h*F, 0))), wall(h)*F + .002, r, lean), "metal", k=.005)
    p.add(torus(tup(V(at) + m @ V((0, .01, 0))), .97*F, .025, lean), "metal", k=.008)
    for q in bite: p.carve(q, k=.006, slot="dark")
    for (h0, a0, h1, a1) in ((.12, 24, .5, 8), (.5, 8, .85, 26), (.5, 8, .95, -14), (.2, 128, .6, 142), (.6, 142, 1.0, 120), (.25, -130, .7, -146)): p.paint(limb(on(h0, a0), on(h1, a1), .03, .02), "glow")
    for k in range(12): a = 30*k; p.add(torus(on(.68, a, -.01), .046, .012, (90, -a, 0)), "metal", k=.006)
    p.add(cyl(tup(V(at) + m @ V((0, 1.42*F, 0))), tup(V(at) + m @ V((0, 1.62*F, 0))), .15, .014), "belly", k=.012)   # an anvil cap where the sledge falls
    c.sculpt("Hips", "bellpiece", p, .008, 2450)
    y = Sculpt("dark")                                                                    # the cradle it is bolted into
    y.add(torus((0, .27, .1), .54, .036, (5, 0, 0))); y.add(torus((0, .27, .1), .555, .022, (5, 0, 0)), "accent", k=.01)
    for a in (45, 135, 225, 315):
        o = V((sn(a)*.54, .27, .1 - cs(a)*.54)); y.add(limb(tup(o), tup(o*V((1.06, 1, 1.02)) + V((0, -.13, 0))), .05, .06), k=.012)
        y.add(rbox(tup(o + V((0, .06, 0))), (.05, .075, .05), .012, (0, -a, 0)), "belly", k=.01)
        w = V(on(.72, a, .03)); y.add(limb(tup(o + V((0, .1, 0))), tup(w), .024, .02), "accent", k=.008)
    c.sculpt("Hips", "cradle", y, .008, 1100)
    rv = []
    h = Sculpt("main")
    h.add(blob((0, .0, -.03), (.33, .17, .28))); h.add(rbox((0, .08, -.12), (.3, .055, .22), .03, (10, 0, 0)), k=.02)     # a visor of plate
    h.paint(rbox((0, .1, -.32), (.4, .1, .024), 0., (10, 0, 0)), "accent")
    h.carve(rbox((0, -.02, -.31), (.235, .042, .1), .01), k=.008, slot="pupil")                                         # the slot it looks out of
    for x in (-.085, 0, .085): h.add(rbox((x, -.115, -.245), (.022, .06, .035), .006), "belly", k=.004)                    # a grille
    h.add(blob((0, -.11, -.16), (.2, .07, .13)), "dark", k=.012)
    for s in (1., -1.):
        chain(h, [(.12*s, -.08, -.22), (.17*s, -.16, -.4), (.08*s, -.21, -.52)], [.06, .046, .018], "claw", .012)          # shears for jaws
        h.add(cyl((.17*s, -.2, -.36), (.17*s, -.1, -.38), .04, .008), "dark", k=.006)
        h.add(limb((.15*s, .1, .0), (.2*s, .27, .03), .06, .055), "dark", k=.012)                                        # the klaxons: horns out of its brow
        h.add(ball((.2*s, .27, .03), .072), "dark", k=.012)
        n = Sculpt("accent"); n.add(flare((.2*s, .27, .02), (.29*s, .35, -.36), .055, .185, .03)); n.add(torus((.29*s, .35, -.355), .175, .021, (90 - 11, -14*s, 0)), k=.006)
        n.add(ball((.245*s, .31, -.17), .05), "glow", k=.002); c.sculpt("Head", f"horn{s:.0f}", n, .009, 900, max_cell=.012)
        rv += [(.25*s, .135, -.06), (.23*s, .125, -.2), (.09*s, .155, -.08)]
    rivets(c, "Head", rv, .02); c.sculpt("Head", "head", h, .0068, 2100); eyes(c, "Head", [(.12, -.018, -.262, .046)])
    for i in range(2):   # riveted shears
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(ball((0, 0, 0), .15), "dark"); a.add(limb((0, .0, 0), (.24*s, .05, -.3), .115, .1), k=.02); a.add(cyl((.09*s, .02, -.11), (.15*s, .03, -.19), .135, .015), "accent", k=.008)
        a.add(cyl((.25*s, -.08, -.32), (.25*s, .18, -.32), .12, .02), "dark", k=.012); a.add(cyl((.25*s, -.1, -.32), (.25*s, .2, -.32), .06, .01), "belly", k=.006)
        a.add(limb((.02*s, .12, -.05), (.24*s, .13, -.52), .038, .036), "belly", k=.006); a.add(cyl((.06*s, .122, -.13), (.16*s, .127, -.34), .046, .01), "dark", k=.006)       # a ram over the elbow
        a.add(blob((.25*s, .03, -.66), (.25, .16, .3), (0, 8*s, 0)), k=.03); a.add(rbox((.25*s, .12, -.64), (.17, .065, .2), .03, (6, 8*s, 0)), k=.02)
        a.paint(rbox((.25*s, .1, -.8), (.4, .3, .036), 0., (0, 8*s, 0)), "accent")
        rivets(c, f"Arm{i}", [(.25*s + x, .19 - abs(x)*.12, z) for x in (-.12, .12) for z in (-.56, -.72)])
        chain(a, [(.38*s, .03, -.78), (.46*s, .03, -1.0), (.4*s, .02, -1.22), (.24*s, .0, -1.4)], [.13, .11, .08, .03], None, .025)                                  # the outer jaw
        chain(a, [(.1*s, .02, -.8), (.04*s, .01, -.98), (.08*s, .0, -1.14), (.17*s, .0, -1.27)], [.1, .08, .06, .025], "dark", .02)                                  # the inner one
        chain(a, [(.34*s, .02, -.9), (.36*s, .02, -1.02), (.31*s, .01, -1.2), (.21*s, .0, -1.35)], [.03, .034, .03, .014], "claw", .008)                               # its worn edge
        for j in range(4): a.add(tip(((.35 - .025*j)*s, .02, -.93 - .09*j), ((.24 - .012*j)*s, .015, -.95 - .085*j), .034), "claw", k=.006); a.add(tip(((.06 + .015*j)*s, .01, -.93 - .075*j), ((.15 + .01*j)*s, .01, -.94 - .075*j), .028), "claw", k=.006)
        c.sculpt(f"Arm{i}", "shears", a, .0085, 2100)
    J = [V((0, .58, .55)), V((0, .75, -.05)), V((0, .5, -.6)), V((0, .0, -.8))]
    for i, r in enumerate((.2, .185, .165, .14)):   # the tail: four drums on hinges, hoses down its back
        e = J[i]; L = float(np.linalg.norm(e)); u = e/L; back = V((0, -u[2], u[1])); back = back if back[2] > 0 or i == 3 else -back
        if i == 3: back = V((0, 1., 0))
        t = Sculpt("main"); P = lambda q, o=0.: tup(u*q*L + back*o)
        t.add(cyl((-r*1.05, 0, 0), (r*1.05, 0, 0), r*.86, .02), "dark"); t.add(cyl((-r*1.2, 0, 0), (r*1.2, 0, 0), r*.42, .012), "belly", k=.008)
        t.add(limb((0, 0, 0), P(.86 if i < 3 else .8), r*.62, r*.56), "dark", k=.02)
        for q in (((.2, .5), (.54, .84)) if i < 3 else ((.18, .42),)): t.add(cyl(P(q[0]), P(q[1]), r*.98, .03), k=.012); t.add(cyl(P(q[1] - .06), P(q[1] + .005), r*1.05, .01), "accent", k=.006)
        for s in (1., -1.): t.add(limb(tup(V((r*.7*s, 0, 0)) + u*.1*L + back*r*.6), tup(V((r*.6*s, 0, 0)) + u*.88*L + back*r*.55), .034, .03), "belly", k=.005)
        if i < 3:
            hose(t, [P(.1, r*.9), P(.5, r*1.45), P(.92, r*.85)], .03)
            t.add(tip(P(.34, r*.9), tup(u*.42*L + back*(r + .17)), .07), "dark", k=.02)
            t.add(cyl(P(.49), P(.55), r*.9, .004), "glow", k=.002)
        if i == 3:   # the sledge, hooked over like a sting: its face is flat when the tail is down
            o = e; ax = _rot((40, 0, 0)) @ V((0, 1., 0)); ax = ax if ax[1] < 0 else -ax
            if ax[2] > 0: ax = V((0, ax[1], -ax[2]))
            rot = (-math.degrees(math.atan2(-ax[2], -ax[1])), 0, 0)
            rot = min(((x, 0, 0) for x in (rot[0], -rot[0])), key=lambda q: -abs(float((_rot(q) @ V((0, 1., 0))) @ ax)))
            t.add(rbox(tup(o), (.235, .27, .235), .035, rot), "dark", k=.02)
            t.add(rbox(tup(o + ax*.3), (.275, .1, .275), .03, rot), "claw", k=.02); t.add(rbox(tup(o - ax*.29), (.2, .075, .2), .03, rot), "main", k=.02)
            t.add(rbox(tup(o), (.25, .06, .25), .02, rot), "accent", k=.01); t.add(cyl(tup(o - ax*.33), tup(o - ax*.46), .1, .02), "belly", k=.012)
            t.add(rbox(tup(o + ax*.165), (.243, .026, .243), .008, rot), "glow", k=.002); t.add(rbox(tup(o - ax*.165), (.243, .022, .243), .008, rot), "glow", k=.002)
            for (x, z) in ((.2, .1), (-.24, -.05), (.05, -.25), (-.1, .24)): t.carve(ball(tup(o + ax*.4 + V((x, 0, 0)) + _rot(rot) @ V((0, 0, z))), .05), k=.012, slot="dark")   # chipped
        c.sculpt(f"Tail{i}", "tail", t, .0085, 740 if i < 3 else 1400)
    c.paint_hide(TONES["klaxon"])


def sail(outline, height, thick):
    """A skin stretched over `outline` [(x, z), ...] (seen from above), lying at y = height(x, z)."""
    q = V(outline, float); a, b = q, np.roll(q, -1, axis=0)

    def fn(p):
        s = p[:, [0, 2]]; d = np.full(len(p), 9e9); ins = np.zeros(len(p), bool)
        for i in range(len(a)):
            e = b[i] - a[i]; w = s - a[i]; t = np.clip((w @ e)/max(float(e @ e), 1e-12), 0, 1)
            d = np.minimum(d, ((w - t[:, None]*e)**2).sum(1)); c = (a[i][1] > s[:, 1]) != (b[i][1] > s[:, 1])
            with np.errstate(divide="ignore", invalid="ignore"): x = a[i][0] + (s[:, 1] - a[i][1])*(e[0]/(e[1] if e[1] else 1e-12))
            ins ^= c & (s[:, 0] < x)
        y, h = height(p[:, 0], p[:, 2]), .004
        slope = np.sqrt(1 + ((height(p[:, 0] + h, p[:, 2]) - y)/h)**2 + ((height(p[:, 0], p[:, 2] + h) - y)/h)**2)
        return np.maximum((np.abs(p[:, 1] - y) - thick)/slope, np.sqrt(d)*np.where(ins, -1., 1.))
    ys = [float(height(V([x]), V([z]))[0]) for x, z in outline] + [float(height(V([x]), V([.08]))[0]) for x, _ in outline]
    return Shape(fn, (q[:, 0].min(), min(ys) - .05, q[:, 1].min()), (q[:, 0].max(), max(ys) + .05, q[:, 1].max()))


def panel(w, s, pts, surf):
    """A moon-silver panel painted on the top face alone of a wing lying at `surf(x, z)` (step 652)."""
    q = sail(pts, lambda x, z: surf(x, z) + .03, .03); w.paint(q if s > 0 else q.mirror(), "claw")


def vesper(c):
    """A great night bat that sleeps under its piece of the sky bell: broken bronze for a cowl, and wings cupped and banded so that shut they are the
    rest of the bell. Moon-silver panels on the wings' tops in a night-blue frame (step 652: blue on a blue floor, it melted into it), starlit seams on the frame."""
    c.detail = .85
    b = Sculpt("main")
    b.add(limb((0, .3, .02), (0, -.22, .04), .27, .19)); b.add(blob((0, .22, -.1), (.27, .25, .2)), k=.08)     # a deep keeled chest
    b.paint(blob((0, .02, -.24), (.2, .5, .16)), "belly")
    for r in range(4):                                                                                          # ragged fur, in tiers down to the hips
        for k in range(13):
            a = 360*(k + .5*(r % 2))/13; R = (.27, .27, .24, .2)[r]; y = (.34, .14, -.05, -.22)[r]; o = V((sn(a), 0, -cs(a)))
            L = .2 + .05*jit(k, r)
            b.add(ribbon([o*R*.8 + V((0, y, .02)), o*(R + .035) + V((0, y - L*.55, .02)), o*(R + .05) + V((0, y - L*1.15, .02))], (.05, .055, .008), tup(o + V((0, .3, 0))), .018), "belly" if abs(a - 360*(a > 180)) < 45 else ("main" if (k + r) % 3 else "dark"), k=.014)
    for k in range(15):                                                                                         # a pale ruff at the throat
        a = -140 + 20*k; o = V((sn(a), .1, -cs(a)))
        b.add(ribbon([o*.12 + V((0, .43, -.1)), o*.24 + V((0, .4, -.1)), o*.31 + V((0, .27 - .05*(k % 2), -.1))], (.05, .06, .01), tup(o + V((0, .8, 0))), .018), "accent" if k % 2 else "belly", k=.012)
    c.sculpt("Hips", "body", b, .0085, 4200)
    # --- the bell, worn as a cowl: its mouth down, its front bitten out where the head comes through, an arch each side for a wing
    F, at, lean = .46, (0, .13, .13), (-10, 0, 0); m = _rot(lean)
    big = Shape(lambda p: spun(BELL)(((p - V(at)) @ m)/F)*F, V(at) - 1.0, V(at) + 1.0)
    on = lambda h, a, out=0.: tup(V(at) + m @ (V((sn(a)*(wall(h) + out), h, -cs(a)*(wall(h) + out)))*F))
    p = Sculpt("metal"); p.add(big)
    for h, r in ((.2, .016), (.29, .009), (1.05, .013)): p.add(torus(tup(V(at) + m @ V((0, h*F, 0))), wall(h)*F + .002, r, lean), "metal", k=.005)
    p.add(torus(tup(V(at) + m @ V((0, .01, 0))), .97*F, .024, lean), "metal", k=.008)
    for k in range(12): a = 30*k + 15; p.add(torus(on(.68, a, -.01), .044, .011, (90, -a, 0)), "metal", k=.006)
    p.add(torus(tup(V(at) + m @ V((0, 1.58*F, 0))), .07, .026, (90, 30, 0)), "metal", k=.01)                    # its crown loop: it hung by this
    for q in (ball(on(.15, 0), .3), ball(on(.55, 0), .25), ball(on(.95, 8), .17), ball(on(1.12, -24), .1), ball(on(.1, 46), .15), ball(on(.05, -50), .17), ball(on(.42, -40), .09)): p.carve(q, k=.006, slot="dark")
    for s in (1., -1.): p.carve(limb((.2*s, .36, .04), (.7*s, .28, .04), .16, .2), k=.01, slot="dark"); p.carve(limb((.2*s, .2, .04), (.7*s, .0, .04), .15, .18), k=.01, slot="dark")
    for (h0, a0, h1, a1) in ((.12, 160, .55, 176), (.55, 176, .95, 158), (.55, 176, .8, 196), (1.0, 60, 1.25, 86), (1.0, -80, 1.2, -110), (.2, 214, .62, 226)): p.paint(limb(on(h0, a0), on(h1, a1), .034, .026), "glow")
    c.sculpt("Hips", "bellpiece", p, .0075, 3300)
    # --- the head: a short snarling muzzle, a leaf nose, ears as tall again as the skull
    h = Sculpt("main")
    h.add(blob((0, .02, .0), (.2, .18, .19))); h.add(blob((0, -.05, -.16), (.115, .085, .13)), "belly", k=.05); h.add(blob((0, .1, -.08), (.17, .07, .12)), k=.04)
    h.carve(blob((0, -.12, -.2), (.085, .035, .13), (12, 0, 0)), k=.012, slot="pupil"); h.add(blob((0, -.155, -.15), (.085, .032, .12), (14, 0, 0)), "dark", k=.015)
    h.add(ribbon([(0, -.03, -.29), (0, .06, -.285), (0, .16, -.235)], (.05, .042, .006), (0, .25, -1), .014), "accent", k=.008)                       # the nose leaf
    for s in (1., -1.):
        h.add(blob((.045*s, -.035, -.29), (.024, .018, .02)), "dark", k=.008)
        h.add(tip((.052*s, -.085, -.275), (.056*s, -.2, -.27), .024), "claw", k=.004); h.add(tip((.03*s, -.15, -.245), (.034*s, -.08, -.255), .014), "claw", k=.004)
        for k in range(3): h.add(tip((.07*s, -.085, -.24 + .045*k), (.074*s, -.13, -.235 + .045*k), .012), "claw", k=.004)
        h.add(ribbon([(.13*s, .13, .02), (.24*s, .36, .05), (.27*s, .62, .1), (.24*s, .82, .15)], (.085, .125, .085, .008), (.25*s, .12, -1), .022), k=.02)         # ears
        h.paint(ribbon([(.14*s, .18, -.03), (.235*s, .38, -.01), (.26*s, .6, .05), (.243*s, .72, .1)], (.045, .08, .05, .006), (.25*s, .12, -1), .03), "belly")
        for k in range(3): h.add(limb((.2*s, .26 + .12*k, .0 + .03*k), (.29*s + .01*k*s, .31 + .12*k, .02 + .03*k), .009, .006), "accent", k=.005)
        h.add(ribbon([(.16*s, .03, -.06), (.25*s, -.02, .02), (.33*s, -.1, .1)], (.05, .055, .008), (1*s, 0, -.5), .016), k=.015)       # cheek fur
        h.add(limb((.05*s, .12, -.16), (.17*s, .15, -.09), .03, .024), "dark", k=.018)                                                                   # brow
    c.sculpt("Head", "head", h, .0068, 3300); eyes(c, "Head", [(.105, .055, -.145, .052)], (.2, .7))
    # --- wings: a skin cupped front and back over four pale fingers. The bands run across it, so that shut they go round
    IN = lambda x, z: -((.06 + .24*np.clip(x, 0, 1))*((z - .08)/.55)**2)*(1.) + .03*np.sin(np.clip(x, 0, 1)*math.pi)
    OUT = lambda x, z: -((.3 + .14*np.clip(x, 0, 1))*((z - .08)/.55)**2)
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main"); f = lambda x, z: tup((x*s, float(IN(V([x]), V([z]))[0]), z))
        ln = [(-.04, -.12), (.2, -.33), (.45, -.45), (.93, -.5), (.95, .1), (.95, .66), (.84, .57), (.7, .6), (.55, .69), (.42, .53), (.28, .5), (.12, .55), (-.03, .36)]
        skin = sail(ln, IN, .013); w.add(skin if s > 0 else skin.mirror(), k=.004)
        chain(w, [(0, .0, -.06), f(.24, -.32), f(.5, -.44), f(.94, -.48)], [.075, .055, .045, .04], "dark", .02)                                          # the arm
        panel(w, s, [(.13, -.07), (.33, -.28), (.56, -.385), (.89, -.415), (.89, .54), (.7, .57), (.55, .52), (.35, .17)], IN)
        panel(w, s, [(.05, .08), (.27, .26), (.45, .5), (.28, .45), (.12, .51), (.01, .34)], IN)
        chain(w, [f(.94, -.48), f(.95, -.1), f(.95, .3), f(.95, .66)], [.034, .026, .02, .009], "dark", .01)                                                # the hinge finger
        chain(w, [f(.02, -.05), f(.3, .2), f(.55, .69)], [.03, .02, .008], "dark", .01)
        w.add(tip(f(.93, -.48), (.9*s, .02, -.72), .035), "claw", k=.006)                                                                                      # a thumb hook
        g = lambda x, z: tup(V(f(x, z)) + V((0, .022, 0)))                                                                                                     # stars set in the frame
        for (a, d) in (((.07, -.01), (.25, .15)), ((.31, .21), (.47, .52)), ((.28, -.345), (.48, -.43)), ((.95, -.2), (.95, .2))): w.add(limb(g(*a), g(*d), .024, .018), "glow", k=.002)
        c.sculpt(f"Wing{i}", "wing", w, .0065, 1800, max_cell=.0095, refine=.11)
        w = Sculpt("main"); f = lambda x, z: tup((x*s, float(OUT(V([x]), V([z]))[0]), z))
        ln = [(-.02, -.5), (.4, -.48), (.8, -.42), (.9, -.3), (.86, -.17), (.93, .0), (.87, .14), (.93, .3), (.86, .43), (.86, .62), (.6, .64), (.44, .56), (.28, .67), (.12, .6), (-.02, .66)]
        skin = sail(ln, OUT, .012); w.add(skin if s > 0 else skin.mirror(), k=.004)
        for q in ([(.22, -.375), (.5, -.31), (.82, -.265), (.85, -.09), (.52, -.23)], [(.29, -.25), (.56, -.155), (.86, .02), (.87, .19), (.54, -.075)],
                  [(.28, -.15), (.54, .01), (.85, .28), (.82, .52), (.6, .25)], [(.04, -.3), (.38, .13), (.74, .57), (.45, .5), (.29, .6), (.04, .54)]):   # the fan, from the hinge
            panel(w, s, q, OUT)
        for (x, z, r) in ((.9, -.3, .022), (.93, .0, .024), (.93, .3, .022), (.86, .62, .018)):                                                                   # fingers, hooked where they pass the lip
            chain(w, [f(0, -.46), f(x*.5, -.46*.45 + z*.5), f(x, z)], [.034, r, .012], "dark", .01); g = V(f(x, z)); w.add(tip(tup(g), tup(g + V((.1*s, -.03, .02))), .024), "claw", k=.004)
        chain(w, [f(0, -.48), f(.45, -.47), f(.9, -.3)], [.038, .028, .014], "dark", .012)
        g = lambda x, z: tup(V(f(x, z)) + V((0, .022, 0)))
        for (a, d) in (((.5, -.35), (.68, -.328)), ((.62, -.138), (.8, -.058)), ((.26, -.315), (.4, -.243)), ((.36, -.147), (.52, -.012)), ((.5, .187), (.66, .379))): w.add(limb(g(*a), g(*d), .022, .016), "glow", k=.002)
        c.sculpt(f"Tip{i}", "wing", w, .0065, 1800, max_cell=.0095, refine=.11)
    for i in range(2):                                                                                                                                                     # hooked feet
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(limb((0, .06, .0), (.03*s, -.17, .03), .09, .055)); g.add(limb((.03*s, -.17, .03), (.03*s, -.34, -.03), .042, .035), "dark", k=.02)
        for k in range(4): x = .03*s + (k - 1.5)*.045; chain(g, [(.03*s, -.34, -.03), (x*1.3, -.39, -.12), (x*1.5, -.37, -.19)], [.034, .024, .02], "dark", .01); g.add(tip((x*1.5, -.365, -.19), (x*1.6, -.47, -.26), .022), "claw", k=.005)
        c.sculpt(f"Leg{i}", "leg", g, .007, 800)
    t = Sculpt("main")
    t.add(ribbon([(0, .02, -.02), (0, -.14, .1), (0, -.32, .2), (0, -.46, .26)], (.13, .17, .11, .012), (0, .5, 1), .016)); chain(t, [(0, .02, .0), (0, -.2, .15), (0, -.5, .29)], [.035, .024, .008], "accent", .01)
    c.sculpt("Tail0", "tail", t, .007, 700)
    c.paint_hide(TONES["vesper"])
