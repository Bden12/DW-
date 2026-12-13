"""Hand-modelled low-poly Wickfox forms (world coordinates: ground y=0, forward -z, character right +x)."""
import math

import numpy as np

from lowpoly import Part, emit


def _side(part_fn, c, joint0, joint1, what):
    for joint, sx in ((joint0, 1.0), (joint1, -1.0)):
        emit(c, joint, what, part_fn(sx))


def kit_head(c):
    o = c.origin("Head")
    W = lambda x, y, z: (x, o[1] + y, o[2] + z)      # head-local -> world
    p = Part()
    # skull + muzzle: a wedge with a flat top, flat cheeks and a pale underside
    path = [W(0, 0.0, 0.20), W(0, 0.015, 0.06), W(0, 0.0, -0.10), W(0, -0.045, -0.25), W(0, -0.075, -0.44)]
    rad = [(0.15, 0.16), (0.225, 0.18), (0.215, 0.17), (0.125, 0.105), (0.058, 0.062)]

    def sk(i, d):
        if d[1] < -0.45 and i >= 1:
            return "belly"
        if i >= 2 and d[1] < 0.15 and abs(d[0]) < 0.9:
            return "main"
        return "main"
    p.tube(path, rad, n=8, up=(0, 1, 0), slot_fn=sk, cap0=True, cap1=True, cap1_slot="accent", phase=math.pi / 8)
    # cheek ruff: flat blades sweeping back
    for sx in (1, -1):
        for (a, b, r) in (((0.19, -0.04, 0.02), (0.28, -0.09, 0.09), 0.05), ((0.17, -0.09, 0.05), (0.24, -0.16, 0.1), 0.04)):
            p.tube([W(sx * a[0], a[1], a[2]), W(sx * b[0], b[1], b[2])], [(r, r * 0.55), (r * 0.3, r * 0.2)], n=4,
                   up=(0, 0, 1), slot="belly", tip1=W(sx * (b[0] + 0.05), b[1] - 0.05, b[2] + 0.04), cap0=False)
    # top tuft
    p.tube([W(0, 0.12, 0.08), W(0, 0.2, 0.15)], [(0.06, 0.05), (0.03, 0.03)], n=4, up=(1, 0, 0), slot="belly",
           tip1=W(0, 0.3, 0.26), cap0=False)
    # brows: dark angled slabs, stern
    for sx in (1, -1):
        p.tube([W(sx * 0.03, 0.105, -0.185), W(sx * 0.185, 0.085, -0.115)], [(0.026, 0.02), (0.03, 0.024)], n=4, up=(0, 1, 0),
               slot="dark")
    # ears: tall blades, pale inside with an ember stripe, dark tips
    for sx in (1, -1):
        ep = [W(sx * 0.1, 0.12, 0.05), W(sx * 0.145, 0.27, 0.07), W(sx * 0.19, 0.44, 0.09)]
        er = [(0.09, 0.05), (0.075, 0.04), (0.04, 0.025)]

        def es(i, d):
            return "belly" if d[2] < -0.45 else "main"
        p.tube(ep, er, n=4, up=(0, 0, 1), slot_fn=es, tip1=W(sx * 0.215, 0.58, 0.1), cap0=False, cap1_slot="accent")
        p.tube([W(sx * 0.108, 0.14, 0.015), W(sx * 0.15, 0.3, 0.03), W(sx * 0.185, 0.42, 0.05)],
               [(0.026, 0.01), (0.022, 0.01), (0.012, 0.008)], n=4, up=(0, 0, 1), slot="glow", tip1=W(sx * 0.195, 0.47, 0.055),
               cap0=False)
    # forehead gem: dark diamond frame, ember diamond inside
    n = _u((0, 0.8, -0.6))
    g0 = np.array(W(0, 0.115, -0.135)) + _u((0, 0.8, -0.6)) * 0.035
    p.tube([g0 - n * 0.03, g0 + n * 0.02], [(0.06, 0.075), (0.06, 0.075)], n=4, up=(1, 0, 0), slot="accent")
    p.tube([g0 + n * 0.016, g0 + n * 0.04], [(0.04, 0.05), (0.022, 0.03)], n=4, up=(1, 0, 0), slot="glow")
    # eyes: slanted almond slabs with a slit pupil
    for sx in (1, -1):
        e0 = np.array(W(sx * 0.14, 0.035, -0.175))
        en = _u((sx * 0.82, 0.12, -0.56))
        p.tube([e0 - en * 0.04, e0 + en * 0.02], [(0.062, 0.042), (0.062, 0.042)], n=6, up=(0, 1, 0), slot="eye", roll=-sx * 14)
        p.tube([e0 + en * 0.016, e0 + en * 0.03], [(0.013, 0.036), (0.013, 0.036)], n=4, up=(0, 1, 0), slot="pupil", roll=-sx * 14)
    k = 1.32      # an oversized head: the kit reads as a cub
    p.v = [tuple(o + (np.array(v) - o) * k) for v in p.v]
    emit(c, "Head", "head", p)


