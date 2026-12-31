"""Step 654 (plan row BL5): the three rough blockouts on the Solarch design sheet. Not production.  $BPY solarch_takes.py a|b|c <out_dir>"""
import sys, os
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R)
import json, numpy as np
from kit import *
from kit import Creature
from monsters import chain, side
from monsters_wild import V, cs, eyes, sn, tup
import monsters_sky as M
TONES={**M.TONES["solarch"], "belly": ((.88, .87, .85), M.FUR), "accent": ((.86, .85, .84), (9, 9, 9)), "metal": ((.86, .85, .84), (14, 14, 14))}
# slots: belly = cream (the head), accent = bright gold, main = gold-bronze (shoulders), dark = dark bronze (hindquarters, the head's dark edge), metal = gilding


def lion(c, chest=1.):
    c.detail = .8
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("dark"); g.add(blob((.02*s, .04, .02), (.16, .28, .24))); g.add(limb((.04*s, -.06, -.06), (.045*s, -.27, -.1), .13, .08), k=.06); g.add(limb((.045*s, -.27, -.1), (.05*s, -.37, .08), .075, .05), k=.03); g.add(limb((.05*s, -.37, .08), (.05*s, -.49, -.02), .05, .055), k=.02)
        M.paw(g, .05*s, -.49, -.07, .95, "dark"); g.add(torus((.05*s, -.42, .03), .064, .016, (30, 0, 0)), "metal", k=.004); g.carve(rbox((0, -.63, 0), (.5, .085, .7), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .007, 1500)
        c.bend(f"Leg{i}", g, .025, {f"Leg{i}": ((.03*s, .04, 0), (.045*s, -.27, -.1)), f"Shin{i}": ((.045*s, -.27, -.1), (.05*s, -.37, .08)), f"Foot{i}": ((.05*s, -.4, .05), (.05*s, -.49, -.2))})
        s = side(c, f"Arm{i}"); a = Sculpt("main"); a.add(blob((0, 0, 0), (.16*chest, .25, .18))); a.add(limb((0, -.08, 0), (.01*s, -.42, .04), .13, .09), k=.05); a.add(limb((.01*s, -.42, .04), (.01*s, -.72, -.05), .09, .074), "dark", k=.03); M.paw(a, .01*s, -.79, -.1, 1.2, "dark")
        a.add(cyl((.01*s, -.5, .02), (.01*s, -.66, -.03), .098, .016), "metal", k=.006); c.sculpt(f"Arm{i}", "arm", a, .0065, 1700); c.bend(f"Arm{i}", a, .025, {f"Arm{i}": ((0, 0, 0), (.01*s, -.4, .04)), f"Fore{i}": ((.01*s, -.44, .04), (.01*s, -.7, -.04)), f"Paw{i}": ((.01*s, -.79, -.03), (.01*s, -.79, -.3))})
    b = Sculpt("main"); b.add(blob((0, .12, -.44), (.35*chest, .38*chest, .38))); b.add(blob((0, .09, .02), (.27, .27, .5)), k=.12); b.add(blob((0, .08, .42), (.29, .28, .3)), k=.1); b.add(limb((0, .22, -.5), (0, .3, -.74), .26, .2), k=.1)
    b.paint(blob((0, .1, .5), (.6, .6, .52)), "dark")
    for r in range(3):                                                   # fur locks carry gold back into the dark bronze
        for k in range(9): a = -100 + 25*k + 12*(r % 2); d = V((sn(a), cs(a), 0)); z = -.35 + .2*r; b.add(ribbon([d*.24 + V((0, .1, z)), d*.33 + V((0, .1, z + .12)), d*.31 + V((0, .1, z + .3))], (.06, .075, .01), d, .025), ("accent", "main", "main")[r], k=.015)
    for k in range(8):                                                   # the chest: cream locks under the chin
        a = -70 + 20*k; d = V((sn(a), 0, -cs(a))); b.add(ribbon([V((0, .24, -.62)) + d*.14, V((0, .08, -.62)) + d*.25, V((0, -.2, -.58)) + d*.2], (.06, .07, .01), d, .025), "belly" if k % 2 else "accent", k=.012)
    c.sculpt("Hips", "body", b, .0085, 5200)


def head(c):
    h = Sculpt("belly"); h.add(blob((0, .04, -.03), (.215, .2, .23))); h.add(limb((0, -.02, -.15), (0, -.05, -.34), .135, .105), k=.04); h.add(limb((0, .06, -.2), (0, .02, -.38), .06, .05), k=.03); h.add(limb((0, -.13, -.1), (0, -.18, -.3), .09, .055), "accent", k=.02)
    h.add(blob((0, .012, -.42), (.052, .034, .028)), "dark", k=.01); h.add(blob((.11, .105, -.19), (.09, .034, .07), (16, -14, 20)), k=.018, sym=True)
    h.carve(blob((0, -.115, -.32), (.09, .02, .12), (-5, 0, 0)), k=.008, slot="pupil")
    for s in (1., -1.): h.add(tip((.06*s, -.085, -.39), (.062*s, -.2, -.395), .024), "claw", k=.004); h.add(blob((.19*s, .22, .02), (.065, .085, .035), (0, 20*s, -24*s)), "dark", k=.02)
    h.carve(ball((.098, .056, -.222), .04), k=.01, slot="pupil", sym=True); h.add(ribbon([(0, .1, -.26), (0, .2, -.16), (0, .27, .02)], (.03, .06, .03), (0, .7, -.7), .02), "metal", k=.008)
    h.add(blob((0, .03, .13), (.27, .27, .09)), "dark", k=.02)              # a dark hood: the cream face never touches the pale floor
    return h


def wings(c, feathers):
    """Broad wings, dark bronze under a gold leading edge."""
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("dark"); F = [V((0, 0, 0)), V((.35*s, .14, -.04)), V((.8*s, .22, 0)), V((1.3*s, .12, .12))]
        chain(w, [tup(p) for p in F], [.065, .055, .04, .014], "metal", .012); feathers(w, s, F)
        c.sculpt(f"Wing{i}", "wing", w, .0048, 3000, max_cell=.0085); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.52*s, 0, 0)), (f"Tip{i}", (.92*s, 0, 0))])


