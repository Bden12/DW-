"""Region 3's monsters, redrawn: machines the jungle took back (Sentry, Bulwark, Overseer, Guard Drone, Repair Drone,
Custodian) and the lab's failed grafts (Voltoad, Splicerling, Cablestalker, Patient Nine, Specimen Zero).

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space).
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
Slots on the machines: main verdigris plate, belly moss and vine, dark rubber and soot, accent copper, metal bare steel.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, limb, rbox, ribbon, tip, torus
from monsters import BONE, FUR, chain, side
from monsters_gloam import SKIN, drip, jit, roots, stalker_bends, toad_arm, toad_hand, toad_leg, warts
from monsters_wild import V, cs, eyes, sn, tup

PLATE = ((.42, .34, .28), (10, 5, 10))
STEEL = ((.42, .38, .34), (14, 8, 14))
MACHINE = {"main": PLATE, "belly": ((.4, .46, .28), (16, 16, 16)), "dark": ((.5, .48, .46), (12, 12, 12)),
           "accent": ((.4, .46, .4), (12, 6, 12)), "metal": STEEL, "claw": BONE}
GRAFT = {"main": ((.44, .36, .42), SKIN), "belly": ((.6, .48, .46), SKIN), "dark": ((.46, .42, .44), SKIN),
         "accent": ((.4, .44, .4), (12, 8, 12)), "metal": STEEL, "claw": BONE}
TONES = {i: MACHINE for i in ("sentry", "bulwark", "overseer", "guard_drone", "repair_drone", "custodian")}
TONES |= {i: GRAFT for i in ("voltoad", "splicerling", "cablestalker", "specimen_zero")}
RUST = ((.55, .46, .4), (9, 6, 9))      # the Custodian's rusted paint: dark blotches in the orange
TONES["patient_nine"] = {**GRAFT, "main": ((.4, .38, .4), FUR), "belly": ((.62, .54, .52), SKIN)}


def bolts(s, o, u, v, R, n, r=.02, slot="metal", a0=0):
    """A ring of bolt heads in the plane of u and v round o."""
    o, u, v = V(o, float), V(u, float), V(v, float)
    for k in range(n): a = 360*k/n + a0; s.add(ball(tup(o + u*R*cs(a) + v*R*sn(a)), r), slot, k=.004)


def vine(s, pts, r=.018, leaves=1, n=(0, 0, -1)):
    """A creeper over a hull, with small leaves either side."""
    chain(s, pts, [r*(1 - .5*k/(len(pts) - 1)) for k in range(len(pts))], "belly", .006); n = V(n, float)
    if not leaves: return
    for i in range(len(pts) - 1):
        a, b = V(pts[i], float), V(pts[i + 1], float); u = (b - a)/max(1e-6, np.linalg.norm(b - a)); w = np.cross(u, n); w /= max(1e-6, np.linalg.norm(w))
        for e in (1, -1): q = a*.5 + b*.5 + u*.03*e; s.add(ribbon([q, q + w*e*r*2.4 + n*r*.8, q + w*e*r*4.6 + n*r*.3], (r*.5, r*1.5, .003), n + u*.2, .009), "belly", k=.003)


def moss(s, at, rr, up=.05):
    """Clumps of moss sitting in a hollow of the hull: lumpy, never a flat cap."""
    x, y, z = at
    for k in range(6): q = 137.5*k; d = rr*.7*math.sqrt(k/6); r = rr*(.5 - .045*k); s.add(blob((x + sn(q)*d, y - .01, z + cs(q)*d*.85), (r, min(up*(1.25 - .1*k), r), r)), "belly", k=.025)


def cable(s, pts, r=.025, slot="dark", k=.01):
    chain(s, pts, [r]*len(pts), slot, k)


def gash(s, p, q, r=.02, slot="dark"):
    """Torn plate: a long tear with a hot or dark inside."""
    s.carve(limb(p, q, r, r*.5), k=.006, slot=slot)


def sentry(c):
    """A turret the jungle has half pulled down: cracked dome, one cyclopean lens still tracking, roots through the base."""
    c.detail = 1.35
    b = Sculpt("main")
    b.add(cyl((0, -.36, 0), (0, -.26, 0), .54, .03), "dark"); b.add(cyl((0, -.27, 0), (0, -.17, 0), .46, .03), "main", k=.01); b.add(cyl((0, -.18, 0), (0, -.02, 0), .34, .05), "main", k=.02); bolts(b, (0, -.165, 0), (1, 0, 0), (0, 0, 1), .41, 10, .026)
    for k in range(3):                                                                    # buttress feet
        a = 120*k + 180; d = V((sn(a), 0, cs(a))); b.add(limb(tup(d*.2 + V((0, .1, 0))), tup(d*.52 + V((0, -.28, 0))), .085, .07), "main", k=.02); b.add(cyl(tup(d*.5 + V((0, -.36, 0))), tup(d*.5 + V((0, -.24, 0))), .1, .02), "metal", k=.01)
    b.add(cyl((0, 0, 0), (0, .6, 0), .16, .02), "dark", k=.02)
    for k in range(5): b.add(torus((0, .06 + .1*k, 0), .165, .032), "metal" if k % 2 else "dark", k=.006)                                              # ribbed neck
    for k in range(3): a = 120*k + 60; b.add(cyl((sn(a)*.22, -.04, cs(a)*.22), (sn(a)*.2, .46, cs(a)*.2), .035, .01), "accent", k=.008); b.add(cyl((sn(a)*.215, .1, cs(a)*.215), (sn(a)*.21, .3, cs(a)*.21), .05, .01), "metal", k=.006)
    b.add(rbox((0, .26, .25), (.2, .24, .13), .04), "main", k=.015)
    for k in range(4): b.carve(rbox((0, .12 + .09*k, .39), (.14, .018, .04), 0.), k=.004, slot="glow" if k == 1 else "dark")
    cable(b, [(.12, .42, .34), (.3, .3, .34), (.3, -.1, .3), (.4, -.28, .2)], .03); cable(b, [(-.1, .44, .34), (-.26, .2, .38), (-.2, -.16, .36)], .026)
    for k in range(7):                                                                    # roots and creepers climbing it
        a = 52*k + 20; d = V((sn(a), 0, cs(a))); t = V((cs(a), 0, -sn(a)))*(.12 if k % 2 else -.12); chain(b, [tup(d*.66 + V((0, -.34, 0))), tup(d*.5 + t + V((0, -.2, 0))), tup(d*.36 + t*.4 + V((0, -.04, 0))), tup(d*.2 + V((0, .16 + .05*(k % 3), 0)))], [.03, .04, .032, .014], "belly", .012)
    for (x, z) in ((.34, .2), (-.36, -.12), (.1, -.4)): moss(b, (x, -.17, z), .13)
    b.carve(rbox((0, -.45, 0), (1., .08, 1.), 0.), k=.006); c.sculpt("Hips", "body", b, .0075, 5200)
    h = Sculpt("main")
    h.add(blob((0, .12, .02), (.33, .27, .34))); h.add(cyl((0, -.08, 0), (0, .0, 0), .25, .02), "dark", k=.01); h.add(torus((0, .04, .02), .325, .028), "metal", k=.008)
    for a in (-52, 0, 52): h.add(limb((sn(a)*.32, .06, .02 + cs(a)*.33), (sn(a)*.06, .4, .04), .026, .02), "accent", k=.01)                              # dome ribs
    h.add(cyl((0, .1, -.24), (0, .1, -.43), .19, .03), "metal", k=.012); h.add(torus((0, .1, -.43), .165, .03, (90, 0, 0)), "accent", k=.006); h.carve(cyl((0, .1, -.7), (0, .1, -.37), .135, .01), k=.006, slot="pupil")
    bolts(h, (0, .1, -.455), (1, 0, 0), (0, 1, 0), .168, 8, .015)
    h.add(ribbon([(-.22, .3, -.3), (0, .34, -.42), (.22, .3, -.3)], (.07, .09, .07), (0, .9, -.4), .03), "main", k=.01)                                # brow hood
    for s in (1., -1.): h.add(cyl((.27*s, .1, .0), (.37*s, .1, .0), .13, .02), "accent", k=.01); h.add(cyl((.36*s, .1, .0), (.4*s, .1, .0), .06, .01), "metal", k=.006)
    gash(h, (-.05, .39, -.08), (-.3, .2, .06), .03); gash(h, (-.2, .33, -.0), (-.2, .24, .18), .018); gash(h, (.3, .2, .16), (.16, .36, .12), .014)      # the cracked dome
    cable(h, [(.1, .28, .3), (.2, .16, .42), (.1, -.02, .34)], .022); h.add(cyl((.2, .3, .12), (.23, .66, .16), .016, .004), "metal", k=.006); h.add(cyl((.1, .34, .16), (.1, .52, .24), .012, .003), "metal", k=.006); h.add(ball((.232, .67, .16), .03), "glow", k=.003)
    moss(h, (.1, .385, .06), .13, .04); vine(h, [(.06, .4, .1), (.2, .33, -.12), (.31, .18, -.16), (.3, -.02, -.2)], .016, 1, (.6, .5, -.6)); vine(h, [(-.08, .4, .12), (-.2, .32, .2), (-.32, .1, .16), (-.34, -.08, .1)], .016, 1, (-.8, .4, .4))
    c.sculpt("Head", "head", h, .006, 4100); c.balls("Head", "eyes_lens", [((0, .1, -.385), (.105, .105, .05), "eye"), ((0, .1, -.43), (.045, .045, .02), "pupil")], 14)
    a = Sculpt("metal")                                                                   # rail cannon
    a.add(rbox((.05, .0, -.06), (.11, .13, .24), .04), "main"); a.add(cyl((-.08, 0, 0), (.02, 0, 0), .1, .02), "accent", k=.01)
    for e in (1., -1.): a.add(rbox((.05, .062*e, -.68), (.045, .022, .42), .01), "metal", k=.004)                                                     # two rails with light between
    a.add(limb((.05, 0, -.28), (.05, 0, -1.08), .016), "glow", k=.002)
    for k in range(4): a.add(torus((.05, 0, -.36 - .2*k), .085, .022, (90, 0, 0)), "accent", k=.005); a.add(ball((.14, 0, -.36 - .2*k), .024), "metal", k=.006)
    a.add(cyl((.05, 0, -1.04), (.05, 0, -1.16), .09, .02), "dark", k=.006); a.carve(cyl((.05, 0, -1.3), (.05, 0, -1.1), .05, .005), k=.004, slot="glow")
    cable(a, [(.12, .1, .1), (.18, .16, -.1), (.14, .1, -.34)], .02); vine(a, [(.0, .13, .06), (.1, .12, -.24), (.02, .1, -.5), (.1, -.04, -.66)], .014, 1, (0, 1, 0)); drip(a, (.05, -.07, -.46), .22, .03, "belly"); drip(a, (.07, -.07, -.74), .14, .022, "belly")
    c.sculpt("Arm0", "cannon", a, .005, 2200, max_cell=.0095)
    m = Sculpt("metal"); m.add(cyl((.05, 0, 0), (-.02, 0, 0), .09, .02), "accent")           # broken sensor dish on a bent mast
    chain(m, [(0, -.02, 0), (-.03, .3, .02), (.02, .56, -.02)], [.036, .03, .028], "metal", .008); m.add(torus((-.03, .3, .02), .04, .014), "accent", k=.004)
    m.add(blob((.02, .62, -.05), (.18, .06, .18), (28, 0, 8)), "main", k=.01); m.carve(blob((.02, .67, -.08), (.16, .06, .16), (28, 0, 8)), k=.006, slot="dark"); m.carve(ball((-.15, .62, .04), .085), k=.006, slot="dark")
    for k in range(3): q = 120*k; m.add(limb((.02 + sn(q)*.12, .65, -.07 + cs(q)*.12), (.02, .78, -.13), .008), "metal", k=.003)
    m.add(ball((.02, .78, -.13), .03), "glow", k=.003); cable(m, [(0, .5, .02), (-.09, .34, .07), (-.05, .06, .06)], .014); vine(m, [(.04, .0, -.04), (-.06, .2, -.05), (.03, .42, -.04)], .012)
    c.sculpt("Arm1", "mast", m, .0045, 1300, max_cell=.0085); c.paint_hide(TONES["sentry"])


def _mech_leg(s, plate="main"):
    g = Sculpt("dark"); g.add(cyl((-.1*s, 0, 0), (.16*s, 0, 0), .15, .02), "metal"); g.add(cyl((.15*s, 0, 0), (.19*s, 0, 0), .085, .01), "accent", k=.006)
    g.add(limb((0, -.02, 0), (.0, -.42, -.06), .13, .11), k=.02); g.add(rbox((.02*s, -.16, -.1), (.15, .16, .07), .05, (-8, 0, 0)), plate, k=.01)
    g.add(cyl((-.12, -.44, -.05), (.12, -.44, -.05), .1, .02), "metal", k=.01); g.add(blob((0, -.43, -.15), (.11, .11, .06)), "accent", k=.01)
    g.add(limb((0, -.46, -.04), (0, -.74, .0), .1, .09), k=.02); g.add(rbox((0, -.6, -.09), (.15, .16, .075), .045, (6, 0, 0)), plate, k=.01); g.add(rbox((0, -.6, .1), (.12, .14, .05), .03), plate, k=.01)
    for e in (1., -1.): g.add(cyl((.1*e, -.2, .12), (.1*e, -.68, .12), .026, .005), "metal", k=.006); g.add(cyl((.1*e, -.2, .12), (.1*e, -.42, .12), .042, .01), "dark", k=.006)       # rear pistons
    g.add(rbox((0, -.83, -.06), (.21, .075, .24), .05), plate, k=.02)
    for k in range(3): x = (k - 1)*.14; g.add(rbox((x, -.865, -.36), (.058, .055, .13), .03, (0, -8*(k - 1), 0)), "metal", k=.012)                     # toes
    g.add(rbox((0, -.865, .2), (.11, .055, .09), .03), "metal", k=.012); bolts(g, (0, -.6, -.168), (1, 0, 0), (0, 1, 0), .11, 4, .016, "metal", 45)
    g.carve(rbox((0, -1.03, 0), (.6, .09, .8), 0.), k=.005); return g


def bulwark(c):
    """A loader mech that never clocked off: pitted armour, a vault door for a shield, moss on its shoulders, birds' nests in its vents."""
    c.detail = 0.88
    for i in range(2):
        s = side(c, f"Leg{i}"); g = _mech_leg(s); moss(g, (.05*s, -.765, -.12), .1, .03); drip(g, (-.06, -.48, -.2), .2, .03, "belly"); c.sculpt(f"Leg{i}", "leg", g, .008, 2300); c.bend(f"Leg{i}", g, .008, {f"Leg{i}": ((0, 0, 0), (0, -.42, -.06)), f"Shin{i}": ((0, -.46, -.04), (0, -.74, 0)), f"Foot{i}": ((0, -.87, .14), (0, -.88, -.4))})
    b = Sculpt("main")
    b.add(rbox((0, .3, 0), (.5, .33, .33), .13)); b.add(rbox((0, -.16, 0), (.36, .17, .27), .07), "dark", k=.03); b.add(cyl((-.46, -.16, 0), (.46, -.16, 0), .12, .02), "metal", k=.01)
    for s in (1., -1.):                                                                    # layered breastplates
        b.add(rbox((.235*s, .4, -.36), (.225, .2, .07), .05, (8, -16*s, 4*s)), "main", k=.01); b.add(rbox((.17*s, .1, -.34), (.17, .11, .06), .04, (-14, -12*s, 0)), "accent", k=.01)
        for (x, y) in ((.38, .53), (.1, .53), (.38, .27)): b.add(ball((x*s, y, -.43 + .16*(x > .3)), .025), "metal", k=.004)
        for k in range(3): b.add(rbox(((.58 + .05*k)*s, .72 - .11*k, 0), (.2 - .01*k, .045, .29 - .03*k), .04, (0, 0, (-12 - 14*k)*s)), "main" if k % 2 == 0 else "accent", k=.008)      # pauldrons
        b.add(cyl((.44*s, .5, 0), (.62*s, .5, 0), .16, .02), "dark", k=.01); b.add(torus((.6*s, .5, 0), .13, .03, (0, 0, 90)), "metal", k=.006)
        b.add(cyl((.24*s, .52, .4), (.28*s, .98, .5), .085, .015), "dark", k=.01); b.add(torus((.277*s, .95, .495), .085, .025, (12, 0, 0)), "accent", k=.006); b.carve(cyl((.272*s, .88, .48), (.3*s, 1.2, .55), .058, .005), k=.005, slot="pupil")          # exhaust stacks
        cable(b, [(.3*s, .02, -.3), (.46*s, -.04, -.24), (.4*s, -.2, -.16)], .034); cable(b, [(.2*s, .14, .42), (.42*s, .06, .34), (.36*s, -.16, .2)], .036)
    b.carve(rbox((0, .3, -.45), (.034, .2, .12), .01), k=.008, slot="glow")                  # light through the seam
    b.add(rbox((0, .34, .4), (.3, .27, .13), .05), "dark", k=.015)
    for k in range(5): b.carve(rbox((0, .16 + .09*k, .54), (.2, .02, .05), 0.), k=.004, slot="glow" if k == 2 else "pupil")
    for k in range(3): b.add(torus((0, -.0 + .05*k, 0), .33 - .01*k, .03), "dark", k=.01)
    gash(b, (.42, .5, -.3), (.2, .22, -.43), .022); gash(b, (.46, .4, -.27), (.3, .2, -.42), .016); gash(b, (-.46, .12, -.28), (-.3, .3, -.4), .016)
    moss(b, (.6, .79, .02), .2, .05); moss(b, (-.56, .79, .1), .17, .05); moss(b, (0, .635, .14), .26, .05)
    for (x, z, L) in ((.72, -.2, .34), (.5, -.26, .26), (-.64, -.2, .3), (-.46, .28, .4), (.2, .5, .36)): drip(b, (x, .74, z), L, .045, "belly", (0, 0, -.03 if z < 0 else .04))
    vine(b, [(-.5, .7, -.22), (-.38, .52, -.42), (-.2, .3, -.46), (-.3, .06, -.42), (-.18, -.12, -.3)], .02); c.sculpt("Hips", "body", b, .009, 8200)
    h = Sculpt("main")
    h.add(rbox((0, .12, .0), (.2, .13, .19), .08)); h.add(cyl((0, -.1, .04), (0, .02, .04), .16, .02), "dark", k=.01); h.add(rbox((0, .235, -.04), (.23, .035, .2), .03, (-8, 0, 0)), "accent", k=.01); h.add(limb((0, .27, -.2), (0, .28, .16), .03, .022), "accent", k=.012)
    h.carve(rbox((0, .125, -.21), (.165, .038, .06), .01), k=.005, slot="pupil"); h.add(rbox((0, .02, -.17), (.13, .06, .06), .03, (14, 0, 0)), "metal", k=.01)
    for k in range(4): h.carve(rbox((-.075 + .05*k, .015, -.235), (.012, .04, .03), 0.), k=.003, slot="pupil")
    for s in (1., -1.): h.add(cyl((.18*s, .12, .02), (.25*s, .12, .02), .075, .015), "metal", k=.008)
    h.add(cyl((-.2, .16, .08), (-.24, .46, .14), .014, .004), "metal", k=.005); gash(h, (.16, .24, -.1), (.04, .16, -.2), .012); drip(h, (.14, .2, .12), .22, .03, "belly")
    c.sculpt("Head", "head", h, .006, 1900); c.balls("Head", "eyes", [((.07, .125, -.18), (.042, .026, .02), "eye"), ((-.075, .125, -.18), (.026, .02, .02), "eye")], 10)
    a = Sculpt("dark")                                                                    # the vault door
    a.add(limb((0, 0, 0), (-.06, -.1, -.26), .12, .1)); a.add(rbox((-.18, .1, -.4), (.16, .1, .09), .04), "metal", k=.02); c.sculpt("Arm0", "arm", a, .009, 700)
    w = Sculpt("main")
    w.add(rbox((-.38, .2, -.54), (.49, .66, .06), .09)); w.add(rbox((-.38, .2, -.585), (.4, .56, .05), .07), "main", k=.006)
    for (x, y, hx, hy) in ((-.38, .83, .46, .05), (-.38, -.43, .46, .05), (-.86, .2, .05, .62), (.1, .2, .05, .62)): w.add(rbox((x, y, -.57), (hx, hy, .075), .03), "metal", k=.006)
    for k in range(7):
        for x in (-.86, .1): w.add(ball((x, -.36 + .187*k, -.655), .026), "accent", k=.004)
    w.add(torus((-.38, .24, -.66), .2, .032, (90, 0, 0)), "accent", k=.006); w.add(cyl((-.38, .24, -.6), (-.38, .24, -.71), .075, .02), "metal", k=.008)
    for k in range(5): q = 72*k; w.add(limb((-.38, .24, -.68), (-.38 + sn(q)*.2, .24 + cs(q)*.2, -.66), .018), "accent", k=.005); w.add(limb((-.38 + sn(q + 36)*.26, .24 + cs(q + 36)*.26, -.635), (-.38 + sn(q + 36)*.42, .24 + cs(q + 36)*.46, -.635), .028), "metal", k=.006)        # locking bars
    for (p, q) in (((-.78, .72, -.64), (-.5, .46, -.65)), ((-.7, .76, -.64), (-.44, .56, -.65)), ((-.1, -.1, -.64), (.03, -.34, -.64)), ((-.2, -.06, -.64), (-.06, -.34, -.64))): gash(w, p, q, .016)
    w.carve(rbox((.13, .9, -.56), (.14, .11, .2), 0., (0, 0, 40)), k=.006, slot="dark"); moss(w, (-.5, .87, -.56), .11, .05); moss(w, (-.3, .87, -.56), .08, .04); drip(w, (-.66, .86, -.65), .42, .05, "belly"); drip(w, (-.56, .86, -.65), .28, .04, "belly"); drip(w, (-.24, .86, -.65), .2, .04, "belly"); vine(w, [(-.82, -.4, -.66), (-.68, -.2, -.67), (-.74, .04, -.67), (-.6, .2, -.68)], .02)
    c.sculpt("Arm0", "door", w, .008, 3700)
    f = Sculpt("dark"); f.add(limb((0, 0, 0), (0, -.36, -.06), .12, .11)); f.add(cyl((-.1, -.36, -.06), (.1, -.36, -.06), .12, .02), "metal", k=.01); f.add(rbox((0, -.64, -.1), (.22, .2, .22), .07), "main", k=.02)          # pile-driver
    f.add(torus((0, -.47, -.09), .19, .035), "accent", k=.008); f.add(cyl((0, -.62, -.28), (0, -.62, -.42), .15, .02), "metal", k=.01); f.add(cyl((0, -.62, -.4), (0, -.62, -.47), .19, .03), "dark", k=.008)
    for e in (1., -1.): f.add(cyl((.15*e, -.22, .06), (.17*e, -.6, .06), .035, .008), "metal", k=.008)
    for k in range(4): q = 90*k + 45; f.add(tip((sn(q)*.12, -.62 + cs(q)*.12, -.44), (sn(q)*.13, -.62 + cs(q)*.13, -.58), .05), "metal", k=.008)
    bolts(f, (0, -.64, -.1), (0, 0, 1), (0, 1, 0), .16, 4, .0001); drip(f, (-.1, -.46, -.28), .24, .035, "belly"); c.sculpt("Arm1", "fist", f, .008, 1700)
    c.paint_hide(TONES["bulwark"])


