"""Shared anatomy and clothes for ShardFall's people (step 301): palettes, faces, hair, hands, legs, trunk,
sleeves, belts. build_people.py puts them together; people_kit.py holds the shapes, bones and colour baking.
"""
import math

import numpy as np

from people_kit import ARM, Person, ball, blob, curve, cyl, hairw, limb, moved, rbox, skirt, torso, torus

# slot: (sRGB colour, roughness, metallic, emission)
BASE = {
    "skin": ("e0a883", 0.62, 0, 0), "lip": ("c47866", 0.5, 0, 0), "mouth": ("4a1f1c", 0.8, 0, 0),
    "lash": ("2a1c18", 0.7, 0, 0), "sclera": ("f4efe6", 0.3, 0, 0), "iris": ("4a7a8c", 0.25, 0, 0),
    "pupil": ("0c0a0c", 0.15, 0, 0), "glint": ("ffffff", 0.2, 0, 0.5), "hair": ("3a2a20", 0.55, 0, 0),
    "cloth": ("5a7a4a", 0.85, 0, 0), "cloth2": ("3a4a5a", 0.85, 0, 0), "trim": ("d8b048", 0.6, 0, 0),
    "linen": ("e6dcc4", 0.9, 0, 0), "pants": ("4a4038", 0.9, 0, 0), "leather": ("6a4228", 0.6, 0, 0),
    "dark": ("33241c", 0.6, 0, 0), "boots": ("46301f", 0.5, 0, 0), "sole": ("1e1714", 0.9, 0, 0),
    "metal": ("a8b0ba", 0.35, 0.75, 0), "gold": ("dca646", 0.32, 0.75, 0), "glow": ("6fe6ff", 0.3, 0, 1.0),
    "paper": ("f0e6cc", 0.9, 0, 0),
}


def person(w=1.0, scale=1.0, **colors):
    """A Person with this palette: a hex string recolours a slot, a tuple replaces it."""
    pal = dict(BASE)
    for k, v in colors.items():
        pal[k] = (v, *pal[k][1:]) if isinstance(v, str) else v
    return Person(pal, w, scale)


def face(P, jaw=1.0, nose=1.0, cheeks=1.0, brow=1.0, smile=0.004, blush=0.35, ears=True, wrinkles=False, lashes=False):
    """Head, features, and eyes with working lids."""
    h = P.part("head", 0.0046, 2900, "skin", "Head", soft=0.02)
    h.add(blob((0, 1.64, 0.012), (0.106, 0.116, 0.12)))
    h.add(blob((0, 1.56, -0.026), (0.086 * jaw, 0.07, 0.084)), k=0.05)
    h.add(limb((0.066 * jaw, 1.55, 0.0), (0.028 * jaw, 1.513, -0.064), 0.03), k=0.035, sym=True, bone={"Head": 0.5, "Jaw": 0.5})
    h.add(blob((0, 1.512, -0.074), (0.036 * jaw, 0.027, 0.032)), k=0.028, bone="Jaw")
    h.add(blob((0.056, 1.573, -0.078), (0.032 * cheeks, 0.024 * cheeks, 0.026)), k=0.025, sym=True)
    h.add(blob((0.04, 1.633, -0.096), (0.038, 0.013 * brow, 0.02)), k=0.018, sym=True)
    h.add(limb((0, 1.612, -0.108), (0, 1.573, -0.13), 0.0115, 0.0155 * nose), k=0.016)
    h.add(ball((0, 1.567, -0.1325 - 0.004 * nose), 0.0175 * nose), k=0.01)
    h.add(blob((0.0155 * nose, 1.563, -0.12), (0.0115 * nose, 0.0095, 0.013)), k=0.008, sym=True)
    if ears:
        h.add(blob((0.11, 1.592, 0.014), (0.013, 0.034, 0.022), (12, -20, -8)), k=0.012, sym=True)
        h.carve(blob((0.122, 1.594, 0.008), (0.006, 0.02, 0.011), (12, -20, -8)), k=0.006, sym=True)
    h.carve(blob((0.041, 1.6, -0.121), (0.0275, 0.0195, 0.024)), k=0.012, sym=True)
    h.add(blob((0.042, 1.5795, -0.098), (0.025, 0.0065, 0.014), (0, 0, 5)), k=0.008, sym=True)    # lower lid
    smile += 0.0045
    h.add(curve([(-0.024, 1.5365 + smile * 0.6, -0.104), (-0.008, 1.54, -0.1145), (0, 1.5385, -0.1155), (0.008, 1.54, -0.1145), (0.024, 1.5365 + smile * 0.6, -0.104)], 0.0052, n=4), "lip", k=0.005)
    h.add(curve([(-0.02, 1.5305 + smile * 0.5, -0.104), (0, 1.5275, -0.113), (0.02, 1.5305 + smile * 0.5, -0.104)], 0.0056, n=4), "lip", k=0.005, bone="Jaw")
    h.carve(curve([(-0.031, 1.5325 + smile, -0.1), (-0.014, 1.5325, -0.116), (0.014, 1.5325, -0.116), (0.031, 1.5325 + smile, -0.1)],
                  0.0022, n=4), "mouth", k=0.002)
    if wrinkles:
        for y in (1.672, 1.688):
            h.carve(curve([(-0.04, y, -0.1), (0, y + 0.004, -0.11), (0.04, y, -0.1)], 0.002, n=4), k=0.006)
        h.carve(curve([(0.03, 1.565, -0.115), (0.044, 1.545, -0.102), (0.046, 1.528, -0.09)], 0.0022, n=4), k=0.008, sym=True)
    red, blush = "d0604a", blush * 0.65
    h.tint(blob((0.06, 1.567, -0.09), (0.016, 0.012, 0.02)), red, blush, 0.03, sym=True)
    h.tint(ball((0, 1.567, -0.14), 0.01), red, blush, 0.018)
    h.tint(blob((0.114, 1.592, 0.014), (0.01, 0.03, 0.02)), red, blush, 0.01, sym=True)
    for s, n in ((1, "R"), (-1, "L")):
        e = P.at("Eye" + n)
        r = 0.0225
        fwd = (0.07 * s, 0, -1)
        P.ball(e, r, "sclera", "Eye" + n, 10, fwd, (0, 100))
        P.ball(e, r * 1.012, "iris", "Eye" + n, 12, fwd, (0, 36))
        P.ball(e, r * 1.024, "pupil", "Eye" + n, 10, fwd, (0, 19))
        P.ball(e + np.array([0.0065, 0.0075, -0.0215]), 0.0032, "glint", "Eye" + n, 6)
        up = (0.1 * s, math.cos(math.radians(24)), math.sin(math.radians(24)))
        P.ball(e, r * 1.14, "skin", "Lid" + n, 12, up, (0, 88))
        P.ball(e, r * (1.22 if lashes else 1.17), "lash", "Lid" + n, 12, up, (80 if lashes else 84, 93))
    return h


