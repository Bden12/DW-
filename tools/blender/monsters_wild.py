"""Region 1's wildlife, redrawn (step 320): Stormwing, Gullrake, Siltmaw, Reedlash, Brinecrab Sentinel, Tidepot.

Same contract as monsters.py (painted hide, joints of rig.json, Godot coordinates in the joint's space).
Preview without Blender: OUT=<dir> python tools/blender/concepts/preview.py <id ...>.
"""
import math

import numpy as np

from kit import Sculpt, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus
from monsters import BONE, SHELL, chain, side, splay_bend

FEATHER = (30, 12, 12)
TONES = {
    "stormwing": {"main": ((.42, .44, .5), FEATHER), "belly": ((.6, .58, .54), FEATHER), "dark": ((.45, .45, .52), FEATHER),
                  "accent": ((.4, .4, .42), SHELL), "claw": BONE},
    "gullrake": {"main": ((.5, .48, .44), FEATHER), "belly": ((.55, .42, .38), (18, 18, 18)), "dark": ((.5, .46, .44), FEATHER),
                 "accent": ((.5, .4, .3), SHELL), "claw": BONE},
    "siltmaw": {"main": ((.42, .36, .3), SHELL), "belly": ((.55, .4, .38), (14, 14, 14)), "dark": ((.5, .44, .38), (12, 12, 12)),
                "accent": ((.38, .34, .3), (10, 10, 10)), "claw": BONE},
    "reedlash": {"main": ((.4, .36, .26), (30, 5, 30)), "belly": ((.5, .5, .36), (26, 4, 26)), "dark": ((.45, .4, .34), (18, 6, 18)),
                 "accent": ((.5, .44, .34), (30, 30, 30)), "claw": BONE},
    "brinecrab_sentinel": {"main": ((.36, .38, .38), SHELL), "belly": ((.6, .5, .46), (16, 16, 16)), "dark": ((.4, .4, .42), SHELL),
                           "accent": ((.42, .42, .4), SHELL), "metal": ((.42, .36, .3), (26, 6, 26)), "claw": BONE},
    "tidepot": {"main": ((.5, .42, .38), (8, 8, 8)), "belly": ((.55, .5, .46), (16, 16, 16)), "dark": ((.45, .42, .4), SHELL),
                "accent": ((.4, .46, .42), (12, 12, 12)), "claw": BONE},
}
V = np.array


def sn(d): return math.sin(math.radians(d))
def cs(d): return math.cos(math.radians(d))
def tup(p): return tuple(float(x) for x in p)


def feather(s, base, d, ln, w, slot=None, droop=.0, n=(0, 1, 0), th=.012, k=.006):
    """A ragged flight feather: narrow quill, broad vane, torn tip."""
    b, d = V(base, float), V(d, float)
    d /= np.linalg.norm(d)
    s.add(ribbon([b, b + d*ln*.45 + V((0, .012, 0)), b + d*ln*.82 - V((0, droop*.5, 0)), b + d*ln - V((0, droop, 0))],
                 (w*.5, w, w*.8, .008), n, th), slot, k=k)


def eyes(c, joint, pts, slit=(.22, .75)):
    """Glowing eyes with a slit: pts = [(x, y, z, r)], mirrored; the slit faces forward and a little out."""
    it = []
    for x, y, z, r in pts:
        for s in (1., -1.):
            o = V((.45*s, .0, -.9))
            it += [((x*s, y, z), (r, r, r), "eye"), (tup(V((x*s, y, z)) + o*r*.82), (r*slit[0], r*slit[1], r*.3), "pupil")]
    c.balls(joint, "eyes", it, 10)