def custodian(c):
    """The Custodian: the Bulwark's frame rebuilt as a furnace-keeper, a great lens in its chest, heat fins and a crane mast on its back."""
    c.detail = .86
    for i in range(2): s = side(c, f"Leg{i}"); g = _mech_leg(s); g.add(tip((0, -.42, -.18), (0, -.34, -.36), .06), "metal", k=.015); drip(g, (.07, -.3, -.17), .26, .035, "belly"); c.sculpt(f"Leg{i}", "leg", g, .0075, 2500); c.bend(f"Leg{i}", g, .008, {f"Leg{i}": ((0, 0, 0), (0, -.42, -.06)), f"Shin{i}": ((0, -.46, -.04), (0, -.74, 0)), f"Foot{i}": ((0, -.87, .14), (0, -.88, -.4))})
    b = Sculpt("main")
    b.add(blob((0, .3, .0), (.56, .42, .4))); b.add(rbox((0, .2, .04), (.44, .28, .3), .12), k=.04); b.add(rbox((0, -.16, 0), (.36, .16, .27), .07), "dark", k=.03); b.add(cyl((-.46, -.16, 0), (.46, -.16, 0), .12, .02), "metal", k=.01)
    b.add(cyl((0, .3, -.3), (0, .3, -.52), .3, .03), "metal", k=.015); b.add(torus((0, .3, -.52), .27, .04, (90, 0, 0)), "accent", k=.008); b.carve(cyl((0, .3, -.9), (0, .3, -.46), .215, .01), k=.008, slot="pupil"); bolts(b, (0, .3, -.555), (1, 0, 0), (0, 1, 0), .275, 12, .02)
    for k in range(6): a = 60*k + 10; b.add(ribbon([(sn(a)*.22, .3 + cs(a)*.22, -.515), (sn(a + 24)*.15, .3 + cs(a + 24)*.15, -.51), (sn(a + 50)*.1, .3 + cs(a + 50)*.1, -.505)], (.055, .05, .012), (0, 0, -1), .012), "metal", k=.003)         # iris blades
    for s in (1., -1.):
        for k in range(4): b.add(rbox(((.54 + .055*k)*s, .76 - .11*k, 0), (.22 - .012*k, .042, .31 - .03*k), .035, (0, 0, (-8 - 13*k)*s)), "main" if k % 2 == 0 else "accent", k=.008)
        b.add(tip((.6*s, .78, 0), (.86*s, 1.05, .08), .09), "metal", k=.015); b.add(cyl((.44*s, .5, 0), (.62*s, .5, 0), .16, .02), "dark", k=.01)
        b.add(rbox((.4*s, .08, -.3), (.1, .16, .06), .04, (0, -34*s, 0)), "accent", k=.01); cable(b, [(.26*s, .1, -.42), (.46*s, -.02, -.3), (.4*s, -.2, -.16)], .036); cable(b, [(.3*s, .55, -.34), (.46*s, .62, -.2), (.4*s, .6, .2)], .03)
        for k in range(4): d = .12 + .1*k; b.add(ribbon([(d*s, .02, .42 - .05*k), (d*s*1.15, .4, .6 - .05*k), (d*s*1.3, .88 - .06*k, .64 - .06*k)], (.1, .16, .05), (1, 0, 0), .026), "metal" if k % 2 else "main", k=.006)     # heat fins
    for k in range(4): b.add(limb((-.16, .12 + .13*k, .42), (.16, .12 + .13*k, .42), .034), "glow", k=.006)
    chain(b, [(.3, .62, .24), (.36, 1.1, .34), (.26, 1.42, .2), (.2, 1.52, .0)], [.055, .045, .038, .03], "metal", .012); b.add(torus((.36, 1.1, .34), .06, .02), "accent", k=.006); b.add(cyl((.2, 1.5, .06), (.2, 1.5, -.08), .06, .01), "dark", k=.008); b.add(ball((.2, 1.5, -.09), .042), "glow", k=.004); cable(b, [(.3, .7, .3), (.46, .95, .42), (.36, 1.16, .38)], .02)
    # Step 639 (boss looks BL3): rusted orange paint on what the game camera sees from above, the shoulders and back. Paint only: the shape is unchanged.
    # Step 644 (BL3b): each orange plate sits in a wide near-black outline (broad, or the far camera loses it). Dark first, orange inside.
    b.paint(rbox((0, .72, .06), (.66, .3, .52), .08), "dark"); b.paint(rbox((0, .38, .44), (.66, .52, .38), .08), "dark")
    b.paint(rbox((0, .72, .06), (.36, .24, .39), .08), "claw"); b.paint(rbox((0, .38, .46), (.55, .43, .33), .08), "claw")
    b.paint(rbox((0, .72, .29), (.4, .3, .045), .02), "dark")                                  # the seam between the back's two plates
    for s in (1., -1.):
        for k in range(4): b.paint(rbox(((.54 + .055*k)*s, .76 - .11*k, 0), (.232 - .012*k, .056, .322 - .03*k), .035, (0, 0, (-8 - 13*k)*s)), "dark")
        for k in (2, 1, 0): b.paint(rbox(((.54 + .055*k)*s, .76 - .11*k, 0), (.2 - .012*k, .056 if k else .075, .284 - .03*k), .035, (0, 0, (-8 - 13*k)*s)), "claw")     # the lowest plate stays dark: the rim against the floor
        b.paint(rbox(((.54 + .198)*s, .725, 0), (.022, .03, .27), .015, (0, 0, -8*s)), "dark")     # and a seam under the top plate
    for k in range(4): b.paint(limb((-.16, .12 + .13*k, .42), (.16, .12 + .13*k, .42), .044), "glow")        # the back's heat bars stay yellow
    gash(b, (-.5, .56, -.2), (-.3, .34, -.36), .022); gash(b, (-.52, .44, -.2), (-.4, .26, -.32), .016); moss(b, (-.58, .83, .04), .2, .05); moss(b, (.1, .7, .1), .22, .05)
    for (x, z, L) in ((-.7, -.2, .4), (-.5, -.26, .3), (.4, .34, .4), (-.3, .4, .44)): drip(b, (x, .74, z), L, .045, "belly", (0, 0, -.03 if z < 0 else .04))
    vine(b, [(.5, .66, -.24), (.4, .5, -.4), (.36, .24, -.46), (.2, .0, -.46)], .02); c.sculpt("Hips", "body", b, .009, 9000)
    c.balls("Hips", "lens", [((0, .3, -.47), (.15, .15, .04), "glow")], 16)
    h = Sculpt("main"); h.add(blob((0, .12, .0), (.2, .17, .2))); h.add(cyl((0, -.1, .04), (0, .02, .04), .16, .02), "dark", k=.01); h.add(rbox((0, .14, -.15), (.17, .075, .07), .04), "dark", k=.01)
    for k in range(3): h.carve(cyl((-.1 + .1*k, .14, -.4), (-.1 + .1*k, .14, -.19), .04, .004), k=.004, slot="pupil"); h.add(torus((-.1 + .1*k, .14, -.22), .042, .011, (90, 0, 0)), "accent", k=.003)
    for k in range(5): h.add(ribbon([((k - 2)*.06, .22, -.14), ((k - 2)*.085, .34 - .02*abs(k - 2), .0), ((k - 2)*.1, .38 - .03*abs(k - 2), .16)], (.03, .035, .01), (1, 0, 0), .016), "metal", k=.006)          # fin crest
    h.add(rbox((0, .0, -.15), (.11, .05, .07), .03), "metal", k=.01); c.sculpt("Head", "head", h, .006, 2000); c.balls("Head", "eyes", [((-.1 + .1*k, .14, -.195), (.03, .03, .015), "eye") for k in range(3)], 8)
    a = Sculpt("dark"); a.add(limb((0, 0, 0), (-.06, -.1, -.26), .12, .1)); a.add(rbox((-.18, .1, -.4), (.16, .1, .09), .04), "metal", k=.02); c.sculpt("Arm0", "arm", a, .009, 700)
    w = Sculpt("main")                                                                    # a furnace door, three petals round a grate
    w.add(blob((-.38, .2, -.5), (.52, .68, .13))); w.carve(rbox((-.38, .2, -.24), (.7, .8, .22), 0.), k=.01); w.add(torus((-.38, .2, -.52), .43, .04, (90, 0, 0)), "metal", k=.008)
    for s in (1., -1.): w.add(tip((-.38 + .1*s, .74, -.54), (-.38 + .22*s, 1.02, -.54), .09), "metal", k=.02); w.add(tip((-.38 + .34*s, .6, -.53), (-.38 + .58*s, .82, -.5), .08), "metal", k=.02)
    for k in range(5): w.carve(rbox((-.38, -.02 + .11*k, -.68), (.24 - .035*abs(k - 2), .03, .12), .01), k=.006, slot="glow" if k in (1, 3) else "pupil")
    for k in range(12): q = 30*k; w.add(ball((-.38 + sn(q)*.43, .2 + cs(q)*.43, -.575), .026), "accent", k=.004)
    for (p, q) in (((-.8, .5, -.56), (-.6, .3, -.62)), ((-.12, -.12, -.6), (.04, -.26, -.54))): gash(w, p, q, .018)
    drip(w, (-.62, -.12, -.62), .3, .045, "belly"); drip(w, (-.2, .66, -.6), .26, .04, "belly"); moss(w, (-.6, .64, -.56), .15, .05); c.sculpt("Arm0", "door", w, .008, 3500)
    f = Sculpt("dark"); f.add(limb((0, 0, 0), (0, -.36, -.06), .12, .11)); f.add(cyl((-.1, -.36, -.06), (.1, -.36, -.06), .12, .02), "metal", k=.01); f.add(rbox((0, -.56, -.08), (.19, .13, .19), .06), "main", k=.02); f.add(torus((0, -.45, -.08), .18, .034), "accent", k=.008)
    for k in range(3):                                                                    # grapple of three hooked fingers
        q = 120*k + 60; d = V((sn(q), 0, cs(q))); o = V((0, -.64, -.1)); chain(f, [tup(o + d*.1), tup(o + d*.23 + V((0, -.09, 0))), tup(o + d*.2 + V((0, -.22, 0)))], [.07, .062, .045], "metal", .012); f.add(tip(tup(o + d*.2 + V((0, -.2, 0))), tup(o + d*.07 + V((0, -.33, 0))), .045), "metal", k=.01)
    f.add(ball((0, -.71, -.1), .075), "glow", k=.006); c.sculpt("Arm1", "fist", f, .0075, 2000); c.paint_hide({**TONES["custodian"], "claw": RUST})