def broad(w, s, F):
    for j in range(9):
        q = 75 - 16*j; L = (.7, .8, .9, 1.0, 1.05, 1.0, .9, .78, .62)[j]; d = V((sn(q)*s, -.04, cs(q))); o = F[0]*(1 - j/8) + F[2]*(j/8) + V((0, .01, .02)); w.add(ribbon([o, o + d*L*.45, o + d*L*.84, o + d*L], (.05, .085, .09, .014), (0, 1, 0), .014), ("dark", "main")[j % 2], k=.008)
    for j in range(6):
        q = 60 - 22*j; L = .5; d = V((sn(q)*s, .02, cs(q))); o = F[0]*.6 + F[1]*.4 + V((0, .03, .06)); w.add(ribbon([o, o + d*L*.5, o + d*L], (.05, .07, .014), (0, 1, 0), .012), "accent", k=.006)


def ray(m, at, d, L, w, flat, slot, wave=0., side_=None):
    """One long flat ray: broad near the root, drawn out to a point."""
    at, d = V(at, float), V(d, float); t = np.cross(d, V(flat, float)); t /= np.linalg.norm(t)
    m.add(ribbon([at, at + d*L*.4 + t*wave, at + d*L*.75 - t*wave*.6, at + d*L], (w*.7, w, w*.6, .004), tup(V(flat, float)), .026), slot, k=.004)


def disc(m, C, tilt, R0, R1, n, w, low=.45, both=True):
    """Gold rays, each laid on a wider dark-bronze one (its edge against the pale floor), round a centre in a plane that leans back by
    `tilt` degrees; the ones under the chin are shorter, so the sun stands on the shoulders."""
    u = V((1., 0, 0)); v = V((0, cs(tilt), sn(tilt))); nrm = V((0, sn(tilt), -cs(tilt)))
    for k in range(n):
        a = 360*k/n; d = u*sn(a) + v*cs(a); q = (1 + cs(a))/2; L = (low + (1 - low)*min(1, q*1.7))*(R1*(1 if k % 2 == 0 else .8) - R0); g = "accent" if k % 2 == 0 else "metal"
        ray(m, C + d*R0, d, L, w*1.3, nrm, "dark"); ray(m, C + d*R0 + nrm*.026, d, L*.88, w*.85, nrm, g)
        if both: ray(m, C + d*R0 - nrm*.026, d, L*.88, w*.7, nrm, g)


def tail(c, big=1.):
    t = Sculpt("dark"); chain(t, [(0, .0, -.04), (0, -.08, .18), (0, -.04, .38), (0, .12, .52)], [.07, .05, .04, .034], k=.02)
    for k in range(9): a = 40*k; d = V((sn(a), cs(a)*.5, cs(a)*.7)); t.add(ribbon([V((0, .11, .51)), V((0, .2, .58)) + d*.08*big, V((0, .2 + .2*big, .6 + .06*big)) + d*.03], (.02, .045*big, .005), d, .018), "accent" if k % 3 else "metal", k=.005)
    c.sculpt("Tail0", "tail", t, .005, 1000)


