"""The Solarch, the Sun Royal, as the Sunburst (step 654, plan row BL5): its own sculpt on the skeleton it shares with the Dawn Lion.

Value runs from the cream head through gold-bronze shoulders to dark-bronze hindquarters. Everything gold is a sun ray laid on a wider
dark one, so it keeps an edge on the court's pale floor. The breakable `mane` is the sun round the head; the ray wings are what stays.
Slots: belly cream, accent gold, metal gilding, main gold-bronze, dark dark bronze. No red: red means danger.
"""
import numpy as np

from kit import Sculpt, ball, blob, cyl, limb, rbox, ribbon, tip, torus
from monsters import FUR, chain, side
from monsters_sky import PELT, paw, seam, star
from monsters_wild import V, cs, eyes, sn, tup

RAYS = ((.86, .85, .84), (9, 9, 9))
TONES = {**PELT, "belly": ((.9, .89, .87), FUR), "accent": RAYS, "metal": RAYS}


def ray(s, at, d, L, w, flat, slot):
    """One long flat ray: broad near the root, drawn out to a point."""
    at, d, flat = V(at, float), V(d, float), V(flat, float); d = d/np.linalg.norm(d); t = np.cross(d, flat); t /= np.linalg.norm(t)
    s.add(ribbon([at, at + d*L*.4 + t*.012, at + d*L*.75 - t*.007, at + d*L], (w*.7, w, w*.6, .004), tup(flat), .026), slot, k=.004)


def edged(s, at, d, L, w, flat, slot, both=True):
    """A gold ray on a wider dark one, on both faces."""
    at, n = V(at, float), V(flat, float); n = n/np.linalg.norm(n); ray(s, at, d, L, w*1.3, n, "dark"); ray(s, at + n*.026, d, L*.88, w*.85, n, slot)
    if both: ray(s, at - n*.026, d, L*.88, w*.7, n, slot)


def limbs(c):
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("dark"); g.add(blob((.02*s, .04, .02), (.165, .28, .245))); g.add(limb((.04*s, -.06, -.06), (.045*s, -.27, -.1), .13, .08), k=.06); g.add(limb((.045*s, -.27, -.1), (.05*s, -.37, .08), .075, .05), k=.03); g.add(limb((.05*s, -.37, .08), (.05*s, -.49, -.02), .05, .055), k=.02)
        for k in range(4): y = .16 - .09*k; g.add(ribbon([(.13*s, y + .06, .08 - .03*k), (.18*s, y - .04, .13 - .03*k), (.15*s, y - .15, .17 - .03*k)], (.045, .055, .008), (s, .1, .3), .02), "main" if k == 0 else "dark", k=.012)       # haunch locks
        paw(g, .05*s, -.49, -.07, .95, "dark"); g.add(tip((.05*s, -.34, .1), (.05*s, -.24, .27), .045), "metal", k=.015); g.add(torus((.05*s, -.42, .03), .064, .017, (30, 0, 0)), "metal", k=.004)
        g.carve(rbox((0, -.63, 0), (.5, .085, .7), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .007, 1700)
        c.bend(f"Leg{i}", g, .025, {f"Leg{i}": ((.03*s, .04, 0), (.045*s, -.27, -.1)), f"Shin{i}": ((.045*s, -.27, -.1), (.05*s, -.37, .08)), f"Foot{i}": ((.05*s, -.4, .05), (.05*s, -.49, -.2))})
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((0, 0, 0), (.155, .245, .18))); a.add(limb((0, -.08, 0), (.01*s, -.42, .04), .13, .09), k=.05); a.add(limb((.01*s, -.42, .04), (.01*s, -.72, -.05), .09, .074), "dark", k=.03); paw(a, .01*s, -.79, -.1, 1.2, "dark")
        for k in range(3): y = .15 - .11*k; a.add(ribbon([(.1*s, y + .05, -.07 + .02*k), (.165*s, y - .06, -.05 + .02*k), (.13*s, y - .19, -.01 + .02*k)], (.07, .085, .01), (s, .15, -.2), .022), ("accent", "main", "dark")[k], k=.01)            # shoulder locks, gold to bronze
        a.add(cyl((.01*s, -.5, .02), (.01*s, -.66, -.03), .1, .016), "metal", k=.006); a.add(tip((.02*s, -.42, .1), (.03*s, -.34, .26), .042), "metal", k=.012); c.sculpt(f"Arm{i}", "arm", a, .0065, 1900)
        c.bend(f"Arm{i}", a, .025, {f"Arm{i}": ((0, 0, 0), (.01*s, -.4, .04)), f"Fore{i}": ((.01*s, -.44, .04), (.01*s, -.7, -.04)), f"Paw{i}": ((.01*s, -.79, -.03), (.01*s, -.79, -.3))})