def overseer(c):
    """A surveillance core dressed as a warlord: a cracked eye in an armoured cowl, trailing cables like a robe."""
    c.detail = 1.35
    b = Sculpt("main")
    b.add(blob((0, .0, .02), (.36, .32, .36))); b.add(torus((0, -.16, .02), .36, .045), "metal", k=.015); b.add(cyl((0, -.36, .02), (0, -.16, .02), .24, .03), "dark", k=.02); b.add(cyl((0, -.46, .02), (0, -.34, .02), .15, .02), "metal", k=.015); b.carve(cyl((0, -.7, .02), (0, -.42, .02), .105, .01), k=.008, slot="glow")
    for k in range(8): a = 45*k + 22; b.add(rbox((sn(a)*.355, -.17, .02 + cs(a)*.355), (.045, .065, .035), .015, (0, a, 0)), "accent", k=.006)
    for s in (1., -1.):
        for k in range(3): b.add(ribbon([((.3 + .05*k)*s, .3 - .08*k, .1), ((.43 + .045*k)*s, .2 - .1*k, .0), ((.47 + .05*k)*s, -.04 - .1*k, -.02)], (.15, .17, .1), (.8*s, .5, 0), .028), "main" if k % 2 == 0 else "accent", k=.008)      # pauldron petals
        chain(b, [(.16*s, .2, .24), (.26*s, .5, .34), (.2*s, .8, .28)], [.04, .03, .008], "metal", .012); b.add(ball((.262*s, .5, .34), .035), "accent", k=.006); chain(b, [(.26*s, .5, .34), (.4*s, .66, .36)], [.022, .006], "metal", .008)      # antler aerials
    b.add(ribbon([(0, .2, .3), (0, .48, .34), (0, .66, .22)], (.15, .13, .03), (0, .1, 1), .026), "main", k=.01); b.add(ball((0, .6, .23), .035), "glow", k=.004)
    for k in range(13):                                                                   # the robe: cables and torn insulation
        a = 360*k/13; d = V((sn(a), 0, cs(a))); L = (.56, .4, .62, .34, .5)[k % 5]; cable(b, [tup(d*.22 + V((0, -.26, .02))), tup(d*.31 + V((0, -.26 - L*.4, .03))), tup(d*.27 + V((.03*(-1)**k, -.26 - L, .05)))], .019, "dark" if k % 3 else "accent")
        if k % 4 == 0: b.add(ball(tup(d*.27 + V((.03*(-1)**k, -.27 - L, .05))), .026), "glow", k=.003)
    gash(b, (-.26, .22, -.16), (-.1, .04, -.34), .016); moss(b, (.14, .29, .12), .13, .04); vine(b, [(.1, .31, .06), (.27, .2, -.14), (.32, .02, -.2), (.28, -.16, -.26)], .015, 1, (.7, .3, -.7)); drip(b, (-.3, .12, .24), .4, .04, "belly"); c.sculpt("Hips", "pod", b, .006, 7200, max_cell=.0115)
    h = Sculpt("dark")
    h.add(blob((0, .05, -.22), (.24, .21, .19))); h.add(torus((0, .05, -.33), .165, .034, (90, 0, 0)), "accent", k=.01); h.carve(blob((0, .05, -.46), (.14, .14, .13)), k=.008, slot="pupil")
    for a in (-62, -22, 22, 62): h.add(ribbon([(sn(a)*.15, .05 + cs(a)*.17, -.4), (sn(a)*.26, .07 + cs(a)*.26, -.3), (sn(a)*.3, .1 + cs(a)*.3, -.1)], (.03, .09, .05), (sn(a), cs(a), -.4), .024), "main", k=.006)          # the cowl
    h.add(tip((0, .25, -.36), (0, .1, -.47), .05), "main", k=.012)
    for s in (1., -1.): h.add(tip((.1*s, -.1, -.34), (.06*s, -.26, -.4), .04), "metal", k=.01); cable(h, [(.18*s, -.04, -.26), (.2*s, -.2, -.28), (.1*s, -.26, -.2)], .016)
    for k in range(6): a = 60*k + 12; h.add(limb((sn(a)*.135, .05 + cs(a)*.135, -.375), (sn(a + 18)*.08, .05 + cs(a + 18)*.08, -.385), .009), "metal", k=.003)
    c.sculpt("Head", "cowl", h, .005, 2500); c.balls("Head", "eyes", [((0, .05, -.36), (.085, .085, .05), "eye"), ((.0, .05, -.407), (.016, .055, .014), "pupil")], 14)
    for i in range(2):
        s = side(c, f"Arm{i}"); m = Sculpt("dark"); m.add(ball((0, 0, 0), .07), "metal"); cable(m, [(0, 0, 0), (.07*s, -.14, .02), (.04*s, -.28, -.09)], .04)
        for y in (.3, .7): m.add(torus((.07*s*math.sin(y*3), -.28*y, -.02*y), .045, .014), "accent", k=.004)
        m.add(rbox((.07*s, -.12, .02), (.05, .09, .06), .03, (0, 0, -14*s)), "main", k=.008); m.add(ball((.04*s, -.3, -.1), .058), "metal", k=.01)
        if s > 0:                                                                         # the command sceptre
            m.add(cyl((.04, -.3, .16), (.04, -.3, -.62), .026, .006), "metal", k=.006)
            for z in (.1, -.3, -.46): m.add(torus((.04, -.3, z), .032, .013, (90, 0, 0)), "accent", k=.004)
            for k in range(3): q = 120*k; chain(m, [(.04 + sn(q)*.03, -.3 + cs(q)*.03, -.58), (.04 + sn(q)*.1, -.3 + cs(q)*.1, -.7), (.04 + sn(q)*.035, -.3 + cs(q)*.035, -.86)], [.02, .018, .007], "metal", .006)
            m.add(ball((.04, -.3, -.71), .05), "glow", k=.003)
        else:                                                                             # relay claw with a cracked dish
            m.add(blob((-.04, -.36, -.18), (.17, .045, .17), (64, 0, 0)), "main", k=.01); m.carve(blob((-.04, -.36, -.235), (.15, .045, .15), (64, 0, 0)), k=.006, slot="dark"); m.carve(ball((-.18, -.27, -.2), .06), k=.005, slot="dark"); m.add(limb((-.04, -.36, -.18), (-.04, -.37, -.32), .011), "metal", k=.004); m.add(ball((-.04, -.37, -.33), .03), "glow", k=.003)
        c.sculpt(f"Arm{i}", "arm", m, .0045, 1300)
    c.paint_hide(TONES["overseer"])


