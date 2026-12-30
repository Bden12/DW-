"""Region 2's monsters, redrawn (step 325): Gloomtoad, Brood Frog, Leechling, Rootstalker, Sporewing, Hollowstump,
Bogmarshal, Thornwarden, Gloam Matriarch. Theme: things the bog buried and the rot woke up.

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space).
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus
from monsters import BONE, CLOTH, SHELL, chain, side, splay_bend
from monsters_wild import V, cs, eyes, feather, sn, tup

BARK = (24, 5, 24)
SKIN = (8, 8, 8)
TOAD = {"main": ((.36, .38, .28), SKIN), "belly": ((.58, .52, .42), SKIN), "dark": ((.42, .4, .34), (12, 12, 12)),
        "accent": ((.5, .44, .36), (14, 8, 14)), "claw": BONE}
WOOD = {"main": ((.4, .34, .28), BARK), "belly": ((.5, .46, .36), BARK), "dark": ((.42, .38, .32), BARK),
        "accent": ((.4, .44, .28), (14, 14, 14)), "claw": BONE}
TONES = {
    "gloomtoad": TOAD, "brood_frog": TOAD, "gloam_matriarch": TOAD, "rootstalker": WOOD, "thornwarden": WOOD,
    "leechling": {"main": ((.42, .34, .4), SKIN), "belly": ((.6, .48, .46), SKIN), "dark": ((.45, .4, .44), SKIN), "claw": BONE},
    "sporewing": {"main": ((.46, .42, .48), (30, 12, 12)), "belly": ((.6, .54, .5), (20, 8, 20)), "dark": ((.46, .42, .46), (30, 12, 12)),
                  "accent": ((.46, .36, .38), (10, 10, 10)), "claw": BONE},
    "hollowstump": {**WOOD, "belly": ((.6, .5, .44), SKIN)},
    "bogmarshal": {"main": ((.4, .4, .32), SKIN), "belly": ((.5, .44, .36), (14, 14, 14)), "dark": ((.42, .4, .3), CLOTH),
                   "accent": ((.46, .36, .3), (10, 10, 10)), "metal": ((.42, .36, .3), (14, 14, 14)), "claw": BONE},
}


def jit(i, k=0):
    return math.sin(i*12.9898 + k*78.233)*43758.5453 % 1.


def shroom(s, at, r, h, n=(0, 1, 0), cap="accent"):
    """A little toadstool: stalk, domed cap, gills under the rim."""
    at, n = V(at, float), V(n, float); n /= np.linalg.norm(n); q = at + n*h
    s.add(limb(tup(at - n*.02), tup(q), r*.3, r*.24), "belly", k=.01)
    s.add(tip(tup(q - n*r*.15), tup(q + n*r*.75), r), cap, k=.006)
    s.add(torus(tup(q - n*r*.12), r*.8, r*.2, (0, 0, 0)), cap, k=.02) if abs(n[1]) > .9 else None


def shelf(s, at, d, r, slot="accent"):
    """A bracket fungus standing out of a trunk along the flat direction d."""
    at, d = V(at, float), V(d, float); yaw = math.degrees(math.atan2(d[0], d[2]))
    s.add(blob(tup(at + d*r*.4), (r, r*.26, r*.8), (-8, yaw, 0)), slot, k=.012)
    s.add(blob(tup(at + d*r*.4 - V((0, r*.2, 0))), (r*.86, r*.12, r*.68), (-8, yaw, 0)), "belly", k=.01)


def drip(s, at, L, r=.02, slot="dark", out=(0, 0, 0)):
    """Hanging moss or root, tapering."""
    at, out = V(at, float), V(out, float)
    s.add(ribbon([at, at + out*.5 - V((0, L*.45, 0)), at + out - V((0, L, 0))], (r, r*1.2, .005), (out + V((.01, 0, .02)))*1., .01), slot, k=.006)


def warts(s, n, c, R, seed, y0=.2, r=.03, glow=5):
    """Warts scattered over the upper half of an ellipsoid; every `glow`th one is a swollen, lit pustule."""
    for j in range(n):
        a = jit(j, seed)*360; h = y0 + jit(j, seed + 1)*(.97 - y0); w = math.sqrt(max(0, 1 - h*h))
        p = V(c) + V((sn(a)*w*R[0], h*R[1], cs(a)*w*R[2])); q = r*(.6 + jit(j, seed + 2)*.9)
        s.add(ball(tup(p), q), "dark" if j % 2 else "main", k=.02)
        if glow and j % glow == 0:
            m = V((sn(a)*w/R[0], h/R[1], cs(a)*w/R[2])); m /= np.linalg.norm(m); s.add(ball(tup(p + m*q*.7), q*.72), "glow", k=.006)


def toad_leg(c, i, big=1., thorn=True):
    s = side(c, f"Leg{i}"); g = Sculpt("main")
    g.add(blob((.04*s, .0, .02), (.25*big, .31, .36))); g.add(blob((.1*s, .07, .17), (.16, .2, .2)), k=.09)
    g.bone = f"Shin{i}"      # bones for Creature.bend (step 612); a leg nobody bends ignores them
    g.add(limb((.1*s, -.08, -.04), (.17*s, -.35, -.28), .125, .075), k=.06); g.add(limb((.2*s, -.1, -.1), (.21*s, -.35, -.3), .035, .025), k=.03)
    for k in range(3): g.carve(limb((.2*s, .22 - .11*k, -.14 + .03*k), (.29*s, .14 - .12*k, .18), .012), k=.03)       # skin folds
    g.bone = f"Foot{i}"
    g.add(blob((.17*s, -.44, -.36), (.14, .05, .2)), k=.04)
    for k in range(3):
        x = (.17 + (k - 1)*.115)*s; e = V((x, -.455, -.6 - .05*(k == 1)))
        chain(g, [(.17*s, -.44, -.42), tup(e)], [.045, .034], k=.02); g.add(ball(tup(e), .042), "dark", k=.014); g.add(tip(tup(e), tup(e + V(((k - 1)*.03*s, -.03, -.15))), .032), "claw", k=.005)
        if k < 2: g.add(ribbon([(.17*s, -.46, -.4), ((.17 + (k - .5)*.1)*s, -.47, -.52)], (.03, .05), (0, 1, 0), .012), "belly", k=.01)     # webbing
    g.bone = None
    for j in range(9):
        a = 200*jit(j, i + 3) - 20; h = jit(j, i + 9); g.add(ball(((.05 + cs(a)*.24*big)*s, -.1 + h*.34, .02 + sn(a)*.34), .022 + .026*jit(j, 5)), "dark" if j % 2 else "main", k=.016)
    if thorn:
        for k in range(3): g.add(tip(((.2 + .03*k)*s, .24 - .06*k, .08 + .1*k), ((.33 + .03*k)*s, .34 - .07*k, .2 + .12*k), .045), "accent", k=.02)
    g.carve(rbox((0, -.6, 0), (.7, .1, 1.), 0.), k=.008)
    return g


def toad_hand(c, i, a):
    """The bends of a toad's front leg: elbow and wrist (step 624)."""
    s = side(c, f"Arm{i}")
    c.bend(f"Arm{i}", a, .03, {f"Arm{i}": ((0, 0, 0), (.02*s, -.29, 0)), f"Fore{i}": ((.02*s, -.33, 0), (0, -.53, -.12)), f"Paw{i}": ((0, -.62, -.2), (0, -.62, -.6))})


def toad_arm(s, w=1.):
    a = Sculpt("main")
    a.add(blob((0, -.04, 0), (.18*w, .19, .18*w))); a.add(limb((0, 0, 0), (.02*s, -.31, .0), .15*w, .115*w), k=.05); a.add(limb((.02*s, -.31, .0), (0, -.57, -.15), .12*w, .088*w), k=.04)
    a.add(tip((.07*s, -.3, .05), (.13*s, -.26, .22), .06), "accent", k=.02)
    for y in (-.4, -.47): a.carve(torus((.01*s, y, -.06), .115*w, .009, (25, 0, 0)), k=.02)
    a.add(blob((0, -.62, -.2), (.15, .055, .15)), k=.04)
    for j in range(5): a.add(ball(((.11 - .03*(j % 2))*s, -.06 - .1*j, -.08 + .05*(j % 3)), .022 + .012*jit(j, 8)), "dark", k=.014)
    for k in range(4):
        x = (k - 1.5)*.088*s; m = V((x*1.1, -.625, -.34)); e = V((x*1.5, -.645, -.44 + .03*abs(k - 1.5)))
        chain(a, [(x*.5, -.62, -.25), tup(m), tup(e)], [.04, .038, .03], k=.015); a.add(ball(tup(m), .036), "dark", k=.012); a.add(tip(tup(e), tup(e + V((x*.3, -.03, -.16))), .029), "claw", k=.005)
    return a


