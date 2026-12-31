"""Region 4's monsters, redrawn: the Ascended (nine final forms of earlier lines) and the three Royal guards.

One look for all of them: the old creature finished in pale stone and star-glass, its cracks filled with gold
(`seam`), with a faint halo. Natural and mythic, never tech. Same contract as monsters.py.
Slots: main hide or stone, belly pale down or star-glass, dark the deep tone, accent horn and plate, metal gold.
"""
import math

import numpy as np

from kit import Sculpt, _rot, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus
from monsters import BONE, FUR, chain, side, splay_bend
from monsters_gloam import SKIN, jit, roots, stalker_bends, toad_arm, toad_hand, toad_leg
from monsters_wild import SHELL, V, cs, eyes, feather, sn, tup

GOLD = ((.4, .3, .18), (14, 14, 14))
STONE = ((.5, .48, .5), (9, 9, 9))
ASC = {"main": ((.52, .5, .54), SKIN), "belly": ((.66, .64, .68), (14, 14, 14)), "dark": ((.42, .4, .48), SHELL),
       "accent": STONE, "metal": GOLD, "claw": BONE}
FEATH = {**ASC, "main": ((.56, .56, .62), (26, 5, 26)), "dark": ((.4, .42, .54), (26, 5, 26)), "belly": ((.7, .68, .72), (26, 5, 26))}
PELT = {**ASC, "main": ((.48, .42, .4), FUR), "belly": ((.64, .6, .58), FUR)}
TONES = {i: ASC for i in ("starmote", "comet_toad", "voidstalker", "prism_sentry", "cloudmaw", "starshell_sentinel", "zenith_marshal")}
TONES |= {"dawn_lion": PELT, "solarch": PELT, "starstag": PELT, "astrarch": {**PELT, "main": ((.5, .52, .66), FUR), "belly": ((.82, .84, .9), FUR), "metal": GOLD}, "tidemoth": {**FEATH, "main": ((.56, .52, .6), FUR)}, "lunarch": {**FEATH, "main": ((.5, .48, .62), FUR), "belly": ((.74, .74, .8), (9, 9, 9))}, "aurorawing": FEATH, "skyrake": FEATH, "zenith_sovereign": {**ASC, "accent": ((.88, .82, .74), (9, 9, 9)), "metal": ((.78, .6, .42), (14, 14, 14)), "main": ((.76, .68, .58), (14, 4, 14)), "dark": ((.4, .42, .6), (14, 4, 14))}}

TONES["lunarch"]["claw"] = ((.93, .94, .97), (2, 2, 2))   # its silver is clean, not mottled (step 658), but takes the contact shadows (step 662)


def seam(s, pts, r=.012, core=True):
    """A crack filled with gold: a raised, crooked gold line with a bead of light at each bend."""
    P = [V(p, float) for p in pts]; Q = [P[0]]
    for i in range(len(P) - 1): m = (P[i] + P[i + 1])/2; u = P[i + 1] - P[i]; Q += [m + np.cross(u, (.3, .8, .5))*.14*(-1)**i, P[i + 1]]
    chain(s, [tup(q) for q in Q], [r*(1 - .5*k/(len(Q) - 1)) for k in range(len(Q))], "metal", .004)
    if core:
        for p in P[1:-1]: s.add(ball(tup(p), r*1.7), "glow", k=.003)


def _hit(s, o, d):
    """The first point of a sculpt's surface from o along d (a mark's place on a folded robe)."""
    p = V(o, float)
    for _ in range(80):
        g = float(s.field(p[None])[0]); p = p + d*max(g, .0)*.8
        if g < .002: break
    return p


def star(s, at, r, n=(0, 0, 1), pts=4, slot="metal"):
    """A cut star: long and short points round a lit core, flat along n."""
    at, n = V(at, float), V(n, float); n /= np.linalg.norm(n); u = np.cross(n, (0, 1, 0) if abs(n[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(u, n)
    for k in range(pts*2): a = 180*k/pts; d = v*cs(a) + u*sn(a); s.add(tip(tup(at), tup(at + d*r*(1 if k % 2 == 0 else .55)), r*.2), slot, k=.004)
    s.add(ball(tup(at), r*.26), "glow", k=.004)


def halo(s, at, R, tilt=(80, 0, 0), r=.012, n=8):
    """A thin gold ring with star points, standing behind a head."""
    s.add(torus(at, R, r, tilt), "metal", k=.004); t = math.radians(tilt[0]); y, z = V((0, math.sin(t), -math.cos(t))), V((1., 0, 0))
    y = V((0, abs(y[1]), abs(y[2])*.2)); y /= np.linalg.norm(y)
    for k in range(n):
        a = 360*k/n; d = z*sn(a) + y*cs(a); L = R*(.42 if k % 2 == 0 else .22); s.add(tip(tup(V(at) + d*R), tup(V(at) + d*(R + L)), R*.07), "metal", k=.004)
        if k % 2 == 0: s.add(ball(tup(V(at) + d*R), r*1.7), "glow", k=.003)


def shard(s, at, d, L, r, slot="belly"):
    """A star-glass crystal: a faceted spike."""
    at, d = V(at, float), V(d, float); d /= np.linalg.norm(d); s.add(limb(tup(at - d*.02), tup(at + d*L*.6), r*.8, r), slot, k=.006); s.add(tip(tup(at + d*L*.55), tup(at + d*L), r*.98), slot, k=.004)


def paw(a, x, y, z, w=1., slot="main"):
    a.add(blob((x, y, z), (.115*w, .065*w, .14*w)), slot, k=.04)
    for k in range(4): q = (k - 1.5)*.056*w; a.add(ball((x + q, y - .005, z - .125*w + .02*abs(k - 1.5)), .04*w), slot, k=.014); a.add(tip((x + q, y + .005, z - .15*w), (x + q*1.15, y - .035*w, z - .24*w), .02*w), "claw", k=.004)


def dawn_lion(c, extra=None, hide="dawn_lion"):
    """The Sun's guard: a temple lion half flesh, half gilded stone, its mane a crown of beaten sun-rays."""
    c.detail = .82
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((.02*s, .04, .02), (.16, .27, .24))); g.add(limb((.04*s, -.06, -.06), (.045*s, -.27, -.1), .13, .08), k=.06); g.add(limb((.045*s, -.27, -.1), (.05*s, -.37, .08), .075, .05), k=.03); g.add(limb((.05*s, -.37, .08), (.05*s, -.49, -.02), .05, .055), k=.02)
        paw(g, .05*s, -.49, -.07, .95); g.add(tip((.05*s, -.34, .1), (.05*s, -.26, .26), .045), "metal", k=.015)
        g.add(ribbon([(.15*s, .22, -.08), (.2*s, .04, .02), (.15*s, -.18, -.02)], (.07, .13, .02), (s, .1, 0), .02), "accent", k=.008); seam(g, [(.19*s, .17, -.06), (.22*s, .04, .04), (.17*s, -.12, .0)], .011); g.add(torus((.05*s, -.42, .03), .062, .013, (30, 0, 0)), "metal", k=.004)
        g.carve(rbox((0, -.63, 0), (.5, .085, .7), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .007, 1700); c.bend(f"Leg{i}", g, .025, {f"Leg{i}": ((.03*s, .04, 0), (.045*s, -.27, -.1)), f"Shin{i}": ((.045*s, -.27, -.1), (.05*s, -.37, .08)), f"Foot{i}": ((.05*s, -.4, .05), (.05*s, -.49, -.2))})
    b = Sculpt("main")
    b.add(blob((0, .12, -.42), (.33, .36, .36))); b.add(blob((0, .07, .02), (.27, .27, .5)), k=.12); b.add(blob((0, .08, .42), (.29, .28, .3)), k=.1); b.add(limb((0, .22, -.5), (0, .3, -.74), .24, .2), k=.1); b.add(blob((.25, .1, -.5), (.14, .27, .2), (12, 0, 0)), k=.06, sym=True)
    b.paint(blob((0, -.2, -.1), (.2, .16, .7)), "belly")
    for k in range(4): b.carve(limb((.2, .16 - .02*k, -.12 + .1*k), (.25, -.06, -.06 + .1*k), .014), k=.05, sym=True)
    for k in range(11): a = -100 + 20*k; d = V((sn(a), cs(a), 0)); b.add(ribbon([d*.2 + V((0, .22, -.62)), d*.33 + V((0, .17, -.46)), d*.4 + V((0, .08, -.22 + .05*(k % 2)))], (.07, .09, .012), d, .03), "dark" if k % 2 else "main", k=.02)         # ruff
    for k in range(4): z = -.2 + .19*k; b.add(ribbon([(0, .4 - .03*k, z - .1), (0, .44 - .035*k, z), (0, .44 - .03*k, z + .13)], (.07, .11, .012), (0, 1, 0), .022), "accent", k=.008)      # spine plates
    b.add(ribbon([(0, .1, -.8), (0, -.08, -.8), (0, -.24, -.66)], (.17, .14, .03), (0, 0, -1), .03), "metal", k=.01); star(b, (0, .0, -.835), .12, (0, .1, -1), 4, "accent")               # sun gorget
    for s in (1., -1.): seam(b, [(.3*s, .3, -.36), (.28*s, .16, -.16), (.28*s, .18, .08), (.25*s, .26, .3)], .012); seam(b, [(.28*s, .0, .22), (.29*s, .08, .4), (.22*s, .24, .56)], .01)
    c.sculpt("Hips", "body", b, .0085, 5600)
    h = Sculpt("main")
    h.add(blob((0, .03, -.02), (.19, .18, .21))); h.add(limb((0, -.02, -.14), (0, -.05, -.31), .125, .098), k=.04); h.add(blob((0, .03, -.23), (.06, .05, .14), (14, 0, 0)), k=.03); h.add(blob((.06, -.065, -.31), (.072, .056, .07)), "belly", k=.02, sym=True); h.add(limb((0, -.12, -.12), (0, -.15, -.28), .075, .05), "belly", k=.02)
    h.carve(blob((0, -.115, -.29), (.085, .02, .11), (-5, 0, 0)), k=.008, slot="pupil"); h.add(blob((0, .005, -.365), (.042, .028, .025)), "dark", k=.01); h.add(blob((.1, .095, -.17), (.085, .032, .065), (16, -14, 20)), k=.018, sym=True); h.add(ball((.13, -.03, -.14), .07), k=.04, sym=True)
    for s in (1., -1.):
        h.add(tip((.055*s, -.085, -.355), (.058*s, -.185, -.36), .022), "claw", k=.004); h.add(tip((.045*s, -.14, -.31), (.047*s, -.075, -.335), .017), "claw", k=.004); h.add(blob((.17*s, .2, .02), (.06, .075, .03), (0, 20*s, -24*s)), k=.02); h.carve(blob((.175*s, .2, -.01), (.035, .05, .025), (0, 20*s, -24*s)), k=.01, slot="belly"); seam(h, [(.12*s, .14, -.15), (.16*s, .04, -.14), (.12*s, -.06, -.2)], .007)
    h.carve(ball((.088, .052, -.205), .036), k=.01, slot="pupil", sym=True); h.add(ribbon([(0, .07, -.23), (0, .17, -.14), (0, .25, .02)], (.03, .06, .02), (0, .7, -.7), .016), "metal", k=.008); star(h, (0, .155, -.175), .06, (0, .6, -.8), 4)
    c.sculpt("Head", "head", h, .0055, 3600); eyes(c, "Head", [(.087, .052, -.212, .029)], (.5, .5))
    m = Sculpt("dark"); m.add(blob((0, .02, .15), (.27, .27, .16)))
    for ring, (n, R0, R1, z0, z1, w) in enumerate(((14, .16, .37, .0, .12, .052), (16, .2, .5, .07, .24, .06))):                                                                            # flame locks
        for k in range(n): a = 360*(k + .5*ring)/n; d = V((sn(a), cs(a), 0)); t = V((cs(a), -sn(a), 0)); L = R1*(1 + .12*(k % 2)); m.add(ribbon([d*R0 + V((0, .02, z0)), d*(R0 + L)/2 + t*.03 + V((0, .02, z0 + .02)), d*L*.86 - t*.02 + V((0, .02, z1*.7)), d*L + t*.03 + V((0, .02, z1))], (w, w*1.25, w*.8, .006), (d*.35 + V((0, 0, -1))), .02), ("main", "dark")[(k + ring) % 2], k=.006)
    for k in range(12): a = 30*k; d = V((sn(a), cs(a), 0)); L = .66 if k % 2 == 0 else .55; m.add(tip(tup(d*.3 + V((0, .02, .14))), tup(d*L + V((0, .02, .22))), .034), "metal", k=.006); (k % 2 == 0) and m.add(ball(tup(d*.44 + V((0, .02, .15))), .024), "glow", k=.003)          # the rays
    m.add(torus((0, .02, .15), .42, .014, (90, 0, 0)), "metal", k=.004); c.sculpt("Head", "mane", m, .006, 4200, max_cell=.01)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((.0, .0, .0), (.14, .22, .16))); a.add(limb((0, -.08, .0), (.01*s, -.42, .04), .115, .08), k=.05); a.add(limb((.01*s, -.42, .04), (.01*s, -.72, -.05), .082, .068), k=.03); paw(a, .01*s, -.79, -.1, 1.1)
        a.add(ribbon([(.1*s, .17, -.06), (.15*s, .0, -.04), (.11*s, -.2, .0)], (.08, .13, .015), (s, .1, -.2), .022), "accent", k=.008); a.add(cyl((.01*s, -.5, .02), (.01*s, -.66, -.03), .092, .016), "metal", k=.006); a.add(tip((.02*s, -.42, .1), (.03*s, -.36, .24), .04), "metal", k=.012); seam(a, [(.14*s, .1, -.1), (.17*s, -.02, -.06), (.13*s, -.17, -.02)], .01); a.add(ball((.01*s, -.57, -.095), .026), "glow", k=.005)
        c.sculpt(f"Arm{i}", "arm", a, .0065, 1900); c.bend(f"Arm{i}", a, .025, {f"Arm{i}": ((0, 0, 0), (.01*s, -.4, .04)), f"Fore{i}": ((.01*s, -.44, .04), (.01*s, -.7, -.04)), f"Paw{i}": ((.01*s, -.79, -.03), (.01*s, -.79, -.3))})
    t = Sculpt("main"); chain(t, [(0, .0, -.04), (0, -.08, .18), (0, -.04, .38), (0, .12, .52)], [.065, .045, .036, .03], k=.02)
    for k in range(9): a = 40*k; d = V((sn(a), cs(a)*.5, cs(a)*.7)); t.add(ribbon([V((0, .11, .51)), V((0, .2, .58)) + d*.075, V((0, .36, .62)) + d*.03], (.02, .042, .005), d, .016), "metal" if k % 3 == 0 else "dark", k=.005)
    t.add(ball((0, .2, .57), .045), "glow", k=.004); t.add(torus((0, .02, .44), .042, .012, (50, 0, 0)), "metal", k=.004); c.sculpt("Tail0", "tail", t, .005, 1000)
    if extra: extra(c)
    c.paint_hide(TONES[hide])


def solarch_wings(c):
    """Broad feathered wings folded high on the back (step 329, R4-16): a gilded leading edge and two ranks of long flight feathers."""
    U = V((0, 1., 0))
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main")
        F = [V((0, 0, 0)), V((.35*s, .14, -.04)), V((.8*s, .22, 0)), V((1.3*s, .12, .12))]
        chain(w, [tup(p) for p in F], [.055, .045, .032, .012], "metal", .012)
        for j in range(9):
            q = 75 - 16*j; L = (.7, .8, .9, 1.0, 1.05, 1.0, .9, .78, .62)[j]; d = V((sn(q)*s, -.04, cs(q))); o = F[0]*(1 - j/8) + F[2]*(j/8) + V((0, .01, .02))
            w.add(ribbon([o, o + d*L*.45, o + d*L*.84, o + d*L], (.05, .085, .09, .014), U, .012), ("main", "accent")[j % 2], k=.008)
        for j in range(6):
            q = 60 - 22*j; L = .55 + .04*(j % 2); d = V((sn(q)*s, -.06, cs(q))); o = F[0]*.7 + F[1]*.3 + V((0, -.02, .1))
            w.add(ribbon([o, o + d*L*.5, o + d*L], (.045, .06, .012), U, .01), "dark" if j % 2 else "belly", k=.006)
        c.sculpt(f"Wing{i}", "wing", w, .0048, 3000, max_cell=.0085); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.52*s, 0, 0)), (f"Tip{i}", (.92*s, 0, 0))])