def body(c):
    b = Sculpt("main"); b.add(blob((0, .12, -.44), (.35, .38, .38))); b.add(blob((0, .08, .02), (.27, .27, .5)), k=.12); b.add(blob((0, .08, .42), (.29, .28, .3)), k=.1); b.add(limb((0, .22, -.5), (0, .3, -.74), .26, .2), k=.1); b.add(blob((.25, .1, -.5), (.14, .27, .2), (12, 0, 0)), k=.06, sym=True)
    b.paint(blob((0, .1, .52), (.6, .6, .5)), "dark"); b.paint(blob((0, -.22, .1), (.2, .16, .8)), "dark")
    for k in range(4): b.carve(limb((.2, .16 - .02*k, -.12 + .1*k), (.25, -.06, -.06 + .1*k), .014), k=.05, sym=True)
    for r in range(5):                                                   # the coat: rows of locks carry the gold back into the dark bronze
        for k in range(9):
            a = -104 + 26*k + 13*(r % 2); d = V((sn(a), cs(a), 0)); z = -.42 + .17*r; R = (.27, .25, .22, .22, .22)[r]
            b.add(ribbon([d*R + V((0, .1, z)), d*(R + .085) + V((0, .1, z + .13)), d*(R + .05) + V((0, .09, z + .3))], (.055, .07, .008), d, .022), ("accent", "main", "main", "dark" if k % 2 else "main", "dark")[r], k=.014)
    for r in range(2):                                                   # a cream and gold bib under the chin
        for k in range(8 - r):
            a = -70 + 20*k + 10*r; d = V((sn(a), 0, -cs(a))); b.add(ribbon([V((0, .24 - .14*r, -.62)) + d*.16, V((0, .08 - .14*r, -.62)) + d*.27, V((0, -.17 - .1*r, -.58)) + d*.2], (.055, .065, .008), d, .022), "belly" if (k + r) % 2 else "accent", k=.012)
    star(b, (0, .1, -.915), .13, (0, .15, -1), 4)
    for s in (1., -1.): seam(b, [(.27*s, .02, .24), (.3*s, .1, .42), (.23*s, .25, .58)], .012, False)
    c.sculpt("Hips", "body", b, .0085, 6000)


def head(c):
    h = Sculpt("belly"); h.add(blob((0, .04, -.03), (.215, .2, .23))); h.add(limb((0, -.02, -.15), (0, -.05, -.33), .135, .104), k=.04); h.add(blob((0, .04, -.25), (.062, .05, .15), (14, 0, 0)), k=.03); h.add(blob((.066, -.07, -.34), (.078, .06, .075)), k=.02, sym=True); h.add(limb((0, -.13, -.1), (0, -.17, -.3), .085, .055), "accent", k=.02)
    h.carve(blob((0, -.125, -.31), (.092, .021, .12), (-5, 0, 0)), k=.008, slot="pupil"); h.add(blob((0, .004, -.405), (.05, .032, .028)), "dark", k=.01); h.add(ball((.145, -.03, -.15), .078), k=.04, sym=True)
    h.add(blob((.112, .108, -.185), (.095, .034, .07), (16, -14, 20)), k=.018, sym=True)
    for s in (1., -1.):
        h.add(tip((.06*s, -.09, -.385), (.063*s, -.2, -.39), .024), "claw", k=.004); h.add(tip((.05*s, -.155, -.33), (.052*s, -.085, -.36), .018), "claw", k=.004)
        h.add(blob((.19*s, .22, .02), (.066, .085, .036), (0, 20*s, -24*s)), "accent", k=.02); h.carve(blob((.195*s, .22, -.015), (.038, .055, .026), (0, 20*s, -24*s)), k=.01, slot="dark")
        h.add(ribbon([(.07*s, .02, -.25), (.12*s, -.02, -.24), (.15*s, -.1, -.2)], (.012, .016, .004), (.5*s, 0, -1), .014), "dark", k=.004)                      # a dark tear line under each eye
    h.carve(ball((.096, .056, -.222), .04), k=.01, slot="pupil", sym=True); h.add(blob((.1, .088, -.236), (.058, .02, .034), (10, -14, 24)), "dark", k=.006, sym=True); h.add(blob((.1, .104, -.232), (.066, .022, .036), (10, -14, 24)), k=.01, sym=True)        # heavy lids, down towards the nose
    h.add(ribbon([(0, .1, -.27), (0, .2, -.165), (0, .28, .02)], (.03, .062, .03), (0, .7, -.7), .02), "metal", k=.008); star(h, (0, .17, -.2), .07, (0, .6, -.8), 4)
    h.add(blob((0, .03, .13), (.27, .27, .1)), "dark", k=.02)            # a dark hood: the cream face never touches the pale floor, mane or no mane
    for r in range(2):
        for k in range(12):
            a = 30*k + 15*r; d = V((sn(a), cs(a), 0)); h.add(ribbon([d*.2 + V((0, .03, .06 + .06*r)), d*(.31 + .03*r) + V((0, .03, .11 + .07*r)), d*(.36 + .05*r) + V((0, .02, .25 + .08*r))], (.055, .065, .008), tup(d + V((0, 0, -.4))), .022), "dark", k=.008)
    c.sculpt("Head", "head", h, .0055, 4200); eyes(c, "Head", [(.095, .056, -.23, .031)], (.5, .5))