def gloomtoad(c):
    """A grave toad: it sat so long in the bog that headstones, moss and toadstools grew into its back."""
    c.detail = 1.2
    for i in range(2): g = toad_leg(c, i); c.sculpt(f"Leg{i}", "leg", g, .009, 1900, spikes=("accent",)); c.bend(f"Leg{i}", g)
    b = Sculpt("main")
    b.add(blob((0, .16, .03), (.68, .45, .62))); b.add(blob((0, .38, -.24), (.52, .3, .36)), k=.12); b.add(blob((0, -.1, -.1), (.55, .3, .46)), "belly", k=.1)
    for s in (1., -1.):
        b.add(blob((.55*s, .05, .06), (.2, .18, .4), (0, 0, 20*s)), k=.08)
        for k in range(3): b.carve(limb(((.5 + .03*k)*s, .3 - .13*k, -.3), ((.64 - .02*k)*s, .22 - .13*k, .25), .014), k=.035)
    for k in range(5): b.carve(limb((-.36, -.06 - .06*k, -.5 + .05*k), (.36, -.06 - .06*k, -.5 + .05*k), .012), k=.03)
    warts(b, 30, (0, .16, .03), (.68, .45, .62), 5, .25, .04)
    g = Sculpt("accent")
    for (x, y, z, h, w, rx, rz) in ((.2, .56, .2, .3, .13, 22, -14), (-.28, .5, .02, .24, .11, 8, 20), (-.05, .5, .42, .2, .1, 38, 8)):      # sunken headstones
        g.add(rbox((x, y + h*.35, z + .04), (w, h*.5, .04), .02, (rx, 10*rz/abs(rz), rz)), "accent", k=.02); o = V((x - sn(rz)*h*.8, y + h*.85, z + .04 + sn(rx)*h*.5))
        g.add(blob(tup(o), (w, w*.75, .042), (rx, 0, rz)), "accent", k=.012); g.carve(limb(tup(o + V((-w*.5, .0, -.045))), tup(o + V((w*.4, -.12, -.06))), .009), k=.006, slot="dark")
    c.sculpt("Hips", "stones", g, .006, 1000, max_cell=.012)
    for (x, z, rr) in ((.42, -.12, .18), (-.4, .26, .2), (.06, -.26, .2), (.3, .42, .16)):  # moss mats
        y = .16 + .45*math.sqrt(max(.05, 1 - (x/.68)**2 - ((z - .03)/.62)**2)); b.add(fur(blob((x, y, z), (rr, .07, rr*.9), (z*30, 0, -x*55)), .03, .03), "dark", k=.03)
        for m in range(4): a = 90*m + 40*x; drip(b, (x + sn(a)*rr*.8, y - .02, z + cs(a)*rr*.7), .12 + .06*(m % 2), .03, "dark", (sn(a)*.07, 0, cs(a)*.07))
    for (x, y, z, r) in ((.4, .52, .12, .08), (.49, .44, .2, .055), (-.12, .62, -.1, .07), (-.2, .6, -.18, .05), (.02, .63, .02, .045)): shroom(b, (x, y, z), r, .09 + r*.5, (x*.5, 1, z*.3))
    c.sculpt("Hips", "body", b, .01, 5600, spikes=("accent",))
    h = Sculpt("main")
    h.add(blob((0, .02, -.04), (.47, .24, .36))); h.add(blob((0, -.17, -.02), (.41, .15, .33)), "belly", k=.05); h.add(blob((0, -.13, -.27), (.38, .075, .13)), k=.05)
    h.add(ball((.27, .25, -.07), .125), k=.05, sym=True); h.add(blob((.27, .325, -.14), (.15, .05, .13), (24, -10, 22)), "dark", k=.02, sym=True)      # hooded lids
    h.carve(blob((0, -.055, -.36), (.4, .05, .15)), k=.015, slot="pupil"); h.add(limb((-.4, .0, -.31), (0, .015, -.405), .03), k=.02); h.add(limb((.4, .0, -.31), (0, .015, -.405), .03), k=.02)
    for k in range(13):                                                                   # needle teeth, uneven
        x = (k - 6)*.058; z = -.385 + abs(x)*.22; h.add(tip((x, -.015, z), (x*1.02, -.1 - .035*(k % 3), z - .012), .019), "claw", k=.003)
        if k % 2: h.add(tip((x, -.115, z + .02), (x, -.03 - .02*(k % 3), z), .017), "claw", k=.003)
    for k in range(4): h.carve(limb((-.33, -.2 - .03*k, -.24 + .07*k), (.33, -.2 - .03*k, -.24 + .07*k), .012), k=.03)         # throat pleats
    h.carve(ball((.06, .1, -.39), .022), k=.012, slot="pupil", sym=True); h.add(torus((.4, .08, .02), .065, .016, (0, 0, 80)), "dark", k=.012, sym=True)
    for j in range(12): a = 260*jit(j, 2) - 130; h.add(ball((sn(a)*.38, .13 + .07*jit(j, 3), -.04 - cs(a)*.22), .018 + .02*jit(j, 4)), "dark" if j % 2 else "main", k=.015)
    for k in range(3): h.add(tip(((k - 1)*.1, .22, .04), ((k - 1)*.13, .36, .2), .045), "accent", k=.02)
    for s in (1., -1.):
        for k in range(3): drip(h, ((.12 + .1*k)*s, -.24, -.26 + .03*k), .14 + .05*(k % 2), .02, "dark", (0, 0, -.02))            # weed off the chin
    h.carve(blob((.28, .255, -.17), (.085, .055, .07), (0, 0, 14)), k=.012, slot="pupil", sym=True)
    c.sculpt("Head", "head", h, .007, 3700, spikes=("accent",))
    eyes(c, "Head", [(.28, .25, -.145, .066)], (.6, .2))
    for i in range(2): c.sculpt(f"Arm{i}", "arm", (a := toad_arm(side(c, f"Arm{i}"))), .008, 1800, spikes=("accent",)); toad_hand(c, i, a)
    c.paint_hide(TONES["gloomtoad"])


def brood_frog(c):
    """The Matriarch's spawn: half tadpole still, a swollen head too big for its legs, belly lit by the venom in it."""
    c.detail = 1.0
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(limb((-.14*s, .02, .05), (.16*s, .1, .2), .13, .1)); g.add(limb((.16*s, .1, .2), (.2*s, -.3, -.06), .085, .055), k=.04); g.add(limb((.2*s, -.3, -.06), (.2*s, -.45, -.2), .05, .05), k=.03)
        for k in range(3): e = V(((.2 + (k - 1)*.13)*s, -.465, -.5)); g.add(limb((.2*s, -.45, -.2), tup(e), .04, .025), k=.02); g.add(ball(tup(e), .05), "dark", k=.012)
        g.carve(rbox((0, -.6, 0), (.7, .1, 1.), 0.), k=.008); c.sculpt(f"Leg{i}", "leg", g, .01, 900)
    b = Sculpt("main")
    b.add(blob((0, .1, .02), (.46, .36, .5))); b.add(blob((0, -.06, -.06), (.42, .28, .42)), "belly", k=.06); b.add(tip((0, .12, .35), (0, .2, 1.), .17), "main", k=.08)
    for k in range(6): b.add(tip((0, .4 - .05*k*(k > 2), -.2 + .14*k), (0, .56 - .07*k*(k > 2), -.08 + .16*k), .055), "accent", k=.02)
    for s in (1., -1.):
        for k in range(4): b.add(ball(((.4 - .03*k)*s, -.02 - .07*(k % 2), -.22 + .14*k), .045), "glow", k=.012)
    warts(b, 10, (0, .1, .02), (.46, .36, .5), 61, .4, .035, 0); c.sculpt("Hips", "body", b, .01, 2100, spikes=("accent",))
    h = Sculpt("main")
    h.add(blob((0, .04, .02), (.5, .3, .42))); h.add(blob((0, -.15, .0), (.42, .14, .36)), "belly", k=.05); h.add(ball((.32, .24, -.12), .15), k=.05, sym=True)
    h.carve(blob((0, -.06, -.36), (.4, .045, .14)), k=.015, slot="pupil")
    for k in range(9): x = (k - 4)*.08; h.add(tip((x, -.02, -.37 + abs(x)*.25), (x, -.11 - .02*(k % 2), -.385 + abs(x)*.25), .024), "claw", k=.004)
    for s in (1., -1.):
        for k in range(3): chain(h, [(.44*s, .0 + .06*k, .12), ((.62 + .03*k)*s, .04 + .12*k, .26), ((.68 + .02*k)*s, .0 + .16*k, .42)], [.035, .028, .008], "accent", .012)     # tadpole gills
    h.add(blob((.33, .345, -.16), (.17, .05, .15), (22, -8, 20)), "dark", k=.02, sym=True); h.carve(ball((.34, .25, -.2), .095), k=.012, slot="pupil", sym=True); c.sculpt("Head", "head", h, .008, 2000)
    eyes(c, "Head", [(.34, .25, -.185, .085)], (.6, .22))
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); chain(a, [(-.14*s, .04, .0), (.07*s, -.26, .04), (0, -.6, -.1)], [.09, .07, .055], k=.03)
        for k in range(3): e = V(((k - 1)*.11, -.64, -.3)); a.add(limb((0, -.61, -.12), tup(e), .035, .024), k=.02); a.add(ball(tup(e), .045), "dark", k=.01)
        c.sculpt(f"Arm{i}", "arm", a, .009, 600)
    c.paint_hide(TONES["brood_frog"])


