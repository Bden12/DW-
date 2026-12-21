"""The player's line, redrawn (step 337): Cindrel and her two grown forms, Pyrefang (Slash) and Magmaul (Blunt).

One fox through all three: a white coat, the black mask, ear backs, gloves and boots, amber eyes, an ember core in a black
chest flame, a bushy tail ending in fire. Cindrel is the rookie on the road (a satchel and a belt, big head and paws);
Pyrefang the lean duellist (wraps, a single pauldron, a flame mane); Magmaul the brute (cooled-rock slabs with ember seams,
boulder fists). Same contract as monsters.py; the hands stay where ModelLibrary's recipes put the weapon.
Slots: main white fur, accent black fur and cooled rock, belly cream ruff, dark leather, metal brass, glow ember, eye amber.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus
from monsters import BONE, FUR, chain, side
from monsters_wild import V, cs, sn, tup

COAT = {"main": ((.84, .83, .84), FUR), "belly": ((.74, .66, .56), FUR), "accent": ((.5, .48, .5), FUR),
        "dark": ((.46, .36, .3), (22, 4, 22)), "metal": ((.45, .36, .22), (14, 14, 14)), "claw": BONE}
TONES = {"cindrel": COAT, "pyrefang": COAT, "magmaul": {**COAT, "dark": ((.5, .44, .42), (9, 9, 9))}}


def tufts(s, at, out, n, L, w, slot="main", spread=40, up=(0, 1, 0), seed=0, k=.008):
    """A fan of fur locks from `at`, pointing along `out` and fanned `spread` degrees round `up`."""
    at, out, up = V(at, float), V(out, float), V(up, float)
    out /= np.linalg.norm(out); side_ = np.cross(up, out); side_ /= max(np.linalg.norm(side_), 1e-6)
    for i in range(n):
        a = math.radians(-spread/2 + spread*i/max(n - 1, 1)); d = out*math.cos(a) + side_*math.sin(a)
        l = L*(.8 + .4*((i*7 + seed) % 5)/4); bend = V(up)*(-.25*l)
        s.add(ribbon([at, at + d*l*.5 + bend*.3, at + d*l + bend], (w, w*.8, .004), np.cross(d, side_) if abs(d @ up) < .9 else side_, .012), slot, k=k)


def flame(s, base, L, w, lean=(0, 0, .3), n=3, core=True):
    """Licks of fire from `base`: a tall middle tongue, shorter ones round it, a hot core."""
    base = V(base, float); lean = V(lean, float)
    s.add(tip(tup(base), tup(base + V((0, L, 0)) + lean*L), w), "glow", k=.02)
    for i in range(n - 1):
        a = 360*i/(n - 1) + 30; d = V((sn(a)*.5, .8, cs(a)*.5))
        s.add(tip(tup(base + d*w*.4), tup(base + d*L*.6 + lean*L*.7), w*.65), "glow", k=.02)
    if core:
        s.add(tip(tup(base + V((0, w*.3, 0))), tup(base + V((0, L*.55, 0)) + lean*L*.5), w*.5), "eye", k=.01)


def ear(h, root, top, w, s, lean=.06):
    """A broad fox ear: a thick triangular blade from `root` to `top`, cupped forward, its hollow lit with embers, a black tip."""
    r, q = V(root, float), V(top, float); m = r*.45 + q*.55 + V((0, 0, lean*.3))
    h.add(ribbon([tup(r), tup(m), tup(q)], (w, w*.75, .006), (0, 0, 1), .045), k=.03)
    h.carve(ribbon([tup(r + V((0, .02, -.03))), tup(m + V((0, 0, -.03))), tup(q*.85 + r*.15 + V((0, 0, -.03)))], (w*.65, w*.45, .004), (0, 0, 1), .03), k=.012, slot="belly")
    h.add(ball(tup(r*.8 + m*.2 + V((0, 0, -.02))), w*.22), "glow", k=.01)
    tufts(h, tup(r*.7 + m*.3 + V((0, 0, -.03))), (0, .6, -.6), 3, w*.9, w*.18, "belly", 40, (1, 0, 0), 2)
    h.paint(fur(blob(tup(q*.8 + m*.2), (w*.9, w*1.1, .06)), .014, .02, tup(r - q), 4), "accent")


def fox_paw(a, x, y, z, w, sx, glove=True):
    """A padded fox hand closed for a grip: palm, four knuckled fingers curled forward, a thumb, short claws; black glove."""
    a.add(blob((x, y, z), (.06*w, .055*w, .065*w)), k=.03)
    for k in range(4):
        q = (k - 1.5)*.028*w
        a.add(limb((x + q, y - .03*w, z - .045*w), (x + q*1.1, y - .07*w, z - .06*w), .02*w, .017*w), k=.012)
        a.add(tip((x + q*1.1, y - .07*w, z - .07*w), (x + q*1.15, y - .085*w, z - .02*w), .011*w), "claw", k=.003)
    a.add(limb((x - .05*w*sx, y - .01*w, z - .03*w), (x - .055*w*sx, y - .055*w, z - .065*w), .019*w, .015*w), k=.012)
    if glove:
        a.paint(fur(blob((x, y - .02*w, z - .01*w), (.085*w, .1*w, .09*w)), .01*w, .018*w, (0, 1, 0), 3), "accent")


def fox_foot(g, y, w, boot=.16):
    """A fox foot in a black fur boot: a long paw, four toes with claws, a heel; the boot's cuff ends in tufts."""
    g.add(blob((0, y + .045*w, -.05*w), (.075*w, .055*w, .12*w)), k=.04)
    g.add(ball((0, y + .06*w, .04*w), .055*w), k=.03)
    for k in range(4):
        q = (k - 1.5)*.035*w
        g.add(ball((q, y + .03*w, -.15*w + .012*abs(k - 1.5)*w), .028*w), k=.012)
        g.add(tip((q, y + .035*w, -.17*w), (q*1.1, y + .005*w, -.21*w), .013*w), "claw", k=.003)
    g.paint(fur(limb((0, y + boot*w, 0), (0, y, -.06*w), .1*w, .1*w), .014*w, .02*w, (0, -1, 0), 4), "accent")
    g.carve(rbox((0, y - .1, 0), (.4, .1, .5), 0.), k=.006)