def solarch(c):
    """The Sun Royal (step 329, R4-16): the Dawn Lion grown great (the game scales it) with a pair of broad wings. Its corona mane is the
    breakable part (the Head's "mane" mesh)."""
    dawn_lion(c, solarch_wings, "solarch")


def tidemoth(c, extra=None, hide="tidemoth"):
    """The Moon's guard: a great owl-moth in ermine and moon-silver, the tide's phases drawn down both wings."""
    c.detail = .98
    b = Sculpt("main")
    b.add(blob((0, .03, -.12), (.2, .2, .24))); b.add(limb((0, .0, .05), (0, -.05, .34), .15, .1), k=.06)
    for r in range(3):                                                                    # ermine ruff
        for k in range(13): a = 360*(k + .5*r)/13; d = V((sn(a), cs(a), 0)); b.add(ribbon([d*.1 + V((0, .05, -.3 + .07*r)), d*(.23 + .012*r) + V((0, .04, -.25 + .08*r)), d*(.27 + .01*r) + V((0, .02, -.13 + .1*r))], (.035, .052, .005), d, .018), "belly" if (k + r) % 3 else "dark", k=.01)
    for k in range(4): b.add(torus((0, -.01 - .015*k, .1 + .075*k), .135 - .014*k, .022, (82, 0, 0)), "metal" if k == 1 else "dark", k=.01)
    b.add(ribbon([(0, -.06, -.34), (0, -.19, -.2), (0, -.2, .0)], (.07, .1, .02), (0, -1, -.4), .02), "accent", k=.008); b.add(ball((0, -.1, -.335), .05), "glow", k=.006); b.add(torus((0, -.1, -.335), .065, .013, (80, 0, 0)), "metal", k=.003)
    for s in (1., -1.):
        for k in range(3): z = -.2 + .13*k; chain(b, [(.1*s, -.12, z), (.2*s, -.24, z - .05), (.15*s, -.4, z - .02), (.17*s, -.48, z - .08)], [.03, .022, .016, .006], "dark", .006); b.add(torus((.175*s, -.32, z - .035), .024, .008), "metal", k=.003)
    c.sculpt("Hips", "body", b, .0055, 5200)
    h = Sculpt("main"); h.add(blob((0, .0, .0), (.135, .12, .13))); h.add(blob((0, -.05, -.1), (.06, .05, .06)), "belly", k=.02)
    for k in range(11): a = -110 + 22*k; d = V((sn(a), cs(a), 0)); h.add(ribbon([d*.08 + V((0, 0, -.09)), d*.14 + V((0, .0, -.05)), d*.185 + V((0, .01, .03))], (.03, .038, .005), d + V((0, 0, -.4)), .014), "belly" if k % 2 else "main", k=.008)
    h.carve(ball((.075, .015, -.095), .06), k=.012, slot="pupil", sym=True); chain(h, [(0, -.07, -.14), (0, -.13, -.18), (0, -.15, -.13), (0, -.11, -.13)], [.013, .012, .01, .007], "metal", .004)
    for s in (1., -1.):                                                                   # fern antennae
        P = [V((.05*s, .09, -.06)), V((.13*s, .25, -.14)), V((.25*s, .38, -.16)), V((.38*s, .42, -.1))]; chain(h, [tup(p) for p in P], [.014, .012, .009, .005], "metal", .005)
        for j in range(10): q = j/9*2.99; n = int(q); p = P[n]*(1 - q + n) + P[n + 1]*(q - n); L = .1*math.sin(.5 + 2.3*j/9); [h.add(ribbon([p, p + V((.02*s*e, L*.55*e, -.02)), p + V((.05*s, L*e, .0))], (.009, .014, .003), (0, 0, 1), .007), "belly", k=.003) for e in (1, -1)]
    h.add(ribbon([(0, .06, -.12), (0, .13, -.07), (0, .17, .01)], (.02, .04, .01), (0, .7, -.7), .012), "accent", k=.006); h.add(torus((0, .145, -.085), .034, .009, (60, 0, 0)), "metal", k=.003); c.sculpt("Head", "head", h, .0045, 3200, max_cell=.008); eyes(c, "Head", [(.076, .015, -.098, .05)], (.3, .3))
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main"); U = V((0, 1., 0))
        F = [V((-.04*s, 0, -.04)), V((.28*s, .05, -.34)), V((.58*s, .05, -.42)), V((.85*s, .0, -.34))]; chain(w, [tup(p) for p in F], [.04, .032, .022, .008], "accent", .01)
        for j in range(9):                                                                # forewing panels between veins, ragged hem
            t = j/8; a = F[0]*(1 - t)**2 + 2*F[1]*t*(1 - t) + F[3]*t*t; e = V(((.2 + .66*t)*s, -.01, .16 - .36*t + .03*(j % 2))); m = (a + e)/2 + V((0, .015, 0)); w.add(ribbon([a, m, e, e + (e - m)*.16], (.05, .075, .07, .012), U, .011), ("main", "belly", "main", "dark")[j % 4], k=.008); chain(w, [tup(a + U*.012), tup(m + U*.012), tup(e + U*.008)], [.009, .007, .004], "metal" if j % 3 == 0 else "dark", .004)
        for j in range(7):                                                                # hindwing with a swallowtail
            q = 70 - 15*j; L = (.5, .54, .58, .62, .74, .56, .42)[j]; d = V((sn(q)*s, 0, cs(q))); o = V((.03*s, -.025, .06)); w.add(ribbon([o, o + d*L*.45, o + d*L*.84, o + d*L], (.04, .07, .075, .012), U, .011), "dark" if j % 2 else "main", k=.008); chain(w, [tup(o + U*.012), tup(o + d*L*.8 + U*.01)], [.008, .004], "belly", .004)
        for e in (1., -1.):                                                               # the moon eye, above and below
            p = V((.56*s, .028*e, -.16)); w.add(cyl(tup(p - U*.01*e), tup(p + U*.006*e), .115, .004), "dark", k=.004); w.add(torus(tup(p), .112, .012), "metal", k=.003); w.add(blob(tup(p + U*.006*e), (.068, .012, .068)), "glow", k=.003); w.add(blob(tup(p + V((.03*s, .012*e, -.015))), (.056, .012, .056)), "dark", k=.003)                       # crescent
            for k, (x, z, r) in enumerate(((.3, -.12, .026), (.42, -.15, .034), (.72, -.2, .032), (.8, -.24, .022))): w.add(blob((x*s, .02*e, z), (r, .012, r)), "glow" if k % 3 else "belly", k=.003)
        c.sculpt(f"Wing{i}", "wing", w, .0048, 3600, max_cell=.0085); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.29*s, 0, 0)), (f"Tip{i}", (.43*s, 0, 0))])
    t = Sculpt("main"); t.add(limb((0, 0, -.04), (0, -.02, .16), .095, .055))
    for k in range(3): t.add(torus((0, -.005*k, .02 + .06*k), .085 - .014*k, .015, (90, 0, 0)), "dark" if k != 1 else "metal", k=.006)
    for k in range(7): a = -60 + 20*k; t.add(ribbon([(0, -.02, .12), (sn(a)*.07, -.03, .22), (sn(a)*.15, -.05, .32 + .03*(k % 2))], (.02, .028, .004), (0, 1, 0), .011), "belly", k=.006)
    c.sculpt("Tail0", "tail", t, .0045, 900)
    if extra: extra(c)
    c.paint_hide(TONES[hide])



def crescent(s, centre, R, a0, a1, w, normal, up, slot="metal", n=7, thick=.012):
    """A crescent blade: an arc of radius R round `centre` from angle a0 to a1 (degrees, in the plane of `up` and
    normal x up), widest in the middle and drawn to a point at both horns."""
    centre, nv, up = V(centre, float), V(normal, float), V(up, float); right = np.cross(up, nv); right /= np.linalg.norm(right)
    pts = [tup(centre + (up*cs(a0 + (a1 - a0)*k/(n - 1)) + right*sn(a0 + (a1 - a0)*k/(n - 1)))*R) for k in range(n)]
    s.add(ribbon(pts, [max(.004, w*math.sin(math.pi*k/(n - 1))) for k in range(n)], tup(nv), thick), slot, k=.006)


class Moon:
    """One of the Lunarch's two silver crescents (step 662), in the space of Wing<i>: the part of a circle left when a second one is
    taken out of it, so it is thick at the belly and comes to a point at both horns by itself. Swept as a mesh, not sculpted: the
    ridge and the two grooves stay crisp for few triangles. Angles run from the belly (0): below it the front horn, above the back."""
    C, R, W, HORN, TURN, H, Y = (.4, -.03), .61, .255, 93., -6., .1, .045   # centre, radius, belly width, horn angle, turn, height, level
    # across the top from the outer rim (0) to the inner (1): height, brightness, and the height with no groove (at the horns)
    TOP = [(0., 0., .4, 0.), (.05, .36, .7, .36), (.13, .62, 1.05, .62), (.19, .72, 1.25, .72), (.215, .4, .12, .77), (.33, .46, .1, .87), (.36, .9, 1.1, .9),
           (.47, .97, 1.3, .97), (.56, 1., 1.4, 1.), (.6, .95, .7, .95), (.72, .66, .48, .66), (.75, .34, .1, .6), (.84, .25, .1, .44), (.87, .38, .55, .38), (1., 0., .3, 0.)]
    UNDER = [(.85, -.4, .4, -.4), (.5, -.62, .5, -.62), (.15, -.4, .5, -.4)]

    def __init__(self, s):
        k = cs(self.HORN); self.s = s; t = (self.R**2 - (self.R - self.W)**2)/(2*(self.R - self.W) - 2*self.R*k)   # both circles meet at the horns
        self.t, self.r = t, self.R - self.W + t

    def across(self, a):
        """The outer and the inner rim at an angle, from the outer circle's centre."""
        k = cs(a); return self.R, -self.t*k + math.sqrt(max(self.r**2 - (self.t*sn(a))**2, 0.))

    def put(self, a, rad, y): return V(((self.C[0] + rad*cs(a + self.TURN))*self.s, self.Y + y, self.C[1] + rad*sn(a + self.TURN)))

    def tall(self, a): o, i = self.across(a); return self.H*max((o - i)/self.W, 0.)**.75

    def at(self, a, u, lift=None):
        """A point on the top (or, for a lift below 0, the underside), `u` across from the outer rim, raised by `lift`."""
        o, i = self.across(a); h = self.tall(a); T = self.TOP
        if lift is None: return self.put(a, o + (i - o)*u, 0.)
        y = np.interp(u, [p[0] for p in T], [p[3] for p in T])*h if lift >= 0 else -.55*h*math.sin(math.pi*u)
        return self.put(a, o + (i - o)*u, y + lift)

    def collar(self, a, half, off):
        """A band round the moon at an angle, fitted to its section."""
        mid = self.at(a, .5, 0.); n = self.put(a + 90, 1., 0.) - self.put(a + 90, 0., 0.); T = self.TOP
        def fn(p):
            x, z = p[:, 0]*self.s - self.C[0], p[:, 2] - self.C[1]; rad = np.hypot(x, z); q = np.degrees(np.arctan2(z, x)) - self.TURN
            o = self.R; i = -self.t*np.cos(np.radians(q)) + np.sqrt(np.maximum(self.r**2 - (self.t*np.sin(np.radians(q)))**2, 0)); u = np.clip((o - rad)/(o - i), 0, 1)
            h = self.H*np.maximum((o - i)/self.W, 0)**.75; y = p[:, 1] - self.Y; up = np.interp(u, [k[0] for k in T], [k[3] for k in T])*h; dn = -.62*h*np.sin(np.pi*u)
            return np.maximum(np.maximum(np.maximum(rad - o, i - rad), np.maximum(y - up, dn - y)*.75) - off, np.abs((p - mid) @ n) - half)
        from kit import Shape
        r = self.W*.75; return Shape(fn, mid - r, mid + r)

    def build(self, c, joint, n=26):
        ring = self.TOP + self.UNDER; m = len(ring); verts, faces, tint = [], [], []; A = [self.HORN*math.sin(math.pi*(k/n - .5)) for k in range(n + 1)]
        def cut(a): x = min(max((self.across(a)[0] - self.across(a)[1])/self.W*3.2 - .9, 0.), 1.); return x*x*(3 - 2*x)      # the grooves run out before the horns
        for a in A:
            o, i = self.across(a); h = self.tall(a); g = cut(a)
            for u, y, _, flat in ring: verts.append(self.put(a, o + (i - o)*u, (flat + (y - flat)*g)*h + (0. if o - i > .004 else 0.)))
        lit = lambda a, j: (lambda g, e, u: e if e > .2 else e*g + .85*(1 - g))(cut(a), ring[j][2], ring[j][0])
        for k in range(n):
            for j in range(m):
                q = [k*m + j, k*m + (j + 1) % m, (k + 1)*m + (j + 1) % m, (k + 1)*m + j]; e = [lit(A[k], j), lit(A[k], (j + 1) % m), lit(A[k + 1], (j + 1) % m), lit(A[k + 1], j)]
                if self.s < 0: q, e = q[::-1], e[::-1]
                faces.append(q); tint.append(e)
        import kit
        ob = kit.new_object(f"{joint}__moon", np.array(verts), faces, [kit.SLOTS.index("claw")]*len(faces), c.origin(joint), c.colors, sharp_deg=32)
        ob.data.color_attributes.new("Moon", "FLOAT_COLOR", "CORNER").data.foreach_set("color", np.array([(e, e, e, 1.) for f in tint for e in f], np.float32).ravel())
        c.objects.append(ob)


def moon_shade(c):
    """Bakes each moon's own light and dark (Moon.TOP) over its painted hide: bright silver on the ridge and the outer curve, a darker
    inner bevel, near-black grooves, and a little cooler where it darkens."""
    for ob in c.objects:
        at = ob.data.color_attributes.get("Moon")
        if at is None: continue
        n = len(ob.data.loops); e = np.empty(n*4, np.float32); at.data.foreach_get("color", e); e = e.reshape(-1, 4)[:, :1]
        hide = ob.data.color_attributes["Hide"]; h = np.empty(n*4, np.float32); hide.data.foreach_get("color", h); h = h.reshape(-1, 4)
        slot = np.repeat([p.material_index for p in ob.data.polygons], [p.loop_total for p in ob.data.polygons]); on = np.array([m.name == "claw" for m in ob.data.materials])[slot] & (e[:, 0] > 0)
        cool = np.array([[.9, .93, 1.1]]); h[on, :3] = np.clip(h[on, :3]*1.3*(e[on]*(1 - (1 - e[on])*(1 - cool))), 0, 1); hide.data.foreach_set("color", h.ravel())
        ob.data.color_attributes.remove(ob.data.color_attributes["Moon"]); ob.data.color_attributes.active_color = ob.data.color_attributes["Hide"]


def lunarch_regalia(c):
    """The Moon Royal (step 337): the moon-disk on its back (mesh "disk": hidden when it breaks), a carved silver crescent moon
    gripped by each wing (step 662), a crescent crown behind the head and long tide-veils from the tail."""
    d = Sculpt("belly")                                                                 # the moon-disk, tilted up off the back
    d.add(cyl((0, .38, .1), (0, .45, .14), .31, .03)); d.add(torus((0, .45, .14), .31, .018, (80, 0, 0)), "metal", k=.004)
    for k, (x, z, r) in enumerate(((.12, .05, .06), (-.1, .18, .05), (.02, .24, .035), (-.16, .02, .03), (.17, .2, .03))):
        d.carve(ball((x, .47 + .02*z, .14 + (z - .12)*.98), r), k=.01, slot="dark")
    d.add(cyl((0, .36, .09), (0, .38, .1), .26, .01), "glow", k=.004)
    for k in range(8): a = 45*k; d.add(tip((sn(a)*.31, .45 + cs(a)*.05, .14 + cs(a)*.3), (sn(a)*.44, .45 + cs(a)*.07, .14 + cs(a)*.42), .022), "metal", k=.004)
    c.sculpt("Hips", "disk", d, .005, 1700)
    for i in range(2):                                                                  # two carved silver moons, one gripped by each wing (step 662)
        s = side(c, f"Wing{i}"); m = Moon(s); m.build(c, f"Wing{i}"); w = Sculpt("accent"); g = Sculpt("metal")
        for q, u, k, bone in ((-31, .2, 1., [(.4, .05, -.39), (.58, .055, -.425), (.7, .055, -.41)]), (27, .58, .72, [(.5, .03, -.06), (.6, .05, .02), (.7, .055, .1)])):
            r = m.at(q, 1.03, .012); chain(w, [(x*s, y, z) for x, y, z in bone] + [tup(r)], [.02, .03*k, .034*k, .042*k], k=.02)     # the wing's own bone swells into a knuckle
            for e in (1., -1.):                                                         # and closes two fingers over the moon
                chain(w, [tup(r)] + [tup(m.at(q + 6*e*(1.2 - j), 1. - (1. - u)*j, .012)) for j in (.35, .7, 1.)], [.032*k, .025*k, .019*k, .007], k=.01)
        g.add(m.collar(-31, .02, .01), k=.003)                                          # the leading edge's grip has a dark gold band between them
        c.sculpt(f"Wing{i}", "grips", w, .0048, 520, max_cell=.009); c.sculpt(f"Wing{i}", "collars", g, .0045, 150, max_cell=.007)
    h = Sculpt("metal"); crescent(h, (0, .2, .06), .2, -120, 120, .05, (0, 0, 1), (0, 1, 0)); h.add(ball((0, .41, .06), .03), "glow", k=.004)
    c.sculpt("Head", "halo", h, .004, 900)
    t = Sculpt("dark")
    for k in range(5): a = -40 + 20*k; t.add(ribbon([(sn(a)*.05, -.02, .12), (sn(a)*.14, -.1, .42), (sn(a)*.2, -.2, .72 + .06*(k % 2))], (.03, .05, .006), (0, 1, .3), .01), "dark" if k % 2 else "belly", k=.006)
    c.sculpt("Tail0", "veils", t, .005, 800)