def brows(P, thick=1.0, tilt=0, slot="hair", y=0.0):
    b = P.part("brows", 0.0036, 260, slot, "Brow")
    b.add(blob((0.026, 1.634 + y, -0.114), (0.019, 0.0068 * thick, 0.009), (0, -12, tilt)), k=0.006, sym=True)
    b.add(blob((0.053, 1.637 + y, -0.1), (0.018, 0.0052 * thick, 0.009), (0, -38, -14 + tilt)), k=0.01, sym=True)
    return b


def hair_cap(P, slot="hair", tris=1400, low=1.56, line=1.675, locks=9, vol=1.0):
    """Hair over the skull, combed back in locks, with a hairline at `line` in front."""
    h = P.part("hair", 0.0055, tris, slot, hairw)
    h.add(blob((0, 1.652, 0.022), (0.116 * vol, 0.116 * vol, 0.122 * vol)), bone="Head")
    h.add(blob((0, 1.6, 0.06), (0.104, 0.075, 0.08)), k=0.03, bone="Head")
    for i in range(locks):
        a = math.radians(-100 + 200 * i / max(locks - 1, 1))
        sx, cz = math.sin(a), -math.cos(a)
        h.add(curve([(0.02 * sx, 1.755, 0.03), (0.085 * sx, 1.748, 0.02 + 0.07 * cz), (0.117 * sx, 1.7, 0.015 + 0.115 * cz),
                     (0.117 * sx + 0.01 * np.sign(sx), 1.672 - 0.03 * abs(sx), 0.03 + 0.1 * cz)], 0.022, 0.008, n=5), k=0.008, bone="Head")
    h.carve(blob((0, line - 0.105, -0.125), (0.098, 0.1, 0.11)), k=0.012)
    h.carve(rbox((0, low - 0.1, -0.05), (0.2, 0.1, 0.085), 0.01), k=0.01)
    h.carve(blob((0.12, 1.585, 0.004), (0.03, 0.04, 0.034)), k=0.008, sym=True)
    return h