def _u(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


def kit_body(c):
    p = Part()
    path = [(0, 0.50, 0.02), (0, 0.64, 0.0), (0, 0.80, -0.02), (0, 0.94, -0.04), (0, 1.04, -0.05)]
    rad = [(0.16, 0.15), (0.18, 0.16), (0.19, 0.16), (0.235, 0.165), (0.12, 0.10)]

    def bs(i, d):
        if d[2] < -0.45 and i <= 2:
            return "belly"
        if d[2] > 0.55 and i >= 1:
            return "dark"
        return "main"
    p.tube(path, rad, n=8, up=(0, 0, 1), slot_fn=bs, phase=math.pi / 8 * 0)
    # neck ruff: a ring of pale blades around the collar, longest at the chest
    for k in range(7):
        th = math.radians(-100 + k * 33)         # front half-ring
        x, z = math.sin(th) * 0.15, -math.cos(th) * 0.115
        ln = 0.12 - 0.04 * abs(k - 3) / 3
        p.tube([(x * 0.9, 1.03, -0.05 + z * 0.9), (x * 1.18, 0.98, -0.05 + z * 1.2)], [(0.065, 0.04), (0.055, 0.034)], n=4,
               up=(0, 0, 1), slot="belly", tip1=(x * 1.3, 1.03 - ln, -0.05 + z * 1.35), cap0=False)
    # ember core
    p.tube([(0, 0.78, -0.17), (0, 0.78, -0.185)], [(0.032, 0.04), (0.032, 0.04)], n=4, up=(1, 0, 0), slot="glow")
    # tail-root rump bulge hides the join
    p.tube([(0, 0.52, 0.12), (0, 0.55, 0.3)], [(0.13, 0.12), (0.08, 0.075)], n=8, up=(0, 1, 0), slot="main")
    emit(c, "Hips", "body", p)


def kit_arms(c):
    def build(sx):
        p = Part()
        X = lambda x: sx * x
        path = [(X(0.29), 0.95, -0.02), (X(0.36), 0.86, -0.02), (X(0.385), 0.72, -0.03), (X(0.385), 0.60, -0.05),
                (X(0.375), 0.48, -0.07), (X(0.375), 0.42, -0.08), (X(0.375), 0.35, -0.10)]
        rad = [(0.10, 0.10), (0.082, 0.078), (0.06, 0.058), (0.066, 0.062), (0.04, 0.04), (0.064, 0.07), (0.05, 0.06)]
        p.tube(path, rad, n=6, up=(0, 0, 1), slot_fn=lambda i, d: "dark" if i >= 4 else "main", cap0=False)
        for dx in (-0.03, 0.0, 0.03):     # claws
            p.tube([(X(0.375 + dx), 0.345, -0.125), (X(0.375 + dx), 0.31, -0.15)], [(0.014, 0.014), (0.01, 0.01)], n=3,
                   up=(0, 0, 1), slot="claw", tip1=(X(0.375 + dx), 0.275, -0.17), cap0=False)
        # elbow fur spike
        p.tube([(X(0.40), 0.70, -0.01), (X(0.42), 0.66, 0.05)], [(0.04, 0.03), (0.025, 0.02)], n=4, up=(1, 0, 0),
               slot="belly", tip1=(X(0.44), 0.6, 0.12), cap0=False)
        return p
    _side(build, c, "Arm0", "Arm1", "arm")


def kit_legs(c):
    def build(sx):
        p = Part()
        X = lambda x: sx * x
        path = [(X(0.19), 0.56, 0.02), (X(0.20), 0.42, -0.05), (X(0.20), 0.31, -0.03), (X(0.20), 0.21, 0.07),
                (X(0.20), 0.12, 0.09)]
        rad = [(0.125, 0.13), (0.10, 0.10), (0.068, 0.07), (0.056, 0.062), (0.04, 0.045)]
        p.tube(path, rad, n=6, up=(0, 0, 1), slot_fn=lambda i, d: "dark" if i >= 2 else "main", cap0=False)
        fp = [(X(0.20), 0.10, 0.09), (X(0.20), 0.05, -0.03), (X(0.20), 0.04, -0.15)]
        fr = [(0.05, 0.06), (0.058, 0.05), (0.05, 0.036)]
        p.tube(fp, fr, n=6, up=(0, 1, 0), slot="dark", cap0=False, cap1_slot="dark")
        for dx in (-0.03, 0.0, 0.03):
            p.tube([(X(0.20 + dx), 0.035, -0.15), (X(0.20 + dx), 0.03, -0.185)], [(0.014, 0.014), (0.01, 0.01)], n=3,
                   up=(0, 1, 0), slot="claw", tip1=(X(0.20 + dx), 0.022, -0.22), cap0=False)
        return p
    _side(build, c, "Leg0", "Leg1", "leg")


def kit_tail(c):
    stem = Part()
    pts = [(0, 0.58, 0.20), (0, 0.56, 0.40), (0, 0.53, 0.62)]
    stem.tube(pts, [(0.075, 0.075), (0.085, 0.085), (0.08, 0.08)], n=6, up=(1, 0, 0),
              slot_fn=lambda i, d: "main" if i == 0 else "dark", cap0=False)
    emit(c, "Tail0", "tail", stem)
    t1 = Part()
    t1.tube([(0, 0.53, 0.62), (0, 0.50, 0.80), (0, 0.47, 0.97)], [(0.08, 0.08), (0.085, 0.085), (0.075, 0.075)], n=6, up=(1, 0, 0),
            slot_fn=lambda i, d: "main" if i == 0 else "dark", cap0=False)
    emit(c, "Tail1", "tail", t1)
    # the plume: flame blades, tall in the middle, bowing outward and back
    f = Part()
    base = np.array([0.0, 0.50, 0.98])
    for ox, h, lean, r in ((0, 1.0, 0.30, 0.15), (0.12, 0.8, 0.26, 0.11), (-0.12, 0.8, 0.26, 0.11),
                           (0.24, 0.58, 0.2, 0.09), (-0.24, 0.58, 0.2, 0.09), (0.34, 0.38, 0.14, 0.07), (-0.34, 0.38, 0.14, 0.07)):
        side = 0.0 if ox == 0 else math.copysign(1, ox)
        b = base + np.array([ox * 0.4, 0, 0])
        mid = b + np.array([ox * 0.9, h * 0.5, lean * 0.4])
        top = b + np.array([ox * 1.1 + side * 0.04, h, lean])
        f.tube([b, mid, top], [(r, r * 0.6), (r * 0.85, r * 0.5), (r * 0.5, r * 0.3)], n=4, up=(0, 0, 1), slot="glow",
               tip1=top + np.array([0, 0.22 * h, 0.1 * lean + 0.06]), cap0=False)
    emit(c, "Tail2", "plume", f)


def cindrel_lowpoly(c):
    kit_body(c)
    kit_head(c)
    kit_arms(c)
    kit_legs(c)
    kit_tail(c)