def lunarch(c):
    """The Moon Royal (step 330, R4-18; its own art since step 337): the Tidemoth grown vast (the game scales it), with its regalia."""
    tidemoth(c, lunarch_regalia, "lunarch"); moon_shade(c)


def astrarch(c):
    """The Star Royal (redrawn in step 642, owner's pick "the Wheel"): a stag-shaped hole in the night sky. Near-black, a few large
    stars, heavy shoulders under a pale mane; its two antlers close into one great ring behind the head, with the crown (mesh
    "crown": hidden when it breaks) standing inside it. The Starstag's skeleton, its own shape."""
    c.bend_along("Hips", [("Hips", (0, .12, -.46)), ("Neck", (0, .44, -.7))]); c.detail = .9
    def hoof(g, x, y, z, w=1.):
        for e in (1., -1.): g.add(tip((x + .024*e*w, y + .06, z + .01), (x + .036*e*w, y - .05, z - .1), .062*w), "metal", k=.006)
        g.add(torus((x, y + .1, z + .01), .056*w, .014), "metal", k=.004); g.add(limb((x, y + .2, z + .02), (x, y + .06, z + .02), .045, .066*w), "belly", k=.01)
        for k in range(8): q = 45*k; g.add(ribbon([(x + sn(q)*.035, y + .23, z + .02 + cs(q)*.035), (x + sn(q)*.08, y + .12, z + .02 + cs(q)*.08), (x + sn(q)*.09, y + .02, z + .03 + cs(q)*.09)], (.024, .036, .005), (sn(q), .2, cs(q)), .014), "belly", k=.006)
    def bigstar(g, at, r, n):                                                            # a star cut wide enough for the arena camera
        n = V(n, float); n /= np.linalg.norm(n); u = np.cross(n, (0, 0, 1.)); u /= np.linalg.norm(u); v = np.cross(u, n); at = V(at) + n*.012
        for k in range(8): q = 45*k; d = v*cs(q) + u*sn(q); L = r*(1 if k % 2 == 0 else .5); g.add(limb(tup(at), tup(at + d*L), r*.2, .008), "belly", k=.012)
        g.add(ball(tup(at + n*.015), r*.24), "glow", k=.004)
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((0, .08, 0), (.155, .29, .235))); g.add(blob((.05*s, .02, .08), (.1, .2, .13)), k=.05); g.add(limb((.01*s, -.08, -.04), (.02*s, -.3, -.02), .115, .07), k=.06)
        g.add(limb((.02*s, -.3, -.02), (.02*s, -.42, .12), .066, .046), k=.02); g.add(limb((.02*s, -.42, .12), (.02*s, -.72, .02), .046, .04), k=.02); g.add(tip((.02*s, -.4, .14), (.02*s, -.35, .23), .046), "metal", k=.01)
        hoof(g, .02*s, -.75, .0); bigstar(g, _hit(g, V((.7*s, .14, .02)), V((-s, 0, 0))), .15, (s, .35, .1)); g.carve(rbox((0, -.88, 0), (.4, .09, .4), 0.), k=.005)
        c.sculpt(f"Leg{i}", "leg", g, .0065, 1700); c.bend(f"Leg{i}", g, .02, {f"Leg{i}": ((0, .08, 0), (.02*s, -.4, .1)), f"Shin{i}": ((.02*s, -.44, .12), (.02*s, -.8, 0))})
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((.02*s, .02, .02), (.135, .26, .19))); a.add(limb((0, -.1, .02), (0, -.48, -.02), .1, .056), k=.04); a.add(ball((0, -.49, -.03), .064), k=.02); a.add(limb((0, -.5, -.02), (0, -.93, .02), .046, .041), k=.015)
        hoof(a, 0, -.985, 0); a.add(cyl((0, -.62, 0), (0, -.72, .01), .058, .01), "metal", k=.005); a.add(ball((0, -.67, -.055), .02), "glow", k=.003)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1600); c.bend(f"Arm{i}", a, .02, {f"Arm{i}": ((0, 0, 0), (0, -.47, -.02)), f"Fore{i}": ((0, -.5, -.02), (0, -.98, 0))})
    b = Sculpt("main")                                                                   # heavy shoulders and withers, a hollow flank, strong haunches
    b.add(blob((0, .1, -.36), (.34, .42, .36))); b.add(blob((0, .4, -.28), (.21, .2, .3)), k=.12); b.add(blob((0, .06, .06), (.23, .25, .42)), k=.12); b.add(blob((0, .07, .4), (.265, .27, .27)), k=.1); b.add(blob((.2, .16, -.34), (.15, .26, .2), (0, 0, -12)), k=.05, sym=True)
    chain(b, [(0, .2, -.5), (0, .42, -.68), (0, .57, -.76)], [.26, .18, .12], k=.08)
    for k in range(4): b.carve(limb((.215, .16, -.02 + .08*k), (.225, -.06, .03 + .08*k), .012), k=.035, sym=True)
    for r in range(4):                                                                   # the starlit mane: a deep fall under the throat,
        for k in range(13):
            q = 360*(k + .5*(r % 2))/13; d = V((sn(q), 0, -cs(q))); L = .22 + .15*(1 + cs(q)); o = V((0, .52 - .1*r, -.72 + .06*r)); w = .13 + .035*r
            b.add(ribbon([o + d*w*.7, o + d*(w + .1) + V((0, -L*.35, 0)), o + d*(w + .08) + V((0, -L*(1 + .12*(k % 2)), 0))], (.05, .072, .008), tup(d + V((0, .5, 0))), .024), "belly", k=.01)
    for r in range(2):                                                                   # and a cape over the withers, for the camera above
        for k in range(11):
            q = -100 + 20*k + 8*r; d = V((sn(q), 0, cs(q))); o = V((0, .56 - .02*r, -.6 + .05*r))
            b.add(ribbon([o + d*.1, o + d*(.3 + .07*(1 - r)) + V((0, .05 - .05*r, 0)), o + d*(.47 + .11*(1 - r) + .04*(k % 2)) + V((0, -.12 - .18*abs(sn(q)), 0))], (.055, .08, .009), (0, 1, 0), .028), "belly", k=.01)
    st = Sculpt("belly")
    for s in (1., -1.):                                                                  # one constellation down each side, few stars and large
        P = [_hit(b, V((.7*s, y, z)), V((-s, -.35, 0))/math.hypot(1, .35)) for y, z in ((.5, -.02), (.32, .2), (.5, .42))]
        for p, q in zip(P, P[1:]): m = _hit(b, (p + q)/2 + V((.2*s, .16, 0)), V((-s, -.8, 0))/math.hypot(1, .8)); st.add(limb(tup(p), tup(m), .011), "metal", k=.003); st.add(limb(tup(m), tup(q), .011), "metal", k=.003)
        for p, r in zip(P, (.17, .12, .2)): bigstar(st, p, r, (s, .8, 0))
    c.sculpt("Hips", "body", b, .0085, 6000); c.sculpt("Hips", "stars", st, .005, 1300, max_cell=.009)
    h = Sculpt("main"); h.add(blob((0, .03, 0), (.12, .13, .16))); h.add(limb((0, .02, -.08), (0, -.06, -.36), .1, .056), k=.04); h.add(limb((0, -.05, -.06), (0, -.1, -.3), .066, .038), k=.02); h.add(blob((0, -.075, -.385), (.058, .05, .05)), "dark", k=.02)
    h.carve(blob((.03, -.07, -.425), (.012, .016, .02)), k=.006, slot="pupil", sym=True); h.carve(limb((.045, -.105, -.38), (.066, -.085, -.24), .006), k=.008, sym=True)
    h.add(ribbon([(0, .15, -.04), (0, .09, -.18), (0, .01, -.33)], (.05, .05, .012), (0, 1, -.3), .016), "belly", k=.008); star(h, (0, .17, -.1), .15, (0, .9, -.4), 4, "belly")
    for s in (1., -1.):
        h.add(blob((.076*s, .078, -.11), (.05, .024, .058), (10, -10*s, 18*s)), k=.012); h.add(ribbon([(.09*s, .07, .05), (.22*s, .06, .09), (.33*s, .0, .14)], (.035, .055, .006), (0, .4, -1), .018), k=.012); h.paint(ribbon([(.12*s, .07, .03), (.22*s, .06, .065), (.3*s, .01, .11)], (.016, .03, .006), (0, .4, -1), .022), "belly")
    h.carve(ball((.08, .045, -.12), .03), k=.008, slot="pupil", sym=True)
    for k in range(5): h.add(ribbon([(.02*(k - 2), -.11, -.24 + .04*k), (.027*(k - 2), -.21, -.22 + .04*k), (.02*(k - 2), -.3, -.17 + .04*k)], (.02, .028, .004), (0, 0, -1), .013), "belly", k=.006)
    c.sculpt("Head", "head", h, .005, 2900); eyes(c, "Head", [(.082, .045, -.124, .025)], (.6, .3))
    an = Sculpt("dark"); C = V((0, .84, .28)); R = 1.; u = V((0, sn(40), cs(40)))        # the wheel leans back 50 degrees: clear of the back when the head goes up
    ring = lambda s, q, m=1.: C + V((sn(q)*s*R*m, 0, 0)) - u*cs(q)*R*m
    for s in (1., -1.):
        A = [46 + 9.6*k for k in range(14)]; W = [.066 - .00022*(k - 3)**2*1.4 for k in range(13)] + [.012]
        beam = [V((.06*s, .11, .02)), V((.14*s, .14, -.08)), V((.27*s, .16, -.17)), V((.42*s, .2, -.23)), V((.57*s, .28, -.255))]
        chain(an, [tup(p) for p in beam + [ring(s, q) for q in A]], [.06, .064, .068, .068, .068] + W, k=.016)
        for q in (66, 106, 146): an.add(limb(tup(ring(s, q - 1.1)), tup(ring(s, q + 1.1)), .079 - .00012*q), "metal", k=.004)   # gold bands
        E = []
        for k, q in enumerate((56, 76, 96, 116, 136, 156)):                              # gold tines, long and short, a star on each
            L = .36 if k % 2 == 0 else .24; e = ring(s, q + 6, 1 + L); E.append(e); chain(an, [tup(ring(s, q - 1)), tup(ring(s, q, 1 + L*.5)), tup(e)], [.05, .034, .009], "metal", .012); an.add(ball(tup(e), .046), "glow", k=.004)
            if k % 2: chain(an, [tup(ring(s, q)), tup(ring(s, q + 4, .86)), tup(ring(s, q + 5, .7))], [.042, .028, .008], "metal", .012)
        for p, q in zip(E, E[1:]): an.add(limb(tup(p), tup(q), .0115), "metal", k=.002)  # threads between the stars
    c.sculpt("Head", "antlers", an, .005, 6200, max_cell=.0105)
    cr = Sculpt("metal"); o = V((0, .3, .1))
    for k in range(7):
        d = V((sn(360*k/7), 0, cs(360*k/7))); H = .62 if k % 2 else .44; e = o + d*(.18 + .09*(k % 2)) + V((0, H, 0)); m = o + d*.27 + V((0, H*.5, 0))
        chain(cr, [tup(o + d*.2), tup(m), tup(e)], [.036, .028, .009], k=.012); cr.add(ball(tup(e), .042), "glow", k=.004)
    cr.add(torus(tup(o), .2, .02, (90, 0, 0)), "metal", k=.003); cr.add(torus(tup(o + V((0, .07, 0))), .215, .009, (90, 0, 0)), "metal", k=.003); c.sculpt("Head", "crown", cr, .005, 2700, max_cell=.0095)
    t = Sculpt("belly"); t.add(limb((0, 0, -.06), (0, .01, .06), .06, .04), "main")
    for k in range(9): q = -48 + 12*k; t.add(ribbon([(0, 0, -.02), (sn(q)*.12, .05, .12), (sn(q)*.2, -.06, .27), (sn(q)*.19, -.24, .33 + .04*(k % 2))], (.035, .055, .05, .006), (0, 1, .4), .018), k=.01)
    c.sculpt("Tail0", "tail", t, .005, 900); c.paint_hide(TONES["astrarch"])