def hands(P, glove=None, scale=1.1):
    """Both hands with separate, gently curled fingers (two joints) and a thumb."""
    slot = glove or "skin"
    for n in "RL":
        h = P.part("hand" + n, 0.0042, 620, slot, "Hand" + n, soft=0.01)

        def put(shape, bone, k=0.008):
            if n == "L":
                shape = shape.mirror()
            h.add(P.hand(n, shape), k=k, bone=bone + n)
        q = scale
        put(limb((0, 0.03, 0), (0, -0.02, 0), 0.026, 0.026 * q), "Hand")
        put(blob((0.002, -0.05 * q, 0), (0.0205 * q, 0.046 * q, 0.04 * q)), "Hand", 0.02)
        put(blob((-0.008, -0.036 * q, -0.026 * q), (0.017 * q, 0.027 * q, 0.018 * q)), "Hand", 0.015)
        for i in range(4):
            z = (-0.0285 + 0.019 * i) * q
            ln = (0.9, 1.0, 0.95, 0.78)[i] * q
            r = (0.0115, 0.0118, 0.0114, 0.0102)[i] * q
            a, b, c = (0.002, -0.08 * q, z), (-0.003, -0.08 * q - 0.036 * ln, z * 1.03), (-0.016, -0.08 * q - 0.07 * ln, z)
            put(limb(a, b, r, r * 0.95), "FingA", 0.006)
            put(limb(b, c, r * 0.95, r * 0.8), "FingB", 0.004)
        put(limb((-0.008, -0.034 * q, -0.034 * q), (-0.014, -0.066 * q, -0.056 * q), 0.0135 * q, 0.012 * q), "Thumb", 0.01)
        put(limb((-0.014, -0.066 * q, -0.056 * q), (-0.02, -0.092 * q, -0.056 * q), 0.012 * q, 0.0095 * q), "Thumb", 0.004)
        if not glove:
            h.tint(P.hand(n, blob((0, -0.085, 0), (0.02, 0.012, 0.04))), "c8705a", 0.25, 0.02)


def legs(b, P, slot="pants", boot="boots", r=1.0, boot_top=0.36, cuff=None, shoe=1.0, wraps=None):
    """Trousers and boots, added to the body part."""
    th, sh, ft = P.at("ThighR"), P.at("ShinR"), P.at("FootR")
    b.add(limb(th + (0, -0.02, 0), sh, 0.087 * r, 0.062 * r), slot, k=0.03, bone="ThighR", sym=True)
    b.add(blob(sh + (0, 0.0, -0.012), (0.06 * r, 0.055, 0.058 * r)), slot, k=0.02, bone={"ThighR": 0.5, "ShinR": 0.5}, sym=True)
    b.add(limb(sh, ft + (0, 0.05, 0), 0.06 * r, 0.046 * r), slot, k=0.02, bone="ShinR", sym=True)
    b.add(blob((sh + ft) / 2 + (0.004, 0.06, 0.02), (0.056 * r, 0.1, 0.054 * r)), slot, k=0.03, bone="ShinR", sym=True)
    top = ft + (sh - ft) * ((boot_top - 0.1) / 0.4)
    b.add(limb(top + (0, -0.03, 0.004), ft + (0, 0.01, 0), 0.066 * r, 0.053), boot, k=0.008, bone="ShinR", sym=True)
    b.add(cyl(top + (0, 0.0, 0.004), top + (0, -0.045, 0.004), 0.077 * r, 0.014), cuff or boot, k=0.006, bone="ShinR", sym=True)
    b.add(blob(ft + (0, -0.03, 0.0), (0.052, 0.056, 0.066)), boot, k=0.03, bone="FootR", sym=True)
    b.add(blob(ft + (0.008, -0.053, -0.09), (0.054 * shoe, 0.044, 0.095)), boot, k=0.035, bone="FootR", sym=True)
    b.add(blob(ft + (0.008, -0.087, -0.085), (0.055 * shoe, 0.014, 0.098)), "sole", k=0.012, bone="FootR", sym=True)
    b.add(blob(ft + (0.002, -0.087, 0.0), (0.047 * shoe, 0.014, 0.062)), "sole", k=0.012, bone="FootR", sym=True)
    if wraps:
        for i in range(4):
            c = ft + (sh - ft) * (0.28 + 0.17 * i)
            b.add(torus(c + (0, 0, 0.004), 0.06 * r, 0.0075, (10 * (-1) ** i, 0, 8)), wraps, k=0.004, bone="ShinR", sym=True)


def trunk(b, P, slot="cloth", belly=0.0, chest=1.0, waist=1.0, neck="skin", bust=0.0):
    w = P.w
    b.add(blob((0, 0.925, 0.004), (0.14 * w, 0.1, 0.104 * w)), slot, bone=torso)
    b.add(limb((0, 0.97, 0), (0, 1.12, 0), 0.108 * w * waist, 0.118 * w * waist), slot, k=0.05, bone=torso)
    b.add(blob((0, 1.22, 0.0), (0.155 * w * chest, 0.135, 0.11 * w * chest)), slot, k=0.06, bone=torso)
    b.add(blob((0, 1.315, 0.012), (0.152 * w, 0.056, 0.076 * w)), slot, k=0.05, bone="Chest")
    if belly:
        b.add(blob((0, 1.04, -0.035 - 0.05 * belly), (0.13 * w + 0.03 * belly, 0.125, 0.1 + 0.05 * belly)), slot, k=0.07,
              bone={"Hips": 0.35, "Spine": 0.65})
    if bust:
        b.add(blob((0.055, 1.235, -0.075), (0.06, 0.056, 0.052 * bust)), slot, k=0.04, bone="Chest", sym=True)
    b.add(limb((0, 1.35, 0.016), (0, 1.5, 0.0), 0.06 * (0.5 + 0.5 * w), 0.054 * (0.5 + 0.5 * w)), neck, k=0.02, bone="Neck")