def mane(c):
    """The breakable sun: sixteen long rays, shorter under the chin so it stands on the shoulders, round a gold rim."""
    m = Sculpt("dark"); T = 25; C = V((0, .06, .15)); u = V((1., 0, 0)); v = V((0, cs(T), sn(T))); n = V((0, sn(T), -cs(T)))
    for k in range(16):
        a = 22.5*k; d = u*sn(a) + v*cs(a); q = min(1, (1 + cs(a))/2*1.7); L = (.6 + .4*q)*((1. if k % 2 == 0 else .8) - .16)
        edged(m, C + d*.16, d, L, .1, n, "accent" if k % 2 == 0 else "metal")
    m.add(torus(tup(C + n*.045), .3, .03, (90 + T, 0, 0)), "metal", k=.004); c.sculpt("Head", "mane", m, .006, 5600, max_cell=.0105)


def wings(c):
    """Each wing is half a sunrise: seven long rays from the shoulder, under a gilded leading edge."""
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("dark"); F = [V((0, 0, 0)), V((.35*s, .14, -.04)), V((.8*s, .22, 0)), V((1.3*s, .2, .1))]
        chain(w, [tup(p) for p in F], [.065, .055, .04, .014], "metal", .012)
        for j in range(7):
            q = 98 - 21*j; L = (1.25, 1.35, 1.4, 1.32, 1.16, .95, .74)[j]; d = V((sn(q)*s, .16, cs(q))); o = V((.1*s, .04, 0)) + F[1]*.5*(1 - j/7); edged(w, o, d, L, .1, (0, 1, 0), ("accent", "metal")[j % 2])
        for j in range(5): q = 80 - 26*j; d = V((sn(q)*s, .3, cs(q))); w.add(ribbon([V((.08*s, .07, .02)), V((.08*s, .07, .02)) + d*.2, V((.08*s, .07, .02)) + d*.42], (.05, .065, .008), (0, 1, 0), .018), "main", k=.006)     # coverts over the rays' roots
        c.sculpt(f"Wing{i}", "wing", w, .0048, 3400, max_cell=.0085); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.52*s, 0, 0)), (f"Tip{i}", (.92*s, 0, 0))])


def tail(c):
    t = Sculpt("dark"); chain(t, [(0, .0, -.04), (0, -.08, .18), (0, -.04, .38), (0, .12, .52)], [.07, .05, .04, .034], k=.02)
    for k in range(9): a = 40*k; d = V((sn(a), cs(a)*.5, cs(a)*.7)); t.add(ribbon([V((0, .11, .51)), V((0, .22, .59)) + d*.1, V((0, .46, .68)) + d*.03], (.022, .055, .005), d, .018), "accent" if k % 3 else "metal", k=.005)
    t.add(torus((0, .02, .44), .048, .014, (50, 0, 0)), "metal", k=.004); c.sculpt("Tail0", "tail", t, .005, 1100)


def solarch(c):
    c.detail = .72; limbs(c); body(c); head(c); mane(c); wings(c); tail(c); c.paint_hide(TONES)