def starstag(c):
    """The Star's guard: a tall, gaunt stag of slate and starlight, constellations set in its flank, a whole sky in its antlers."""
    c.bend_along("Hips", [("Hips", (0, .12, -.46)), ("Neck", (0, .44, -.7))])
    c.detail = 1.05
    def hoof(g, x, y, z):
        for e in (1., -1.): g.add(tip((x + .02*e, y + .05, z + .01), (x + .028*e, y - .05, z - .07), .044), "metal", k=.006)
        for k in range(7): a = 51*k; g.add(ribbon([(x + sn(a)*.03, y + .16, z + .02 + cs(a)*.03), (x + sn(a)*.062, y + .08, z + .02 + cs(a)*.06), (x + sn(a)*.07, y + .0, z + .03 + cs(a)*.07)], (.02, .028, .004), (sn(a), .2, cs(a)), .012), "belly", k=.006)       # feathered fetlocks
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((0, .08, .0), (.125, .27, .2))); g.add(limb((.01*s, -.08, -.04), (.02*s, -.3, -.02), .095, .058), k=.06); g.add(limb((.02*s, -.3, -.02), (.02*s, -.42, .12), .055, .036), k=.02); g.add(limb((.02*s, -.42, .12), (.02*s, -.7, .02), .036, .032), k=.015); hoof(g, .02*s, -.735, .0)
        seam(g, [(.11*s, .2, -.1), (.13*s, .08, .02), (.1*s, -.1, .02)], .009); g.add(tip((.02*s, -.4, .14), (.02*s, -.34, .25), .03), "accent", k=.01); g.carve(rbox((0, -.88, 0), (.4, .09, .4), 0.), k=.005); c.sculpt(f"Leg{i}", "leg", g, .0065, 1500); c.bend(f"Leg{i}", g, .02, {f"Leg{i}": ((0, .08, 0), (.02*s, -.41, .11)), f"Shin{i}": ((.02*s, -.43, .11), (.02*s, -.75, 0))})
    b = Sculpt("main")
    b.add(blob((0, .03, -.38), (.24, .32, .3))); b.add(blob((0, .06, .02), (.21, .22, .42)), k=.1); b.add(blob((0, .06, .38), (.23, .25, .26)), k=.1); chain(b, [(0, .12, -.5), (0, .36, -.68), (0, .56, -.76)], [.19, .13, .1], k=.07); b.paint(blob((0, -.2, -.05), (.17, .14, .5)), "belly")
    for k in range(5): b.carve(limb((.17, .12, -.16 + .08*k), (.2, -.08, -.1 + .08*k), .011), k=.035, sym=True)
    for r in range(4):                                                                    # the great pale mane under the throat
        for k in range(7): a = -72 + 24*k + 8*(r % 2); y = .46 - .12*r; z = -.74 + .07*r; d = V((sn(a), 0, -cs(a))); b.add(ribbon([V((0, y, z + .06)) + d*.1, V((0, y - .1, z + .06)) + d*(.15 + .012*r), V((0, y - .25, z + .05)) + d*(.14 + .01*r)], (.04, .052, .006), d, .02), "belly", k=.012)
    for k in range(8): b.add(ribbon([(.02*(-1)**k, .62 - .05*k, -.68 + .05*k), (.05*(-1)**k, .68 - .055*k, -.58 + .06*k), (.07*(-1)**k, .6 - .05*k, -.44 + .06*k)], (.025, .04, .005), (.2*(-1)**k, 1, .4), .016), "dark", k=.01)
    for s in (1., -1.):                                                                   # constellations
        P = [(.2*s, .26, -.46), (.24*s, .1, -.32), (.21*s, .16, -.1), (.215*s, .08, .1), (.23*s, .18, .3), (.2*s, .02, .42)]
        for p, q in zip(P, P[1:]): b.add(limb(p, q, .006), "metal", k=.003)
        for k, p in enumerate(P): star(b, p, .05 if k % 2 else .035, (s, .15, 0), 4) if k % 2 else b.add(ball(p, .022), "glow", k=.004)
        b.add(ribbon([(.1*s, .32, -.42), (.22*s, .24, -.42), (.27*s, .04, -.46)], (.1, .14, .02), (s, .6, 0), .02), "accent", k=.01)
    c.sculpt("Hips", "body", b, .0085, 5400)
    h = Sculpt("main"); h.add(blob((0, .03, .0), (.1, .11, .14))); h.add(limb((0, .02, -.08), (0, -.05, -.32), .085, .05), k=.04); h.add(blob((0, -.06, -.34), (.052, .045, .05)), "belly", k=.015); h.add(limb((0, -.05, -.06), (0, -.09, -.28), .055, .032), "belly", k=.02); h.carve(blob((0, -.085, -.33), (.06, .009, .08), (-10, 0, 0)), k=.006, slot="pupil"); h.carve(ball((.028, -.04, -.375), .012), k=.008, slot="pupil", sym=True)
    h.add(ribbon([(0, .13, -.02), (0, .085, -.16), (0, .01, -.3)], (.05, .05, .012), (0, 1, -.3), .016), "accent", k=.008); star(h, (0, .12, -.1), .065, (0, .9, -.4), 4)                 # bone blaze, brow star
    for s in (1., -1.): h.add(blob((.065*s, .065, -.1), (.045, .02, .05), (10, -10*s, 18*s)), k=.012); h.add(ribbon([(.08*s, .08, .05), (.19*s, .11, .07), (.29*s, .07, .1)], (.03, .05, .006), (0, .4, -1), .016), k=.012); h.paint(ribbon([(.1*s, .085, .035), (.19*s, .11, .05), (.26*s, .08, .08)], (.015, .028, .006), (0, .4, -1), .02), "belly")
    h.carve(ball((.068, .04, -.11), .026), k=.008, slot="pupil", sym=True)
    for k in range(4): h.add(ribbon([(.02*(k - 1.5), -.1, -.24 + .05*k), (.025*(k - 1.5), -.18, -.22 + .05*k), (.02*(k - 1.5), -.25, -.18 + .05*k)], (.018, .024, .004), (0, 0, -1), .012), "belly", k=.006)
    c.sculpt("Head", "head", h, .005, 2600); eyes(c, "Head", [(.07, .04, -.114, .021)], (.6, .3))
    an = Sculpt("accent")
    for s in (1., -1.):
        M = [V((.05*s, .12, .03)), V((.15*s, .28, .13)), V((.32*s, .5, .16)), V((.36*s, .76, .06)), V((.27*s, .96, -.06))]; chain(an, [tup(p) for p in M], [.036, .032, .027, .021, .008], k=.012)
        for (p, q, e) in ((V((.1*s, .2, .08)), V((.15*s, .25, -.1)), V((.12*s, .38, -.2))), (V((.24*s, .4, .15)), V((.28*s, .46, -.04)), V((.22*s, .6, -.14))), (V((.35*s, .6, .13)), V((.5*s, .68, .1)), V((.56*s, .84, .02))), (V((.36*s, .74, .07)), V((.46*s, .88, .06)), V((.46*s, 1.02, -.02))), (V((.3*s, .48, .16)), V((.42*s, .5, .26)), V((.48*s, .62, .34)))):
            chain(an, [tup(p), tup(q), tup(e)], [.024, .019, .008], k=.012); an.add(ball(tup(e), .027), "glow", k=.004); an.add(torus(tup(e*.9 + q*.1), .022, .007, (20, 0, 0)), "metal", k=.003)
        star(an, (.27*s, .97, -.06), .08, (0, .1, -1), 4)
        for k in range(3): p = M[1]*(1 - k*.5) + M[3]*k*.5 if k != 1 else M[2]; an.add(torus(tup(p), .031, .009, (20, 0, 30*s)), "metal", k=.003)
        for (p, q) in (((.12*s, .38, -.2), (.22*s, .6, -.14)), ((.56*s, .84, .02), (.46*s, 1.02, -.02)), ((.22*s, .6, -.14), (.27*s, .97, -.06)), ((.46*s, 1.02, -.02), (.27*s, .97, -.06))): an.add(limb(p, q, .0055), "metal", k=.002)       # threads between the stars
    c.sculpt("Head", "antlers", an, .005, 3600, max_cell=.0085)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((0, -.02, .02), (.095, .2, .13))); a.add(limb((0, -.1, .02), (.0, -.48, -.02), .075, .046), k=.04); a.add(ball((0, -.49, -.03), .05), k=.02); a.add(limb((0, -.5, -.02), (0, -.93, .02), .037, .033), k=.015); hoof(a, 0, -.985, .0); a.add(cyl((0, -.6, -.0), (0, -.76, .01), .047, .01), "metal", k=.005); a.add(ball((0, -.68, -.045), .018), "glow", k=.003); seam(a, [(.08*s, .12, -.04), (.1*s, -.04, .0), (.07*s, -.22, .0)], .008)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1400); c.bend(f"Arm{i}", a, .02, {f"Arm{i}": ((0, 0, 0), (0, -.47, -.02)), f"Fore{i}": ((0, -.5, -.02), (0, -.98, 0))})
    t = Sculpt("belly")
    for k in range(9): a = -48 + 12*k; t.add(ribbon([(0, .0, -.04), (sn(a)*.1, .04, .1), (sn(a)*.16, -.06, .22), (sn(a)*.14, -.2, .25 + .02*(k % 2))], (.03, .045, .04, .005), (0, 1, .4), .016), "belly" if k % 2 else "dark", k=.01)
    c.sculpt("Tail0", "tail", t, .005, 600); c.paint_hide(TONES["starstag"])


def aurorawing(c):
    """The Stormwing at the end of its road: a long-plumed sky hawk with star-glass quills and the aurora for a train."""
    c.detail = 1.1
    b = Sculpt("main"); b.add(blob((0, .0, .05), (.16, .155, .34))); b.add(blob((0, -.02, -.17), (.175, .18, .2)), k=.08); b.add(limb((0, .04, -.26), (0, .11, -.41), .115, .095), k=.07)
    for r in range(4):
        for k in range(11): a = 360*(k + .5*(r % 2))/11; d = V((sn(a), cs(a), 0)); R = (.1, .155, .17, .155)[r]; z = -.36 + .12*r; b.add(ribbon([d*R + V((0, .06 - .03*r, z)), d*(R + .035) + V((0, .05 - .03*r, z + .07)), d*(R + .02) + V((0, .03 - .02*r, z + .17))], (.036, .048, .006), d, .015), "belly" if (cs(a) < -.2) else ("main", "dark")[(k + r) % 3 == 0], k=.008)
    b.add(ribbon([(0, .0, -.38), (0, -.13, -.33), (0, -.2, -.16)], (.08, .1, .015), (0, -.4, -1), .02), "metal", k=.008); star(b, (0, -.1, -.375), .07, (0, -.3, -1), 4, "accent")
    for k in range(4): shard(b, (0, .16 - .01*k, -.06 + .1*k), (0, 1, .9), .17 - .02*k, .026)
    for s in (1., -1.):
        chain(b, [(.08*s, -.13, .08), (.1*s, -.27, .04), (.105*s, -.39, -.02)], [.06, .028, .026], "metal", .02); seam(b, [(.15*s, .08, -.12), (.17*s, .03, .06), (.13*s, .05, .26)], .009)
        for k in range(3): x = .105*s + (k - 1)*.05; b.add(limb((.105*s, -.39, -.02), (x, -.405, -.1), .02, .017), "metal", k=.01); b.add(tip((x, -.4, -.1), (x*1.06, -.49, -.18), .02), "claw", k=.004)
    c.sculpt("Hips", "body", b, .0058, 5000)
    h = Sculpt("main"); h.add(blob((0, .0, -.04), (.11, .105, .15))); chain(h, [(0, .0, -.15), (0, .0, -.26), (0, -.05, -.34)], [.06, .045, .026], "metal", .02); h.add(tip((0, -.03, -.33), (0, -.14, -.355), .027), "metal", k=.02); h.add(limb((0, -.07, -.12), (0, -.095, -.25), .034, .014), "metal", k=.012); h.carve(blob((0, -.058, -.23), (.05, .011, .11), (-6, 0, 0)), k=.006, slot="pupil")
    h.add(blob((.065, .065, -.11), (.052, .02, .07), (14, -12, 16)), "accent", k=.012, sym=True); h.carve(ball((.084, .022, -.13), .03), k=.008, slot="pupil", sym=True)
    for k in range(7): x = (k - 3)*.03; L = .4 - .055*abs(k - 3); h.add(ribbon([(x*.6, .08, -.08), (x*1.4, .16, .06), (x*2.1, .17 + .02*(k % 2), L*.6), (x*2.4, .12, L)], (.016, .032, .026, .004), (x*4, 1, 0), .011), "belly" if k % 2 else "dark", k=.005)            # swept crest
    halo(h, (0, .1, .12), .2, (80, 0, 0), .01, 8); c.sculpt("Head", "head", h, .0045, 3200, max_cell=.008); eyes(c, "Head", [(.084, .022, -.133, .026)])
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main"); chain(w, [(-.03*s, 0, 0), (.18*s, .035, -.1), (.36*s, .025, -.07), (.5*s, 0, 0)], [.06, .046, .036, .02], k=.02)
        for k in range(8): yaw = 94 - 11*k; L = (.36, .45, .5, .5, .47, .44, .4, .38)[k]; d = V((sn(yaw)*s, 0, cs(yaw))); o = V((.4*s - .012*k*s, -.004*k, -.02 + .011*k)); feather(w, o, d, L, .032, ("main", "dark")[k % 2], .03); w.add(limb(tup(o + V((0, .012, 0))), tup(o + d*L*.7 + V((0, .008, 0))), .006, .003), "metal", k=.003); w.add(blob(tup(o + d*L*.8 + V((0, .004, 0))), (.018, .012, .018)), "glow", k=.003)
        for k in range(7): feather(w, ((.03 + .055*k)*s, -.012, 0), (.16*s, 0, 1), .36 - .02*abs(k - 3), .04, "belly" if k % 2 else "main", .03)
        for k in range(7): feather(w, ((.02 + .06*k)*s, .02, -.06), (.28*s, .05, 1), .17, .038, "dark" if k % 3 == 1 else "main", .0)
        seam(w, [(.0, .045, -.06), (.18*s, .075, -.11), (.34*s, .06, -.08), (.48*s, .025, -.02)], .009)
        for k in range(3): shard(w, ((.2 + .1*k)*s, .03, -.1 + .02*k), (.5*s, .25, -1), .11 - .015*k, .016)
        c.sculpt(f"Wing{i}", "wing", w, .004, 3000, max_cell=.0075); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.35*s, 0, 0)), (f"Tip{i}", (.5*s, 0, 0))])
    t = Sculpt("main"); t.add(limb((0, 0, -.08), (0, 0, .08), .075, .042))
    for k in range(7): a = (k - 3)*9; L = (.4, .52, .66, .5, .66, .52, .4)[k]; d = V((sn(a), 0, cs(a))); q = V((cs(a), 0, -sn(a)))*.04*(-1)**k; t.add(ribbon([d*.03, d*L*.35 + q, d*L*.7 - q + V((0, .02, 0)), d*L], (.02, .036, .034, .006), (0, 1, 0), .01), ("belly", "main", "dark")[k % 3], k=.005); t.add(blob(tup(d*L*.9 + V((0, .004, 0))), (.022, .013, .03)), "glow", k=.003)
    c.sculpt("Tail0", "tail", t, .004, 1300, max_cell=.0075); c.paint_hide(TONES["aurorawing"])