def stormwing(c):
    """A storm raptor: slate plumage in ragged layers, hooked beak, charged quills down its back, great talons."""
    c.detail = 1.35
    b = Sculpt("main")
    b.add(blob((0, .0, .05), (.19, .19, .37)))
    b.add(blob((0, -.04, -.17), (.2, .22, .22)), k=.08)                                  # keeled chest
    b.add(limb((0, .04, -.26), (0, .11, -.41), .14, .115), k=.07)
    b.paint(fur(blob((0, -.15, -.16), (.17, .16, .28)), .04, .03), "belly")
    for ring in range(2):                                                                 # storm ruff
        for k in range(10):
            a = 36*k + 18*ring; R = .115 + .03*ring; z = -.37 + .1*ring
            b.add(tip((sn(a)*R, .08 + cs(a)*R, z), (sn(a)*(R + .1), .06 + cs(a)*(R + .1), z + .21), .05), "dark" if k % 2 else "main", k=.02)
    for r in range(3):                                                                    # breast shingles
        for k in range(4):
            x = (k - 1.5)*.085 + .02*(r % 2)
            b.add(tip((x, -.15 - .02*r, -.28 + .13*r), (x*1.1, -.27 - .01*r, -.14 + .13*r), .045), "belly", k=.02)
    for s in (1., -1.):
        b.add(blob((.11*s, -.17, .07), (.085, .14, .11), (20, 0, 0)), k=.04)              # feathered thighs
        for k in range(3): b.add(tip((.11*s, -.22, .06 + .04*k), (.12*s, -.34, .13 + .04*k), .045), k=.02)
        chain(b, [(.115*s, -.24, .05), (.125*s, -.36, .0), (.125*s, -.42, -.03)], [.038, .03, .034], "accent", .01)
        for k in range(3):
            x = .125*s + (k - 1)*.062
            b.add(limb((.125*s, -.42, -.03), (x, -.43, -.12), .024, .022), "accent", k=.01)
            b.add(tip((x, -.425, -.12), (x*1.06, -.52, -.2), .024), "claw", k=.004)
        b.add(tip((.125*s, -.42, .0), (.125*s, -.51, .1), .024), "claw", k=.004)
    for k in range(5):                                                                    # charged quills
        z = -.2 + .12*k; y = .18 - .012*k*k
        for s in (1., -1.):
            b.add(tip((.055*s, y - .03, z), (.12*s, y + .2 - .02*k, z + .2), .02), "glow", k=.004)
            b.add(tip((.055*s, y - .05, z - .02), (.085*s, y + .07, z + .07), .034), "dark", k=.015)
    c.sculpt("Hips", "body", b, .006, 4600, spikes=("glow", "dark", "belly"))
    h = Sculpt("main")
    h.add(blob((0, .02, -.03), (.135, .12, .17)))
    h.add(blob((.075, .085, -.12), (.07, .026, .1), (14, -14, 20)), "dark", k=.02, sym=True)   # scowl
    chain(h, [(0, .02, -.15), (0, .025, -.26), (0, -.02, -.36)], [.075, .055, .032], "accent", .02)
    h.add(tip((0, -.005, -.35), (0, -.13, -.39), .034), "accent", k=.02)                  # hook
    h.add(limb((0, -.065, -.12), (0, -.085, -.28), .045, .018), "accent", k=.012)
    h.carve(blob((0, -.048, -.25), (.06, .013, .12), (-6, 0, 0)), k=.006, slot="pupil")   # parted bill
    h.carve(ball((.034, .045, -.26), .012), k=.005, slot="pupil", sym=True)
    for k in range(5):                                                                    # swept crest
        x = (k - 2)*.045
        h.add(tip((x, .09, -.04), (x*2., .25 - .03*abs(k - 2), .24 - .03*abs(k - 2)), .04), "dark", k=.02)
    for s in (1., -1.): h.add(tip((.03*s, .11, -.02), (.06*s, .3, .17), .016), "glow", k=.004)
    for k in range(3): h.add(tip((.1, -.02 - .03*k, .02), (.17, -.07 - .04*k, .16), .04), k=.02, sym=True)
    h.carve(ball((.1, .045, -.14), .036), k=.01, slot="dark", sym=True)
    c.sculpt("Head", "head", h, .0045, 2100, spikes=("dark", "glow"))
    eyes(c, "Head", [(.095, .045, -.142, .031)])
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main")
        chain(w, [(-.03*s, 0, -.0), (.18*s, .03, -.1), (.36*s, .02, -.07), (.5*s, 0, .0)], [.07, .055, .042, .025], k=.02)
        for k in range(7):                                                                # primaries, split like fingers
            yaw = 88 - 11*k; ln = (.4, .46, .43, .48, .4, .43, .36)[k]
            feather(w, (.38*s - .012*k*s, -.005*k, -.02 + .012*k), (sn(yaw)*s, 0, cs(yaw)), ln, .036, "dark" if k % 2 == 0 else "main", .03)
        for k in range(5):                                                                # secondaries
            feather(w, ((.06 + .065*k)*s, -.012, .0), (.16*s, 0, 1), (.27, .33, .3, .37, .34)[k], .042, "main" if k % 2 else "dark", .02)
        for k in range(6):                                                                # coverts
            feather(w, ((.03 + .07*k)*s, .022, -.05), (.25*s, 0, 1), .19 - .012*(k % 2), .045, "belly" if k % 2 else "main", .005)
        w.add(tip((.36*s, .02, -.1), (.42*s, .0, -.2), .022), "claw", k=.005)
        chain(w, [(.0*s, .052, -.05), (.1*s, .064, -.1), (.16*s, .07, -.06), (.27*s, .068, -.12), (.34*s, .06, -.06), (.5*s, .03, -.04)],
              [.011, .013, .011, .013, .011, .005], "glow", .003)                         # lightning vein
        c.sculpt(f"Wing{i}", "wing", w, .004, 2600, max_cell=.0075); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.35*s, 0, 0)), (f"Tip{i}", (.5*s, 0, 0))])
    t = Sculpt("main")
    t.add(limb((0, 0, -.08), (0, .0, .08), .085, .05))
    for k in range(5):
        a = (k - 2)*15
        feather(t, (.02*(k - 2), .004*(k % 2), .02), (sn(a), 0, cs(a)), .5 - .05*abs(k - 2), .045, "main" if k % 2 else "dark", .03)
    t.add(limb((0, .016, .05), (0, .014, .38), .011, .006), "glow", k=.003)
    c.sculpt("Tail0", "tail", t, .004, 1000, max_cell=.0075)
    c.paint_hide(TONES["stormwing"])