def leechling(c):
    """A bog leech: glistening rings, a bristled back, and a mouth that is nothing but teeth going inwards."""
    c.bend_along("Hips", [("Hips", (0, 0, -.08)), ("Rump", (0, 0, .12))])
    c.detail = .85
    b = Sculpt("main")
    b.add(blob((0, .0, .0), (.15, .13, .32))); b.paint(blob((0, -.09, 0), (.12, .06, .3)), "belly")
    for k in range(7):
        z = -.24 + .08*k; r = math.sqrt(max(.1, 1 - (z/.33)**2)); b.add(torus((0, 0, z), .112*r + .008, .031, (90, 0, 0)), "main" if k % 2 else "dark", k=.014)
        for s in (1., -1.):
            b.add(tip((.07*s*r, .09*r, z), (.12*s*r, .21*r, z + .075), .022), "dark", k=.008)
            if k % 2: b.add(ball((.135*s*r, .03, z), .019), "glow", k=.005)
            b.add(tip((.11*s*r, -.07*r, z), (.2*s*r, -.16, z - .02), .023), "claw", k=.008)     # grappling hooks for feet
    c.sculpt("Hips", "body", b, .0055, 3000, spikes=("dark",))
    h = Sculpt("main")
    h.add(limb((0, .0, .05), (0, .005, -.08), .115, .12)); h.add(torus((0, .0, -.13), .088, .036, (84, 0, 0)), "belly", k=.018)
    h.carve(tip((0, .0, -.2), (0, .0, .06), .082), k=.01, slot="pupil")
    for ring in range(2):
        for k in range(10 - 3*ring): a = 360*k/(10 - 3*ring) + 18*ring; R = .082 - .022*ring; z = -.15 + .05*ring; h.add(tip((sn(a)*R, cs(a)*R, z), (sn(a)*(R - .048), cs(a)*(R - .048), z - .02 + .02*ring), .016), "claw", k=.003)
    for a in (-60, -20, 20, 60): h.add(tip((sn(a)*.1, cs(a)*.1, -.05), (sn(a)*.17, cs(a)*.18, .05), .028), "dark", k=.01)
    for s in (1., -1.): chain(h, [(.09*s, -.06, -.12), (.15*s, -.09, -.19), (.14*s, -.05, -.25)], [.018, .014, .005], "dark", .006)
    c.sculpt("Head", "head", h, .0045, 1800, spikes=("dark",)); c.balls("Head", "throat", [((0, 0, -.055), (.045, .045, .02), "glow")], 8)
    eyes(c, "Head", [(.085, .075, -.085, .021), (.05, .108, -.065, .015)])
    t = Sculpt("main"); t.add(tip((0, 0, -.06), (0, .0, .36), .105))
    for k in range(3): t.add(torus((0, 0, .02 + .08*k), .078 - .016*k, .024, (90, 0, 0)), "dark" if k % 2 == 0 else "main", k=.012); t.add(tip((0, .07 - .015*k, .02 + .08*k), (0, .17 - .03*k, .09 + .08*k), .02), "dark", k=.008)
    c.sculpt("Tail0", "tail", t, .005, 850, spikes=("dark",))
    q = Sculpt("main"); q.add(limb((0, 0, -.05), (0, .0, .12), .052, .022)); q.add(torus((0, .0, .04), .04, .016, (90, 0, 0)), "dark", k=.01)
    for s in (1., -1.): q.add(tip((0, 0, .1), (.07*s, .01, .24), .022), "dark", k=.01)
    c.sculpt("Tail1", "tail", q, .005, 450); c.paint_hide(TONES["leechling"])