def zenith_marshal(c):
    """The Warcaller risen: a horned herald in marble plate and gold, robes like a banner, carrying the star the pack follows."""
    c.detail = 1.0
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((.01*s, -.14, 0), (.14, .25, .155))); g.add(limb((.01*s, -.2, 0), (.02*s, -.5, -.03), .115, .085), k=.05); g.add(limb((.02*s, -.5, -.03), (.02*s, -.93, .01), .085, .068), k=.04)
        g.add(blob((.02*s, -.71, -.04), (.11, .2, .1)), "accent", k=.01); g.add(blob((.015*s, -.49, -.1), (.085, .1, .06)), "accent", k=.008); g.add(tip((.015*s, -.46, -.12), (.02*s, -.34, -.2), .05), "metal", k=.012); g.add(ball((.015*s, -.5, -.155), .022), "glow", k=.004)
        for y in (-.58, -.87): g.add(torus((.02*s, y, -.0), .108, .015), "metal", k=.005)
        g.add(blob((.02*s, -.97, -.08), (.105, .07, .19)), "accent", k=.02); g.add(tip((.02*s, -.98, -.22), (.02*s, -1.0, -.36), .055), "metal", k=.015); seam(g, [(.05*s, -.6, -.14), (.0, -.72, -.15), (.04*s, -.84, -.12)], .007); g.carve(rbox((0, -1.14, 0), (.4, .12, .5), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .0068, 1350); c.bend_along(f"Leg{i}", [(f"Leg{i}", (0, -.38, 0)), (f"Shin{i}", (0, -.56, 0)), (f"Shin{i}", (0, -.86, 0)), (f"Foot{i}", (0, -.95, 0))])
    b = Sculpt("main")
    b.add(blob((0, .02, .0), (.21, .17, .17))); b.add(limb((0, .05, 0), (0, .4, 0), .155, .19), k=.08); b.add(blob((0, .6, .0), (.3, .28, .21)), k=.08); b.add(limb((.3, .76, 0), (-.3, .76, 0), .11), k=.06); b.add(limb((0, .74, 0), (0, .94, -.06), .1, .085), k=.05)
    b.add(blob((.11, .62, -.1), (.17, .17, .13), (0, -12, 8)), "accent", k=.012, sym=True); b.add(blob((0, .4, -.09), (.17, .13, .13)), "accent", k=.012); star(b, (0, .57, -.245), .13, (0, 0, -1), 4)
    for k in range(3): b.add(limb((.15, .36 - .055*k, -.12), (0, .33 - .055*k, -.2), .016), "metal", k=.005, sym=True)
    b.add(torus((0, .12, .0), .2, .03), "metal", k=.008); b.add(blob((0, .12, -.2), (.06, .06, .025)), "metal", k=.006); b.add(ball((0, .12, -.225), .028), "glow", k=.003); b.add(torus((0, .85, -.02), .125, .026, (-8, 0, 0)), "metal", k=.01)
    for s in (1., -1.):
        for k in range(3): b.add(ribbon([((.2 + .03*k)*s, .95 - .08*k, .0), ((.36 + .035*k)*s, .93 - .09*k, .0), ((.5 + .03*k)*s, .79 - .1*k, .0)], (.13, .17, .1), (.4*s, 1, 0), .024), "accent" if k != 1 else "metal", k=.006)
        shard(b, (.38*s, .95, .04), (.6*s, 1, .3), .24, .035); shard(b, (.3*s, .96, .08), (.3*s, 1, .4), .17, .028); seam(b, [(.3*s, .7, -.16), (.17*s, .56, -.24), (.2*s, .42, -.2)], .008)
    c.sculpt("Hips", "body", b, .0072, 5200)
    t = Sculpt("dark")                                                                    # tabard and a cloak cut like a banner
    for k in range(9): x = (k - 4)*.08; L = 1.28 - .05*abs(k - 4) + .07*(k % 2); t.add(ribbon([V((x, .86 - abs(x)*.15, .1)), V((x*1.2, .5, .25)), V((x*1.45, .86 - L*.75, .3 + .03*(k % 2))), V((x*1.6, .86 - L, .36))], (.052, .062, .07, .014), (x*.6, 0, 1), .014), "dark" if k % 2 else "belly", k=.004)
    for k in (1, 3, 5, 7): x = (k - 4)*.08; t.add(limb((x*1.24, .46, .275), (x*1.47, -.1, .335), .008), "metal", k=.003)
    star(t, (0, .34, .3), .12, (0, .1, 1), 4)
    for k in range(3): x = (k - 1)*.085; L = .62 - .12*abs(k - 1); t.add(ribbon([(x, .1, -.2), (x*1.1, .1 - L*.5, -.24), (x*1.15, .1 - L, -.22)], (.045, .052, .012), (0, 0, -1), .014), "belly" if k == 1 else "dark", k=.004); t.add(limb((x*1.1, .02, -.232), (x*1.14, .14 - L, -.24), .007), "metal", k=.002)
    for k in range(6): a = 70 + 44*k; d = V((sn(a), 0, -cs(a))); t.add(ribbon([d*.19 + V((0, .1, 0)), d*.25 + V((0, -.12, 0)), d*.26 + V((0, -.32, 0))], (.07, .085, .02), d, .018), "accent", k=.004)
    c.sculpt("Hips", "cloak", t, .006, 2500, max_cell=.0105)
    h = Sculpt("main"); h.add(blob((0, .13, .02), (.13, .155, .15))); h.add(limb((0, .08, -.06), (0, .0, -.23), .1, .06), "main", k=.04); h.add(blob((0, .0, -.22), (.062, .045, .045)), "dark", k=.015); h.carve(blob((0, -.04, -.2), (.07, .01, .07)), k=.006, slot="pupil"); h.carve(ball((.03, .01, -.262), .013), k=.008, slot="pupil", sym=True)
    h.add(ribbon([(0, .06, -.22), (0, .17, -.15), (0, .3, -.04), (0, .33, .1)], (.03, .075, .11, .05), (0, .6, -1), .022), "metal", k=.008); h.add(blob((.07, .155, -.12), (.055, .022, .05), (14, -14, 18)), "metal", k=.01, sym=True); h.carve(ball((.068, .12, -.145), .027), k=.008, slot="pupil", sym=True); star(h, (0, .22, -.155), .065, (0, .5, -1), 4, "accent")
    for s in (1., -1.):
        P = [(.1*s, .24, .02), (.24*s, .33, .08), (.36*s, .32, -.02), (.38*s, .42, -.14), (.32*s, .58, -.16)]; chain(h, P, [.058, .05, .038, .026, .007], "accent", .015)
        for k, t0 in enumerate((.25, .55, .85)): p = V(P[0])*(1 - t0) + V(P[1])*t0 if k < 2 else V(P[2]); h.add(torus(tup(p), .054 - .006*k, .009, (0, 0, 70*s)), "metal", k=.003)
        h.add(blob((.15*s, .12, .05), (.09, .035, .04), (0, 0, -24*s)), k=.015); h.add(ball((.33*s, .59, -.16), .018), "glow", k=.003)
        for k in range(3): h.add(ribbon([((.05 + .035*k)*s, .02, -.1 + .04*k), ((.06 + .04*k)*s, -.1, -.12 + .04*k), ((.045 + .03*k)*s, -.2 + .03*k, -.12 + .04*k)], (.02, .028, .005), (s*.4, 0, -1), .013), "belly", k=.006)
    halo(h, (0, .28, .17), .27, (86, 0, 0), .011, 8); c.sculpt("Head", "helm", h, .005, 3700, max_cell=.0092); eyes(c, "Head", [(.067, .12, -.15, .022)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((.01*s, -.05, 0), (.105, .14, .11))); a.add(limb((0, -.1, 0), (.01*s, -.4, .01), .088, .07), k=.04); a.add(limb((.01*s, -.4, .01), (0, -.68, -.1), .075, .055), k=.025); a.add(limb((.005*s, -.44, -.01), (0, -.65, -.09), .09, .078), "accent", k=.006); a.add(tip((.02*s, -.4, .05), (.05*s, -.28, .2), .05), "metal", k=.012)
        for (y, z) in ((-.45, -.015), (-.66, -.095)): a.add(torus((.005*s, y, z), .086, .012, (20, 0, 0)), "metal", k=.004)
        seam(a, [(.07*s, -.46, -.06), (.05*s, -.55, -.13), (.07*s, -.63, -.13)], .007); a.add(blob((0, -.78, -.15), (.07, .064, .075)), k=.02)
        for k in range(4): x = (k - 1.5)*.034; chain(a, [(x, -.755, -.21), (x, -.82, -.22), (x, -.83, -.16)], [.021, .02, .016], "metal" if k % 2 else "main", .008)
        c.sculpt(f"Arm{i}", "arm", a, .0055, 1150); c.bend_along(f"Arm{i}", [(f"Arm{i}", (0, -.32, 0)), (f"Fore{i}", (0, -.48, 0))])
        if s > 0:
            st = Sculpt("accent"); st.add(cyl((0, -1.6, -.17), (0, .62, -.17), .028, .006), "accent"); st.add(tip((0, -1.58, -.17), (0, -1.74, -.17), .035), "metal", k=.005)
            for y in (-1.2, -.95, -.6, .1, .35, .55): st.add(torus((0, y, -.17), .032, .012), "metal", k=.004)
            for e in (1., -1.): chain(st, [(0, .58, -.17), (.13*e, .7, -.17), (.19*e, .88, -.17), (.11*e, 1.06, -.17)], [.026, .026, .022, .006], "metal", .01)                                # crescent cradle
            star(st, (0, .88, -.17), .16, (0, 0, 1), 4); st.add(limb((-.24, .5, -.17), (.24, .5, -.17), .016), "metal", k=.006)
            for k in range(5): x = (k - 2)*.085; L = .5 + .1*(k % 2); st.add(ribbon([(x, .5, -.175), (x + .02, .5 - L*.4, -.14), (x - .01, .5 - L*.8, -.2), (x + .01, .5 - L, -.17)], (.044, .046, .044, .006), (0, 0, 1), .01), "dark" if k % 2 else "belly", k=.003)
            c.sculpt("Arm0", "staff", st, .005, 1900, max_cell=.009); c.held["Arm0__staff"] = "Staff"
    c.paint_hide(TONES["zenith_marshal"])


def starmote(c):
    """A spark of a fallen star wearing a leech's shape: a split glass husk, light pouring out of the back."""
    c.bend_along("Hips", [("Hips", (0, 0, -.08)), ("Rump", (0, 0, .12))])
    c.detail = .8
    b = Sculpt("main"); b.add(blob((0, -.02, .0), (.15, .115, .31))); b.paint(blob((0, -.1, 0), (.12, .05, .3)), "belly"); b.add(limb((0, .07, -.18), (0, .07, .2), .065), "glow", k=.004)
    for k in range(5):
        z = -.22 + .11*k; r = math.sqrt(1 - (z/.34)**2)
        for s in (1., -1.): b.add(ribbon([(.07*s*r, .11*r, z), (.155*s*r, .03, z + .01), (.11*s*r, -.09*r, z + .03)], (.05, .062, .03), (s, .4, 0), .018), "accent", k=.006); b.add(limb((.07*s*r, .125*r, z - .04), (.155*s*r, .035, z - .04), .009), "metal", k=.003); b.add(tip((.11*s*r, -.07*r, z), (.2*s*r, -.16, z - .02), .022), "claw", k=.008)
    for k in range(4): e = (-1)**k; shard(b, (.05*e, .11, -.14 + .1*k), (.5*e, 1, .35), .19 - .02*k, .024)
    c.sculpt("Hips", "body", b, .0055, 3000)
    h = Sculpt("main"); h.add(limb((0, .0, .05), (0, .005, -.1), .108, .115)); h.carve(tip((0, .0, -.23), (0, .0, .04), .09), k=.01, slot="belly")
    for k in range(5): a = 72*k; d = V((sn(a), cs(a), 0)); h.add(ribbon([d*.09 + V((0, 0, -.04)), d*.13 + V((0, 0, -.13)), d*.1 + V((0, 0, -.2))], (.04, .05, .006), d + V((0, 0, -.3)), .016), "accent", k=.006); h.add(tip(tup(d*.1 + V((0, 0, -.18))), tup(d*.05 + V((0, 0, -.235))), .014), "metal", k=.003)             # five-petal star mouth
    for k in range(10): a = 36*k; h.add(tip((sn(a)*.075, cs(a)*.075, -.13), (sn(a)*.025, cs(a)*.025, -.15), .013), "claw", k=.003)
    for s in (1., -1.): chain(h, [(.05*s, .09, -.02), (.1*s, .2, -.04), (.15*s, .26, -.1)], [.014, .01, .006], "metal", .005); h.add(ball((.15*s, .262, -.1), .018), "glow", k=.003)
    c.sculpt("Head", "head", h, .0045, 1900); c.balls("Head", "throat", [((0, 0, -.07), (.05, .05, .025), "glow")], 8); eyes(c, "Head", [(.088, .062, -.07, .02)])
    t = Sculpt("main"); t.add(tip((0, 0, -.06), (0, .0, .4), .1)); [t.add(ribbon([(0, .07 - .016*k, .0 + .08*k), (0, .1 - .018*k, .05 + .08*k), (0, .08 - .018*k, .12 + .08*k)], (.05 - .01*k, .045 - .01*k, .006), (0, 1, 0), .014), "accent", k=.005) for k in range(3)]; c.sculpt("Tail0", "tail", t, .005, 650)
    q = Sculpt("main"); q.add(tip((0, 0, -.07), (0, .0, .2), .05)); star(q, (0, .0, .17), .085, (0, 1, 0), 4); c.sculpt("Tail1", "tail", q, .0045, 500); c.paint_hide(TONES["starmote"])


def comet_toad(c):
    """A toad that fell out of the sky and kept the meteor: a cracked star-iron boulder for a back, gold run into every split."""
    c.detail = 1.15
    for i in range(2):
        s = side(c, f"Leg{i}"); g = toad_leg(c, i, 1., False); g.add(blob((.16*s, .12, .04), (.17, .18, .25), (0, 0, -20*s)), "dark", k=.01); seam(g, [(.27*s, .24, -.1), (.33*s, .14, .02), (.3*s, .02, .16)], .014); shard(g, (.26*s, .2, .16), (.7*s, .8, .7), .2, .045, "dark"); c.sculpt(f"Leg{i}", "leg", g, .009, 1900); c.bend(f"Leg{i}", g)
    b = Sculpt("main"); b.add(blob((0, .16, .03), (.66, .44, .6))); b.add(blob((0, .36, -.26), (.5, .3, .34)), k=.12); b.add(blob((0, -.1, -.1), (.55, .3, .46)), "belly", k=.1)
    for k in range(5): b.carve(limb((-.36, -.06 - .06*k, -.5 + .05*k), (.36, -.06 - .06*k, -.5 + .05*k), .012), k=.03)
    for j in range(19):                                                                   # the meteor: slabs of star-iron, light in the gaps
        a = 360*jit(j, 2); h = .34 + .64*jit(j, 7); w = math.sqrt(1 - h*h); p = V((sn(a)*w*.6, .18 + h*.46, .1 + cs(a)*w*.5)); b.add(rbox(tup(p), (.15 + .05*jit(j, 3), .085, .14 + .05*jit(j, 4)), .035, (40*w*cs(a), 60*jit(j, 5), -40*w*sn(a))), "dark", k=.004)
    b.add(blob((0, .24, .1), (.54, .4, .46)), "glow", k=.002)
    for (x, z, d, L, r) in ((0, .3, (0, 1, .7), .5, .1), (.2, .24, (.5, 1, .7), .36, .08), (-.22, .28, (-.5, 1, .8), .4, .08), (.06, .02, (.1, 1, .2), .28, .07), (-.3, .0, (-.7, 1, .1), .26, .065), (.34, .0, (.8, 1, .1), .24, .06)): shard(b, (x, .56 - abs(x)*.3, z), d, L, r)         # star-glass crown on the rock
    for k in range(3): x = (k - 1)*.22; b.add(ribbon([(x, .46, .52), (x*1.3, .52, .74), (x*1.5, .64 + .05*(k == 1), .96)], (.09, .06, .006), (0, 1, -.2), .035), "metal", k=.015)            # the comet's tail, frozen
    for s in (1., -1.): seam(b, [(.34*s, .42, -.42), (.5*s, .26, -.26), (.56*s, .12, .0), (.5*s, -.02, .2)], .016)
    c.sculpt("Hips", "body", b, .0095, 6600)
    h = Sculpt("main"); h.add(blob((0, .02, -.04), (.47, .24, .36))); h.add(blob((0, -.17, -.02), (.41, .15, .33)), "belly", k=.05); h.add(limb((-.39, -.1, -.22), (0, -.12, -.4), .055), k=.03); h.add(limb((.39, -.1, -.22), (0, -.12, -.4), .055), k=.03); h.add(ball((.27, .25, -.07), .125), k=.05, sym=True); h.add(blob((.27, .33, -.12), (.155, .05, .14), (22, -10, 20)), "dark", k=.015, sym=True)
    h.carve(blob((0, -.055, -.36), (.4, .04, .15)), k=.012, slot="pupil"); h.add(limb((-.4, -.005, -.31), (0, .01, -.405), .03), k=.02); h.add(limb((.4, -.005, -.31), (0, .01, -.405), .03), k=.02)
    for k in range(9): x = (k - 4)*.078; z = -.39 + abs(x)*.22; h.add(tip((x, -.02, z), (x, -.095 - .03*(k % 2), z - .012), .022), "claw", k=.003)
    for k in range(3): x = (k - 1)*.12; h.add(rbox((x, .25 - .02*abs(k - 1), .0), (.07, .045, .11), .025, (-10, 14*(k - 1), -10*(k - 1))), "dark", k=.006)
    for s in (1., -1.): shard(h, (.3*s, .33, -.0), (.6*s, 1, .7), .24, .04, "accent"); shard(h, (.4*s, .22, .06), (1*s, .7, .8), .2, .036, "accent"); seam(h, [(.12*s, .2, -.24), (.24*s, .1, -.32), (.38*s, .06, -.22)], .012)
    star(h, (0, .2, -.27), .1, (0, .7, -.7), 4); h.carve(ball((.06, .1, -.4), .022), k=.012, slot="pupil", sym=True); h.carve(blob((.28, .25, -.17), (.085, .055, .07), (0, 0, 14)), k=.012, slot="pupil", sym=True); c.sculpt("Head", "head", h, .007, 3700); eyes(c, "Head", [(.28, .245, -.145, .064)], (.6, .2))
    for i in range(2):
        s = side(c, f"Arm{i}"); a = toad_arm(s); a.add(rbox((.08*s, .07, .0), (.13, .075, .15), .04, (0, 10, -30*s)), "dark", k=.006); a.add(rbox((.06*s, -.34, -.02), (.11, .1, .12), .04, (10, 20*s, 8)), "dark", k=.008); seam(a, [(.16*s, .08, -.12), (.2*s, -.06, -.08), (.15*s, -.24, -.1), (.12*s, -.42, -.14)], .012); c.sculpt(f"Arm{i}", "arm", a, .008, 1800); toad_hand(c, i, a)
    c.paint_hide(TONES["comet_toad"])


def voidstalker(c):
    """A Rootstalker grown in moonlight: pale wood wound round a hole in the world, a blank porcelain mask, hair that hangs upward."""
    c.detail = 1.0; W = ("main", "dark", "main")
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); roots(g, [(-.02*s, .06, 0), (.07*s, -.22, -.09), (.0, -.42, .07), (.02*s, -.54, .0)], [.12, .1, .07, .075], 5, slots=W); g.add(ribbon([(.06*s, -.08, -.14), (.08*s, -.22, -.2), (.06*s, -.32, -.1)], (.05, .08, .015), (0, .1, -1), .02), "accent", k=.008); seam(g, [(.05*s, -.1, -.165), (.09*s, -.2, -.215), (.06*s, -.3, -.14)], .007)
        for k in range(4): a = -60 + 40*k; d = V((sn(a), 0, -cs(a))); chain(g, [(.02*s, -.48, 0), tup(d*.14 + V((.02*s, -.54, 0))), tup(d*.29 + V((.02*s, -.6, 0)))], [.045, .034, .009], "main" if k % 2 else "dark", .012)
        g.add(tip((.02*s, -.5, .03), (.02*s, -.61, .22), .04), k=.012); g.carve(rbox((0, -.72, 0), (.6, .1, .6), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .006, 1500); stalker_bends(c, i, leg=g)
    b = Sculpt("main"); roots(b, [(0, -.06, .04), (0, .12, .07), (0, .2, .07)], [.15, .12, .13], 5, tw=60, slots=W)
    for s in (1., -1.): roots(b, [(.04*s, .12, .05), (.2*s, .28, .02), (.2*s, .46, -.02), (.04*s, .6, -.02)], [.1, .085, .085, .12], 4, slots=W); roots(b, [(0, .6, .05), (.2*s, .56, .0), (.4*s, .44, -.14)], [.13, .115, .085], 4, slots=W); b.add(ribbon([(.16*s, .68, -.02), (.32*s, .62, -.1), (.46*s, .46, -.14)], (.1, .13, .02), (.5*s, 1, -.2), .022), "accent", k=.008)
    b.add(blob((0, .34, .01), (.15, .17, .1)), "pupil", k=.01); b.add(torus((0, .34, -.11), .155, .02, (90, 0, 0)), "metal", k=.006); b.add(torus((0, .34, -.1), .115, .011, (90, 0, 0)), "glow", k=.004); b.add(ball((0, .34, -.09), .035), "glow", k=.003)            # the eclipse in its chest
    for k in range(8): a = 45*k; b.add(tip((sn(a)*.155, .34 + cs(a)*.155, -.11), (sn(a)*(.25 if k % 2 == 0 else .205), .34 + cs(a)*(.25 if k % 2 == 0 else .205), -.14), .02), "metal", k=.004)
    for j in range(9):                                                                    # strands that fall upward
        x = (j - 4)*.085; L = .42 + .2*((j*2) % 3)/2; y0 = .58 - abs(x)*.2; P = [V((x, y0, .12)), V((x*1.5, y0 + L*.35, .3)), V((x*1.35 + .05*(-1)**j, y0 + L*.75, .34)), V((x*1.8, y0 + L, .46))]; b.add(ribbon(P, (.042, .042, .034, .014), (0, .3, 1), .026), ("main", "dark", "belly")[j % 3], k=.012); (j % 2) and b.add(ball(tup(P[2]), .022), "glow", k=.003)
    for k in range(6): x = (k - 2.5)*.07; b.add(ribbon([(x, .0, -.06), (x*1.2, -.14, -.11), (x*1.1, -.32 - .06*(k % 2), -.08)], (.03, .034, .005), (0, 0, -1), .014), "belly" if k % 2 else "dark", k=.008)
    c.sculpt("Hips", "body", b, .0072, 6400)
    h = Sculpt("main"); h.add(blob((0, .06, -.0), (.15, .17, .17)), "dark"); h.add(blob((0, .04, -.11), (.155, .215, .13), (-6, 0, 0)), "accent", k=.008); h.add(tip((0, -.08, -.17), (0, -.28, -.22), .09), "accent", k=.03)
    for s in (1., -1.): h.carve(blob((.065*s, .07, -.215), (.045, .016, .05), (0, 0, 16*s)), k=.008, slot="pupil"); chain(h, [(.07*s, .22, -.04), (.19*s, .36, .0), (.2*s, .52, -.08), (.12*s, .62, -.14)], [.036, .03, .02, .005], "accent", .012); h.add(torus((.19*s, .36, .0), .03, .009, (0, 0, 40*s)), "metal", k=.003); seam(h, [(.07*s, .04, -.235), (.06*s, -.05, -.24), (.03*s, -.15, -.23)], .006)
    h.carve(limb((0, -.1, -.26), (0, -.15, -.255), .008), k=.006, slot="pupil"); h.add(torus((0, .185, -.17), .042, .009, (60, 0, 0)), "metal", k=.003); h.add(ball((0, .185, -.175), .02), "glow", k=.003)
    for j in range(9): a = -100 + 25*j; d = V((sn(a), 0, cs(a))); h.add(ribbon([d*.1 + V((0, .16, 0)), d*.2 + V((0, .28, .02)), d*.22 + V((.03*(-1)**j, .42 + .05*(j % 3), .03))], (.03, .034, .004), d, .015), ("main", "dark", "belly")[j % 3], k=.008)
    halo(h, (0, .14, .13), .24, (88, 0, 0), .009, 8); c.sculpt("Head", "head", h, .0052, 3400, max_cell=.0095); c.balls("Head", "eyes", [((.065*s, .07, -.2), (.036, .011, .02), "eye") for s in (1., -1.)], 8)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); roots(a, [(0, .03, 0), (.12*s, -.2, .05), (.1*s, -.42, -.07), (.08*s, -.72, -.24)], [.1, .085, .07, .06], 5, tw=55, slots=W); a.add(ribbon([(.15*s, -.26, .04), (.16*s, -.38, -.03), (.14*s, -.58, -.13)], (.04, .07, .012), (s, .2, 0), .018), "accent", k=.008); seam(a, [(.17*s, -.28, .02), (.18*s, -.4, -.05), (.15*s, -.54, -.12)], .007); a.add(torus((.085*s, -.66, -.2), .066, .012, (34, 0, 0)), "metal", k=.004); a.add(blob((.08*s, -.76, -.27), (.065, .055, .065)), k=.015)
        for k in range(4): x = .08*s + (k - 1.5)*.045; q = V((x + (k - 1.5)*.02, -.86, -.35)); chain(a, [(x, -.76, -.28), tup(q)], [.026, .02], "main", .008); a.add(tip(tup(q), tup(q + V(((k - 1.5)*.01, -.16, -.06))), .021), "metal", k=.005)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1700); stalker_bends(c, i, arm=a)
    c.paint_hide(TONES["voidstalker"])