def gullrake(c):
    """A carrion gull gone to bone and beak: bald scabbed head on a naked neck, broken feathers, oversized talons."""
    c.detail = 1.9
    b = Sculpt("main")
    b.add(blob((0, .0, .03), (.135, .125, .27)))
    b.add(blob((0, -.06, -.1), (.07, .13, .17)), k=.05)                                  # breastbone
    for k in range(4): b.carve(limb((.06, -.04, -.14 + .07*k), (.12, .04, -.06 + .07*k), .008), k=.012, sym=True)   # ribs
    chain(b, [(0, .03, -.18), (0, .1, -.25), (0, .09, -.31)], [.075, .058, .052], "belly", .03)
    for k in range(9):                                                                    # ragged collar
        a = 40*k; b.add(tip((sn(a)*.075, .05 + cs(a)*.07, -.2), (sn(a)*.15, .04 + cs(a)*.14, -.07 + .02*(k % 2)), .04), "dark" if k % 3 == 0 else "main", k=.015)
    for k in range(5): b.add(tip((.03*(-1)**k, .1 - .006*k, -.06 + .07*k), (.05*(-1)**k, .17 - .01*k, .06 + .07*k), .032), k=.015)
    for s in (1., -1.): b.add(blob((.07*s, -.08, .0), (.05, .08, .07)), k=.03)
    c.sculpt("Hips", "body", b, .005, 1900, spikes=("main", "dark"))
    for i in range(2):
        s = side(c, f"Arm{i}"); f = Sculpt("accent")
        chain(f, [(0, .05, .02), (.01*s, -.06, .03), (0, -.14, -.02)], [.034, .022, .026], k=.01)
        for k in range(3):
            x = (k - 1)*.062
            f.add(limb((0, -.14, -.03), (x*.8, -.15, -.12), .021, .018), k=.01)
            f.add(tip((x*.8, -.145, -.12), (x*1.15, -.25, -.24), .021), "claw", k=.004)
        f.add(tip((0, -.14, .0), (0, -.24, .09), .019), "claw", k=.004)
        c.sculpt(f"Arm{i}", "foot", f, .004, 420)
    h = Sculpt("belly")                                                                   # bare skin
    h.add(blob((0, .01, -.03), (.088, .085, .11)))
    h.add(blob((.05, .055, -.07), (.045, .018, .05), (10, -15, 18)), k=.012, sym=True)
    chain(h, [(0, .015, -.1), (0, .025, -.2), (0, -.0, -.3)], [.046, .036, .026], "accent", .012)
    h.add(tip((0, .008, -.29), (0, -.085, -.325), .026), "accent", k=.014)
    h.add(limb((0, -.04, -.08), (0, -.062, -.24), .028, .012), "accent", k=.01)
    h.carve(blob((0, -.028, -.19), (.04, .011, .1), (-5, 0, 0)), k=.005, slot="pupil")
    for (x, y, z, r) in ((.05, .07, .0, .016), (-.03, .09, -.02, .013), (-.07, .03, .03, .015), (.02, .085, .05, .014)):
        h.add(ball((x, y, z), r), "dark", k=.008)                                         # scabs
    for k in range(5): h.add(tip(((k - 2)*.025, .07, .04), ((k - 2)*.05, .13 - .012*abs(k - 2), .15), .014), "dark", k=.008)
    h.carve(ball((.066, .022, -.095), .025), k=.007, slot="dark", sym=True)
    c.sculpt("Head", "head", h, .004, 1500, spikes=("dark",))
    eyes(c, "Head", [(.064, .022, -.097, .021)])
    for i in range(2):
        s = side(c, f"Wing{i}"); w = Sculpt("main")
        chain(w, [(-.02*s, 0, .0), (.18*s, .03, -.08), (.36*s, .015, -.08), (.5*s, 0, .0)], [.045, .036, .028, .018], k=.015)
        for k in range(6):                                                                # sickle primaries, one snapped
            yaw = 92 - 12*k; ln = (.42, .4, .22, .36, .31, .27)[k]
            feather(w, ((.42 - .022*k)*s, -.004*k, -.03 + .012*k), (sn(yaw)*s, 0, cs(yaw)), ln, .027, "dark" if k < 4 else "main", .03)
        for k in range(6): feather(w, ((.02 + .055*k)*s, -.008, -.01), (.2*s, 0, 1), (.2, .24, .13, .25, .22, .24)[k], .032, "dark" if k == 4 else "main", .02)
        for k in range(5): feather(w, ((.02 + .075*k)*s, .016, -.045), (.3*s, 0, 1), .13, .036, None, .0)
        c.sculpt(f"Wing{i}", "wing", w, .004, 1900, max_cell=.0075); c.bend_along(f"Wing{i}", [(f"Wing{i}", (.35*s, 0, 0)), (f"Tip{i}", (.5*s, 0, 0))])
    t = Sculpt("main")
    t.add(limb((0, 0, -.06), (0, 0, .06), .055, .03))
    for k in range(4):
        a = (k - 1.5)*17; feather(t, (.016*(k - 1.5), .004*(k % 2), .02), (sn(a), 0, cs(a)), (.28, .2, .25, .3)[k], .032, "dark" if k in (0, 3) else "main", .015)
    c.sculpt("Tail0", "tail", t, .004, 650, max_cell=.0075)
    c.paint_hide(TONES["gullrake"])


