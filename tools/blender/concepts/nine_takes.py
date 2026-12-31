"""Step 655 (plan row BL9): the two rough blockouts on Patient Nine's design sheet. Not production.  $BPY nine_takes.py a|b <out_dir>
take_<k>.json beside each glb holds the slot colours the shot tool puts on it (tools/screenshot_nine.gd)."""
import sys, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R)
import json, math
from kit import *
from kit import Creature
from monsters import chain, side
from monsters_wild import V, cs, eyes, sn
import monsters_lab as M

COLOURS = {"a": {"main": "f4f0de", "belly": "e0a498", "dark": "3a2026"},
           "b": {"main": "f8dccd", "belly": "e0a498", "dark": "3a2026", "accent": "b5622c", "metal": "3c4448", "claw": "e4f4f2"}}


TONES = {**M.TONES["patient_nine"], "main": ((.72, .66, .62), M.FUR), "belly": ((.7, .56, .54), M.SKIN)}


def brain(h, at, w, l, top):
    """What the glass shows from above: two pale-pink lobes in a rim of light, under a steel cage."""
    x, y, z = at
    for e in (1., -1.):
        for k in range(3): h.add(blob((x + e*w*.42, y + top, z + (k - 1)*l*.52), (w*.4, .05, l*.33), (0, 20*e, 0)), "belly", k=.012)


def take_a(c):
    """Same hare, bleached: its feed rig fans out over the shoulders and the glass takes the whole crown of its skull."""
    was = c.sculpt
    def sculpt(joint, what, s, *a, **k):
        if what == "body":
            s.add(rbox((0, .5, .24), (.34, .05, .07), .03), "metal", k=.02)
            for e in (1., -1.):
                M.jar(s, (.24*e, .44, .26), (.58*e, .78, .42), .115)
                M.cable(s, [(.58*e, .78, .42), (.5*e, .92, .18), (.12*e, .62, -.02)], .032, "accent")
                M.cable(s, [(.4*e, .6, .36), (.54*e, .5, .0), (.2*e, .36, -.1)], .032, "dark")
        if what == "head":
            s.add(blob((0, .19, .0), (.17, .15, .19)), "glow", k=.004); brain(s, (0, .19, .0), .17, .19, .125); s.add(torus((0, .13, .0), .175, .03, (8, 0, 0)), "metal", k=.006)
            for q in (0, 90): s.add(torus((0, .17, .0), .17, .014, (90, q, 0)), "metal", k=.004)
        was(joint, what, s, *a, **k)
    c.sculpt = sculpt; hide = c.paint_hide; c.paint_hide = lambda tones: hide(TONES)
    M.patient_nine(c)


