"""Region 1's commanders and bosses, redrawn (step 320): Warcaller, Warden, Mender, Sluiceguard, Spire Leviathan.

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space).
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus
from monsters import BONE, CLOTH, FUR, SHELL, chain, side
from monsters_wild import V, cs, eyes, sn, tup

IRON = ((.42, .36, .3), (14, 14, 14))
TONES = {
    "warcaller": {"main": ((.45, .4, .34), FUR), "belly": ((.6, .54, .46), FUR), "dark": ((.45, .4, .36), FUR),
                  "accent": ((.45, .4, .36), CLOTH), "metal": IRON, "claw": BONE},
    "warden": {"main": ((.4, .34, .28), (12, 12, 12)), "belly": ((.5, .46, .4), CLOTH), "dark": ((.5, .48, .46), CLOTH),
               "accent": ((.42, .36, .3), (12, 12, 12)), "metal": IRON, "claw": BONE},
    "mender": {"main": ((.4, .46, .3), (14, 8, 14)), "belly": ((.62, .58, .48), FUR), "dark": ((.46, .4, .32), (26, 6, 26)),
               "accent": ((.55, .5, .34), (14, 8, 14)), "claw": BONE},
    "sluiceguard": {"main": ((.4, .4, .38), (10, 10, 10)), "belly": ((.55, .5, .46), (16, 16, 16)), "dark": ((.45, .42, .38), (22, 6, 22)),
                    "accent": ((.36, .46, .42), (10, 8, 10)), "metal": IRON, "claw": BONE},
    "spire_leviathan": {"main": ((.4, .46, .46), (6, 6, 6)), "belly": ((.6, .56, .5), (8, 8, 8)), "dark": ((.45, .48, .5), (7, 7, 7)),
                        "accent": ((.5, .5, .46), SHELL), "claw": BONE},
}


def warcaller(c):
    """A horned war-shaman: a bull-necked brute in layered hide and bone, a skull mask, a drum of skin and a torn banner."""
    c.detail = 1.0
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(blob((.01*s, -.12, .0), (.155, .27, .17))); g.add(limb((.01*s, -.2, -.02), (.02*s, -.48, -.07), .13, .085), k=.05)
        chain(g, [(.02*s, -.48, -.07), (.02*s, -.7, .07), (.02*s, -.93, -.0)], [.085, .06, .07], k=.03)       # hocked shin
        for k in range(5): a = 72*k; g.add(tip((.02*s + sn(a)*.05, -.72, .04 + cs(a)*.05), (.02*s + sn(a)*.12, -.95, .03 + cs(a)*.13), .05), "dark", k=.02)   # feathering
        g.add(blob((.015*s, -.44, -.13), (.095, .12, .05), (-10, 0, 0)), "claw", k=.008)                       # bone knee guard
        g.add(tip((.015*s, -.38, -.15), (.02*s, -.27, -.25), .035), "claw", k=.01)
        for y in (-.58, -.64): g.add(torus((.02*s, y, .0), .075, .016, (14, 0, 0)), "accent", k=.006)
        for e in (1., -1.): g.add(blob(((.02 + .047*e)*s, -.975, -.08), (.05, .065, .13)), "dark", k=.006)     # cloven hoof
        g.carve(rbox((0, -1.14, 0), (.4, .12, .5), 0.), k=.006)
        c.sculpt(f"Leg{i}", "leg", g, .006, 900, spikes=("dark",)); c.bend_along(f"Leg{i}", [(f"Leg{i}", (0, -.38, 0)), (f"Shin{i}", (0, -.56, 0)), (f"Shin{i}", (0, -.86, 0)), (f"Foot{i}", (0, -.95, 0))])
    b = Sculpt("main")
    b.add(blob((0, .0, .02), (.23, .17, .19))); b.add(limb((0, .05, .0), (0, .38, -.02), .18, .21), k=.08)
    b.add(blob((0, .56, -.02), (.33, .31, .25), (-10, 0, 0)), k=.08); b.add(blob((0, .78, .1), (.3, .19, .22)), k=.08)      # bull hump
    b.add(limb((.31, .76, -.02), (-.31, .76, -.02), .13), k=.07); b.add(limb((0, .74, -.04), (0, .95, -.12), .15, .12), k=.06)
    b.paint(fur(blob((0, .45, -.22), (.17, .26, .12)), .04, .03), "belly")
    for k in range(4):                                                                    # rib-bone breastplate
        y = .72 - .1*k
        for s in (1., -1.): chain(b, [(.02*s, y - .03, -.285 + .012*k), (.15*s, y, -.265 + .008*k), (.26*s, y + .05, -.16)], [.02, .026, .013], "claw", .006)
    b.add(limb((0, .74, -.275), (0, .34, -.255), .026, .018), "claw", k=.008)
    b.carve(ball((0, .56, -.315), .05), k=.01, slot="dark"); b.add(torus((0, .56, -.29), .06, .016, (90, 0, 0)), "metal", k=.004)
    for ring in range(2):                                                                 # fur mantle
        for k in range(13):
            a = -156 + 26*k; R = .2 + .07*ring; d = V((sn(a), 0, cs(a)))
            b.add(tip(tup(d*(R*.75) + V((0, .95 - .06*ring, .02))), tup(d*(R + .13) + V((0, .72 - .08*ring - .03*(k % 2), .03))), .075), "dark", k=.025)
    for s in (1., -1.):
        for k in range(3): b.add(blob((( .32 + .035*k)*s, .88 - .065*k, -.02), (.17 - .012*k, .055, .19 - .01*k), (0, 0, (-18 - 10*k)*s)), "accent", k=.008)   # hide pauldrons
    q = V((.4, .95, -.06)); b.add(blob(tup(q), (.085, .075, .11), (12, -25, 0)), "claw", k=.008); b.add(blob(tup(q + V((.035, -.035, -.1))), (.045, .035, .06), (12, -25, 0)), "claw", k=.02)   # beast skull
    for e in (1., -1.): b.carve(ball(tup(q + V((.035*e + .03, .015, -.075))), .022), k=.006, slot="pupil"); b.add(tip(tup(q + V((.06*e, .04, .02))), tup(q + V((.14*e, .14, .1))), .026), "claw", k=.008)
    for k in range(3): b.add(tip((-(.34 + .05*k), .92 - .03*k, -.06 + .06*k), (-(.44 + .07*k), 1.1 - .08*k, -.06 + .1*k), .036), "claw", k=.008)
    b.add(rbox((0, .1, .0), (.245, .045, .205), .03), "accent", k=.01); b.add(rbox((0, .1, -.205), (.065, .055, .025), .012), "metal", k=.005); b.carve(ball((0, .1, -.235), .03), k=.006, slot="dark")
    b.add(limb((.27, .8, -.2), (-.3, .12, -.16), .026), "accent", k=.008); b.add(limb((-.3, .12, .16), (.2, .82, .22), .026), "accent", k=.008)
    for k in range(4): b.add(blob((.16 - .12*k, .66 - .14*k, -.27), (.018, .035, .016), (0, 0, 40)), "claw", k=.004)    # teeth on the strap
    b.add(cyl((-.43, -.17, .05), (-.36, .13, .05), .165, .03), "belly", k=.015)             # the war drum
    for (y, x) in ((.13, -.36), (-.15, -.427)): b.add(torus((x, y, .05), .165, .022, (0, 0, -13)), "metal", k=.005)
    for k in range(8): a = 45*k; b.add(limb((-.36 + sn(a)*.168, .12, .05 + cs(a)*.17), (-.425 + sn(a + 22)*.168, -.14, .05 + cs(a + 22)*.17), .009), "dark", k=.004)
    c.sculpt("Hips", "body", b, .007, 5400, spikes=("dark",))
    c.balls("Hips", "sigil", [((0, .56, -.3), (.045, .045, .025), "glow")], 12)
    t = Sculpt("accent")                                                                  # torn loincloth in overlapping strips
    for k in range(10):
        a = 36*k; d = V((sn(a), 0, cs(a))); L = (.52, .36, .44, .3, .48)[k % 5]; R = .2 if abs(cs(a)) > .5 else .235
        t.add(ribbon([d*R + V((0, .08, 0)), d*(R + .05) + V((0, .08 - L*.5, 0)), d*(R + .06) + V((.02*sn(90*k), .08 - L, 0))], (.07, .075, .018), d, .014), "accent" if k % 2 else "dark", k=.004)
    t.add(rbox((0, -.14, -.262), (.04, .04, .012), .004, (0, 0, 45)), "glow", k=.003)
    c.sculpt("Hips", "cloth", t, .006, 1500, max_cell=.0105)
    h = Sculpt("main")
    h.add(blob((0, .12, .02), (.16, .16, .17))); h.add(limb((0, .06, -.08), (0, -.04, -.27), .105, .075), k=.05)
    h.add(blob((0, -.1, -.17), (.08, .045, .13), (-8, 0, 0)), "dark", k=.015)                                   # jaw
    for k in range(5): h.add(tip(((k - 2)*.03, -.12, -.17), ((k - 2)*.035, -.3 + .025*abs(k - 2), -.15), .032), "dark", k=.012)   # beard
    h.add(blob((0, .17, -.08), (.155, .12, .125)), "claw", k=.006); h.add(limb((0, .13, -.14), (0, .0, -.35), .088, .055), "claw", k=.03)   # skull mask
    h.add(blob((.08, .2, -.16), (.075, .026, .06), (14, -16, 20)), "claw", k=.015, sym=True)
    h.carve(ball((.083, .145, -.185), .047), k=.01, slot="pupil", sym=True); h.carve(tip((.02, .04, -.35), (.028, .0, -.375), .02), k=.004, slot="pupil", sym=True)
    h.carve(limb((.02, .28, -.14), (-.035, .17, -.2), .006), k=.005, slot="pupil"); h.carve(limb((-.035, .17, -.2), (-.02, .08, -.27), .006), k=.005, slot="pupil")      # crack
    for k in range(3): h.add(tip((.05 - .006*k, -.03, -.31 + .05*k), (.05, -.1, -.315 + .05*k), .014), "claw", k=.003, sym=True)
    h.add(tip((.07, -.09, -.2), (.1, .02, -.26), .022), "claw", k=.004, sym=True)
    h.add(tip((.14, .12, .04), (.29, .05, .1), .05), k=.02, sym=True)
    for k in range(5): h.add(tip(((k - 2)*.05, .25, .03), ((k - 2)*.075, .22, .24), .06), "dark", k=.02)
    c.sculpt("Head", "head", h, .005, 2700, spikes=("dark",))
    eyes(c, "Head", [(.08, .145, -.168, .03)])
    hn = Sculpt("claw")
    for s in (1., -1.):
        pts = [(.1*s, .22, .0), (.25*s, .3, .03), (.4*s, .29, .05), (.49*s, .4, .03), (.48*s, .56, -.04)]; rs = [.07, .062, .05, .035, .008]
        if s < 0: pts, rs = pts[:4] + [(-.5, .46, .0)], [.07, .062, .05, .036, .024]          # one horn broken
        chain(hn, pts, rs, k=.02)
        for m in range(3):
            for u in (.2, .5, .8): p = V(pts[m])*(1 - u) + V(pts[m + 1])*u; hn.carve(torus(tup(p), rs[m]*(1 - u) + rs[m + 1]*u + .003, .006, (0, 0, 80 - 25*m*s)), k=.006)
        hn.add(torus((.2*s, .275, .02), .07, .014, (0, 0, 62*s)), "metal", k=.004)
        hn.add(limb((.22*s, .22, .02), (.23*s, .11, .02), .007), "accent", k=.003); hn.add(blob((.23*s, .08, .02), (.02, .035, .012)), "glow", k=.003)
    c.sculpt("Head", "horns", hn, .005, 1300)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(blob((.01*s, -.05, .0), (.125, .16, .125))); a.add(limb((0, -.1, .0), (.01*s, -.4, .01), .105, .08), k=.04); a.add(limb((.01*s, -.4, .01), (0, -.68, -.1), .09, .066), k=.025)
        for k in range(3): a.add(tip((.05*s, -.34 - .08*k, .05), (.1*s, -.47 - .08*k, .14), .05), "dark", k=.02)
        a.add(cyl((0, -.5, -.03), (0, -.67, -.1), .087, .012), "accent", k=.006)
        for k in (-1, 0, 1): a.add(limb((k*.045, -.49, -.115), (k*.04, -.67, -.18), .019, .013), "claw", k=.004)
        for y, z in ((-.52, -.04), (-.65, -.09)): a.add(torus((0, y, z), .088, .012, (20, 0, 0)), "metal", k=.004)
        a.add(blob((0, -.78, -.15), (.078, .07, .082)), k=.025)
        for k in range(4): x = (k - 1.5)*.036; chain(a, [(x, -.755, -.215), (x, -.82, -.225), (x, -.835, -.16)], [.023, .022, .02], k=.008)
        c.sculpt(f"Arm{i}", "arm", a, .005, 1150, spikes=("dark",)); c.bend_along(f"Arm{i}", [(f"Arm{i}", (0, -.32, 0)), (f"Fore{i}", (0, -.48, 0))])
        if s > 0:
            st = Sculpt("metal"); st.slot = "dark"
            chain(st, [(0, -1.6, -.17), (.012, -.9, -.17), (-.01, -.2, -.17), (.0, .72, -.17)], [.026, .031, .029, .032], "accent", .02)
            for y in (-.6, -.96, .3): st.add(torus((0, y, -.17), .032, .011), "dark", k=.004)
            st.add(limb((-.1, .62, -.17), (.48, .66, -.17), .021, .015), "accent", k=.008); st.add(torus((.0, .64, -.17), .034, .014, (0, 0, 30)), "dark", k=.004)
            st.add(blob((0, .82, -.18), (.07, .075, .085)), "claw", k=.008); st.add(blob((0, .765, -.25), (.04, .035, .05)), "claw", k=.015)    # skull finial
            for e in (1., -1.): st.carve(ball((.028*e, .83, -.25), .019), k=.005, slot="glow"); st.add(tip((.05*e, .86, -.16), (.16*e, 1.0, -.14), .026), "claw", k=.006)
            st.add(tip((0, .87, -.17), (0, 1.06, -.15), .028), "metal", k=.006)
            for e in (.12, .44): st.add(limb((e, .64, -.17), (e, .55, -.17), .006), "dark", k=.002)
            c.sculpt("Arm0", "staff", st, .005, 1300)
            pn = Sculpt("accent")                                                         # the banner, three rotting tails
            for k in range(4):
                x = .075 + .1*k; L = (.62, .44, .66, .38)[k]
                pn.add(ribbon([(x, .63, -.17), (x + .015, .63 - L*.45, -.155 - .03*(k % 2)), (x - .01, .63 - L*.8, -.18 + .03*(k % 2)), (x + .025, .63 - L, -.16)], (.058, .06, .045, .008), (0, 0, 1), .011), k=.01)
            for (x, y, r) in ((.14, .38, .03), (.33, .26, .035), (.24, .16, .025)): pn.carve(ball((x, y, -.17), r), k=.004)
            pn.paint(rbox((.22, .45, -.17), (.075, .075, .06), 0., (0, 0, 45)), "glow"); pn.paint(rbox((.22, .45, -.17), (.045, .045, .08), 0., (0, 0, 45)), "accent")
            pn.paint(rbox((.22, .6, -.17), (.3, .02, .08), 0.), "dark")
            c.sculpt("Arm0", "banner", pn, .005, 850, max_cell=.0085); c.held.update({"Arm0__staff": "Staff", "Arm0__banner": "Staff"})
    c.paint_hide(TONES["warcaller"])


def warden(c):
    """Gilded armour with nobody in it: floating plates round a column of light, a split halo, a battered tower shield."""
    c.bend_along("Hips", [("Hips", (0, -.12, 0)), ("Hem", (0, -.6, 0))])
    c.detail = 1.4
    b = Sculpt("main")
    b.add(blob((0, .24, .0), (.235, .25, .185))); b.add(blob((0, .3, -.06), (.2, .18, .155)), k=.03)            # cuirass
    b.add(limb((0, .46, -.2), (0, .08, -.215), .02, .012), k=.03)                                               # keel
    b.carve(cyl((0, -.3, 0), (0, .12, 0), .155, .02), k=.01, slot="dark"); b.carve(cyl((0, .3, 0), (0, .7, 0), .1, .02), k=.01, slot="dark")
    b.add(torus((0, .455, .0), .125, .027), "accent", k=.008); b.add(torus((0, .045, .0), .185, .022, (0, 0, 0)), "accent", k=.006)
    b.carve(limb((.05, .42, -.2), (.15, .12, -.19), .007), k=.008, slot="dark", sym=True)                       # engraved seams
    b.carve(limb((-.17, .36, -.14), (-.03, .2, -.23), .009), k=.004, slot="glow"); b.carve(limb((-.03, .2, -.23), (-.08, .08, -.2), .008), k=.004, slot="glow")     # a wound of light
    b.add(blob((0, .3, -.225), (.05, .062, .02)), "accent", k=.006)
    for k in range(6): a = 60*k; b.add(tip((sn(a)*.04, .3 + cs(a)*.05, -.225), (sn(a)*.1, .3 + cs(a)*.115, -.205), .017), "accent", k=.004)    # sun crest
    for s in (1., -1.):
        for k in range(3): b.add(blob(((.3 + .035*k)*s, .47 - .065*k, 0), (.135 - .008*k, .05, .155 - .012*k), (0, 0, (-16 - 12*k)*s)), "main" if k % 2 else "accent", k=.005)
        b.add(tip((.28*s, .5, .02), (.37*s, .68, .06), .04), "accent", k=.012)
    for j in range(8):                                                                    # fauld: hanging plates, gaps between
        a = 45*j + 22.5; d = V((sn(a), 0, cs(a)))
        for m in range(3):
            y = -.06 - .18*m; R = .2 + .012*m - .035*(m == 2); w = (.083, .072, .05)[m]
            if j % 3 == 1 and m == 2: continue
            b.add(ribbon([d*R + V((0, y, 0)), d*(R + .025) + V((0, y - .1, 0)), d*(R + .01) + V((0, y - (.15 if m < 2 else .23), 0))], (w, w*.95, w*.55 if m < 2 else .01), d, .014), "accent" if m == 1 else "main", k=.003)
    c.sculpt("Hips", "plate", b, .006, 5200, max_cell=.0115)
    g = Sculpt("glow")                                                                    # the light inside
    chain(g, [(0, .5, 0), (0, .1, 0), (0, -.2, 0), (0, -.5, 0), (0, -.82, .02)], [.05, .085, .1, .055, .008], k=.02)
    c.sculpt("Hips", "light", g, .008, 420)
    h = Sculpt("main")
    h.add(blob((0, .14, .0), (.145, .18, .155))); h.add(tip((0, .12, -.12), (0, -.06, -.15), .085), k=.03)       # barbute
    h.add(blob((0, .22, -.1), (.135, .035, .085), (12, 0, 0)), "accent", k=.008); h.add(limb((0, .3, -.11), (0, .04, -.165), .017, .012), "accent", k=.006)
    h.add(blob((0, .3, .03), (.02, .11, .16)), "accent", k=.01);
    for k in range(4): h.add(tip((0, .37 - .02*k, -.06 + .06*k), (0, .5 - .03*k, .02 + .085*k), .03), "accent", k=.01)
    h.carve(blob((.055, .165, -.15), (.05, .013, .06), (0, 0, 8)), k=.004, slot="pupil", sym=True); h.carve(rbox((0, .05, -.17), (.008, .075, .05), 0.), k=.004, slot="pupil")
    for k in range(3): h.carve(ball((.05 + .018*k, .05 - .0*k, -.135 + .014*k), .009), k=.003, slot="pupil", sym=True)
    h.carve(limb((-.12, .3, -.06), (-.05, .24, -.14), .008), k=.005, slot="dark"); h.carve(limb((0, -.2, 0), (0, .08, .02), .095), k=.01, slot="dark")
    c.sculpt("Head", "helm", h, .005, 2300, spikes=("accent",))
    c.balls("Head", "eyes", [((.055*s, .165, -.125), (.042, .011, .014), "eye") for s in (1., -1.)], 8)
    ha = Sculpt("glow")                                                                   # a broken halo
    ha.add(torus((0, .36, .13), .27, .015, (72, 0, 0)))
    ha.carve(ball((.2, .56, .1), .062), k=.004); ha.carve(ball((-.27, .33, .13), .045), k=.004)
    for k in range(9): a = -80 + 20*k; d = V((sn(a), cs(a)*.95, -cs(a)*.3)); ha.add(tip(tup(V((0, .36, .13)) + d*.28), tup(V((0, .36, .13)) + d*(.4 if k % 2 == 0 else .35)), .017), "accent", k=.004)
    c.sculpt("Head", "halo", ha, .005, 800, max_cell=.008, spikes=("accent",))
    for i in range(2):
        s = side(c, f"Arm{i}"); m = Sculpt("main")
        m.add(cyl((.0, -.06, 0), (.015*s, -.16, 0), .066, .015), "accent")
        m.add(cyl((.018*s, -.2, .0), (.035*s, -.34, -.01), .07, .02)); m.add(blob((.045*s, -.2, .03), (.05, .06, .06)), "accent", k=.01); m.add(tip((.05*s, -.2, .05), (.1*s, -.15, .16), .03), "accent", k=.01)
        m.add(limb((0, .0, 0), (.035*s, -.36, -.01), .03, .03), "glow", k=.003)
        m.add(blob((.04*s, -.41, -.02), (.058, .056, .062)), k=.006)
        for k in range(3): chain(m, [((.04 + (k - 1)*.032)*s, -.43, -.065), ((.04 + (k - 1)*.034)*s, -.49, -.07), ((.04 + (k - 1)*.03)*s, -.5, -.02)], [.02, .018, .012], "accent", .004)
        if s > 0:                                                                         # the tower shield
            w = Sculpt("main")
            w.add(rbox((.1, -.3, -.225), (.245, .4, .028), .025), "main", k=.004); w.add(tip((.1, -.66, -.225), (.1, -.84, -.225), .17), "main", k=.03)
            w.carve(rbox((.1, -.74, -.36), (.4, .3, .09), 0.), k=.004); w.carve(rbox((.1, -.74, -.09), (.4, .3, .095), 0.), k=.004)
            for x in (-.135, .335): w.add(limb((x, .07, -.235), (x, -.66, -.235), .024), "metal", k=.004)
            w.add(limb((-.135, .09, -.235), (.335, .09, -.235), .026), "metal", k=.004); w.add(limb((.1, .08, -.258), (.1, -.72, -.25), .02, .014), "accent", k=.006); w.add(limb((-.12, -.27, -.256), (.32, -.27, -.256), .018), "accent", k=.006)
            w.add(blob((.1, -.27, -.265), (.085, .085, .05)), "accent", k=.006); w.add(ball((.1, -.27, -.3), .042), "glow", k=.004)
            for k in range(8): a = 45*k; w.add(tip((.1 + sn(a)*.08, -.27 + cs(a)*.08, -.262), (.1 + sn(a)*.15, -.27 + cs(a)*.15, -.258), .018), "accent", k=.003)
            for (p, q) in (((-.08, .02, -.262), (.06, -.16, -.262)), ((-.03, .04, -.262), (.07, -.1, -.262)), ((.18, -.42, -.262), (.3, -.58, -.262)), ((.25, -.06, -.262), (.31, -.2, -.262))): w.carve(limb(p, q, .009, .013), k=.005, slot="dark")    # sword scars
            w.carve(ball((.36, .12, -.225), .085), k=.008, slot="dark"); w.carve(ball((-.16, -.5, -.225), .05), k=.006, slot="dark")             # bites
            for x in (-.135, .335):
                for k in range(4): w.add(ball((x, -.02 - .17*k, -.262), .014), "accent", k=.002)
            c.sculpt("Arm0", "shield", w, .005, 2400, max_cell=.0095)
        c.sculpt(f"Arm{i}", "arm", m, .005, 900)
    c.paint_hide(TONES["warden"])


def mender(c):
    """A moth-like leaf priest: a mantle of veined leaves, an antlered bark mask with feathered antennae, a living staff."""
    c.bend_along("Hips", [("Hips", (0, -.12, 0)), ("Hem", (0, -.6, 0))])
    c.detail = 1.35
    b = Sculpt("main")
    for tier, (n, y0, R0, L, w) in enumerate(((8, -.12, .13, .68, .115), (9, .12, .13, .5, .115), (8, .33, .1, .36, .1))):      # three tiers of leaves
        for j in range(n):
            a = 360*j/n + 20*tier + (180/n if tier == 2 else 0); d = V((sn(a), 0, cs(a))); l = L*(1 - .12*(j % 2))
            if tier > 0 and cs(a) < -.8: l *= .62                                           # open at the front
            P = [d*R0 + V((0, y0, 0)), d*(R0 + .12 + .03*tier) + V((0, y0 - l*.42, 0)), d*(R0 + .19 + .04*tier) + V((0, y0 - l*.8, 0)), d*(R0 + .27 + .04*tier) + V((0, y0 - l, 0))]
            f = d*.95 + V((0, .32, 0)); sl = "accent" if (j + tier) % 4 == 0 else "main"
            b.add(ribbon(P, (w*.5, w, w*.72, .008), f, .013), sl, k=.004)
            chain(b, [tup(p + d*.014) for p in P], [.012, .011, .008, .004], "dark", .004)    # midrib
    b.add(limb((0, -.5, 0), (0, .34, 0), .06, .13), "dark", k=.01)
    b.add(blob((0, .24, -.03), (.135, .15, .12)), "dark", k=.02)
    for k in range(15): a = 24*k; d = V((sn(a), 0, cs(a))); b.add(tip(tup(d*.09 + V((0, .42, -.01))), tup(d*(.23 + .02*(k % 2)) + V((0, .35 - .03*(k % 2), -.01))), .052), "belly", k=.02)  # moth ruff
    for s in (1., -1.):                                                                    # ribs of twig caging the heart
        for k in range(3): chain(b, [(.02*s, .28 - .085*k, -.245), (.075*s, .275 - .085*k, -.215), (.12*s, .27 - .08*k, -.12)], [.008, .013, .014], "dark", .004)
    b.add(limb((0, .3, -.235), (0, .06, -.23), .012), "dark", k=.004)
    c.sculpt("Hips", "mantle", b, .005, 6400, max_cell=.009, spikes=("belly",))
    c.balls("Hips", "heart", [((0, .18, -.17), (.068, .075, .055), "glow")], 12)
    h = Sculpt("dark")
    h.add(blob((0, .12, .03), (.135, .15, .13)))
    h.add(blob((0, .12, -.07), (.12, .165, .075)), "claw", k=.008); h.add(tip((0, .02, -.1), (0, -.13, -.13), .075), "claw", k=.03)    # long mask
    h.add(limb((0, .22, -.145), (0, .03, -.165), .016, .022), "claw", k=.015); h.add(blob((.055, .19, -.125), (.052, .016, .03), (10, -12, -16)), "claw", k=.012, sym=True)
    h.carve(blob((.054, .14, -.145), (.036, .025, .04), (0, 0, -14)), k=.006, slot="pupil", sym=True); h.carve(limb((.054, .11, -.14), (.05, .02, -.14), .006, .003), k=.004, slot="dark", sym=True)
    for k in range(3): h.carve(limb((.0, .25 - .022*k, -.135), (.07, .262 - .022*k, -.11), .004), k=.004, slot="dark", sym=True)        # grain
    for s in (1., -1.):
        chain(h, [(.07*s, .24, -.0), (.14*s, .37, .02), (.2*s, .46, -.02), (.21*s, .6, -.04)], [.028, .022, .016, .006], "dark", .012)        # twig antlers
        chain(h, [(.13*s, .35, .02), (.24*s, .4, .06), (.31*s, .5, .07)], [.018, .013, .005], "dark", .01); chain(h, [(.2*s, .46, -.02), (.13*s, .55, -.03)], [.013, .004], "dark", .008)
        for (x, y, z, q) in ((.31, .5, .07, 30), (.21, .6, -.04, -10), (.13, .55, -.03, -40)): h.add(ribbon([(x*s, y - .02, z), ((x + .03)*s, y + .03, z + .01), ((x + .05)*s, y + .08, z)], (.01, .03, .004), (0, .3, 1), .009), "main", k=.003)
        A = [(.035*s, .27, -.1), (.07*s, .4, -.2), (.13*s, .46, -.3)]; chain(h, A, [.011, .009, .005], "belly", .006)                  # feathered antennae
        for k in range(6): t = .25 + .13*k; p = V(A[1])*(1 - t*2 + 1 - 1) if t < 0 else (V(A[0])*(1 - 2*t) + V(A[1])*2*t if t < .5 else V(A[1])*(2 - 2*t) + V(A[2])*(2*t - 1)); h.add(tip(tup(p), tup(p + V((.06*s, .035, .02))), .011), "belly", k=.003); h.add(tip(tup(p), tup(p + V((-.045*s, .04, -.0))), .011), "belly", k=.003)
    for j in range(6): a = -100 + 40*j; d = V((sn(a), .0, cs(a))); h.add(ribbon([d*.09 + V((0, .24, .03)), d*.18 + V((0, .23, .04)), d*.25 + V((0, .08, .05)), d*.27 + V((0, -.05, .05))], (.04, .07, .05, .006), d + V((0, .5, 0)), .013), "main", k=.004)   # leaf hood
    c.sculpt("Head", "mask", h, .0045, 3000, max_cell=.0085, spikes=("belly",))
    c.balls("Head", "eyes", [((.054*s, .14, -.128), (.024, .016, .014), "eye") for s in (1., -1.)], 8)
    for i in range(2):
        s = side(c, f"Arm{i}"); m = Sculpt("dark")
        chain(m, [(-.08*s, .03, 0), (.02*s, -.12, .03), (.03*s, -.32, -.03)], [.045, .036, .028], k=.012); m.add(blob((.04*s, -.37, -.045), (.036, .042, .036)), k=.012)
        for k in range(4): x = .04*s + (k - 1.5)*.024; chain(m, [(x, -.39, -.06), (x*1.05, -.45, -.1), (x, -.49, -.09)], [.013, .011, .004], k=.004)
        for k in range(4): a = 90*k + 30; d = V((sn(a), 0, cs(a))); m.add(ribbon([d*.03 + V((0, -.02, .01)), d*.085 + V((.01*s, -.14, .01)), d*.12 + V((.02*s, -.28 - .04*(k % 2), .0))], (.035, .058, .006), d, .012), "main", k=.004)     # leaf sleeve
        if s > 0:
            chain(m, [(.11, -.74, -.12), (.135, -.45, -.11), (.105, -.1, -.13), (.13, .25, -.115), (.12, .46, -.12)], [.018, .024, .022, .022, .026], "dark", .015)
            chain(m, [(.13, -.6, -.13), (.1, -.3, -.1), (.135, .05, -.11), (.1, .36, -.125)], [.01, .014, .013, .01], "main", .006)                  # vine
            for j in range(4): a = 90*j + 20; d = V((sn(a), 0, cs(a))); o = V((.12, .46, -.12)); chain(m, [tup(o), tup(o + d*.1 + V((0, .08, 0))), tup(o + d*.1 + V((0, .2, 0))), tup(o + d*.035 + V((0, .31, 0)))], [.02, .015, .012, .005], "dark", .008)    # twig claw
            m.add(blob((.12, .6, -.12), (.07, .085, .07)), "glow", k=.003)
            for (y, a) in ((.36, 70), (.1, 200), (-.2, 320), (-.5, 100)): d = V((sn(a), 0, cs(a))); o = V((.12, y, -.12)); m.add(ribbon([o + d*.02, o + d*.08 + V((0, .04, 0)), o + d*.15 + V((0, .03, 0))], (.01, .034, .004), (0, 1, 0), .009), "main", k=.003)
        c.sculpt(f"Arm{i}", "arm", m, .0045, 1900 if s > 0 else 1000, max_cell=.0085)
    c.paint_hide(TONES["mender"])


def sluiceguard(c):
    """A drowned lock-keeper: riveted diving plate swallowed by weed and barnacles, behind a gate that still runs with water."""
    c.detail = 1.0
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("dark")
        g.add(limb((0, .02, 0), (.01*s, -.6, .0), .17, .15));
        for y in (-.06, -.16, -.26): g.add(torus((.0, y, 0), .155, .028), k=.02)                                  # suit folds
        g.add(blob((.02*s, -.16, -.05), (.2, .19, .18)), "main", k=.01); g.add(blob((0, -.37, -.13), (.14, .12, .1)), "accent", k=.01); g.add(tip((0, -.37, -.2), (0, -.33, -.32), .05), "accent", k=.02)
        g.add(cyl((0, -.48, 0), (0, -.66, 0), .185, .03), "main", k=.01); g.add(torus((0, -.48, 0), .182, .024), "metal", k=.005)
        g.add(rbox((0, -.71, -.07), (.2, .085, .28), .05), "metal", k=.02); g.add(blob((0, -.69, -.3), (.2, .1, .13)), "metal", k=.03); g.add(rbox((0, -.77, -.08), (.22, .03, .32), .02), "dark", k=.008)
        for k in range(6): a = 60*k + 30; g.add(ball((sn(a)*.186, -.57, cs(a)*.186), .018), "metal", k=.003)
        g.carve(rbox((0, -.88, 0), (.5, .1, .6), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .008, 900); c.bend_along(f"Leg{i}", [(f"Leg{i}", (0, -.28, 0)), (f"Shin{i}", (0, -.44, 0)), (f"Shin{i}", (0, -.57, 0)), (f"Foot{i}", (0, -.67, 0))])
    b = Sculpt("main")
    b.add(blob((0, .5, .0), (.54, .45, .38))); b.add(rbox((0, .56, .02), (.46, .3, .3), .14), k=.06)               # barrel of diving plate
    b.add(blob((0, .02, 0), (.38, .17, .28)), "dark", k=.03)
    for (y, w, d) in ((.14, .42, .3), (.4, .535, .375), (.7, .52, .365)):
        for k in range(22):
            a = 360*k/22; p = V((sn(a)*w, y, cs(a)*d)); b.add(ball(tup(p), .05), "metal", k=.03)
        c.balls("Hips", f"rivets{y}", [((sn(30*k + 15)*(w + .042), y, cs(30*k + 15)*(d + .042)), (.023,)*3, "accent") for k in range(12)], 5)
    b.add(torus((0, .87, -.02), .25, .06), "accent", k=.012)
    for k in range(8): a = 45*k + 22; b.add(cyl((sn(a)*.25, .88, -.02 + cs(a)*.25), (sn(a)*.25, .945, -.02 + cs(a)*.25), .032, .008), "metal", k=.005)   # neck bolts
    b.add(cyl((0, .54, -.3), (0, .54, -.43), .19, .02), "accent", k=.012); b.add(torus((0, .54, -.43), .165, .03, (90, 0, 0)), "metal", k=.006); b.carve(cyl((0, .54, -.6), (0, .54, -.4), .135, .01), k=.008, slot="pupil")  # porthole
    for s in (1., -1.):
        for k in range(3): b.add(blob(((.53 + .06*k)*s, .92 - .1*k, .0), (.235 - .015*k, .085, .29 - .02*k), (0, 0, (-14 - 14*k)*s)), "accent" if k == 1 else "main", k=.008)
        b.add(torus((.62*s, .78, 0), .235, .026, (0, 0, -30*s)), "metal", k=.006)
        for k in range(3): b.add(ribbon([((.1 + .13*k)*s, .1, -.28 + .05*k), ((.11 + .14*k)*s, -.04, -.31 + .06*k), ((.11 + .14*k)*s, -.17 - .03*(k % 2), -.31 + .06*k)], (.07, .075, .05), (.3*k*s, 0, -1), .02), "accent" if k % 2 else "main", k=.005)    # tassets
        chain(b, [(.22*s, .3, .34), (.27*s, .5, .42), (.27*s, 1.08, .42)], [.075, .08, .075], "metal", .02)            # sluice pipes
        for y in (.55, .8, 1.05): b.add(torus((.27*s, y, .42), .085, .022), "accent", k=.005)
        b.carve(cyl((.27*s, 1.0, .42), (.27*s, 1.3, .42), .052, .01), k=.006, slot="glow")
        chain(b, [(.2*s, .86, -.26), (.36*s, .7, -.4), (.25*s, .4, -.42), (.3*s, .2, -.36)], [.032, .034, .034, .03], "dark", .01)    # air hoses
    b.add(torus((0, .62, .4), .13, .024, (90, 0, 0)), "metal", k=.005)                                                                        # valve wheel
    for k in range(3): a = 60*k; b.add(limb((sn(a)*.13, .62 + cs(a)*.13, .4), (-sn(a)*.13, .62 - cs(a)*.13, .4), .016), "metal", k=.004)
    for (x, y, z, r) in ((-.46, .42, -.22, .05), (-.4, .3, -.28, .042), (-.5, .3, -.1, .045), (.48, .6, .2, .05), (.4, .75, .3, .045), (-.62, 1.0, .06, .05), (-.5, 1.02, -.04, .04), (.36, .18, -.26, .045)):
        n = V((x/.54**2, (y - .5)/.45**2*.4, z/.38**2)); n /= np.linalg.norm(n); p = V((x, y, z)); b.add(cyl(tup(p - n*.04), tup(p + n*.07), r, .02), "belly", k=.015); b.carve(ball(tup(p + n*.085), r*.55), k=.006, slot="pupil")
    c.sculpt("Hips", "body", b, .009, 5400)
    gr = Sculpt("metal")                                                                  # crisp thin work: grilles, wheel, water
    for k in range(3): gr.add(limb((.07*(k - 1), .42, -.44), (.07*(k - 1), .66, -.44), .016), k=.003)
    c.sculpt("Hips", "grille", gr, .005, 300, max_cell=.008)
    c.balls("Hips", "core", [((0, .54, -.36), (.13, .13, .05), "glow")], 12)
    w = Sculpt("belly"); w.slot = "dark"                                                  # weed
    for (x, y, z, L, n) in ((-.5, .98, -.2, .5, (-.4, 0, -1)), (-.62, .96, -.14, .36, (-.6, 0, -.8)), (.62, .95, -.18, .42, (.5, 0, -.9)), (.1, .2, -.33, .36, (0, 0, -1)), (-.2, .16, -.32, .3, (0, 0, -1)), (.4, .9, .33, .5, (.2, 0, 1)), (-.3, .9, .36, .4, (-.2, 0, 1))):
        n = V(n, float)/np.linalg.norm(n); w.add(ribbon([V((x, y, z)), V((x, y - L*.4, z)) + n*.06, V((x + .03, y - L*.8, z)) + n*.05, V((x, y - L, z)) + n*.07], (.03, .05, .035, .006), n, .011), k=.004)
    c.sculpt("Hips", "weed", w, .006, 1000, max_cell=.0115)
    h = Sculpt("main")
    h.add(blob((0, .22, .0), (.235, .235, .235))); h.add(cyl((0, -.04, 0), (0, .06, 0), .22, .02), "accent", k=.015)                    # diver's helmet
    h.add(cyl((0, .22, -.15), (0, .22, -.255), .155, .02), "accent", k=.01); h.add(torus((0, .22, -.25), .14, .028, (90, 0, 0)), "metal", k=.006); h.carve(cyl((0, .22, -.5), (0, .22, -.2), .115, .01), k=.006, slot="pupil")
    hg = Sculpt("metal")
    for k in range(3): hg.add(limb((-.12, .155 + .065*k, -.262), (.12, .155 + .065*k, -.262), .013), k=.003)
    hg.add(limb((0, .1, -.265), (0, .34, -.265), .014), k=.003); c.sculpt("Head", "grille", hg, .005, 450, max_cell=.007)
    for s in (1., -1.): h.add(cyl((.16*s, .24, -.03), (.265*s, .24, -.03), .085, .012), "accent", k=.008); h.add(torus((.262*s, .24, -.03), .068, .018, (0, 0, 90)), "metal", k=.004); h.carve(cyl((.24*s, .24, -.03), (.4*s, .24, -.03), .05, .005), k=.004, slot="glow")
    for k in range(4): h.add(tip((0, .41 - .015*k*k, -.12 + .09*k), (0, .6 - .035*k, -.06 + .13*k), .055), "accent", k=.015)               # fin crest
    for k in range(8): a = 45*k + 10; h.add(ball((sn(a)*.222, .025, cs(a)*.222), .02), "metal", k=.003)
    h.carve(limb((-.16, .38, -.12), (-.04, .42, -.12), .01), k=.008, slot="dark"); h.add(cyl((.12, .36, .1), (.17, .45, .13), .045, .02), "belly", k=.012)
    c.sculpt("Head", "helm", h, .006, 2500, spikes=("accent",))
    c.balls("Head", "eyes", [((.052*s, .255, -.19), (.036, .024, .022), "eye") for s in (1., -1.)], 8)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("dark")
        a.add(limb((0, .02, 0), (0, -.45, 0), .145, .13))
        for y in (-.2, -.28, -.36): a.add(torus((0, y, 0), .13, .026), k=.015)
        a.add(cyl((0, -.42, -.01), (0, -.6, -.02), .17, .03), "main", k=.01); a.add(torus((0, -.43, -.01), .165, .022), "metal", k=.005); a.add(blob((0, -.45, .12), (.1, .1, .07)), "accent", k=.01)
        a.add(rbox((0, -.68, -.04), (.13, .1, .13), .05), "main", k=.015)
        for k in range(4): x = (k - 1.5)*.066; chain(a, [(x, -.65, -.16), (x, -.74, -.17), (x, -.77, -.08)], [.037, .035, .03], "metal", .008)
        if s > 0:                                                                         # the anchor mace
            a.add(cyl((0, -.475, -.74), (0, -.925, .04), .04, .012), "metal", k=.01)
            for t in (.2, .45, .7): a.add(torus((0, -.475 - .45*t, -.74 + .78*t), .042, .014, (60, 0, 0)), "dark", k=.004)
            a.add(blob((0, -.46, -.77), (.14, .13, .14)), "metal", k=.02)
            for e in (1., -1.):
                chain(a, [(.0, -.4, -.86), (.2*e, -.42, -.83), (.32*e, -.5, -.68)], [.075, .066, .045], "metal", .02); a.add(tip((.31*e, -.49, -.7), (.35*e, -.6, -.48), .065), "metal", k=.015); a.add(tip((.3*e, -.45, -.72), (.36*e, -.35, -.74), .05), "metal", k=.015)
            a.add(tip((0, -.42, -.86), (0, -.34, -.93), .06), "metal", k=.015); a.paint(torus((0, -.46, -.77), .14, .022, (30, 0, 0)), "glow")
            for k in range(5): a.add(torus((.07 + .012*k, -.6 - .05*k, -.55 + .06*k), .028, .009, (90*(k % 2), 30, 0)), "metal", k=.002)
            for (x, y, z) in ((-.1, -.4, -.72), (.1, -.5, -.68)): a.add(ball((x, y, z), .035), "belly", k=.012)
        else:                                                                             # the sluice-gate shield
            sh = Sculpt("main")
            for k in range(5): x = -.26 + .18*k; sh.add(rbox((x, -.55 + .012*(-1)**k, -.42 - .01*(k % 2)), (.078, .55 - .02*((k*2) % 3), .04), .018), "dark", k=.003)      # planks
            for y in (-.12, -.55, -.98): sh.add(rbox((.1, y, -.455), (.475, .05, .035), .012), "metal", k=.004)
            for x in (-.35, .55): sh.add(rbox((x, -.55, -.44), (.045, .57, .06), .015), "main", k=.004)
            for y in (-.12, -.55, -.98):
                for k in range(6): sh.add(ball((-.3 + .16*k, y, -.492), .02), "accent", k=.003)
            wh = Sculpt("accent"); wt = Sculpt("glow")
            wh.add(torus((.1, -.55, -.525), .15, .026, (90, 0, 0)), "accent", k=.006); wh.add(cyl((.1, -.55, -.46), (.1, -.55, -.55), .045, .01), "accent", k=.006)
            for k in range(3): q = 60*k + 15; wh.add(limb((.1 + sn(q)*.15, -.55 + cs(q)*.15, -.525), (.1 - sn(q)*.15, -.55 - cs(q)*.15, -.525), .016), "accent", k=.004)
            for (x, y0, L) in ((-.17, -.6, .4), (.01, -.2, .28), (.19, -.2, .26), (.19, -.66, .34), (.37, -.6, .36), (.01, -.72, .28)): wt.add(ribbon([(x - .004, y0, -.468), (x + .014, y0 - L*.5, -.474), (x, y0 - L, -.468)], (.016, .024, .01), (0, 0, 1), .014), "glow", k=.002)   # running water
            c.sculpt("Arm1", "shield_wheel", wh, .006, 700, max_cell=.01); c.sculpt("Arm1", "shield_water", wt, .005, 500, max_cell=.008)
            for (x, y, r) in ((-.3, -.8, .05), (-.22, -.88, .04), (.46, -.3, .045), (.5, -.2, .035), (-.33, -.68, .035)): sh.add(cyl((x, y, -.44), (x, y, -.54), r, .02), "belly", k=.012); sh.carve(ball((x, y, -.555), r*.55), k=.005, slot="pupil")
            sh.carve(rbox((.5, -1.1, -.44), (.13, .1, .2), 0., (0, 0, 35)), k=.005)          # a bite out of the corner
            c.sculpt("Arm1", "shield", sh, .007, 2000)
        c.sculpt(f"Arm{i}", "arm", a, .007, 2100 if s > 0 else 1200)
    c.paint_hide(TONES["sluiceguard"])


def spire_leviathan(c):
    """Head only (the body is the game's SerpentBody tube): an abyssal eel-dragon, keeled scutes and old scars over a
    long skull, fangs in layers, torn gill fans, and the aether crown (a piece of its own: it breaks)."""
    c.detail = 1.6
    h = Sculpt("main")
    h.add(blob((0, .13, .25), (.6, .42, .75))); h.add(blob((0, .02, -.95), (.46, .23, .95)), k=.3); h.add(blob((0, -.0, -1.78), (.27, .17, .22)), k=.12)
    h.add(limb((0, .05, .5), (0, .0, 1.1), .55, .72), k=.25); h.add(blob((0, .3, -.15), (.17, .17, .95)), k=.15)
    h.paint(blob((0, -.36, .25), (.62, .2, .95)), "belly")
    for k in range(9):                                                                    # keeled scutes down the snout, over the skull
        z = -1.62 + .25*k; y = .13 + .048*k - .004*k*k*(k > 6); r = .1 + .013*k
        h.add(blob((0, y + .055, z), (r*1.3, .075, .18), (-12, 0, 0)), "main", k=.012); h.add(tip((0, y + .07, z - .06), (0, y + .2 + .008*k, z + .2), .065), "dark", k=.03)
    for s in (1., -1.):
        for row in range(3):                                                              # scale plates on the cheeks and flanks
            for k in range(6 - row):
                z = -.05 + .2*k + .1*(row % 2); y = .36 - .19*row; x = .46 + .07*row + .05*min(k, 3)*.5
                h.add(blob((x*s, y, z), (.06, .115, .15), (-10, 14*s, (-38 + 24*row)*s)), "main", k=.012)
        for k in range(5): h.add(blob(((.26 + .032*k)*s, .12 + .022*k, -1.45 + .2*k), (.12, .045, .135), (-8, 0, -38*s)), "main", k=.01)    # snout plates
        h.add(blob((.36*s, .43, -.42), (.22, .085, .36), (10, -15*s, -32*s)), "main", k=.1); h.add(tip((.5*s, .46, -.22), (.8*s, .74, .24), .1), "accent", k=.05); h.add(tip((.42*s, .5, -.5), (.56*s, .7, -.26), .07), "accent", k=.04)   # horned brow
        h.add(blob((.5*s, -.05, .1), (.2, .3, .45)), k=.12); h.add(blob((.36*s, -.13, -.95), (.085, .07, .85), (0, 7*s, 0)), "dark", k=.03)          # lip roll
        chain(h, [(.5*s, .05, .3), (.95*s, .16, .75), (1.28*s, .38, 1.45)], [.14, .095, .012], "accent", .06)
        chain(h, [(.5*s, -.17, .45), (.85*s, -.26, .85), (1.04*s, -.24, 1.35)], [.1, .07, .01], "accent", .05); h.add(tip((.32*s, .42, .72), (.58*s, .78, 1.4), .1), "accent", k=.05)
        h.carve(blob((.13*s, .12, -1.83), (.045, .035, .09), (0, -30*s, 0)), k=.02, slot="pupil"); h.carve(ball((.45*s, .31, -.43), .14), k=.03, slot="pupil")
        for i in range(7):                                                                # fangs, two rows
            x = (.19 + .045*i)*s; z = -1.72 + .2*i; L = (.5, .34, .44, .28, .34, .24, .2)[i]
            h.add(tip((x, -.14, z), (x*1.08, -.18 - L, z + .06), .058), "claw", k=.01)
            if i < 6: h.add(tip((x*.8, -.15, z + .1), (x*.74, -.17 - L*.5, z + .15), .04), "claw", k=.008)
        for k in range(4): h.carve(limb((.2*s, -.5 - .0*k, .1 + .24*k), (.62*s, -.22, .22 + .24*k), .018), k=.03)       # throat pleats
    for (p, q) in (((.05, .34, -1.2), (.4, .12, -.82)), ((-.02, .34, -1.05), (.36, .18, -.68)), ((-.52, .42, .0), (-.6, .1, .42)), ((-.44, .5, .1), (-.56, .22, .55))): h.carve(limb(p, q, .02, .028), k=.025, slot="belly")     # old scars
    c.sculpt("Hips", "skull", h, .014, 8200, spikes=("dark",))
    eyes(c, "Hips", [(.455, .295, -.42, .105)], (.2, .85))
    c.balls("Hips", "photophores", [(((.47 - .012*i)*s, -.04 + .012*i, -.2 - .24*i), (.032, .032, .045), "glow") for s in (1., -1.) for i in range(6)] + [((.33*s, .55, -.2 + .14*i), (.028, .028, .028), "glow") for s in (1., -1.) for i in range(3)], 6)
    f = Sculpt("main")                                                                    # torn gill fans
    for s in (1., -1.):
        for k, (y, sz) in enumerate(((.12, 1.), (-.26, .78))):
            o = V((.6*s, y, .5 + .12*k)); E = []
            for r in range(6):
                a = math.radians(-62 + 25*r); e = o + V((.55*s*sz, math.sin(a)*.66*sz, .34 + math.cos(a)*.62*sz)); E.append(e)
                f.add(limb(tup(o), tup(e), .036, .016), "accent", k=.012); f.add(tip(tup(e), tup(e + (e - o)*.2), .02), "accent", k=.01)
            for r in range(5):
                m = (E[r] + E[r + 1])/2; n = np.cross(E[r] - o, E[r + 1] - o); n /= np.linalg.norm(n); t = (.86, .7, .9, .62, .8)[(r + k) % 5]
                f.add(ribbon([o + (m - o)*.12, o + (m - o)*.5, o + (m - o)*t], (.05*sz, .105*sz, .12*sz), n, .016), k=.008)
                if r % 2 == 0: f.carve(ball(tup(o + (m - o)*(t*.82)), .05*sz), k=.01)       # holes
    c.sculpt("Hips", "fins", f, .008, 2500, max_cell=.018)
    w = Sculpt("dark")
    for s in (1., -1.):
        chain(w, [(.24*s, -.2, -1.6), (.42*s, -.52, -1.52), (.55*s, -.8, -1.2), (.56*s, -.78, -.8)], [.044, .035, .026, .014], k=.015)
        chain(w, [(.34*s, -.2, -1.2), (.52*s, -.48, -1.08), (.64*s, -.62, -.74)], [.036, .027, .014], k=.012)
    w.slot = "dark"; c.sculpt("Hips", "barbels", w, .008, 620, max_cell=.014)
    j = Sculpt("belly")                                                                   # the jaw (hinged at its back)
    j.add(blob((0, -.12, -.95), (.43, .19, .95))); j.add(blob((0, -.12, -.1), (.5, .2, .35)), k=.2); j.add(blob((0, -.1, -1.78), (.25, .16, .2)), k=.1)
    j.paint(blob((0, -.3, -.9), (.5, .13, 1.1)), "main"); j.carve(blob((0, .08, -.95), (.33, .1, .82)), k=.04, slot="pupil")
    j.add(blob((0, -.03, -.95), (.16, .06, .6)), "accent", k=.02)                          # tongue
    for s in (1., -1.):
        for k in range(5): j.add(blob(((.4 - .03*abs(k - 2))*s, -.2, -1.5 + .27*k), (.07, .1, .17), (0, 0, 24*s)), "main", k=.012)
        for i in range(6):
            x = (.17 + .046*i)*s; z = -1.76 + .21*i; L = (.46, .3, .38, .26, .3, .2)[i]; j.add(tip((x, -.04, z), (x*1.06, -.04 + L, z - .02), .05), "claw", k=.008)
            if i < 5: j.add(tip((x*.78, -.03, z + .1), (x*.74, -.03 + L*.5, z + .12), .034), "claw", k=.006)
    for k in range(3): j.add(tip((0, -.27 + .01*k, -1.75 + .3*k), (0, -.5 + .03*k, -1.6 + .3*k), .06), "dark", k=.02)
    c.sculpt("Head", "jaw", j, .011, 2900, spikes=("dark",))
    cr = [tip((0, .48, .1), (0, 1.55, .6), .15), tip((0, .52, .42), (0, 1.12, 1.0), .11)]   # the crown: raked aether crystals
    for s in (1., -1.):
        cr += [tip((.22*s, .45, .22), (.52*s, 1.32, .75), .12), tip((.36*s, .36, .42), (.84*s, 1.02, 1.02), .1), tip((.12*s, .5, -.12), (.2*s, .98, -.04), .07),
               tip((.28*s, .48, .04), (.44*s, .86, .16), .055), tip((.12*s, .52, .3), (.2*s, 1.02, .62), .06), tip((.42*s, .34, .28), (.72*s, .68, .5), .05)]
    c.crystals("Hips", "crown", cr)
    c.paint_hide(TONES["spire_leviathan"])


def spout_pup(c):
    """The Leviathan's young, in the parent's likeness: big lamp eyes, too many teeth, a first stub of crown.
    Joints are SpoutPup's nodes: Hips the skull, Head the hinged jaw, Tail0 the neck down into the well."""
    c.detail = .95
    h = Sculpt("main"); h.add(blob((0, .02, .05), (.56, .43, .66))); h.add(blob((0, -.03, -.68), (.4, .23, .56)), k=.2); h.add(blob((0, -.02, -1.1), (.27, .16, .2)), k=.08); h.add(limb((0, -.08, .3), (0, -.45, .42), .48, .46), k=.2); h.paint(blob((0, -.36, .0), (.5, .16, .8)), "belly")
    for k in range(6): z = -1.02 + .24*k; y = .1 + .085*k - .006*k*k; h.add(blob((0, y + .04, z), (.12 + .01*k, .055, .15), (-14, 0, 0)), "main", k=.01); h.add(tip((0, y + .05, z - .04), (0, y + .17 + .012*k, z + .17), .05), "dark", k=.02)
    for s in (1., -1.):
        h.add(blob((.33*s, .27, -.44), (.2, .085, .25), (12, -14*s, -30*s)), "dark", k=.04); h.add(tip((.42*s, .31, -.3), (.64*s, .52, .06), .075), "accent", k=.03)
        h.carve(ball((.37*s, .15, -.5), .145), k=.02, slot="pupil"); h.carve(blob((.1*s, .06, -1.24), (.035, .028, .06)), k=.015, slot="pupil")
        for k in range(5): h.add(blob(((.47 - .02*abs(k - 2))*s, .14 - .02*k, -.14 + .15*k), (.055, .11, .12), (-8, 14*s, -24*s)), "main", k=.01)
        chain(h, [(.44*s, .02, .15), (.76*s, .1, .42), (.94*s, .24, .82)], [.1, .065, .01], "accent", .04); chain(h, [(.42*s, -.16, .22), (.66*s, -.22, .5), (.76*s, -.2, .78)], [.07, .045, .008], "accent", .03)
        for i in range(6): x = (.15 + .04*i)*s; z = -1.14 + .15*i; L = (.3, .2, .26, .17, .2, .14)[i]; h.add(tip((x, -.13, z), (x*1.07, -.15 - L, z + .04), .038), "claw", k=.006)
        for k in range(4): h.add(ball(((.36 - .02*k)*s, -.05, -.2 - .2*k), .026), "glow", k=.004)
    for (x, z, d, L, r) in ((0, .12, (0, 1, .5), .42, .08), (.16, .16, (.4, 1, .5), .3, .06), (-.16, .16, (-.4, 1, .5), .3, .06), (.08, .36, (.2, 1, .9), .24, .05), (-.08, .36, (-.2, 1, .9), .24, .05)): o = V((x, .38, z)); d = V(d, float)/np.linalg.norm(d); h.add(tip(tup(o), tup(o + d*L), r), "glow", k=.008)
    f = Sculpt("dark")
    for s in (1., -1.):
        for i in range(5): a = math.radians(-50 + 26*i); o = V((.5*s, -.04, .24)); e = o + V((.3*s, math.sin(a)*.42, .2 + math.cos(a)*.34)); f.add(limb(tup(o), tup(e), .026, .015), "accent", k=.008); (i < 4) and f.add(ribbon([o, (o + e)/2 + V((0, .06, 0)), e + V((-.02*s, .09, -.02))], (.03, .085, .07), (s, 0, -.6), .013), "dark", k=.008)    # gill fan
    c.sculpt("Hips", "fins", f, .007, 1300, max_cell=.013)
    c.sculpt("Hips", "skull", h, .0095, 5200, spikes=("dark",)); eyes(c, "Hips", [(.375, .15, -.505, .125)], (.2, .75))
    j = Sculpt("belly"); j.add(blob((0, -.03, -.62), (.36, .13, .62))); j.add(blob((0, -.02, -1.14), (.22, .12, .17)), k=.07); j.add(blob((0, .05, -.6), (.14, .05, .42)), "accent", k=.02)
    for s in (1., -1.):
        for k in range(4): j.add(blob(((.33 - .02*abs(k - 1.5))*s, -.08, -.98 + .22*k), (.05, .07, .13), (0, 0, 24*s)), "main", k=.01)
        for i in range(6): x = (.12 + .042*i)*s; z = -1.22 + .17*i; L = (.32, .2, .27, .17, .2, .14)[i]; j.add(tip((x, .03, z), (x*1.07, .03 + L, z - .02), .038), "claw", k=.006)
    for k in range(3): j.add(tip((0, -.13, -1.12 + .22*k), (0, -.27 + .02*k, -1.02 + .22*k), .045), "dark", k=.015)
    w = Sculpt("dark"); [chain(w, [(.12*s, -.1, -1.2), (.22*s, -.34, -1.22), (.27*s, -.5, -1.04)], [.028, .023, .013], "dark", .01) for s in (1., -1.)]; c.sculpt("Head", "barbels", w, .006, 350, max_cell=.011)
    c.sculpt("Head", "jaw", j, .008, 2400, spikes=("dark",))
    n = Sculpt("main"); P = [V((0, -.1, .3)), V((0, -.7, .34)), V((0, -1.5, .08)), V((0, -2.4, 0)), V((0, -3.4, 0))]; R = [.47, .46, .47, .52, .56]; chain(n, [tup(p) for p in P], R, k=.15); n.paint(limb((0, -.5, -.12), (0, -3.4, -.5), .34, .4), "belly")
    for k in range(13):                                                                   # back scutes, throat rings
        y = -.3 - .22*k; q = min(3, max(0, (-y - .1)/.83)); i = int(min(q, 2)); p = P[i]*(1 - q + i) + P[i + 1]*(q - i); z = p[2]
        n.add(tip((0, y, z + .42), (0, y - .02, z + .74 - .012*k), .1), "dark", k=.03)
        for s in (1., -1.): n.add(blob((.3*s, y, z + .33), (.15, .1, .1), (0, 42*s, 0)), "main", k=.012); (k % 2) and n.add(ball((.46*s, y, z - .02), .032), "glow", k=.004)
        n.carve(rbox((0, y - .1, z - .5), (.3, .012, .2), 0.), k=.025)
    c.sculpt("Tail0", "neck", n, .014, 3600, spikes=("dark",)); c.paint_hide(TONES["spire_leviathan"])