def prism_sentry(c):
    """A watch-shrine, not a machine: a lion-footed pillar of white stone holding a great cut lens between carved wings."""
    c.detail = 1.15
    b = Sculpt("accent"); b.add(cyl((0, -.36, 0), (0, -.27, 0), .52, .03)); b.add(cyl((0, -.28, 0), (0, -.18, 0), .43, .03), "main", k=.008); b.add(torus((0, -.19, 0), .4, .022), "metal", k=.006)
    for k in range(4): a = 90*k + 45; d = V((sn(a), 0, cs(a))); chain(b, [tup(d*.2 + V((0, .16, 0))), tup(d*.36 + V((0, -.02, 0))), tup(d*.38 + V((0, -.2, 0))), tup(d*.5 + V((0, -.3, 0)))], [.07, .075, .06, .07], "main", .02); [b.add(tip(tup(d*.54 + V((cs(a)*q, -.3, -sn(a)*q))), tup(d*.66 + V((cs(a)*q*1.3, -.35, -sn(a)*q*1.3))), .032), "metal", k=.008) for q in (-.05, 0, .05)]              # lion feet
    b.add(cyl((0, -.18, 0), (0, .62, 0), .17, .02), "accent", k=.02)
    for k in range(10): a = 36*k; b.carve(limb((sn(a)*.19, -.1, cs(a)*.19), (sn(a)*.19, .46, cs(a)*.19), .026), k=.008)                                                                          # fluted column
    b.add(torus((0, .52, 0), .19, .035), "metal", k=.01); b.add(cyl((0, .54, 0), (0, .62, 0), .24, .02), "main", k=.01)
    for k in range(12): a = 30*k; b.add(ribbon([(sn(a)*.17, .36, cs(a)*.17), (sn(a)*.23, .47, cs(a)*.23), (sn(a)*.31, .54, cs(a)*.31)], (.04, .055, .012), (sn(a), -.2, cs(a)), .018), "main" if k % 2 else "metal", k=.005)      # acanthus
    for k in range(3): a = 120*k + 20; seam(b, [(sn(a)*.185, .34, cs(a)*.185), (sn(a + 14)*.185, .16, cs(a + 14)*.185), (sn(a - 6)*.185, .0, cs(a - 6)*.185)], .01)
    for (a, L) in ((10, .26), (75, .2), (150, .3), (200, .2), (255, .28), (320, .22)): d = V((sn(a), 0, cs(a))); shard(b, tup(d*.3 + V((0, -.2, 0))), tup(d*.35 + V((0, 1, 0))), L, .04)
    b.carve(rbox((0, -.45, 0), (1., .08, 1.), 0.), k=.006); c.sculpt("Hips", "body", b, .0078, 5600)
    h = Sculpt("accent"); h.add(torus((0, .12, -.16), .25, .055, (90, 0, 0))); h.add(torus((0, .12, -.21), .235, .02, (90, 0, 0)), "metal", k=.006); h.add(blob((0, .1, .06), (.24, .24, .22)), "main", k=.03); h.add(cyl((0, -.1, 0), (0, .0, 0), .17, .02), "metal", k=.01); h.carve(cyl((0, .12, -.6), (0, .12, -.1), .205, .005), k=.006, slot="pupil")
    for k in range(8): a = 45*k; h.add(limb((sn(a)*.205, .12 + cs(a)*.205, -.2), (sn(a + 22)*.1, .12 + cs(a + 22)*.1, -.275), .011), "metal", k=.003)
    h.add(torus((0, .12, -.275), .1, .011, (90, 0, 0)), "metal", k=.003)
    for k in range(5): a = -60 + 30*k; L = (.3, .4, .52, .4, .3)[k]; h.add(tip((sn(a)*.26, .12 + cs(a)*.26, -.12), (sn(a)*(.26 + L), .12 + cs(a)*(.26 + L), -.02), .045), "metal" if k % 2 == 0 else "belly", k=.008)                # sun crown
    for s in (1., -1.):                                                                   # carved wings folded back
        for k in range(5): h.add(ribbon([(.2*s, .2 - .05*k, .04), ((.3 + .01*k)*s, .3 - .08*k, .16), ((.3 - .01*k)*s, .42 - .13*k, .36), ((.26 - .01*k)*s, .46 - .15*k, .5 - .04*k)], (.04, .06, .055, .01), (s, .3, 0), .02), "accent" if k % 2 else "main", k=.005)
        h.add(limb((.22*s, .22, .02), (.31*s, .4, .3), .02, .008), "metal", k=.006)
    star(h, (0, .12, .29), .13, (0, 0, 1), 4); c.sculpt("Head", "head", h, .0058, 4300, max_cell=.0105); c.balls("Head", "eyes_lens", [((0, .12, -.2), (.185, .185, .055), "glow"), ((0, .12, -.235), (.085, .085, .045), "eye"), ((0, .12, -.272), (.02, .06, .015), "pupil")], 16)
    a = Sculpt("accent"); a.add(blob((.04, 0, -.04), (.11, .13, .17)), "main"); chain(a, [(.04, 0, -.16), (.05, .0, -.5), (.05, 0, -.86)], [.085, .06, .065], "accent", .02)                          # a carved serpent-horn that throws the beam
    for k in range(9): z = -.2 - .075*k; a.add(torus((.048, 0, z), .075 - .002*k, .016, (90 + 18*(-1)**k, 0, 0)), "metal" if k % 3 == 0 else "main", k=.006)
    a.add(torus((.05, 0, -.92), .075, .026, (90, 0, 0)), "metal", k=.008)
    for k in range(4): q = 90*k + 45; chain(a, [(.05 + sn(q)*.075, cs(q)*.075, -.9), (.05 + sn(q)*.1, cs(q)*.1, -1.02), (.05 + sn(q)*.05, cs(q)*.05, -1.16)], [.022, .02, .005], "metal", .006)
    a.add(ball((.05, 0, -1.0), .05), "glow", k=.003); shard(a, (.06, .1, -.02), (.3, 1, .5), .22, .035); seam(a, [(.1, .09, -.1), (.11, .05, -.3), (.1, .06, -.5)], .008); c.sculpt("Arm0", "horn", a, .005, 2300, max_cell=.0095)
    m = Sculpt("accent"); m.add(blob((0, 0, 0), (.09, .11, .11)), "main"); chain(m, [(0, .0, 0), (-.05, .2, .03), (.0, .42, .0)], [.05, .036, .03], "accent", .012); m.add(torus((0, .62, .0), .17, .02, (90, 0, 0)), "metal", k=.006); m.add(torus((0, .62, .0), .125, .012, (0, 0, 40)), "metal", k=.003); m.add(torus((0, .62, .0), .125, .012, (90, 0, 0)), "belly", k=.003); m.add(ball((0, .62, .0), .05), "glow", k=.003); m.add(limb((0, .46, 0), (0, .8, 0), .011), "metal", k=.003); seam(m, [(.05, .04, -.08), (-.0, .18, -.02), (.0, .34, -.03)], .007)     # an armillary sphere
    c.sculpt("Arm1", "sphere", m, .0045, 1300, max_cell=.0085); c.paint_hide(TONES["prism_sentry"])