def siltmaw(c):
    """A sand-lamprey: armoured segments heaving out of broken ground, a jaw that opens in four toothed petals."""
    c.bend_along("Hips", [("Base", (0, -.36, 0)), ("Hips", (0, .5, 0))])
    c.detail = 1.55
    b = Sculpt("belly")
    b.add(limb((0, -.5, .05), (0, .7, -.06), .34, .24))
    for k in range(5):                                                                    # segments: collars that flare backwards
        y = -.2 + .21*k; R = .38 - .028*k; z = .035 - .022*k
        b.add(torus((0, y, z), R - .075, .078, (-6, 0, 0)), "main", k=.012)
        for j in range(7):                                                                # overlapping dorsal plates
            a = -84 + 28*j; d = V((sn(a), 0, cs(a)))
            b.add(blob(tup(V((0, y + .045, z)) + d*(R - .015)), (.115, .13, .045), (-16*cs(a), a, 0)), "accent", k=.006)
            if j in (1, 3, 5):
                b.add(tip(tup(V((0, y + .05, z)) + d*(R + .01)), tup(V((0, y + .17, z)) + d*(R + .14 - .012*k)), .045), "dark", k=.015)
    for k in range(9): b.carve(rbox((0, -.36 + .115*k, -.3), (.17, .008, .12), .004, (-6, 0, 0)), k=.02)   # belly folds
    for k in range(4): b.add(ball((.17, -.16 + .22*k, -.25), .024), "glow", k=.006, sym=True)               # aether pores
    for j in range(11):                                                                   # torn ground
        a = 360*j/11 + 9*(j % 3); R = .5 + .05*(j % 3); d = V((sn(a), 0, cs(a)))
        b.add(rbox(tup(d*R + V((0, -.4 + .02*(j % 2), 0))), (.13 + .02*(j % 2), .05, .1), .02, (24 + 8*(j % 3), a, 10*(j % 2))), "dark", k=.012)
        b.add(ball(tup(d*(R - .11) + V((0, -.42, 0))), .09), "dark", k=.05)
    b.carve(rbox((0, -1., 0), (1.2, .54, 1.2), 0.), k=.008)
    c.sculpt("Hips", "body", b, .007, 5200, spikes=("dark",))
    h = Sculpt("main")
    h.add(limb((0, -.24, .06), (0, -.03, -.08), .245, .25))
    h.add(limb((0, -.03, -.08), (0, -.03, -.24), .25, .235), k=.06)
    for j in range(5):                                                                    # skull plates
        a = -72 + 36*j; h.add(blob((sn(a)*.22, -.03 + cs(a)*.21, -.04), (.1, .045, .2), (8, 0, -a)), "accent", k=.008)
        h.add(tip((sn(a)*.24, -.03 + cs(a)*.23, .04), (sn(a)*.36, -.0 + cs(a)*.35, .23), .045), "dark", k=.012)
    h.carve(limb((0, -.03, -.2), (0, -.03, -.5), .15, .22), k=.02, slot="belly")
    for j in range(4):                                                                    # the four-petal jaw
        a = 45 + 90*j; r = V((cs(a), sn(a), 0.)); o = V((0, -.03, 0)); u = V((-sn(a), cs(a), 0.)); n = r*.86 + V((0, 0, .5))
        P = [o + r*.17 + V((0, 0, -.18)), o + r*.28 + V((0, 0, -.36)), o + r*.36 + V((0, 0, -.5)), o + r*.35 + V((0, 0, -.62))]
        h.add(ribbon(P, (.13, .155, .105, .02), n, .034), "main", k=.02)
        h.paint(ribbon([q - r*.035 - V((0, 0, .02)) for q in P], (.11, .13, .085, .02), n, .03), "belly")
        h.add(limb(tup(P[0] + r*.05), tup(P[2] + r*.035), .035, .022), "accent", k=.015)
        h.add(tip(tup(P[3] + V((0, 0, .02))), tup(P[3] - r*.17 + V((0, 0, -.07))), .032), "claw", k=.006)
        for m in range(3):
            q = P[0]*(1 - (m + 1)/3.4) + P[2]*((m + 1)/3.4)
            for e in (1., -1.): h.add(tip(tup(q + u*e*(.1 - .012*m) - r*.02), tup(q + u*e*(.075 - .012*m) - r*.135 + V((0, 0, -.03))), .022), "claw", k=.004)
    for k in range(12): h.add(tip((cs(30*k)*.155, -.03 + sn(30*k)*.155, -.25), (cs(30*k)*.065, -.03 + sn(30*k)*.065, -.29), .02), "claw", k=.004)
    c.sculpt("Head", "head", h, .005, 4600, spikes=("dark",))
    c.balls("Head", "throat", [((0, -.03, -.17), (.11, .11, .05), "glow")], 12)
    eyes(c, "Head", [(.17, .155, -.19, .032), (.225, .075, -.2, .024)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main")
        chain(a, [(-.06*s, .04, .04), (.07*s, -.02, -.06), (.12*s, -.2, -.12)], [.085, .078, .062], k=.02)
        a.add(blob((.1*s, -.05, -.07), (.085, .13, .075), (20, 0, 10*s)), "accent", k=.01)
        a.add(tip((.12*s, -.01, -.02), (.21*s, .09, .06), .035), "dark", k=.012)
        for k in (-1, 0, 1):                                                              # digging hooks
            q = V((.12*s + k*.052, -.22, -.15)); chain(a, [(.12*s, -.19, -.12), tup(q)], [.045, .032], k=.015)
            a.add(tip(tup(q), tup(q + V((k*.014, -.13, -.1))), .031), "claw", k=.006)
        c.sculpt(f"Arm{i}", "claw", a, .005, 900, spikes=("dark",))
    c.paint_hide(TONES["siltmaw"])


def reedlash(c):
    """A drowned reed-idol: a stalk of plaited reeds, rope-bound, whose seed head has split into a lipless maw."""
    c.bend_along("Hips", [("Base", (0, -.14, 0)), ("Hips", (0, .72, 0))])
    c.detail = 1.55
    r = Sculpt("belly")
    for j in range(4):                                                                    # plaited stalk
        pts = [(sn(90*j + 62*m)*(.085 - .005*m), -.08 + .19*m, cs(90*j + 62*m)*(.085 - .005*m)) for m in range(7)]
        chain(r, pts, [.075, .068, .064, .06, .058, .055, .05], "main" if j % 2 else "belly", .012)
    for y, R in ((.12, .155), (.5, .14), (.53, .138), (.86, .125)): r.add(torus((0, y, 0), R, .022, (6, 0, 5)), "accent", k=.006)   # rope
    for (a, y) in ((-30, .48), (25, .5), (160, .82)):                                     # hung charms
        d = V((sn(a), 0, -cs(a))); r.add(limb(tup(d*.15 + V((0, y, 0))), tup(d*.175 + V((0, y - .13, 0))), .009), "accent", k=.004)
        r.add(blob(tup(d*.178 + V((0, y - .17, 0))), (.03, .042, .03)), "claw", k=.004)
    r.add(blob((0, -.17, 0), (.36, .14, .36)), "dark", k=.06)
    for j in range(9):                                                                    # root mat
        a = 40*j + 12*(j % 2); d = V((sn(a), 0, cs(a))); u = V((cs(a), 0, -sn(a)))*(.06 if j % 2 else -.06)
        chain(r, [tup(d*.1 + V((0, .0, 0))), tup(d*.33 + u + V((0, -.1, 0))), tup(d*.5 - u*.4 + V((0, -.19, 0))), tup(d*.64 + u + V((0, -.25, 0)))], [.085, .062, .045, .02], "dark", .03)
    r.carve(rbox((0, -.4, 0), (1., .145, 1.), 0.), k=.008)
    c.sculpt("Hips", "root", r, .006, 4300)
    c.balls("Hips", "beads", [((sn(a)*.3, -.05 + .02*(a % 3), cs(a)*.3), (.035, .05, .035), "glow") for a in (40, 110, 200, 290, 335)], 8)
    bl = Sculpt("main")                                                                   # ring of blades
    for j in range(13):
        a = 360*j/13 + 7*(j % 3); d = V((sn(a), 0, cs(a))); t = (.95, .62, .8, .5, 1.0, .7)[j % 6]
        bl.add(ribbon([d*.16 + V((0, -.14, 0)), d*.25 + V((0, t*.5, 0)), d*.38 + V((0, t*.9, 0)), d*(.56 + .05*(j % 2)) + V((0, t*(.86 if j % 2 else .98), 0))],
                      (.03, .046, .034, .006), d*.95 + V((0, -.3, 0)), .011), "belly" if j % 3 == 0 else "main", k=.004)
    c.sculpt("Hips", "reeds", bl, .005, 3000, max_cell=.0085)
    h = Sculpt("dark")                                                                    # seed head
    h.add(blob((0, .28, .01), (.185, .34, .185)))
    h.add(limb((0, -.1, 0), (0, .04, 0), .085, .12), "belly", k=.04)
    h.paint(fur(blob((0, .28, .0), (.3, .5, .3)), .02, .03), "accent")
    h.carve(blob((0, .2, -.2), (.085, .235, .15)), k=.012, slot="pupil")                   # split open
    for s in (1., -1.):
        h.add(ribbon([(.03*s, -.06, -.14), (.1*s, .08, -.19), (.115*s, .24, -.2), (.06*s, .42, -.17)], (.02, .05, .05, .01), (.75*s, 0, -.66), .02), "belly", k=.01)   # husk lips
        for k in range(6):
            y = .01 + .072*k; x = .085*math.sqrt(max(.05, 1 - ((y - .2)/.25)**2))
            h.add(tip((x*s + .01*s, y, -.19), (-.012*s, y - .02, -.225), .017), "claw", k=.003)
    h.carve(ball((.115, .43, -.12), .042), k=.01, slot="pupil", sym=True)
    h.add(blob((.1, .48, -.125), (.07, .022, .05), (10, -20, 24)), "belly", k=.012, sym=True)
    for k in range(9):                                                                    # crown of thorns
        a = 40*k + 20; d = V((sn(a), 0, cs(a)))
        h.add(tip(tup(d*.13 + V((0, .47, .01))), tup(d*.27 + V((0, .63 + .04*(k % 2), .01))), .026), "claw", k=.005)
    h.add(tip((0, .56, .01), (0, .84, .03), .045), "belly", k=.01)
    c.sculpt("Head", "head", h, .005, 2700)
    c.balls("Head", "throat", [((0, .19, -.09), (.06, .16, .04), "glow")], 10)
    eyes(c, "Head", [(.115, .43, -.125, .033)])
    for i in range(2):
        s = side(c, f"Arm{i}"); w = Sculpt("main")
        pts = [(-.06*s, 0, 0), (.16*s, .04, -.01), (.32*s, -.07, -.02), (.52*s, -.3, -.06), (.65*s, -.54, -.1), (.62*s, -.66, -.2)]
        chain(w, pts, [.06, .056, .048, .04, .03, .02], k=.015)
        chain(w, [(x + .03*s*(-1)**m, y + .03, z - .02*(-1)**m) for m, (x, y, z) in enumerate(pts[:5])], [.03, .03, .027, .024, .016], "belly", .01)
        for m in range(1, 5):
            for t in (.25, .75):
                q = V(pts[m])*(1 - t) + V(pts[m + 1])*t; e = 1 if t < .5 else -1
                w.add(tip(tup(q), tup(q + V((.07*s*e, .045, -.07*e))), .02), "claw", k=.004)
        w.add(tip((.62*s, -.65, -.19), (.5*s, -.7, -.32), .035), "claw", k=.008)           # barb
        w.add(torus((.17*s, .03, -.01), .058, .014, (0, 0, 80)), "accent", k=.004)
        c.sculpt(f"Arm{i}", "whip", w, .005, 1050, max_cell=.0095); c.bend_along(f"Arm{i}", [(f"Arm{i}", (.32*s, -.07, -.02)), (f"Lash{i}", (.52*s, -.3, -.06))])
    c.paint_hide(TONES["reedlash"])


def brinecrab_sentinel(c):
    """A walking reef: wreck timber and coral grown into the shell, and a scarred claw the size of a gate."""
    c.detail = 1.2
    for i in range(6):
        jn = f"Leg{i}"; s = side(c, jn); g = Sculpt("dark")
        g.add(limb((0, 0, 0), (.34*s, .21, 0), .1, .088)); g.add(limb((.35*s, .2, 0), (.53*s, -.46, 0), .08, .05), k=.02)
        g.add(blob((.2*s, .17, 0), (.18, .07, .11), (0, 0, 32*s)), "main", k=.01)
        g.add(blob((.46*s, -.02, 0), (.065, .21, .095), (0, 0, 15*s)), "main", k=.01)
        g.add(tip((.34*s, .25, .0), (.44*s, .39, .02), .05), "accent", k=.015)
        for k in range(2): g.add(tip((.5*s, -.05 - .16*k, 0), (.63*s, -.0 - .16*k, 0), .032), "accent", k=.01)
        g.add(tip((.53*s, -.42, 0), (.58*s, -.62, 0), .055), "claw", k=.006)
        c.sculpt(jn, "leg", g, .007, 560, spikes=("accent",)); splay_bend(c, i, g, (.35*s, .2, 0), (.58*s, -.6, 0))
    b = Sculpt("main")
    b.add(blob((0, .1, .07), (.74, .3, .56)))
    b.add(blob((0, -.1, .05), (.57, .22, .5)), "dark", k=.05)
    for (x, y, z, rx, ry, rz) in ((-.3, .3, .02, .3, .17, .3), (.28, .27, .24, .32, .18, .27), (.3, .28, -.18, .26, .14, .22), (-.18, .28, .36, .3, .16, .2), (0, .36, .06, .2, .16, .3)):
        b.add(blob((x, y, z), (rx, ry, rz)), k=.03)                                       # craggy shell humps
    for j in range(13):                                                                   # broken rim
        a = -120 + 20*j; d = V((sn(a)*.76, 0, cs(a)*.58))
        b.add(blob(tup(d + V((0, .05, .06))), (.14, .05, .12), (0, a, 0)), "accent", k=.015)
        b.add(tip(tup(d + V((0, .05, .06))), tup(d*1.2 + V((0, .0 + .05*(j % 2), .06))), .055), "accent", k=.02)
    for s in (1., -1.):
        b.add(tip((.6*s, .07, -.36), (.8*s, .12, -.55), .06), "claw", k=.01); b.add(tip((.48*s, .12, -.45), (.58*s, .2, -.66), .05), "claw", k=.01)
        for k in range(3): b.paint(rbox((.6*s, -.04, -.12 + .2*k), (.14, .016, .05), 0., (0, 0, 20*s)), "glow")
    for (p, q, w) in (((-.62, .3, .34), (.16, .62, .2), .07), ((-.4, .24, .52), (.5, .5, .4), .06), ((-.46, .5, -.14), (-.2, .8, .3), .055)):
        p, q = V(p), V(q); u = (q - p)/np.linalg.norm(q - p); n = np.cross(u, (0, 0, 1.)); n /= np.linalg.norm(n)   # wreck timbers, snapped
        b.add(ribbon([p, q], (w, w), n, .03), "metal", k=.006)
        for e in (-1, 0, 1): b.add(tip(tup(q + np.cross(u, n)*e*w*.5), tup(q + np.cross(u, n)*e*w*.5 + u*(.1 + .05*(e == 0))), .026), "metal", k=.006)
        for t in (.2, .75): b.add(ball(tup(p + (q - p)*t + n*.032), .018), "dark", k=.003)
    for (x, y, z, sc) in ((.42, .42, .2, 1.), (.2, .42, -.2, .75), (-.5, .38, .0, .85)):   # branching coral
        for (dx, dz, hh) in ((0, 0, .34), (.13, .03, .25), (-.11, .07, .27), (.03, -.12, .2)):
            e = V((x + dx*sc*1.2, y + hh*sc, z + dz*sc*1.2)); chain(b, [(x, y, z), (x + dx*sc*.8, y + hh*.5*sc, z + dz*sc*.8), tup(e)], [.045*sc, .036*sc, .03*sc], "belly", .015)
            b.add(ball(tup(e), .038*sc), "belly", k=.012)
    for (x, z, r) in ((.05, .42, .06), (-.14, -.2, .055), (.58, .02, .055), (-.6, .2, .06), (.02, -.34, .05), (.5, -.2, .05)):
        y = .1 + .3*math.sqrt(max(.0, 1 - (x/.74)**2 - ((z - .07)/.56)**2)) + .04
        b.add(cyl((x, y - .06, z), (x*1.05, y + .06, z), r, .02), "belly", k=.015); b.carve(ball((x*1.05, y + .075, z), r*.55), k=.008, slot="dark")
    c.sculpt("Hips", "body", b, .009, 5000, spikes=("accent",))
    h = Sculpt("dark")
    h.add(blob((0, 0, -.05), (.27, .16, .17)))
    h.add(blob((0, .1, -.09), (.33, .065, .14), (10, 0, 0)), "main", k=.012)
    for k in range(5): h.add(tip(((k - 2)*.12, .12, -.16), ((k - 2)*.14, .17, -.3 + .03*abs(k - 2)), .04), "accent", k=.012)
    for s in (1., -1.):
        chain(h, [(.13*s, .06, -.12), (.17*s, .22, -.15), (.17*s, .37, -.14)], [.042, .032, .04], "dark", .02)   # eyestalks
        h.add(blob((.17*s, .455, -.115), (.066, .032, .075), (14, 0, -10*s)), "main", k=.01)
        for k in range(3): chain(h, [((.05 + .055*k)*s, -.06, -.17), ((.055 + .06*k)*s, -.17, -.24), ((.035 + .05*k)*s, -.27, -.23)], [.03, .024, .012], "accent", .008)
        chain(h, [(.1*s, -.0, -.17), (.24*s, .08, -.32), (.36*s, .03, -.46)], [.014, .01, .005], "accent", .006)
    h.carve(blob((0, -.07, -.21), (.07, .05, .06)), k=.01, slot="pupil")
    h.carve(ball((.17, .42, -.15), .05), k=.01, slot="pupil", sym=True)
    c.sculpt("Head", "head", h, .006, 1900, spikes=("accent",))
    eyes(c, "Head", [(.17, .42, -.152, .046)])
    a = Sculpt("main")                                                                    # the gate claw
    a.add(limb((0, 0, 0), (-.22, .06, -.3), .15, .14), "dark"); a.add(blob((-.12, .1, -.16), (.17, .11, .2), (0, 30, 0)), "main", k=.012)
    a.add(blob((-.5, .24, -.5), (.54, .41, .16), (0, 0, 8)), k=.04)
    for (x, y, r, q) in ((-.5, -.02, .42, .14), (-.5, .2, .46, .16), (-.5, .42, .4, .13)):  # overlapping plates
        a.add(blob((x, y, -.57), (r, q, .11), (14, 0, 8)), "main", k=.008)
    a.add(limb((-.88, .46, -.5), (-.99, .86, -.53), .17, .11), k=.05); a.add(tip((-.99, .84, -.53), (-.84, 1.14, -.53), .12), "accent", k=.03)
    a.add(limb((-.17, .5, -.5), (-.2, .82, -.53), .14, .095), k=.04); a.add(tip((-.2, .8, -.53), (-.4, 1.03, -.53), .1), "accent", k=.03)
    for k in range(5):
        y = .58 + .1*k
        a.add(tip((-.88 + .012*k, y, -.52), (-.7 + .02*k, y + .03, -.53), .055), "claw", k=.008)
        if k < 4: a.add(tip((-.25 - .02*k, y, -.52), (-.42 - .015*k, y + .03, -.53), .045), "claw", k=.008)
    for (p, q) in (((-.86, .34, -.68), (-.52, .04, -.7)), ((-.76, .42, -.68), (-.42, .12, -.72)), ((-.3, .5, -.66), (-.16, .24, -.62)), ((-.66, -.06, -.66), (-.44, -.14, -.62))):
        a.carve(limb(p, q, .014, .02), k=.012, slot="dark")                               # old wounds
    for j in range(7): a.add(tip((-.96 + .02*abs(j - 3), .36 - .09*j, -.52), (-1.1 + .04*abs(j - 3), .36 - .1*j, -.54), .045), "accent", k=.015)
    for (x, y, r) in ((-.78, .12, .055), (-.28, .02, .05), (-.4, .42, .05), (-.7, .5, .04), (-.2, .3, .042)):
        a.add(cyl((x, y, -.6), (x, y, -.71), r, .02), "belly", k=.015); a.carve(ball((x, y, -.725), r*.5), k=.008, slot="dark")
    for (x, y) in ((-.62, .3), (-.5, -.1), (-.34, .22)): a.add(ball((x, y, -.675), .026), "glow", k=.005)
    c.sculpt("Arm0", "claw", a, .008, 3300, spikes=("accent",))
    p = Sculpt("dark")
    p.add(limb((0, 0, 0), (0, -.1, -.28), .085, .065)); p.add(blob((0, -.03, -.14), (.085, .07, .15), (-18, 0, 0)), "main", k=.01)
    p.add(blob((0, -.1, -.4), (.1, .09, .14)), "main", k=.02)
    p.add(limb((.04, -.06, -.48), (.055, -.04, -.6), .048, .034), "main", k=.02); p.add(tip((.055, -.04, -.59), (.0, -.07, -.74), .034), "accent", k=.012)
    p.add(limb((-.03, -.15, -.48), (-.04, -.17, -.57), .036, .027), "main", k=.02); p.add(tip((-.04, -.17, -.56), (.01, -.14, -.69), .027), "accent", k=.01)
    for k in range(2): p.add(tip((-.05, -.02, -.36 - .08*k), (-.1, .07, -.33 - .08*k), .03), "accent", k=.01)
    c.sculpt("Arm1", "pincer", p, .005, 900, spikes=("accent",))
    c.paint_hide(TONES["brinecrab_sentinel"])


def tidepot(c):
    """A funerary amphora that has cracked open round its tenant: spined legs through the breaks, eyes in the dark."""
    c.detail = 1.5
    for i in range(4):
        jn = f"Leg{i}"; s = side(c, jn); z = 1. if c.joint[jn]["xform"][2] > 0 else -1.; g = Sculpt("dark")
        chain(g, [(-.08*s, -.02, -.05*z), (.1*s, .1, .03*z), (.23*s, .13, .07*z)], [.058, .056, .05], k=.015)
        chain(g, [(.23*s, .13, .07*z), (.33*s, -.1, .09*z), (.34*s, -.36, .08*z)], [.05, .044, .028], k=.015)
        g.add(blob((.15*s, .15, .04*z), (.1, .04, .06), (0, 0, 14*s)), "accent", k=.008); g.add(blob((.315*s, -.06, .09*z), (.045, .12, .058), (0, 0, 14*s)), "accent", k=.008)
        g.add(tip((.23*s, .16, .07*z), (.3*s, .26, .1*z), .03), "claw", k=.008)
        for k in range(2): g.add(tip((.34*s, -.1 - .1*k, .09*z), (.42*s, -.08 - .1*k, .11*z), .02), "claw", k=.005)
        g.add(tip((.34*s, -.34, .08*z), (.36*s, -.465, .08*z), .03), "claw", k=.005)
        c.sculpt(jn, "leg", g, .005, 620); splay_bend(c, i, g, (.23*s, .13, .07*z), (.36*s, -.46, .08*z))
    b = Sculpt("main")
    b.add(blob((0, .28, 0), (.39, .38, .39))); b.add(blob((0, .55, 0), (.27, .13, .27)), k=.07)
    b.add(cyl((0, .55, 0), (0, .79, 0), .17, .03), k=.05); b.add(torus((0, .8, 0), .19, .042), "accent", k=.012); b.add(torus((0, .68, 0), .175, .018), "accent", k=.006)
    b.add(cyl((0, -.13, 0), (0, .0, 0), .21, .03), k=.04); b.add(torus((0, -.1, 0), .215, .03), "accent", k=.01)
    b.paint(rbox((0, .44, 0), (.5, .022, .5), 0.), "dark"); b.paint(rbox((0, .13, 0), (.5, .02, .5), 0.), "accent")
    for k in range(16): b.paint(rbox((.39*sn(22.5*k), .37 + .02*(k % 2), .39*cs(22.5*k)), (.02, .035, .05), 0., (0, 22.5*k, 0)), "dark")   # mourning frieze
    b.add(blob((0, .28, -.375), (.085, .115, .04)), k=.02); b.add(blob((.035, .31, -.41), (.03, .012, .02), (0, 0, -8)), k=.006, sym=True)  # a sleeping face in relief
    b.add(limb((0, .31, -.41), (0, .25, -.425), .012, .018), k=.006)
    b.carve(limb((.02, .288, -.425), (.055, .292, -.415), .006), k=.006, slot="dark", sym=True); b.carve(limb((-.025, .215, -.415), (.025, .215, -.415), .006), k=.006, slot="dark")
    b.carve(cyl((0, .5, 0), (0, .95, 0), .135, .02), k=.015, slot="dark")
    b.carve(blob((0, .28, .0), (.33, .3, .33)), k=.006, slot="pupil")                      # it is hollow
    for s in (1., -1.):
        for z in (-1., 1.): b.carve(rbox((.26*s, -.0, .22*z), (.09, .1, .1), .01, (0, 45*s*z, 20*s)), k=.004, slot="dark")       # breaks round the legs
    b.carve(rbox((.31, .42, -.14), (.13, .09, .1), .0, (20, 35, 40)), k=.003, slot="dark"); b.carve(rbox((-.2, .74, .12), (.1, .1, .09), .0, (30, 20, 35)), k=.003, slot="dark")
    for pts in ([(.3, .5, -.26), (.2, .38, -.34), (.22, .24, -.36), (.12, .1, -.39), (.16, -.02, -.28)], [(-.2, .66, -.06), (-.27, .52, -.16), (-.3, .36, -.27), (-.24, .24, -.33), (-.3, .1, -.26)],
                [(-.1, .6, .22), (-.05, .4, .37), (-.16, .24, .36), (-.08, .06, .34)], [(-.3, .36, -.27), (-.39, .28, -.1), (-.37, .16, .06)]):
        for m in range(len(pts) - 1): b.carve(limb(pts[m], pts[m + 1], .011, .009), k=.004, slot="pupil")     # cracks
    for (yaw, y, r) in ((70, .08, .06), (128, .34, .05), (205, .1, .065), (250, .4, .045), (185, .26, .04), (100, .2, .04), (285, .02, .05)):
        rr = .39*math.sqrt(max(0., 1 - ((y - .28)/.38)**2)); n = V((sn(yaw), 0, cs(yaw))); at = V((0, y, 0)) + n*rr
        b.add(cyl(tup(at - n*.03), tup(at + n*.05), r, .02), "belly", k=.012); b.carve(ball(tup(at + n*.065), r*.55), k=.006, slot="dark")
    c.sculpt("Hips", "urn", b, .006, 4700)
    c.balls("Hips", "inside", [((.2, .36, -.1), (.06, .06, .06), "glow"), ((-.1, .5, .05), (.06, .06, .06), "glow")], 8)
    w = Sculpt("accent")
    for (yaw, ln, x) in ((60, .5, .05), (78, .34, .035), (215, .46, .05), (232, .3, .035), (320, .3, .03)):
        n = V((sn(yaw), 0, cs(yaw))); w.add(ribbon([n*.2 + V((0, .83, 0)), n*.27 + V((0, .68, 0)), n*.37 + V((0, .76 - ln*.6, 0)), n*.42 + V((0, .76 - ln, 0))], (x*.6, x, x*.8, .008), n, .01), k=.004)
    c.sculpt("Hips", "weed", w, .005, 800, max_cell=.008)
    h = Sculpt("dark")
    h.add(blob((0, .03, -.04), (.15, .12, .15))); h.add(blob((0, .12, .0), (.17, .07, .17), (-12, 0, 0)), "main", k=.01)   # a shard worn as a cap
    h.add(cyl((0, .14, .01), (0, .2, .02), .1, .01), "accent", k=.008); h.add(ball((0, .225, .02), .035), "accent", k=.01)
    chain(h, [(0, -.0, -.14), (0, -.03, -.26), (0, -.015, -.36)], [.06, .045, .055], "belly", .02); h.carve(ball((0, -.012, -.4), .038), k=.008, slot="pupil")
    for s in (1., -1.):
        chain(h, [(.07*s, .07, -.12), (.13*s, .18, -.17), (.12*s, .29, -.16)], [.03, .023, .03], "belly", .012); h.add(blob((.12*s, .345, -.14), (.047, .022, .052), (14, 0, -8*s)), "dark", k=.008)
        for k in range(3): chain(h, [((.05 + .03*k)*s, -.04, -.14), ((.07 + .035*k)*s, -.1, -.22), ((.05 + .03*k)*s, -.17, -.23)], [.018, .014, .007], "belly", .006)
    h.carve(ball((.12, .315, -.17), .037), k=.008, slot="pupil", sym=True)
    c.sculpt("Head", "head", h, .0045, 1700)
    eyes(c, "Head", [(.12, .315, -.172, .034)])
    for i in range(2):
        s = side(c, f"Arm{i}"); p = Sculpt("dark"); g = 1.25 if s > 0 else 1.
        chain(p, [(-.05*s, -.02, .04), (.06*s, -.0, -.07), (.04*s, -.14, -.17)], [.045, .044, .038], k=.012)
        o = V((.03*s, -.17, -.23)); at = lambda x, y, z: tup(o + V((x*s, y, z))*g)
        p.add(blob(tup(o), (.07*g, .062*g, .1*g)), "accent", k=.012)
        p.add(limb(at(.03, .02, -.06), at(.045, .02, -.13), .036*g, .027*g), "accent", k=.012); p.add(tip(at(.045, .02, -.125), at(.0, .0, -.22), .026*g), "claw", k=.008)
        p.add(limb(at(-.035, -.02, -.06), at(-.045, -.025, -.11), .027*g, .02*g), "accent", k=.01); p.add(tip(at(-.045, -.025, -.105), at(-.005, -.01, -.19), .02*g), "claw", k=.006)
        for k in range(2): p.add(tip(at(.05, .04, -.03 + .06*k), at(.08, .1, -.01 + .06*k), .02), "claw", k=.005)
        c.sculpt(f"Arm{i}", "pincer", p, .0045, 750)
    c.paint_hide(TONES["tidepot"])