def fox_tail(c, joints, r0, L, flames=1., streak=True):
    """The bushy tail over the rig's tail joints: a fat brush, fur locks combed back along it, black streaks, a black tip, fire."""
    n = len(joints)
    for j, (name, d, ra, rb) in enumerate(joints):
        t = Sculpt("main"); dv = V(d, float); t.add(limb((0, 0, -.03), tup(dv), ra, rb))
        for k in range(6):                                                                  # clumps break the tube
            a = 60*k + 30*j; u = V((sn(a), cs(a)*.85, 0)); p = dv*(.2 + .13*k) + u*(ra*.55 + (rb - ra)*(.2 + .13*k))
            t.add(blob(tup(p), (ra*.62, ra*.58, ra*.75)), k=.05)
        for k in range(7):
            a = 360*k/7 + 25*j; u = V((sn(a), cs(a)*.8, 0)); p = dv*(.25 + .1*(k % 3))
            t.add(ribbon([tup(p + u*ra*.6), tup(p + u*(ra + .02) + dv*.25), tup(p + u*ra*.55 + dv*.55)], (ra*.45, ra*.5, .004), tup(u), .014), k=.012)
        if streak and j < n - 1:
            t.paint(fur(blob(tup(dv*.6 + V((0, ra*.4, 0))), (ra*1.2, ra*.35, ra*.5)), .012, .02, tup(dv), j + 5), "accent")
        if j == n - 1:
            t.paint(fur(blob(tup(dv*.85), (rb*2.2, rb*2.2, ra*.9)), .015, .022, tup(dv), 9), "accent")
            flame(t, tup(dv*1.05), L*flames, rb*1.4, (0, .2, .7), 4)
        c.sculpt(name, "tail", t, .0065, 1500 if j < n - 1 else 1400)