def cloudmaw(c):
    """A Siltmaw that learned to swim the cloud sea: a pale sky-eel in overlapping marble scutes, its jaw opening like a lotus."""
    c.bend_along("Hips", [("Base", (0, -.36, 0)), ("Hips", (0, .5, 0))])
    c.detail = 1.3
    b = Sculpt("belly"); b.add(limb((0, -.5, .05), (0, .7, -.06), .31, .22))
    for k in range(6):
        y = -.2 + .18*k; R = .35 - .024*k; z = .035 - .018*k; b.add(torus((0, y - .03, z), R - .07, .05, (-6, 0, 0)), "dark", k=.014)
        for j in range(7): a = -96 + 32*j + 16*(k % 2); d = V((sn(a), 0, cs(a))); o = V((0, y, z)); b.add(ribbon([o + d*(R - .05) + V((0, .1, 0)), o + d*(R + .0), o + d*(R + .035) - V((0, .11, 0))], (.08, .115, .03), d, .026), "accent", k=.006)
        b.add(ribbon([(0, y + .06, z + R - .04), (0, y + .12, z + R + .1), (0, y + .02, z + R + .2)], (.04, .03, .004), (1, 0, 0), .02), "metal", k=.01)                                              # gold dorsal fins
    for s in (1., -1.):
        seam(b, [(.2*s, .64, -.17), (.25*s, .42, -.16), (.23*s, .2, -.2), (.28*s, -.06, -.18)], .012)
        for k in range(4): b.add(ribbon([(.24*s, .1 + .13*k, .1), ((.44 - .02*k)*s, .16 + .14*k, .2), ((.56 - .04*k)*s, .1 + .14*k, .34)], (.05, .05, .004), (0, 1, .3), .012), "belly", k=.008)     # trailing fins
    for j in range(13):                                                                   # the cloud it breaches from
        a = 360*j/13; R = .5 + .07*(j % 3); r = .13 + .05*jit(j, 3); b.add(ball((sn(a)*R, -.4 + .04*(j % 2), cs(a)*R), r), "belly", k=.04); b.add(ball((sn(a + 12)*(R - .16), -.32 + .05*(j % 3), cs(a + 12)*(R - .16)), r*.8), "belly", k=.04)
    for k in range(5): a = 72*k + 20; b.add(ribbon([(sn(a)*.6, -.36, cs(a)*.6), (sn(a + 14)*.74, -.3, cs(a + 14)*.74), (sn(a + 26)*.72, -.16, cs(a + 26)*.72)], (.07, .05, .005), (sn(a), .5, cs(a)), .03), "belly", k=.03)
    b.carve(rbox((0, -1., 0), (1.2, .54, 1.2), 0.), k=.008); c.sculpt("Hips", "body", b, .0085, 6400)
    h = Sculpt("main"); h.add(blob((0, -.02, -.02), (.23, .22, .25)))
    for j in range(5): a = -72 + 36*j; h.add(ribbon([(sn(a)*.16, -.03 + cs(a)*.18, -.24), (sn(a)*.25, -.03 + cs(a)*.25, -.06), (sn(a)*.28, -.0 + cs(a)*.3, .2)], (.05, .085, .012), (sn(a), cs(a), 0), .024), "accent", k=.008); h.add(tip((sn(a)*.25, -.0 + cs(a)*.26, .06), (sn(a)*.37, .04 + cs(a)*.4, .3), .03), "metal", k=.01)
    h.carve(limb((0, -.03, -.2), (0, -.03, -.5), .14, .2), k=.02, slot="dark")
    for j in range(8):                                                                    # lotus jaw: four long petals, four short
        a = 45*j + 22.5; L = 1. if j % 2 == 0 else .8; r = V((cs(a), sn(a), 0.)); o = V((0, -.03, 0)); u = V((-sn(a), cs(a), 0.)); n = r*.86 + V((0, 0, .5)); P = [o + r*.16 + V((0, 0, -.16)), o + r*.26 + V((0, 0, -.16 - .17*L)), o + r*(.33 if j % 2 == 0 else .39) + V((0, 0, -.16 - .3*L)), o + r*(.32 if j % 2 == 0 else .46) + V((0, 0, -.16 - .44*L))]
        h.add(ribbon(P, (.085, .1, .07, .006), n, .024), "accent" if j % 2 == 0 else "main", k=.01); h.paint(ribbon([q - r*.028 - V((0, 0, .016)) for q in P], (.07, .085, .055, .006), n, .024), "belly"); h.add(limb(tup(P[0] + r*.035), tup(P[2] + r*.02), .014, .008), "metal", k=.005)
        if j % 2 == 0: h.add(tip(tup(P[3] + V((0, 0, .03))), tup(P[3] - r*.14 + V((0, 0, -.07))), .026), "claw", k=.005)
        for m in range(3): q = P[0]*(1 - (m + 1)/3.4) + P[2]*((m + 1)/3.4); h.add(tip(tup(q - r*.015), tup(q - r*.11 + V((0, 0, -.03))), .019), "claw", k=.004)
    for s in (1., -1.): chain(h, [(.2*s, .02, -.16), (.36*s, -.06, -.26), (.46*s, -.02, -.12), (.58*s, .06, -.04)], [.016, .013, .009, .004], "metal", .006); h.add(ball((.58*s, .062, -.04), .02), "glow", k=.003)            # barbels
    halo(h, (0, .06, .2), .31, (86, 0, 0), .01, 8); c.sculpt("Head", "head", h, .0052, 4700, max_cell=.0095); c.balls("Head", "throat", [((0, -.03, -.17), (.105, .105, .05), "glow")], 12); eyes(c, "Head", [(.16, .15, -.17, .03), (.215, .08, -.17, .022)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); chain(a, [(-.06*s, .04, .04), (.07*s, -.02, -.06), (.12*s, -.2, -.12)], [.08, .07, .055], k=.02); a.add(ribbon([(.02*s, .07, -.02), (.12*s, -.02, -.1), (.15*s, -.17, -.14)], (.05, .075, .012), (s, .4, -.4), .02), "accent", k=.006); seam(a, [(.07*s, .05, -.08), (.15*s, -.05, -.12), (.16*s, -.14, -.15)], .007)
        for k in range(4): a.add(ribbon([(.08*s, -.02 - .04*k, .0), ((.2 + .02*k)*s, .0 - .05*k, .1), ((.28 + .01*k)*s, -.06 - .06*k, .22)], (.035, .045, .004), (0, 1, .3), .011), "belly", k=.006)                                           # fin hand
        for k in (-1, 0, 1): q = V((.12*s + k*.05, -.22, -.15)); chain(a, [(.12*s, -.19, -.12), tup(q)], [.04, .028], k=.015); a.add(tip(tup(q), tup(q + V((k*.014, -.13, -.1))), .027), "claw", k=.006)
        c.sculpt(f"Arm{i}", "claw", a, .005, 1100)
    c.paint_hide(TONES["cloudmaw"])


def starshell_sentinel(c):
    """The reef-crab as a walking temple: a dome of faceted star-glass ribbed in gold, and the gate claw cut from marble."""
    c.detail = 1.1
    for i in range(6):
        jn = f"Leg{i}"; s = side(c, jn); g = Sculpt("main"); g.add(limb((0, 0, 0), (.34*s, .21, 0), .095, .082)); g.add(limb((.35*s, .2, 0), (.53*s, -.46, 0), .075, .046), k=.02); g.add(blob((.2*s, .17, 0), (.18, .065, .11), (0, 0, 32*s)), "accent", k=.008); g.add(blob((.46*s, -.02, 0), (.062, .21, .09), (0, 0, 15*s)), "accent", k=.008); g.add(torus((.35*s, .2, 0), .082, .018, (0, 0, 60*s)), "metal", k=.006); shard(g, (.36*s, .24, 0), (.5*s, 1, 0), .17, .035); g.add(tip((.53*s, -.4, 0), (.58*s, -.62, 0), .054), "metal", k=.006)
        c.sculpt(jn, "leg", g, .007, 560); splay_bend(c, i, g, (.35*s, .2, 0), (.58*s, -.6, 0))
    b = Sculpt("main"); b.add(blob((0, .08, .07), (.72, .24, .55))); b.add(blob((0, -.1, .05), (.57, .22, .5)), "dark", k=.05)
    for j in range(13):
        a = -120 + 20*j; d = V((sn(a)*.76, 0, cs(a)*.58)); b.add(blob(tup(d + V((0, .05, .06))), (.13, .05, .12), (0, a, 0)), "accent", k=.012); b.add(tip(tup(d + V((0, .05, .06))), tup(d*1.2 + V((0, .04 + .05*(j % 2), .06))), .045), "metal" if j % 2 else "accent", k=.015)
    b.add(torus((0, .17, .07), .6, .04, (0, 0, 0)), "metal", k=.01)
    P = lambda a, h: V((sn(a)*.62*cs(h), .15 + .46*sn(h), .07 + cs(a)*.5*cs(h)))                                                                                   # dome: rings of cut panes between gold ribs
    b.add(blob((0, .15, .07), (.61, .45, .49)), "belly", k=.004)                          # one solid lens of star-glass, cut into panes
    for r, (h, n) in enumerate(((32, 16), (60, 10))):
        for j in range(n): b.carve(limb(tup(P(360*j/n, h)*1.01), tup(P(360*(j + 1)/n, h)*1.01), .013), k=.008, slot="dark")
    for j in range(8): a = 45*j + 22.5; b.add(ball(tup(P(a, 14)), .05), "glow", k=.02); b.carve(limb(tup(P(a, 32)*1.01), tup(P(a, 60)*1.01), .012), k=.008, slot="dark")
    for j in range(8): a = 45*j; chain(b, [tup(P(a, h)*1.0 + V((0, .015, 0))) for h in (0, 24, 48, 70, 88)], [.026, .022, .02, .018, .016], "metal", .006)
    star(b, (0, .68, .07), .15, (0, 0, 1), 4); b.add(cyl((0, .58, .07), (0, .63, .07), .09, .015), "metal", k=.006)
    for (x, z, d, L) in ((.5, .34, (.7, 1, .5), .26), (-.52, .3, (-.8, 1, .4), .3), (.42, .46, (.4, 1, .8), .2), (-.36, .52, (-.3, 1, .9), .24), (-.62, .1, (-1, 1, 0), .2)): shard(b, (x, .18, z), d, L, .045)
    for s in (1., -1.): b.add(tip((.6*s, .07, -.36), (.8*s, .12, -.55), .055), "metal", k=.01); b.add(tip((.48*s, .12, -.45), (.58*s, .2, -.66), .045), "metal", k=.01)
    c.sculpt("Hips", "body", b, .009, 6200)
    h = Sculpt("main"); h.add(blob((0, 0, -.05), (.26, .15, .17)), "dark"); h.add(ribbon([(-.3, .07, -.08), (0, .14, -.14), (.3, .07, -.08)], (.1, .13, .1), (0, 1, -.3), .035), "accent", k=.01); star(h, (0, .13, -.24), .08, (0, .4, -1), 4)
    for s in (1., -1.):
        chain(h, [(.13*s, .06, -.12), (.17*s, .22, -.15), (.17*s, .37, -.14)], [.04, .028, .036], "main", .02); h.add(blob((.17*s, .455, -.115), (.062, .03, .07), (14, 0, -10*s)), "accent", k=.008); h.add(torus((.17*s, .27, -.15), .036, .01), "metal", k=.004)
        for k in range(3): chain(h, [((.05 + .055*k)*s, -.06, -.17), ((.055 + .06*k)*s, -.17, -.24), ((.035 + .05*k)*s, -.27, -.23)], [.028, .022, .01], "accent", .008)
        chain(h, [(.1*s, .0, -.17), (.24*s, .1, -.32), (.36*s, .07, -.46)], [.013, .01, .005], "metal", .006); h.add(ball((.36*s, .072, -.46), .016), "glow", k=.003)
    h.carve(blob((0, -.07, -.21), (.07, .05, .06)), k=.01, slot="pupil"); h.carve(ball((.17, .42, -.15), .048), k=.01, slot="pupil", sym=True); c.sculpt("Head", "head", h, .006, 1900); eyes(c, "Head", [(.17, .42, -.152, .044)])
    a = Sculpt("accent"); a.add(limb((0, 0, 0), (-.22, .06, -.3), .14, .13), "dark"); a.add(blob((-.12, .1, -.16), (.16, .11, .2), (0, 30, 0)), "accent", k=.01); a.add(blob((-.5, .24, -.5), (.52, .41, .15), (0, 0, 8)), k=.04)
    for (y, r, q) in ((-.02, .41, .14), (.2, .45, .16), (.42, .39, .13)): a.add(blob((-.5, y, -.57), (r, q, .1), (14, 0, 8)), "main" if y == .2 else "accent", k=.006)
    for y in (.09, .31): a.add(ribbon([(-.9, y - .07, -.59), (-.5, y, -.685), (-.1, y + .05, -.59)], (.014, .02, .014), (0, 0, -1), .02), "metal", k=.005)
    a.add(limb((-.88, .46, -.5), (-.99, .86, -.53), .16, .1), k=.05); a.add(tip((-.99, .84, -.53), (-.84, 1.14, -.53), .11), "metal", k=.02); a.add(limb((-.17, .5, -.5), (-.2, .82, -.53), .13, .09), k=.04); a.add(tip((-.2, .8, -.53), (-.4, 1.03, -.53), .09), "metal", k=.02)
    for k in range(5): y = .58 + .1*k; a.add(tip((-.88 + .012*k, y, -.52), (-.72 + .02*k, y + .03, -.53), .05), "belly", k=.006); (k < 4) and a.add(tip((-.25 - .02*k, y, -.52), (-.41 - .015*k, y + .03, -.53), .042), "belly", k=.006)
    star(a, (-.5, .2, -.715), .2, (0, 0, -1), 4); seam(a, [(-.82, .42, -.64), (-.7, .28, -.69), (-.74, .06, -.69), (-.62, -.1, -.66)], .014); seam(a, [(-.24, .46, -.64), (-.32, .34, -.69), (-.2, .12, -.65)], .012)
    for j in range(5): a.add(tip((-.97 + .02*abs(j - 2), .36 - .12*j, -.52), (-1.08 + .04*abs(j - 2), .36 - .13*j, -.54), .04), "metal", k=.012)
    c.sculpt("Arm0", "claw", a, .008, 3300)
    p = Sculpt("main"); p.add(limb((0, 0, 0), (0, -.1, -.28), .08, .06), "dark"); p.add(blob((0, -.03, -.14), (.08, .065, .15), (-18, 0, 0)), "accent", k=.008); p.add(blob((0, -.1, -.4), (.095, .085, .14)), "accent", k=.02); p.add(limb((.04, -.06, -.48), (.055, -.04, -.6), .045, .032), k=.02); p.add(tip((.055, -.04, -.59), (.0, -.07, -.74), .032), "metal", k=.01); p.add(limb((-.03, -.15, -.48), (-.04, -.17, -.57), .034, .025), k=.02); p.add(tip((-.04, -.17, -.56), (.01, -.14, -.69), .025), "metal", k=.01); p.add(torus((0, -.09, -.29), .072, .014, (70, 0, 0)), "metal", k=.004)
    c.sculpt("Arm1", "pincer", p, .005, 900); c.paint_hide(TONES["starshell_sentinel"])


def skyrake(c):
    """The gull made glorious and no kinder: a white sky-shrike with gilded talons and a streamer of light."""
    c.detail = 1.8
    b = Sculpt("main"); b.add(blob((0, .0, .03), (.125, .12, .26))); b.add(blob((0, -.05, -.1), (.08, .12, .16)), "belly", k=.05); chain(b, [(0, .03, -.18), (0, .1, -.25), (0, .09, -.31)], [.085, .068, .058], "main", .03)
    for r in range(3):
        for k in range(9): a = 40*k + 20*(r % 2); d = V((sn(a), cs(a), 0)); R = (.07, .11, .12)[r]; z = -.25 + .11*r; b.add(ribbon([d*R + V((0, .06 - .03*r, z)), d*(R + .03) + V((0, .04 - .02*r, z + .06)), d*(R + .012) + V((0, .02 - .01*r, z + .15))], (.03, .04, .005), d, .012), "belly" if cs(a) < -.3 else ("main", "dark")[k % 4 == 0], k=.008)
    star(b, (0, -.05, -.262), .05, (0, -.2, -1), 4); [seam(b, [(.11*s, .07, -.12), (.125*s, .02, .02), (.1*s, .04, .16)], .007) for s in (1., -1.)]; c.sculpt("Hips", "body", b, .005, 2100)
    for i in range(2):
        s = side(c, f"Arm{i}"); f = Sculpt("metal"); chain(f, [(0, .05, .02), (.01*s, -.06, .03), (0, -.14, -.02)], [.036, .021, .024], k=.01)
        for k in range(3): x = (k - 1)*.06; f.add(limb((0, -.14, -.03), (x*.8, -.15, -.12), .019, .016), k=.01); f.add(tip((x*.8, -.145, -.12), (x*1.15, -.25, -.23), .019), "claw", k=.004)
        f.add(tip((0, -.14, .0), (0, -.24, .09), .018), "claw", k=.004); c.sculpt(f"Arm{i}", "foot", f, .004, 400)
    h = Sculpt("main"); h.add(blob((0, .015, -.03), (.088, .085, .11))); h.add(blob((.05, .058, -.07), (.045, .016, .052), (10, -15, 18)), "dark", k=.01, sym=True); chain(h, [(0, .015, -.1), (0, .022, -.2), (0, -.0, -.29)], [.042, .032, .022], "metal", .012); h.add(tip((0, .008, -.28), (0, -.085, -.315), .023), "metal", k=.014); h.add(limb((0, -.035, -.08), (0, -.05, -.22), .025, .01), "metal", k=.01); h.carve(blob((0, -.024, -.18), (.035, .009, .1), (-5, 0, 0)), k=.005, slot="pupil")
    for k in range(5): x = (k - 2)*.022; h.add(ribbon([(x, .08, -.04), (x*1.8, .13, .06), (x*2.6, .13 - .01*abs(k - 2), .2 - .02*abs(k - 2))], (.014, .022, .004), (x*4, 1, 0), .009), "belly" if k % 2 else "dark", k=.005)
    h.carve(ball((.066, .024, -.095), .023), k=.007, slot="pupil", sym=True); halo(h, (0, .06, .07), .13, (84, 0, 0), .007, 8); c.sculpt("Head", "head", h, .004, 1700, max_cell=.0075); eyes(c, "Head", [(.064, .024, -.098, .02)])
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main"); chain(w, [(-.02*s, 0, .0), (.18*s, .03, -.08), (.36*s, .015, -.08), (.5*s, 0, .0)], [.045, .036, .028, .018], k=.015)
        for k in range(7): yaw = 94 - 11*k; feather(w, ((.42 - .02*k)*s, -.004*k, -.03 + .011*k), (sn(yaw)*s, 0, cs(yaw)), (.37, .4, .39, .36, .33, .3, .28)[k], .026, "dark" if k < 4 else "main", .03)
        for k in range(6): feather(w, ((.02 + .055*k)*s, -.008, -.01), (.2*s, 0, 1), .25, .032, "belly" if k % 2 else "main", .02)
        for k in range(5): feather(w, ((.02 + .075*k)*s, .016, -.045), (.3*s, 0, 1), .13, .036, None, .0)
        seam(w, [(.0, .03, -.04), (.18*s, .055, -.09), (.35*s, .038, -.09), (.48*s, .014, -.02)], .008); c.sculpt(f"Wing{i}", "wing", w, .004, 2000, max_cell=.0075); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.35*s, 0, 0)), (f"Tip{i}", (.5*s, 0, 0))])
    t = Sculpt("main"); t.add(limb((0, 0, -.06), (0, 0, .06), .052, .03))
    for k in range(5): a = (k - 2)*13; feather(t, (.014*(k - 2), .004*(k % 2), .02), (sn(a), 0, cs(a)), (.22, .28, .32, .28, .22)[k], .03, "dark" if k % 2 else "main", .015)
    for s in (1., -1.): t.add(ribbon([(.01*s, .01, .05), (.06*s, .02, .22), (.02*s, .03, .38), (.07*s, .02, .52)], (.01, .016, .013, .003), (0, 1, 0), .008), "belly", k=.004); t.add(blob((.065*s, .022, .5), (.013, .01, .022)), "glow", k=.003)
    c.sculpt("Tail0", "tail", t, .004, 800, max_cell=.0075); c.paint_hide(TONES["skyrake"])


def planet(s, at, r, ring=False):
    """A small gilded world on an orrery ring."""
    s.add(ball(tup(at), r), "accent", k=.003); s.paint(torus(tup(at), r, r*.24, (12, 0, 20)), "metal")
    if ring: s.add(torus(tup(at), r*1.7, r*.16, (18, 0, 24)), "metal", k=.002)