def roots(s, pts, rs, n=3, R=.04, tw=70, k=.012, slots=("main", "dark")):
    """A limb braided from n roots that wind round the line pts; rs = the braid's radius at each point."""
    P = [V(p, float) for p in pts]; F = []
    for i in range(len(P) - 1):
        for t in (0, .5): F.append((P[i]*(1 - t) + P[i + 1]*t, rs[i]*(1 - t) + rs[i + 1]*t))
    F.append((P[-1], rs[-1])); u = P[-1] - P[0]; u /= np.linalg.norm(u); a = np.cross(u, (0, 0, 1.) if abs(u[2]) < .9 else (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(u, a)
    for j in range(n):
        q = [(p + (a*cs(360*j/n + tw*m) + b*sn(360*j/n + tw*m))*r*.55, r*(.62 if n < 4 else .5)) for m, (p, r) in enumerate(F)]
        chain(s, [tup(x) for x, _ in q], [r for _, r in q], slots[j % len(slots)], k)


def stalker_bends(c, i, leg=None, arm=None):
    """The knee, ankle and elbow of a stalker's braided limbs (step 611), where their lines bend (ModelLibrary._r_rootstalker)."""
    s = side(c, f"Leg{i}")
    if leg: c.bend(f"Leg{i}", leg, .03, {f"Leg{i}": ((-.02*s, .06, 0), (.07*s, -.22, -.09)), f"Shin{i}": ((.07*s, -.22, -.09), (0, -.42, .06)), f"Foot{i}": ((0, -.42, .06), (.02*s, -.6, -.05))})
    if arm: c.bend(f"Arm{i}", arm, .03, {f"Arm{i}": ((0, .03, 0), (.11*s, -.4, -.05)), f"Fore{i}": ((.1*s, -.42, -.07), (.08*s, -.95, -.4))})


def rootstalker(c):
    """Something buried under the tree got up and took the roots with it: a skull in a hood of bark, a ribcage of root."""
    c.detail = 1.12
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        roots(g, [(-.02*s, .06, 0), (.07*s, -.22, -.09), (.0, -.42, .06), (.02*s, -.55, .0)], [.14, .115, .085, .1], 4)
        g.add(blob((.07*s, -.2, -.17), (.075, .1, .05), (-15, 0, 0)), "accent", k=.012)
        for k in range(4): a = -60 + 40*k; d = V((sn(a)*s, 0, -cs(a))); chain(g, [(.02*s, -.5, 0), tup(d*.14 + V((.02*s, -.54, 0))), tup(d*.27 + V((.02*s, -.6, 0)))], [.06, .045, .016], "dark", .02)
        chain(g, [(.02*s, -.5, .02), (.04*s, -.56, .16), (.0, -.6, .25)], [.055, .04, .014], "dark", .02); g.carve(rbox((0, -.72, 0), (.6, .1, .6), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .006, 1500); stalker_bends(c, i, leg=g)
    b = Sculpt("main")
    roots(b, [(0, -.06, .04), (0, .2, .07), (0, .48, -.02)], [.17, .12, .16], 4, tw=60)         # spine of root
    for k in range(5):                                                                    # ribs curving round an empty chest
        y = .14 + .1*k; w = (.2, .25, .28, .28, .24)[k]
        for s in (1., -1.): chain(b, [(.05*s, y + .05, .12), (w*s, y + .03, .04), (w*.96*s, y - .02, -.16), (w*.4*s, y - .05, -.27)], [.044, .04, .034, .014], "dark" if k % 2 else "main", .012)
    for s in (1., -1.): roots(b, [(0, .58, .08), (.2*s, .56, .0), (.4*s, .44, -.14)], [.14, .13, .1], 3)
    b.add(blob((0, .58, .1), (.22, .13, .16)), "accent", k=.04)                              # moss hump
    for j in range(8): x = (j - 3.5)*.09; drip(b, (x, .55 - abs(x)*.25, .18 - abs(x)*.15), .26 + .12*(j % 3), .034, "accent", (x*.2, 0, .1))
    for j in range(6):                                                                    # broken root crown off the back
        x = (j - 2.5)*.11; m = V((x*1.7, .86 + .05*(j % 2), .3)); e = V((x*2.7, .98 + .12*((j*2) % 3), .46 + .08*(j % 2))); chain(b, [(x, .55, .12), tup(m)], [.055, .042], "dark", .02); b.add(tip(tup(m - V((0, .02, .01))), tup(e), .044), "dark", k=.015)
        b.add(tip(tup(m), tup(m + V((x*.2 + .05*(-1)**j, .04, .18))), .032), "dark", k=.01)
    shelf(b, (.24, .3, .12), (.8, 0, .6), .11, "belly"); shelf(b, (.2, .18, .14), (.7, 0, .7), .08, "belly"); shelf(b, (-.22, .42, .13), (-.7, 0, .7), .1, "belly")
    for k in range(5): drip(b, ((k - 2)*.08, -.06, -.08 + .06*(k % 2)), .2 + .05*(k % 3), .035, "dark", (0, 0, -.02))
    c.sculpt("Hips", "body", b, .0075, 6000, spikes=("dark",))
    c.balls("Hips", "heart", [((0, .32, -.06), (.085, .1, .075), "glow"), ((.05, .24, -.07), (.045, .05, .045), "glow")], 12)
    h = Sculpt("belly")                                                                    # the skull, stretched long
    h.add(blob((0, .08, -.06), (.17, .16, .19))); h.add(limb((0, .02, -.16), (0, -.04, -.33), .105, .07), k=.05); h.add(limb((0, -.14, -.05), (0, -.2, -.27), .08, .05), k=.015)
    h.carve(ball((.083, .075, -.22), .058), k=.012, slot="pupil", sym=True); h.carve(tip((.025, -.0, -.37), (.02, .05, -.34), .022), k=.005, slot="pupil", sym=True)
    h.add(blob((.08, .14, -.21), (.09, .03, .07), (14, -14, 18)), "main", k=.015, sym=True); h.carve(limb((.0, .24, -.1), (.05, .13, -.2), .007), k=.005, slot="dark")
    for k in range(5):
        for s in (1., -1.): x = (.018 + .016*k)*s; z = -.385 + .035*k; h.add(tip((x, -.075, z), (x, -.16 - .02*(k % 2), z), .015), "claw", k=.003); h.add(tip((x, -.2, z + .05), (x, -.125, z + .04), .013), "claw", k=.003)
    for j in range(9):                                                                    # hood of bark slabs
        a = -120 + 30*j; d = V((sn(a), 0, cs(a))); h.add(ribbon([d*.12 + V((0, .22, -.02)), d*.22 + V((0, .14, -.0)), d*.25 + V((0, -.06 - .05*(j % 2), .03))], (.05, .07, .02), d + V((0, .3, 0)), .024), "main" if j % 2 else "dark", k=.008)
    h.add(blob((0, .23, .0), (.15, .06, .15)), "accent", k=.025)
    for s in (1., -1.):
        chain(h, [(.1*s, .22, .02), (.2*s, .36, .06), (.2*s, .52, .0)], [.04, .03, .008], "dark", .015); chain(h, [(.2*s, .36, .06), (.32*s, .42, .12)], [.024, .007], "dark", .01); chain(h, [(.14*s, -.1, -.1), (.17*s, -.24, -.12), (.14*s, -.36, -.18)], [.022, .016, .004], "dark", .008)
    c.sculpt("Head", "head", h, .0055, 3000); eyes(c, "Head", [(.083, .075, -.205, .033)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); roots(a, [(0, .03, 0), (.12*s, -.2, .05), (.1*s, -.42, -.07), (.08*s, -.72, -.24)], [.12, .1, .085, .075], 4, tw=55)
        a.add(tip((.11*s, -.4, -.0), (.16*s, -.36, .18), .05), "dark", k=.02); a.add(blob((.06*s, -.04, .0), (.14, .06, .13), (0, 0, -30*s)), "accent", k=.02)
        for k in range(3): drip(a, (.1*s, -.12 - .16*k, .05 - .05*k), .2, .025, "accent", (0, 0, .05))
        a.add(blob((.08*s, -.76, -.27), (.08, .07, .07)), k=.02)
        for k in range(4): x = .08*s + (k - 1.5)*.05; q = V((x + (k - 1.5)*.02, -.84, -.35)); chain(a, [(x, -.76, -.28), tup(q)], [.033, .027], "dark", .01); a.add(tip(tup(q), tup(q + V(((k - 1.5)*.01, -.13, -.07))), .026), "claw", k=.006)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1600); stalker_bends(c, i, arm=a)
    c.paint_hide(TONES["rootstalker"])


def sporewing(c):
    """A Stormwing the fungus finished off and went on flying: moth-eaten feathers, gilled frills, a cap for a skull."""
    c.detail = 1.35
    b = Sculpt("main")
    b.add(blob((0, .0, .05), (.19, .18, .36))); b.add(blob((0, -.04, -.17), (.19, .2, .21)), k=.08); b.add(limb((0, .04, -.26), (0, .11, -.41), .13, .11), k=.07)
    for k in range(4): b.carve(limb((.07, -.09, -.2 + .09*k), (.19, .04, -.12 + .09*k), .012), k=.016, sym=True, slot="dark")     # ribs showing through
    for k in range(9): a = 40*k; b.add(tip((sn(a)*.11, .07 + cs(a)*.11, -.31), (sn(a)*.22, .05 + cs(a)*.2, -.13), .05), "dark" if k % 2 else "main", k=.02)
    for (x, y, z, r) in ((.0, .19, .04, .115), (.12, .14, .15, .085), (-.12, .15, .13, .09), (.01, .15, .25, .075), (.1, .17, -.1, .065), (-.09, .17, -.11, .06), (-.02, .1, .35, .05)):      # puffballs, split and lit inside
        b.add(ball((x, y, z), r), "accent", k=.018); b.carve(ball((x, y + r*1.05, z), r*.5), k=.006, slot="glow")
        for j in range(5): a = 72*j; b.add(tip((x + sn(a)*r*.5, y + r*.78, z + cs(a)*r*.5), (x + sn(a)*r*.8, y + r*1.25, z + cs(a)*r*.8), r*.24), "accent", k=.006)
    for (x, y, z, L) in ((.07, -.2, -.1, .3), (-.06, -.2, .0, .24), (.02, -.2, .1, .36), (-.1, -.17, -.17, .2), (.1, -.16, .05, .26)): chain(b, [(x, y + .04, z), (x*1.2, y - L*.5, z + .05), (x*.9, y - L, z + .03)], [.014, .011, .004], "belly", .006)     # hyphae
    for s in (1., -1.):
        chain(b, [(.1*s, -.14, .06), (.12*s, -.3, .03), (.125*s, -.41, -.03)], [.07, .032, .034], "dark", .02)
        for k in range(3): x = .125*s + (k - 1)*.058; b.add(limb((.125*s, -.41, -.03), (x, -.42, -.11), .023, .02), "dark", k=.01); b.add(tip((x, -.415, -.11), (x*1.06, -.51, -.18), .023), "claw", k=.004)
    c.sculpt("Hips", "body", b, .006, 4800, spikes=("dark", "accent"))
    h = Sculpt("main")
    h.add(blob((0, .0, -.04), (.12, .11, .16))); chain(h, [(0, .0, -.15), (0, .0, -.26), (0, -.045, -.35)], [.068, .05, .03], "claw", .02); h.add(tip((0, -.03, -.34), (0, -.15, -.37), .03), "claw", k=.02); h.add(limb((0, -.08, -.12), (0, -.11, -.27), .04, .016), "claw", k=.012)
    h.carve(blob((0, -.068, -.24), (.06, .014, .12), (-6, 0, 0)), k=.006, slot="pupil"); h.carve(ball((.092, .02, -.14), .036), k=.01, slot="pupil", sym=True)
    h.add(blob((0, .14, .02), (.235, .1, .235), (-8, 0, 0)), "accent", k=.012); h.carve(blob((0, .07, .02), (.21, .055, .21), (-8, 0, 0)), k=.012, slot="belly")                # the cap
    for k in range(18): a = 20*k; h.add(ribbon([(sn(a)*.08, .095, .02 + cs(a)*.08), (sn(a)*.2, .105 + cs(a)*.02, .02 + cs(a)*.2)], (.022, .012), (cs(a), 0, -sn(a)), .008), "belly", k=.003)     # gills
    for (a, r, q) in ((20, .13, .035), (100, .15, .028), (165, .1, .04), (230, .16, .03), (300, .12, .036), (0, .0, .03)): h.add(blob((sn(a)*r, .238 - r*r*1.9 - cs(a)*r*.12, .02 + cs(a)*r), (q, .014, q)), "glow", k=.004)
    h.carve(tip((.25, .16, .08), (.12, .14, .05), .05), k=.008, slot="dark"); h.carve(tip((-.2, .16, -.16), (-.1, .16, -.08), .04), k=.008, slot="dark")      # torn rim
    for s in (1., -1.):
        for k in range(3): drip(h, ((.1 + .04*k)*s, .08, -.1 + .08*k), .16 + .04*(k % 2), .018, "belly", (.02*s, 0, .02))
    c.sculpt("Head", "head", h, .0045, 3000, max_cell=.0085); eyes(c, "Head", [(.09, .02, -.142, .03)])
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main"); chain(w, [(-.03*s, 0, 0), (.18*s, .03, -.1), (.36*s, .02, -.07), (.5*s, 0, 0)], [.065, .05, .038, .022], k=.02)
        for k in range(7): yaw = 88 - 11*k; feather(w, (.38*s - .012*k*s, -.005*k, -.02 + .012*k), (sn(yaw)*s, 0, cs(yaw)), (.38, .46, .25, .46, .33, .42, .3)[k], .034, "dark" if k % 2 == 0 else "main", .04)
        for k in range(5): feather(w, ((.06 + .065*k)*s, -.012, 0), (.16*s, 0, 1), (.27, .2, .33, .24, .34)[k], .042, "main" if k % 2 else "dark", .03)
        for k in range(9):                                                                # gilled frill along the arm: a wavy double sheet
            x = (.0 + .058*k)*s; z = -.07 - .05*math.sin(min(1, k/6)*3.1)
            w.add(ribbon([(x, .03, z + .02), (x + .012*s, .05 + .03*(-1)**k, z - .05), (x + .02*s, .03 + .045*(-1)**k, z - .1)], (.032, .042, .03), (0, 1, .2*(-1)**k), .011), "belly", k=.012)
        for (x, z, r) in ((.14, .08, .05), (.26, .05, .065), (.38, .06, .045)): w.add(blob((x*s, .035, z), (r, .022, r*.85), (0, 20, -6*s)), "accent", k=.008); w.add(ball((x*s, .058, z), r*.3), "glow", k=.004)    # fungus plates
        c.sculpt(f"Wing{i}", "wing", w, .004, 2500, max_cell=.0075); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.35*s, 0, 0)), (f"Tip{i}", (.5*s, 0, 0))])
    t = Sculpt("main"); t.add(limb((0, 0, -.08), (0, 0, .08), .08, .045))
    for k in range(5): a = (k - 2)*15; feather(t, (.02*(k - 2), .004*(k % 2), .02), (sn(a), 0, cs(a)), (.36, .5, .3, .46, .4)[k], .042, "main" if k % 2 else "dark", .03)
    for s in (1., -1.): chain(t, [(.02*s, .02, .06), (.07*s, .05, .26), (.05*s, .08, .42)], [.012, .01, .008], "belly", .005); t.add(ball((.05*s, .085, .43), .024), "glow", k=.004)
    c.sculpt("Tail0", "tail", t, .004, 950, max_cell=.0075); c.paint_hide(TONES["sporewing"])