def guard_drone(c):
    """A riot drone: a beetle-backed hull, one hard eye, and a round shield that has taken the hits for years."""
    c.detail = 1.5
    b = Sculpt("main")
    b.add(blob((0, .0, .0), (.28, .12, .29))); b.add(blob((0, .09, .03), (.24, .17, .25)), "main", k=.012); b.add(torus((0, -.01, 0), .285, .032), "metal", k=.008)
    for s in (1., -1.):
        for k in range(3): b.add(ribbon([(.03*s, .27 - .015*k, -.08 + .1*k), ((.17 + .01*k)*s, .22 - .015*k, -.02 + .1*k), ((.28 + .012*k)*s, .06, .03 + .1*k)], (.07, .08, .04), (.6*s, .8, 0), .022), "accent" if k == 1 else "main", k=.005)            # wing cases
        b.add(cyl((.2*s, -.1, .14), (.22*s, -.24, .16), .065, .012), "dark", k=.01); b.carve(cyl((.22*s, -.35, .165), (.215*s, -.2, .155), .042, .004), k=.004, slot="glow"); b.add(tip((.12*s, .14, -.2), (.2*s, .3, -.36), .04), "metal", k=.012); chain(b, [(.1*s, -.04, -.26), (.15*s, -.12, -.34), (.07*s, -.15, -.4)], [.03, .025, .007], "metal", .008)         # mandibles
    b.add(cyl((0, -.1, 0), (0, -.26, 0), .13, .02), "dark", k=.015); b.add(torus((0, -.22, 0), .12, .02), "accent", k=.005); b.carve(cyl((0, -.4, 0), (0, -.23, 0), .09, .005), k=.005, slot="glow"); b.add(tip((0, -.22, 0), (0, -.4, 0), .035), "metal", k=.004)
    b.add(cyl((0, .09, -.16), (0, .1, -.29), .105, .015), "metal", k=.01); b.carve(cyl((0, .1, -.5), (0, .1, -.25), .075, .005), k=.005, slot="pupil"); b.add(rbox((0, .2, -.24), (.12, .025, .08), .02, (14, 0, 0)), "accent", k=.006)
    for k in range(3): cable(b, [((k - 1)*.1, -.08, .24), ((k - 1)*.14, -.22, .3), ((k - 1)*.1, -.36 - .05*(k % 2), .24)], .015)
    gash(b, (-.16, .22, .0), (-.04, .22, .18), .014); moss(b, (.08, .25, .08), .1, .035); drip(b, (.2, .06, .2), .24, .03, "belly"); c.sculpt("Hips", "body", b, .005, 4300)
    c.balls("Hips", "eyes", [((0, .1, -.262), (.055, .055, .03), "eye"), ((0, .1, -.287), (.045, .012, .012), "pupil")], 12)
    for i in range(2):
        s = side(c, f"Arm{i}"); m = Sculpt("dark"); m.add(ball((0, 0, 0), .055), "metal"); cable(m, [(0, 0, 0), (.05*s, -.12, -.01), (.03*s, -.24, -.06)], .032); m.add(rbox((.055*s, -.1, .0), (.04, .07, .05), .025, (0, 0, -18*s)), "main", k=.006); m.add(ball((.03*s, -.25, -.07), .045), "metal", k=.008)
        if s > 0: c.sculpt("Arm0", "arm", m, .0045, 500)
        else:
            for k in range(3): q = 120*k + 30; m.add(tip((.03*s + sn(q)*.03, -.27, -.08 + cs(q)*.03), (.03*s + sn(q)*.045, -.4, -.12 + cs(q)*.04), .02), "metal", k=.004)      # shock prongs
            m.add(ball((.03*s, -.34, -.1), .02), "glow", k=.002); c.sculpt(f"Arm{i}", "arm", m, .0045, 650)
    w = Sculpt("main"); w.add(blob((.1, -.2, -.2), (.27, .27, .065))); w.carve(rbox((.1, -.2, -.07), (.4, .4, .11), 0.), k=.006, slot="dark"); w.add(torus((.1, -.2, -.195), .262, .024, (90, 0, 0)), "metal", k=.005); w.add(torus((.1, -.2, -.25), .13, .014, (90, 0, 0)), "accent", k=.004)
    w.add(tip((.1, -.2, -.25), (.1, -.2, -.38), .06), "metal", k=.012)
    for k in range(8): q = 45*k; w.add(ball((.1 + sn(q)*.262, -.2 + cs(q)*.262, -.215), .018), "accent", k=.003); w.add(limb((.1 + sn(q)*.14, -.2 + cs(q)*.14, -.25), (.1 + sn(q)*.24, -.2 + cs(q)*.24, -.222), .011), "accent", k=.004)
    w.carve(torus((.1, -.2, -.262), .075, .009, (90, 0, 0)), k=.004, slot="glow"); w.carve(ball((.36, -.36, -.2), .07), k=.005, slot="dark"); gash(w, (-.08, -.06, -.25), (.02, -.14, -.265), .011); gash(w, (.18, -.32, -.25), (.26, -.4, -.23), .011); c.sculpt("Arm0", "door", w, .0045, 1500)
    c.paint_hide(TONES["guard_drone"])


