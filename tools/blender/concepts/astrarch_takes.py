"""Step 642 (plan row BL4): the three rough blockouts on the Astrarch design sheet. Not production.  $BPY astrarch_takes.py a|b|c <out_dir>"""
import sys, os
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R)
import json, math, numpy as np
from kit import *
from kit import Creature
from monsters import chain, side
from monsters_wild import V, cs, eyes, sn, tup
import monsters_sky as M
GOLD=M.GOLD; TONES=M.TONES["astrarch"]

def body(c, hump=1., ruff=1.):
    c.bend_along("Hips", [("Hips", (0, .12, -.46)), ("Neck", (0, .44, -.7))]); c.detail = .8
    b = Sculpt("main")
    b.add(blob((0, .1, -.36), (.34, .42, .36))); b.add(blob((0, .4*hump, -.28), (.22, .2, .3)), k=.12)
    b.add(blob((0, .06, .06), (.24, .25, .42)), k=.12); b.add(blob((0, .06, .4), (.26, .27, .27)), k=.1)
    chain(b, [(0, .2, -.5), (0, .42, -.68), (0, .57, -.76)], [.26, .18, .12], k=.08)
    n = 13                                                             # mane: a pale collar that lies over the shoulders and hangs from the throat
    for r in range(4):
        for k in range(n):
            a = 360*(k + .5*(r % 2))/n; d = V((sn(a), 0, -cs(a))); front = (1 + cs(a))/2; L = (.22 + .3*front)*ruff
            o = V((0, .52 - .1*r, -.72 + .06*r)); R0 = .13 + .035*r
            b.add(ribbon([o + d*R0*.7, o + d*(R0 + .1) + V((0, -L*.35, 0)), o + d*(R0 + .1) + V((0, -L, 0))], (.05, .075, .008), tup(d + V((0, .5, 0))), .025), "belly", k=.012)
    for r in range(2):
        for k in range(11):
            a = -100 + 20*k; d = V((sn(a), 0, cs(a))); o = V((0, .56 - .02*r, -.6 + .05*r))
            b.add(ribbon([o + d*.1, o + d*(.3 + .06*r)*ruff**.5 + V((0, .04 - .05*r, 0)), o + d*(.46 + .1*r)*ruff**.5 + V((0, -.14 - .16*abs(sn(a)), 0))], (.06, .085, .01), (0, 1, 0), .03), "belly", k=.012)
    for s in (1., -1.):
        P = [(.33*s, .28, -.42), (.3*s, .34, -.12), (.25*s, .2, .12), (.27*s, .2, .4)]
        for p, q in zip(P, P[1:]): b.add(limb(p, q, .009), "metal", k=.003)
        for k, p in enumerate(P): M.star(b, p, (.12, .12, .15, .19)[k], (s, .9, 0), 4, "belly")
    c.sculpt("Hips", "body", b, .0085, 6000)
    h = Sculpt("main"); h.add(blob((0, .03, 0), (.12, .13, .16))); h.add(limb((0, .02, -.08), (0, -.07, -.36), .1, .055), k=.04); h.add(blob((0, -.08, -.38), (.056, .05, .05)), "dark", k=.02)
    for s in (1., -1.): h.add(ribbon([(.09*s, .07, .05), (.22*s, .06, .09), (.32*s, .0, .14)], (.035, .055, .006), (0, .4, -1), .018), k=.012)
    M.star(h, (0, .17, -.1), .15, (0, .9, -.4), 4, "belly"); c.sculpt("Head", "head", h, .005, 2200); eyes(c, "Head", [(.082, .045, -.12, .026)], (.6, .3))
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((0, .08, 0), (.15, .29, .23))); g.add(limb((.01*s, -.08, -.04), (.02*s, -.3, -.02), .115, .07), k=.06); g.add(limb((.02*s, -.3, -.02), (.02*s, -.42, .12), .065, .048), k=.02); g.add(limb((.02*s, -.42, .12), (.02*s, -.72, .02), .048, .04), k=.02); g.add(tip((.02*s, -.62, .02), (.02*s, -.8, -.03), .07), "metal", k=.02); g.add(blob((.02*s, -.75, -.0), (.075, .06, .1)), "metal", k=.02)
        c.sculpt(f"Leg{i}", "leg", g, .0065, 1400); c.bend(f"Leg{i}", g, .02, {f"Leg{i}": ((0, .08, 0), (.02*s, -.4, .1)), f"Shin{i}": ((.02*s, -.44, .12), (.02*s, -.8, 0))})
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((.02*s, 0, .02), (.13, .25, .18))); a.add(limb((0, -.1, .02), (0, -.48, -.02), .1, .056), k=.04); a.add(ball((0, -.49, -.03), .062), k=.02); a.add(limb((0, -.5, -.02), (0, -.95, .02), .048, .042), k=.015); a.add(blob((0, -.98, -.02), (.08, .07, .11)), "metal", k=.02)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1400); c.bend(f"Arm{i}", a, .02, {f"Arm{i}": ((0, 0, 0), (0, -.47, -.02)), f"Fore{i}": ((0, -.5, -.02), (0, -1., 0))})

def tail(c, L=.3):
    t = Sculpt("belly")
    for k in range(9): a = -40 + 10*k; t.add(ribbon([(0, 0, -.04), (sn(a)*.12, .04, .3*L), (sn(a)*L*.55, -.05 - .1*L, .7*L), (sn(a)*L*.6, -.12 - .28*L, L*(1 + .1*(k % 2)))], (.04, .07, .06, .01), (0, 1, .4), .026), "belly", k=.012)
    c.sculpt("Tail0", "tail", t, .005, 1600, max_cell=.012)