def cindrel(c):
    """The rookie: a young white fire-fox on the road. Big head and paws, the black mask, a satchel on a strap, a belt, black
    boots and gloves, an ember core in a black chest flame, a big brush of a tail with a flame at its tip."""
    c.detail = 1.0
    b = Sculpt("main")
    b.add(blob((0, .07, .02), (.19, .16, .16))); b.add(blob((0, .27, -.01), (.2, .19, .17)), k=.1); b.add(limb((0, .36, -.02), (0, .52, -.04), .11, .1), k=.06)
    b.add(ball((.2, .38, -.01), .085), k=.06, sym=True); b.add(blob((.12, .0, .03), (.1, .1, .1)), k=.06, sym=True)
    for r in range(2):                                                                     # the chest ruff, two ranks of locks
        for k in range(9):
            a = -80 + 20*k; d = V((sn(a), -.35, -cs(a)*.9)); o = V((0, .44 - .07*r, -.05))
            b.add(ribbon([tup(o + d*.08), tup(o + d*.17 + V((0, -.03, 0))), tup(o + d*(.22 + .02*(k % 2)) + V((0, -.09, 0)))], (.035, .04, .004), tup(V((0, .3, 0)) - d), .014), "belly", k=.01)
    b.paint(fur(blob((0, .22, -.15), (.09, .2, .06)), .02, .025, (0, 1, 0), 2), "accent")   # the black flame up from the core
    b.carve(ball((0, .2, -.175), .05), k=.01, slot="dark"); b.add(ball((0, .2, -.17), .042), "glow", k=.004)
    b.add(torus((0, .07, .01), .19, .02, (90, 0, 0)), "dark", k=.01); b.add(rbox((0, .075, -.2), (.035, .03, .012), .006), "metal", k=.004)   # belt, buckle
    b.add(ribbon([(.19, .41, -.05), (.1, .27, -.19), (-.08, .1, -.18), (-.19, .03, -.06)], (.022, .024, .024, .022), (0, .3, -1), .012), "dark", k=.008)  # satchel strap
    b.add(ribbon([(.19, .41, -.03), (.12, .32, .17), (-.1, .12, .17), (-.19, .04, .0)], (.022, .024, .024, .022), (0, .3, 1), .012), "dark", k=.008)
    b.add(rbox((-.21, .0, .02), (.04, .065, .08), .02), "dark", k=.01); b.add(rbox((-.245, .035, .02), (.012, .035, .075), .01), "dark", k=.006); b.add(ball((-.255, .005, .02), .012), "metal", k=.003)
    c.sculpt("Hips", "body", b, .006, 5200)

    h = Sculpt("main")
    h.add(blob((0, .15, .0), (.22, .2, .2))); h.add(limb((0, .1, -.1), (0, .05, -.32), .11, .055), k=.06); h.add(ball((0, .07, -.36), .035), "pupil", k=.01)
    h.add(blob((0, .0, -.2), (.08, .045, .12)), "belly", k=.03)
    for s in (1., -1.):
        tufts(h, (.17*s, .06, -.05), (s, -.4, .2), 5, .11, .03, "belly", 60, (0, 0, 1), 3)                 # cheek ruff
        ear(h, (.12*s, .27, .03), (.27*s, .6, .08), .11, s)
        h.add(blob((.09*s, .245, -.15), (.06, .022, .04), (0, 0, -16*s)), "accent", k=.015)                   # brows
        h.carve(limb((.0, .0, -.32), (.06*s, .01, -.26), .01), k=.008, slot="dark")
    h.paint(fur(blob((0, .18, -.14), (.21, .055, .13)), .016, .02, (1, 0, 0), 1), "accent")               # the mask
    tufts(h, (0, .33, .0), (0, 1, .3), 4, .09, .025, "main", 50, (0, 0, -1), 5)
    h.carve(ball((.095, .17, -.15), .062), k=.012, sym=True)
    c.sculpt("Head", "head", h, .005, 4200); c.eyes("Head", .056, (.095, .17, -.135), (.3, .0, -1), iris=.78, segs=14)

    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(ball((0, 0, 0), .075)); chain(a, [(0, 0, 0), (-.04*s, -.17, .0), (-.085*s, -.29, -.025)], [.07, .056, .05], k=.03)
        tufts(a, (-.04*s, -.16, .03), (0, -.2, 1), 3, .05, .02, "main", 40, (1, 0, 0), i)
        a.add(torus((-.07*s, -.24, -.015), .056, .012, (0, 0, 70*s)), "dark", k=.006); a.add(ball((-.035*s, -.235, -.05), .01), "metal", k=.002)
        fox_paw(a, -.1*s, -.35, -.035, 1.15, s)
        c.sculpt(f"Arm{i}", "arm", a, .005, 1500)
    for i in range(2):
        g = Sculpt("main"); g.add(blob((0, -.08, .0), (.12, .14, .13))); chain(g, [(0, -.16, .01), (0, -.3, .04), (0, -.41, .0)], [.085, .068, .06], k=.04)
        tufts(g, (0, -.24, .08), (0, -.3, 1), 3, .05, .022, "main", 50, (1, 0, 0), i)
        fox_foot(g, -.5, 1.2, .2); c.sculpt(f"Leg{i}", "leg", g, .006, 1500)
    fox_tail(c, [("Tail0", (0, -.06, .38), .085, .13), ("Tail1", (0, -.05, .33), .13, .11), ("Tail2", (0, .02, .16), .1, .05)], .14, .34)
    c.paint_hide(TONES["cindrel"])