def repair_drone(c):
    """A field medic gone feral: a cracked glass heart under a bent rotor, surgical legs folded beneath it."""
    c.detail = 1.4
    b = Sculpt("main")
    b.add(blob((0, .02, .02), (.25, .24, .25))); b.carve(blob((0, .02, -.2), (.15, .15, .13)), k=.01, slot="pupil"); b.add(torus((0, .02, -.16), .16, .028, (90, 0, 0)), "accent", k=.008); bolts(b, (0, .02, -.185), (1, 0, 0), (0, 1, 0), .162, 8, .014)
    for a in (45, 135, 225, 315): b.add(limb((sn(a)*.155, .02 + cs(a)*.155, -.18), (sn(a)*.06, .02 + cs(a)*.06, -.245), .012), "metal", k=.004)            # cage over the heart
    b.add(torus((0, -.02, .02), .25, .02, (0, 0, 0)), "metal", k=.006); b.add(cyl((0, .22, .02), (0, .36, .02), .035, .006), "metal", k=.01); b.add(blob((0, .25, .02), (.11, .04, .11)), "accent", k=.01); b.add(ball((0, .37, .02), .045), "accent", k=.006)
    b.add(torus((0, .34, .02), .31, .02, (5, 0, 4)), "metal", k=.004)
    rot = Sculpt("main")
    for k in range(4): a = 90*k + 20; d = V((sn(a), 0, cs(a))); t = V((cs(a), .35, -sn(a))); rot.add(ribbon([d*.03 + V((0, .355, .02)), d*.16 + V((0, .36, .02)), d*(.29 if k != 2 else .19) + V((0, .35 + (.05 if k == 2 else 0), .02))], (.02, .042, .03), np.cross(d, t), .01), "main", k=.004)      # rotor, one blade snapped
    c.held = {"Hips__rotor": "Rotor"}; c.sculpt("Hips", "rotor", rot, .0045, 300)
    for k in range(5):                                                                    # folded surgical legs
        a = -100 + 50*k; d = V((sn(a), 0, cs(a))); e = V((0, 0, .02)); chain(b, [tup(d*.13 + e + V((0, -.18, 0))), tup(d*.27 + e + V((0, -.26, 0))), tup(d*.15 + e + V((0, -.46, 0)))], [.026, .022, .012], "metal", .006); b.add(ball(tup(d*.27 + e + V((0, -.26, 0))), .028), "accent", k=.004); b.add(tip(tup(d*.155 + e + V((0, -.45, 0))), tup(d*.1 + e + V((0, -.56, 0))), .014), "claw", k=.003)
    b.add(cyl((0, -.18, .02), (0, -.32, .02), .075, .015), "dark", k=.012); b.carve(cyl((0, -.45, .02), (0, -.29, .02), .05, .004), k=.004, slot="glow")
    for s in (1., -1.): b.add(cyl((.12*s, .08, .2), (.12*s, -.12, .24), .05, .02), "accent", k=.008); b.add(limb((.12*s, .04, .25), (.12*s, -.08, .275), .018), "glow", k=.003); cable(b, [(.12*s, .1, .22), (.2*s, .22, .14), (.06*s, .26, .06)], .014)                  # fluid tanks
    moss(b, (-.1, .23, .08), .09, .03); vine(b, [(-.08, .24, .04), (-.2, .14, -.08), (-.24, -.02, -.08), (-.18, -.16, -.08)], .012, 1, (-.8, .2, -.5)); gash(b, (.12, .22, -.02), (.22, .06, -.1), .012); c.sculpt("Hips", "body", b, .0045, 6000, max_cell=.009)
    c.balls("Hips", "heart", [((0, .02, -.13), (.1, .1, .06), "glow")], 12); c.balls("Hips", "eyes", [((.075*s, .175, -.185), (.026, .02, .02), "eye") for s in (1., -1.)], 8)
    for i in range(2):
        s = side(c, f"Arm{i}"); m = Sculpt("dark"); m.add(ball((-.04*s, 0, 0), .05), "metal"); cable(m, [(-.04*s, 0, 0), (.06*s, -.12, .02), (.05*s, -.25, -.08)], .028); m.add(rbox((.065*s, -.11, .02), (.034, .07, .042), .022, (0, 0, -16*s)), "main", k=.006); m.add(ball((.06*s, -.26, -.1), .04), "metal", k=.008)
        if s > 0:                                                                         # the welding wand
            m.add(cyl((.07, -.25, -.1), (.08, -.3, -.4), .026, .006), "accent", k=.006); m.add(torus((.078, -.285, -.32), .032, .011, (80, 0, 0)), "metal", k=.003)
            for e in (1., -1.): chain(m, [(.08 + .02*e, -.3, -.39), (.08 + .06*e, -.3, -.46), (.08 + .018*e, -.305, -.54)], [.012, .012, .004], "metal", .004)
            m.add(ball((.08, -.302, -.47), .032), "glow", k=.002)
        else:
            for e in (1., -1.): chain(m, [(.06*s, -.27, -.12), (.06*s + .05*e, -.32, -.17), (.06*s + .015*e, -.37, -.24)], [.016, .014, .004], "claw", .004)      # forceps
        c.sculpt(f"Arm{i}", "arm", m, .0045, 750)
    c.paint_hide(TONES["repair_drone"])


def jar(s, a, b, r, slot="metal"):
    """A capped glass cell with light in it: steel caps, four ribs, a glowing core."""
    a, b = V(a, float), V(b, float); u = (b - a)/np.linalg.norm(b - a); n = np.cross(u, (0, 0, 1.) if abs(u[2]) < .9 else (1., 0, 0)); n /= np.linalg.norm(n); m = np.cross(u, n)
    s.add(limb(tup(a + u*r*.7), tup(b - u*r*.7), r*.74), "glow", k=.004); s.add(cyl(tup(a), tup(a + u*r*.6), r, r*.15), slot, k=.008); s.add(cyl(tup(b - u*r*.6), tup(b), r, r*.15), slot, k=.008)
    for k in range(4): d = n*cs(90*k + 45) + m*sn(90*k + 45); s.add(limb(tup(a + d*r*.86), tup(b + d*r*.86), r*.13), slot, k=.004)


def stitches(s, pts, r=.012, w=.05, up=(0, 1, 0)):
    """A sewn seam: a sunken scar and thick staples across it."""
    for i in range(len(pts) - 1):
        a, b = V(pts[i], float), V(pts[i + 1], float); u = (b - a)/np.linalg.norm(b - a); x = np.cross(u, V(up, float)); x /= max(1e-6, np.linalg.norm(x)); s.carve(limb(tup(a), tup(b), r), k=.015, slot="dark")
        for t in (.25, .75): q = a*(1 - t) + b*t; s.add(limb(tup(q - x*w), tup(q + x*w), r*.8), "metal", k=.004)


def voltoad(c):
    """A bog toad rebuilt as a battery: coils through the skull, glass cells sunk in its back, hide stapled shut over them."""
    c.detail = 1.2
    for i in range(2):
        s = side(c, f"Leg{i}"); g = toad_leg(c, i, 1., False); g.add(cyl((.02*s, .05, .04), (.26*s, .1, .06), .13, .02), "metal", k=.015); g.add(ball((.28*s, .1, .06), .06), "glow", k=.006); g.bone = f"Shin{i}"; g.add(torus((.14*s, -.24, -.18), .105, .02, (50, 0, 0)), "metal", k=.006); g.bone = None; cable(g, [(.26*s, .16, .1), (.34*s, .02, -.06), (.22*s, -.2, -.16)], .022, "accent"); c.sculpt(f"Leg{i}", "leg", g, .009, 2000); c.bend(f"Leg{i}", g)
    b = Sculpt("main")
    b.add(blob((0, .16, .03), (.67, .45, .61))); b.add(blob((0, .38, -.24), (.52, .3, .36)), k=.12); b.add(blob((0, -.1, -.1), (.55, .3, .46)), "belly", k=.1)
    for s in (1., -1.):
        b.add(blob((.55*s, .05, .06), (.2, .18, .4), (0, 0, 20*s)), k=.08); stitches(b, [(.34*s, .52, -.34), (.52*s, .4, -.1), (.6*s, .28, .2), (.5*s, .24, .46)], .014, .055, (.6*s, .8, 0))
    for k in range(5): b.carve(limb((-.36, -.06 - .06*k, -.5 + .05*k), (.36, -.06 - .06*k, -.5 + .05*k), .012), k=.03)
    warts(b, 18, (0, .16, .03), (.67, .45, .61), 25, .2, .038, 4)
    for (x, z, h, r) in ((0, .02, .4, .14), (.27, .2, .3, .105), (-.27, .2, .32, .105), (0, .38, .26, .1)):       # cells in the back, skin puckered round them
        y = .16 + .45*math.sqrt(1 - (x/.67)**2 - ((z - .03)/.61)**2); b.add(torus((x, y, z), r*1.15, r*.4, (z*30, 0, -x*40)), "main", k=.05); jar(b, (x, y - .06, z), (x*1.25, y + h, z*1.15), r); b.add(cyl((x*1.25, y + h - .01, z*1.15), (x*1.27, y + h + .05, z*1.17), r*.4, .01), "accent", k=.006)
    y = .98; cable(b, [(0, y + .06, .02), (.16, y + .1, .1), (.34, .84, .22)], .022, "accent"); cable(b, [(0, y + .06, .02), (-.16, y + .1, .1), (-.34, .86, .22)], .022, "accent"); cable(b, [(0, y, .0), (.06, .9, -.22), (.04, .62, -.42), (.08, .56, -.56)], .026, "dark"); cable(b, [(-.3, .84, .24), (-.16, .86, .4), (0, .8, .43)], .02, "accent")
    c.sculpt("Hips", "body", b, .0095, 6000)
    h = Sculpt("main")
    h.add(blob((0, .02, -.04), (.47, .24, .36))); h.add(blob((0, -.17, -.02), (.41, .15, .33)), "belly", k=.05); h.add(blob((0, -.13, -.27), (.38, .075, .13)), "metal", k=.02); h.add(ball((.27, .25, -.07), .125), k=.05, sym=True); h.add(blob((.27, .325, -.14), (.15, .05, .13), (24, -10, 22)), "dark", k=.02, sym=True)          # steel jaw
    h.carve(blob((0, -.05, -.36), (.4, .052, .15)), k=.012, slot="pupil"); h.add(limb((-.4, .0, -.31), (0, .015, -.405), .03), k=.02); h.add(limb((.4, .0, -.31), (0, .015, -.405), .03), k=.02)
    for k in range(11): x = (k - 5)*.068; z = -.385 + abs(x)*.22; h.add(tip((x, -.015, z), (x, -.1 - .03*(k % 2), z - .012), .022), "claw", k=.003); h.add(tip((x + .034, -.12, z + .005), (x + .034, -.035, z - .01), .02), "metal", k=.003)
    for s in (1., -1.):
        h.add(cyl((.12*s, .2, .06), (.16*s, .36, .1), .06, .012), "metal", k=.015)
        for k in range(4): h.add(torus(((.16 + .012*k)*s, .37 + .05*k, .1 + .012*k), .05 - .005*k, .018, (14, 0, -14*s)), "accent", k=.004)                      # tesla coils
        h.add(limb((.16*s, .34, .1), (.215*s, .58, .15), .025), "dark", k=.004); h.add(ball((.22*s, .62, .155), .06), "glow", k=.004); h.add(cyl((.36*s, -.12, -.16), (.46*s, -.12, -.16), .065, .012), "metal", k=.008)
    stitches(h, [(0, .25, -.24), (.02, .25, -.02), (-.02, .2, .16)], .012, .045); h.carve(ball((.06, .1, -.39), .022), k=.012, slot="pupil", sym=True); h.carve(blob((.28, .255, -.17), (.085, .055, .07), (0, 0, 14)), k=.012, slot="pupil", sym=True); c.sculpt("Head", "head", h, .007, 3700); eyes(c, "Head", [(.28, .25, -.145, .066)], (.6, .2))
    for i in range(2):
        s = side(c, f"Arm{i}"); a = toad_arm(s)
        if s > 0: a.add(cyl((.02*s, -.26, .0), (.0, -.46, -.1), .145, .02), "metal", k=.01); a.add(torus((.01*s, -.36, -.05), .15, .016, (26, 0, 0)), "glow", k=.004); cable(a, [(.1*s, -.02, .1), (.18*s, -.16, .1), (.14*s, -.3, .06)], .022, "accent")
        else: stitches(a, [(.13*s, -.06, -.08), (.15*s, -.28, -.06), (.1*s, -.5, -.14)], .01, .04, (s, 0, -.4))
        c.sculpt(f"Arm{i}", "arm", a, .008, 1800); toad_hand(c, i, a)
    c.paint_hide(TONES["voltoad"])