def crown(c, at, R, H):
    cr = Sculpt("metal"); at = V(at)
    for k in range(7):
        a = 360*k/7; d = V((sn(a), 0, cs(a))); base = at + d*R; top = at + d*(R*.85 + .1*(k % 2)) + V((0, H*(1. if k % 2 else .72), 0))
        chain(cr, [tup(base), tup((base + top)/2 + d*.06), tup(top)], [.036, .028, .01], k=.012); cr.add(ball(tup(top), .045), "glow", k=.004)
    cr.add(torus(tup(at), R, .02, (90, 0, 0)), "metal", k=.003); c.sculpt("Head", "crown", cr, .005, 2200, max_cell=.01)

def take_a(c):
    """The Wheel: two antlers close into one great spoked ring standing behind the head."""
    body(c); tail(c); an = Sculpt("dark"); C = V((0, .84, .28)); R = 1.0; v = V((0, cs(50), sn(50)))
    for s in (1., -1.):
        ring = lambda a, q=1.: C + V((sn(a)*s, 0, 0))*R*q - v*cs(a)*R*q
        pts = [V((.06*s, .12, .02)), V((.24*s, .15, -.16)), V((.5*s, .18, -.24))] + [ring(a) for a in (46, 66, 84, 102, 120, 138, 156, 170)]
        chain(an, [tup(p) for p in pts], [.055, .06, .062, .062, .062, .06, .056, .05, .042, .032, .014], k=.014)
        for k, a in enumerate((56, 78, 100, 122, 144, 164)):
            L = .34 if k % 2 == 0 else .24; e = ring(a + 6, 1 + L); chain(an, [tup(ring(a)), tup(ring(a + 1, 1 + L*.5)), tup(e)], [.045, .032, .008], "metal", .01); an.add(ball(tup(e), .042), "glow", k=.004)
            if k % 2: i = ring(a, .72); chain(an, [tup(ring(a)), tup(i)], [.036, .008], "metal", .01)
    c.sculpt("Head", "antlers", an, .005, 5200, max_cell=.0105); crown(c, (0, .3, .1), .2, .62); c.paint_hide(TONES)

def take_b(c):
    """The Night Elk: two vast flat palms spread level to each side, each a slab of night sky with a gold-tined edge."""
    body(c, 1.15); tail(c); an = Sculpt("dark")
    for s in (1., -1.):
        chain(an, [(.06*s, .12, .03), (.26*s, .26, .06), (.5*s, .36, .1)], [.055, .06, .07], k=.014); nrm = V((-.35*s, 1, -.25))
        F = [V((.4*s, .32, .08)), V((.72*s, .42, .1)), V((1.1*s, .6, .14)), V((1.38*s, .8, .2))]
        an.add(ribbon(F, (.07, .24, .3, .16), tup(nrm), .035), "dark", k=.02)
        for k in range(7):                                             # tines: round the front, the tip and the back edge
            x, z, dx, dz, L = ((.62, -.12, .1, -1, .26), (.88, -.16, .3, -1, .34), (1.16, -.14, .6, -1, .36), (1.4, .02, 1, -.5, .36), (1.44, .24, 1, .2, .34), (1.24, .42, .6, 1, .3), (.92, .4, .3, 1, .24))[k]
            y = .36 + .46*max(0, (x - .5)/.9)**1.3; p = V((x*s, y, z)); d = V((dx*s, .45, dz)); d /= np.linalg.norm(d); e = p + d*L
            chain(an, [tup(p - d*.08), tup(p + d*L*.5 + V((0, -.02, 0))), tup(e)], [.05, .036, .008], "metal", .012); an.add(ball(tup(e), .04), "glow", k=.004)
        S = [(.62, .405, .14), (.86, .5, .02), (1.06, .6, .26), (1.3, .77, .12)]
        for p, q in zip(S, S[1:]): an.add(limb((p[0]*s, p[1] + .03, p[2]), (q[0]*s, q[1] + .03, q[2]), .01), "metal", k=.003)
        for k, p in enumerate(S): M.star(an, (p[0]*s, p[1] + .035, p[2]), (.08, .13, .1, .14)[k], tup(nrm), 4, "belly")
    c.sculpt("Head", "antlers", an, .005, 5600, max_cell=.0105); crown(c, (0, .2, .06), .2, .7); c.paint_hide(TONES)

def take_c(c):
    """The Comet Stag: a vast white mane and comet tail; antlers sweep back over the body in two long bows."""
    body(c, 1.1, 1.45); tail(c, 1.25); an = Sculpt("metal")
    for s in (1., -1.):
        P = [V((.06*s, .12, .03)), V((.34*s, .36, .0)), V((.72*s, .6, .22)), V((.92*s, .98, .5)), V((.84*s, 1.36, .8)), V((.56*s, 1.7, 1.0))]
        chain(an, [tup(p) for p in P], [.05, .056, .054, .048, .036, .01], k=.014)
        for k in range(1, 5):
            for j, (o, L) in enumerate(((V((s*.9, .35, -.2)), .36), (V((-.1*s, 1, -.1)), .3))):
                d = o/np.linalg.norm(o); p = P[k]; e = p + d*L*(1.1 - .1*k); chain(an, [tup(p), tup((p + e)/2 + V((0, -.03, 0))), tup(e)], [.042, .03, .008], k=.01); an.add(ball(tup(e), .04), "glow", k=.004)
    c.sculpt("Head", "antlers", an, .005, 5200, max_cell=.0105); crown(c, (0, .22, .04), .2, .7); c.paint_hide(TONES)

if __name__ == "__main__":
    rig = json.load(open(R + "/rig.json"))["astrarch"]
    k = sys.argv[1]; c = Creature(rig, rig["colors"]); globals()["take_" + k](c)
    print(k, c.write(os.path.join(sys.argv[2], f"zz_take_{k}.glb")), "triangles")