def hollowstump(c):
    """A rotten stump with a face it did not grow: the pale grub inside has eaten it hollow and walks it about."""
    c.detail = 1.4
    for i in range(4):
        jn = f"Leg{i}"; s = side(c, jn); z = 1. if c.joint[jn]["xform"][2] > 0 else -1.; g = Sculpt("main")
        roots(g, [(-.1*s, .0, -.04*z), (.15*s, .1, .04*z), (.28*s, -.12, .08*z), (.34*s, -.4, .08*z)], [.1, .085, .065, .04], 3, tw=50)
        g.add(tip((.2*s, .08, .05*z), (.3*s, .2, .1*z), .035), "dark", k=.012); chain(g, [(.28*s, -.14, .08*z), (.22*s, -.32, .16*z), (.2*s, -.45, .2*z)], [.034, .022, .008], "dark", .01); g.add(tip((.34*s, -.36, .08*z), (.37*s, -.465, .08*z), .036), "claw", k=.006)
        c.sculpt(jn, "root", g, .0055, 800); splay_bend(c, i, g, (.23*s, .13, .07*z), (.36*s, -.46, .08*z))
    b = Sculpt("main")
    b.add(cyl((0, -.06, 0), (0, .64, 0), .33, .05)); b.add(cyl((0, -.12, 0), (0, .06, 0), .38, .07), k=.12)
    for k in range(16):                                                                   # furrowed bark: standing ridges, some peeling off
        a = 22.5*k + 6*(k % 3); d = V((sn(a), 0, cs(a))); t = .66 + .16*jit(k, 7); bow = .05*(k % 4 == 1)
        if cs(a) < -.75: t = .56
        b.add(ribbon([d*.39 + V((0, -.14, 0)), d*.35 + V((0, .14, 0)), d*.35 + V((.02*(-1)**k, .42, 0)), d*(.345 + bow) + V((0, t, 0))], (.07, .06, .055, .022), d, .05), "dark" if k % 3 == 0 else "main", k=.012)
    for k in range(6): a = 60*k + 20; d = V((sn(a), 0, cs(a))); chain(b, [tup(d*.3 + V((0, .16, 0))), tup(d*.42 + V((0, -.02, 0))), tup(d*.56 + V((.05*(-1)**k, -.16, 0)))], [.08, .07, .03], "dark" if k % 2 else "main", .03)
    b.carve(cyl((0, .3, 0), (0, 1.1, 0), .235, .03), k=.02, slot="dark"); b.paint(cyl((0, .6, 0), (0, .68, 0), .31, 0.), "accent")
    b.carve(blob((.13, .34, -.36), (.075, .05, .1), (0, 0, 24)), k=.014, slot="pupil"); b.carve(blob((-.13, .34, -.36), (.065, .058, .1), (0, 0, -20)), k=.014, slot="pupil")           # knothole eyes
    b.carve(blob((0, .12, -.38), (.2, .062, .12), (0, 0, 4)), k=.014, slot="pupil"); b.add(limb((.03, .42, -.35), (.22, .46, -.31), .03, .02), "dark", k=.015); b.add(limb((-.03, .41, -.35), (-.22, .47, -.31), .03, .02), "dark", k=.015)
    for k in range(7): x = (k - 3)*.052; b.add(tip((x, .18, -.375 + abs(x)*.2), (x + .01, .09 + .02*(k % 2), -.385 + abs(x)*.2), .022), "main", k=.005); b.add(tip((x + .025, .06, -.375 + abs(x)*.2), (x + .02, .12, -.385 + abs(x)*.2), .018), "main", k=.005)
    for (yaw, y, r) in ((60, .36, .15), (72, .22, .12), (52, .5, .09), (-110, .42, .13), (-96, .27, .1), (118, .3, .14), (-125, .2, .1)): d = V((sn(yaw), 0, cs(yaw))); shelf(b, tup(d*.35 + V((0, y, 0))), d, r, "accent")
    for (a, y) in ((130, .55), (200, .52), (-60, .55), (95, .6), (20, .5)): d = V((sn(a), 0, cs(a))); b.add(blob(tup(d*.36 + V((0, y, 0))), (.1, .07, .08)), "dark", k=.03); drip(b, tup(d*.4 + V((0, y, 0))), .26, .04, "dark", d*.03); drip(b, tup(d*.4 + V((.06, y, .02))), .18, .03, "dark", d*.03)
    for (x, z, r, hh) in ((.24, .2, .07, .1), (.29, .1, .045, .07), (-.22, .24, .06, .12), (-.3, .0, .05, .08)): shroom(b, (x, .66, z), r, hh, (x*.6, 1, z*.6), "glow" if r < .05 else "accent")
    c.sculpt("Hips", "stump", b, .0075, 6000)
    c.balls("Hips", "embers", [((.12, .34, -.25), (.045, .034, .03), "glow"), ((-.12, .34, -.25), (.04, .038, .03), "glow"), ((0, .12, -.25), (.12, .035, .03), "glow")], 10)
    h = Sculpt("belly")                                                                    # the grub
    h.add(limb((0, -.34, .1), (0, -.0, .02), .17, .15))
    for k in range(5): h.add(torus((0, -.24 + .07*k, .075 - .018*k), .125, .048, (-12, 0, 0)), k=.014)
    h.add(blob((0, .1, -.05), (.155, .13, .14)), k=.03); h.add(blob((0, .18, -.02), (.14, .065, .13), (-10, 0, 0)), "accent", k=.01)                  # chitin brow
    h.carve(blob((0, .03, -.18), (.075, .055, .07)), k=.012, slot="pupil")
    for s in (1., -1.):
        chain(h, [(.07*s, .02, -.13), (.13*s, -.0, -.24), (.04*s, -.02, -.31)], [.034, .027, .006], "claw", .01)      # mandibles
        h.add(tip((.06*s, .22, -.04), (.12*s, .34, .04), .03), "accent", k=.01)
        for k in range(3): chain(h, [((.03 + .025*k)*s, -.03, -.16), ((.045 + .03*k)*s, -.1, -.19)], [.012, .004], "accent", .004)
    for k in range(5): a = -60 + 30*k; h.add(tip((sn(a)*.06, .03 + cs(a)*.05, -.18), (sn(a)*.03, .03 + cs(a)*.02, -.2), .012), "claw", k=.003)
    h.carve(ball((.095, .115, -.155), .034), k=.008, slot="pupil", sym=True); c.sculpt("Head", "grub", h, .005, 2300)
    eyes(c, "Head", [(.094, .115, -.155, .031), (.05, .155, -.165, .017), (.13, .07, -.13, .017)])
    for i in range(2):
        s = side(c, f"Arm{i}"); p = Sculpt("belly"); chain(p, [(-.06*s, -.04, .06), (.07*s, .02, -.07), (.06*s, -.13, -.2)], [.048, .046, .036], k=.012)
        p.add(blob((.04*s, .01, -.03), (.055, .035, .08), (0, 30*s, 0)), "accent", k=.01); chain(p, [(.06*s, -.13, -.2), (.03*s, -.22, -.28)], [.036, .026], "accent", .01)
        for k in (-1, 0, 1): p.add(tip((.035*s + k*.022, -.2, -.265), (.02*s + k*.045, -.29, -.36), .02), "claw", k=.005)
        c.sculpt(f"Arm{i}", "pincer", p, .0045, 650)
    c.paint_hide(TONES["hollowstump"])