def splicerling(c):
    """A leech opened up and closed around a glass tube: light in its gut, staples down its sides, a plug for a tail."""
    c.bend_along("Hips", [("Hips", (0, 0, -.08)), ("Rump", (0, 0, .12))])
    c.detail = .85
    b = Sculpt("main"); b.add(blob((0, -.03, .0), (.15, .1, .31))); b.paint(blob((0, -.1, 0), (.12, .05, .3)), "belly"); b.add(limb((0, .05, -.17), (0, .05, .19), .082), "glow", k=.004)         # the tube
    for k in range(5):
        z = -.22 + .11*k; r = math.sqrt(1 - (z/.34)**2); b.add(torus((0, .01, z), .125*r, .027, (90, 0, 0)), "metal" if k in (0, 4) else "main", k=.01)
        for s in (1., -1.):
            b.add(tip((.11*s*r, -.07*r, z), (.21*s*r, -.16, z - .02), .023), "claw", k=.008)
            if k < 4: b.add(limb((.1*s, .06, z + .04), (.145*s, -.02, z + .055), .01), "metal", k=.004)
    for k in range(3): b.add(tip((0, .13, -.11 + .11*k), (0, .25, -.06 + .12*k), .02), "accent", k=.006); b.add(ball((0, .25, -.06 + .12*k), .018), "glow", k=.003)        # electrodes
    cable(b, [(.06, .12, .2), (.16, .12, .08), (.15, .04, -.1), (.07, .1, -.24)], .014, "dark", .006); cable(b, [(-.05, .13, .2), (-.14, .14, .02), (-.1, .1, -.22)], .014, "accent", .006); c.sculpt("Hips", "body", b, .0055, 3000)
    h = Sculpt("main"); h.add(limb((0, .0, .05), (0, .005, -.08), .11, .118)); h.add(torus((0, .0, -.13), .09, .03, (84, 0, 0)), "metal", k=.01); h.carve(tip((0, .0, -.2), (0, .0, .06), .084), k=.01, slot="pupil"); bolts(h, (0, 0, -.15), (1, 0, 0), (0, 1, 0), .1, 6, .012, "accent")
    for k in range(8): a = 45*k; h.add(tip((sn(a)*.086, cs(a)*.086, -.145), (sn(a)*.026, cs(a)*.026, -.185), .018), "metal" if k % 2 else "claw", k=.003)
    for s in (1., -1.): chain(h, [(.06*s, .09, -.02), (.1*s, .19, -.06), (.08*s, .25, -.13)], [.014, .011, .008], "accent", .005); h.add(ball((.08*s, .255, -.135), .019), "glow", k=.003)
    stitches(h, [(0, .115, .06), (.01, .12, -.08)], .009, .03); c.sculpt("Head", "head", h, .0045, 1800); c.balls("Head", "throat", [((0, 0, -.055), (.045, .045, .02), "glow")], 8); eyes(c, "Head", [(.085, .065, -.09, .02)])
    t = Sculpt("main"); t.add(tip((0, 0, -.06), (0, .0, .4), .1))
    for k in range(3): t.add(torus((0, 0, .02 + .08*k), .076 - .015*k, .02, (90, 0, 0)), "metal" if k == 1 else "dark", k=.008)
    c.sculpt("Tail0", "tail", t, .005, 750); q = Sculpt("dark"); cable(q, [(0, 0, -.05), (.0, .02, .06), (0, 0, .13)], .03); q.add(cyl((0, 0, .11), (0, 0, .19), .042, .01), "metal", k=.006)
    for s in (1., -1.): q.add(cyl((.02*s, 0, .18), (.02*s, 0, .25), .009, .002), "accent", k=.002)
    c.sculpt("Tail1", "tail", q, .005, 450); c.paint_hide(TONES["splicerling"])


def cablestalker(c):
    """The lab's copy of a Rootstalker, wound from its own wiring: a welder's mask, a reactor cell for a heart, live ends for a mane."""
    c.detail = 1.02; W = ("main", "dark", "accent")
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); roots(g, [(-.02*s, .06, 0), (.07*s, -.22, -.09), (.0, -.42, .06), (.02*s, -.54, .0)], [.13, .11, .085, .09], 5, slots=W); g.add(cyl((-.05*s, -.22, -.08), (.17*s, -.22, -.08), .085, .015), "metal", k=.008); g.add(rbox((.07*s, -.2, -.17), (.07, .09, .035), .025, (-14, 0, 0)), "metal", k=.008)
        for y in (-.08, -.36): g.add(torus((.04*s*(y > -.2), y, -.02), .125, .018), "metal", k=.004)
        for k in range(3): a = -45 + 45*k; d = V((sn(a)*s, 0, -cs(a))); chain(g, [(.02*s, -.5, 0), tup(d*.15 + V((.02*s, -.54, 0))), tup(d*.28 + V((.02*s, -.59, 0)))], [.055, .045, .02], "metal", .012)
        g.add(tip((.02*s, -.52, .04), (.02*s, -.6, .24), .05), "metal", k=.012); g.carve(rbox((0, -.72, 0), (.6, .1, .6), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .006, 1600); stalker_bends(c, i, leg=g)
    b = Sculpt("main"); roots(b, [(0, -.06, .04), (0, .2, .07), (0, .48, -.02)], [.17, .12, .16], 5, tw=60, slots=W)
    for k in range(4): y = .16 + .12*k; w = (.22, .27, .28, .25)[k]; b.add(torus((0, y, -.03), w, .022, (-8, 0, 0)), "metal", k=.005)                           # hoops for ribs
    for s in (1., -1.): b.add(limb((.15*s, .1, -.22), (.16*s, .56, -.24), .02), "metal", k=.006); roots(b, [(0, .58, .08), (.2*s, .56, .0), (.4*s, .44, -.14)], [.14, .13, .1], 4, slots=W)
    jar(b, (0, .16, -.1), (0, .48, -.12), .105, "metal"); b.add(rbox((0, .58, .12), (.2, .1, .11), .04), "dark", k=.02)
    for j in range(8):                                                                    # live ends thrown up off the back
        x = (j - 3.5)*.085; m = V((x*1.7, .84 + .05*(j % 2), .3)); e = V((x*2.6, .92 + .13*((j*2) % 3), .48 + .07*(j % 2))); cable(b, [(x, .56, .14), tup(m), tup(e)], .028, W[j % 3], .015)
        if j % 2: b.add(ball(tup(e), .036), "glow", k=.004)
        else: [b.add(tip(tup(e), tup(e + V((.05*q, .06, .04 + .02*q))), .016), "accent", k=.004) for q in (-1, 0, 1)]
    for j in range(7): x = (j - 3)*.075; cable(b, [(x, .5, .18), (x*1.2, .3, .28), (x*1.1 + .02*(-1)**j, .02 + .06*(j % 3), .25)], .02, W[(j + 1) % 3], .008)
    for k in range(5): cable(b, [((k - 2)*.08, -.05, -.08), ((k - 2)*.09, -.16, -.12), ((k - 2)*.08, -.26 - .04*(k % 2), -.1)], .022, W[k % 3], .008)
    c.sculpt("Hips", "body", b, .0075, 6600)
    h = Sculpt("metal")                                                                   # the welder's mask
    h.add(blob((0, .06, -.04), (.17, .18, .2)), "dark"); h.add(blob((0, .03, -.13), (.175, .21, .17)), "metal", k=.01); h.add(tip((0, -.06, -.2), (0, -.27, -.26), .12), "metal", k=.03); h.carve(rbox((0, .08, -.3), (.125, .045, .08), .01), k=.005, slot="pupil"); h.add(rbox((0, .145, -.28), (.15, .022, .05), .01, (10, 0, 0)), "accent", k=.006); h.add(rbox((0, .015, -.295), (.145, .016, .03), .006), "accent", k=.005)
    for k in range(5): h.carve(rbox((-.06 + .03*k, -.09, -.3), (.006, .05, .06), 0.), k=.003, slot="pupil")
    gash(h, (.14, .2, -.18), (.05, -.04, -.31), .011); bolts(h, (0, .03, -.24), (1, 0, 0), (0, 1, 0), .155, 6, .014, "accent", 30)
    for j in range(9): a = -100 + 25*j; d = V((sn(a), 0, cs(a))); cable(h, [tup(d*.1 + V((0, .2, .0))), tup(d*.22 + V((0, .13, .03))), tup(d*.25 + V((.02*(-1)**j, -.1 - .06*(j % 3), .06)))], .022, W[j % 3], .008)      # dreadlocks of wire
    for s in (1., -1.): cable(h, [(.11*s, -.08, -.16), (.18*s, -.2, -.1), (.14*s, -.26, .06)], .02, "dark", .008); h.add(cyl((.08*s, .22, .0), (.13*s, .42, .05), .014, .003), "metal", k=.006); h.add(ball((.131*s, .43, .052), .022), "glow", k=.003)
    c.sculpt("Head", "head", h, .0055, 3000); c.balls("Head", "eyes", [((.055*s, .08, -.255), (.04, .017, .02), "eye") for s in (1., -1.)], 8)
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); roots(a, [(0, .03, 0), (.12*s, -.2, .05), (.1*s, -.42, -.07), (.08*s, -.72, -.24)], [.115, .1, .085, .075], 5, tw=55, slots=W); a.add(rbox((.07*s, .03, .0), (.12, .035, .12), .03, (0, 0, -28*s)), "metal", k=.01); a.add(cyl((.02*s, -.41, -.06), (.19*s, -.41, -.06), .08, .012), "metal", k=.008); a.add(torus((.09*s, -.58, -.16), .08, .018, (34, 0, 0)), "metal", k=.004)
        a.add(blob((.08*s, -.76, -.27), (.08, .065, .07)), "metal", k=.015)
        for k in range(4): x = .08*s + (k - 1.5)*.05; q = V((x + (k - 1.5)*.02, -.84, -.35)); chain(a, [(x, -.76, -.28), tup(q)], [.03, .024], "dark", .008); a.add(tip(tup(q), tup(q + V(((k - 1.5)*.01, -.14, -.07))), .026), "metal", k=.005)
        a.add(limb((.08*s, -.7, -.31), (.08*s, -.78, -.35), .03), "glow", k=.004); c.sculpt(f"Arm{i}", "arm", a, .006, 1700); stalker_bends(c, i, arm=a)
    c.paint_hide(TONES["cablestalker"])