def take_b(c):
    """The one that broke out: it still wears the rim of its tank, a wide steel ring with the broken glass standing in it, the long
    pale body hunched through the middle, a big glass skull out in front and the ears swept back over the rim."""
    c.detail = 1.1
    for i in range(2):
        s = side(c, f"Leg{i}"); g = Sculpt("main")
        g.add(blob((.1*s, .06, .08), (.17, .3, .34), (-25, 0, 0))); g.add(limb((.06*s, -.06, -.12), (.05*s, -.2, -.19), .12, .07), k=.06)
        g.bone = f"Shin{i}"; g.add(limb((.05*s, -.2, -.17), (.05*s, -.27, .16), .07, .045), k=.03)
        g.bone = f"Foot{i}"; g.add(limb((.05*s, -.28, .17), (.06*s, -.375, -.2), .045, .06), k=.02)
        for k in range(3): x = .06*s + (k - 1)*.075; g.add(tip((x, -.37, -.22), (x*1.15, -.41, -.42), .035), "claw", k=.01)
        g.bone = None; M.stitches(g, [(.24*s, .2, -.12), (.27*s, .05, .1), (.22*s, -.06, .28)], .016, .06, (s, .3, 0))
        c.sculpt(f"Leg{i}", "leg", g, .007, 1600); c.bend(f"Leg{i}", g)
    b = Sculpt("main"); b.add(blob((0, .02, .12), (.24, .23, .27))); b.add(limb((0, .1, .12), (0, .36, .0), .18, .19), k=.08); b.add(blob((0, .4, -.06), (.27, .24, .27), (-28, 0, 0)), k=.07); b.add(blob((0, .5, .14), (.3, .2, .28)), k=.08); b.add(limb((0, .46, .0), (0, .54, -.16), .15, .12), k=.06)
    b.add(limb((.18, .38, -.12), (.2, .04, -.21), .12, .08), k=.05, sym=True); b.paint(blob((0, .24, -.26), (.16, .28, .14)), "belly")
    for k in range(5): b.add(tip((0, .46 - .11*k, .22 + .05*k), (0, .54 - .12*k, .38 + .06*k), .05), "dark", k=.02)
    C = V((0, .46, .1)); T = 16                                          # the tank's rim, tipped forward over the shoulders
    def on(a, r, h=0.): p = V((sn(a)*r, 0, -cs(a)*r)); return tuple(C + V((p[0], h*cs(T) - p[2]*sn(T)*-1, p[2]*cs(T) + -h*sn(T)*-1)))
    b.add(torus(tuple(C), .54, .07, (T, 0, 0)), "metal", k=.004); b.add(torus(on(0, 0, .07), .54, .03, (T, 0, 0)), "accent", k=.004)
    for a in (55, 125, 235, 305): b.add(limb(on(a, .16, -.05), on(a, .54), .05), "metal", k=.01)
    for k in range(13):                                                  # broken glass, tall behind and low in front so the head stays clear
        a = 40 + 280*k/12; back = (1 - cs(a))/2; h = (.16 + .5*back)*(1. if k % 2 else .68); p, q = V(on(a - 9, .54, .02)), V(on(a + 9, .54, .02)); m = V(on(a + (4 if k % 3 else -5), .6, h))
        b.add(ribbon([(p + q)/2, (p + q)/4 + m/2, m], (.1, .065, .006), tuple(V((sn(a), .1, -cs(a)))), .022), "claw" if k % 2 else "glow", k=.003)
    for s in (1., -1.): M.cable(b, [on(150*s, .54), (.42*s, .1, .5), (.16*s, -.05, .34)], .045, "dark"); M.cable(b, [on(100*s, .56), (.62*s, .2, .1), (.3*s, .1, -.05)], .036, "accent")
    c.sculpt("Hips", "body", b, .0075, 7600)
    h = Sculpt("main"); h.add(blob((0, .08, -.08), (.19, .16, .22))); h.add(limb((0, .03, -.2), (0, -.02, -.42), .125, .085), k=.05); h.add(limb((0, -.07, -.14), (0, -.12, -.36), .075, .05), "belly", k=.015); h.carve(blob((0, -.055, -.38), (.085, .024, .12)), k=.008, slot="pupil")
    h.add(blob((0, .2, -.03), (.2, .17, .23)), "glow", k=.004); brain(h, (0, .2, -.03), .2, .23, .145); h.add(torus((0, .14, -.03), .205, .032, (6, 0, 0)), "metal", k=.006)
    h.add(torus((0, .18, -.03), .2, .016, (90, 0, 0)), "metal", k=.004)
    for s in (1., -1.):
        h.add(tip((.03*s, -.03, -.47), (.032*s, -.2, -.49), .03), "claw", k=.004)
        E = [(.13*s, .16, .06), (.32*s, .36, .16), (.5*s, .5, .4), (.56*s, .46, .72)]
        if s < 0: E = [(.13*s, .16, .06), (.34*s, .34, .14), (.56*s, .3, .3)]                        # the docked ear, wired
        h.add(ribbon([V(p) for p in E], (.06, .12, .11, .02) if s > 0 else (.06, .11, .09), (.2*s, 1, -.3), .035), k=.02)
        if s < 0: h.add(cyl((.54*s, .3, .28), (.62*s, .29, .35), .075, .012), "metal", k=.006)
    h.carve(ball((.135, .07, -.23), .05), k=.01, slot="pupil", sym=True); c.sculpt("Head", "head", h, .0055, 4200); eyes(c, "Head", [(.132, .07, -.235, .042)])
    for i in range(2):
        s = side(c, f"Arm{i}"); a = Sculpt("main"); z = c.joint[f"Arm{i}"]["xform"][1]
        a.add(limb((0, .06, 0), (.03*s, -.22, .05), .085, .06)); a.add(limb((.03*s, -.22, .05), (.01*s, -z + .1, -.06), .06, .055), k=.02); a.add(cyl((.028*s, -.2, .045), (.02*s, -.36, .0), .08, .012), "metal", k=.006)
        for k in range(3): x = .01*s + (k - 1)*.06; a.add(limb((.01*s, -z + .1, -.07), (x*1.2, -z + .06, -.16), .04, .032), k=.012); a.add(tip((x*1.2, -z + .06, -.16), (x*1.5, -z + .01, -.34), .03), "claw", k=.004)
        c.sculpt(f"Arm{i}", "arm", a, .006, 1000); c.bend(f"Arm{i}", a, .015, {f"Arm{i}": ((0, .04, 0), (.03*s, -.2, .05)), f"Fore{i}": ((.03*s, -.24, .045), (.01*s, -.46, -.05)), f"Paw{i}": ((.01*s, -.53, -.1), (.01*s, -.57, -.27))})
    t = Sculpt("main"); t.add(blob((0, .03, .04), (.09, .1, .11))); M.cable(t, [(0, .05, .08), (.03, .1, .24), (-.02, .02, .4), (.02, -.12, .5)], .035, "dark"); c.sculpt("Tail0", "tail", t, .006, 700)
    c.paint_hide(TONES)


if __name__ == "__main__":
    rig = json.load(open(R + "/rig.json"))["patient_nine"]
    k = sys.argv[1]; c = Creature(rig, rig["colors"]); globals()["take_" + k](c)
    json.dump(COLOURS[k], open(os.path.join(sys.argv[2], f"take_{k}.json"), "w"))
    print(k, c.write(os.path.join(sys.argv[2], f"take_{k}.glb")), "triangles")