def take_a(c):
    """The Sunrise: a standing disc of long gold rays leans back over the shoulders; broken, five tall dark-gold rays stay as a crown."""
    lion(c, 1.08); h = head(c); C = V((0, .12, .17)); T = 18; u = V((1., 0, 0)); v = V((0, cs(T), sn(T))); nrm = V((0, sn(T), -cs(T)))
    v = V((0, cs(44), sn(44))); nrm = V((0, sn(44), -cs(44)))
    for a, L in ((-78, .95), (-40, 1.08), (0, 1.2), (40, 1.08), (78, .95)):  # what stays: the last five rays, leaning back behind the disc
        d = u*sn(a) + v*cs(a); ray(h, C + d*.1 - nrm*.05, d, L, .16, nrm, "dark"); ray(h, C + d*.16 - nrm*.026, d, L*.86, .1, nrm, "metal"); ray(h, C + d*.16 - nrm*.078, d, L*.86, .12, nrm, "metal")
    c.sculpt("Head", "head", h, .0055, 4600, max_cell=.011); eyes(c, "Head", [(.097, .056, -.228, .032)], (.5, .5))
    v = V((0, cs(T), sn(T))); nrm = V((0, sn(T), -cs(T)))
    m = Sculpt("dark"); disc(m, C, T, .16, 1.25, 16, .11); m.add(torus(tup(C + nrm*.04), .32, .035, (90 - T, 0, 0)), "metal", k=.004); c.sculpt("Head", "mane", m, .006, 6500, max_cell=.0115)
    wings(c, broad); tail(c); c.paint_hide(TONES)


def take_b(c):
    """The Sunburst: the wings themselves are rays, so mane and wings make one great burst; broken, two half-suns stay."""
    lion(c); h = head(c); c.sculpt("Head", "head", h, .0055, 3400); eyes(c, "Head", [(.097, .056, -.228, .032)], (.5, .5))
    m = Sculpt("dark"); disc(m, V((0, .06, .14)), 25, .16, 1.0, 16, .1, .6); c.sculpt("Head", "mane", m, .006, 5200, max_cell=.0105)
    def rays(w, s, F):
        for j in range(7):
            q = 98 - 21*j; L = (1.25, 1.35, 1.4, 1.32, 1.16, .95, .74)[j]; d = V((sn(q)*s, .16, cs(q))); d /= np.linalg.norm(d); o = V((.1*s, .04, 0)) + F[1]*.5*(1 - j/7)
            ray(w, o, d, L, .1, (0, 1, 0), "dark"); ray(w, o + V((0, .028, 0)), d, L*.8, .055, (0, 1, 0), ("accent", "metal")[j % 2])
    wings(c, rays); tail(c); c.paint_hide(TONES)


def take_c(c):
    """The Sundial: the disc lies over the shoulders as a wide collar, a full circle from above; broken, a ridge of tall rays down the back stays."""
    lion(c, 1.12); h = head(c); c.sculpt("Head", "head", h, .0055, 3400); eyes(c, "Head", [(.097, .056, -.228, .032)], (.5, .5))
    m = Sculpt("dark"); disc(m, V((0, .14, .2)), 70, .16, 1.2, 18, .1, .4, False); m.add(torus((0, .18, .2), .32, .04, (90 - 70, 0, 0)), "metal", k=.004); c.sculpt("Head", "mane", m, .006, 6500, max_cell=.0115)
    f = Sculpt("dark")
    for k in range(7):
        z = -.42 + .17*k; L = (.62, .86, .92, .8, .64, .48, .34)[k]; d = V((0, cs(28 + 6*k), sn(28 + 6*k))); o = V((0, .32 - .015*k, z)); ray(f, o, d, L, .1, (1, 0, 0), "dark")
        for s in (1., -1.): ray(f, o + V((.028*s, 0, 0)), d, L*.8, .055, (1, 0, 0), "accent" if k % 2 else "metal")
    c.sculpt("Hips", "ridge", f, .006, 3000, max_cell=.0115); wings(c, broad); tail(c, 1.7); c.paint_hide(TONES)


if __name__ == "__main__":
    rig = json.load(open(R + "/rig.json"))["solarch"]
    k = sys.argv[1]; c = Creature(rig, rig["colors"]); globals()["take_" + k](c)
    print(k, c.write(os.path.join(sys.argv[2], f"take_{k}.glb")), "triangles")