def patient_nine(c):
    """A hare grown wrong in a tank: shaved and stapled, a feed rig bolted to its spine, half its skull replaced with glass."""
    c.detail = 1.3
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); g.add(blob((.02*s, .0, .08), (.125, .24, .25), (-25, 0, 0))); g.add(limb((.03*s, -.06, -.1), (.04*s, -.2, -.19), .105, .06), k=.06); g.bone = f"Shin{i}"; g.add(limb((.04*s, -.2, -.17), (.045*s, -.27, .16), .06, .034), k=.03); g.bone = f"Foot{i}"; g.add(limb((.045*s, -.28, .17), (.05*s, -.385, -.13), .036, .044), k=.02)
        g.bone = None; g.add(cyl((.06*s, .02, .06), (.16*s, .02, .06), .13, .015), "metal", k=.01); g.add(torus((.155*s, .02, .06), .1, .02, (0, 0, 90)), "accent", k=.005); g.add(ball((.165*s, .02, .06), .05), "glow", k=.005); g.add(cyl((.1*s, -.02, .18), (.06*s, -.26, .17), .022, .005), "metal", k=.005)     # graft clamp and piston
        for y, z, b in ((-.25, .04, "Shin"), (-.335, .04, "Foot")): g.bone = f"{b}{i}"; g.add(torus((.045*s, y, z), .05, .014, (90, 0, 0)), "metal", k=.004)
        for k in range(3): x = .05*s + (k - 1)*.052; g.add(limb((.05*s, -.375, -.12), (x*1.1, -.395, -.28), .035, .028), k=.02); g.add(tip((x*1.1, -.385, -.29), (x*1.25, -.42, -.43), .026), "claw", k=.006)
        c.sculpt(f"Leg{i}", "leg", g, .006, 1400); c.bend(f"Leg{i}", g)
    b = Sculpt("main"); b.add(blob((0, .0, .1), (.19, .2, .22))); b.add(limb((0, .08, .1), (0, .3, .02), .13, .14), k=.08); b.add(blob((0, .33, -.06), (.215, .25, .22), (-28, 0, 0)), k=.07); b.add(blob((0, .47, .08), (.17, .13, .17)), k=.08); b.add(limb((0, .46, .0), (0, .55, -.12), .13, .1), k=.06); b.add(limb((.14, .38, -.12), (.19, .04, -.21), .1, .068), k=.05, sym=True)
    b.paint(blob((0, .24, -.24), (.14, .26, .13)), "belly")
    for k in range(5): b.carve(limb((.06, .18 + .06*k, -.28 + .01*k), (.2, .22 + .06*k, -.12), .011), k=.016, sym=True, slot="dark")
    stitches(b, [(0, .5, -.27), (.015, .34, -.3), (-.01, .16, -.2), (0, .02, -.12)], .012, .05, (0, 0, -1)); stitches(b, [(.2, .42, -.02), (.2, .24, .08), (.18, .04, .18)], .011, .04, (1, 0, 0)); stitches(b, [(-.2, .36, .0), (-.18, .12, .16)], .011, .04, (-1, 0, 0))
    b.add(rbox((0, .46, .24), (.12, .16, .045), .03, (-20, 0, 0)), "metal", k=.015); jar(b, (.1, .4, .32), (.13, .8, .42), .085); jar(b, (-.1, .4, .32), (-.13, .74, .42), .075)                                              # feed rig
    b.add(torus((0, .58, .3), .19, .022, (0, 0, 0)), "metal", k=.006); chain(b, [(.13, .8, .42), (.06, .96, .3), (0, .84, .04), (0, .62, -.04)], [.04, .04, .036, .036], "dark", .012); chain(b, [(-.13, .74, .42), (-.2, .86, .24), (-.14, .56, .04)], [.028]*3, "accent", .01)
    for y, z, q in ((.93, .2, 60), (.78, .02, 0)): b.add(torus((.01, y, z), .045, .014, (q, 0, 0)), "metal", k=.004)
    for k in range(4): b.add(tip((0, .3 - .12*k, .24 + .025*k), (0, .34 - .13*k, .4 + .02*k), .04), "metal", k=.012)                                                  # bolted spine
    for s in (1., -1.): cable(b, [(.12*s, .36, .32), (.26*s, .2, .32), (.2*s, .0, .28)], .022, "dark" if s > 0 else "accent"); cable(b, [(.06*s, .3, .3), (.12*s, .04, .4), (.05*s, -.2, .38)], .016, "dark")
    c.sculpt("Hips", "body", b, .0065, 5600)
    h = Sculpt("main"); h.add(blob((0, .08, -.04), (.145, .14, .17))); h.add(limb((0, .04, -.14), (0, -.0, -.28), .1, .068), k=.05); h.add(limb((0, -.06, -.1), (0, -.1, -.25), .06, .042), "belly", k=.015); h.carve(blob((0, -.045, -.25), (.07, .022, .1)), k=.008, slot="pupil")
    for s in (1., -1.): h.add(tip((.024*s, -.025, -.315), (.026*s, -.15, -.33), .022), "claw", k=.004); h.add(tip((.02*s, -.095, -.28), (.022*s, -.01, -.315), .016), "claw", k=.004); [h.add(tip(((.045 + .006*k)*s, -.03, -.27 + .04*k), ((.047 + .006*k)*s, -.08, -.275 + .04*k), .012), "claw", k=.003) for k in range(3)]
    h.carve(blob((.085, .15, -.02), (.11, .1, .12)), k=.008, slot="dark"); h.add(blob((.07, .14, -.02), (.085, .085, .1)), "glow", k=.003); h.add(torus((.07, .135, -.02), .1, .016, (0, 0, -42)), "metal", k=.005)                     # the window in its skull
    for k in range(3): q = -40 + 40*k; h.add(limb((.135, .075, -.02 + .09*math.sin(math.radians(q))), (.04, .235, -.02 + .09*math.sin(math.radians(q))), .009), "metal", k=.003)
    h.carve(ball((.1, .075, -.16), .042), k=.01, slot="pupil", sym=True); h.add(blob((-.09, .125, -.16), (.06, .022, .05), (12, 12, -20)), k=.015); h.add(torus((.1, .075, -.172), .046, .012, (80, -30, 0)), "metal", k=.004)
    E = [(-.07, .17, .02), (-.14, .4, .08), (-.16, .62, .2), (-.12, .74, .34)]; h.add(ribbon([V(p) for p in E], (.045, .07, .06, .008), (-.35, .1, -1), .026), k=.02); h.paint(ribbon([V(p) + V((.01, 0, -.02)) for p in E], (.02, .042, .035, .004), (-.35, .1, -1), .03), "belly"); h.carve(ball((-.2, .56, .16), .032), k=.006)
    E = [(.08, .19, .04), (.15, .36, .1), (.19, .46, .2)]; h.add(ribbon([V(p) for p in E], (.045, .065, .05), (.35, .1, -1), .026), k=.02); h.add(cyl((.185, .45, .19), (.2, .5, .24), .052, .01), "metal", k=.006); cable(h, [(.2, .5, .24), (.2, .58, .36), (.12, .42, .42), (.06, .2, .2)], .016, "accent")         # a docked ear, wired back in
    stitches(h, [(-.02, .22, -.1), (-.05, .12, -.2), (-.03, .03, -.3)], .008, .03, (-.4, .4, -.8)); c.sculpt("Head", "head", h, .0045, 3700); eyes(c, "Head", [(.098, .075, -.162, .035)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); z = c.joint[f"Arm{i}"]["xform"][1]
        a.add(limb((0, .06, 0), (.03*s, -.22, .05), .07, .05)); a.add(limb((.03*s, -.22, .05), (.01*s, -z + .1, -.06), .05, .038), k=.02); a.add(cyl((.028*s, -.2, .045), (.02*s, -.36, .0), .066, .012), "metal", k=.006); a.add(torus((.022*s, -.28, .02), .068, .012, (14, 0, 0)), "glow" if s > 0 else "accent", k=.004)
        for k in range(3): x = .01*s + (k - 1)*.04; a.add(limb((.01*s, -z + .09, -.07), (x*1.2, -z + .05, -.15), .03, .025), k=.012); a.add(tip((x*1.2, -z + .055, -.15), (x*1.4, -z + .01, -.27), .022), "claw", k=.004)
        c.sculpt(f"Arm{i}", "arm", a, .0055, 850); c.bend(f"Arm{i}", a, .015, {f"Arm{i}": ((0, .04, 0), (.03*s, -.2, .05)), f"Fore{i}": ((.03*s, -.24, .045), (.01*s, -.46, -.05)), f"Paw{i}": ((.01*s, -.53, -.1), (.01*s, -.57, -.27))})
    t = Sculpt("main"); t.add(blob((0, .03, .04), (.07, .08, .09))); cable(t, [(0, .05, .08), (.03, .1, .24), (-.02, .02, .4), (.02, -.12, .5)], .022, "dark"); cable(t, [(.02, .03, .08), (-.04, .0, .24), (.03, -.12, .36)], .016, "accent"); t.add(cyl((.015, -.1, .485), (.03, -.18, .54), .032, .006), "metal", k=.005); t.add(ball((.032, -.19, .546), .02), "glow", k=.002)
    c.sculpt("Tail0", "tail", t, .005, 700); c.paint_hide(TONES["patient_nine"])


def specimen_zero(c):
    """The Crucible's boss: the first graft that lived, grown too big for the harness that keeps it alive. The emitter
    array stays a mesh of its own ("array*"): the fight hides it when it breaks."""
    c.detail = .84
    for i in range(2):
        s = side(c, f"Leg{i}"); g = _mech_leg(s, "metal"); g.ops = [o for o in g.ops[:-1]]
        g.add(blob((.02*s, -.12, .06), (.17, .2, .15)), "main", k=.02); stitches(g, [(.17*s, .02, .06), (.18*s, -.22, .1)], .012, .045, (s, 0, 0)); g.add(tip((0, -.43, -.18), (0, -.36, -.36), .06), "metal", k=.015); g.add(rbox((0, -.93, -.08), (.26, .05, .36), .04), "dark", k=.015)
        for k in range(3): g.add(tip(((k - 1)*.15, -.92, -.42), ((k - 1)*.17, -.97, -.6), .05), "metal", k=.01)
        g.carve(rbox((0, -1.09, 0), (.6, .1, .9), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .0085, 2500); c.bend(f"Leg{i}", g, .008, {f"Leg{i}": ((0, 0, 0), (0, -.42, -.06)), f"Shin{i}": ((0, -.46, -.04), (0, -.74, 0)), f"Foot{i}": ((0, -.87, .14), (0, -.88, -.4))})
    b = Sculpt("main")
    b.add(blob((0, .36, .05), (.5, .46, .42))); b.add(blob((0, .68, .18), (.46, .3, .34)), k=.1); b.add(blob((0, .28, -.2), (.34, .32, .27)), "belly", k=.07); b.add(blob((.34, .62, -.08), (.24, .24, .24)), k=.08); b.add(blob((-.36, .56, -.04), (.2, .2, .22)), k=.08)
    for (x, y, z, r) in ((.36, .84, .24, .16), (.18, .94, .2, .12), (-.3, .84, .3, .14), (.46, .4, .22, .13), (-.46, .3, .2, .12), (.02, .88, .38, .13)): b.add(ball((x, y, z), r), k=.06); b.add(ball((x*1.14, y + r*.5, z + r*.5), r*.4), "glow", k=.02)            # tumours, lit from inside
    for k in range(5): b.carve(limb((.14, .14 + .09*k, -.45 + .02*k), (.4, .2 + .09*k, -.26), .016), k=.025, sym=True, slot="dark")                                        # ribs
    stitches(b, [(.05, .72, -.3), (.2, .6, -.36), (.26, .4, -.38), (.2, .16, -.38), (.04, .04, -.36)], .016, .06, (0, 0, -1)); stitches(b, [(-.1, .9, .05), (-.2, .84, -.14), (-.3, .7, -.22)], .015, .055, (-.3, .9, -.3)); stitches(b, [(.3, .9, .0), (.1, .98, .24), (-.1, .92, .46)], .015, .055)
    for k in range(5): b.add(tip((0, .94 - .13*k, .36 + .05*k*(k < 3)), (0, 1.12 - .15*k, .58 + .05*k*(k < 3)), .075), "claw", k=.025)                                       # spine breaking the skin
    c.sculpt("Hips", "body", b, .0105, 5600)
    h = Sculpt("metal")                                                                   # the harness: bent, strained, half torn off
    h.add(rbox((0, -.15, 0), (.42, .16, .32), .07), "dark"); h.add(cyl((-.5, -.17, 0), (.5, -.17, 0), .13, .02), "metal", k=.01)
    for s in (1., -1.):
        chain(h, [(.5*s, -.1, .06), (.62*s, .3, .08), (.58*s, .72, .06), (.36*s, .96, .08)], [.06, .055, .055, .05], "metal", .02); h.add(rbox((.62*s, .36, .22), (.075, .2, .2), .05), "accent", k=.01)
        for k in range(4): h.carve(rbox((.71*s, .24 + .08*k, .22), (.05, .018, .14), 0.), k=.004, slot="glow" if k == 1 else "pupil")
        for k, y in enumerate((.08, .7)): chain(h, [(.6*s, y, .04), (.47*s, y + .01, -.28), (.27*s, y - .02, -.44)] if (s > 0 or k == 0) else [(.6*s, y, .04), (.54*s, y + .04, -.3), (.6*s, y + .12, -.5)], [.042, .038, .03], "metal", .012)        # ribs of the cage; one sprung open
        h.add(cyl((.36*s, .04, .4), (.36*s, .78, .46), .06, .012), "dark", k=.01); h.add(cyl((.36*s, .2, .414), (.36*s, .5, .437), .085, .015), "metal", k=.008); cable(h, [(.36*s, .8, .46), (.3*s, .98, .34), (.16*s, .98, .12)], .036, "dark"); cable(h, [(.3*s, -.02, .34), (.5*s, .06, .36), (.6*s, .24, .34)], .032, "accent"); cable(h, [(.2*s, .1, -.42), (.36*s, -.02, -.36), (.4*s, -.16, -.24)], .032, "dark")
    h.add(rbox((0, .36, .5), (.24, .28, .11), .05), "dark", k=.01); h.add(torus((0, .36, .62), .15, .032, (90, 0, 0)), "accent", k=.006); h.carve(cyl((0, .36, .9), (0, .36, .58), .11, .008), k=.006, slot="glow"); h.add(limb((-.6, .3, .3), (.6, .3, .3), .035), "metal", k=.01)
    h.add(cyl((0, .4, -.36), (0, .4, -.5), .23, .03), "metal", k=.01); h.add(torus((0, .4, -.5), .2, .034, (90, 0, 0)), "accent", k=.006); h.carve(cyl((0, .4, -.9), (0, .4, -.44), .155, .01), k=.006, slot="pupil"); bolts(h, (0, .4, -.53), (1, 0, 0), (0, 1, 0), .2, 8, .022)
    for k in range(4): q = 90*k + 45; h.add(limb((sn(q)*.17, .4 + cs(q)*.17, -.52), (sn(q)*.07, .4 + cs(q)*.07, -.56), .017), "metal", k=.005)
    vine(h, [(.56, -.1, -.1), (.64, .16, -.06), (.62, .42, -.06), (.56, .68, -.04)], .022, 1, (1, 0, -.4)); c.sculpt("Hips", "harness", h, .009, 6200, max_cell=.016); c.balls("Hips", "core", [((0, .4, -.46), (.125, .125, .06), "glow")], 14)
    ar = Sculpt("dark")                                                                   # the emitter array: two banks of three on the shoulders
    for s in (1., -1.):
        ar.add(rbox((.48*s, .98, .14), (.2, .075, .22), .05), "metal"); ar.add(rbox((.48*s, 1.05, .2), (.18, .05, .14), .03), "accent", k=.008); ar.slot = "metal"
        for j in range(3):
            x = (.35 + j*.13)*s; ar.add(cyl((x, 1.07, .12), (x, 1.2, -.22), .052, .01), "dark", k=.006); ar.add(cyl((x, 1.17, -.14), (x, 1.235, -.31), .036, .006), "metal", k=.004); ar.add(torus((x, 1.2, -.22), .052, .014, (69, 0, 0)), "accent", k=.003); ar.add(torus((x, 1.235, -.31), .04, .014, (69, 0, 0)), "metal", k=.003); ar.carve(cyl((x, 1.222, -.275), (x, 1.3, -.48), .027, .003), k=.003, slot="glow")
        cable(ar, [(.4*s, 1.08, .3), (.3*s, 1.12, .42), (.22*s, .96, .4)], .026, "dark"); ar.add(tip((.64*s, 1.02, .14), (.82*s, 1.14, .24), .06), "metal", k=.012)
    ar.slot = "main"; c.sculpt("Hips", "array", ar, .0075, 3000)
    hd = Sculpt("main")
    hd.add(torus((0, -.04, .06), .21, .055, (-14, 0, 0)), "metal"); hd.add(limb((0, -.1, .1), (0, .06, -.06), .17, .16), k=.02); hd.add(blob((0, .1, -.12), (.2, .18, .25)), k=.05); hd.add(limb((0, .05, -.26), (0, .02, -.42), .13, .095), k=.05); bolts(hd, (0, -.02, .05), (1, 0, 0), (0, .24, .97), .235, 8, .02, "accent")
    hd.add(blob((0, -.09, -.24), (.15, .06, .2), (12, 0, 0)), "belly", k=.015); hd.carve(blob((0, -.035, -.38), (.12, .03, .14), (8, 0, 0)), k=.008, slot="pupil")
    for s in (1., -1.): chain(hd, [(.12*s, -.08, -.14), (.17*s, -.1, -.3), (.07*s, -.12, -.44)], [.028, .026, .02], "metal", .008); hd.add(blob((.11*s, .2, -.27), (.095, .035, .08), (14, -14*s, 22*s)), "dark", k=.02); hd.add(tip((.13*s, .22, -.1), (.3*s, .4, .06), .06), "claw", k=.02); hd.add(tip((.17*s, .1, -.02), (.34*s, .14, .14), .05), "claw", k=.02)          # wired jaw, horns
    for k in range(9): x = (k - 4)*.027; z = -.47 + abs(x)*.55; hd.add(tip((x, -.015, z), (x*1.05, -.085 - .03*(k % 2), z - .015), .016), "claw", k=.003); hd.add(tip((x, -.085, z + .02), (x, -.02, z + .0), .014), "metal" if k % 3 == 0 else "claw", k=.003)
    hd.carve(ball((.025, .075, -.505), .018), k=.006, slot="pupil", sym=True); hd.carve(ball((.105, .145, -.315), .05), k=.01, slot="pupil", sym=True); hd.add(rbox((-.05, .265, -.1), (.1, .025, .12), .02, (-6, 0, 14)), "metal", k=.008); hd.add(ball((-.06, .3, -.1), .045), "glow", k=.005); cable(hd, [(-.06, .3, -.06), (-.14, .36, .12), (-.1, .16, .22)], .02, "accent"); stitches(hd, [(.04, .28, .02), (.06, .24, -.2), (.03, .13, -.38)], .01, .035)
    c.sculpt("Head", "head", hd, .0065, 3400); eyes(c, "Head", [(.103, .145, -.315, .04), (.15, .09, -.27, .02)])
    a = Sculpt("main")                                                                    # the claw it grew
    a.add(blob((0, -.04, 0), (.2, .22, .2))); chain(a, [(0, -.05, 0), (.1, -.36, .04), (.05, -.66, -.1)], [.17, .13, .115], k=.04); a.add(cyl((.085, -.28, .03), (.095, -.4, .03), .165, .02), "metal", k=.01); bolts(a, (.09, -.34, .03), (1, 0, 0), (0, 0, 1), .168, 6, .022, "accent"); stitches(a, [(.12, .04, -.14), (.17, -.22, -.1)], .013, .05, (.6, 0, -.8))
    a.add(blob((.05, -.74, -.14), (.15, .11, .14)), k=.03); a.add(ball((.16, -.1, .1), .075), "main", k=.03); a.add(ball((.2, -.08, .14), .035), "glow", k=.012)
    for k in range(4): x = .05 + (k - 1.5)*.085; q = V((x + (k - 1.5)*.03, -.88, -.28)); chain(a, [(x, -.76, -.18), tup(q)], [.055, .045], "main", .015); a.add(tip(tup(q), tup(q + V(((k - 1.5)*.02, -.22, -.12))), .045), "claw", k=.01)
    a.add(tip((.13, -.4, .12), (.2, -.36, .34), .06), "claw", k=.02); c.sculpt("Arm0", "claw", a, .0075, 2900)
    f = Sculpt("dark"); f.add(cyl((-.12, 0, 0), (.1, 0, 0), .17, .03), "metal"); f.add(limb((0, 0, 0), (0, -.4, -.06), .13, .12), k=.01); f.add(rbox((-.04, -.16, -.02), (.14, .15, .15), .05), "metal", k=.01); f.slot = "dark"
    f.add(cyl((-.11, -.42, -.06), (.11, -.42, -.06), .125, .02), "metal", k=.01); f.add(rbox((0, -.68, -.1), (.22, .18, .22), .08), "metal", k=.015); f.add(torus((0, -.52, -.08), .19, .036), "accent", k=.008); f.add(cyl((0, -.84, -.1), (0, -.95, -.1), .19, .03), "dark", k=.01)
    for k in range(4): q = 90*k + 45; f.add(tip((sn(q)*.12, -.92, -.1 + cs(q)*.12), (sn(q)*.14, -1.06, -.1 + cs(q)*.14), .055), "metal", k=.008); f.add(ball((sn(q)*.25, -.68, -.1 + cs(q)*.25), .028), "accent", k=.004)
    for e in (1., -1.): f.add(cyl((.15*e, -.12, .1), (.17*e, -.6, .08), .035, .008), "metal", k=.008)
    for y in (-.62, -.74): f.carve(rbox((0, y, -.33), (.12, .02, .04), 0.), k=.004, slot="glow")
    cable(f, [(0, .06, .14), (-.1, -.2, .22), (-.04, -.5, .14)], .032, "accent"); c.sculpt("Arm1", "ram", f, .0085, 2000); c.paint_hide(TONES["specimen_zero"])