def pyrefang(c):
    """The Slash line: a lean, upright fire-fox duellist. A V of a torso, the mask over narrowed eyes and a snarl, flame blades
    at the jaw and a flame mane at the nape, cloth wraps and a sash, one leather pauldron, bracers, a long flaming tail."""
    c.detail = 1.0
    b = Sculpt("main")
    b.add(blob((0, .05, .02), (.17, .14, .15))); b.add(limb((0, .1, .0), (0, .36, -.04), .13, .15), k=.1); b.add(blob((0, .5, -.05), (.23, .2, .17)), k=.1)
    b.add(limb((0, .62, -.06), (0, .84, -.12), .1, .09), k=.06); b.add(ball((.24, .64, -.05), .09), k=.06, sym=True)
    for k in range(3): b.carve(limb((.07, .28 + .06*k, -.15), (.16, .26 + .06*k, -.1), .01), k=.04, sym=True)   # ribs under the coat
    for r in range(2):
        for k in range(9):
            a = -80 + 20*k; d = V((sn(a), -.3, -cs(a)*.9)); o = V((0, .7 - .08*r, -.1))
            b.add(ribbon([tup(o + d*.08), tup(o + d*.16 + V((0, -.04, 0))), tup(o + d*(.2 + .03*(k % 2)) + V((0, -.12, 0)))], (.03, .035, .004), tup(V((0, .3, 0)) - d), .014), "belly", k=.01)
    b.paint(fur(blob((0, .46, -.18), (.08, .22, .06)), .02, .025, (0, 1, 0), 2), "accent")
    b.carve(ball((0, .46, -.205), .042), k=.01, slot="dark"); b.add(ball((0, .46, -.2), .035), "glow", k=.004)
    for k in range(6):                                                                       # the flame mane down the nape
        z = .06 + .05*k; b.add(tip((0, .82 - .07*k, z), (0, .98 - .06*k, z + .16), .045 - .004*k), "glow", k=.012)
    b.add(torus((0, .08, .01), .175, .03, (90, 0, 0)), "dark", k=.01)                          # sash and its knot
    b.add(ribbon([(.12, .08, -.12), (.16, -.06, -.16), (.15, -.26, -.14)], (.035, .045, .03), (0, 0, -1), .01), "dark", k=.006)
    b.add(ribbon([(.15, .1, -.12), (.2, -.03, -.12), (.22, -.18, -.08)], (.03, .04, .025), (1, 0, -1), .01), "dark", k=.006)
    s = 1.                                                                                    # one pauldron, the sword side
    b.add(blob((.25*s, .72, -.04), (.14, .07, .15), (0, 0, -24*s)), "dark", k=.02); b.add(torus((.25*s, .7, -.04), .13, .01, (0, 0, -24*s)), "metal", k=.004)
    b.add(ribbon([(.15*s, .74, -.16), (0, .55, -.22), (-.16*s, .4, -.16)], (.016, .018, .016), (0, .3, -1), .01), "dark", k=.006)
    c.sculpt("Hips", "body", b, .006, 5600)

    h = Sculpt("main")
    h.add(blob((0, .08, .0), (.17, .15, .17))); h.add(limb((0, .05, -.08), (0, .02, -.42), .1, .045), k=.06); h.add(ball((0, .045, -.46), .032), "pupil", k=.01)
    h.add(limb((0, -.05, -.1), (0, -.04, -.36), .06, .03), "belly", k=.02); h.carve(blob((0, -.015, -.3), (.05, .012, .13)), k=.008, slot="dark")
    for s in (1., -1.):
        h.add(tip((.035*s, .0, -.38), (.04*s, -.06, -.39), .012), "claw", k=.003); h.add(tip((.05*s, -.03, -.3), (.05*s, .02, -.31), .01), "claw", k=.003)   # fangs
        ear(h, (.09*s, .16, .04), (.2*s, .48, .12), .085, s)
        for k in range(3): h.add(tip((.11*s, -.03 - .03*k, -.06 + .02*k), (.26*s, -.1 - .05*k, .06 + .04*k), .022), "glow", k=.006)   # jaw blades
        h.add(blob((.07*s, .145, -.15), (.06, .02, .035), (0, 0, -24*s)), "accent", k=.012)
        h.carve(limb((.03*s, .1, -.34), (.06*s, .12, -.25), .008), k=.01, sym=False)            # snarl creases
    h.paint(fur(blob((0, .1, -.14), (.17, .05, .12)), .014, .02, (1, 0, 0), 1), "accent")
    h.carve(ball((.075, .1, -.14), .046), k=.012, sym=True)
    c.sculpt("Head", "head", h, .0048, 4200); c.eyes("Head", .041, (.075, .1, -.125), (.35, .0, -1), iris=.75, segs=14)

    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(ball((0, 0, 0), .08)); chain(a, [(0, 0, 0), (.0, -.3, .0), (.0, -.52, -.06), (0, -.6, -.08)], [.075, .055, .05, .047], k=.03)
        tufts(a, (0, -.3, .04), (0, -.3, 1), 3, .06, .02, "main", 40, (1, 0, 0), i)
        for k in range(4): a.add(torus((0, -.4 - .045*k, -.035 - .01*k), .056, .011, (12, 0, 0)), "dark", k=.006)
        a.add(tip((.045*s, -.44, -.01), (.06*s, -.3, .06), .02), "metal", k=.004)
        fox_paw(a, 0, -.66, -.1, 1.15, s)
        c.sculpt(f"Arm{i}", "arm", a, .005, 1700)
    for i in range(2):
        g = Sculpt("main"); g.add(blob((0, -.1, .0), (.1, .18, .12))); chain(g, [(0, -.2, .0), (0, -.44, .07), (0, -.66, -.0), (0, -.8, .02)], [.08, .06, .05, .045], k=.04)
        for k in range(3): g.add(torus((0, -.55 - .05*k, .04 - .015*k), .052, .01, (100, 0, 0)), "dark", k=.006)
        fox_foot(g, -.86, 1.25, .2); c.sculpt(f"Leg{i}", "leg", g, .006, 1700)
    fox_tail(c, [("Tail0", (0, -.1, .42), .1, .17), ("Tail1", (0, -.04, .38), .17, .14), ("Tail2", (0, .03, .2), .13, .06)], .13, .46, 1.2)
    c.paint_hide(TONES["pyrefang"])