def zenith_sovereign(c):
    """The master of the orrery (step 367): a masked celestial monarch, taller than any Royal, in an ivory mantle over a robe of night
    sky. A wide gilded armillary turns behind its head, a planet ring girds its waist, a small sun burns in its open breastplate. The crown
    holds the three Royals' gems (meshes gem_sun, gem_moon, gem_star: each is hidden when it breaks)."""
    c.detail = 1.0
    for i in range(2):                                                                    # gilded sabatons under the hem
        s = side(c, f"Leg{i}"); g = Sculpt("dark"); g.add(limb((0, -.1, 0), (0, -.8, 0), .09, .07)); g.add(blob((0, -.62, -.02), (.09, .2, .09)), "accent", k=.01)
        g.add(torus((0, -.76, 0), .085, .016), "metal", k=.004); g.add(blob((0, -.85, -.08), (.09, .065, .18)), "accent", k=.02); g.add(tip((0, -.86, -.2), (0, -.85, -.36), .055), "metal", k=.015)
        g.carve(rbox((0, -1.0, 0), (.4, .1, .6), 0.), k=.005); c.sculpt(f"Leg{i}", "leg", g, .007, 700)
    b = Sculpt("accent")                                                                  # the torso: marble breastplate round a sun
    b.add(limb((0, .12, 0), (0, .42, 0), .15, .17), "dark"); b.add(blob((0, .66, .0), (.29, .29, .2)), k=.06); b.add(limb((.36, .87, 0), (-.36, .87, 0), .1), k=.06); b.add(limb((0, .86, 0), (0, 1.1, -.01), .085, .07), "dark", k=.03)
    b.add(blob((.13, .7, -.1), (.16, .17, .12), (0, -14, 10)), "accent", k=.014, sym=True)
    b.carve(ball((0, .66, -.24), .125), k=.012, slot="dark"); b.add(ball((0, .66, -.19), .078), "glow", k=.003)
    b.add(torus((0, .66, -.215), .135, .017, (90, 0, 0)), "metal", k=.004); b.add(torus((0, .66, -.2), .105, .008, (62, 38, 0)), "metal", k=.002)
    for k in range(12):
        a = 30*k; d = V((sn(a), cs(a), 0)); L = .1 if k % 3 == 0 else .05; b.add(tip(tup(V((0, .66, -.215)) + d*.14), tup(V((0, .66, -.2)) + d*(.15 + L)), .02), "metal", k=.003)
    for k in range(4): b.add(limb((.16 - .012*k, .44 - .062*k, -.07), (0, .4 - .062*k, -.185 + .006*k), .017), "metal", k=.005, sym=True)
    for s in (1., -1.): seam(b, [(.3*s, .84, -.09), (.21*s, .75, -.19), (.23*s, .6, -.19), (.15*s, .48, -.17)], .009)
    b.add(torus((0, .13, 0), .2, .034), "metal", k=.008); b.add(torus((0, .19, 0), .185, .016), "metal", k=.004); b.add(torus((0, 1.0, -.01), .092, .02), "metal", k=.004)
    c.sculpt("Hips", "torso", b, .007, 3000, max_cell=.012)

    r = Sculpt("dark")                                                                    # the robe of night sky, opened at the front over pale silk
    r.add(limb((0, .08, 0), (0, -.62, .02), .17, .33), "dark", k=.03)
    for k in range(18):
        a = 20*k + 10; d = V((sn(a), 0, -cs(a))); w = .04*(k % 2); front = cs(a) > .9; back = 1 - .06*cs(a)
        r.add(ribbon([d*.18 + V((0, .12, 0)), d*(.25 + w) + V((0, -.14, 0)), d*(.36 + w)*back + V((0, -.5, 0)), d*(.53 + w)*back + V((0, -.93, 0))], (.04, .06, .085, .125), tup(d), .02), "belly" if front else "dark", k=.012)
    r.paint(rbox((0, -.865, 0), (.9, .036, .9), 0.), "metal"); r.paint(rbox((0, -.765, 0), (.9, .013, .9), 0.), "metal")
    T = Sculpt("metal")                                                  # its gold and the tabard are a fine mesh of their own
    for s in (1., -1.):                                                                   # constellations down the skirts
        for n, (az, pts) in enumerate(((62, ((-.1, 0), (-.3, 9), (-.44, -7), (-.62, 6))), (118, ((-.16, 4), (-.34, -8), (-.54, 5), (-.66, -7))))):
            P = []
            for y, da in pts: q = _hit(r, V((sn(az + da)*s*1.2, y, -cs(az + da)*1.2)), V((-sn(az + da)*s, 0, cs(az + da)))); P.append(q)
            for p, q in zip(P, P[1:]): T.add(limb(tup(p), tup(q), .0095), "metal", k=.002)
            for k, p in enumerate(P): star(T, p, .062 if k % 2 else .042, (sn(az)*s, .15, -cs(az)), 4)
    for k in range(3):                                                                    # tabard: three tongues of silk, the long one starred
        x = (k - 1)*.12; L = .98 - .26*abs(k - 1); z = .02*abs(k - 1); P = [V((x*.8, .12, -.215 + z)), V((x*1.05, .12 - L*.45, -.36 + z)), V((x*1.25, .12 - L*.82, -.5 + z*2)), V((x*1.3, .12 - L, -.56 + z*2))]
        T.add(ribbon(P, (.06, .072, .078, .01), (0, .3, -1), .014), "belly" if k == 1 else "accent", k=.004)
        for e in (1., -1.): chain(T, [tup(p + V((e*w, 0, -.012))) for p, w in zip(P, (.056, .068, .074, .004))], [.012]*4, "metal", .002)
    star(T, (0, -.36, -.435), .1, (0, .3, -1), 4)
    c.sculpt("Hips", "robe", r, .008, 2100, max_cell=.017); c.sculpt("Hips", "tabard", T, .006, 1900, max_cell=.0095)

    m = Sculpt("main")                                                                    # the ivory mantle, split into long tails behind
    for k in range(9):
        x = (k - 4)*.1; e = abs(k - 4); L = 1.86 - .075*e + .05*(k % 2); y0 = .95 - .02*e
        P = [V((x*.72, y0, .1)), V((x*1.0, .45, .27 - .012*e)), V((x*1.25, -.2, .4 - .018*e)), V((x*1.55, y0 - L*.88, .6 - .03*e)), V((x*1.7, y0 - L, .74 - .035*e))]
        m.add(ribbon(P, (.06, .072, .088, .1, .016), (x*.9, .1, 1), .015), "dark" if k == 4 else "main", k=.004)
        if k not in (3, 4): chain(m, [tup(p + V((.0, .0, .017))) for p in P], [.011, .011, .012, .012, .006], "metal", .002)
    for e in (1., -1.): chain(m, [(.06*e, .9, .13), (.066*e, .45, .3), (.082*e, -.2, .425), (.092*e, -.68, .63)], [.014]*4, "metal", .002)
    for at, tl, R in (((0, .3, .325), (72, 0, 0), .135), ((0, .3, .33), (72, 0, 0), .085)): m.add(torus(at, R, .012, tl), "metal", k=.003)
    star(m, (0, .3, .335), .115, (0, .25, 1), 4)
    for y, z, q in ((-.02, .405, .06), (-.28, .455, .05), (-.52, .545, .04)): star(m, (0, y, z), q, (0, .3, 1), 4)
    c.sculpt("Hips", "mantle", m, .008, 2600, max_cell=.015)

    p = Sculpt("accent")                                                                  # the collar: a sunburst of plates, then a tall ruff of rays
    for t in range(2):
        for k in range(16):
            a = 22.5*k + 11.25*t; f = cs(a)
            if f > (.72 if t else .8): continue
            d = V((sn(a)*1.32, 0, -f*.92)); o = V((0, .03*t, .02)); R = .13 - .035*t
            p.add(ribbon([d*.09 + o + V((0, 1.0, 0)), d*(.27 - .03*t) + o + V((0, .985, 0)), d*(.36 - .05*t) + o + V((0, .9, 0)), d*(.44 - .09*t) + o + V((0, .78 + .05*t, 0))], (.03, .06, .064, .006), (d[0], 1.1, d[2]), .017), "metal" if t and k % 2 else "accent", k=.004)
    for k in range(9):
        a = 100 + 20*k; d = V((sn(a), 0, -cs(a))); H = .3 + .09*abs(cs(a)) + .05*(k % 2)
        p.add(ribbon([d*.12 + V((0, .97, .0)), d*.2 + V((0, 1.0 + H*.55, .02)), d*.3 + V((0, 1.0 + H, .05))], (.032, .042, .005), tup(d), .013), "metal" if k % 2 else "dark", k=.004)
    c.sculpt("Hips", "collar", p, .007, 1700, max_cell=.0142)

    o = Sculpt("metal"); tl = (13, 0, 9); R = .6                                         # the planet ring round its waist
    o.add(torus((0, -.02, .0), R, .021, tl), "metal", k=.002); o.add(torus((0, -.02, .0), R - .045, .010, tl), "metal", k=.002)
    M = _rot(tl)
    for k, (a, q, ring) in enumerate(((35, .062, False), (150, .05, True), (262, .072, True))): planet(o, V((0, -.02, 0)) + M @ V((sn(a)*R, 0, -cs(a)*R)), q, ring)
    for k in range(24): a = 15*k; u = M @ V((sn(a), 0, -cs(a))); o.add(limb(tup(V((0, -.02, 0)) + u*(R - .045)), tup(V((0, -.02, 0)) + u*R), .008), "metal", k=.001)
    c.sculpt("Hips", "orbit", o, .0065, 1700, max_cell=.0108)

    h = Sculpt("accent")                                                                  # a calm marble mask, cracked with gold, under a hood of night
    h.add(blob((0, .13, -.02), (.112, .15, .125))); h.add(limb((0, .07, -.07), (0, -.02, -.105), .065, .034), k=.03); h.add(limb((0, .17, -.135), (0, .09, -.158), .012, .019), k=.018)
    h.add(blob((.052, .185, -.118), (.05, .016, .03), (10, -20, 14)), k=.012, sym=True); h.add(blob((.062, .085, -.105), (.035, .03, .025)), k=.02, sym=True)
    h.carve(blob((.05, .143, -.142), (.032, .017, .03), (0, -18, 12)), k=.006, slot="pupil", sym=True); h.carve(blob((0, .038, -.143), (.03, .0055, .03)), k=.005, slot="pupil"); h.add(blob((0, .022, -.128), (.02, .009, .012)), k=.008)
    h.paint(limb((0, .3, -.13), (0, .19, -.16), .011), "metal"); seam(h, [(-.03, .25, -.118), (-.075, .19, -.104), (-.068, .1, -.115), (-.088, .04, -.075)], .0055, False)
    h.add(blob((0, .15, .05), (.135, .17, .13)), "dark", k=.008)
    for k in range(7): a = 105 + 25*k; d = V((sn(a), 0, -cs(a))); h.add(ribbon([d*.11 + V((0, .22, .03)), d*.15 + V((0, .06, .05)), d*.16 + V((0, -.14, .06))], (.045, .06, .012), tup(d), .015), "dark", k=.008)
    for s in (1., -1.): chain(h, [(.12*s, .24, -.05), (.135*s, .1, -.055), (.12*s, -.06, -.07)], [.012, .012, .008], "metal", .003); h.add(tip((.12*s, -.05, -.07), (.118*s, -.13, -.075), .018), "metal", k=.004)
    c.sculpt("Head", "mask", h, .0045, 2600, max_cell=.0085); eyes(c, "Head", [(.05, .143, -.128, .02)], (.12, .5))

    k0 = Sculpt("metal")                                                                  # the crown: a band of spires, three of them claws for the gems
    k0.add(torus((0, .27, .0), .135, .02), "metal"); k0.add(torus((0, .31, .0), .145, .01), "metal", k=.003); k0.add(ball((0, .275, -.14), .022), "glow", k=.003)
    for k in range(7):
        a = 90 + 30*k; d = V((sn(a), 0, -cs(a))); L = .15 + .06*(k % 2); k0.add(tip(tup(d*.14 + V((0, .28, 0))), tup(d*(.19 + .02*(k % 2)) + V((0, .3 + L, 0))), .024), "metal", k=.005)
    for x, y in ((-.2, .46), (0, .6), (.2, .46)):
        for e in (1., -1.): chain(k0, [(x*.6 + .02*e, .29, -.1), (x + .085*e, y - .1, -.07), (x + .1*e, y + .0, -.05), (x + .062*e, y + .085, -.05)], [.017, .015, .012, .004], "metal", .005)
    c.sculpt("Head", "crown", k0, .0045, 1700, max_cell=.008)
    c.crystals("Head", "gem_sun", [tip((-.2, .46, -.05), (-.2, .46 + e*.1, -.05), .062) for e in (1., -1.)], 4)
    g = Sculpt("glow"); g.add(torus((0, .6, -.05), .05, .021, (90, 0, 0)), "glow"); g.add(ball((0, .6, -.05), .022), "glow", k=.002); c.sculpt("Head", "gem_moon", g, .006, 350)
    q = V((.2, .46, -.05)); c.crystals("Head", "gem_star", [tip(tup(q), tup(q + V(d)*L), .034) for d, L in (((0, 1, 0), .125), ((0, -1, 0), .1), ((1, 0, 0), .075), ((-1, 0, 0), .075), ((0, 0, -1), .05), ((0, 0, 1), .05))], 4)

    a0 = Sculpt("metal"); A = V((0, .44, .34)); T0 = (112, 0, 0); M0 = _rot(T0)           # the armillary behind its head: sun, moon and star rings
    for R, tl, w in ((.9, T0, .05), (.74, (112, 30, 0), .034), (.6, (82, -22, 0), .03)): a0.add(torus(tup(A), R, w, tl), "metal", k=.002)   # step 638: wide and tipped back, the orrery's centre from above
    a0.add(torus(tup(A), .825, .017, T0), "metal", k=.002)
    for k in range(16):
        a = 22.5*k; d = M0 @ V((sn(a), 0, cs(a))); L = (.21, .08, .13, .08)[k % 4]; a0.add(tip(tup(A + d*.9), tup(A + d*(.9 + L)), .045), "metal", k=.003); a0.add(limb(tup(A + d*.825), tup(A + d*.9), .016), "metal", k=.001)
        if k % 4 == 2: a0.add(ball(tup(A + d*.9), .056), "glow", k=.003)
    M1, M2 = _rot((112, 30, 0)), _rot((82, -22, 0)); planet(a0, A + M1 @ V((sn(60)*.74, 0, cs(60)*.74)), .08, True); planet(a0, A + M2 @ V((sn(215)*.6, 0, cs(215)*.6)), .07)
    a0.add(limb((0, .12, .1), (0, -.02, .34), .032), "metal", k=.004); c.sculpt("Head", "armillary", a0, .006, 2400, max_cell=.0104)

    for i in range(2):                                                                    # bell sleeves; the lining hangs when the arms rise
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(limb((-.03*s, -.02, 0), (.01*s, -.3, .0), .1, .085)); a.add(limb((.01*s, -.3, 0), (.01*s, -.52, .02), .09, .13), k=.03)
        a.carve(ball((.01*s, -.64, .01), .118), k=.008, slot="dark"); a.add(torus((.01*s, -.555, .02), .133, .015, (4, 0, 0)), "metal", k=.004)
        for k in range(5): x = (k - 2)*.05; L = .5 - .05*abs(k - 2); a.add(ribbon([(.01*s + x*.8, -.24, .06), (.01*s + x, -.44, .16), (.01*s + x*1.2, -.5 - L*.3, .26), (.01*s + x*1.1, -.54 - L*.6, .33)], (.03, .04, .045, .006), (0, .25, 1), .013), "dark" if k % 2 else "main", k=.005)
        for k in range(3): a.add(ribbon([((-.02 - .01*k)*s, .1 - .07*k, .0), ((.1 + .015*k)*s, .085 - .085*k, .0), ((.175 + .01*k)*s, -.03 - .1*k, .0)], (.09, .125, .05), (.5*s, 1, 0), .02), "metal" if k == 1 else "accent", k=.005)       # pauldron
        a.add(tip((.09*s, .08, .0), (.25*s, .25, .03), .036), "metal", k=.008); a.add(ball((.13*s, .02, -.095), .024), "glow", k=.003); star(a, (.11*s, -.32, -.06), .055, (.5*s, .1, -1), 4)
        a.add(limb((0, -.5, 0), (0, -.64, -.01), .042, .034), "metal", k=.004); a.add(blob((0, -.67, -.015), (.05, .05, .034)), "accent", k=.01)
        for k in range(4): x = (k - 1.5)*.027; chain(a, [(x, -.7, -.02), (x*1.5, -.78, -.035), (x*1.6, -.86 + .012*abs(k - 1.5), -.02)], [.015, .013, .006], "metal", .004)
        chain(a, [(-.045*s, -.66, -.02), (-.08*s, -.72, -.045), (-.075*s, -.78, -.05)], [.016, .013, .006], "metal", .004)
        c.sculpt(f"Arm{i}", "arm", a, .0065, 1150, max_cell=.0125)
    c.paint_hide(TONES["zenith_sovereign"])