def arms(b, P, slot="cloth", r=1.0, fore=None, cuff=None, bare=False, flare=0.0):
    """Sleeves from the shoulder to the wrist; `bare` forearms in skin, `flare` a wide hanging cuff."""
    sh, el, wr = P.at("UpperArmR"), P.at("ForeArmR"), P.at("HandR")
    fore = fore or ("skin" if bare else slot)
    b.add(ball(sh + (-0.016, -0.004, 0), 0.057 * r), slot, k=0.05, bone={"Chest": 0.35, "UpperArmR": 0.65}, sym=True)
    b.add(limb(sh, el, 0.054 * r, 0.047 * r), slot, k=0.03, bone="UpperArmR", sym=True)
    d = wr - el
    if bare:
        b.add(limb(el, el + d * 0.94, 0.046 * r, 0.032 * r), fore, k=0.02, bone="ForeArmR", sym=True)
        b.add(blob(el + d * 0.25 + (0.004, 0, 0.004), (0.046 * r, 0.07, 0.046 * r), (0, 0, ARM)), fore, k=0.025, bone="ForeArmR", sym=True)
        b.add(cyl(el - d * 0.1, el + d * 0.06, 0.058 * r, 0.014), cuff or slot, k=0.006,
              bone={"UpperArmR": 0.5, "ForeArmR": 0.5}, sym=True)
    elif flare:
        b.add(limb(el, el + d * 0.9, 0.05 * r, (0.044 + 0.03 * flare) * r), fore, k=0.02, bone="ForeArmR", sym=True)
        b.add(limb(el + d * 0.82, el + d * 0.86 + np.array([-0.02, -0.07, 0.03]) * flare, 0.046 + 0.026 * flare, 0.02), fore, k=0.03, bone="ForeArmR", sym=True)
        b.add(torus(wr + d * -0.04, 0.05 + 0.022 * flare, 0.0115, (0, 0, ARM)), cuff or "trim", k=0.005, bone="ForeArmR", sym=True)
    else:
        b.add(limb(el, el + d * 0.92, 0.049 * r, 0.038 * r), fore, k=0.02, bone="ForeArmR", sym=True)
        b.add(cyl(el + d * 0.72, el + d * 0.96, 0.047 * r, 0.012), cuff or fore, k=0.005, bone="ForeArmR", sym=True)


def belt(b, P, slot="leather", y=0.955, r=1.0, h=0.026, buckle="metal", squash=0.8, z=0.0):
    b.add(skirt(y + h, y - h, 0.15 * P.w * r, 0.152 * P.w * r, squash, 1, 0.0, 0.01, c=(0, z)), slot, k=0.006, bone="Hips")
    if buckle:
        f = z - 0.152 * P.w * r * squash
        b.add(rbox((0, y, f - 0.004), (0.032, 0.029, 0.01), 0.007), buckle, k=0.003, bone="Hips")
        b.carve(rbox((0, y, f - 0.018), (0.017, 0.015, 0.01), 0.004), slot, k=0.003)


def pouch(b, c, s=1.0, slot="leather", rot=(0, 0, 0), bone="Hips"):
    b.add(moved(rbox((0, 0, 0), (0.036 * s, 0.042 * s, 0.026 * s), 0.014), rot, c), slot, k=0.006, bone=bone)
    b.add(moved(rbox((0, 0.02 * s, -0.004), (0.039 * s, 0.024 * s, 0.029 * s), 0.012), rot, c), "dark", k=0.003, bone=bone)
    b.add(moved(ball((0, 0.002, -0.034 * s), 0.0075), rot, c), "gold", k=0.002, bone=bone)


def strap(b, a, c, z, r=0.013, slot="leather"):
    """A strap over the shoulder at `a` to the opposite hip at `c`, front and back."""
    for sg in (-1, 1):
        b.add(curve([(a[0], a[1], 0.005), (a[0] * 0.8, a[1] - 0.06, sg * z), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, sg * (z + 0.018)),
                     (c[0], c[1], sg * z * 0.55)], r, n=6), slot, k=0.005, bone=torso)
