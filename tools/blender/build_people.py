"""ShardFall's people (step 301): the camp's keepers, the scouts, the traveller and the Curio Trader.

    blender --background --factory-startup --python tools/blender/build_people.py -- [id ...]
    (or tools/sh/rebuild_people.sh <sheet_dir> [id ...]: builds, imports and renders the sheets)

One function per person, from the shared anatomy in people_parts.py and their own clothes, so each has
a silhouette you know from the game's high camera: hats, hair, shoulders and backs come first.
Output: art/people/<id>.glb. How they move: scripts/visuals/person_model.gd and person_moves.gd.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402

from people_kit import (ball, beardw, blob, brim, cape, capew, coatw, curve, cyl, hairw, limb, moved, rbox,  # noqa: E402
                        skirt, skirtw, torso, torus)
from people_parts import arms, belt, brows, face, hair_cap, hands, legs, person, pouch, strap, trunk  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "art", "people")


# --- The keepers ------------------------------------------------------------------------------------

def keeper_disk():
    """The disk runner: a lanky teen in a bright courier jacket, cap and headset, a rack of disks on their back."""
    P = person(0.9, 0.95, skin="e9b48e", hair="8a4a26", cloth="3f9a52", cloth2="2c3a44", trim="f2c83c", pants="38424e",
               boots="e8e4da", iris="4a8a4a", leather="54606a")
    h = face(P, jaw=0.92, nose=0.92, cheeks=1.05, smile=0.008, blush=0.45)
    h.tint(blob((0.05, 1.574, -0.1), (0.02, 0.006, 0.02)), "a8603c", 0.4, 0.006, sym=True)
    brows(P, 1.0, 6)
    hr = hair_cap(P, line=1.69, low=1.57)
    for x, y, z in ((0.05, 1.665, -0.115), (0.085, 1.65, -0.085), (-0.02, 1.668, -0.125), (-0.07, 1.655, -0.1)):
        hr.add(curve([(x * 0.9, 1.71, z * 0.8), (x, y + 0.02, z - 0.01), (x * 1.15, y - 0.018, z - 0.006)], 0.016, 0.004, n=5), k=0.006, bone="Head")
    for sx in (1, -1):
        hr.add(curve([(0.09 * sx, 1.6, 0.05), (0.11 * sx, 1.56, 0.07), (0.105 * sx, 1.52, 0.1)], 0.026, 0.006, n=5), k=0.012, bone="Head")
    hr.carve(rbox((0, 1.805, 0), (0.2, 0.1, 0.2), 0.0, (-5, 0, 0)), k=0.004)                       # nothing through the cap
    cp = P.part("cap", 0.0055, 1000, "cloth", "Head")
    cp.add(blob((0, 1.695, 0.016), (0.124, 0.092, 0.13)))
    cp.carve(rbox((0, 1.6, 0), (0.2, 0.085, 0.2), 0.0, (-5, 0, 0)), k=0.004)
    cp.add(blob((0, 1.692, -0.145), (0.088, 0.011, 0.085), (9, 0, 0)), "trim", k=0.008)
    cp.add(torus((0, 1.694, 0.014), 0.121, 0.01, (-5, 0, 0)), "cloth2", k=0.004)
    cp.add(cyl((0, 1.735, -0.108), (0, 1.74, -0.122), 0.027, 0.004), "metal", k=0.002)
    cp.add(ball((0, 1.737, -0.117), 0.0135), "glow", k=0.002)
    cp.add(ball((0, 1.787, 0.016), 0.011), "trim", k=0.004)
    hs = P.part("headset", 0.005, 700, "cloth2", "Head")
    hs.add(cyl((0.112, 1.6, 0.016), (0.146, 1.6, 0.016), 0.04, 0.012), sym=True)
    hs.add(torus((0.146, 1.6, 0.016), 0.024, 0.005, (0, 0, 90)), "glow", k=0.002, sym=True)
    hs.add(curve([(-0.138, 1.6, -0.01), (-0.125, 1.55, -0.07), (-0.07, 1.528, -0.12)], 0.006, n=6), k=0.004)
    hs.add(ball((-0.066, 1.527, -0.123), 0.011), "trim", k=0.003)
    b = P.part("body", 0.0088, 5200, "cloth", torso)
    legs(b, P, "pants", "boots", 0.92, boot_top=0.2, cuff="trim", shoe=1.12)
    trunk(b, P, "cloth")
    b.add(skirt(1.1, 0.885, 0.128, 0.152, 0.8, 8, 0.006), k=0.02, bone=torso)                        # boxy jacket
    b.add(skirt(0.915, 0.875, 0.146, 0.142, 0.8, 22, 0.004), "trim", k=0.005, bone="Hips")          # ribbed hem
    b.paint(rbox((0, 1.13, -0.16), (0.034, 0.2, 0.1), 0.0), "linen")                                 # open front, shirt
    b.add(curve([(0.037, 1.33, -0.09), (0.04, 1.2, -0.122), (0.036, 1.05, -0.112), (0.036, 0.89, -0.118)], 0.0085, n=6), "trim", k=0.005, sym=True)
    b.add(torus((0, 1.385, 0.012), 0.072, 0.024, (10, 0, 0)), "trim", k=0.01, bone={"Chest": 0.6, "Neck": 0.4})
    b.carve(blob((0, 1.4, -0.1), (0.032, 0.05, 0.05)), k=0.01)
    arms(b, P, "cloth", 0.95, cuff="trim")
    b.paint(moved(rbox((0, 0, 0), (0.09, 0.016, 0.09), 0.0), (0, 0, 25), P.at("UpperArmR") * 0.55 + P.at("ForeArmR") * 0.45), "trim", sym=True)
    pouch(b, (0.145, 0.9, -0.05), 0.95, "leather", (0, -70, 0))
    hands(P)
    rk = P.part("rack", 0.0065, 1600, "leather", "Chest")                                           # the disk rack
    rk.add(rbox((0, 1.17, 0.155), (0.105, 0.145, 0.04), 0.022))
    rk.add(rbox((0, 1.17, 0.2), (0.085, 0.12, 0.012), 0.008), "cloth2", k=0.004)
    for i, y in enumerate((1.335, 1.29, 1.245)):
        rk.add(cyl((0, y, 0.2 + i * 0.01), (0, y + 0.018, 0.2 + i * 0.01), 0.108, 0.005), "metal", k=0.002)
        rk.paint(torus((0, y + 0.009, 0.2 + i * 0.01), 0.108, 0.0062), "glow")
    for sx in (1, -1):
        rk.add(curve([(0.075 * sx, 1.28, 0.13), (0.098 * sx, 1.385, 0.03), (0.09 * sx, 1.28, -0.112), (0.1 * sx, 1.08, -0.06), (0.1 * sx, 1.05, 0.12)], 0.0125, n=6), k=0.004)
    d = P.part("disk", 0.0045, 560, "metal", "Float")                                               # the one they toss
    d.add(P.hand("R", cyl((-0.026, -0.1, -0.02), (-0.04, -0.1, -0.02), 0.072, 0.005)))
    d.paint(P.hand("R", cyl((0.0, -0.1, -0.02), (-0.06, -0.1, -0.02), 0.026, 0.001)), "glow")
    d.paint(P.hand("R", torus((-0.033, -0.1, -0.02), 0.058, 0.006, (0, 0, 90))), "trim")
    return P


def keeper_chip():
    """The circuitwright: slight and upright in a long teal lab coat, a huge bun stuck with chip pins, a loupe."""
    P = person(0.88, 0.97, skin="a5694a", hair="1c2036", cloth="1f7f86", cloth2="dfe9ec", trim="f08a3c", pants="2a3040",
               boots="28303c", iris="7a4a28", lip="8c4238", dark="20303a")
    face(P, jaw=0.88, nose=0.88, smile=0.005, lashes=True, blush=0.3)
    brows(P, 0.8, 8)
    hr = hair_cap(P, line=1.685, low=1.57, locks=11)
    hr.add(blob((0, 1.79, 0.07), (0.088, 0.078, 0.086)), k=0.02, bone="Head")                       # the bun
    for i in range(5):
        a = i * 1.257
        hr.add(curve([(0, 1.868, 0.07), (0.07 * math.cos(a), 1.845, 0.07 + 0.07 * math.sin(a)), (0.088 * math.cos(a + 0.8), 1.785, 0.07 + 0.086 * math.sin(a + 0.8)),
                      (0.06 * math.cos(a + 1.5), 1.735, 0.07 + 0.06 * math.sin(a + 1.5))], 0.02, 0.012, n=5), k=0.005, bone="Head")
    hr.add(curve([(0.098, 1.67, -0.06), (0.112, 1.61, -0.07), (0.1, 1.555, -0.075)], 0.011, 0.003, n=6), k=0.006, bone="Head", sym=True)
    pn = P.part("pins", 0.005, 800, "metal", "Head")
    pn.add(torus((0, 1.738, 0.066), 0.064, 0.0125, (-8, 0, 0)), "trim", k=0.002)
    for a, t in ((-0.7, 0.2), (0.05, 0.0), (0.8, 0.25)):
        e = np.array([0.15 * math.sin(a), 1.9 - 0.02 * abs(a), 0.11 + t * 0.2])
        pn.add(limb((0.03 * math.sin(a), 1.77, 0.07), e, 0.0065), k=0.002)
        pn.add(rbox(e, (0.021, 0.021, 0.007), 0.004, (20, 0, -math.degrees(a) * 0.7)), "glow" if a == 0.05 else "gold", k=0.002)
    pn.add(torus((-0.041, 1.599, -0.128), 0.029, 0.0062, (90, 10, 0)), "gold", k=0.002)              # the loupe
    pn.add(curve([(-0.07, 1.602, -0.12), (-0.112, 1.612, -0.05), (-0.12, 1.625, 0.03)], 0.005, n=6), "gold", k=0.002)
    b = P.part("body", 0.0088, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 0.85, boot_top=0.3, cuff="trim")
    trunk(b, P, "cloth", waist=0.85, chest=0.95, bust=0.7)
    b.add(skirt(1.02, 0.46, 0.1, 0.225, 0.8, 8, 0.016, seed=1.0, flare=1.1, split=(0, 0.05)), k=0.02, bone=coatw)
    b.paint(skirt(0.5, 0.4, 0.4, 0.4, 1.0, 1, 0), "trim")
    b.add(rbox((0, 1.17, -0.099), (0.062, 0.125, 0.015), 0.012, (4, 0, 0)), "cloth2", k=0.008, bone=torso)   # apron bib
    b.add(skirt(0.98, 0.6, 0.108, 0.17, 0.84, 5, 0.006, c=(0, -0.018)), "cloth2", k=0.004, bone=coatw)
    b.paint(rbox((0, 1.21, -0.12), (0.034, 0.034, 0.03), 0.0), "dark")
    b.paint(rbox((0, 1.21, -0.12), (0.021, 0.021, 0.03), 0.0), "glow")
    b.add(curve([(0.058, 1.29, -0.09), (0.075, 1.36, -0.03), (0.04, 1.395, 0.06)], 0.009, n=6), "cloth2", k=0.004, bone="Chest", sym=True)
    b.add(blob((0.05, 1.355, -0.062), (0.044, 0.015, 0.05), (28, 24, -20)), "cloth", k=0.008, bone="Chest", sym=True)   # collar points
    b.add(torus((0, 1.385, 0.02), 0.064, 0.017, (14, 0, 0)), "cloth", k=0.01, bone={"Chest": 0.6, "Neck": 0.4})
    belt(b, P, "leather", 0.975, 0.93, 0.018, None, 0.84)
    for i in range(3):
        b.add(limb((0.115, 1.01, -0.06 + 0.04 * i), (0.12, 0.9, -0.06 + 0.04 * i), 0.0085), ("metal", "trim", "gold")[i], k=0.003, bone="Hips")
    pouch(b, (-0.135, 0.935, -0.02), 0.95, rot=(0, 80, 0))
    arms(b, P, "cloth", 0.88, cuff="trim")
    hands(P, "dark", 1.02)
    d = P.part("chip", 0.004, 460, "dark", "HandR")
    d.add(P.hand("R", rbox((-0.034, -0.135, -0.04), (0.006, 0.04, 0.04), 0.004)))
    d.add(P.hand("R", rbox((-0.04, -0.135, -0.04), (0.006, 0.02, 0.02), 0.003)), "glow", k=0.001)
    for i in range(4):
        d.add(P.hand("R", rbox((-0.034, -0.11 - 0.0165 * i, -0.04), (0.003, 0.0035, 0.049), 0.002)), "gold", k=0.001)
    return P


def keeper_armory():
    """The armourer: a broad, bald, moustached veteran under great round pauldrons, a shield on his back."""
    P = person(1.24, 1.0, skin="c98a64", hair="6a3a20", cloth="96703e", cloth2="5a3a22", trim="d8a13a", pants="4c3b2c",
               boots="3a281c", iris="5a6a4a", metal="b4bac2")
    h = face(P, jaw=1.2, nose=1.25, brow=1.4, cheeks=1.15, smile=0.0, blush=0.5, wrinkles=True)
    h.tint(blob((0, 1.53, -0.06), (0.07, 0.03, 0.06)), "6a4a3a", 0.35, 0.03)
    h.tint(blob((0, 1.75, 0.0), (0.05, 0.02, 0.05)), "f0c0a0", 0.35, 0.04)
    brows(P, 1.8, -6)
    m = P.part("moustache", 0.0045, 1000, "hair", "Head")
    for sx in (1, -1):
        m.add(curve([(0.004 * sx, 1.552, -0.134), (0.035 * sx, 1.546, -0.13), (0.07 * sx, 1.525, -0.1), (0.092 * sx, 1.54, -0.085), (0.1 * sx, 1.562, -0.085)],
                    0.0165, 0.004, n=6), k=0.008)
        m.add(curve([(0.112 * sx, 1.63, 0.0), (0.113 * sx, 1.59, -0.035), (0.1 * sx, 1.55, -0.055)], 0.013, 0.006, n=5), k=0.006)
    m.add(curve([(-0.11, 1.6, 0.04), (-0.08, 1.585, 0.1), (0, 1.58, 0.128), (0.08, 1.585, 0.1), (0.11, 1.6, 0.04)], 0.021, n=6), k=0.01)
    b = P.part("body", 0.0095, 5600, "cloth", torso)
    legs(b, P, "pants", "boots", 1.12, boot_top=0.38, cuff="metal", shoe=1.12)
    trunk(b, P, "cloth", belly=0.7, chest=1.06)
    b.add(blob((0, 1.2, -0.018), (0.196, 0.15, 0.138)), "metal", k=0.008, bone="Chest")              # breastplate
    b.add(curve([(0, 1.335, -0.12), (0, 1.2, -0.166), (0, 1.075, -0.15)], 0.011, n=6), "trim", k=0.012, bone="Chest")
    b.add(torus((0, 1.1, -0.012), 0.168, 0.014, (6, 0, 0)), "trim", k=0.006, bone={"Chest": 0.6, "Spine": 0.4})
    b.add(torus((0, 1.375, 0.012), 0.09, 0.025, (8, 0, 0)), "cloth2", k=0.008, bone={"Chest": 0.7, "Neck": 0.3})
    b.add(skirt(0.98, 0.66, 0.17, 0.235, 0.86, 7, 0.01, seed=2, split=(0, 0.06)), "cloth2", k=0.01, bone=coatw)   # leather tassets
    for i in range(7):
        a = math.radians(-150 + 50 * i)
        b.add(ball((0.225 * math.sin(a), 0.71, -0.195 * math.cos(a)), 0.011), "trim", k=0.002, bone=skirtw)
    belt(b, P, "dark", 0.975, 0.97, 0.034, "gold", 0.9, -0.012)
    arms(b, P, "cloth", 1.18, bare=True, cuff="cloth2")
    el, wr = P.at("ForeArmR"), P.at("HandR")
    b.add(cyl(el * 0.55 + wr * 0.45, el * 0.05 + wr * 0.95, 0.053, 0.012), "metal", k=0.004, bone="ForeArmR", sym=True)   # vambraces
    b.add(torus(el * 0.5 + wr * 0.5, 0.05, 0.009, (0, 0, 25)), "trim", k=0.003, bone="ForeArmR", sym=True)
    hands(P, "cloth2", 1.22)
    pd = P.part("pauldrons", 0.0068, 1800, "metal", "Chest")
    sh = P.at("UpperArmR")
    for j, (dy, r) in enumerate(((0.03, 0.118), (-0.022, 0.108))):
        bone = {"Chest": 0.45 - 0.2 * j, "UpperArmR": 0.55 + 0.2 * j}
        c = sh + (0.014 + 0.018 * j, dy, 0)
        pd.add(blob(c, (r, r * 0.76, r * 1.08), (0, 0, -24)), k=0.004, bone=bone, sym=True)
        pd.paint(moved(torus((0, 0, 0), r, 0.013), (0, 0, -24), c + (-0.008, -0.024, 0)), "trim", sym=True)
    pd.carve(moved(rbox((0, -0.12, 0), (0.2, 0.1, 0.2), 0.0), (0, 0, -24), sh + (0.01, -0.02, 0)), k=0.004, sym=True)
    pd.add(ball(sh + (0.045, 0.115, 0), 0.021), "trim", k=0.006, bone={"Chest": 0.45, "UpperArmR": 0.55}, sym=True)
    s = P.part("shield", 0.0065, 1500, "cloth", "Chest")                                             # a round shield on his back
    s.add(moved(blob((0, 0, 0), (0.215, 0.215, 0.045)), (8, 0, 0), (0, 1.16, 0.19)))
    s.add(moved(torus((0, 0, 0), 0.21, 0.018, (90, 0, 0)), (8, 0, 0), (0, 1.16, 0.185)), "metal", k=0.004)
    s.add(moved(blob((0, 0, 0.04), (0.06, 0.06, 0.035)), (8, 0, 0), (0, 1.16, 0.19)), "metal", k=0.004)
    s.paint(moved(rbox((0, 0, 0), (0.02, 0.3, 0.1), 0), (8, 0, 45), (0, 1.16, 0.2)), "trim")
    s.paint(moved(rbox((0, 0, 0), (0.02, 0.3, 0.1), 0), (8, 0, -45), (0, 1.16, 0.2)), "trim")
    return P


def keeper_arms():
    """The arms dealer: a sharp-eyed duellist in a long navy coat and a wide plumed hat, an eyepatch, a blade to show."""
    P = person(0.98, 1.02, skin="d29c76", hair="17171f", cloth="2b3a66", cloth2="8a2f3e", trim="c8ccd6", pants="23242c",
               boots="1d1a1e", iris="6a8ac0", leather="3c2a22", gold="cfa24a")
    h = face(P, jaw=0.95, nose=1.05, brow=1.2, smile=0.007, blush=0.2)
    h.tint(blob((0, 1.528, -0.07), (0.06, 0.028, 0.06)), "5a4a48", 0.4, 0.025)
    brows(P, 1.1, -10)
    hr = hair_cap(P, line=1.68, low=1.54, locks=9)
    hr.add(curve([(0, 1.64, 0.13), (0.0, 1.57, 0.17), (0.015, 1.46, 0.175), (0.0, 1.34, 0.16), (0.01, 1.26, 0.165)], 0.034, 0.007, n=6), k=0.01, bone=hairw)
    hr.add(torus((0.002, 1.565, 0.168), 0.03, 0.009, (15, 0, 0)), "cloth2", k=0.003, bone="Hair0")
    hr.add(curve([(0, 1.515, -0.108), (0, 1.5, -0.112), (0, 1.478, -0.1)], 0.013, 0.004, n=5), k=0.005, bone="Jaw")   # chin beard
    hr.add(curve([(0.004, 1.5475, -0.125), (0.022, 1.545, -0.122), (0.04, 1.551, -0.108)], 0.005, 0.002, n=5), k=0.003, bone="Head", sym=True)
    ht = P.part("hat", 0.006, 1700, "cloth", "Head")
    ht.add(blob((0, 1.725, 0.02), (0.122, 0.1, 0.13)), k=0.02)
    ht.carve(blob((0, 1.835, 0.02), (0.04, 0.026, 0.13)), k=0.02)
    ht.add(brim((0, 1.69, 0.02), 0.1, lambda t: 0.212 + 0.015 * np.cos(t - 3.1),                     # a wide brim, pinned up on one side
                lambda t: 0.075 * np.maximum(0, np.cos(t - 1.9)) ** 1.5 + 0.014 * np.cos(2 * t)), k=0.016)
    ht.add(torus((0, 1.706, 0.02), 0.121, 0.0155), "cloth2", k=0.003)
    ht.add(curve([(-0.11, 1.72, 0.03), (-0.17, 1.79, 0.07), (-0.16, 1.84, 0.17), (-0.1, 1.82, 0.27)], 0.024, 0.005, n=8), "trim", k=0.004)   # plume
    ht.add(ball((-0.122, 1.715, 0.03), 0.016), "gold", k=0.002)
    ep = P.part("patch", 0.004, 420, "dark", "Head")
    ep.add(blob((-0.042, 1.6, -0.107), (0.03, 0.026, 0.012), (0, 18, 0)))
    ep.add(curve([(-0.07, 1.612, -0.1), (-0.112, 1.63, -0.02), (-0.1, 1.64, 0.06)], 0.0045, n=6), k=0.002)
    ep.add(curve([(-0.03, 1.615, -0.114), (0.02, 1.655, -0.118), (0.07, 1.675, -0.095)], 0.0042, n=6), k=0.002)
    b = P.part("body", 0.009, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 0.92, boot_top=0.44, cuff="leather")
    trunk(b, P, "cloth", waist=0.92)
    b.add(skirt(1.02, 0.33, 0.118, 0.275, 0.82, 8, 0.02, seed=0.4, flare=1.15, split=(0, 0.13)), k=0.02, bone=coatw)
    b.paint(skirt(0.365, 0.3, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.add(rbox((0, 1.17, -0.108), (0.05, 0.16, 0.014), 0.012, (2, 0, 0)), "cloth2", k=0.01, bone=torso)         # waistcoat
    b.add(curve([(0.1, 1.375, 0.0), (0.085, 1.33, -0.085), (0.055, 1.2, -0.128), (0.05, 1.0, -0.118)], 0.018, 0.012, n=6), "trim", k=0.008, bone=torso, sym=True)
    for i in range(4):
        b.add(ball((0.018, 1.25 - 0.062 * i, -0.126), 0.0078), "gold", k=0.002, bone=torso)
    b.add(blob((0, 1.345, -0.08), (0.042, 0.032, 0.026)), "linen", k=0.01, bone="Chest")                        # cravat
    b.add(blob((0, 1.295, -0.107), (0.03, 0.04, 0.02)), "linen", k=0.01, bone="Chest")
    b.add(cape(1.47, 1.35, 0.112, 0.086, 130, 138, 0.012, 1, 0.0, 0.0, 0.95), "cloth", k=0.01, bone={"Chest": 0.75, "Neck": 0.25})   # standing collar
    belt(b, P, "leather", 0.96, 0.96, 0.024, "gold", 0.84)
    arms(b, P, "cloth", 0.98, cuff="trim")
    b.add(blob(P.at("UpperArmR") + (0.012, 0.045, 0), (0.07, 0.022, 0.07), (0, 0, -22)), "gold", k=0.006, bone={"Chest": 0.4, "UpperArmR": 0.6}, sym=True)
    hands(P, "dark", 1.08)
    sc = P.part("scabbard", 0.006, 800, "leather", {"Hips": 0.75, "SkirtL": 0.25})
    sc.add(limb((-0.17, 0.95, -0.06), (-0.3, 0.56, 0.22), 0.021, 0.014))
    sc.add(limb((-0.17, 0.95, -0.06), (-0.145, 1.02, -0.11), 0.013), "dark", k=0.003)
    sc.add(torus((-0.163, 0.968, -0.074), 0.036, 0.007, (40, 0, -20)), "gold", k=0.003)
    sc.add(ball((-0.142, 1.03, -0.116), 0.018), "gold", k=0.003)
    sc.add(ball((-0.3, 0.56, 0.22), 0.018), "gold", k=0.004)
    d = P.part("blade", 0.0045, 700, "metal", "HandR")                                               # a dagger, forward out of the fist
    d.add(P.hand("R", limb((-0.026, -0.092, 0.05), (-0.026, -0.092, -0.07), 0.0125)), "cloth2")
    d.add(P.hand("R", ball((-0.026, -0.092, 0.058), 0.017)), "gold", k=0.002)
    d.add(P.hand("R", rbox((-0.026, -0.092, -0.076), (0.012, 0.046, 0.009), 0.006)), "gold", k=0.002)
    d.add(P.hand("R", rbox((-0.026, -0.092, -0.2), (0.0055, 0.02, 0.12), 0.004)), k=0.002)
    d.add(P.hand("R", limb((-0.026, -0.092, -0.31), (-0.026, -0.092, -0.355), 0.0175, 0.002)), k=0.004)
    return P


def keeper_forge():
    """The smith: a bare-armed mountain in a scorched apron, a braided red beard, goggles up, a great hammer."""
    P = person(1.34, 1.03, skin="a86c4a", hair="b0431e", cloth="7a4a2a", cloth2="4a2e20", trim="f09030", pants="3a322e",
               boots="2a2220", iris="6a4a2a", metal="8c929c", glow=("ffb050", 0.4, 0, 1.0))
    h = face(P, jaw=1.22, nose=1.35, brow=1.5, cheeks=1.2, smile=0.003, blush=0.55)
    h.tint(blob((-0.07, 1.6, -0.06), (0.02, 0.03, 0.03)), "3a2a26", 0.5, 0.02)
    brows(P, 1.9, -4)
    bd = P.part("beard", 0.0055, 2000, "hair", beardw)
    bd.add(blob((0, 1.505, -0.065), (0.096, 0.055, 0.062)), k=0.02, bone="Jaw")
    for sx in (1, -1):
        bd.add(curve([(0.115 * sx, 1.64, 0.0), (0.114 * sx, 1.57, -0.03), (0.08 * sx, 1.51, -0.065)], 0.021, 0.028, n=5), k=0.015, bone={"Head": 0.6, "Jaw": 0.4})
        bd.add(curve([(0.004 * sx, 1.552, -0.136), (0.034 * sx, 1.545, -0.132), (0.066 * sx, 1.518, -0.12), (0.075 * sx, 1.48, -0.125)], 0.017, 0.006, n=5), k=0.006, bone="Head")
        for i in range(5):                                                                           # two braids
            t = i / 4
            bd.add(blob((0.042 * sx + 0.008 * math.sin(i * 3), 1.47 - 0.036 * i, -0.125 - 0.012 * math.sin(t * 3)), (0.027 - 0.0025 * i, 0.025, 0.024), (0, 0, 24 * (-1) ** i)), k=0.005)
        bd.add(torus((0.042 * sx, 1.308, -0.128), 0.016, 0.009), "gold", k=0.002, bone="Beard")
        bd.add(curve([(0.042 * sx, 1.305, -0.128), (0.044 * sx, 1.27, -0.128)], 0.016, 0.004, n=3), k=0.004, bone="Beard")
    bd.add(curve([(0, 1.5, -0.12), (0, 1.45, -0.135), (0, 1.395, -0.13)], 0.034, 0.007, n=5), k=0.01)
    bd.carve(blob((0, 1.533, -0.125), (0.022, 0.009, 0.03)), k=0.006)
    hr = P.part("hair", 0.006, 900, "hair", "Head")                                                  # a short top crest
    for i in range(6):
        a = -0.75 + 2.4 * i / 5
        c = np.array([0, 1.64 + 0.118 * math.cos(a), 0.012 + 0.122 * math.sin(a)])
        o = np.array([0, math.cos(a), math.sin(a)])
        hr.add(limb(c, c + o * 0.045 + (0, 0, 0.025), 0.03, 0.012), k=0.012)
    gl = P.part("goggles", 0.0045, 900, "dark", "Head")
    gl.add(torus((0, 1.684, 0.012), 0.107, 0.012, (9, 0, 0)))
    gl.add(cyl((0.043, 1.7, -0.098), (0.047, 1.708, -0.128), 0.034, 0.006), "gold", k=0.004, sym=True)
    gl.paint(cyl((0.046, 1.706, -0.122), (0.049, 1.712, -0.15), 0.024, 0.001), "glow", sym=True)
    gl.add(limb((-0.02, 1.704, -0.118), (0.02, 1.704, -0.118), 0.008), "gold", k=0.003)
    b = P.part("body", 0.0098, 5600, "cloth", torso)
    legs(b, P, "pants", "boots", 1.18, boot_top=0.34, cuff="metal", shoe=1.2)
    trunk(b, P, "cloth", belly=1.0, chest=1.08)
    b.add(blob((0, 1.35, 0.03), (0.19, 0.05, 0.085)), "skin", k=0.03, bone="Chest")                  # neck and shoulders
    b.add(skirt(1.1, 0.5, 0.165, 0.235, 0.98, 6, 0.012, seed=1.2, c=(0, -0.035)), "cloth2", k=0.01, bone=coatw)   # the apron
    b.add(blob((0, 1.17, -0.085), (0.135, 0.15, 0.072)), "cloth2", k=0.01, bone=torso)               # apron bib
    b.add(curve([(0.09, 1.27, -0.12), (0.12, 1.37, -0.03), (0.06, 1.38, 0.08), (0, 1.2, 0.135)], 0.0145, n=6), "dark", k=0.004, bone="Chest", sym=True)
    b.add(torus((0.09, 1.268, -0.132), 0.018, 0.006, (90, 0, 0)), "gold", k=0.002, bone="Chest", sym=True)
    b.tint(blob((0.05, 0.75, -0.25), (0.08, 0.1, 0.06)), "1a1210", 0.7, 0.07)
    b.tint(blob((-0.08, 1.12, -0.18), (0.04, 0.05, 0.05)), "1a1210", 0.6, 0.05)
    belt(b, P, "dark", 0.93, 1.02, 0.032, "gold", 1.0, -0.035)
    arms(b, P, "skin", 1.26, bare=True, cuff="skin")
    sh, el, wr = P.at("UpperArmR"), P.at("ForeArmR"), P.at("HandR")
    b.add(blob(sh * 0.5 + el * 0.5 + (0, 0, -0.012), (0.07, 0.085, 0.072), (0, 0, 25)), "skin", k=0.03, bone="UpperArmR", sym=True)
    b.add(cyl(el * 0.6 + wr * 0.4, el * 0.04 + wr * 0.96, 0.058, 0.014), "cloth2", k=0.004, bone="ForeArmR", sym=True)
    for t in (0.5, 0.2):
        b.add(torus(el * t + wr * (1 - t), 0.056, 0.008, (0, 0, 25)), "gold", k=0.003, bone="ForeArmR", sym=True)
    b.paint(moved(cyl((0, -0.02, 0), (0, 0.02, 0), 0.1, 0.0), (0, 0, 25), sh * 0.62 + el * 0.38), "cloth2", sym=True)   # arm bands
    hands(P, "cloth2", 1.35)
    tg = P.part("tongs", 0.006, 500, "metal", "Hips")
    tg.add(curve([(-0.2, 0.95, 0.0), (-0.225, 0.8, 0.0), (-0.21, 0.62, 0.02)], 0.009, n=5))
    tg.add(curve([(-0.2, 0.95, 0.03), (-0.225, 0.8, 0.02), (-0.24, 0.62, 0.02)], 0.009, n=5), k=0.004)
    hm = P.part("hammer", 0.0062, 1400, "dark", "HandR")                                             # the great hammer
    hm.add(P.hand("R", limb((-0.034, -0.1, 0.17), (-0.034, -0.1, -0.5), 0.0165)))
    hm.add(P.hand("R", rbox((-0.034, -0.1, -0.52), (0.062, 0.115, 0.062), 0.014)), "metal", k=0.004)
    hm.add(P.hand("R", rbox((-0.034, -0.1, -0.52), (0.067, 0.03, 0.067), 0.008)), "gold", k=0.003)
    hm.paint(P.hand("R", cyl((0.0, -0.1, -0.52), (0.1, -0.1, -0.52), 0.022, 0.001)), "glow")
    hm.add(P.hand("R", ball((-0.034, -0.1, 0.18), 0.026)), "gold", k=0.003)
    for i in range(4):
        hm.add(P.hand("R", torus((-0.034, -0.1, 0.1 - 0.05 * i), 0.018, 0.006, (90, 0, 0))), "leather", k=0.003)
    return P


def keeper_shrine():
    """The shrine keeper: tall and serene in an ivory robe, silver hair to the waist, a sun-ring behind the
    head, a light held between both hands."""
    P = person(0.9, 1.03, skin="c99676", hair="c9cede", cloth="f0e6d0", cloth2="3f6f8c", trim="dca63c", iris="7aa6d8", lip="a85c50",
               lash="3a3040")
    face(P, jaw=0.88, nose=0.9, smile=0.005, lashes=True, blush=0.3)
    brows(P, 0.7, 10)
    hr = hair_cap(P, line=1.688, low=1.54, locks=9, vol=1.02, tris=2200)
    for i in range(7):
        a = math.radians(-66 + 22 * i)
        sx, cz = math.sin(a), math.cos(a)
        hr.add(curve([(0.1 * sx, 1.66, 0.03 + 0.09 * cz), (0.118 * sx, 1.52, 0.03 + 0.12 * cz), (0.13 * sx, 1.36, 0.04 + 0.125 * cz),
                      (0.1 * sx, 1.16, 0.045 + 0.135 * cz), (0.075 * sx, 1.02, 0.05 + 0.13 * cz)], 0.034, 0.007, n=6), k=0.01)

    def front(p):
        t = np.clip((p[:, 1] - 1.35) / 0.2, 0, 1)
        return {"Head": t, "Chest": 1 - t}
    hr.add(curve([(0.1, 1.66, -0.05), (0.12, 1.57, -0.06), (0.118, 1.45, -0.075), (0.1, 1.3, -0.118), (0.092, 1.2, -0.125)], 0.018, 0.005, n=6), k=0.008,
           bone=front, sym=True)
    hl = P.part("halo", 0.0055, 1500, "gold", "Head")                                                # the sun-ring
    c = np.array([0, 1.7, 0.115])
    hl.add(torus(c, 0.165, 0.0095, (90, 0, 0)))
    for i in range(9):
        a = math.radians(-100 + 25 * i)
        o = np.array([math.sin(a), math.cos(a), 0])
        hl.add(limb(c + o * 0.165, c + o * (0.235 if i % 2 == 0 else 0.205), 0.0105, 0.003), k=0.004)
    hl.add(torus((0, 1.685, 0.012), 0.121, 0.0075, (-8, 0, 0)), k=0.002)
    hl.add(blob((0, 1.702, -0.112), (0.013, 0.021, 0.009)), "glow", k=0.002)
    hl.add(limb((0.1, 1.7, 0.06), (0.145, 1.71, 0.11), 0.007), k=0.004, sym=True)
    b = P.part("body", 0.0095, 5200, "cloth", torso)
    b.add(limb(P.at("ShinR"), P.at("FootR"), 0.04), "cloth", bone="ShinR", sym=True)
    b.add(blob(P.at("FootR") + (0, -0.06, -0.075), (0.045, 0.036, 0.09)), "trim", k=0.02, bone="FootR", sym=True)
    trunk(b, P, "cloth", waist=0.86, chest=0.95, bust=0.8)
    b.add(skirt(1.03, 0.028, 0.1, 0.3, 0.9, 10, 0.026, seed=0.8, flare=1.15), k=0.02, bone=coatw)
    b.paint(skirt(0.085, 0.0, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.paint(skirt(0.125, 0.105, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.add(skirt(1.06, 0.98, 0.113, 0.118, 0.84, 1, 0.0), "cloth2", k=0.006, bone=torso)              # sash
    b.add(skirt(0.99, 0.3, 0.05, 0.062, 0.45, 3, 0.006, c=(0, -0.175)), "cloth2", k=0.004, bone=skirtw)   # its long panel
    for i in range(4):
        b.paint(moved(rbox((0, 0, 0), (0.014, 0.014, 0.08), 0), (0, 0, 45), (0, 0.84 - 0.13 * i, -0.23)), "glow")
    arms(b, P, "cloth", 0.88, flare=1.0, cuff="trim")
    b.add(blob((0, 1.335, 0.012), (0.195, 0.058, 0.13)), "cloth2", k=0.008, bone="Chest")            # mantle
    b.add(torus((0, 1.312, 0.012), 0.16, 0.012, (3, 0, 0)), "trim", k=0.006, bone="Chest")
    b.add(torus((0, 1.385, 0.014), 0.066, 0.014, (10, 0, 0)), "trim", k=0.008, bone="Chest")
    b.add(blob((0, 1.315, -0.125), (0.024, 0.03, 0.012)), "gold", k=0.004, bone="Chest")
    b.add(blob((0, 1.315, -0.135), (0.012, 0.017, 0.008)), "glow", k=0.002, bone="Chest")
    b.add(cape(1.36, 0.42, 0.13, 0.24, 62, 58, 0.011, 7, 0.016, 0.0, 0.85), "cloth2", k=0.006, bone=capew)
    hands(P, None, 1.0)
    c = P.at("Float")
    P.ball(c, 0.046, "glow", "Float", 14)
    o = P.part("orbit", 0.0045, 460, "gold", "Float")
    o.add(torus(c, 0.078, 0.0042, (18, 0, 14)))
    o.add(torus(c, 0.066, 0.0038, (74, 0, 30)), k=0.002)
    return P


def keeper_modes():
    """The keeper of the Mode Stone: a stout, beaming monk in violet wraps, huge prayer beads, rune stones
    turning slowly round him."""
    P = person(1.14, 0.94, skin="b07a54", hair="2a1e28", cloth="6a4a9a", cloth2="e8a83c", trim="f2d27a", pants="4a3866",
               boots="6a4a34", iris="5a3a22", linen="efe0c0", dark="3c3448", glow=("c8a0ff", 0.3, 0, 1.0))
    face(P, jaw=1.22, nose=1.12, cheeks=1.35, smile=0.011, blush=0.5)
    brows(P, 1.0, 12, y=0.004)
    hr = P.part("topknot", 0.0055, 900, "hair", "Head")
    hr.add(blob((0, 1.775, 0.02), (0.05, 0.024, 0.05)))
    hr.add(blob((0, 1.81, 0.022), (0.04, 0.036, 0.04)), k=0.012)
    hr.add(torus((0, 1.79, 0.021), 0.033, 0.0105), "cloth2", k=0.002)
    hr.add(curve([(0, 1.5, -0.105), (0, 1.465, -0.115), (0.004, 1.42, -0.11)], 0.015, 0.003, n=6), k=0.006, bone=beardw)
    b = P.part("body", 0.0095, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 1.08, boot_top=0.17, cuff="leather", wraps="linen")
    trunk(b, P, "cloth", belly=1.3)
    b.add(skirt(1.02, 0.56, 0.165, 0.265, 0.95, 8, 0.016, seed=2.2, split=(0.03, 0.035), c=(0, -0.02)), k=0.02, bone=coatw)
    b.paint(skirt(0.6, 0.5, 0.5, 0.5, 1.0, 1, 0), "cloth2")
    b.carve(blob((0.0, 1.345, -0.13), (0.045, 0.075, 0.07)), "skin", k=0.012)
    b.add(curve([(0.085, 1.4, 0.03), (0.08, 1.335, -0.085), (0.0, 1.2, -0.152), (-0.1, 1.06, -0.15)], 0.021, n=6), "cloth2", k=0.008, bone=torso)
    b.add(curve([(-0.085, 1.4, 0.03), (-0.08, 1.335, -0.085), (0.0, 1.21, -0.146), (0.1, 1.06, -0.15)], 0.021, n=6), "cloth2", k=0.006, bone=torso)
    b.add(skirt(1.035, 0.93, 0.172, 0.178, 0.98, 1, 0.0, 0.025, c=(0, -0.03)), "cloth2", k=0.006, bone=torso)          # broad sash
    b.add(skirt(0.96, 0.6, 0.035, 0.05, 0.5, 3, 0.006, c=(0.11, -0.195)), "cloth2", k=0.005, bone=skirtw)
    b.add(blob((0.11, 0.965, -0.185), (0.034, 0.03, 0.024)), "cloth2", k=0.006, bone="Hips")
    arms(b, P, "cloth", 1.12, flare=1.15, cuff="cloth2")
    bd = P.part("beads", 0.0065, 1500, "leather", "Chest")                                           # prayer beads
    n = 18
    for i in range(n):
        a = 2 * math.pi * i / n
        low = math.cos(a) < -0.3
        big = i == n // 2
        c = (0.128 * math.sin(a), 1.315 + 0.075 * math.cos(a), 0.085 * math.cos(a) - 0.045 - (0.035 if low else 0))
        bd.add(ball(c, 0.034 if big else 0.0245), "glow" if big else ("trim" if i % 3 == 0 else None), k=0.002)
    hands(P, None, 1.12)
    c = P.at("Float")
    for i in range(3):                                                                               # the turning rune stones
        a = 2 * math.pi * i / 3
        q = c * (0, 1, 0) + (0.46 * math.sin(a), 0.28, -0.46 * math.cos(a))
        yaw = -math.degrees(a)
        s = P.part(f"rune{i}", 0.0055, 330, "dark", "Float")
        s.add(moved(rbox((0, 0, 0), (0.043, 0.06, 0.02), 0.012), (0, yaw, 8 - 8 * i), q))
        s.paint(moved(rbox((0, 0, 0), (0.008, 0.034, 0.1), 0), (0, yaw, 8 - 8 * i), q), "glow")
        s.paint(moved(rbox((0, (0.012, -0.012, 0.0)[i], 0), (0.024, 0.008, 0.1), 0), (0, yaw, (30, -30, 45)[i]), q), "glow")
    return P


def keeper_shard():
    """The Shardkeeper: a stooped elder archivist, white beard to the belt, a shard-crowned cap, a great ledger."""
    P = person(0.98, 0.99, skin="dba888", hair="eceef2", cloth="2a5a6c", cloth2="17303c", trim="b8c4cc", pants="26323a", boots="2a2624",
               iris="4aa0b8", leather="7a3a2a", gold="d8a84a")
    face(P, jaw=0.95, nose=1.2, brow=1.1, smile=0.004, blush=0.4, wrinkles=True)
    brows(P, 1.9, -2, y=0.002)
    bd = P.part("beard", 0.0058, 2200, "hair", beardw)
    bd.add(blob((0, 1.508, -0.07), (0.082, 0.045, 0.052)), k=0.02, bone="Jaw")
    for i, x in enumerate((-0.05, -0.025, 0.0, 0.025, 0.05)):
        L = (0.22, 0.29, 0.34, 0.3, 0.23)[i]
        bd.add(curve([(x * 1.15, 1.51, -0.098), (x * 1.2, 1.44, -0.135), (x * 0.9 + 0.012 * math.sin(i * 2), 1.36, -0.15), (x * 0.45, 1.51 - L, -0.15)], 0.029, 0.005, n=6), k=0.009)
    for sx in (1, -1):
        bd.add(curve([(0.112 * sx, 1.63, 0.01), (0.112 * sx, 1.56, -0.03), (0.078 * sx, 1.505, -0.07)], 0.018, 0.025, n=5), k=0.014, bone={"Head": 0.6, "Jaw": 0.4})
        bd.add(curve([(0.004 * sx, 1.551, -0.135), (0.032 * sx, 1.545, -0.132), (0.062 * sx, 1.51, -0.12), (0.066 * sx, 1.46, -0.135)], 0.015, 0.004, n=6), k=0.006, bone="Head")
        bd.add(curve([(0.095 * sx, 1.65, 0.06), (0.125 * sx, 1.58, 0.06), (0.12 * sx, 1.5, 0.075)], 0.03, 0.007, n=5), k=0.012, bone="Head")
    bd.add(curve([(-0.09, 1.6, 0.08), (0, 1.585, 0.13), (0.09, 1.6, 0.08)], 0.034, n=6), k=0.012, bone="Head")
    bd.carve(blob((0, 1.533, -0.125), (0.02, 0.008, 0.03)), k=0.005)
    cp = P.part("cap", 0.006, 1400, "cloth", "Head")
    cp.add(skirt(1.86, 1.66, 0.092, 0.126, 1.0, 6, 0.003, flare=0.8, c=(0, 0.014)))
    cp.add(torus((0, 1.678, 0.014), 0.125, 0.016, (-4, 0, 0)), "trim", k=0.004)
    cp.add(torus((0, 1.853, 0.014), 0.086, 0.012), "gold", k=0.004)
    cp.add(limb((0, 1.86, 0.014), (0, 1.945, 0.014), 0.028, 0.004), "glow", k=0.002)
    cp.add(limb((0.036, 1.85, 0.0), (0.056, 1.9, -0.004), 0.016, 0.003), "glow", k=0.002, sym=True)
    cp.add(blob((0, 1.745, -0.102), (0.018, 0.028, 0.012)), "gold", k=0.003)
    cp.add(torus((0.041, 1.599, -0.13), 0.029, 0.0052, (90, -10, 0)), "gold", k=0.002)               # monocle
    cp.add(curve([(0.07, 1.595, -0.12), (0.105, 1.53, -0.09), (0.11, 1.42, -0.09)], 0.0032, n=6), "gold", k=0.001)
    b = P.part("body", 0.0093, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 0.9, boot_top=0.22)
    trunk(b, P, "cloth", belly=0.3)
    b.add(skirt(1.04, 0.2, 0.122, 0.27, 0.88, 9, 0.02, seed=3.0, flare=1.1, split=(0, 0.06)), k=0.02, bone=coatw)
    b.paint(skirt(0.25, 0.1, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.add(skirt(0.98, 0.34, 0.1, 0.19, 0.9, 7, 0.012, seed=1.0), "cloth2", k=0.002, bone=coatw)      # under-robe
    b.add(curve([(0.085, 1.385, 0.02), (0.085, 1.31, -0.085), (0.05, 1.12, -0.13), (0.045, 0.98, -0.125)], 0.018, n=6), "trim", k=0.006, bone=torso, sym=True)
    b.add(blob((0, 1.33, 0.012), (0.19, 0.05, 0.12)), "cloth2", k=0.008, bone="Chest")               # shoulder cape
    b.add(cape(1.345, 1.12, 0.15, 0.2, 108, 100, 0.012, 8, 0.01, 0.0, 0.85), "cloth2", k=0.008, bone="Chest")
    b.add(torus((0, 1.385, 0.016), 0.07, 0.022, (10, 0, 0)), "trim", k=0.008, bone={"Chest": 0.6, "Neck": 0.4})
    belt(b, P, "leather", 0.965, 0.98, 0.022, "gold", 0.86)
    for x, l in ((0.1, 0.1), (0.125, 0.14), (0.145, 0.09)):                                          # a ring of keys
        b.add(limb((x, 0.94, -0.1), (x, 0.94 - l, -0.112), 0.0065), "gold", k=0.002, bone={"Hips": 0.4, "SkirtF": 0.6})
        b.add(torus((x, 0.93 - l, -0.112), 0.014, 0.005, (90, 0, 0)), "gold", k=0.002, bone={"Hips": 0.4, "SkirtF": 0.6})
    arms(b, P, "cloth", 0.95, flare=0.55, cuff="trim")
    hands(P, None, 1.05)
    lg = P.part("ledger", 0.0058, 1100, "leather", "HandL")                                          # open along the left palm
    at = (0.042, -0.05, 0)
    for sx in (1, -1):
        turn = (0, -7 * sx, 0)
        lg.add(P.hand("L", moved(rbox((0.0, 0.0, 0.1 * sx), (0.012, 0.145, 0.1), 0.006), turn, at)), k=0.003)
        lg.add(P.hand("L", moved(rbox((0.018, 0.0, 0.095 * sx), (0.013, 0.132, 0.09), 0.007), turn, at)), "paper", k=0.002)
        for i in range(6):
            lg.paint(P.hand("L", moved(rbox((0.03, 0.095 - 0.034 * i, 0.095 * sx), (0.01, 0.005, 0.062 - 0.014 * (i % 3)), 0), turn, at)), "cloth2")
    q = P.part("quill", 0.004, 420, "paper", "HandR")
    q.add(P.hand("R", limb((-0.03, -0.135, -0.045), (0.015, 0.06, 0.02), 0.0032, 0.004)))
    q.add(P.hand("R", blob((0.012, 0.045, 0.015), (0.006, 0.075, 0.021), (-14, 0, -12))), k=0.003)
    q.add(P.hand("R", limb((-0.033, -0.15, -0.05), (-0.03, -0.135, -0.045), 0.0022, 0.0036)), "gold", k=0.001)
    return P


def keeper_curio():
    """The Curio Trader: hooded and masked, hunched under a towering pack of lanterns, jars and rolled maps."""
    P = person(1.0, 0.97, skin="8a6a5a", hair="2a2420", cloth="a03c34", cloth2="3a2c40", trim="e8b440", pants="3a3030", boots="3a2a20",
               iris="f0b040", leather="7a5230", lash="181014", linen="d8c8a0", glow=("8af0d0", 0.3, 0, 1.0),
               sclera=("2a2024", 0.5, 0, 0))
    face(P, jaw=0.9, nose=0.9, ears=False, blush=0.0)
    m = P.part("mask", 0.0048, 1500, "linen", "Head")                                                # a smiling painted mask
    m.add(blob((0, 1.585, -0.072), (0.094, 0.105, 0.068)))
    m.add(limb((0, 1.565, -0.13), (0, 1.553, -0.168), 0.026, 0.012), k=0.025)
    m.carve(blob((0.04, 1.602, -0.14), (0.0285, 0.0155, 0.06), (0, 0, 12)), "dark", k=0.004, sym=True)
    m.paint(curve([(0.085, 1.64, -0.1), (0.05, 1.634, -0.13), (0.015, 1.606, -0.14)], 0.0062, n=5), "cloth", sym=True)
    m.paint(curve([(0.075, 1.56, -0.115), (0.04, 1.53, -0.125), (0, 1.522, -0.13)], 0.0048, n=5), "cloth", sym=True)
    m.paint(ball((0, 1.552, -0.17), 0.0125), "dark")
    m.paint(blob((0, 1.675, -0.12), (0.013, 0.024, 0.04)), "trim")
    hd = P.part("hood", 0.0068, 2000, "cloth", "Head")
    hd.add(blob((0, 1.645, 0.035), (0.148, 0.152, 0.16)))
    hd.add(curve([(0, 1.76, 0.1), (0, 1.79, 0.19), (0.01, 1.74, 0.27)], 0.075, 0.018, n=6), k=0.05, bone={"Head": 0.6, "Hair0": 0.4})
    hd.add(limb((0, 1.5, 0.03), (0, 1.42, 0.02), 0.125, 0.13), k=0.05, bone={"Head": 0.5, "Chest": 0.5})
    hd.carve(blob((0, 1.597, -0.135), (0.098, 0.122, 0.13)), "cloth2", k=0.012)
    hd.paint(torus((0, 1.597, -0.092), 0.122, 0.02, (84, 0, 0)), "trim")
    b = P.part("body", 0.0095, 5000, "cloth", torso)
    legs(b, P, "pants", "boots", 0.95, boot_top=0.24, wraps="leather")
    trunk(b, P, "cloth2", belly=0.2)
    b.add(skirt(1.36, 0.42, 0.15, 0.275, 0.88, 8, 0.02, seed=0.3, flare=0.85, split=(0.0, 0.075)), "cloth", k=0.02, bone=coatw)   # a poncho-robe
    b.paint(skirt(0.5, 0.3, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.paint(skirt(0.58, 0.545, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.add(torus((0, 1.375, 0.01), 0.1, 0.036, (8, 0, 0)), "cloth2", k=0.015, bone="Chest")
    belt(b, P, "leather", 0.96, 1.16, 0.024, "gold", 0.9)
    pouch(b, (0.17, 0.9, -0.08), 1.1, rot=(0, -55, 0))
    pouch(b, (-0.17, 0.9, -0.08), 1.0, "cloth2", rot=(0, 55, 0))
    for i, c in enumerate(("gold", "glow", "metal")):
        b.add(ball((-0.06 + 0.055 * i, 1.28 - 0.03 * (i % 2), -0.145), 0.016), c, k=0.002, bone="Chest")   # charms
    arms(b, P, "cloth2", 0.95, flare=0.4, cuff="trim")
    hands(P, "dark", 1.06)
    k = P.part("pack", 0.0085, 2600, "leather", "Chest")                                             # the towering pack
    k.add(rbox((0, 1.2, 0.27), (0.17, 0.2, 0.115), 0.05))
    k.add(rbox((0, 1.4, 0.27), (0.15, 0.055, 0.1), 0.04), "cloth2", k=0.02)
    k.add(cyl((-0.25, 1.5, 0.28), (0.25, 1.5, 0.28), 0.068, 0.02), "linen", k=0.006)
    k.add(torus((0.12, 1.5, 0.28), 0.068, 0.011, (0, 0, 90)), "leather", k=0.003, sym=True)
    k.add(cyl((0.1, 1.46, 0.36), (0.16, 1.8, 0.34), 0.026, 0.006), "paper", k=0.003)                 # rolled maps
    k.add(cyl((0.03, 1.46, 0.37), (0.04, 1.74, 0.37), 0.022, 0.006), "paper", k=0.003)
    k.add(torus((0.135, 1.66, 0.348), 0.025, 0.0075, (0, 0, -10)), "cloth", k=0.002)
    k.add(rbox((0, 1.16, 0.39), (0.11, 0.1, 0.03), 0.02), "leather", k=0.005)
    k.add(rbox((0, 1.2, 0.405), (0.115, 0.05, 0.03), 0.014), "dark", k=0.003)
    k.add(ball((0, 1.16, 0.437), 0.014), "gold", k=0.002)
    for sx in (1, -1):
        k.add(curve([(0.1 * sx, 1.33, 0.2), (0.12 * sx, 1.41, 0.04), (0.115 * sx, 1.3, -0.13), (0.14 * sx, 1.1, -0.1), (0.15 * sx, 1.06, 0.16)], 0.016, n=6), k=0.004)
        k.add(limb((0.22 * sx, 1.5, 0.28), (0.275 * sx, 1.5, 0.26), 0.008), "gold", k=0.002)
        ln = P.part("lantern" if sx > 0 else "jar", 0.005, 620, "gold", "Cape0")                     # two lanterns that swing with it
        c = np.array([0.275 * sx, 1.36, 0.26])
        ln.add(curve([c + (0, 0.14, 0), c + (0.004, 0.1, 0), c + (0, 0.07, 0)], 0.005, n=3))
        ln.add(cyl(c + (0, 0.05, 0), c + (0, 0.068, 0), 0.04, 0.005), k=0.003)
        ln.add(cyl(c + (0, -0.068, 0), c + (0, -0.05, 0), 0.044, 0.005), k=0.003)
        for i in range(4):
            a = 0.785 + i * 1.571
            o = np.array([0.036 * math.cos(a), 0, 0.036 * math.sin(a)])
            ln.add(limb(c + o + (0, -0.055, 0), c + o + (0, 0.055, 0), 0.005), k=0.002)
        P.ball(c, (0.027, 0.04, 0.027), "glow", "Cape0", 10)
    return P


# --- Out in the field ----------------------------------------------------------------------------------

def _scout(P, hood="down", cloak=0.5):
    """What every scout wears: a ranger's tunic and bracers, a ragged cloak, a tube of maps and flags, pouches
    and the aether-tipped staff."""
    b = P.part("body", 0.009, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 0.92, boot_top=0.43, cuff="leather")
    trunk(b, P, "cloth", waist=0.92)
    b.add(skirt(1.0, 0.66, 0.118, 0.195, 0.84, 7, 0.013, seed=1.5, split=(0, 0.02)), k=0.02, bone=coatw)
    b.paint(skirt(0.69, 0.6, 0.5, 0.5, 1.0, 1, 0), "trim")
    b.add(blob((0, 1.19, -0.02), (0.146 * P.w, 0.135, 0.112)), "leather", k=0.006, bone=torso)       # jerkin
    for i in range(4):
        b.add(limb((-0.02, 1.265 - 0.045 * i, -0.134 + 0.003 * i), (0.02, 1.25 - 0.045 * i, -0.134 + 0.003 * i), 0.0048), "linen", k=0.002, bone=torso)
    belt(b, P, "dark", 0.965, 0.97, 0.022, "gold", 0.86)
    pouch(b, (0.135, 0.915, -0.06), 1.0, rot=(0, -60, 0))
    pouch(b, (-0.14, 0.92, -0.03), 0.85, rot=(0, 75, 0))
    strap(b, (0.1, 1.37), (-0.12, 0.99), 0.112, 0.0125, "dark")
    arms(b, P, "cloth", 0.95, cuff="leather")
    el, wr = P.at("ForeArmR"), P.at("HandR")
    b.add(cyl(el * 0.62 + wr * 0.38, el * 0.05 + wr * 0.95, 0.045, 0.01), "leather", k=0.004, bone="ForeArmR", sym=True)
    for t in (0.5, 0.28):
        b.add(torus(el * t + wr * (1 - t), 0.044, 0.0058, (0, 0, 25)), "linen", k=0.002, bone="ForeArmR", sym=True)
    b.add(blob((0, 1.335, 0.012), (0.185 * P.w, 0.056, 0.118)), "cloth2", k=0.01, bone="Chest")      # cloak yoke
    b.add(cape(1.365, cloak, 0.135, 0.25, 88, 66, 0.0115, 7, 0.018, 0.0, 0.86, 0.7, 0.05), "cloth2", k=0.008, bone=capew)
    b.add(torus((0, 1.385, 0.012), 0.078, 0.027, (10, 0, 0)), "trim", k=0.01, bone={"Chest": 0.7, "Neck": 0.3})   # scarf
    b.add(curve([(0.03, 1.365, -0.08), (0.05, 1.3, -0.128), (0.06, 1.2, -0.142)], 0.024, 0.015, n=6), "trim", k=0.008, bone="Chest")
    if hood == "down":
        b.add(blob((0, 1.39, 0.105), (0.112, 0.062, 0.07), (-15, 0, 0)), "cloth2", k=0.02, bone="Chest")
        b.carve(blob((0, 1.44, 0.075), (0.072, 0.045, 0.05)), k=0.015)
    b.add(ball((-0.07, 1.335, -0.105), 0.019), "gold", k=0.003, bone="Chest")
    b.add(ball((-0.07, 1.335, -0.12), 0.0105), "glow", k=0.002, bone="Chest")
    hands(P, "leather", 1.06)
    qv = P.part("quiver", 0.0068, 1100, "leather", "Chest")                                          # survey flags and a map tube
    a, c = np.array([-0.11, 1.02, 0.205]), np.array([0.09, 1.4, 0.185])
    qv.add(limb(a, c, 0.044, 0.05))
    qv.add(torus(c, 0.05, 0.011, (0, 0, -28)), "gold", k=0.003)
    for i, (dx, dz, col) in enumerate(((-0.02, -0.015, "trim"), (0.02, 0.0, "paper"), (0.0, 0.022, "trim"))):
        e = c + np.array([0.075 + dx, 0.15 + 0.02 * i, dz])
        qv.add(limb(c + (dx, 0, dz), e, 0.0065), "linen", k=0.002)
        qv.add(limb(e + (-0.012, -0.035, 0), e + (0.008, 0.02, 0), 0.014, 0.006), col, k=0.003)
    st = P.part("staff", 0.006, 1500, "leather", "HandR")                                            # the staff
    x, y = -0.032, -0.095

    def H(s):
        return P.hand("R", s)
    st.add(H(curve([(x, y, 1.06), (x + 0.006, y, 0.5), (x, y, 0.0), (x - 0.006, y, -0.4), (x, y, -0.66)], 0.0155, 0.017, n=5)))
    for z in (0.07, 0.035, -0.04, -0.075):
        st.add(H(torus((x, y, z), 0.017, 0.006, (90, 0, 0))), "linen", k=0.003)
    st.add(H(cyl((x, y, 1.0), (x, y, 1.07), 0.022, 0.006)), "gold", k=0.003)
    st.add(H(cyl((x, y, -0.6), (x, y, -0.65), 0.025, 0.006)), "gold", k=0.003)
    for s in (1, -1):
        st.add(H(curve([(x, y, -0.65), (x, y + 0.055 * s, -0.7), (x, y + 0.06 * s, -0.77), (x, y + 0.018 * s, -0.83)], 0.0115, 0.004, n=6)), "gold", k=0.004)
    st.add(H(limb((x, y, -0.735), (x, y, -0.8), 0.03, 0.006)), "glow", k=0.002)
    st.add(H(limb((x, y, -0.735), (x, y, -0.69), 0.03, 0.006)), "glow", k=0.008)
    return b


def scout():
    """Scout Tamsin: weathered and quick, a thick auburn braid, goggles up on the brow."""
    P = person(0.94, 1.0, skin="d69a72", hair="8c3c1c", cloth="6a7c3c", cloth2="2c5f6c", trim="e0a440", pants="54452f", boots="4a2f1e",
               iris="4a8a5a", leather="7c4e2c")
    h = face(P, jaw=0.92, nose=0.95, smile=0.007, lashes=True, blush=0.4)
    h.tint(blob((0.0, 1.578, -0.12), (0.055, 0.006, 0.03)), "a8583a", 0.35, 0.01)
    brows(P, 0.95, 6)
    hr = hair_cap(P, line=1.684, low=1.56, locks=11, tris=2000)
    hr.add(curve([(0.02, 1.715, -0.1), (0.07, 1.69, -0.115), (0.108, 1.63, -0.08)], 0.02, 0.005, n=6), k=0.008, bone="Head")
    hr.add(curve([(0.0, 1.715, -0.1), (-0.06, 1.69, -0.118), (-0.106, 1.64, -0.08), (-0.112, 1.57, -0.065)], 0.018, 0.004, n=6), k=0.008, bone="Head")
    for i in range(8):                                                                               # the braid, over the hood
        hr.add(blob((0.013 * (-1) ** i, 1.585 - 0.043 * i, 0.135 + 0.055 * min(i / 3, 1) + 0.004 * i), (0.035 - 0.002 * i, 0.034, 0.03), (0, 0, 28 * (-1) ** i)), k=0.006)
    hr.add(torus((0, 1.245, 0.222), 0.018, 0.0085), "trim", k=0.002, bone="Hair1")
    hr.add(limb((0, 1.24, 0.222), (0, 1.185, 0.222), 0.02, 0.004), k=0.003, bone="Hair1")
    gl = P.part("goggles", 0.0045, 900, "leather", "Head")
    gl.add(torus((0, 1.688, 0.018), 0.114, 0.011, (9, 0, 0)))
    gl.add(cyl((0.044, 1.712, -0.1), (0.048, 1.722, -0.128), 0.032, 0.006), "gold", k=0.004, sym=True)
    gl.paint(cyl((0.046, 1.718, -0.12), (0.05, 1.728, -0.15), 0.022, 0.001), "glow", sym=True)
    gl.add(limb((-0.02, 1.716, -0.118), (0.02, 1.716, -0.118), 0.0075), "gold", k=0.003)
    _scout(P)
    return P


def scout_wren():
    """Scout Wren of the fen: close-cropped hair, a wide reed rain-hat and a long moss cloak."""
    P = person(0.96, 1.01, skin="7a4c34", hair="1c1614", cloth="4c6b5a", cloth2="5c6a2e", trim="c8784a", pants="3c3a2e", boots="35281e",
               iris="6a4a22", lip="6e3a30", leather="5c4028", linen="d8c48c")
    face(P, jaw=1.05, nose=1.15, cheeks=1.05, smile=0.006, blush=0.15)
    brows(P, 1.15, 2)
    hr = hair_cap(P, line=1.69, low=1.58, locks=5, vol=0.97, tris=800)
    hr.add(curve([(0.11, 1.62, 0.0), (0.108, 1.56, -0.03), (0.07, 1.51, -0.07), (0, 1.498, -0.1)], 0.012, 0.014, n=6), k=0.01, bone={"Head": 0.4, "Jaw": 0.6}, sym=True)
    ht = P.part("hat", 0.0068, 2000, "linen", "Head")
    ht.add(skirt(1.865, 1.685, 0.01, 0.255, 1.0, 24, 0.004, 0.01, flare=0.85, c=(0, 0.015)))
    ht.carve(skirt(1.83, 1.6, 0.01, 0.262, 1.0, 1, 0.0, 0.0, flare=0.85, c=(0, 0.015)), "leather", k=0.004)
    ht.add(torus((0, 1.69, 0.015), 0.25, 0.0095), "leather", k=0.004)
    ht.paint(torus((0, 1.775, 0.015), 0.15, 0.015), "trim")
    ht.add(ball((0, 1.868, 0.015), 0.017), "leather", k=0.006)
    ht.add(blob((0.0, 1.71, 0.02), (0.115, 0.06, 0.12)), "leather", k=0.004)
    ht.add(curve([(0.14, 1.79, 0.07), (0.2, 1.84, 0.13), (0.22, 1.83, 0.22)], 0.013, 0.003, n=6), "cloth2", k=0.003)
    ht.add(curve([(0.14, 1.79, 0.07), (0.17, 1.86, 0.1), (0.17, 1.9, 0.17)], 0.011, 0.003, n=6), "trim", k=0.003)
    _scout(P, cloak=0.3)
    return P


def scout_imre():
    """Scout Imre of the Grounds: grey-templed and grizzled, hood up, a respirator hung at the neck."""
    P = person(1.06, 1.03, skin="d8a684", hair="77726e", cloth="55606a", cloth2="3a4450", trim="d07a30", pants="3e3c3a", boots="2e2826",
               iris="5a7a9a", leather="5a4638")
    h = face(P, jaw=1.1, nose=1.15, brow=1.3, smile=0.001, blush=0.3, wrinkles=True, ears=False)
    h.tint(blob((0, 1.528, -0.07), (0.07, 0.03, 0.06)), "6a6460", 0.5, 0.03)
    h.carve(curve([(0.062, 1.65, -0.1), (0.066, 1.6, -0.106), (0.058, 1.55, -0.104)], 0.002, n=4), "lip", k=0.003)   # an old scar
    brows(P, 1.5, -6)
    bd = P.part("beard", 0.0055, 1100, "hair", "Jaw")
    bd.add(blob((0, 1.505, -0.072), (0.068, 0.034, 0.048)), k=0.015)
    for sx in (1, -1):
        bd.add(curve([(0.108 * sx, 1.62, -0.01), (0.105 * sx, 1.56, -0.035), (0.066 * sx, 1.508, -0.078)], 0.015, 0.022, n=5), k=0.012, bone={"Head": 0.6, "Jaw": 0.4})
        bd.add(curve([(0.003 * sx, 1.5505, -0.134), (0.03 * sx, 1.546, -0.13), (0.052 * sx, 1.522, -0.11)], 0.0115, 0.005, n=5), k=0.006, bone="Head")
    bd.add(curve([(-0.06, 1.695, -0.1), (-0.01, 1.7, -0.118), (0.05, 1.69, -0.105)], 0.02, 0.012, n=5), k=0.01, bone="Head")
    bd.carve(blob((0, 1.533, -0.12), (0.02, 0.0075, 0.03)), k=0.004)
    hd = P.part("hood", 0.0068, 1800, "cloth2", "Head")
    hd.add(blob((0, 1.648, 0.036), (0.142, 0.148, 0.152)))
    hd.add(limb((0, 1.71, 0.12), (0, 1.7, 0.2), 0.08, 0.025), k=0.04)
    hd.add(limb((0, 1.51, 0.045), (0, 1.42, 0.03), 0.112, 0.125), k=0.05, bone={"Head": 0.5, "Chest": 0.5})
    hd.carve(blob((0, 1.585, -0.125), (0.096, 0.125, 0.13)), "cloth", k=0.012)
    hd.paint(torus((0, 1.59, -0.085), 0.122, 0.016, (84, 0, 0)), "trim")
    _scout(P, hood="up")
    rs = P.part("respirator", 0.005, 800, "dark", "Chest")
    rs.add(blob((0, 1.335, -0.125), (0.046, 0.036, 0.034)))
    rs.add(cyl((0.042, 1.328, -0.13), (0.072, 1.318, -0.145), 0.023, 0.006), "metal", k=0.004, sym=True)
    rs.add(ball((0, 1.335, -0.158), 0.013), "glow", k=0.003)
    return P


def traveler():
    """The Lost Traveller: round, road-worn and bearded under a floppy hat, a patched cloak, a bedroll pack, a lantern."""
    P = person(1.12, 0.97, skin="d8a07c", hair="9a8a78", cloth="b08a4c", cloth2="6c4c74", trim="b8553a", pants="5c5444", boots="5a3c26",
               iris="6a5a3a", leather="7a5434", glow=("ffd27a", 0.4, 0, 1.0))
    face(P, jaw=1.12, nose=1.4, cheeks=1.25, smile=0.004, blush=0.65, wrinkles=True)
    brows(P, 1.6, 10, y=0.004)
    bd = P.part("beard", 0.0058, 1900, "hair", beardw)
    bd.add(blob((0, 1.5, -0.068), (0.094, 0.058, 0.06)), k=0.02, bone="Jaw")
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        bd.add(curve([(0.075 * math.sin(a), 1.5, -0.04 - 0.07 * math.cos(a)), (0.085 * math.sin(a), 1.46, -0.045 - 0.085 * math.cos(a)),
                      (0.06 * math.sin(a), 1.405 - 0.02 * (i % 2), -0.06 - 0.075 * math.cos(a))], 0.027, 0.006, n=5), k=0.008)
    for sx in (1, -1):
        bd.add(curve([(0.113 * sx, 1.64, 0.0), (0.116 * sx, 1.57, -0.03), (0.085 * sx, 1.51, -0.06)], 0.02, 0.028, n=5), k=0.014, bone={"Head": 0.6, "Jaw": 0.4})
        bd.add(curve([(0.004 * sx, 1.55, -0.138), (0.034 * sx, 1.545, -0.132), (0.068 * sx, 1.52, -0.11)], 0.0165, 0.005, n=5), k=0.006, bone="Head")
        bd.add(curve([(0.1 * sx, 1.66, 0.05), (0.126 * sx, 1.6, 0.055), (0.13 * sx, 1.54, 0.07)], 0.03, 0.007, n=5), k=0.012, bone="Head")
    bd.add(curve([(-0.09, 1.6, 0.08), (0, 1.57, 0.13), (0.09, 1.6, 0.08)], 0.034, n=6), k=0.012, bone="Head")
    bd.carve(blob((0, 1.531, -0.125), (0.02, 0.008, 0.03)), k=0.005)
    ht = P.part("hat", 0.0065, 1800, "leather", "Head")
    ht.add(blob((0, 1.73, 0.02), (0.122, 0.082, 0.126)))
    ht.add(blob((0.02, 1.8, 0.045), (0.066, 0.05, 0.07)), k=0.04)
    ht.carve(blob((0.02, 1.862, 0.035), (0.035, 0.024, 0.07), (0, 20, 0)), k=0.02)
    ht.add(brim((0, 1.692, 0.02), 0.1, lambda t: 0.222 + 0.014 * np.sin(t * 2 + 1), lambda t: -0.02 + 0.022 * np.sin(2 * t + 0.6), 0.0095, 0.02), k=0.018)
    ht.add(torus((0, 1.708, 0.02), 0.121, 0.0155), "trim", k=0.003)
    ht.add(limb((0.12, 1.715, 0.02), (0.17, 1.81, 0.06), 0.011, 0.003), "linen", k=0.004)
    ht.paint(rbox((-0.07, 1.765, -0.06), (0.028, 0.022, 0.06), 0, (0, 40, 12)), "cloth2")
    b = P.part("body", 0.0093, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 1.08, boot_top=0.25, cuff="leather", wraps="linen")
    trunk(b, P, "cloth", belly=0.9)
    b.add(skirt(1.02, 0.6, 0.15, 0.22, 0.92, 8, 0.014, seed=0.9, c=(0, -0.018)), k=0.02, bone=coatw)
    b.paint(rbox((0.1, 0.72, -0.22), (0.034, 0.038, 0.06), 0, (0, 0, 12)), "cloth2")
    b.paint(rbox((-0.06, 1.16, -0.16), (0.03, 0.03, 0.06), 0, (0, 0, -8)), "trim")
    belt(b, P, "leather", 0.95, 1.03, 0.024, "metal", 0.98, -0.025)
    arms(b, P, "cloth", 1.05, cuff="linen")
    b.add(blob((0, 1.33, 0.012), (0.198, 0.06, 0.13)), "cloth2", k=0.01, bone="Chest")
    b.add(cape(1.36, 0.36, 0.155, 0.27, 100, 66, 0.012, 7, 0.018, 0.0, 0.9, 0.2, 0.07), "cloth2", k=0.008, bone=capew)
    b.add(torus((0, 1.382, 0.012), 0.084, 0.03, (10, 0, 0)), "trim", k=0.01, bone={"Chest": 0.7, "Neck": 0.3})
    b.paint(rbox((0.07, 0.7, 0.25), (0.035, 0.045, 0.08), 0, (0, 0, 10)), "cloth")
    b.add(limb((-0.03, 1.36, -0.085), (-0.06, 1.23, -0.15), 0.025, 0.015), "trim", k=0.008, bone="Chest")
    b.add(limb((-0.19, 0.93, -0.04), (-0.2, 0.83, -0.04), 0.03, 0.05), "leather", k=0.006, bone={"Hips": 0.5, "SkirtL": 0.5})   # waterskin
    hands(P, None, 1.12)
    k = P.part("pack", 0.0085, 1900, "leather", "Chest")
    k.add(rbox((0, 1.16, 0.275), (0.15, 0.165, 0.09), 0.045))
    k.add(rbox((0, 1.25, 0.285), (0.156, 0.07, 0.096), 0.035), "dark", k=0.005)
    k.add(rbox((0, 1.12, 0.37), (0.09, 0.075, 0.025), 0.018), k=0.005)
    k.add(cyl((-0.215, 1.385, 0.265), (0.215, 1.385, 0.265), 0.068, 0.02), "linen", k=0.006)
    k.paint(cyl((0.2, 1.385, 0.265), (0.23, 1.385, 0.265), 0.04, 0.0), "trim", sym=True)
    k.add(torus((0.11, 1.385, 0.265), 0.069, 0.0105, (0, 0, 90)), "dark", k=0.003, sym=True)
    k.add(cyl((0.17, 1.06, 0.28), (0.19, 1.15, 0.28), 0.05, 0.012), "metal", k=0.004)                # a dented pot
    k.add(ball((0, 1.185, 0.385), 0.013), "gold", k=0.002)
    for sx in (1, -1):
        k.add(curve([(0.1 * sx, 1.3, 0.2), (0.12 * sx, 1.4, 0.03), (0.12 * sx, 1.27, -0.135), (0.15 * sx, 1.08, -0.08), (0.14 * sx, 1.04, 0.18)], 0.015, n=6), k=0.004)
    ln = P.part("lantern", 0.0048, 900, "metal", "HandL")                                            # a lantern in the left hand

    def H(s):
        return P.hand("L", s)
    ln.add(H(torus((0.026, -0.115, 0), 0.026, 0.0052, (0, 0, 90))))
    ln.add(H(cyl((0.026, -0.14, 0), (0.026, -0.165, 0), 0.036, 0.008)), k=0.004)
    ln.add(H(cyl((0.026, -0.265, 0), (0.026, -0.285, 0), 0.044, 0.006)), k=0.003)
    for i in range(4):
        a = 0.785 + i * 1.571
        x, z = 0.026 + 0.036 * math.cos(a), 0.036 * math.sin(a)
        ln.add(H(limb((x, -0.16, z), (x, -0.27, z), 0.0052)), k=0.002)
    c = H(ball((0.026, -0.215, 0), 0.02))
    P.ball((c.lo + c.hi) / 2, (0.027, 0.041, 0.027), "glow", "HandL", 10)
    return P


def marrow():
    """Marrow the lampwright (step 409): old, stooped and broad in a tar-black apron, a brass helmet with a wick burning on its
    brow, great pale side-whiskers, a rack of glowseed jars on the back and a lantern in the left hand."""
    P = person(1.1, 0.95, skin="b98a6c", hair="d8d2c4", cloth="7a5a34", cloth2="26221f", trim="c8923e", pants="3a332c", boots="1f1b18",
               iris="d8a050", leather="4a3524", glow=("ffb050", 0.4, 0, 1.0))
    h = face(P, jaw=1.05, nose=1.45, cheeks=1.1, brow=1.25, smile=0.003, blush=0.45, wrinkles=True)
    h.tint(blob((0.05, 1.57, -0.11), (0.03, 0.018, 0.04)), "4a3c34", 0.55, 0.02)                      # lamp soot
    h.tint(blob((-0.03, 1.655, -0.12), (0.035, 0.014, 0.04)), "4a3c34", 0.45, 0.02)
    brows(P, 1.8, 8, y=0.003)
    bd = P.part("whiskers", 0.0058, 1900, "hair", beardw)
    for sx in (1, -1):                                                                                # swept out past the jaw, chin bare
        for i in range(4):
            bd.add(curve([(0.108 * sx, 1.625 - 0.022 * i, -0.012 - 0.014 * i), (0.142 * sx, 1.575 - 0.024 * i, -0.03 - 0.014 * i),
                          ((0.185 - 0.016 * i) * sx, 1.535 - 0.034 * i, -0.012 - 0.018 * i)], 0.026, 0.006, n=6), k=0.012, bone={"Head": 0.6, "Jaw": 0.4})
        bd.add(curve([(0.004 * sx, 1.55, -0.14), (0.045 * sx, 1.547, -0.135), (0.1 * sx, 1.553, -0.095), (0.15 * sx, 1.585, -0.06)], 0.019, 0.006, n=6), k=0.007, bone="Head")
        bd.add(curve([(0.1 * sx, 1.64, 0.04), (0.125 * sx, 1.58, 0.05), (0.118 * sx, 1.52, 0.065)], 0.03, 0.008, n=5), k=0.012, bone="Head")
    ht = P.part("helmet", 0.0062, 2300, "gold", "Head")
    ht.add(blob((0, 1.715, 0.012), (0.137, 0.105, 0.146)))
    ht.carve(blob((0, 1.61, -0.02), (0.128, 0.075, 0.15)), "dark", k=0.006)
    ht.add(brim((0, 1.69, 0.012), 0.12, lambda t: 0.183 + 0.012 * np.cos(t), lambda t: -0.012 + 0.0 * t, 0.0125, 0.02), k=0.014)
    ht.add(torus((0, 1.703, 0.012), 0.137, 0.011), "leather", k=0.003)
    ht.add(curve([(0, 1.735, -0.128), (0, 1.812, -0.062), (0, 1.826, 0.02), (0, 1.79, 0.11), (0, 1.72, 0.156)], 0.012, n=8), k=0.006)   # the comb
    for i in range(6):
        a = math.radians(30 + 60 * i)
        ht.add(ball((0.126 * math.sin(a), 1.735, 0.012 - 0.134 * math.cos(a)), 0.0075), k=0.002)
    ht.add(cyl((0, 1.752, -0.118), (0, 1.752, -0.172), 0.044, 0.008), "metal", k=0.004)               # the brow lamp
    ht.add(torus((0, 1.752, -0.174), 0.043, 0.0075, (90, 0, 0)), "gold", k=0.002)
    ht.add(limb((0, 1.79, -0.146), (0, 1.822, -0.15), 0.011, 0.007), "metal", k=0.004)
    P.ball((0, 1.752, -0.168), (0.035, 0.035, 0.016), "glow", "Head", 12)
    lp = P.part("loupe", 0.0042, 700, "gold", "Head")                                                 # a jeweller's glass over one eye
    lp.add(cyl((0.043, 1.603, -0.118), (0.046, 1.6, -0.158), 0.026, 0.004))
    lp.add(curve([(0.06, 1.612, -0.118), (0.1, 1.64, -0.08), (0.125, 1.685, -0.02)], 0.0045, n=5), "leather", k=0.002)
    lp.carve(cyl((0.046, 1.6, -0.15), (0.047, 1.599, -0.17), 0.019, 0.002), "dark", k=0.002)
    b = P.part("body", 0.0093, 5400, "cloth", torso)
    legs(b, P, "pants", "boots", 1.06, boot_top=0.36, cuff="leather")
    trunk(b, P, "cloth", belly=0.7)
    b.add(skirt(1.02, 0.62, 0.148, 0.205, 0.92, 7, 0.012, seed=2.1, c=(0, -0.01)), k=0.02, bone=coatw)
    b.add(blob((0, 1.16, -0.05), (0.158 * P.w, 0.16, 0.112)), "cloth2", k=0.006, bone=torso)          # the tarred apron
    b.add(rbox((0, 0.76, -0.196), (0.135, 0.2, 0.013), 0.012, (-5, 0, 0)), "cloth2", k=0.02, bone=coatw)
    b.paint(rbox((0, 0.575, -0.2), (0.16, 0.012, 0.06), 0, (-5, 0, 0)), "trim")
    b.add(rbox((0.05, 0.84, -0.214), (0.052, 0.042, 0.009), 0.008, (-5, 0, 0)), "leather", k=0.004, bone=coatw)
    for i in range(3):                                                                                # tools in its pocket
        b.add(limb((0.022 + 0.027 * i, 0.85, -0.222), (0.02 + 0.03 * i, 0.925 + 0.016 * (i % 2), -0.226), 0.0065), ("metal", "gold", "leather")[i], k=0.002, bone=coatw)
    belt(b, P, "leather", 0.955, 1.04, 0.024, "gold", 0.98, -0.02)
    pouch(b, (0.175, 0.9, -0.03), 1.1, rot=(0, -70, 0))
    pouch(b, (-0.175, 0.9, -0.03), 1.0, rot=(0, 70, 0))
    arms(b, P, "cloth", 1.06, cuff="leather")
    b.add(torus((0, 1.378, 0.01), 0.09, 0.034, (10, 0, 0)), "trim", k=0.012, bone={"Chest": 0.7, "Neck": 0.3})   # a wick-yellow scarf
    b.add(limb((0.03, 1.35, -0.09), (0.055, 1.22, -0.16), 0.025, 0.017), "trim", k=0.008, bone="Chest")
    hands(P, "cloth2", 1.14)
    k = P.part("rack", 0.0078, 2600, "leather", "Chest")                                              # a frame of glowseed jars
    for sx in (1, -1):
        k.add(limb((0.155 * sx, 0.98, 0.215), (0.165 * sx, 1.66, 0.255), 0.0145))
        k.add(curve([(0.1 * sx, 1.34, 0.19), (0.12 * sx, 1.41, 0.03), (0.118 * sx, 1.28, -0.13), (0.15 * sx, 1.09, -0.08), (0.15 * sx, 1.04, 0.18)], 0.016, n=6), k=0.004)
    for y in (1.04, 1.3, 1.56):
        k.add(rbox((0, y, 0.285), (0.175, 0.012, 0.075), 0.006), k=0.004)
        k.add(limb((-0.17, y + 0.09, 0.352), (0.17, y + 0.09, 0.352), 0.0055), "gold", k=0.002)
    k.add(cyl((-0.2, 1.7, 0.255), (0.2, 1.7, 0.255), 0.058, 0.018), "linen", k=0.008)                 # a bolt of wick cloth
    k.add(torus((0.1, 1.7, 0.255), 0.059, 0.009, (0, 0, 90)), "dark", k=0.003, sym=True)
    for y, xs in ((1.115, (-0.1, 0.01, 0.115)), (1.375, (-0.105, 0.1))):
        for x in xs:
            k.add(cyl((x, y + 0.048, 0.295), (x, y + 0.064, 0.295), 0.03, 0.005), "gold", k=0.003)
            k.add(cyl((x, y - 0.062, 0.295), (x, y - 0.05, 0.295), 0.036, 0.004), "metal", k=0.003)
            P.ball((x, y, 0.295), (0.036, 0.047, 0.036), "glow", "Chest", 10)
    k.add(torus((0.0, 1.37, 0.31), 0.04, 0.013, (80, 0, 0)), "linen", k=0.003)                        # a coil of fuse
    ln = P.part("lantern", 0.0048, 1000, "gold", "HandL")

    def H(s):
        return P.hand("L", s)
    ln.add(H(torus((0.026, -0.115, 0), 0.026, 0.0052, (0, 0, 90))))
    ln.add(H(cyl((0.026, -0.138, 0), (0.026, -0.165, 0), 0.041, 0.008)), k=0.004)
    ln.add(H(cyl((0.026, -0.285, 0), (0.026, -0.308, 0), 0.05, 0.006)), k=0.003)
    for i in range(4):
        a = 0.785 + i * 1.571
        x, z = 0.026 + 0.042 * math.cos(a), 0.042 * math.sin(a)
        ln.add(H(limb((x, -0.16, z), (x, -0.29, z), 0.0055)), k=0.002)
    c = H(ball((0.026, -0.225, 0), 0.02))
    P.ball((c.lo + c.hi) / 2, (0.032, 0.048, 0.032), "glow", "HandL", 10)
    return P


def pell():
    """Pell of Firstlight Dell: a young forager out before dawn. Tousled straw hair under a rust kerchief, a patched
    apron with rolled sleeves, a lantern, and a wicker basket of glowing moon-caps on the back (what you see from above)."""
    P = person(0.92, 0.94, skin="c98e68", hair="c99a4a", cloth="d9c79c", cloth2="4f6b4a", trim="b8502e", pants="5b4a3a", boots="4a3222",
               iris="4c7a8c", leather="7a5230", linen="c9a466", glow=("5cb8ec", 0.45, 0, 0.55))
    face(P, jaw=0.9, nose=0.9, cheeks=1.1, brow=0.9, smile=0.0055, blush=0.6)
    brows(P, 1.0, -9, y=0.007)
    hr = hair_cap(P, line=1.68, low=1.545, locks=13, vol=1.08, tris=2000)
    for x, z, tx, tz, w in ((-0.03, -0.03, -0.085, -0.115, 0.036), (0.03, -0.02, 0.03, -0.13, 0.04), (0.06, 0.0, 0.112, -0.07, 0.034),
                            (-0.05, 0.04, -0.118, 0.02, 0.034), (0.05, 0.06, 0.105, 0.075, 0.034), (0.0, 0.07, -0.04, 0.13, 0.038)):   # a loose mop, swept from the crown
        hr.add(curve([(x, 1.752, z), ((x + tx) / 2, 1.775, (z + tz) / 2), (tx, 1.728, tz)], w, 0.014, n=6), k=0.022, bone="Head")
    hr.add(curve([(0.0, 1.76, 0.03), (0.02, 1.795, 0.045), (0.045, 1.79, 0.075)], 0.017, 0.005, n=5), k=0.014, bone="Head")   # the one that won't lie down
    kf = P.part("kerchief", 0.0055, 1100, "trim", "Head")
    kf.add(torus((0, 1.677, 0.012), 0.127, 0.0175, (12, 0, 0)))
    kf.add(ball((0.0, 1.648, 0.15), 0.021), k=0.006)
    for sx in (1, -1):
        kf.add(curve([(0.008 * sx, 1.648, 0.152), (0.045 * sx, 1.625, 0.172), (0.06 * sx + 0.01, 1.575, 0.168)], 0.012, 0.02, n=6), k=0.005)
    b = P.part("body", 0.0088, 5000, "cloth", torso)
    legs(b, P, "pants", "boots", 0.92, boot_top=0.3, cuff="leather", wraps="linen")
    trunk(b, P, "cloth", waist=0.94)
    b.add(skirt(1.0, 0.74, 0.12, 0.185, 0.86, 7, 0.012, seed=2.2), k=0.02, bone=coatw)
    b.add(blob((0, 1.16, -0.03), (0.135 * P.w, 0.14, 0.108)), "cloth2", k=0.006, bone=torso)          # the apron's bib
    b.add(skirt(1.0, 0.56, 0.127, 0.205, 0.88, 5, 0.011, seed=0.4, split=(180, 1.0)), "cloth2", k=0.008, bone=coatw)
    b.paint(rbox((0.07, 0.72, -0.2), (0.038, 0.04, 0.07), 0, (0, 0, 9)), "trim")                      # patches
    b.paint(rbox((-0.08, 0.86, -0.18), (0.03, 0.028, 0.07), 0, (0, 0, -12)), "linen")
    belt(b, P, "leather", 0.965, 0.98, 0.02, "metal", 0.86)
    pouch(b, (0.14, 0.915, -0.05), 1.05, rot=(0, -60, 0))
    arms(b, P, "cloth", 1.0, fore="skin", cuff="cloth")
    b.add(torus((0, 1.375, 0.008), 0.078, 0.022, (12, 0, 0)), "trim", k=0.01, bone={"Chest": 0.7, "Neck": 0.3})
    hands(P, None, 1.08)
    k = P.part("basket", 0.0078, 2300, "linen", "Chest")
    for i in range(7):                                                                                # woven rings, wider toward the top
        k.add(torus((0, 1.02 + 0.05 * i, 0.245), 0.098 + 0.0095 * i, 0.027), k=0.008)
    k.add(torus((0, 1.365, 0.245), 0.168, 0.017), "leather", k=0.004)
    k.add(torus((0, 1.03, 0.245), 0.102, 0.016), "leather", k=0.004)
    for sx in (1, -1):
        k.add(curve([(0.09 * sx, 1.32, 0.15), (0.115 * sx, 1.4, 0.03), (0.115 * sx, 1.27, -0.125), (0.14 * sx, 1.09, -0.06), (0.12 * sx, 1.05, 0.15)], 0.0145, n=6), "leather", k=0.004)
    k.add(blob((0, 1.345, 0.245), (0.14, 0.04, 0.14)), "cloth2", k=0.01)                               # moss
    for i, (x, z, r, h) in enumerate(((-0.06, 0.2, 0.055, 0.075), (0.065, 0.225, 0.062, 0.1), (-0.02, 0.31, 0.066, 0.12), (0.075, 0.325, 0.044, 0.07), (-0.095, 0.285, 0.042, 0.06))):
        k.add(limb((x, 1.35, z), (x, 1.35 + h, z), 0.016, 0.012), "linen", k=0.004)
    caps = P.part("caps", 0.0055, 1500, "glow", "Chest")                                              # moon-caps
    for x, z, r, h in ((-0.06, 0.2, 0.055, 0.075), (0.065, 0.225, 0.062, 0.1), (-0.02, 0.31, 0.066, 0.12), (0.075, 0.325, 0.044, 0.07), (-0.095, 0.285, 0.042, 0.06)):
        caps.add(blob((x, 1.355 + h, z), (r, r * 0.66, r)), k=0.001)
        caps.carve(blob((x, 1.335 + h - r * 0.3, z), (r * 1.1, r * 0.45, r * 1.1)), "linen", k=0.004)
    ln = P.part("lantern", 0.0048, 900, "metal", "HandL")

    def H(s):
        return P.hand("L", s)
    ln.add(H(torus((0.026, -0.115, 0), 0.026, 0.0052, (0, 0, 90))))
    ln.add(H(cyl((0.026, -0.14, 0), (0.026, -0.165, 0), 0.036, 0.008)), k=0.004)
    ln.add(H(cyl((0.026, -0.265, 0), (0.026, -0.285, 0), 0.044, 0.006)), k=0.003)
    for i in range(4):
        a = 0.785 + i * 1.571
        x, z = 0.026 + 0.036 * math.cos(a), 0.036 * math.sin(a)
        ln.add(H(limb((x, -0.16, z), (x, -0.27, z), 0.0052)), k=0.002)
    c = H(ball((0.026, -0.215, 0), 0.02))
    P.ball((c.lo + c.hi) / 2, (0.027, 0.041, 0.027), "glow", "HandL", 10)
    return P


BUILDERS = {f.__name__: f for f in (scout, scout_wren, scout_imre, traveler, keeper_disk, keeper_chip, keeper_armory,
                                    keeper_arms, keeper_forge, keeper_shrine, keeper_modes, keeper_shard, keeper_curio, marrow, pell)}


def main(ids):
    os.makedirs(OUT, exist_ok=True)
    for cid in ids or BUILDERS:
        P = BUILDERS[cid]()
        tris, report = P.build()
        P.write(os.path.join(OUT, cid + ".glb"))
        print(f"{cid}: {tris} triangles ({', '.join(report)})", flush=True)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