def magmaul(c):
    """The Blunt line: the fox grown into a brute. Widest skull, heavy jaw and tusks, a V scowl; a ragged mantle with black
    cooled-rock slabs on the shoulders, ember seams; arms to the knees ending in black boulder fists cracked with fire."""
    c.detail = .92

    def seam(s, pts, r=.012):
        for i in range(len(pts) - 1): s.add(limb(pts[i], pts[i + 1], r, r*.8), "glow", k=.004)

    b = Sculpt("main")
    b.add(blob((0, .25, .02), (.38, .33, .32))); b.add(blob((0, .8, -.08), (.58, .42, .44)), k=.16); b.add(blob((0, 1.0, -.3), (.3, .2, .2)), k=.1)
    b.add(blob((.56, 1.06, -.04), (.24, .25, .25)), k=.12, sym=True)                       # the shoulders, out to the arms
    for s in (1., -1.):                                                                    # the rock slabs on the shoulders
        for k, (x, y, z, w, d, rot) in enumerate(((.52, 1.22, -.02, .2, .2, -28), (.7, 1.06, .1, .15, .16, -50), (.36, 1.28, .16, .16, .14, -14), (.66, 1.14, -.2, .13, .12, -40))):
            b.add(rbox((x*s, y, z), (w, .07, d), .035, (8*k - 10, 12*k*s, rot*s)), "dark", k=.02)
        seam(b, [(.34*s, 1.3, -.1), (.5*s, 1.3, .02), (.66*s, 1.16, .14)], .018); seam(b, [(.56*s, 1.22, -.22), (.72*s, 1.12, -.08), (.8*s, 1.0, .06)], .015); seam(b, [(.3*s, 1.36, .12), (.44*s, 1.34, .24)], .013)
    for r in range(3):                                                                     # the ragged mantle
        for k in range(13):
            a = -150 + 25*k; d = V((sn(a), -.25, -cs(a)*.8)); o = V((0, 1.1 - .12*r, -.06))
            b.add(ribbon([tup(o + d*.42), tup(o + d*.56 + V((0, -.08, 0))), tup(o + d*(.64 + .04*(k % 3)) + V((0, -.24, 0)))], (.06, .07, .006), tup(V((0, .3, 0)) - d), .018), ("main", "belly")[(k + r) % 2], k=.014)
    b.paint(fur(blob((0, .78, -.42), (.2, .36, .1)), .03, .04, (0, 1, 0), 2), "accent")
    b.carve(ball((0, .78, -.5), .11), k=.02, slot="dark"); b.add(ball((0, .78, -.48), .09), "glow", k=.004)
    for k in range(5): a = 72*k + 20; d = V((sn(a), cs(a), 0)); seam(b, [tup(V((0, .78, -.5)) + d*.1), tup(V((0, .78, -.49)) + d*.2 + V((0, 0, .03)))], .012)
    b.add(torus((0, .25, .02), .37, .04, (90, 0, 0)), "dark", k=.012); b.add(rbox((0, .25, -.38), (.08, .06, .02), .015), "metal", k=.004)
    c.sculpt("Hips", "body", b, .009, 8000)

    h = Sculpt("main")
    h.add(blob((0, .08, .0), (.26, .2, .22))); h.add(limb((0, .04, -.12), (0, .0, -.4), .15, .085), k=.06); h.add(ball((0, .02, -.46), .045), "pupil", k=.01)
    h.add(blob((0, -.1, -.22), (.17, .09, .2)), "belly", k=.04); h.carve(blob((0, -.05, -.34), (.09, .014, .14)), k=.008, slot="dark")
    for s in (1., -1.):
        h.add(tip((.11*s, -.12, -.34), (.13*s, .0, -.36), .03), "claw", k=.004)                                    # tusks
        ear(h, (.16*s, .17, .06), (.3*s, .42, .14), .1, s)
        h.add(blob((.1*s, .17, -.18), (.09, .035, .05), (0, 0, -26*s)), "accent", k=.015)
        tufts(h, (.22*s, -.02, -.04), (s, -.5, .2), 4, .14, .04, "belly", 50, (0, 0, 1), 3)
    h.paint(fur(blob((0, .1, -.16), (.25, .06, .14)), .016, .02, (1, 0, 0), 1), "accent")
    h.carve(ball((.1, .1, -.18), .044), k=.012, sym=True)
    c.sculpt("Head", "head", h, .0055, 3800); c.eyes("Head", .038, (.1, .1, -.165), (.25, .0, -1), iris=.75, segs=14)

    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(ball((-.04*s, -.04, 0), .17)); chain(a, [(-.02*s, -.06, 0), (.04*s, -.42, .0), (.02*s, -.8, -.08)], [.16, .14, .15], k=.06)
        tufts(a, (.06*s, -.42, .1), (0, -.3, 1), 4, .1, .04, "main", 50, (1, 0, 0), i)
        a.add(blob((0, -1.0, -.1), (.2, .18, .2)), "dark", k=.05)                                          # the boulder fist
        for k in range(4): q = (k - 1.5)*.085; a.add(blob((q, -1.06, -.24), (.05, .055, .06)), "dark", k=.02); a.add(tip((q, -1.07, -.29), (q*1.1, -1.1, -.34), .022), "claw", k=.004)
        seam(a, [(.14*s, -.88, -.2), (.06*s, -1.0, -.29), (-.06*s, -1.1, -.24)], .018); seam(a, [(-.14*s, -.9, -.16), (-.2*s, -1.02, -.04)], .015); seam(a, [(.18*s, -1.0, -.02), (.12*s, -1.12, .04)], .013)
        a.paint(fur(limb((.02*s, -.75, -.06), (.02*s, -.88, -.08), .17, .17), .02, .03, (0, -1, 0), 4), "accent")
        c.sculpt(f"Arm{i}", "arm", a, .008, 2600)
    for i in range(2):
        g = Sculpt("main"); g.add(blob((0, -.1, .0), (.2, .2, .2))); chain(g, [(0, -.2, .0), (0, -.44, .0)], [.17, .14], k=.06)
        g.add(blob((0, -.5, -.08), (.2, .08, .26)), "dark", k=.04)
        for k in range(3): q = (k - 1)*.1; g.add(blob((q, -.5, -.3), (.055, .05, .06)), "dark", k=.02); g.add(tip((q, -.5, -.34), (q*1.1, -.54, -.4), .022), "claw", k=.004)
        seam(g, [(.15, -.44, -.2), (.05, -.48, -.3)], .011); g.carve(rbox((0, -.66, 0), (.5, .1, .6), 0.), k=.006)
        c.sculpt(f"Leg{i}", "leg", g, .008, 1800)
    t = Sculpt("main"); t.add(limb((0, 0, -.05), (0, -.06, .4), .18, .2)); t.add(limb((0, -.06, .4), (0, .1, .7), .2, .09), k=.06)
    for k in range(8): a = 45*k; u = V((sn(a), cs(a)*.8, 0)); t.add(ribbon([tup(u*.14 + V((0, -.03, .2))), tup(u*.22 + V((0, -.04, .45))), tup(u*.12 + V((0, .06, .66)))], (.06, .07, .004), tup(u), .016), k=.014)
    t.paint(fur(blob((0, .08, .66), (.2, .2, .14)), .015, .022, (0, .5, 1), 9), "accent"); flame(t, (0, .14, .74), .5, .13, (0, .2, .7), 4)
    c.sculpt("Tail0", "tail", t, .008, 2200)
    c.paint_hide(TONES["magmaul"])