def bogmarshal(c):
    """A drowned commander the bog kept: rusted mail under mud, a bracket-fungus helm, a standard hung with spore lanterns."""
    c.detail = 1.0
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(blob((.01*s, -.14, 0), (.145, .26, .16))); g.add(limb((.01*s, -.2, 0), (.02*s, -.5, -.03), .12, .09), k=.05); g.add(limb((.02*s, -.5, -.03), (.02*s, -.95, .01), .095, .075), k=.04)
        g.add(blob((.015*s, -.5, -.09), (.1, .11, .07)), "metal", k=.01); g.add(tip((.015*s, -.48, -.13), (.02*s, -.42, -.25), .04), "metal", k=.015); g.add(cyl((.02*s, -.6, -.01), (.02*s, -.86, .0), .108, .02), "metal", k=.01)
        for y in (-.64, -.82): g.add(torus((.02*s, y, 0), .11, .014), "dark", k=.005)
        g.add(blob((.02*s, -.93, -.02), (.145, .1, .16)), "belly", k=.03); g.add(blob((.02*s, -.98, -.1), (.12, .05, .19)), "belly", k=.03)
        for k in range(6): a = 60*k; drip(g, (.02*s + sn(a)*.12, -.84, cs(a)*.12), .14 + .04*(k % 2), .03, "dark", (sn(a)*.04, 0, cs(a)*.04))
        g.carve(rbox((0, -1.14, 0), (.4, .12, .5), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .007, 1250); c.bend_along(f"Leg{i}", [(f"Leg{i}", (0, -.38, 0)), (f"Shin{i}", (0, -.56, 0)), (f"Shin{i}", (0, -.86, 0)), (f"Foot{i}", (0, -.95, 0))])
    b = Sculpt("main")
    b.add(blob((0, .0, .02), (.22, .17, .18))); b.add(limb((0, .05, 0), (0, .38, 0), .17, .2), k=.08); b.add(blob((0, .56, .0), (.31, .29, .23), (-8, 0, 0)), k=.08); b.add(blob((0, .76, .12), (.27, .17, .2)), k=.08)
    b.add(limb((.3, .76, 0), (-.3, .76, 0), .12), k=.06); b.add(limb((0, .74, -.02), (0, .94, -.08), .12, .1), k=.05)
    b.add(blob((0, .56, -.04), (.325, .25, .225), (-8, 0, 0)), "metal", k=.008); b.add(limb((0, .78, -.24), (0, .34, -.25), .022, .014), "metal", k=.02)                       # breastplate, holed
    b.carve(blob((.15, .5, -.24), (.07, .09, .12), (0, 0, 25)), k=.01, slot="pupil")
    for k in range(3): b.add(limb((.06, .56 - .055*k, -.2), (.25, .58 - .06*k, -.15), .016), "claw", k=.004)                                                       # ribs in the hole
    for k in range(3): b.add(torus((0, .32 - .075*k, .0), .205 - .006*k, .034, (0, 0, 0)), "metal", k=.01)
    b.add(limb((-.28, .78, -.18), (.22, .24, -.2), .024), "dark", k=.008); b.add(torus((0, .08, .0), .215, .03), "dark", k=.008); b.add(rbox((0, .08, -.215), (.06, .05, .02), .01), "metal", k=.005)
    for s in (1., -1.):                                                                    # pauldrons: one iron, one swallowed by fungus
        for k in range(3):
            o = ((.32 + .045*k)*s, .88 - .075*k, .0)
            b.add(blob(o, (.165 - .012*k, .05, .18 - .01*k), (0, 0, (-18 - 12*k)*s)), "metal" if s > 0 else "accent", k=.008)
    for k in range(3): b.add(tip(((.28 + .06*k), .92 - .03*k, -.02), ((.34 + .1*k), 1.1 - .07*k, .04), .034), "metal", k=.01)
    for (x, y, z, r) in ((-.3, .94, -.08, .07), (-.4, .9, .02, .055), (-.26, .95, .06, .05)): shroom(b, (x, y, z), r, .09, (x, 1, z))
    for (x, y, z, r) in ((.1, .68, .27, .12), (-.1, .58, .27, .1), (.03, .48, .25, .075), (-.06, .78, .25, .07)): b.add(ball((x, y, z), r), "accent", k=.02); b.add(ball((x, y + r*.3, z + r*.62), r*.55), "glow", k=.008)      # spore sacs
    for (x, y, z) in ((.2, .3, -.17), (-.22, .42, -.2), (-.05, .7, -.24)): b.add(blob((x, y, z), (.09, .07, .05)), "belly", k=.03)                                        # mud
    c.sculpt("Hips", "body", b, .0075, 5000)
    t = Sculpt("dark")                                                                    # the reed cloak and tassets
    for k in range(13):
        x = (k - 6)*.062; L = (.95, .7, 1.05, .82, .6)[k % 5]; z = .24 - .16*abs(x)
        t.add(ribbon([V((x, .84 - abs(x)*.2, z - .02)), V((x*1.15, .6, z + .12)), V((x*1.3, .84 - L*.7, z + .15 + .02*(k % 2))), V((x*1.42 + .02*(-1)**k, .84 - L, z + .12))], (.045, .05, .042, .006), (x*.8, 0, 1), .013), "dark" if k % 3 else "belly", k=.004)
    for k in range(9): a = -100 + 25*k; d = V((sn(a), 0, -cs(a))); L = (.42, .3, .5, .34)[k % 4]; t.add(ribbon([d*.2 + V((0, .08, 0)), d*.25 + V((0, .08 - L*.5, 0)), d*.26 + V((0, .08 - L, 0))], (.06, .062, .02), d, .014), "dark" if k % 2 else "belly", k=.004)
    c.sculpt("Hips", "cloak", t, .006, 2400, max_cell=.0105)
    h = Sculpt("main")
    h.add(blob((0, .13, .01), (.135, .16, .15))); h.add(blob((0, .02, -.08), (.095, .08, .09)), k=.03); h.add(blob((0, .13, -.08), (.12, .1, .085)), "claw", k=.02)                 # half-bare skull
    h.carve(ball((.055, .145, -.155), .037), k=.01, slot="pupil", sym=True); h.carve(tip((0, .07, -.18), (0, .12, -.15), .022), k=.005, slot="pupil"); h.carve(blob((0, .0, -.16), (.06, .018, .05)), k=.006, slot="pupil")
    for k in range(6): x = (k - 2.5)*.02; h.add(tip((x, .025, -.163), (x, -.012, -.168), .011), "claw", k=.002)
    h.add(cyl((0, .2, .0), (0, .28, .0), .155, .02), "metal", k=.01); h.add(blob((0, .31, .01), (.29, .07, .28), (-6, 0, 0)), "accent", k=.02); h.carve(blob((0, .245, .01), (.265, .05, .255), (-6, 0, 0)), k=.01, slot="belly"); h.add(blob((.03, .37, .03), (.18, .06, .17), (4, 0, -6)), "accent", k=.015); h.add(blob((.01, .42, .04), (.1, .045, .1)), "accent", k=.012)
    for k in range(16): a = 22.5*k; h.add(ribbon([(sn(a)*.14, .27, .01 + cs(a)*.14), (sn(a)*.25, .285 + cs(a)*.02, .01 + cs(a)*.24)], (.022, .012), (cs(a), 0, -sn(a)), .008), "belly", k=.003)
    for s in (1., -1.):
        chain(h, [(.16*s, .33, .04), (.31*s, .42, .1), (.34*s, .58, .06)], [.04, .03, .007], "claw", .015); chain(h, [(.3*s, .41, .1), (.42*s, .46, .16)], [.024, .006], "claw", .01)
        for k in range(3): drip(h, ((.12 + .05*k)*s, .25, -.14 + .12*k), .24 + .08*(k % 2), .022, "dark", (.02*s, 0, 0))
    for k in range(5): drip(h, ((k - 2)*.035, -.03, -.12), .2 + .05*(k % 2), .02, "dark", (0, 0, -.04))                       # weed beard
    for (a, r) in ((30, .2), (110, .22), (190, .2), (260, .23), (330, .17)): h.add(blob((sn(a)*r, .36 - .04*(r > .19), .01 + cs(a)*r), (.03, .016, .03)), "glow", k=.005)
    c.sculpt("Head", "helm", h, .005, 3500, max_cell=.0095); eyes(c, "Head", [(.055, .145, -.14, .025)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        a.add(blob((.01*s, -.05, 0), (.115, .15, .115))); a.add(limb((0, -.1, 0), (.01*s, -.4, .01), .095, .075), k=.04); a.add(limb((.01*s, -.4, .01), (0, -.68, -.1), .08, .06), k=.025)
        a.add(cyl((.005*s, -.46, -.02), (0, -.67, -.1), .088, .016), "metal", k=.006); a.add(tip((.02*s, -.4, .06), (.04*s, -.36, .2), .05), "metal", k=.015)
        for k in range(3): drip(a, (.05*s*(k - 1), -.4, .07), .24 + .05*k, .035, "dark", (0, 0, .05))
        a.add(blob((0, -.78, -.15), (.075, .068, .08)), k=.02)
        for k in range(4): x = (k - 1.5)*.036; chain(a, [(x, -.755, -.215), (x, -.82, -.225), (x, -.835, -.16)], [.022, .021, .018], "claw" if k % 2 else "main", .008)
        c.sculpt(f"Arm{i}", "arm", a, .0055, 1150); c.bend_along(f"Arm{i}", [(f"Arm{i}", (0, -.32, 0)), (f"Fore{i}", (0, -.48, 0))])
        if s > 0:
            st = Sculpt("dark"); roots(st, [(0, -1.6, -.17), (.015, -.8, -.17), (-.01, 0, -.17), (0, .62, -.17)], [.032, .034, .034, .04], 3, tw=80)
            chain(st, [(0, .6, -.17), (.16, .78, -.17), (.34, .74, -.17), (.42, .62, -.17)], [.034, .03, .024, .008], "dark", .012); chain(st, [(0, .6, -.17), (-.12, .78, -.16), (-.1, .95, -.15)], [.03, .022, .006], "dark", .01)
            for (x, y, L, r) in ((.16, .75, .2, .075), (.31, .72, .32, .085), (.4, .64, .1, .05)):                                                                # spore lanterns
                st.add(limb((x, y, -.17), (x, y - L, -.17), .008), "dark", k=.004); st.add(blob((x, y - L - r*.8, -.17), (r*.8, r, r*.8)), "glow", k=.004); st.add(tip((x, y - L - r*.2, -.17), (x, y - L + r*.6, -.17), r*.8), "accent", k=.006)
                for j in range(4): q = 90*j; chain(st, [(x + sn(q)*r*.5, y - L, -.17 + cs(q)*r*.5), (x + sn(q)*r*.86, y - L - r*.8, -.17 + cs(q)*r*.86), (x, y - L - r*1.9, -.17)], [.01, .011, .008], "dark", .004)
            for k in range(3): drip(st, (.06 + .07*k, .7, -.17), .42 + .1*(k % 2), .035, "dark", (0, 0, .03))
            c.sculpt("Arm0", "staff", st, .005, 1900, max_cell=.009); c.held["Arm0__staff"] = "Staff"
    c.paint_hide(TONES["bogmarshal"])


def thornwarden(c):
    """The warden of the hollow: a barrow's worth of root, its bark breastplate split over a burning knot, a standing stone for a fist."""
    c.detail = .78
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main"); roots(g, [(0, .08, 0), (.05*s, -.45, -.06), (0, -.8, .04), (0, -1.0, .03)], [.26, .22, .19, .2], 5, tw=45, k=.02)
        for k in range(3): g.add(blob((.04*s, -.28 - .2*k, -.2 + .03*k), (.17 - .02*k, .14, .06), (-12, 0, 6*s)), "belly", k=.012)      # bark greaves
        g.add(tip((.04*s, -.46, -.23), (.05*s, -.34, -.42), .07), "claw", k=.02)
        for k in range(5): a = -80 + 40*k; d = V((sn(a)*s, 0, -cs(a))); chain(g, [(0, -.94, .02), tup(d*.24 + V((0, -1.0, .02))), tup(d*.43 + V((0, -1.1, .02)))], [.1, .075, .025], "dark", .03)
        chain(g, [(0, -.94, .04), (.03*s, -1.02, .24), (0, -1.1, .4)], [.1, .07, .025], "dark", .03)
        for k in range(4): a = 90*k + 30; drip(g, (sn(a)*.22, -.1, cs(a)*.22), .32 + .1*(k % 2), .06, "accent", (sn(a)*.04, 0, cs(a)*.04))
        g.carve(rbox((0, -1.22, 0), (.8, .1, .8), 0.), k=.006); c.sculpt(f"Leg{i}", "leg", g, .011, 1900); c.bend_along(f"Leg{i}", [(f"Leg{i}", (0, -.34, 0)), (f"Shin{i}", (0, -.58, 0)), (f"Shin{i}", (0, -.84, 0)), (f"Foot{i}", (0, -.98, 0))])
    b = Sculpt("main")
    b.add(blob((0, .08, .03), (.36, .22, .28)), "dark"); b.add(blob((0, .68, .04), (.54, .56, .42)), "dark", k=.1)
    for i in range(12): a = 30*i; chain(b, [(sn(a)*.36, .0, .03 + cs(a)*.28), (sn(a + 25)*.56, .42, .04 + cs(a + 25)*.43), (sn(a + 50)*.6, .85, .04 + cs(a + 50)*.44), (sn(a + 70)*.42, 1.16, .02 + cs(a + 70)*.32)], [.085, .09, .08, .07], "main" if i % 3 else "dark", .025)    # woven trunk
    for (x, y, w, hh, rz) in ((.27, .92, .24, .2, -14), (-.27, .92, .24, .2, 14), (.31, .62, .2, .18, -8), (-.31, .62, .2, .18, 8), (.2, .36, .17, .15, -6), (-.2, .36, .17, .15, 6)):        # breastplate of bark, split down the middle
        e = 1 if x > 0 else -1; b.add(ribbon([(x*1.02, y + hh*1.15, -.4 + .5*x*x), (x*1.04, y + hh*.3, -.47 + .45*x*x), (x*.98, y - hh*.5, -.48 + .45*x*x), (x*.86 + .02*e, y - hh*1.2, -.44 + .45*x*x)], (w*.75, w, w*.82, w*.28), (.75*x/.3*.6, .0, -1), .05), "belly", k=.012)
        for k in (-1, 0, 1): b.carve(limb((x + k*.1, y + hh*.8, -.52 + .3*x*x), (x + k*.09, y - hh*.8, -.52 + .3*x*x), .011), k=.012, slot="dark")
    b.carve(blob((0, .68, -.5), (.1, .3, .16)), k=.02, slot="pupil")
    for k in range(4): chain(b, [(-.15, .46 + .14*k, -.48), (0, .5 + .13*k, -.52), (.15, .43 + .15*k, -.48)], [.03, .022, .03], "dark", .01)           # roots lacing the split
    b.add(blob((0, 1.2, .2), (.56, .27, .38)), "accent", k=.06)                               # the barrow on its back
    for (x, y, z, hh, w, rx, rz) in ((.0, 1.46, .28, .34, .15, 10, 4), (.32, 1.36, .28, .26, .12, 16, -16), (-.32, 1.36, .24, .29, .13, 8, 18), (.14, 1.28, .5, .22, .11, 32, -6), (-.2, 1.26, .52, .2, .1, 34, 10)):
        b.add(rbox((x, y, z), (w, hh, .075), .035, (rx, 14*x, rz)), "claw", k=.02); b.paint(blob((x, y + hh*.9, z), (w*1.4, .07, .2)), "accent")
    for j in range(12): a = 30*j; d = V((sn(a), 0, cs(a))); drip(b, tup(d*.5*V((1, 1, .75)) + V((0, 1.16, .2))), .34 + .16*(j % 3), .07, "accent", d*.08)
    for (x, y, z) in ((.46, 1.3, .06), (-.46, 1.3, .06), (.56, 1.16, .3), (-.56, 1.16, .3), (.4, 1.08, .5), (-.4, 1.08, .5)): chain(b, [(x*.8, y - .12, z), (x*1.12, y + .12, z + .05), (x*1.2, y + .36, z + .0)], [.075, .05, .008], "dark", .02)      # thorns
    for (yaw, y, r) in ((75, .5, .15), (88, .34, .12), (-80, .66, .14), (-92, .48, .11)): d = V((sn(yaw), 0, cs(yaw))); shelf(b, tup(d*V((.58, 0, .44)) + V((0, y, .04))), d, r, "claw")
    c.sculpt("Hips", "body", b, .012, 7000); c.balls("Hips", "heart", [((0, .7, -.42), (.1, .2, .08), "glow"), ((0, .5, -.42), (.06, .1, .06), "glow")], 12)
    h = Sculpt("main")
    h.add(blob((0, .08, -.02), (.2, .2, .2))); h.add(limb((0, .02, -.12), (0, -.12, -.2), .13, .1), "belly", k=.03); h.add(blob((0, .12, -.12), (.18, .14, .11)), "belly", k=.015)
    for s in (1., -1.): h.add(blob((.1*s, .2, -.2), (.13, .045, .08), (12, -14*s, 20*s)), "dark", k=.015)
    h.carve(blob((.085, .12, -.22), (.06, .038, .07), (0, 0, 14)), k=.012, slot="pupil", sym=True); h.carve(blob((0, -.06, -.28), (.09, .035, .08)), k=.01, slot="pupil"); h.add(limb((0, .16, -.23), (0, .03, -.28), .025, .035), "belly", k=.015)
    for k in range(6): x = (k - 2.5)*.032; h.add(tip((x, -.03, -.285), (x, -.1, -.29), .016), "claw", k=.003)
    for k in range(7): x = (k - 3)*.05; chain(h, [(x, -.12, -.2), (x*1.3, -.3, -.24 + .02*(k % 2)), (x*1.2, -.46 + .06*abs(k - 3), -.2)], [.035, .026, .006], "dark", .01)      # root beard
    for s in (1., -1.):
        chain(h, [(.12*s, .22, .0), (.28*s, .4, .06), (.42*s, .44, .0), (.5*s, .62, -.06)], [.065, .05, .04, .008], "dark", .02); chain(h, [(.28*s, .4, .06), (.28*s, .6, .1), (.22*s, .72, .06)], [.04, .03, .006], "dark", .015); chain(h, [(.42*s, .44, .0), (.58*s, .46, .02)], [.03, .006], "dark", .01)
        drip(h, (.34*s, .42, .04), .24, .04, "accent")
    h.add(blob((0, .26, .03), (.18, .07, .17)), "accent", k=.03); c.sculpt("Head", "head", h, .007, 3000); eyes(c, "Head", [(.085, .12, -.2, .038)])
    for i in range(2):
        jn = f"Arm{i}"; s = side(c, jn); a = Sculpt("main"); roots(a, [(0, .04, 0), (.06*s, -.4, .06), (.03*s, -.75, -.04), (0, -1.12, -.1)], [.22, .19, .17, .17], 5, tw=45, k=.02)
        for k in range(3): a.add(blob(((.06 + .05*k)*s, .1 - .12*k, 0), (.27 - .015*k, .085, .27 - .01*k), (0, 0, (-16 - 13*k)*s)), "belly", k=.012)            # bark pauldron
        for k in range(3): a.add(tip(((.1 + .08*k)*s, .14 - .07*k, .02), ((.17 + .13*k)*s, .38 - .1*k, .08), .055), "dark", k=.015)
        for k in range(4): drip(a, ((.1 + .05*(k % 2))*s, -.12, -.15 + .1*k), .36 + .12*(k % 2), .055, "accent", (.03*s, 0, 0))
        if s > 0:                                                                         # a standing stone gripped in roots
            a.add(rbox((.0, -1.36, -.14), (.22, .3, .2), .07, (8, 12, -6)), "claw", k=.02); a.add(rbox((.06, -1.5, -.2), (.2, .15, .21), .05, (-10, 30, 10)), "claw", k=.03)
            a.carve(torus((0, -1.34, -.34), .085, .014, (82, 0, 0)), k=.008, slot="glow"); a.carve(limb((0, -1.2, -.36), (0, -1.48, -.37), .013), k=.008, slot="glow")        # a rune
            for j in range(6): q = 60*j; chain(a, [(sn(q)*.12, -1.06, -.1 + cs(q)*.12), (sn(q + 15)*.26, -1.28, -.14 + cs(q + 15)*.25), (sn(q + 35)*.23, -1.54, -.16 + cs(q + 35)*.22)], [.06, .045, .015], "dark", .015)
        else:
            a.add(blob((0, -1.18, -.12), (.17, .12, .16)), "dark", k=.03)
            for k in range(4): x = (k - 1.5)*.1; q = V((x*1.3, -1.42, -.24)); chain(a, [(x*.8, -1.22, -.14), tup(q), (x*1.4, -1.52, -.3)], [.06, .047, .035], "dark", .015); a.add(tip((x*1.4, -1.5, -.29), (x*1.45, -1.68, -.42), .04), "claw", k=.008)
        c.sculpt(jn, "arm", a, .0095, 2700); c.bend_along(jn, [(jn, (0, -.4, 0)), (f"Fore{i}", (0, -.7, 0))])
    c.paint_hide(TONES["thornwarden"])


def gloam_matriarch(c):
    """The toad queen: a court of drowned crowns, root and bone on a body that has not stopped growing. The venom sac and
    its eggs stay meshes of their own ("sac*"): the fight hides them when it bursts."""
    c.detail = .8
    for i in range(2): g = toad_leg(c, i, 1.2); c.sculpt(f"Leg{i}", "leg", g, .0075, 2900, spikes=("accent",)); c.bend(f"Leg{i}", g)
    b = Sculpt("main")
    b.add(blob((0, .2, .02), (.75, .48, .67))); b.add(blob((0, .4, -.28), (.6, .31, .39)), k=.12); b.add(blob((0, -.12, -.08), (.61, .31, .5)), "belly", k=.1)
    for s in (1., -1.):
        b.add(blob((.6*s, .08, .06), (.2, .17, .42), (0, 0, 20*s)), k=.08); b.add(blob((.5*s, -.16, -.1), (.2, .16, .36), (0, 0, 10*s)), "belly", k=.06)
        for k in range(4): b.carve(limb(((.56 + .03*k)*s, .34 - .12*k, -.36), ((.72 - .02*k)*s, .28 - .12*k, .3), .014), k=.035)
        for k in range(4): d = V((s, 0, -.15 + .25*k)); shelf(b, ((.7 - .03*k)*s, .12 + .08*k, .02 + .15*k), d/np.linalg.norm(d), .13 - .012*k, "accent")
        for k in range(5): b.add(tip(((.5 + .05*k)*s, .58 - .07*k, -.34 + .12*k), ((.62 + .075*k)*s, .8 - .085*k, -.22 + .16*k), .06), "accent", k=.02)      # flank thorns
    for k in range(6): b.carve(limb((-.42, -.04 - .06*k, -.54 + .05*k), (.42, -.04 - .06*k, -.54 + .05*k), .012), k=.03)
    warts(b, 34, (0, .2, .02), (.75, .48, .67), 5, .1, .036, 6)
    for (x, z, rr) in ((.34, -.34, .22), (-.34, -.34, .22), (0, -.42, .2), (.58, -.16, .15), (-.58, -.16, .15)):                                                   # mantle of moss
        y = .4 + .31*math.sqrt(max(.05, 1 - (x/.66)**2 - ((z + .28)/.44)**2)); b.add(fur(blob((x, y, z), (rr, .075, rr*.85), (z*20, 0, -x*60)), .025, .03), "dark", k=.03)
    for k in range(13): a = -108 + 18*k; d = V((sn(a), 0, -cs(a))); drip(b, (sn(a)*.62, .46 - .12*abs(sn(a)), -.28 - cs(a)*.3), .3 + .14*jit(k, 4), .045, "dark", d*.06)
    for k in range(3): b.add(tip((0, .42 - .12*k, .6 + .05*k), (0, .6 - .12*k, .76 + .08*k), .06), "accent", k=.02)
    for (x, y, z) in ((.2, .6, -.5), (-.16, .61, -.52), (.02, .64, -.42)):                                                                                # skulls of the brood's dinners, in the moss
        b.add(blob((x, y, z), (.06, .055, .07)), "claw", k=.006); b.add(blob((x, y - .035, z - .055), (.035, .03, .04)), "claw", k=.012)
        for e in (1, -1): b.carve(ball((x + .026*e, y + .005, z - .058), .016), k=.004, slot="pupil")
    c.sculpt("Hips", "body", b, .0085, 8200, spikes=("accent",))
    v = Sculpt("glow")                                                                    # the venom sac
    v.add(blob((0, .73, .22), (.49, .37, .43))); v.add(blob((.26, .7, .4), (.24, .22, .22)), k=.08); v.add(blob((-.24, .72, .42), (.22, .2, .22)), k=.08); v.add(blob((0, .96, .28), (.18, .12, .16)), k=.06)
    for j in range(16): a = jit(j, 31)*360; hh = jit(j, 32); v.add(ball((cs(a)*.42*(1 - hh*.5), .72 + hh*.3, .22 + sn(a)*.38*(1 - hh*.5)), .04 + jit(j, 33)*.03), k=.02)
    on = lambda p, t: (math.sin(p)*math.sin(t)*.495, .73 + math.cos(p)*.376, .22 + math.sin(p)*math.cos(t)*.435)
    for a in range(8):
        t = math.tau*a/8 + jit(a, 51)*.4; P = [on(.3 + .24*j, t + math.sin(j*1.9 + a*2.3)*.22) for j in range(6)]; chain(v, P, [.024, .023, .021, .02, .017, .012], "dark", .012); e = 1 if a % 2 else -1
        chain(v, [P[2], on(1.1, t + .28*e), on(1.4, t + .5*e)], [.018, .015, .009], "dark", .01)
    c.sculpt("Hips", "sac", v, .0075, 3300)
    c.balls("Hips", "sac_eggs", [((sn(137.5*j)*(.04 + .06*(j % 3)), 1.07 - .015*(j % 3), .27 + cs(137.5*j)*(.04 + .06*(j % 3))), (.058, .052, .058), "glow") for j in range(10)], 8)
    h = Sculpt("main")
    h.add(blob((0, .02, -.05), (.52, .26, .39))); h.add(blob((0, -.24, .0), (.45, .18, .33)), "belly", k=.05); h.add(blob((0, -.17, -.29), (.41, .085, .14)), k=.05); h.add(ball((.3, .28, -.07), .14), k=.05, sym=True); h.add(blob((.42, .02, -.18), (.14, .13, .15)), k=.05, sym=True)
    h.add(blob((.3, .395, -.12), (.17, .05, .14), (16, -12, 20)), "dark", k=.02, sym=True)
    for s in (1., -1.):
        for k in range(4): h.add(tip(((.17 + .085*k)*s, .41 - .025*k, -.17 + .03*k), ((.19 + .12*k)*s, .55 - .05*k, -.15 + .07*k), .038), "accent", k=.014)      # brow thorns
        for k in range(3): chain(h, [((.36 + .04*k)*s, -.12, -.24 + .07*k), ((.42 + .04*k)*s, -.3, -.28 + .08*k), ((.4 + .03*k)*s, -.46 - .04*k, -.24 + .08*k)], [.028, .02, .005], "dark", .01)    # barbels
        h.add(torus((.46*s, .12, .05), .075, .018, (0, 0, 78*s)), "dark", k=.012)
    h.carve(blob((0, -.075, -.4), (.46, .068, .16)), k=.015, slot="pupil"); h.add(limb((-.45, .0, -.33), (0, .02, -.45), .034), k=.02); h.add(limb((.45, .0, -.33), (0, .02, -.45), .034), k=.02)
    for k in range(15): x = (k - 7)*.058; z = -.43 + abs(x)*.22; L = .09 + .022*abs(k - 7)*(k % 2) + .02*(k % 3); h.add(tip((x, -.015, z), (x*1.03, -.015 - L, z - .015), .022), "claw", k=.003)
    for k in range(8): x = (k - 3.5)*.095; z = -.4 + abs(x)*.2; h.add(tip((x, -.145, z), (x, -.03 - .02*(k % 2), z - .01), .021), "claw", k=.003)
    for k in range(4): h.carve(limb((-.36, -.23 - .035*k, -.24 + .07*k), (.36, -.23 - .035*k, -.24 + .07*k), .013), k=.03)
    h.carve(ball((.07, .11, -.43), .026), k=.012, slot="pupil", sym=True); h.carve(ball((.31, .3, -.175), .094), k=.012, slot="pupil", sym=True)
    for j in range(12): a = 260*jit(j, 2) - 130; h.add(ball((sn(a)*.42, .14 + .08*jit(j, 3), -.05 - cs(a)*.24), .02 + .022*jit(j, 4)), "dark" if j % 2 else "main", k=.015)
    c.sculpt("Head", "head", h, .007, 5200, spikes=("accent",)); eyes(c, "Head", [(.31, .3, -.17, .087), (.15, .24, -.31, .03)], (.6, .17))
    k = Sculpt("accent")                                                                  # the crown: knotted root spires, horned, lit by fungus
    k.add(torus((0, .22, .06), .36, .065, (-20, 0, 0)))
    for i in range(7):
        a = 20.6*(i - 3); B = V((sn(a)*.36, .24, .08 + cs(a)*.04)); T = V((sn(a)*.66, .96 - abs(i - 3)*.1, .3 + cs(a)*.06)); M = B*.42 + T*.58 + V((.04*math.sin(2*i), 0, .06))
        roots(k, [tup(B), tup(M), tup(T)], [.1, .078, .05], 3, tw=70); k.add(tip(tup(T), tup(T*V((1.12, 1, 1)) + V((0, .3, .04))), .05), "claw", k=.01); k.add(tip(tup(M), tup(M*V((1.3, 1, 1)) + V((.02, .12, .1))), .035), "claw", k=.01)
        if i % 2 == 0: k.add(blob(tup(M + V((0, .02, -.08))), (.08, .03, .06), (-10, 0, 0)), "glow", k=.008); k.add(blob(tup(M + V((.02, .12, -.05))), (.055, .022, .045), (-10, 0, 0)), "glow", k=.008)
        if i < 6: n = V((sn(a + 10)*.5, .46, .2)); drip(k, tup(n), .2, .04, "dark", (0, 0, .03)); chain(k, [tup(B*.5 + M*.5), tup(n - V((0, .02, 0))), tup(V((sn(a + 20.6)*.5, .5, .2)))], [.02, .015, .018], "dark", .008)
    c.sculpt("Head", "crown", k, .007, 3900)
    for i in range(2): c.sculpt(f"Arm{i}", "arm", (a := toad_arm(side(c, f"Arm{i}"), 1.12)), .0075, 2600, spikes=("accent",)); toad_hand(c, i, a)
    c.paint_hide(TONES["gloam_matriarch"])
