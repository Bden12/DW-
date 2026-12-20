"""Builds ShardFall's creature models in Blender: art/creatures/<id>.glb for the game and
art/creatures/src/<id>.blend to open and edit by hand.

    python build_creatures.py [id ...]          # with Blender's Python module (pip install bpy)

Needs tools/blender/rig.json (godot --headless --path . --script res://tools/export_rig.gd).
Each builder models its creature joint by joint in Godot coordinates (x right, y up, -z
forward), in the joint's own space, so the game's procedural animation drives the result
(art README §5). Triangle budgets: players 12k, enemies 6k, bosses 20k.
"""
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import Creature, Sculpt, _rot, ball, blob, cyl, fur, limb, rbox, tip, torus  # noqa: E402

REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "creatures")
SRC = os.path.join(OUT, "src")
RIG = json.load(open(os.path.join(HERE, "rig.json")))


def cindrel(c: Creature):
    """Rookie fire salamander: round and soft, big head, cooled-magma spine plates, tail flame."""
    # Body (Hips space; hips at 0.56).
    b = Sculpt("main")
    b.add(blob((0, 0.13, 0.01), (0.33, 0.3, 0.29)))                       # pot belly
    b.add(blob((0, 0.36, -0.01), (0.27, 0.24, 0.24)), k=0.12)              # chest
    b.add(limb((0, 0.42, -0.02), (0, 0.6, -0.05), 0.15, 0.13), k=0.08)     # neck
    b.add(limb((0, 0.08, 0.16), (0, 0.02, 0.32), 0.17, 0.15), k=0.1)       # tail root
    b.add(ball((0.27, 0.38, -0.02), 0.1), k=0.08, sym=True)                # shoulders
    b.add(blob((0.17, 0.0, 0.02), (0.15, 0.13, 0.15)), k=0.08, sym=True)   # haunches
    for i in range(5):   # cooled-magma plates down the back, a glowing seam showing between them
        at = (0, 0.52 - 0.125 * i, 0.19 + 0.05 * i)
        s = 1.0 - i * 0.1
        b.add(blob((0.06 * s, at[1], at[2]), (0.055 * s, 0.07 * s, 0.05 * s), (-35 - 8 * i, 0, 0)), "accent", k=0.012, sym=True)
    b.paint(limb((0, 0.6, 0.15), (0, 0.0, 0.3), 0.03), "glow")
    b.paint(blob((0, 0.19, -0.16), (0.22, 0.31, 0.17)), "belly")
    for i in range(4):   # soft scale bands across the belly
        b.carve(blob((0, 0.04 + 0.1 * i, -0.3 + abs(i - 1.5) * 0.015), (0.2, 0.006, 0.08)), k=0.01)
    b.carve(ball((0, 0.31, -0.262), 0.045), k=0.01, slot="dark")         # socket for the ember core
    c.sculpt("Hips", "body", b, 0.008, 2600)
    c.balls("Hips", "core", [((0, 0.31, -0.245), (0.05, 0.05, 0.035), "glow")], segs=12)

    # Head.
    h = Sculpt("main")
    h.add(blob((0, 0.14, 0.01), (0.27, 0.24, 0.26)))                     # cranium
    h.add(blob((0, 0.05, -0.22), (0.2, 0.14, 0.2)), k=0.1)                # muzzle
    h.add(ball((0.17, 0.03, -0.11), 0.11), k=0.08, sym=True)              # cheeks
    h.add(blob((0.12, 0.285, -0.15), (0.1, 0.05, 0.075), (0, 0, -14)), k=0.05, sym=True)   # brows, set to a frown
    h.add(tip((0.17, 0.24, 0.04), (0.34, 0.37, 0.14), 0.065), "accent", k=0.05, sym=True)   # frill, three spikes a side
    h.add(tip((0.2, 0.15, 0.05), (0.4, 0.2, 0.13), 0.052), "accent", k=0.04, sym=True)
    h.add(tip((0.2, 0.06, 0.05), (0.37, 0.05, 0.11), 0.042), "accent", k=0.04, sym=True)
    h.carve(ball((0.055, 0.1, -0.405), 0.02), k=0.012, slot="dark", sym=True)           # nostrils
    # The mouth: a groove that curls up at the corners, dark inside.
    h.carve(limb((0, -0.035, -0.375), (0.09, -0.03, -0.345), 0.013), k=0.01, slot="dark", sym=True)
    h.carve(limb((0.09, -0.03, -0.345), (0.165, 0.0, -0.265), 0.013, 0.01), k=0.01, slot="dark", sym=True)
    h.carve(ball((0.14, 0.19, -0.18), 0.082), k=0.02, sym=True)          # eye sockets
    h.paint(blob((0, -0.07, -0.18), (0.19, 0.075, 0.21)), "belly")       # chin
    c.sculpt("Head", "head", h, 0.006, 3000)
    c.eyes("Head", 0.08, (0.14, 0.19, -0.18), (0.1, 0.0, -1.0), iris=0.74, segs=12)
    fl = Sculpt("glow")   # crest of flame
    fl.add(tip((0, 0.3, 0.0), (0, 0.6, 0.12), 0.08))
    fl.add(tip((0.07, 0.28, 0.04), (0.15, 0.5, 0.18), 0.055), k=0.03, sym=True)
    c.sculpt("Head", "crest", fl, 0.008, 300)

    # Arms (arm joints at the shoulders; hand at about (0.03, -0.42, -0.08)).
    for i, s in enumerate((1.0, -1.0)):
        a = Sculpt("main")
        a.add(ball((0, 0, 0), 0.095))
        a.add(limb((0, 0, 0), (0.02 * s, -0.2, -0.02), 0.085, 0.066), k=0.04)
        a.add(limb((0.02 * s, -0.2, -0.02), (0.03 * s, -0.34, -0.06), 0.066, 0.07), k=0.03)
        a.add(blob((0.03 * s, -0.41, -0.07), (0.08, 0.065, 0.085)), k=0.04)
        for k in range(3):
            x = 0.03 * s + (k - 1) * 0.04
            a.add(limb((x, -0.42, -0.1), (x + (k - 1) * 0.012, -0.47, -0.15), 0.028, 0.022), k=0.02)
            a.add(tip((x + (k - 1) * 0.012, -0.47, -0.15), (x + (k - 1) * 0.016, -0.5, -0.19), 0.02),
                  "claw", k=0.006)
        a.add(limb((0.03 * s + 0.07 * s, -0.4, -0.06), (0.03 * s + 0.08 * s, -0.45, -0.12), 0.026, 0.02), k=0.02)  # thumb
        a.paint(blob((0.03 * s, -0.42, -0.08), (0.11, 0.1, 0.12)), "accent")   # cooled-rock gauntlet
        c.sculpt(f"Arm{i}", "arm", a, 0.006, 650)

    # Legs (leg joints at the hips; ground at y = -0.5).
    for i in range(2):
        g = Sculpt("main")
        g.add(blob((0, -0.08, 0), (0.15, 0.17, 0.16)))                     # thigh
        g.add(limb((0, -0.16, 0.01), (0, -0.39, 0.03), 0.11, 0.085), k=0.06)
        g.add(blob((0, -0.45, -0.05), (0.13, 0.07, 0.16)), k=0.05)         # foot
        g.add(ball((0, -0.44, 0.05), 0.075), k=0.04)                       # heel
        for k in range(3):
            x = (k - 1) * 0.06
            g.add(limb((x, -0.46, -0.13), (x * 1.3, -0.47, -0.21), 0.038, 0.032), k=0.02)
            g.add(tip((x * 1.3, -0.47, -0.21), (x * 1.4, -0.49, -0.26), 0.024), "claw", k=0.006)
        g.carve(rbox((0, -0.6, 0), (0.3, 0.1, 0.4), 0.0), k=0.01)          # flat soles
        g.paint(blob((0, -0.45, -0.06), (0.17, 0.1, 0.22)), "accent")      # cooled-rock boots
        c.sculpt(f"Leg{i}", "leg", g, 0.007, 650)

    # Tail: three joints, then the flame.
    r = "accent"
    t0 = Sculpt("main")
    t0.add(limb((0, 0, -0.06), (0, -0.04, 0.4), 0.15, 0.115))
    t0.add(tip((0, 0.1, 0.08), (0, 0.16, 0.18), 0.055), r, k=0.025)
    t0.add(tip((0, 0.07, 0.28), (0, 0.12, 0.37), 0.045), r, k=0.025)
    t0.paint(blob((0, -0.12, 0.17), (0.12, 0.06, 0.3)), "belly")
    c.sculpt("Tail0", "tail", t0, 0.008, 900)
    t1 = Sculpt("main")
    t1.add(limb((0, 0, -0.03), (0, -0.03, 0.34), 0.115, 0.075))
    t1.add(tip((0, 0.07, 0.1), (0, 0.1, 0.18), 0.036), r, k=0.02)
    t1.paint(blob((0, -0.09, 0.15), (0.09, 0.045, 0.24)), "belly")
    c.sculpt("Tail1", "tail", t1, 0.007, 450)
    t2 = Sculpt("main")
    t2.add(limb((0, 0, -0.03), (0, 0.01, 0.08), 0.075, 0.06))
    c.sculpt("Tail2", "tail", t2, 0.006, 150)
    f = Sculpt("glow")    # three licks of flame...
    f.add(tip((0, 0.03, 0.08), (0, 0.46, 0.24), 0.11))
    f.add(tip((0.04, 0.04, 0.1), (0.13, 0.32, 0.3), 0.07), k=0.05)
    f.add(tip((-0.04, 0.04, 0.1), (-0.11, 0.28, 0.04), 0.065), k=0.05)
    c.sculpt("Tail2", "flame", f, 0.008, 350)
    core = Sculpt("eye")  # ...around a hot core
    core.add(tip((0, 0.05, 0.1), (0, 0.3, 0.18), 0.06))
    c.sculpt("Tail2", "core", core, 0.008, 120)


def pyrefang(c: Creature):
    """Cindrel's fox grown up (Slash line): a lean upright fire-fox. White coat, black mask, ear tips,
    gloves and boots as Cindrel's; the ears' insides and the jaw tufts turned to flame blades, a flame
    mane at the nape, a ruff over the chest around the ember core, and a big bushy tail with a bigger flame."""
    W, K = "main", "accent"   # white coat, black markings
    for i in range(2):   # legs: joint at the hip, ground at y = -0.86; a fox's springy hock
        g = Sculpt(W)
        g.add(limb((0, -0.02, 0.01), (0, -0.36, -0.04), 0.105, 0.072), k=0.05)         # thigh, tapering to the knee
        g.add(blob((0, -0.16, -0.045), (0.08, 0.13, 0.07), (8, 0, 0)), k=0.05)         # quad in front
        g.add(blob((0, -0.13, 0.05), (0.075, 0.12, 0.065)), k=0.05)                    # hamstring behind
        g.add(ball((0, -0.37, -0.05), 0.072), k=0.03)                                 # knee
        g.add(tip((0, -0.08, 0.1), (0, -0.27, 0.23), 0.06), k=0.05)                  # fur tufts behind the thigh
        g.add(tip((0.03, -0.14, 0.09), (0.05, -0.3, 0.17), 0.045), k=0.04)
        g.add(limb((0, -0.37, -0.04), (0, -0.6, 0.1), 0.068, 0.055), k=0.04)         # shin
        g.add(tip((0, -0.56, 0.12), (0, -0.62, 0.22), 0.04), k=0.03)                 # tuft at the hock
        g.add(limb((0, -0.6, 0.1), (0, -0.79, 0.0), 0.062, 0.068), k=0.04)           # hock
        g.add(blob((0, -0.81, -0.08), (0.095, 0.055, 0.15)), k=0.04)                 # paw
        for k in range(3):
            x = (k - 1) * 0.05
            g.add(limb((x, -0.82, -0.15), (x * 1.2, -0.83, -0.22), 0.03, 0.026), k=0.015)
            g.add(tip((x * 1.2, -0.83, -0.22), (x * 1.3, -0.85, -0.27), 0.019), "claw", k=0.005)
        g.carve(rbox((0, -0.96, 0), (0.3, 0.1, 0.4), 0.0), k=0.008)
        g.paint(fur(blob((0, -0.78, 0.0), (0.14, 0.25, 0.22)), 0.09, 0.03, (0, 1, 0), i), K)   # black boots, a furry top edge
        c.sculpt(f"Leg{i}", "leg", g, 0.004, 2000)

    b = Sculpt(W)   # body (hips at 0.9)
    b.add(blob((0, 0.05, 0.02), (0.155, 0.11, 0.125), (15, 0, 0)))                   # pelvis, tipped forward, not hanging low
    b.add(blob((0.075, 0.02, 0.085), (0.085, 0.095, 0.085)), k=0.05, sym=True)        # glutes behind
    b.add(limb((0, 0.1, 0.02), (0, 0.36, -0.02), 0.125, 0.13), k=0.08)             # waist
    b.add(blob((0, 0.27, -0.065), (0.13, 0.15, 0.11)), k=0.08)                     # abdomen
    b.add(blob((0, 0.5, -0.05), (0.22, 0.25, 0.19), (-12, 0, 0)), k=0.1)            # ribcage
    b.add(blob((0, 0.56, -0.13), (0.17, 0.13, 0.1), (-10, 0, 0)), k=0.08)           # chest
    b.add(blob((0.12, 0.47, -0.03), (0.075, 0.15, 0.1), (0, 0, 12)), k=0.08, sym=True)   # lats
    b.add(limb((0, 0.74, -0.05), (0.24, 0.645, -0.06), 0.085, 0.07), k=0.08, sym=True)   # shoulders sloping down from the neck
    b.add(limb((0, 0.62, -0.08), (0, 0.88, -0.14), 0.11, 0.095), k=0.06)            # neck
    b.add(limb((0, 0.05, 0.1), (0, 0.0, 0.26), 0.1, 0.095), k=0.08)                # tail root, slimmer
    for j in range(7):   # the ruff: a ragged V of fur over the chest, pointing down at the core
        x = (j - 3) * 0.05 + (_jit(j, 1) - 0.5) * 0.02
        drop = 0.2 + 0.07 * _jit(j, 2) - abs(j - 3) * 0.035
        b.add(tip((x, 0.8, -0.16), (x * 1.3, 0.78 - drop, -0.29 - 0.02 * _jit(j, 3)), 0.06 + 0.015 * _jit(j, 4)), k=0.03)
    for s in (1.0, -1.0):   # tufts at the sides of the neck and the hips
        b.add(tip((0.1 * s, 0.82, -0.08), (0.23 * s, 0.74, 0.0), 0.05), k=0.03)
        b.add(tip((0.12 * s, 0.86, -0.05), (0.21 * s, 0.86, 0.06), 0.04), k=0.03)
        b.add(tip((0.12 * s, 0.12, 0.07), (0.18 * s, 0.02, 0.18), 0.04), k=0.035)   # flank tuft, swept back
    for s in (1.0, -1.0):   # shoulder fluff, black-tipped
        b.add(tip((0.2 * s, 0.72, -0.04), (0.4 * s, 0.66, 0.06), 0.07), k=0.04)
        b.paint(fur(ball((0.38 * s, 0.665, 0.05), 0.05), 0.025, 0.025, (s, -0.3, 0)), K)
    for i in range(5):   # the spine plates become black fur blades swept back
        y = 0.8 - 0.13 * i
        z = 0.12 + 0.01 * i
        s = 1.0 - i * 0.12
        b.add(tip((0, y, z - 0.04), (0, y + 0.03 * s, z + 0.19 * s), 0.06 * s), K, k=0.015)
    b.paint(fur(blob((0, 0.32, -0.16), (0.12, 0.26, 0.1)), 0.03, 0.025, (0, 1, 0), 12), "belly")
    # A black flame of fur on the chest, as Cindrel's: around the core, licking up into the ruff.
    b.paint(fur(blob((0, 0.4, -0.25), (0.11, 0.12, 0.15)), 0.035, 0.025, (0, 1, 0), 8), K)   # the base, round the core
    for j in range(5):   # tongues of the flame, deep in z so they meet the curved chest
        x = (j - 2) * 0.045
        hgt = 0.24 - abs(j - 2) * 0.05 + 0.04 * _jit(j, 11)
        b.paint(fur(blob((x, 0.44 + hgt * 0.6, -0.25), (0.028, hgt * 0.7, 0.15), (0, 0, -x * 200)), 0.02, 0.02, (0, 1, 0), 20 + j), K)
    b.paint(fur(blob((0, 0.25, -0.2), (0.045, 0.13, 0.15)), 0.03, 0.022, (0, -1, 0), 9), K)   # its tail, down the belly
    for j in (1, 5):   # two ruff tufts tipped black, either side of it
        x = (j - 3) * 0.05 + (_jit(j, 1) - 0.5) * 0.02
        drop = 0.2 + 0.07 * _jit(j, 2) - abs(j - 3) * 0.035
        b.paint(ball((x * 1.3, 0.78 - drop + 0.03, -0.29 - 0.02 * _jit(j, 3)), 0.04), K)
    b.carve(ball((0, 0.43, -0.262), 0.042), k=0.01, slot="dark")                   # socket for the ember core
    c.sculpt("Hips", "body", b, 0.0042, 6600)
    c.balls("Hips", "core", [((0, 0.43, -0.25), (0.048, 0.048, 0.032), "glow")], segs=16)
    m = Sculpt("glow")   # the flame mane at the nape
    m.add(tip((0, 0.8, 0.02), (0, 1.02, 0.28), 0.075))
    m.add(tip((0.06, 0.76, 0.03), (0.15, 0.9, 0.26), 0.05), k=0.03, sym=True)
    c.sculpt("Hips", "mane", m, 0.006, 600)

    for i, s in enumerate((1.0, -1.0)):   # arms (hand at about (0, -0.68, -0.1))
        a = Sculpt(W)
        a.add(ball((0, -0.01, 0), 0.072))                                             # shoulder
        a.add(limb((0, -0.02, 0.0), (0, -0.3, 0.02), 0.072, 0.052), k=0.03)           # upper arm, tapering
        a.add(blob((0.012 * s, -0.07, 0.0), (0.075, 0.075, 0.07)), k=0.04)            # deltoid
        a.add(blob((0, -0.17, -0.028), (0.05, 0.085, 0.045)), k=0.035)                # bicep, in front
        a.add(ball((0, -0.31, 0.025), 0.05), k=0.025)                                 # elbow
        a.add(limb((0, -0.31, 0.02), (0, -0.585, -0.085), 0.056, 0.038), k=0.025)     # forearm down to a slim wrist
        a.add(blob((0, -0.38, -0.005), (0.06, 0.085, 0.056), (-20, 0, 0)), k=0.035)    # forearm muscle near the elbow
        a.add(tip((0.01 * s, -0.31, 0.06), (0.025 * s, -0.37, 0.14), 0.032), k=0.025)  # elbow tuft
        a.add(tip((0.03 * s, -0.42, 0.035), (0.05 * s, -0.5, 0.12), 0.026), K, k=0.02)   # a black tuft swept back off the forearm
        a.add(blob((0, -0.655, -0.11), (0.058, 0.05, 0.064)), k=0.025)                # palm
        glove = blob((0, -0.62, -0.08), (0.11, 0.17, 0.12), (-20, 0, 0))
        a.paint(fur(glove, 0.09, 0.026, (0, 1, 0.2), i), K)                             # black glove, furry at the top
        a.paint(ball((0, -0.74, -0.15), 0.13), K)                                     # the paw         # black glove
        for k in range(3):
            x = (k - 1) * 0.036
            a.add(limb((x, -0.69, -0.13), (x * 1.2, -0.76, -0.17), 0.021, 0.017), k=0.012)
            a.add(tip((x * 1.2, -0.76, -0.17), (x * 1.3, -0.82, -0.21), 0.017), "claw", k=0.004)
        c.sculpt(f"Arm{i}", "arm", a, 0.004, 1250)

    h = Sculpt(W)   # head: the fox skull, longer muzzle
    h.add(blob((0, 0.1, 0.02), (0.19, 0.17, 0.19)))                                 # cranium
    h.add(limb((0, 0.05, -0.1), (0, 0.0, -0.42), 0.11, 0.045), k=0.08)              # muzzle
    h.add(blob((0, 0.08, -0.22), (0.08, 0.06, 0.14), (-12, 0, 0)), k=0.06)           # bridge of the nose
    h.add(blob((0.095, 0.185, -0.155), (0.075, 0.024, 0.06), (0, -15, 26)), K, k=0.03, sym=True)   # heavy black brows in a V scowl
    for tuft in (((0.12, 0.0, -0.02), (0.31, -0.05, 0.12), 0.065),      # cheek ruff, flame-tipped
                 ((0.11, -0.06, -0.05), (0.26, -0.15, 0.06), 0.05),
                 ((0.13, 0.06, 0.0), (0.29, 0.07, 0.13), 0.05),
                 ((0.13, -0.02, 0.03), (0.27, -0.1, 0.16), 0.045)):
        h.add(tip(*tuft), k=0.05, sym=True)
        h.paint(ball(tuple(np.array(tuft[1]) * 0.93 + np.array(tuft[0]) * 0.07), 0.075), "eye", sym=True)
    ear0, ear1 = np.array((0.1, 0.2, 0.04)), np.array((0.24, 0.57, 0.09))   # broad triangular ears
    tilt = (8, 0, -21)
    for k in range(5):
        u = k / 4
        h.add(blob(tuple(ear0 + (ear1 - ear0) * u * 0.8), (0.1 * (1 - u) + 0.025, 0.085, 0.045 * (1 - u) + 0.02), tilt),
              k=0.03, sym=True)
    h.add(tip(tuple(ear0 + (ear1 - ear0) * 0.7), tuple(ear1), 0.035), k=0.02, sym=True)
    for j, (dx, dy) in enumerate(((-0.02, 0.0), (0.015, 0.03))):   # white fluff spilling out of each ear
        h.add(tip((0.11 + dx, 0.25 + dy, 0.0), (0.09 + dx * 2, 0.36 + dy, -0.03), 0.025), k=0.015, sym=True)
    for j in range(3):   # a ragged crown between the ears
        x = (j - 1) * 0.04
        h.add(tip((x, 0.22, 0.0), (x * 1.6, 0.31 + 0.03 * _jit(j, 5), 0.08), 0.04), k=0.03)
    mid = ear0 + (ear1 - ear0) * 0.45
    h.paint(fur(blob((mid[0], mid[1], mid[2] + 0.06), (0.16, 0.32, 0.035), tilt), 0.035, 0.022, (0.3, -1, 0)), K, sym=True)        # black backs
    h.paint(blob(tuple(ear0 + (ear1 - ear0) * 0.82), (0.07, 0.1, 0.1), tilt), K, sym=True)        # black tips
    h.paint(blob((mid[0], mid[1] - 0.02, mid[2] - 0.03), (0.055, 0.15, 0.03), tilt), "eye", sym=True)   # ember inside
    h.paint(fur(blob((0, 0.135, -0.16), (0.21, 0.065, 0.17)), 0.04, 0.022, (0, -1, 0.3), 3), K)                       # the mask, across the eyes
    h.paint(fur(limb((0.12, 0.15, -0.12), (0.16, 0.23, 0.03), 0.05), 0.035, 0.022, (0, 0.3, 1), 4), K, sym=True)      # swept up to the ears
    h.paint(limb((0.1, 0.1, -0.18), (0.13, 0.03, -0.12), 0.03, 0.012), K, sym=True)   # a streak under each eye
    h.add(ball((0, 0.035, -0.445), 0.036), K, k=0.02)                               # nose
    for j in range(2):   # snarl creases wrinkling the top of the muzzle
        z = -0.3 - 0.045 * j
        h.add(limb((0.0, 0.08 - 0.01 * j, z), (0.045, 0.06 - 0.01 * j, z + 0.025), 0.009), k=0.01, sym=True)
    h.add(blob((0.06, -0.01, -0.33), (0.028, 0.016, 0.06), (0, -10, 12)), k=0.015, sym=True)   # upper lip curled up off the fangs
    h.paint(blob((0, -0.05, -0.2), (0.12, 0.05, 0.22)), "belly")                    # chin
    h.carve(limb((0, -0.03, -0.41), (0.06, -0.03, -0.32), 0.011), k=0.008, slot="dark", sym=True)   # mouth
    h.carve(limb((0.06, -0.03, -0.32), (0.11, -0.005, -0.2), 0.011, 0.008), k=0.008, slot="dark", sym=True)
    h.carve(limb((0.035, -0.035, -0.37), (0.085, -0.03, -0.29), 0.016), k=0.008, slot="dark", sym=True)   # bared gap
    for x, z, ln in ((0.05, -0.355, 0.07), (0.08, -0.3, 0.045)):   # fangs, the front pair long
        h.add(tip((x, -0.015, z), (x - 0.006, -0.015 - ln, z - 0.008), 0.014), "claw", k=0.004, sym=True)
    h.carve(ball((0.1, 0.135, -0.16), 0.054), k=0.014, sym=True)                    # eye sockets
    h.add(blob((0.1, 0.16, -0.172), (0.072, 0.032, 0.058), (0, -22, 20)), K, k=0.012, sym=True)   # upper lids slanting in: a glare
    h.add(blob((0.1, 0.097, -0.168), (0.064, 0.02, 0.05), (0, -22, 14)), K, k=0.012, sym=True)   # lower lids
    c.sculpt("Head", "head", h, 0.0038, 4600)
    c.eyes("Head", 0.048, (0.1, 0.135, -0.16), (0.15, 0.0, -1.0), iris=0.72, pupil=0.5, segs=16)   # more amber round a tighter pupil: a glare, no white ring

    t0 = Sculpt(W)   # tail: bushy, widest in the middle, black streaks, a big flame
    t0.add(limb((0, 0, -0.04), (0, -0.1, 0.42), 0.1, 0.17))
    for j in range(3):   # tufts along the tail break its outline
        u = 0.3 + 0.25 * j
        for s in (1.0, -1.0):
            ang = (0.5 + 0.8 * _jit(j, 6 if s > 0 else 7))
            r0 = 0.1 + 0.07 * u
            t0.add(tip((0.6 * r0 * s * math.sin(ang), -0.1 * u + r0 * 0.6 * math.cos(ang), 0.42 * u),
                       (1.2 * r0 * s * math.sin(ang), -0.1 * u + r0 * 1.1 * math.cos(ang), 0.42 * u + 0.16), 0.045), k=0.04)
    c.sculpt("Tail0", "tail", t0, 0.0055, 1150)
    t1 = Sculpt(W)
    t1.add(limb((0, 0, -0.06), (0, -0.04, 0.34), 0.175, 0.15))
    t1.add(blob((0, -0.01, 0.17), (0.2, 0.185, 0.2)), k=0.08)                         # the bushy middle
    for s in (1.0, -1.0):
        t1.add(tip((0.12 * s, 0.02, 0.05), (0.24 * s, 0.05, 0.32), 0.07), k=0.06)
        t1.add(tip((0.08 * s, 0.12, 0.12), (0.17 * s, 0.2, 0.36), 0.055), k=0.05)
        t1.add(tip((0.1 * s, -0.12, 0.1), (0.16 * s, -0.2, 0.34), 0.05), k=0.05)
        t1.paint(fur(limb((0.17 * s, 0.07, 0.36), (0.19 * s, 0.05, 0.08), 0.06, 0.02), 0.06, 0.03, (0, 0, -1), 5), K)   # streaks running into the black tip
    t1.paint(fur(limb((0, 0.18, 0.36), (0, 0.19, 0.02), 0.065, 0.02), 0.06, 0.03, (0, 0, -1), 6), K)
    t1.paint(fur(blob((0, -0.03, 0.4), (0.2, 0.2, 0.12)), 0.14, 0.035, (0, 0, -1), 7), K)                           # black before the flame
    c.sculpt("Tail1", "tail", t1, 0.0055, 1100)
    t2 = Sculpt(K)
    t2.add(blob((0, 0.0, 0.06), (0.14, 0.13, 0.12)))
    c.sculpt("Tail2", "tail", t2, 0.006, 300)
    f = Sculpt("glow")
    f.add(tip((0, 0.0, 0.05), (0, 0.22, 0.74), 0.19))
    f.add(tip((0.05, 0.02, 0.08), (0.2, 0.28, 0.52), 0.1), k=0.05, sym=True)
    f.add(tip((0, 0.06, 0.08), (0, 0.38, 0.42), 0.07), k=0.05)
    c.sculpt("Tail2", "flame", f, 0.006, 850)
    core = Sculpt("eye")
    core.add(tip((0, 0.02, 0.1), (0, 0.13, 0.48), 0.075))
    c.sculpt("Tail2", "core", core, 0.007, 200)


def _hit(sc, a, d, far=1.5):
    """The first point on a sculpt's surface from a, along d (for placing marks and cores on a body)."""
    a, d = np.array(a, float), np.array(d, float) / np.linalg.norm(d)
    ts = np.linspace(0.0, far, 600)
    v = sc.field(a[None, :] + ts[:, None] * d[None, :])
    i = int(np.argmax(v < 0.0))
    return a + d * ts[max(i, 0)]


def magmaul(c: Creature):
    """Cindrel's fox grown into a brute (Blunt line): a hulking fire-fox, arms to the knees. White coat
    and the line's black mask, ears, gauntlets and boots; a thick fur mantle with black cooled-rock slabs
    on the shoulders, boulder fists with ember cracks, the widest skull of the line with a heavy jaw and
    tusks, a big ember core with glowing cracks in a black chest flame, a thick bushy tail with the flame."""
    W, K = "main", "accent"
    for i in range(2):   # legs: joint at the hip, ground at y = -0.56; short and thick
        g = Sculpt(W)
        g.add(limb((0, 0.04, 0.0), (0, -0.25, -0.03), 0.2, 0.15))                     # thigh
        g.add(blob((0, -0.1, -0.08), (0.15, 0.15, 0.12), (8, 0, 0)), k=0.06)           # quad
        g.add(blob((0, -0.08, 0.09), (0.14, 0.14, 0.11)), k=0.06)                      # hamstring
        g.add(ball((0, -0.27, -0.05), 0.125), k=0.04)                                  # knee
        g.add(limb((0, -0.27, -0.03), (0, -0.47, 0.03), 0.14, 0.12), k=0.05)           # shin
        g.add(blob((0, -0.5, -0.1), (0.17, 0.08, 0.23)), k=0.05)                      # paw
        for k in range(3):
            x = (k - 1) * 0.1
            g.add(limb((x, -0.51, -0.24), (x * 1.15, -0.52, -0.33), 0.055, 0.048), k=0.02)
            g.add(tip((x * 1.15, -0.52, -0.33), (x * 1.25, -0.54, -0.41), 0.034), "claw", k=0.006)
        for k, (x, y) in enumerate(((0.0, -0.05), (0.08, -0.12), (-0.07, -0.16))):   # tufts behind the thigh
            g.add(tip((x, y, 0.14), (x * 1.4, y - 0.12, 0.28), 0.06), k=0.04)
        g.carve(rbox((0, -0.66, 0), (0.4, 0.1, 0.5), 0.0), k=0.01)
        g.paint(fur(blob((0, -0.47, -0.03), (0.23, 0.17, 0.32)), 0.1, 0.04, (0, 1, 0), 30 + i), K)   # boots
        c.sculpt(f"Leg{i}", "leg", g, 0.006, 1600)

    b = Sculpt(W)   # body (hips at 0.62): a barrel chest on a lean-ish waist, a heavy mantle
    b.add(blob((0, 0.12, 0.05), (0.38, 0.2, 0.28), (12, 0, 0)))                      # pelvis
    b.add(blob((0.16, 0.08, 0.2), (0.17, 0.16, 0.15)), k=0.07, sym=True)             # glutes
    b.add(limb((0, 0.15, 0.04), (0, 0.6, -0.02), 0.34, 0.4), k=0.1)                 # waist
    b.add(blob((0, 0.45, -0.12), (0.34, 0.28, 0.28)), k=0.1)                        # abdomen
    b.add(blob((0, 0.86, -0.04), (0.56, 0.4, 0.42), (-10, 0, 0)), k=0.14)            # ribcage
    b.add(blob((0, 0.93, -0.28), (0.44, 0.28, 0.22), (-12, 0, 0)), k=0.1)            # chest
    b.add(blob((0.38, 0.76, 0.02), (0.19, 0.3, 0.28), (0, 0, 14)), k=0.1, sym=True)   # lats
    b.add(limb((0, 1.2, -0.06), (0.62, 1.1, -0.04), 0.22, 0.19), k=0.1, sym=True)    # traps sloping to the shoulders
    b.add(limb((0, 1.04, -0.2), (0, 1.03, -0.42), 0.22, 0.19), k=0.08)              # a short, low neck
    b.add(limb((0, 0.14, 0.22), (0, 0.1, 0.4), 0.15, 0.14), k=0.08)                # tail root
    for j in range(11):   # the mantle: a ragged ruff of fur round the neck and over the chest
        u = (j - 5) / 5.0
        ang = u * 1.25
        r0 = 0.42 + 0.05 * _jit(j, 1)
        at = (math.sin(ang) * 0.36, 1.08, -0.2 - math.cos(ang) * 0.22)
        to = (math.sin(ang) * r0 * 1.25, 0.82 - 0.12 * _jit(j, 2) + abs(u) * 0.16,
              -0.25 - math.cos(ang) * 0.36 - 0.04 * _jit(j, 3))
        b.add(tip(at, to, 0.1 + 0.03 * _jit(j, 4)), k=0.05)
        if j % 3 == 1:
            b.paint(fur(ball(to, 0.07), 0.03, 0.03, (0, 1, 0), 40 + j), K)          # black-tipped tufts
    for s in (1.0, -1.0):   # cooled-rock slabs on the shoulders, ember cracks between
        for (x, y, z), rr in (((0.6, 1.32, 0.0), (0.22, 0.13, 0.22)), ((0.42, 1.36, 0.14), (0.15, 0.1, 0.14)),
                              ((0.74, 1.22, -0.14), (0.13, 0.1, 0.13)), ((0.5, 1.3, -0.16), (0.12, 0.08, 0.12))):
            b.add(blob((x * s, y, z), rr, (15, 25 * s, 12 * s)), K, k=0.035)
        b.paint(limb((0.46 * s, 1.44, 0.06), (0.66 * s, 1.42, -0.06), 0.034), "glow")
        b.paint(limb((0.58 * s, 1.45, 0.04), (0.64 * s, 1.37, 0.17), 0.03), "glow")
        b.add(tip((0.3 * s, 0.25, 0.18), (0.42 * s, 0.12, 0.34), 0.08), k=0.05)      # flank tufts, swept back
    for i in range(4):   # black fur slabs down the spine
        y = 1.18 - 0.2 * i
        bk = _hit(b, (0, y, 1.2), (0, 0, -1))
        sc = 1.0 - 0.12 * i
        b.add(tip(tuple(bk - (0, 0, 0.06)), tuple(bk + (0, 0.06 * sc, 0.24 * sc)), 0.12 * sc), K, k=0.03)
    core = _hit(b, (0, 0.62, -1.2), (0, 0, 1))
    b.paint(fur(blob((0, 0.42, -0.3), (0.2, 0.3, 0.2)), 0.05, 0.035, (0, 1, 0), 9), "belly")
    b.paint(fur(blob((0, core[1], -0.4), (0.19, 0.2, 0.3)), 0.06, 0.035, (0, 1, 0), 10), K)   # the chest flame
    for j in range(5):
        x = (j - 2) * 0.08
        hgt = 0.4 - abs(j - 2) * 0.08 + 0.06 * _jit(j, 11)
        b.paint(fur(blob((x, core[1] + 0.05 + hgt * 0.6, -0.4), (0.05, hgt * 0.7, 0.3), (0, 0, -x * 110)),
                    0.035, 0.03, (0, 1, 0), 50 + j), K)
    for j in range(5):   # glowing cracks out from the core
        ang = math.radians(-30 + 60 * j + 25 * _jit(j, 12))
        far = _hit(b, (core[0] + math.cos(ang) * 0.24, core[1] + math.sin(ang) * 0.24, -1.2), (0, 0, 1))
        b.paint(limb(tuple(core), tuple(far), 0.034, 0.014), "glow")
    b.carve(ball(tuple(core + (0, 0, 0.012)), 0.085), k=0.015, slot="dark")
    c.sculpt("Hips", "body", b, 0.007, 5800)
    c.balls("Hips", "core", [(tuple(core + (0, 0, 0.03)), (0.1, 0.1, 0.06), "glow")], segs=18)

    h = Sculpt(W)   # head: the line's fox skull at its widest; a heavy jaw, a short thick muzzle
    h.add(blob((0, 0.08, 0.0), (0.27, 0.22, 0.25)))                                # cranium
    h.add(limb((0, 0.0, -0.15), (0, -0.03, -0.46), 0.16, 0.085), k=0.09)           # muzzle
    h.add(blob((0, 0.07, -0.3), (0.1, 0.07, 0.16), (-12, 0, 0)), k=0.07)            # bridge of the nose
    h.add(blob((0, -0.13, -0.24), (0.17, 0.08, 0.2)), k=0.08)                       # heavy jaw
    h.add(ball((0.17, -0.1, -0.07), 0.12), k=0.08, sym=True)                        # jaw corners
    for tuft in (((0.18, 0.02, -0.02), (0.42, -0.05, 0.14), 0.1),                   # cheek ruff, ember-tipped
                 ((0.16, -0.08, -0.06), (0.36, -0.2, 0.08), 0.08),
                 ((0.19, 0.1, 0.0), (0.4, 0.1, 0.16), 0.075),
                 ((0.18, -0.02, 0.04), (0.36, -0.12, 0.22), 0.07)):
        h.add(tip(*tuft), k=0.06, sym=True)
        h.paint(ball(tuple(np.array(tuft[1]) * 0.97 + np.array(tuft[0]) * 0.03), 0.045), "eye", sym=True)
    ear0, ear1 = np.array((0.15, 0.22, 0.02)), np.array((0.33, 0.58, 0.08))        # thick ears, shorter than Pyrefang's
    tilt = (8, 0, -30)
    for k in range(5):
        u = k / 4
        h.add(blob(tuple(ear0 + (ear1 - ear0) * u * 0.8), (0.13 * (1 - u) + 0.04, 0.08, 0.06 * (1 - u) + 0.03), tilt),
              k=0.035, sym=True)
    h.add(tip(tuple(ear0 + (ear1 - ear0) * 0.7), tuple(ear1 + (ear1 - ear0) * 0.1), 0.05), k=0.025, sym=True)
    mid = ear0 + (ear1 - ear0) * 0.45
    h.paint(fur(blob((mid[0], mid[1], mid[2] + 0.07), (0.2, 0.3, 0.045), tilt), 0.04, 0.026, (0.3, -1, 0)), K, sym=True)
    h.paint(blob(tuple(ear0 + (ear1 - ear0) * 0.85), (0.09, 0.1, 0.12), tilt), K, sym=True)
    h.paint(blob(tuple(ear0 + (ear1 - ear0) * 0.5 - (0, 0, 0.045)), (0.055, 0.17, 0.035), tilt), "eye", sym=True)
    for j in range(4):   # a ragged crown
        x = (j - 1.5) * 0.06
        h.add(tip((x, 0.26, 0.0), (x * 1.5, 0.35 + 0.04 * _jit(j, 5), 0.1), 0.055), k=0.04)
    h.paint(fur(blob((0, 0.11, -0.2), (0.3, 0.085, 0.22)), 0.045, 0.026, (0, -1, 0.3), 3), K)          # the mask
    h.paint(fur(limb((0.16, 0.12, -0.16), (0.2, 0.22, 0.02), 0.065), 0.04, 0.026, (0, 0.3, 1), 4), K, sym=True)
    h.paint(limb((0.13, 0.06, -0.24), (0.17, -0.03, -0.16), 0.04, 0.015), K, sym=True)
    h.add(ball((0, 0.02, -0.535), 0.05), K, k=0.025)                                # nose
    for j in range(2):   # snarl creases
        z = -0.38 - 0.06 * j
        h.add(limb((0.0, 0.1 - 0.012 * j, z), (0.07, 0.07 - 0.012 * j, z + 0.03), 0.012), k=0.012, sym=True)
    h.paint(blob((0, -0.16, -0.26), (0.15, 0.06, 0.2)), "belly")                   # chin
    h.carve(limb((0.0, -0.06, -0.5), (0.1, -0.06, -0.38), 0.016), k=0.01, slot="dark", sym=True)   # mouth
    h.carve(limb((0.1, -0.06, -0.38), (0.17, -0.03, -0.22), 0.016, 0.012), k=0.01, slot="dark", sym=True)
    h.carve(limb((0.05, -0.065, -0.45), (0.12, -0.06, -0.35), 0.022), k=0.01, slot="dark", sym=True)   # bared gap
    for x, z, ln in ((0.065, -0.44, 0.08), (0.11, -0.37, 0.05)):   # fangs
        h.add(tip((x, -0.04, z), (x - 0.006, -0.04 - ln, z - 0.01), 0.02), "claw", k=0.005, sym=True)
    h.add(tip((0.13, -0.11, -0.34), (0.16, 0.0, -0.37), 0.026), "claw", k=0.005, sym=True)   # tusks up from the jaw
    h.carve(ball((0.13, 0.1, -0.23), 0.068), k=0.016, sym=True)                     # eye sockets
    h.add(blob((0.13, 0.133, -0.245), (0.09, 0.04, 0.072), (0, -22, 20)), K, k=0.014, sym=True)   # upper lids: a glare
    h.add(blob((0.13, 0.058, -0.24), (0.08, 0.026, 0.062), (0, -22, 14)), K, k=0.014, sym=True)   # lower lids
    h.add(blob((0.125, 0.175, -0.24), (0.11, 0.04, 0.085), (0, -15, 24)), K, k=0.035, sym=True)   # heavy brows, V scowl
    c.sculpt("Head", "head", h, 0.0045, 5000)
    c.eyes("Head", 0.06, (0.13, 0.1, -0.23), (0.15, 0.0, -1.0), iris=0.72, pupil=0.5, segs=16)
    fl = Sculpt("glow")   # a short crest of flame between the ears
    fl.add(tip((0, 0.28, 0.02), (0, 0.48, 0.2), 0.09))
    fl.add(tip((0.07, 0.26, 0.04), (0.14, 0.42, 0.2), 0.055), k=0.03, sym=True)
    c.sculpt("Head", "crest", fl, 0.006, 500)

    for i, s in enumerate((1.0, -1.0)):   # arms to the knees, boulder fists (hand at (0, -1.0, -0.1))
        a = Sculpt(W)
        a.add(ball((0, -0.02, 0), 0.19))
        a.add(blob((0.04 * s, -0.1, 0.0), (0.21, 0.19, 0.19)), k=0.06)               # deltoid
        a.add(limb((0, -0.05, 0.0), (0, -0.43, 0.03), 0.17, 0.13), k=0.05)           # upper arm
        a.add(blob((0, -0.24, -0.07), (0.12, 0.15, 0.1)), k=0.05)                   # bicep
        a.add(ball((0, -0.45, 0.04), 0.125), k=0.04)                                 # elbow
        a.add(limb((0, -0.45, 0.03), (0, -0.82, -0.07), 0.15, 0.12), k=0.05)         # forearm
        a.add(blob((0, -0.58, -0.01), (0.17, 0.16, 0.15), (-15, 0, 0)), k=0.06)       # forearm swell, a brute's
        a.add(tip((0.03 * s, -0.43, 0.1), (0.07 * s, -0.52, 0.27), 0.06), k=0.04)    # elbow tuft
        a.add(tip((0.08 * s, -0.6, 0.08), (0.14 * s, -0.7, 0.22), 0.05), K, k=0.03)   # black tuft off the forearm
        a.paint(fur(blob((0, -0.86, -0.08), (0.24, 0.24, 0.25), (-15, 0, 0)), 0.1, 0.04, (0, 1, 0.2), 60 + i), K)   # gauntlet
        a.add(blob((0, -1.0, -0.1), (0.23, 0.2, 0.24), (10, 20 * s, 0)), K, k=0.05)    # the boulder fist
        for k in range(4):   # knuckles
            a.add(ball(((k - 1.5) * 0.11, -0.97 + 0.02 * _jit(k, 13), -0.3), 0.075), K, k=0.03)
        for k in range(3):
            x = (k - 1) * 0.14
            a.add(tip((x, -0.98, -0.34), (x * 1.1, -0.96, -0.52), 0.05), "claw", k=0.008)
        a.paint(limb((-0.18, -0.91, -0.33), (0.2, -0.93, -0.32), 0.034), "glow")      # ember cracks over the fist
        a.paint(limb((0.12 * s, -1.08, -0.26), (0.2 * s, -0.86, -0.22), 0.032, 0.016), "glow")
        c.sculpt(f"Arm{i}", "arm", a, 0.006, 2200)

    t = Sculpt(W)   # a thick bushy tail, a black tip and the line's flame
    t.add(limb((0, 0, -0.05), (0, -0.1, 0.45), 0.15, 0.24))
    t.add(blob((0, -0.08, 0.36), (0.26, 0.24, 0.24)), k=0.08)
    for j in range(4):
        for s in (1.0, -1.0):
            ang = 0.4 + 0.5 * j + 0.3 * _jit(j, 14 if s > 0 else 15)
            u = 0.2 + 0.14 * j
            r0 = 0.15 + 0.1 * u
            t.add(tip((0.6 * r0 * s * math.sin(ang), -0.1 * u + 0.6 * r0 * math.cos(ang), 0.45 * u),
                      (1.25 * r0 * s * math.sin(ang), -0.1 * u + 1.15 * r0 * math.cos(ang), 0.45 * u + 0.2), 0.07), k=0.05)
    for s in (1.0, -1.0):
        t.paint(fur(limb((0.22 * s, 0.0, 0.48), (0.24 * s, -0.04, 0.2), 0.07, 0.02), 0.06, 0.035, (0, 0, -1), 16), K)
    t.paint(fur(limb((0, 0.2, 0.48), (0, 0.2, 0.14), 0.075, 0.02), 0.06, 0.035, (0, 0, -1), 17), K)
    t.paint(fur(blob((0, -0.08, 0.58), (0.28, 0.28, 0.12)), 0.14, 0.045, (0, 0, -1), 18), K)
    c.sculpt("Tail0", "tail", t, 0.007, 1700)
    f = Sculpt("glow")
    f.add(tip((0, -0.06, 0.55), (0, 0.22, 1.08), 0.22))
    f.add(tip((0.06, -0.04, 0.58), (0.24, 0.3, 0.95), 0.12), k=0.06, sym=True)
    f.add(tip((0, 0.0, 0.58), (0, 0.45, 0.88), 0.1), k=0.06)
    c.sculpt("Tail0", "flame", f, 0.007, 900)
    fc = Sculpt("eye")
    fc.add(tip((0, -0.04, 0.6), (0, 0.12, 0.98), 0.11))
    c.sculpt("Tail0", "core", fc, 0.008, 220)


def _side(c, joint):
    return 1.0 if c.joint[joint]["xform"][0] >= 0 else -1.0


def _along(base, rot, length):
    """The point `length` along a joint's local +y after turning it by rot (degrees)."""
    d = _rot(rot) @ np.array([0.0, 1.0, 0.0])
    return tuple(np.array(base) + d * length)


def gristlehop(c: Creature):
    """Hopping skirmisher: huge hind legs, long kinked ears, buck teeth, bone spurs."""
    for i in range(2):   # hind legs: ground at y = -0.42
        g = Sculpt("main")
        g.add(blob((0, -0.06, 0.04), (0.15, 0.24, 0.26)))                          # haunch
        g.add(limb((0, -0.14, -0.0), (0, -0.33, -0.1), 0.075, 0.06), k=0.05)
        g.add(blob((0, -0.37, -0.14), (0.09, 0.05, 0.22)), k=0.04)                  # long hare foot
        g.paint(blob((0, -0.42, -0.14), (0.06, 0.03, 0.17)), "belly")
        for k in range(3):
            x = (k - 1) * 0.045
            g.add(tip((x, -0.385, -0.33), (x * 1.2, -0.4, -0.4), 0.022), "claw", k=0.006)
        g.carve(rbox((0, -0.52, 0), (0.3, 0.1, 0.5), 0.0), k=0.008)
        c.sculpt(f"Leg{i}", "leg", g, 0.006, 1100)

    b = Sculpt("main")   # body (hips at 0.6)
    b.add(blob((0, 0.18, 0), (0.31, 0.35, 0.31), (-15, 0, 0)))
    b.add(limb((0, 0.35, -0.05), (0, 0.5, -0.1), 0.15, 0.13), k=0.08)               # neck
    b.paint(blob((0, 0.12, -0.2), (0.21, 0.26, 0.15)), "belly")
    for i in range(3):   # bone spurs down the back
        at = (0, 0.46 - i * 0.15, 0.17 + i * 0.09)
        b.add(tip(at, (0, at[1] + 0.12, at[2] + 0.12 + i * 0.02), 0.045 - i * 0.006), "claw", k=0.012)
    b.carve(ball((0, 0.22, -0.335), 0.04), k=0.01, slot="dark")
    c.sculpt("Hips", "body", b, 0.007, 1500)
    c.balls("Hips", "core", [((0, 0.22, -0.32), (0.045, 0.045, 0.03), "glow")], segs=10)

    h = Sculpt("main")   # head
    h.add(blob((0, 0.04, -0.06), (0.25, 0.21, 0.24)))
    h.add(blob((0, -0.04, -0.25), (0.15, 0.1, 0.13)), k=0.06)                     # muzzle
    h.paint(blob((0, -0.05, -0.3), (0.13, 0.09, 0.1)), "belly")
    h.add(ball((0.16, -0.04, -0.2), 0.06), k=0.04, sym=True)                        # cheeks
    h.add(blob((0, 0.02, -0.375), (0.04, 0.026, 0.025)), "dark", k=0.01)           # nose
    h.carve(limb((0, -0.005, -0.38), (0, -0.065, -0.37), 0.008), k=0.005, slot="dark")
    h.carve(limb((0, -0.065, -0.37), (0.06, -0.06, -0.345), 0.008), k=0.005, slot="dark", sym=True)
    h.add(rbox((0.023, -0.105, -0.35), (0.021, 0.035, 0.01), 0.006), "claw", k=0.004, sym=True)   # buck teeth
    h.add(tip((0, 0.22, -0.18), (0, 0.36, -0.27), 0.04), "claw", k=0.012)          # horn nub
    for s in (1.0, -1.0):   # long ears, pale inside, kinked at the tip
        base = (0.12 * s, 0.2, 0.04)
        rot = (20, 0, -18 * s)
        h.add(blob(_along(base, rot, 0.22), (0.065, 0.24, 0.035), rot), k=0.04)
        h.paint(blob(_along((base[0], base[1], base[2] - 0.03), rot, 0.22), (0.035, 0.18, 0.02), rot), "belly")
        tip_rot = (-10, 0, -38 * s)
        h.add(blob(_along(_along(base, rot, 0.44), tip_rot, 0.07), (0.055, 0.1, 0.03), tip_rot), k=0.03)
    h.carve(ball((0.15, 0.11, -0.2), 0.072), k=0.015, sym=True)
    c.sculpt("Head", "head", h, 0.005, 3600)
    c.eyes("Head", 0.07, (0.15, 0.11, -0.2), (0.4, 0.05, -1.0), iris=0.72, segs=12)

    for i in range(2):   # little forepaws
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0, -0.25, -0.06), 0.05, 0.042))
        a.add(blob((0, -0.28, -0.08), (0.055, 0.04, 0.065)), k=0.03)
        for k in (-1, 1):
            a.add(tip((0.025 * k, -0.29, -0.13), (0.03 * k, -0.31, -0.17), 0.014), "claw", k=0.004)
        c.sculpt(f"Arm{i}", "arm", a, 0.005, 300)

    t = Sculpt("belly")   # pompom tail
    for cpos, r in (((0, 0, 0.06), 0.11), ((0.05, 0.05, 0.11), 0.08), ((-0.05, 0.04, 0.1), 0.075), ((0, -0.05, 0.12), 0.07)):
        t.add(ball(cpos, r), k=0.04)
    c.sculpt("Tail0", "tail", t, 0.007, 300)


def mirebulb(c: Creature):
    """Water bulb-plant caster: a ridged bulb on four root legs, round mouth, a glowing bud."""
    for i in range(4):   # root legs: ground at y = -0.32
        jn = f"Leg{i}"
        s = _side(c, jn)
        z = c.joint[jn]["xform"][2]
        g = Sculpt("dark")
        g.add(limb((0, 0.04, 0), (0.1 * s, -0.24, z * 0.45), 0.07, 0.05))
        g.add(tip((0.1 * s, -0.24, z * 0.45), (0.17 * s, -0.31, z * 0.7), 0.045), k=0.03)
        g.add(tip((0.08 * s, -0.26, z * 0.4), (0.06 * s, -0.31, z * 0.9), 0.03), k=0.02)
        g.carve(rbox((0, -0.42, 0), (0.4, 0.1, 0.4), 0.0), k=0.006)
        c.sculpt(jn, "root", g, 0.006, 350)

    b = Sculpt("main")   # the bulb (hips at 0.35)
    b.add(blob((0, 0.38, 0), (0.45, 0.42, 0.45)))
    for yaw in (60, 90, 120):   # squash ridges
        b.paint(rbox((0, 0.38, 0), (0.026, 0.5, 0.5), 0.0, (0, yaw, 0)), "dark")
    for v in ((0.6, 0.5, 0.5), (-0.7, 0.2, 0.4), (0.2, -0.1, 0.9), (-0.4, 0.7, 0.5), (0.5, 0.75, 0.3)):
        d = np.array(v) / np.linalg.norm(v)
        b.paint(ball(tuple(np.array((0, 0.38, 0)) + d * np.array((0.45, 0.42, 0.45))), 0.08), "belly")
    b.carve(ball((0, 0.3, -0.47), 0.13), k=0.02, slot="dark")                          # round mouth
    b.add(torus((0, 0.3, -0.42), 0.13, 0.03, (90, 0, 0)), "dark", k=0.02)            # lips
    b.carve(ball((0.18, 0.55, -0.33), 0.085), k=0.015, sym=True)
    b.add(cyl((0, 0.72, 0), (0, 1.1, 0), 0.065, 0.02), "dark", k=0.04)               # stem
    b.add(cyl((0, 0.76, 0), (0, 0.81, 0), 0.11, 0.02), "dark", k=0.02)               # collar
    c.sculpt("Hips", "body", b, 0.007, 2000)
    c.balls("Hips", "throat", [((0, 0.3, -0.38), (0.1, 0.1, 0.06), "glow")], segs=12)
    c.eyes("Hips", 0.08, (0.18, 0.55, -0.33), (0.45, 0.2, -1.0), iris=0.72, segs=12)

    hd = Sculpt("accent")   # petals around the bud
    for i in range(5):
        a = 2 * math.pi * i / 5
        hd.add(blob((math.sin(a) * 0.13, 0.17, math.cos(a) * 0.13), (0.1, 0.21, 0.028), (25, math.degrees(a), 0)), k=0.01)
    c.sculpt("Head", "petals", hd, 0.005, 1200, max_cell=0.011)
    bud = Sculpt("glow")
    bud.add(blob((0, 0.18, 0), (0.12, 0.15, 0.12)))
    bud.add(tip((0, 0.28, 0), (0, 0.38, 0), 0.05), k=0.04)
    c.sculpt("Head", "bud", bud, 0.007, 250)

    for i in range(2):   # leaf arms with a midrib, curling at the tip
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(blob((0.25 * s, 0, 0), (0.27, 0.025, 0.15), (0, 0, -20 * s)))
        a.add(blob((0.5 * s, 0.07, 0), (0.1, 0.022, 0.08), (0, 0, 25 * s)), k=0.04)
        a.add(limb((0.02 * s, 0.0, 0), (0.48 * s, 0.13, 0), 0.016, 0.008), "dark", k=0.01)
        a.add(limb((0, 0, 0), (0.06 * s, -0.01, 0), 0.04), "dark", k=0.02)
        c.sculpt(f"Arm{i}", "leaf", a, 0.005, 700, max_cell=0.01)


def rustcarapace(c: Creature):
    """Beetle-crab brute: rusted dome shell with glowing seams, a ramming horn, pincers."""
    for i in range(4):   # jointed legs: ground at y = -0.45
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("dark")
        g.add(limb((0, 0, 0), (0.24 * s, -0.12, 0), 0.085, 0.07))
        g.add(ball((0.24 * s, -0.13, 0), 0.08), "accent", k=0.02)                    # knee
        g.add(limb((0.24 * s, -0.14, 0), (0.21 * s, -0.4, 0), 0.068, 0.052), k=0.02)
        g.add(tip((0.21 * s, -0.4, 0), (0.205 * s, -0.47, 0), 0.05), "claw", k=0.008)
        c.sculpt(jn, "leg", g, 0.007, 500)

    b = Sculpt("main")   # body (hips at 0.55)
    b.add(blob((0, 0.1, 0), (0.5, 0.25, 0.6)), "dark")                              # underside
    b.add(blob((0, 0.45, 0.08), (0.7, 0.5, 0.8)), k=0.06)                           # shell
    b.add(blob((0, 0.2, 0.08), (0.72, 0.05, 0.82)), "accent", k=0.03)               # rim
    b.paint(rbox((0, 0.75, 0.08), (0.016, 0.32, 0.95), 0.004), "glow")   # centre split
    for s in (1.0, -1.0):
        b.paint(rbox((0.36 * s, 0.75, 0.08), (0.014, 0.3, 0.95), 0.004, (0, 0, 38 * s)), "glow")
    for v in ((0.5, 0.75, 0.3), (-0.55, 0.7, 0.25), (0.3, 0.8, -0.45), (-0.35, 0.85, -0.3), (0.6, 0.5, -0.1), (-0.2, 0.9, 0.5)):
        d = np.array(v) / np.linalg.norm(v)
        b.paint(blob(tuple(np.array((0, 0.45, 0.08)) + d * np.array((0.7, 0.5, 0.8))), (0.15, 0.12, 0.14)), "accent")
    b.carve(ball((0, 0.33, -0.7), 0.08), k=0.01, slot="dark")
    c.sculpt("Hips", "body", b, 0.01, 3600)
    c.balls("Hips", "core", [((0, 0.34, -0.68), (0.1, 0.09, 0.05), "glow")], segs=12)

    h = Sculpt("main")   # head
    h.add(blob((0, 0, -0.1), (0.3, 0.22, 0.22)))
    h.add(blob((0, 0.15, -0.1), (0.32, 0.07, 0.21)), "accent", k=0.02)             # head plate
    h.add(limb((0, 0.18, -0.14), (0, 0.44, -0.37), 0.11, 0.075), "accent", k=0.04)  # horn
    h.add(tip((0, 0.44, -0.37), (0, 0.66, -0.56), 0.075), "accent", k=0.02)
    h.paint(ball((0, 0.62, -0.53), 0.06), "glow")
    h.add(tip((0.13, -0.12, -0.24), (0.07, -0.17, -0.46), 0.045), "claw", k=0.01, sym=True)   # mandibles
    h.add(limb((0.1, 0.15, -0.16), (0.22, 0.38, -0.33), 0.016, 0.01), "dark", k=0.01, sym=True)  # feelers
    h.carve(ball((0.2, 0.07, -0.27), 0.062), k=0.012, sym=True)
    c.sculpt("Head", "head", h, 0.006, 1800)
    c.eyes("Head", 0.06, (0.2, 0.07, -0.27), (0.6, 0.1, -1.0), lid=0.3, lid_slot="accent", iris=0.7, segs=12)

    for i in range(2):   # pincers
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0, -0.12, -0.3), 0.1, 0.09))
        a.add(blob((0, -0.15, -0.4), (0.14, 0.12, 0.15)), "accent", k=0.04)
        a.add(tip((0.04 * s, -0.11, -0.48), (0.03 * s, -0.08, -0.73), 0.075), "accent", k=0.03)   # fixed jaw
        a.add(tip((-0.04 * s, -0.2, -0.48), (-0.02 * s, -0.23, -0.68), 0.05), "accent", k=0.03)  # moving jaw
        c.sculpt(f"Arm{i}", "pincer", a, 0.007, 700)


def stormwing(c: Creature, crest=True, edge=True):
    """Thunder flyer: hooked slate beak, fanned flight feathers with a glowing leading edge.
    `crest` / `edge` off: an evolved form (Sporewing) puts its own there."""
    b = Sculpt("main")   # body (hips at 0.75)
    b.add(blob((0, 0, 0), (0.25, 0.22, 0.4)))
    b.add(limb((0, 0.04, -0.25), (0, 0.11, -0.42), 0.15, 0.14), k=0.08)            # neck
    b.paint(blob((0, -0.1, -0.12), (0.18, 0.15, 0.25)), "belly")
    for s in (1.0, -1.0):   # tucked talons
        b.add(limb((0.1 * s, -0.16, 0.05), (0.1 * s, -0.3, 0.04), 0.032, 0.026), "accent", k=0.02)
        for k in range(3):
            x = 0.1 * s + (k - 1) * 0.03
            b.add(tip((0.1 * s, -0.3, 0.04), (x, -0.36, -0.01 - 0.02 * (1 - abs(k - 1))), 0.016), "claw", k=0.004)
    b.carve(ball((0, -0.02, -0.39), 0.04), k=0.01, slot="dark")
    c.sculpt("Hips", "body", b, 0.006, 1800)
    c.balls("Hips", "core", [((0, -0.02, -0.375), (0.045, 0.045, 0.03), "glow")], segs=10)

    h = Sculpt("main")   # head
    h.add(blob((0, 0, -0.04), (0.17, 0.15, 0.18)))
    h.add(limb((0, 0.01, -0.17), (0, -0.005, -0.35), 0.06, 0.03), "accent", k=0.02)   # upper bill
    h.add(tip((0, -0.005, -0.35), (0, -0.075, -0.39), 0.03), "accent", k=0.015)       # hook
    h.add(limb((0, -0.05, -0.17), (0, -0.06, -0.29), 0.035, 0.014), "dark", k=0.012)  # lower bill
    h.carve(ball((0.115, 0.04, -0.15), 0.045), k=0.01, sym=True)
    c.sculpt("Head", "head", h, 0.005, 1300)
    c.eyes("Head", 0.042, (0.115, 0.04, -0.15), (0.7, 0.05, -0.7), lid=0.35, lid_slot="main", iris=0.72, segs=10)
    if crest:
        cr = Sculpt("glow")   # crest
        for i in range(3):
            x = -0.07 + 0.07 * i
            cr.add(tip((x, 0.11, 0.0), (x * 1.6, 0.3 - abs(i - 1) * 0.05, 0.2), 0.035), k=0.02)
        c.sculpt("Head", "crest", cr, 0.006, 300)

    for i in range(2):   # wings
        s = _side(c, f"Wing{i}")
        w = Sculpt("main")
        w.add(blob((0.24 * s, 0, 0.02), (0.26, 0.035, 0.21)))
        for k in range(5):
            yaw = (78.0 - 14.0 * k) * s
            d = np.array((math.sin(math.radians(yaw)), 0.0, math.cos(math.radians(yaw))))
            ln = 0.46 - abs(k - 1.0) * 0.04
            at = np.array((0.38 * s, -0.004 * k, 0.02 * k)) + d * ln * 0.45
            w.add(blob(tuple(at), (0.055, ln / 2, 0.014), (90, yaw, 0)), "accent" if k % 2 == 0 else "main", k=0.012)
        c.sculpt(f"Wing{i}", "wing", w, 0.004, 1600, max_cell=0.007)
        if edge:
            e = Sculpt("glow")   # lightning leading edge
            e.add(limb((0.02 * s, 0.03, -0.15), (0.48 * s, 0.03, -0.12), 0.022, 0.012))
            c.sculpt(f"Wing{i}", "edge", e, 0.005, 200)

    t = Sculpt("accent")   # tail streamers
    t.add(blob((0.07, 0, 0.24), (0.035, 0.25, 0.013), (90, 10, 0)), sym=True)
    t.add(limb((0, 0.0, -0.02), (0, 0.0, 0.08), 0.05), "main", k=0.03)
    c.sculpt("Tail0", "tail", t, 0.004, 600, max_cell=0.007)
    g = Sculpt("glow")
    g.add(limb((0, 0.02, 0.0), (0, 0.02, 0.5), 0.015))
    g.add(tip((0, 0.02, 0.48), (0, 0.02, 0.62), 0.045), k=0.02)
    c.sculpt("Tail0", "streak", g, 0.005, 200)


def sporewing(c: Creature):
    """Evolved Stormwing (step 125): the same body, beak, wings and tail, gone fungal. Puffball
    spore sacs swell along its back (the bombs it sows), a mushroom cap with gills replaces the
    lightning crest, and frilled gill edges replace the glowing leading edge."""
    stormwing(c, crest=False, edge=False)
    sc = Sculpt("accent")   # spore sacs: a cluster of puffballs over the back, glowing pores
    for (x, y, z, r) in ((0.0, 0.2, 0.02, 0.11), (0.1, 0.17, 0.14, 0.085), (-0.1, 0.17, 0.14, 0.085),
                         (0.0, 0.16, 0.24, 0.07), (0.07, 0.2, -0.1, 0.06), (-0.07, 0.2, -0.1, 0.06)):
        sc.add(ball((x, y, z), r), k=0.03)
        sc.paint(ball((x, y + r * 0.85, z), r * 0.35), "glow")
    sc.add(blob((0, 0.1, 0.06), (0.18, 0.06, 0.26)), "main", k=0.05)          # where they grow out
    c.sculpt("Hips", "sacs", sc, 0.006, 1500)

    cap = Sculpt("accent")   # the cap: a domed mushroom over the skull, gills under its rim
    cap.add(blob((0, 0.13, 0.02), (0.22, 0.09, 0.22)))
    cap.carve(blob((0, 0.06, 0.02), (0.2, 0.05, 0.2)), k=0.02, slot="dark")    # the gill hollow
    for k in range(10):   # gills: thin slabs fanning under the rim
        a = math.radians(k * 36)
        cap.paint(rbox((0.13 * math.sin(a), 0.07, 0.02 + 0.13 * math.cos(a)), (0.012, 0.03, 0.08), 0.0, (0, k * 36, 0)), "belly")
    for (x, z) in ((0.08, -0.06), (-0.1, 0.02), (0.02, 0.12), (0.12, 0.1), (-0.06, -0.1)):   # spots
        cap.paint(ball((x, 0.21, z), 0.035), "glow")
    c.sculpt("Head", "cap", cap, 0.005, 1100)

    for i in range(2):   # gill frills along each wing's front: a wavy sheet
        s = _side(c, f"Wing{i}")
        f = Sculpt("belly")
        for k in range(6):
            x = (0.04 + 0.08 * k) * s
            f.add(blob((x, 0.02, -0.15 + 0.005 * k), (0.045, 0.012, 0.035 + 0.01 * (k % 2)), (0, 0, 15 * (1 if k % 2 else -1))), k=0.02)
        c.sculpt(f"Wing{i}", "frill", f, 0.004, 500, max_cell=0.007)


def voltoad(c: Creature):
    """Evolved Gloomtoad (step 222, R3-07): the same squat body, gone electric. A capacitor drum on the
    back with a glowing charge, two electrode spikes on the skull, aether-blue warts in place of toxin."""
    gloomtoad(c)
    cap = Sculpt("dark")   # capacitor drum on the back (hips at 0.62), a glowing charge on top
    cap.add(limb((0, 0.45, 0.1), (0, 0.78, 0.1), 0.14, 0.14), k=0.03)
    cap.add(ball((0, 0.84, 0.1), 0.1), "glow", k=0.03)
    for k in range(3):
        cap.paint(rbox((0, 0.5 + 0.1 * k, 0.1), (0.3, 0.02, 0.3), 0.0), "accent")           # banding
    c.sculpt("Hips", "capacitor", cap, 0.007, 900)
    e = Sculpt("accent")   # electrode spikes on the skull
    e.add(tip((0.18, 0.2, -0.05), (0.2, 0.55, -0.1), 0.035), k=0.01, sym=True)
    e.paint(ball((0.2, 0.55, -0.1), 0.04), "glow", sym=True)
    c.sculpt("Head", "electrodes", e, 0.005, 500)


def patient_nine(c: Creature):
    """Patient Nine (step 246, R3-15): the Crucible's first mini-boss, a Gristlehop grown long in a tank. The
    same hopper with a feed tube plugged into its back (a glowing socket), splice seams across the flank,
    steel graft clamps round both haunches and a cable bundle trailing from the tube."""
    gristlehop(c)
    t = Sculpt("dark")   # feed tube into the back (hips at 0.6), arching up over it, a glowing socket
    t.add(limb((0, 0.36, 0.2), (0, 0.78, 0.36), 0.1, 0.085), k=0.02)
    t.add(limb((0, 0.78, 0.36), (0, 0.9, 0.1), 0.085, 0.075), k=0.02)
    t.add(cyl((0, 0.3, 0.16), (0, 0.42, 0.24), 0.17, 0.02), "accent", k=0.01)
    t.add(ball((0, 0.9, 0.08), 0.1), "glow", k=0.02)
    for i in range(3):   # splice seams across the belly and flank
        y = 0.05 + i * 0.13
        t.add(rbox((0, y, -0.24 + i * 0.03), (0.33, 0.022, 0.04), 0.008), "glow", k=0.006)
    for s in (1.0, -1.0):   # cables trailing from the tube down the back
        t.add(limb((0.06 * s, 0.7, 0.36), (0.26 * s, 0.3, 0.38), 0.035, 0.03), "accent", k=0.01)
    c.sculpt("Hips", "grafts", t, 0.006, 1800)
    hp = Sculpt("accent")   # a steel cranial plate with a glowing port between the ears
    hp.add(rbox((0, 0.2, -0.04), (0.17, 0.05, 0.15), 0.03, (-12, 0, 0)), k=0.02)
    hp.add(ball((0, 0.26, -0.06), 0.06), "glow", k=0.01)
    c.sculpt("Head", "plate", hp, 0.005, 900)
    for i in range(2):   # steel graft clamps on the haunches
        g = Sculpt("accent")
        g.add(cyl((0, -0.05, 0.04), (0, 0.08, 0.04), 0.2, 0.025))
        g.add(ball((0.2 if _side(c, f"Leg{i}") > 0 else -0.2, 0.02, 0.04), 0.045), "glow", k=0.01)
        c.sculpt(f"Leg{i}", "clamp", g, 0.005, 600)


def splicerling(c: Creature):
    """Evolved Leechling (step 222, R3-07): the same leech-slug with a braided cable coil along its back
    and a glowing splice where it was joined."""
    leechling(c)
    k = Sculpt("accent")
    k.add(limb((0, 0.1, 0.14), (0, 0.13, -0.12), 0.035, 0.035), k=0.015)
    k.paint(ball((0, 0.15, -0.1), 0.04), "glow")
    c.sculpt("Hips", "coil", k, 0.004, 500)


def cablestalker(c: Creature):
    """Evolved Rootstalker (step 222, R3-07): the same hunched frame in braided steel cable instead of
    roots, a socket plate with a glowing plug on the chest, cable ends sparking off its back."""
    rootstalker(c)
    p = Sculpt("dark")   # socket plate (hips at 0.66)
    p.add(rbox((0, 0.3, -0.33), (0.13, 0.1, 0.03), 0.01), k=0.01)
    p.add(ball((0, 0.3, -0.37), 0.045), "glow", k=0.01)
    c.sculpt("Hips", "socket", p, 0.005, 500)
    t = Sculpt("main")   # cable ends
    for i in range(3):
        x = (i - 1) * 0.18
        t.add(limb((x, 0.6, 0.3), (x * 1.3, 0.92, 0.5), 0.03, 0.02), k=0.015)
        t.paint(ball((x * 1.3, 0.93, 0.5), 0.035), "glow")
    c.sculpt("Hips", "cables", t, 0.005, 600)


def hexlantern(c: Creature):
    """Dark support spirit: a hooded lantern with a violet flame, bell sleeves, glowing eyes."""
    r = Sculpt("main")   # robe tapering to a point (hips at 0.8)
    r.add(tip((0, -0.2, 0), (0, -0.82, 0), 0.34))
    r.carve(rbox((0, 0.3, 0), (0.6, 0.5, 0.6), 0.0), k=0.02)                         # open top
    c.sculpt("Hips", "robe", r, 0.007, 900)
    cage = Sculpt("accent")
    for y in (-0.22, 0.3):
        cage.add(cyl((0, y - 0.04, 0), (0, y + 0.04, 0), 0.27, 0.02))
        cage.add(torus((0, y + (0.04 if y > 0 else -0.04), 0), 0.28, 0.018), "metal", k=0.01)
    for i in range(4):
        a = 2 * math.pi * i / 4 + math.pi / 4
        cage.add(cyl((math.sin(a) * 0.21, -0.2, math.cos(a) * 0.21), (math.sin(a) * 0.21, 0.28, math.cos(a) * 0.21), 0.022, 0.008), "metal", k=0.01)
    c.sculpt("Hips", "cage", cage, 0.006, 1500)
    f = Sculpt("glow")
    f.add(blob((0, 0.0, 0), (0.15, 0.2, 0.15)))
    f.add(tip((0, 0.08, 0), (0, 0.26, 0.02), 0.1), k=0.05)
    f.add(ball((0, -0.82, 0), 0.06))
    c.sculpt("Hips", "flame", f, 0.007, 500)
    hf = Sculpt("eye")
    hf.add(blob((0, -0.02, 0), (0.08, 0.12, 0.08)))
    c.sculpt("Hips", "heart", hf, 0.008, 150)

    h = Sculpt("main")   # hood
    h.add(limb((0, 0.04, 0.02), (0, 0.5, 0.08), 0.37, 0.1))
    h.add(limb((0, 0.5, 0.08), (0, 0.66, 0.3), 0.12, 0.05), k=0.06)                # floppy tip
    h.carve(rbox((0, -0.5, 0), (0.6, 0.5, 0.6), 0.0), k=0.02)                        # open below
    h.carve(blob((0, 0.17, -0.32), (0.22, 0.17, 0.2)), k=0.04, slot="accent")       # the face's shadow
    h.add(torus((0, 0.03, 0.02), 0.36, 0.035), "dark", k=0.02)                       # hem
    c.sculpt("Head", "hood", h, 0.007, 1400)
    e = Sculpt("eye")
    e.add(blob((0.09, 0.19, -0.2), (0.05, 0.03, 0.02)), sym=True)
    c.sculpt("Head", "eyes", e, 0.004, 200)
    c.balls("Head", "glints", [((0.075, 0.2, -0.22), (0.014,) * 3, "glint"), ((-0.105, 0.2, -0.22), (0.014,) * 3, "glint"),
                               ((0, 0.69, 0.33), (0.045,) * 3, "glow")], segs=10)

    for i in range(2):   # bell sleeves
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0.05 * s, -0.26, 0), 0.065, 0.075))
        a.add(limb((0.05 * s, -0.24, 0), (0.09 * s, -0.4, 0), 0.075, 0.12), k=0.03)
        a.carve(ball((0.1 * s, -0.45, 0), 0.095), k=0.02, slot="dark")
        c.sculpt(f"Arm{i}", "sleeve", a, 0.005, 600)
        c.balls(f"Arm{i}", "hand", [((0.1 * s, -0.44, 0), (0.055,) * 3, "glow")], segs=10)


def warden(c: Creature):
    """Step 67: the commander's Warden - a gilded floating guardian: a tapering robe, a gold
    breastplate and pauldrons, a faceless mask (one slit of light) under a halo, a round tower
    shield on its right arm (it holds the commander's ward)."""
    r = Sculpt("main")   # robe (hips at 0.85)
    r.add(tip((0, -0.14, 0), (0, -0.84, 0), 0.31))
    r.add(blob((0, 0.17, 0), (0.2, 0.27, 0.16)), k=0.05)
    c.sculpt("Hips", "robe", r, 0.007, 1300)
    a = Sculpt("accent")
    a.add(blob((0, 0.2, -0.03), (0.23, 0.25, 0.17)))                                   # breastplate
    a.add(blob((0.31, 0.42, 0.0), (0.15, 0.09, 0.15)), k=0.03, sym=True)               # pauldrons
    a.add(torus((0, -0.12, 0), 0.24, 0.032), "dark", k=0.02)                           # belt
    a.add(tip((0, -0.14, -0.2), (0, -0.55, -0.22), 0.07), k=0.02)                      # tabard
    c.sculpt("Hips", "plate", a, 0.007, 1500)
    g = Sculpt("glow")
    g.add(rbox((0, 0.22, -0.2), (0.025, 0.15, 0.012), 0.008))                          # the seam
    g.add(rbox((0, 0.22, -0.2), (0.1, 0.022, 0.012), 0.008))
    c.sculpt("Hips", "seam", g, 0.005, 300)
    h = Sculpt("main")   # the mask
    h.add(blob((0, 0.14, 0), (0.15, 0.18, 0.15)))
    h.add(tip((0, 0.3, 0.0), (0, 0.52, 0.02), 0.05), "metal", k=0.02)                  # crest
    c.sculpt("Head", "mask", h, 0.006, 1100)
    e = Sculpt("eye")
    e.add(rbox((0, 0.17, -0.145), (0.1, 0.014, 0.02), 0.006))
    c.sculpt("Head", "slit", e, 0.004, 160)
    ha = Sculpt("glow")
    ha.add(torus((0, 0.42, 0.0), 0.3, 0.017))                                          # halo
    c.sculpt("Head", "halo", ha, 0.005, 600)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        m = Sculpt("main")
        m.add(limb((0, 0, 0), (0.02 * s, -0.3, 0), 0.07, 0.065))
        m.add(ball((0.04 * s, -0.4, -0.02), 0.07), "accent", k=0.02)
        if s > 0:   # the tower shield, face forward
            m.add(cyl((0.1, -0.3, -0.19), (0.1, -0.3, -0.25), 0.31, 0.01), "accent", k=0.01)
            m.add(torus((0.1, -0.3, -0.22), 0.31, 0.024, (90, 0, 0)), "metal", k=0.01)
            m.add(blob((0.1, -0.3, -0.27), (0.1, 0.1, 0.045)), "glow", k=0.01)
        c.sculpt(f"Arm{i}", "arm", m, 0.005, 900 if s > 0 else 500)


def mender(c: Creature):
    """Step 67: the commander's Mender - a leaf-green floating healer: a layered petal robe, a
    broad three-leaf hood over a pale face, a glowing heart-orb on its chest and a sprig staff
    topped with a living light."""
    r = Sculpt("main")   # robe (hips at 0.8)
    r.add(tip((0, -0.12, 0), (0, -0.8, 0), 0.3))
    r.add(blob((0, 0.16, 0), (0.17, 0.25, 0.14)), k=0.05)
    c.sculpt("Hips", "robe", r, 0.007, 1200)
    a = Sculpt("main")
    for i in range(5):   # the petal skirt
        t = 2 * math.pi * i / 5.0
        a.add(tip((math.sin(t) * 0.17, -0.3, math.cos(t) * 0.17), (math.sin(t) * 0.46, -0.8, math.cos(t) * 0.46), 0.075), k=0.015)
    a.add(torus((0, -0.12, 0), 0.22, 0.03), "dark", k=0.02)
    for k, (x, y, z) in enumerate([(0.5, 0.3, 0.1), (-0.45, 0.5, -0.2), (0.1, 0.7, 0.5)]):   # drifting leaves
        a.add(blob((x, y, z), (0.07, 0.015, 0.045), (0, 40 * k, 20)), k=0.005)
    c.sculpt("Hips", "petals", a, 0.006, 1500)
    g = Sculpt("glow")
    g.add(ball((0, 0.17, -0.15), 0.085))                                              # heart-orb
    c.sculpt("Hips", "heart", g, 0.006, 350)
    hf = Sculpt("eye")
    hf.add(ball((0, 0.17, -0.2), 0.04))
    c.sculpt("Hips", "heartcore", hf, 0.005, 120)
    h = Sculpt("belly")   # the pale face
    h.add(blob((0, 0.12, 0), (0.14, 0.16, 0.14)))
    c.sculpt("Head", "face", h, 0.006, 800)
    hd = Sculpt("main")   # a three-leaf hood
    for k in (-1, 0, 1):
        hd.add(tip((k * 0.04, 0.2, 0.06), (k * 0.22, 0.52, 0.17), 0.12), k=0.03)
    hd.add(blob((0, 0.2, 0.08), (0.17, 0.06, 0.15)), k=0.03)
    c.sculpt("Head", "hood", hd, 0.006, 1100)
    e = Sculpt("eye")
    e.add(blob((0.07, 0.14, -0.135), (0.035, 0.022, 0.012)), sym=True)
    c.sculpt("Head", "eyes", e, 0.004, 200)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        m = Sculpt("main")
        m.add(limb((0, 0, 0), (0.02 * s, -0.28, 0), 0.062, 0.058))
        m.add(ball((0.04 * s, -0.38, -0.04), 0.062), "belly", k=0.02)
        if s > 0:   # the sprig staff
            m.add(cyl((0.12, -0.7, -0.12), (0.12, 0.7, -0.12), 0.022, 0.006), "dark", k=0.01)
            m.add(ball((0.12, 0.56, -0.12), 0.1), "glow", k=0.01)
            m.add(tip((0.12, 0.62, -0.12), (0.12, 0.85, -0.12), 0.05), "main", k=0.02)
        c.sculpt(f"Arm{i}", "arm", m, 0.005, 800 if s > 0 else 450)


def sluiceguard(c: Creature):
    """Water mini-boss: an armoured gate-keeper with a sluice-gate shield and an anchor mace."""
    for i in range(2):   # legs: ground at y = -0.78
        g = Sculpt("main")
        g.add(limb((0, 0, 0), (0, -0.5, 0), 0.18, 0.16))
        g.add(blob((0, -0.36, -0.14), (0.15, 0.11, 0.12)), "accent", k=0.02)        # knee plate
        g.add(rbox((0, -0.7, -0.08), (0.21, 0.08, 0.28), 0.04), "dark", k=0.03)     # sabaton
        g.add(blob((0, -0.68, -0.3), (0.2, 0.08, 0.12)), "dark", k=0.03)
        g.carve(rbox((0, -0.88, 0), (0.4, 0.1, 0.5), 0.0), k=0.008)
        c.sculpt(f"Leg{i}", "leg", g, 0.009, 900)

    b = Sculpt("main")   # body (hips at 0.85)
    b.add(rbox((0, 0.05, 0), (0.35, 0.15, 0.25), 0.06), "dark")
    b.add(rbox((0, 0.5, 0), (0.55, 0.4, 0.35), 0.1), k=0.05)
    b.add(rbox((0.2, -0.06, -0.26), (0.12, 0.15, 0.03), 0.02, (-10, 0, 0)), "accent", k=0.01, sym=True)   # tassets
    b.add(rbox((0, 0.88, 0), (0.57, 0.04, 0.37), 0.03), "accent", k=0.01)          # collar trim
    b.add(rbox((0, 0.55, -0.34), (0.4, 0.25, 0.06), 0.04), "accent", k=0.015)     # chest plate
    b.add(cyl((0, 0.55, -0.38), (0, 0.55, -0.44), 0.15, 0.015), "metal", k=0.008)  # core housing
    b.carve(ball((0, 0.55, -0.47), 0.1), k=0.01, slot="dark")
    for x in (-0.32, 0.32):
        for y in (0.38, 0.72):
            b.add(ball((x, y, -0.405), 0.026), "metal", k=0.004)                     # rivets
    for s in (1.0, -1.0):
        b.add(blob((0.62 * s, 0.86, 0), (0.26, 0.19, 0.26)), "accent", k=0.03)     # pauldrons
        b.add(torus((0.62 * s, 0.74, 0), 0.24, 0.025), "metal", k=0.01)
        b.add(cyl((0.25 * s, 0.4, 0.38), (0.25 * s, 1.1, 0.38), 0.075, 0.015), "dark", k=0.02)   # sluice pipes
        b.add(cyl((0.25 * s, 1.05, 0.38), (0.25 * s, 1.11, 0.38), 0.095, 0.01), "metal", k=0.006)
    c.sculpt("Hips", "body", b, 0.012, 6600)
    gl = Sculpt("glow")
    gl.add(blob((0, 0.55, -0.44), (0.1, 0.1, 0.04)))
    for s in (1.0, -1.0):
        gl.add(cyl((0.25 * s, 1.1, 0.38), (0.25 * s, 1.36, 0.38), 0.05, 0.02))
    c.sculpt("Hips", "glow", gl, 0.008, 500)

    h = Sculpt("main")   # helm
    h.add(rbox((0, 0.18, 0), (0.21, 0.21, 0.22), 0.06))
    h.add(rbox((0, 0.36, 0), (0.23, 0.06, 0.24), 0.03), "accent", k=0.01)          # brim
    h.add(blob((0, 0.5, 0.0), (0.04, 0.13, 0.23)), "accent", k=0.03)               # crest
    h.add(rbox((0.22, 0.12, -0.04), (0.02, 0.12, 0.15), 0.015), "metal", k=0.008, sym=True)   # cheek guards
    h.carve(rbox((0, 0.2, -0.23), (0.17, 0.045, 0.06), 0.015), k=0.008, slot="dark")   # visor slit
    c.sculpt("Head", "helm", h, 0.007, 1500)
    v = Sculpt("eye")
    v.add(rbox((0, 0.2, -0.2), (0.14, 0.016, 0.02), 0.008))
    c.sculpt("Head", "visor", v, 0.004, 150)

    for i in range(2):
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0, -0.45, 0), 0.15, 0.14))
        a.add(rbox((0, -0.6, -0.02), (0.18, 0.18, 0.18), 0.05), "accent", k=0.02)   # gauntlet
        a.add(rbox((0, -0.45, -0.02), (0.19, 0.025, 0.19), 0.01), "metal", k=0.006)
        if s > 0:   # the anchor mace
            a.add(cyl((0, -0.475, -0.74), (0, -0.925, 0.04), 0.04, 0.01), "dark", k=0.01)
            a.add(rbox((0, -0.48, -0.74), (0.2, 0.15, 0.15), 0.04, (-60, 0, 0)), "metal", k=0.01)
            a.add(tip((0.15, -0.45, -0.78), (0.33, -0.28, -0.84), 0.06), "metal", k=0.02, sym=True)   # flukes
            a.paint(rbox((0, -0.4, -0.78), (0.22, 0.022, 0.17), 0.005, (-60, 0, 0)), "glow")
        else:       # the sluice-gate shield
            a.add(rbox((0.1, -0.55, -0.42), (0.45, 0.55, 0.06), 0.025), k=0.01)
            for k in range(3):
                a.paint(rbox((-0.2 + 0.3 * k, -0.55, -0.48), (0.009, 0.53, 0.03), 0.003), "dark")
            for y in (-0.2, -0.9):
                a.add(rbox((0.1, y, -0.42), (0.47, 0.05, 0.075), 0.015), "metal", k=0.006)
            a.paint(rbox((0.1, -0.55, -0.49), (0.03, 0.27, 0.03), 0.008), "glow")
        c.sculpt(f"Arm{i}", "arm", a, 0.008, 1800)


def spire_leviathan(c: Creature):
    """Water/Thunder boss, head only (GDD 18; the body is the game's SerpentBody tube): a long,
    flat eel-dragon skull with an underbite of needle fangs, deep-set scowling eyes, swept cheek
    spines, membraned gill fans, chin barbels, aether photophores along the jaw and a crown of
    faceted aether crystals (Hips__crown, hidden in game when it breaks)."""
    h = Sculpt("main")   # skull (hips at 1.4)
    h.add(blob((0, 0.13, 0.25), (0.6, 0.42, 0.75)))                                    # cranium
    h.add(blob((0, 0.02, -0.95), (0.47, 0.25, 0.95)), k=0.3)                           # long flat snout
    h.add(blob((0, 0.0, -1.78), (0.27, 0.17, 0.22)), k=0.12)                           # snout tip
    h.add(limb((0, 0.05, 0.5), (0, 0.0, 1.1), 0.55, 0.72), k=0.25)                     # neck root
    h.add(blob((0, 0.33, -0.15), (0.16, 0.16, 0.95)), k=0.2)                           # sagittal ridge
    h.add(blob((0, 0.2, -1.1), (0.12, 0.1, 0.7)), k=0.15)                              # snout ridge
    h.paint(blob((0, 0.55, 0.35), (0.22, 0.12, 1.0)), "dark")                          # dorsal stripe
    h.paint(blob((0, -0.34, 0.25), (0.62, 0.2, 0.95)), "belly")                        # pale throat
    h.paint(blob((0, -0.2, -1.0), (0.46, 0.06, 0.92)), "dark")                         # lip line
    for s in (1.0, -1.0):
        h.add(blob((0.38 * s, 0.44, -0.42), (0.28, 0.08, 0.4), (8, -15 * s, -28 * s)), k=0.15)   # heavy brows
        h.add(blob((0.5 * s, -0.05, 0.1), (0.2, 0.3, 0.45)), k=0.15)                    # cheeks
        h.add(tip((0.5 * s, 0.05, 0.3), (1.35 * s, 0.35, 1.5), 0.13), "accent", k=0.06)    # cheek spines
        h.add(tip((0.5 * s, -0.15, 0.5), (1.02 * s, -0.22, 1.3), 0.09), "accent", k=0.05)
        h.add(tip((0.3 * s, 0.4, 0.75), (0.55 * s, 0.7, 1.45), 0.08), "accent", k=0.05)
        h.carve(ball((0.13 * s, 0.13, -1.82), 0.045), k=0.02, slot="dark")             # nostrils
        h.carve(ball((0.45 * s, 0.31, -0.42), 0.145), k=0.03)                           # eye sockets
        for i in range(6):   # upper fangs: long needles, longest at the front
            x = (0.2 + 0.05 * i) * s
            z = -1.68 + 0.22 * i
            h.add(tip((x, -0.18, z), (x * 1.05, -0.55 + 0.045 * i, z + 0.04), 0.05), "claw", k=0.006)
    c.sculpt("Hips", "skull", h, 0.016, 6500)
    c.eyes("Hips", 0.12, (0.45, 0.3, -0.42), (0.85, 0.0, -0.55), lid=0.45, lid_slot="main", iris=0.7, segs=12)
    # Photophores along the jaw line and over the eyes.
    lights = []
    for s in (1.0, -1.0):
        for i in range(5):
            lights.append(((0.43 * s - 0.04 * i * s, -0.1, -0.05 - 0.3 * i), (0.04, 0.04, 0.04), "glow"))
        lights.append(((0.3 * s, 0.5, -0.15), (0.035, 0.035, 0.035), "glow"))
    c.balls("Hips", "photophores", lights, segs=6)

    fins = Sculpt("main")   # gill fans: a frill over pale ribs, scalloped between them, swept back
    for s in (1.0, -1.0):
        for k, (y, sz) in enumerate(((0.1, 1.0), (-0.28, 0.75))):
            base = np.array((0.62 * s, y, 0.55 + 0.1 * k))
            fins.add(blob(tuple(base + (0.3 * s, 0.0, 0.42)), (0.03, 0.46 * sz, 0.55 * sz), (0, 32 * s, -12 * s)))
            for r in range(5):
                a = math.radians(-60 + 30 * r)
                end = base + (0.55 * s * sz, math.sin(a) * 0.55 * sz, 0.4 + math.cos(a) * 0.62 * sz)
                fins.add(limb(tuple(base), tuple(end), 0.03, 0.01), "accent", k=0.02)
                if r < 4:   # a scallop between this rib and the next
                    a2 = math.radians(-45 + 30 * r)
                    nick = base + (0.6 * s * sz, math.sin(a2) * 0.62 * sz, 0.4 + math.cos(a2) * 0.7 * sz)
                    fins.carve(ball(tuple(nick), 0.11 * sz), k=0.02)
    c.sculpt("Hips", "fins", fins, 0.008, 2000, max_cell=0.016)
    barb = Sculpt("dark")   # chin barbels, hanging and curling back
    for s in (1.0, -1.0):
        barb.add(limb((0.26 * s, -0.22, -1.55), (0.4 * s, -0.55, -1.5), 0.03, 0.022))
        barb.add(limb((0.4 * s, -0.55, -1.5), (0.52 * s, -0.8, -1.2), 0.022, 0.014), k=0.015)
        barb.add(limb((0.52 * s, -0.8, -1.2), (0.55 * s, -0.78, -0.85), 0.014, 0.006), k=0.01)
    c.sculpt("Hips", "barbels", barb, 0.01, 700)
    # The crown: faceted aether crystals (six-sided cones), tallest in the middle, raked back.
    ops = [("add", tip((0, 0.45, 0.1), (0, 1.55, 0.6), 0.16), "glow", 0)]
    for s in (1.0, -1.0):
        ops.append(("add", tip((0.22 * s, 0.42, 0.22), (0.5 * s, 1.3, 0.75), 0.12), "glow", 0))
        ops.append(("add", tip((0.36 * s, 0.35, 0.42), (0.8 * s, 1.0, 1.0), 0.1), "glow", 0))
        ops.append(("add", tip((0.12 * s, 0.48, -0.1), (0.2 * s, 0.95, -0.05), 0.07), "glow", 0))
    c.objects.append(c._cones("Hips", "crown", ops, segs=6))

    j = Sculpt("belly")   # the jaw, hinged at the back (Head at (0, -0.22, 0.3))
    j.add(blob((0, -0.12, -0.95), (0.44, 0.2, 0.95)))
    j.add(blob((0, -0.12, -0.1), (0.5, 0.2, 0.35)), k=0.2)
    j.add(blob((0, -0.12, -1.75), (0.24, 0.14, 0.2)), k=0.1)                     # the underbite
    j.paint(blob((0, -0.26, -0.9), (0.45, 0.07, 1.0)), "main")
    j.carve(blob((0, 0.08, -0.95), (0.34, 0.08, 0.8)), k=0.04, slot="dark")       # the mouth
    for s in (1.0, -1.0):
        for i in range(5):
            x = (0.18 + 0.05 * i) * s
            z = -1.72 + 0.22 * i
            j.add(tip((x, -0.02, z), (x, 0.32 - 0.03 * i, z), 0.042), "claw", k=0.008)
    c.sculpt("Head", "jaw", j, 0.012, 2400)


def leviathan_coil(c: Creature):
    """A dorsal sail fin at unit size (the game scales and places it along the SerpentBody):
    a membrane raked back over five ribbed spines with aether tips."""
    s = Sculpt("accent")
    for r in range(5):
        z0 = -0.35 + 0.18 * r
        top = (0, 0.95 - 0.12 * r, z0 + 0.45)
        s.add(limb((0, 0.0, z0), top, 0.05, 0.018), "dark", k=0.03)
    s.add(blob((0, 0.42, 0.12), (0.03, 0.42, 0.42), (-32, 0, 0)), k=0.04)
    s.carve(blob((0, 0.95, 0.75), (0.2, 0.35, 0.3)), k=0.06)
    s.add(blob((0, 0.0, 0.05), (0.12, 0.1, 0.5)), "main", k=0.05)                 # the root
    c.sculpt("", "fin", s, 0.012, 1200, max_cell=0.02)
    sp = Sculpt("glow")
    for r in range(5):
        z0 = -0.35 + 0.18 * r
        sp.add(ball((0, 0.95 - 0.12 * r, z0 + 0.45), 0.035))
    c.sculpt("", "spine", sp, 0.01, 250)
    for ob in c.objects:   # name them for the game: Segment__body, Spine__crystal
        ob.name = "Spine__crystal" if ob.name.endswith("spine") else "Segment__body"


def warcaller(c: Creature, horns=True, pennant=True):
    """Ground commander: a tall, horned biped in a hide tabard, a banner-staff in its right hand
    and a drum-gourd slung on its left hip (GDD 17 C).
    `horns` / `pennant` off: an evolved form (Bogmarshal) puts its own cap and spore pods there."""
    for i in range(2):   # legs: joint at the hip, ground at y = -1.02
        g = Sculpt("main")
        g.add(limb((0, 0.02, 0.0), (0, -0.48, -0.04), 0.125, 0.09))               # thigh
        g.add(limb((0, -0.48, -0.04), (0, -0.9, 0.05), 0.085, 0.06), k=0.04)      # shin
        g.add(blob((0, -0.46, -0.1), (0.1, 0.09, 0.07)), "accent", k=0.015)        # knee wrap
        for y in (-0.62, -0.72, -0.82):
            g.paint(rbox((0, y, 0.0), (0.2, 0.018, 0.2), 0.004, (12, 0, 0)), "dark")   # shin wraps
        g.add(blob((0, -0.96, -0.06), (0.1, 0.06, 0.16)), "dark", k=0.04)          # hoof-foot
        for k in range(3):
            x = (k - 1) * 0.05
            g.add(tip((x, -0.97, -0.17), (x * 1.2, -1.0, -0.25), 0.022), "claw", k=0.005)
        g.carve(rbox((0, -1.14, 0), (0.3, 0.12, 0.4), 0.0), k=0.008)
        c.sculpt(f"Leg{i}", "leg", g, 0.006, 700)

    b = Sculpt("main")   # body (hips at 1.06)
    b.add(blob((0, 0.0, 0.02), (0.23, 0.16, 0.18)))                                # pelvis
    b.add(limb((0, 0.05, 0.0), (0, 0.4, -0.03), 0.17, 0.19), k=0.08)               # waist
    b.add(blob((0, 0.56, -0.04), (0.29, 0.3, 0.21), (-8, 0, 0)), k=0.1)            # chest
    b.add(limb((0.3, 0.76, -0.02), (-0.3, 0.76, -0.02), 0.11), k=0.08)             # shoulders
    b.add(limb((0, 0.72, -0.05), (0, 0.95, -0.09), 0.1, 0.085), k=0.06)            # neck
    b.paint(blob((0, 0.5, -0.2), (0.16, 0.22, 0.1)), "belly")
    b.add(blob((0, 0.86, 0.08), (0.24, 0.1, 0.14)), "dark", k=0.05)                # fur collar
    b.add(rbox((0, 0.1, 0.0), (0.25, 0.04, 0.2), 0.02), "dark", k=0.008)           # belt
    b.add(rbox((0, 0.1, -0.205), (0.05, 0.045, 0.02), 0.01), "metal", k=0.004)     # buckle
    b.add(limb((0.26, 0.78, -0.18), (-0.3, 0.06, -0.12), 0.025), "dark", k=0.01)   # gourd strap
    for s in (1.0, -1.0):
        b.add(blob((0.32 * s, 0.84, -0.02), (0.16, 0.09, 0.18), (0, 0, -20 * s)), "accent", k=0.02)   # pauldrons
        b.add(tip((0.38 * s, 0.9, -0.02), (0.5 * s, 1.05, 0.04), 0.035), "claw", k=0.004)          # bone spikes
    b.carve(ball((0, 0.56, -0.255), 0.045), k=0.01, slot="dark")
    # The drum-gourd on its left hip: a round gourd, a skin drumhead, two metal hoops.
    b.add(blob((-0.38, -0.04, 0.06), (0.15, 0.18, 0.15)), "belly", k=0.02)
    b.add(cyl((-0.38, 0.1, 0.06), (-0.38, 0.15, 0.06), 0.12, 0.01), "dark", k=0.006)
    for y in (0.04, -0.12):
        b.paint(rbox((-0.38, y, 0.06), (0.17, 0.016, 0.17), 0.004), "metal")
    c.sculpt("Hips", "body", b, 0.007, 2800)
    c.balls("Hips", "sigil", [((0, 0.56, -0.24), (0.05, 0.05, 0.03), "glow")], segs=12)
    t = Sculpt("accent")   # hide tabard, front and back (a thin sheet: its own fine grid)
    t.add(rbox((0, -0.2, -0.205), (0.17, 0.3, 0.018), 0.012, (-8, 0, 0)))
    t.add(rbox((0, -0.2, 0.2), (0.19, 0.3, 0.018), 0.012, (8, 0, 0)))
    t.paint(rbox((0, -0.14, -0.23), (0.055, 0.055, 0.03), 0.004, (-8, 0, 45)), "glow")
    for z, r in ((-0.205, -8), (0.2, 8)):
        t.carve(rbox((0, -0.55, z), (0.05, 0.07, 0.05), 0.0, (r, 0, 45)), k=0.004)   # notched hem
    c.sculpt("Hips", "tabard", t, 0.006, 700, max_cell=0.012)

    h = Sculpt("main")   # head: a long ox-like face under heavy brows
    h.add(blob((0, 0.12, 0.0), (0.16, 0.17, 0.17)))
    h.add(limb((0, 0.06, -0.1), (0, -0.02, -0.3), 0.105, 0.075), k=0.06)          # muzzle
    h.add(blob((0, -0.02, -0.33), (0.07, 0.05, 0.04)), "dark", k=0.02)            # nose pad
    h.carve(ball((0.03, -0.01, -0.36), 0.016), k=0.006, slot="pupil", sym=True)   # nostrils
    h.add(blob((0, -0.09, -0.2), (0.085, 0.04, 0.12)), k=0.03)                    # lower jaw
    h.paint(blob((0, -0.1, -0.2), (0.095, 0.045, 0.14)), "belly")
    h.carve(limb((0.07, -0.055, -0.3), (0.1, -0.05, -0.15), 0.01), k=0.006, slot="dark", sym=True)   # mouth
    h.add(tip((0.06, -0.06, -0.24), (0.075, 0.03, -0.27), 0.017), "claw", k=0.003, sym=True)          # tusks
    h.add(blob((0.08, 0.2, -0.12), (0.075, 0.035, 0.06), (0, 0, -15)), k=0.03, sym=True)              # brows
    h.add(blob((0, 0.24, 0.07), (0.13, 0.08, 0.12)), "dark", k=0.04)                                   # forelock
    h.add(tip((0.15, 0.1, 0.02), (0.26, 0.06, 0.1), 0.04), k=0.03, sym=True)                          # ears
    h.carve(ball((0.085, 0.15, -0.13), 0.052), k=0.015, sym=True)
    c.sculpt("Head", "head", h, 0.005, 2000)
    c.eyes("Head", 0.045, (0.085, 0.15, -0.13), (0.35, 0.0, -1.0), lid=0.45, iris=0.7, segs=10)
    hn = Sculpt("claw")   # great horns sweeping out, back and up
    for s in ((1.0, -1.0) if horns else ()):
        pts = [(0.1 * s, 0.24, 0.0), (0.24 * s, 0.34, 0.06), (0.36 * s, 0.32, 0.17), (0.42 * s, 0.42, 0.27), (0.44 * s, 0.56, 0.3)]
        rs = [0.05, 0.042, 0.033, 0.022, 0.008]
        for a in range(4):
            hn.add(limb(pts[a], pts[a + 1], rs[a], rs[a + 1]), k=0.02)
        for a in (1, 2):
            hn.paint(torus(pts[a], rs[a] * 1.05, 0.006), "dark")
    if horns:
        c.sculpt("Head", "horns", hn, 0.005, 1000)

    for i in range(2):
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(ball((0, 0, 0), 0.09))
        a.add(limb((0, 0, 0), (0, -0.4, 0.0), 0.085, 0.07), k=0.03)
        a.add(limb((0, -0.4, 0.0), (0, -0.7, -0.1), 0.07, 0.058), k=0.025)
        a.add(cyl((0, -0.55, -0.05), (0, -0.68, -0.1), 0.075, 0.012), "accent", k=0.005)   # bracer
        a.paint(rbox((0, -0.6, -0.08), (0.09, 0.012, 0.09), 0.003, (18, 0, 0)), "metal")
        a.add(blob((0, -0.78, -0.14), (0.07, 0.065, 0.07)), k=0.03)                          # fist
        for k in range(3):
            x = (k - 1) * 0.035
            a.add(tip((x, -0.8, -0.2), (x * 1.2, -0.84, -0.24), 0.016), "claw", k=0.004)
        c.sculpt(f"Arm{i}", "arm", a, 0.005, 800)
        if s > 0:   # the banner-staff through the right fist
            st = Sculpt("dark")
            st.add(cyl((0, -1.6, -0.17), (0, 0.72, -0.17), 0.03, 0.01))
            st.add(cyl((0, 0.62, -0.17), (0, 0.66, -0.17), 0.045, 0.01), "metal", k=0.004)
            st.add(limb((0, 0.64, -0.17), (0.44, 0.64, -0.17), 0.018), k=0.01)              # crossbar
            st.add(tip((0, 0.7, -0.17), (0, 1.0, -0.17), 0.05), "metal", k=0.01)         # finial
            for z in (-1.0, 1.0):
                st.add(tip((0, 0.74, -0.17 + 0.03 * z), (0, 0.92, -0.17 + 0.14 * z), 0.022), "claw", k=0.004)
            c.sculpt(f"Arm{i}", "staff", st, 0.005, 800)
            if not pennant:
                continue
            pn = Sculpt("accent")   # the pennant hung from the crossbar, swallow-tailed
            pn.add(rbox((0.22, 0.36, -0.17), (0.2, 0.27, 0.018), 0.01))
            pn.carve(rbox((0.22, 0.06, -0.17), (0.12, 0.12, 0.05), 0.0, (0, 0, 45)), k=0.004)
            pn.paint(rbox((0.22, 0.42, -0.17), (0.08, 0.08, 0.03), 0.004, (0, 0, 45)), "glow")
            pn.paint(rbox((0.22, 0.61, -0.17), (0.21, 0.025, 0.03), 0.004), "dark")
            c.sculpt(f"Arm{i}", "pennant", pn, 0.005, 400, max_cell=0.012)


def _person_legs(c: Creature, scout: bool):
    """Legs (ground at y = -0.95): trousers, patched knees, tall strapped boots (scout) or
    cloth-wrapped shins over worn boots (traveller)."""
    for i in range(2):
        g = Sculpt("main")
        w = 1.0 if scout else 1.12
        g.add(limb((0, 0.0, 0), (0, -0.46, -0.01), 0.088 * w, 0.064 * w))                # thigh
        g.add(limb((0, -0.46, -0.01), (0, -0.62, 0.0), 0.062 * w, 0.056 * w), k=0.03)    # calf
        g.add(blob((0, -0.46, -0.05), (0.06, 0.055, 0.03)), "dark", k=0.012)               # knee patch
        if scout:
            g.add(limb((0, -0.5, 0.0), (0, -0.86, -0.005), 0.062, 0.05), "dark", k=0.03)   # boot shaft
            g.add(cyl((0, -0.5, 0.0), (0, -0.55, 0.0), 0.07, 0.015), "accent", k=0.01)     # folded cuff
            for y in (-0.62, -0.74):                                                        # buckled straps
                g.add(cyl((0, y, 0), (0, y - 0.022, 0), 0.058, 0.004), "claw", k=0.003)
                g.add(rbox((0, y - 0.011, -0.06), (0.012, 0.014, 0.008), 0.002), "metal", k=0.002)
            g.add(blob((0, -0.9, -0.065), (0.058, 0.04, 0.12)), "dark", k=0.03)           # boot
            g.add(blob((0, -0.9, -0.15), (0.05, 0.033, 0.04)), "metal", k=0.012)          # toe cap
            g.paint(rbox((0, -0.935, -0.04), (0.07, 0.012, 0.16), 0.004), "metal")        # heel plate
        else:
            g.add(limb((0, -0.52, 0.0), (0, -0.8, -0.005), 0.066, 0.056), "claw", k=0.03)  # cloth shin wraps
            for k in range(6):
                y = -0.54 - 0.045 * k
                g.paint(cyl((0, y, 0), (0, y - 0.008, 0), 0.075, 0.002), "dark")
            g.add(limb((0, -0.78, 0.0), (0, -0.88, -0.005), 0.066, 0.06), "dark", k=0.03)
            g.add(blob((0, -0.9, -0.065), (0.07, 0.05, 0.135)), "dark", k=0.03)          # old boot
            g.add(blob((0, -0.9, -0.14), (0.052, 0.036, 0.04)), "main", k=0.01)           # patch toe
            g.paint(rbox((0, -0.935, -0.04), (0.075, 0.012, 0.16), 0.004), "claw")        # worn sole
        c.sculpt(f"Leg{i}", "leg", g, 0.0045, 900)


def _person_head(c: Creature, scout: bool):
    """Skin, brow, nose, lips, ears and eyes in one head (origin at the neck pivot)."""
    h = Sculpt("belly")
    h.add(blob((0, 0.135, 0.0), (0.092, 0.11, 0.1)))                                    # cranium
    h.add(blob((0, 0.07, -0.03), (0.078, 0.07, 0.078)), k=0.05)                          # cheeks
    h.add(blob((0, 0.025, -0.05), (0.052, 0.04, 0.05)), k=0.035)                         # chin and jaw
    h.add(blob((0, 0.11, -0.1), (0.018, 0.034, 0.03), (-18, 0, 0)), k=0.02)              # nose bridge
    h.add(blob((0, 0.088, -0.118), (0.021, 0.015, 0.02)), k=0.012)                       # nose tip
    h.add(blob((0.04, 0.165, -0.083), (0.04, 0.012, 0.022), (0, 0, -12)), k=0.014, sym=True)   # brows
    h.add(blob((0.05, 0.082, -0.085), (0.026, 0.02, 0.022)), k=0.016, sym=True)          # cheekbones
    h.add(blob((0.097, 0.12, 0.0), (0.012, 0.03, 0.02)), k=0.01, sym=True)               # ears
    h.add(blob((0, 0.048, -0.098), (0.03, 0.008, 0.012)), "dark", k=0.006)               # lips
    h.carve(ball((0.04, 0.138, -0.082), 0.027), k=0.012, sym=True)                       # eye sockets
    h.carve(limb((-0.026, 0.046, -0.106), (0.026, 0.044, -0.106), 0.004), k=0.004, slot="dark")  # mouth line
    c.sculpt("Head", "head", h, 0.0032, 2000)
    c.eyes("Head", 0.0225, (0.04, 0.138, -0.08), (0.15, 0.0, -1.0), iris=0.62, segs=10)
    hr = Sculpt("dark")
    if scout:
        # Short wind-cut hair, a long braid down the back, a leather headband and aether goggles.
        hr.add(blob((0, 0.17, 0.02), (0.1, 0.092, 0.108)))
        hr.add(blob((0, 0.14, 0.07), (0.09, 0.09, 0.06)), k=0.03)
        hr.add(blob((0.05, 0.215, -0.045), (0.05, 0.03, 0.05), (0, 0, -25)), k=0.03, sym=True)   # swept fringe
        hr.add(blob((0.095, 0.11, 0.03), (0.018, 0.05, 0.04)), k=0.02, sym=True)                # side locks
        for k in range(5):                                                                      # braid
            y = 0.12 - 0.05 * k
            hr.add(blob((0, y, 0.1 + 0.012 * k), (0.026, 0.03, 0.026)), k=0.012)
        hr.add(rbox((0, 0.03, 0.16), (0.02, 0.012, 0.016), 0.004), "claw", k=0.004)             # tie
        hr.add(torus((0, 0.185, -0.002), 0.103, 0.011), "accent", k=0.005)                      # headband
        hr.add(rbox((0, 0.185, -0.1), (0.016, 0.016, 0.01), 0.004), "metal", k=0.003)           # clasp
        hr.add(tip((0.08, 0.19, 0.05), (0.12, 0.22, 0.16), 0.014), "claw", k=0.004)             # feather
        hr.paint(limb((0.082, 0.193, 0.06), (0.115, 0.215, 0.14), 0.006), "accent")
        c.sculpt("Head", "hair", hr, 0.0035, 1100)
        gl = Sculpt("metal")   # goggles pushed up on the forehead, one cracked-blue aether lens each
        gl.add(torus((0.04, 0.215, -0.06), 0.032, 0.007, (-60, 0, 0)), k=0.003, sym=True)
        gl.add(limb((-0.04, 0.22, -0.06), (0.04, 0.22, -0.06), 0.005), k=0.003)
        gl.paint(cyl((0.04, 0.21, -0.07), (0.04, 0.226, -0.052), 0.026, 0.002), "glow", sym=True)
        c.sculpt("Head", "goggles", gl, 0.003, 700)
    else:
        # Tousled grey-brown hair, a heavy beard, a battered wide-brimmed hat with a band and a mended tear.
        hr.add(blob((0, 0.165, 0.03), (0.098, 0.085, 0.105)))
        hr.add(blob((0, 0.12, 0.075), (0.086, 0.085, 0.05)), k=0.03)
        hr.add(blob((0.098, 0.105, 0.0), (0.015, 0.045, 0.045)), k=0.02, sym=True)
        hr.add(blob((0, 0.025, -0.07), (0.07, 0.065, 0.045)), k=0.05)                     # beard mass
        hr.add(blob((0, 0.0, -0.08), (0.04, 0.06, 0.03)), k=0.04)                         # beard point
        hr.add(blob((0.03, 0.062, -0.1), (0.032, 0.016, 0.014), (0, 0, 10)), k=0.012, sym=True)   # moustache
        hr.add(blob((0.07, 0.07, -0.05), (0.014, 0.05, 0.04)), k=0.02, sym=True)          # sideburns
        c.sculpt("Head", "hair", hr, 0.0035, 1100)
        ht = Sculpt("dark")
        ht.add(cyl((0, 0.2, 0), (0, 0.218, 0), 0.2, 0.008))                              # brim
        ht.add(blob((0, 0.255, 0.0), (0.11, 0.07, 0.115)), k=0.04)                        # crown
        ht.carve(blob((0, 0.34, 0.0), (0.04, 0.03, 0.12)), k=0.03)                        # a dent
        ht.add(torus((0, 0.222, 0), 0.108, 0.012), "accent", k=0.005)                     # band
        ht.add(rbox((0.1, 0.222, -0.05), (0.012, 0.012, 0.012), 0.004), "metal", k=0.003)  # pin
        ht.paint(rbox((-0.04, 0.27, -0.1), (0.04, 0.035, 0.012), 0.004, (-20, 0, 8)), "claw")   # patch
        c.sculpt("Head", "hat", ht, 0.0035, 1100)
        sp = Sculpt("metal")   # round spectacles
        sp.add(torus((0.04, 0.138, -0.1), 0.026, 0.006, (90, 0, 0)), k=0.003, sym=True)
        sp.add(limb((-0.016, 0.145, -0.103), (0.016, 0.145, -0.103), 0.006), k=0.003)
        for sx in (1, -1):
            sp.add(limb((0.066 * sx, 0.142, -0.085), (0.097 * sx, 0.138, -0.02), 0.005), k=0.003)
        c.sculpt("Head", "spectacles", sp, 0.003, 500)


def _person_hand(a: Sculpt, glove: bool):
    """A hand at the wrist (0, -0.57, -0.08): palm, four fingers curled loosely and a thumb."""
    a.add(blob((0, -0.585, -0.085), (0.036, 0.034, 0.03)), "dark" if glove else "belly", k=0.015)   # palm
    for k in range(4):
        x = (k - 1.5) * 0.017
        a.add(limb((x, -0.6, -0.1), (x * 1.05, -0.64, -0.125), 0.0105, 0.009), "belly", k=0.008)
        a.add(limb((x * 1.05, -0.64, -0.125), (x * 1.0, -0.655, -0.1), 0.009, 0.008), "belly", k=0.006)
    a.add(limb((0.026, -0.58, -0.1), (0.022, -0.615, -0.125), 0.011, 0.008), "belly", k=0.008)    # thumb


def _person_arms(c: Creature, scout: bool):
    for i in range(2):
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(ball((0, 0, 0), 0.058))                                                       # shoulder
        a.add(limb((0, 0, 0), (0, -0.3, 0.0), 0.056, 0.047), k=0.03)                      # upper sleeve
        a.add(limb((0, -0.3, 0.0), (0, -0.5, -0.06), 0.05, 0.04), k=0.03)                 # forearm (bloused)
        a.add(blob((0, -0.3, 0.0), (0.056, 0.03, 0.056)), k=0.02)                         # elbow crease
        if scout:
            a.add(cyl((0, -0.4, -0.03), (0, -0.55, -0.075), 0.048, 0.008), "dark", k=0.006)   # leather bracer
            for y in (-0.43, -0.5):
                a.paint(cyl((0, y, -0.04), (0, y - 0.016, -0.05), 0.052, 0.002), "claw")      # lacing
            a.paint(blob((0, -0.45, -0.1), (0.014, 0.014, 0.01)), "metal")                    # stud
        else:
            a.add(cyl((0, -0.44, -0.04), (0, -0.53, -0.07), 0.046, 0.008), "claw", k=0.006)   # rolled cuff
            a.paint(rbox((0.03, -0.2, -0.04), (0.03, 0.035, 0.03), 0.004), "accent")          # elbow patch
        _person_hand(a, scout)
        c.sculpt(f"Arm{i}", "arm", a, 0.0035, 1000)
        if s > 0 and scout:
            st = Sculpt("dark")   # a wrapped, knotty staff
            st.add(limb((0, -0.98, -0.1), (0, 0.5, -0.1), 0.02, 0.018))
            for y in (-0.62, -0.52, -0.42, 0.0, 0.1, 0.2):
                st.add(cyl((0, y, -0.1), (0, y + 0.03, -0.1), 0.026, 0.006), "claw", k=0.004)    # grip wraps
            st.add(blob((0.018, -0.2, -0.1), (0.02, 0.03, 0.02)), k=0.01)                        # knot
            st.add(cyl((0, -0.99, -0.1), (0, -0.94, -0.1), 0.026, 0.006), "metal", k=0.004)      # ferrule
            st.add(cyl((0, 0.46, -0.1), (0, 0.5, -0.1), 0.03, 0.006), "metal", k=0.004)          # collar
            for k in range(3):                                                                    # cage prongs
                ang = k * 2.094
                px, pz = 0.045 * math.cos(ang), 0.045 * math.sin(ang)
                st.add(limb((0, 0.5, -0.1), (px, 0.58, -0.1 + pz), 0.007, 0.005), "metal", k=0.004)
                st.add(limb((px, 0.58, -0.1 + pz), (0, 0.67, -0.1), 0.005, 0.007), "metal", k=0.004)
            st.add(limb((0.02, 0.2, -0.1), (0.06, 0.05, -0.08), 0.005), "accent", k=0.004)       # trailing ribbon
            st.add(blob((0.06, 0.04, -0.08), (0.012, 0.022, 0.008)), "accent", k=0.004)
            c.sculpt(f"Arm{i}", "staff", st, 0.0035, 1000)
            c.balls(f"Arm{i}", "tip", [((0, 0.585, -0.1), (0.04, 0.05, 0.04), "glow")], segs=14)
        if s < 0 and not scout:
            la = Sculpt("metal")   # a hooded storm-lantern hung from the left hand
            la.add(torus((0, -0.665, -0.1), 0.028, 0.007, (90, 0, 0)), k=0.003)              # carry ring
            la.add(limb((0, -0.665, -0.1), (0, -0.74, -0.1), 0.007), k=0.003)
            la.add(cyl((0, -0.74, -0.1), (0, -0.755, -0.1), 0.05, 0.006), k=0.004)           # cap
            la.add(cyl((0, -0.895, -0.1), (0, -0.91, -0.1), 0.05, 0.006), k=0.004)           # base
            for k in range(4):
                ang = k * 1.5708 + 0.78
                la.add(limb((0.044 * math.cos(ang), -0.755, -0.1 + 0.044 * math.sin(ang)),
                            (0.044 * math.cos(ang), -0.895, -0.1 + 0.044 * math.sin(ang)), 0.009), k=0.003)
            c.sculpt(f"Arm{i}", "lantern", la, 0.003, 700)
            c.balls(f"Arm{i}", "flame", [((0, -0.82, -0.1), (0.032, 0.05, 0.032), "glow")], segs=12)


def _scout_body(c: Creature):
    b = Sculpt("main")
    b.add(blob((0, 0.0, 0.0), (0.17, 0.11, 0.115)))                                        # hips
    b.add(limb((0, 0.05, 0), (0, 0.34, -0.01), 0.125, 0.135), k=0.06)                     # waist and ribs
    b.add(blob((0, 0.43, -0.015), (0.19, 0.14, 0.12)), k=0.08)                            # chest
    b.add(blob((0, 0.53, 0.0), (0.215, 0.06, 0.1)), k=0.06)                               # shoulder line
    b.add(limb((0, 0.54, 0), (0, 0.68, -0.01), 0.05, 0.045), "belly", k=0.04)             # neck
    b.carve(blob((0, 0.585, -0.1), (0.04, 0.07, 0.05), (-20, 0, 0)), k=0.02, slot="belly")  # open collar
    # leather jerkin panels, lacing and belt
    b.paint(rbox((0.1, 0.38, -0.125), (0.07, 0.15, 0.03), 0.01, (0, -8, 0)), "dark", sym=True)
    for k in range(5):
        y = 0.28 + 0.05 * k
        b.paint(rbox((0, y, -0.128), (0.03, 0.006, 0.015), 0.002), "claw")
    b.add(rbox((0, 0.06, 0), (0.18, 0.032, 0.13), 0.014), "dark", k=0.008)               # belt
    b.add(rbox((0, 0.06, -0.13), (0.032, 0.03, 0.012), 0.005), "metal", k=0.004)         # buckle
    # tassets: leather flaps front and back, hemmed
    b.add(rbox((0.07, -0.1, -0.115), (0.075, 0.16, 0.014), 0.008, (-6, 0, 4)), "dark", k=0.006, sym=True)
    b.add(rbox((0, -0.1, 0.115), (0.16, 0.16, 0.014), 0.008, (6, 0, 0)), "dark", k=0.006)
    # the scarf: wrapped twice, one tail over the chest, one down the back
    b.add(torus((0, 0.575, 0), 0.075, 0.03, (6, 0, 0)), "accent", k=0.01)
    b.add(torus((0, 0.545, 0), 0.085, 0.024, (-6, 0, 0)), "accent", k=0.01)
    b.add(limb((-0.04, 0.55, -0.08), (-0.07, 0.3, -0.125), 0.028, 0.032), "accent", k=0.01)
    b.add(rbox((-0.075, 0.22, -0.128), (0.03, 0.05, 0.01), 0.004, (0, 0, 8)), "accent", k=0.004)
    b.paint(rbox((-0.072, 0.27, -0.13), (0.035, 0.008, 0.012), 0.002, (0, 0, 8)), "claw")  # stripe
    b.add(limb((0.03, 0.55, 0.08), (0.05, 0.28, 0.12), 0.026, 0.03), "accent", k=0.01)
    # a short travelling mantle with a pale trim over both shoulders and a back-hung hood
    b.add(blob((0, 0.52, 0.03), (0.245, 0.06, 0.15), (6, 0, 0)), "accent", k=0.03)
    b.add(blob((0, 0.58, 0.1), (0.11, 0.07, 0.07)), "accent", k=0.04)                     # hood bunched at the nape
    b.paint(torus((0, 0.5, 0.03), 0.235, 0.018, (6, 0, 0)), "claw")
    # bandolier: a strap with vials and a shard pouch
    b.add(limb((0.14, 0.52, -0.06), (-0.1, 0.12, -0.12), 0.013), "dark", k=0.006)
    b.add(limb((0.14, 0.52, 0.06), (-0.1, 0.12, 0.12), 0.013), "dark", k=0.006)
    for k, t in enumerate((0.25, 0.42, 0.59)):
        px, py, pz = 0.14 - 0.24 * t, 0.52 - 0.4 * t, -0.07 - 0.05 * t
        b.add(limb((px, py, pz), (px, py - 0.045, pz - 0.004), 0.016), "metal", k=0.004)   # vial case
    # hip kit: a canteen, a pouch pair, a dagger sheath, a rope coil
    b.add(cyl((-0.2, -0.03, 0.01), (-0.2, 0.0, 0.01), 0.085, 0.015), "dark", k=0.008)
    b.add(blob((-0.2, -0.02, 0.01), (0.04, 0.09, 0.08)), "claw", k=0.012)
    b.add(rbox((0.19, -0.03, -0.04), (0.045, 0.06, 0.055), 0.015), "dark", k=0.008)
    b.add(rbox((0.19, -0.0, -0.045), (0.047, 0.014, 0.058), 0.006), "claw", k=0.004)   # flap
    b.add(rbox((0.2, 0.02, 0.07), (0.022, 0.1, 0.018), 0.008, (14, 0, -10)), "metal", k=0.005)  # dagger sheath
    b.add(torus((0.0, 0.03, 0.12), 0.07, 0.016, (90, 0, 0)), "claw", k=0.006)           # rope coil on the back
    b.add(torus((0.0, 0.07, 0.12), 0.07, 0.016, (90, 0, 0)), "claw", k=0.006)
    c.sculpt("Hips", "body", b, 0.0045, 3800)
    c.balls("Hips", "vials", [((0.09, 0.41, -0.115), (0.011, 0.02, 0.011), "glow"),
                              ((0.02, 0.28, -0.125), (0.011, 0.02, 0.011), "glow")], segs=8)


def _traveler_body(c: Creature):
    b = Sculpt("main")
    b.add(blob((0, 0.0, 0.0), (0.185, 0.12, 0.13)))                                        # hips
    b.add(limb((0, 0.05, 0), (0, 0.33, -0.015), 0.145, 0.15), k=0.06)                     # a rounder middle
    b.add(blob((0, 0.42, -0.02), (0.2, 0.15, 0.13), (6, 0, 0)), k=0.08)                   # stooped chest
    b.add(blob((0, 0.52, 0.01), (0.22, 0.06, 0.11)), k=0.06)
    b.add(limb((0, 0.54, 0), (0, 0.66, -0.02), 0.052, 0.048), "belly", k=0.04)            # neck
    b.add(rbox((0, 0.05, 0), (0.19, 0.03, 0.14), 0.014), "claw", k=0.008)                 # rope belt
    b.add(blob((0.04, 0.05, -0.14), (0.028, 0.028, 0.015)), "claw", k=0.008)              # belt knot
    b.add(limb((0.04, 0.04, -0.14), (0.07, -0.1, -0.15), 0.01), "claw", k=0.004)          # rope ends
    b.add(limb((0.05, 0.04, -0.14), (0.04, -0.12, -0.15), 0.01), "claw", k=0.004)
    # patches and a darned tunic
    b.paint(rbox((0.1, 0.3, -0.135), (0.05, 0.05, 0.02), 0.005, (0, 0, 8)), "accent")
    b.paint(rbox((-0.09, 0.5, -0.12), (0.04, 0.035, 0.02), 0.005, (0, 0, -6)), "dark")
    b.paint(rbox((-0.13, 0.1, -0.115), (0.04, 0.04, 0.02), 0.005), "claw")
    # tunic skirt, ragged hem
    b.add(rbox((0, -0.12, 0.0), (0.2, 0.17, 0.14), 0.04), k=0.01)
    for k in range(7):
        x = -0.15 + 0.05 * k
        b.carve(rbox((x, -0.29, 0.0), (0.014, 0.03, 0.2), 0.0, (0, 0, 40)), k=0.005)
    # the cloak: draped over both shoulders, falling behind, clasped at the throat
    b.add(blob((0, 0.53, 0.02), (0.27, 0.075, 0.17), (8, 0, 0)), "accent", k=0.03)
    b.add(rbox((0, 0.18, 0.16), (0.25, 0.42, 0.016), 0.012, (8, 0, 0)), "accent", k=0.01)
    b.add(rbox((0.22, 0.2, 0.07), (0.016, 0.34, 0.1), 0.012, (0, 0, -4)), "accent", k=0.01, sym=True)
    for k in range(6):
        x = -0.2 + 0.08 * k
        b.carve(rbox((x, -0.25, 0.16), (0.016, 0.04, 0.05), 0.0, (0, 0, 30)), k=0.005)    # tattered hem
    b.paint(rbox((0.1, 0.0, 0.17), (0.05, 0.06, 0.02), 0.005), "claw")                    # mended tear
    b.add(blob((0, 0.58, 0.12), (0.12, 0.08, 0.07)), "accent", k=0.04)                    # hood bunched behind
    b.add(blob((0, 0.55, -0.1), (0.016, 0.02, 0.012)), "metal", k=0.006)                  # clasp
    b.add(limb((0.0, 0.55, -0.1), (0.0, 0.52, -0.13), 0.008), "metal", k=0.004)
    # the pack: a big leather satchel, bedroll on top, pot and bundle hanging off it
    b.add(rbox((0, 0.38, 0.25), (0.17, 0.2, 0.1), 0.04), "dark", k=0.012)
    b.add(rbox((0, 0.34, 0.35), (0.12, 0.12, 0.025), 0.01), "dark", k=0.006)              # outer pocket
    b.add(rbox((0, 0.34, 0.375), (0.04, 0.025, 0.008), 0.004), "metal", k=0.003)          # buckle
    b.add(cyl((-0.2, 0.62, 0.25), (0.2, 0.62, 0.25), 0.075, 0.015), "claw", k=0.01)       # bedroll
    for x in (-0.09, 0.09):
        b.paint(cyl((x, 0.62, 0.25), (x + 0.02, 0.62, 0.25), 0.082, 0.004), "dark")       # roll straps
    b.add(cyl((0.18, 0.32, 0.27), (0.18, 0.43, 0.27), 0.055, 0.01), "metal", k=0.006)     # cook pot
    b.add(torus((0.18, 0.44, 0.27), 0.052, 0.006), "metal", k=0.003)
    b.add(blob((-0.18, 0.28, 0.28), (0.055, 0.075, 0.05)), "main", k=0.02)                 # bundle
    for sx in (1, -1):                                                                     # shoulder straps
        b.add(limb((0.1 * sx, 0.52, -0.05), (0.13 * sx, 0.5, 0.2), 0.016), "dark", k=0.006)
        b.add(limb((0.1 * sx, 0.5, -0.07), (0.1 * sx, 0.2, -0.1), 0.014), "dark", k=0.006)
    # waterskin and a pouch at the hip
    b.add(blob((-0.2, -0.02, -0.03), (0.055, 0.1, 0.05), (0, 0, 8)), "dark", k=0.02)
    b.add(cyl((-0.19, 0.08, -0.03), (-0.19, 0.11, -0.03), 0.015, 0.004), "claw", k=0.004)  # stopper
    b.add(rbox((0.2, -0.04, -0.06), (0.04, 0.05, 0.05), 0.015), "dark", k=0.008)
    c.sculpt("Hips", "body", b, 0.0048, 3800)


def _human(c: Creature, scout: bool):
    """A person (NPC rig: hips 0.95, head 0.7 above, arms 0.24 out and 0.6 up). The scout is a lean
    ranger with a scarf, mantle, bandolier, aether goggles and a caged-crystal staff; the traveller
    is a stooped, bearded wanderer in a patched cloak with a heavy pack and a lantern."""
    _person_legs(c, scout)
    (_scout_body if scout else _traveler_body)(c)
    _person_head(c, scout)
    _person_arms(c, scout)


def _person_face(c: Creature):
    """The skin of the head: cranium, cheeks, jaw, nose, brows, ears, lips, plus the eyes."""
    h = Sculpt("belly")
    h.add(blob((0, 0.135, 0.0), (0.092, 0.11, 0.1)))
    h.add(blob((0, 0.07, -0.03), (0.078, 0.07, 0.078)), k=0.05)
    h.add(blob((0, 0.025, -0.05), (0.052, 0.04, 0.05)), k=0.035)
    h.add(blob((0, 0.11, -0.1), (0.018, 0.034, 0.03), (-18, 0, 0)), k=0.02)
    h.add(blob((0, 0.088, -0.118), (0.021, 0.015, 0.02)), k=0.012)
    h.add(blob((0.04, 0.165, -0.083), (0.04, 0.012, 0.022), (0, 0, -12)), k=0.014, sym=True)
    h.add(blob((0.05, 0.082, -0.085), (0.026, 0.02, 0.022)), k=0.016, sym=True)
    h.add(blob((0.097, 0.12, 0.0), (0.012, 0.03, 0.02)), k=0.01, sym=True)
    h.add(blob((0, 0.048, -0.098), (0.03, 0.008, 0.012)), "dark", k=0.006)
    h.carve(ball((0.04, 0.138, -0.082), 0.027), k=0.012, sym=True)
    h.carve(limb((-0.026, 0.046, -0.106), (0.026, 0.044, -0.106), 0.004), k=0.004, slot="dark")
    c.sculpt("Head", "head", h, 0.0032, 1800)
    c.eyes("Head", 0.0225, (0.04, 0.138, -0.08), (0.15, 0.0, -1.0), iris=0.62, segs=10)


def _kp_legs(c: Creature, style: str):
    """Keeper legs: 'boots' (trousers into boots), 'work' (heavy boots), 'robe' (a hem hides them)."""
    for i in range(2):
        g = Sculpt("main")
        w = 1.15 if style == "work" else 1.0
        g.add(limb((0, 0.0, 0), (0, -0.46, -0.01), 0.088 * w, 0.064 * w))
        g.add(limb((0, -0.46, -0.01), (0, -0.6, 0.0), 0.062 * w, 0.056 * w), k=0.03)
        if style != "robe":
            g.add(limb((0, -0.52, 0.0), (0, -0.86, -0.005), 0.062 * w, 0.052 * w), "dark", k=0.03)
            g.add(cyl((0, -0.52, 0.0), (0, -0.56, 0.0), 0.07 * w, 0.012), "claw", k=0.008)
            g.add(blob((0, -0.9, -0.065), (0.062 * w, 0.045, 0.125)), "dark", k=0.03)
            g.paint(rbox((0, -0.935, -0.04), (0.07 * w, 0.012, 0.16), 0.004), "metal")
        else:
            g.add(blob((0, -0.9, -0.07), (0.055, 0.04, 0.115)), "dark", k=0.03)    # shoes under the hem
        c.sculpt(f"Leg{i}", "leg", g, 0.0045, 700)


def _kp_arms(c: Creature, sleeve: str, held=None, glove: bool = False):
    """Arms: 'sleeve' (a plain sleeve), 'bare' (skin to a short sleeve cap) or 'wide' (flared cuffs)."""
    for i in range(2):
        s = _side(c, f"Arm{i}")
        a = Sculpt("belly" if sleeve == "bare" else "main")
        a.add(ball((0, 0, 0), 0.058 if sleeve != "bare" else 0.066))
        a.add(limb((0, 0, 0), (0, -0.3, 0.0), 0.056, 0.047), k=0.03)
        a.add(limb((0, -0.3, 0.0), (0, -0.5, -0.06), 0.05, 0.04), k=0.03)
        if sleeve == "bare":
            a.add(blob((0, -0.05, 0), (0.07, 0.09, 0.07)), "main", k=0.02)                 # sleeve cap
            a.add(cyl((0, -0.4, -0.03), (0, -0.55, -0.075), 0.05, 0.008), "dark", k=0.006)  # bracer
        elif sleeve == "wide":
            a.add(blob((0, -0.47, -0.05), (0.085, 0.11, 0.085), (14, 0, 0)), k=0.04)        # flared cuff
            a.add(cyl((0, -0.4, -0.03), (0, -0.44, -0.04), 0.062, 0.006), "accent", k=0.005)
        else:
            a.add(cyl((0, -0.44, -0.04), (0, -0.53, -0.07), 0.046, 0.008), "dark", k=0.006)
        _person_hand(a, glove)
        c.sculpt(f"Arm{i}", "arm", a, 0.0035, 800)
        if held:
            held(c, i, s)


# --- keeper bodies (Hips space; the rig is shared with the scout and the traveller) -------------------

def _torso(b: Sculpt, w: float = 1.0, slot_hem=None):
    b.add(blob((0, 0.0, 0.0), (0.17 * w, 0.11, 0.115 * w)))
    b.add(limb((0, 0.05, 0), (0, 0.34, -0.01), 0.125 * w, 0.135 * w), k=0.06)
    b.add(blob((0, 0.43, -0.015), (0.19 * w, 0.14, 0.12 * w)), k=0.08)
    b.add(blob((0, 0.53, 0.0), (0.215 * w, 0.06, 0.1 * w)), k=0.06)
    b.add(limb((0, 0.54, 0), (0, 0.68, -0.01), 0.05, 0.045), "belly", k=0.04)


def _belt(b: Sculpt, slot="dark", buckle="metal", w=1.0):
    b.add(rbox((0, 0.06, 0), (0.18 * w, 0.032, 0.13 * w), 0.014), slot, k=0.008)
    b.add(rbox((0, 0.06, -0.13 * w), (0.032, 0.03, 0.012), 0.005), buckle, k=0.004)


def _body_disk(c):
    """The disk runner: a green courier jacket, popped collar, a bandolier of data disks, a satchel."""
    b = Sculpt("main")
    _torso(b)
    b.paint(rbox((0, 0.33, -0.125), (0.05, 0.25, 0.03), 0.01), "claw")                   # shirt under the open jacket
    b.add(blob((0, 0.55, 0.0), (0.12, 0.06, 0.1)), "accent", k=0.04)                    # popped collar
    _belt(b)
    b.add(rbox((0.1, -0.08, -0.11), (0.09, 0.14, 0.014), 0.008, (-4, 0, 6)), k=0.006)   # jacket skirts
    b.add(rbox((-0.1, -0.08, -0.11), (0.09, 0.14, 0.014), 0.008, (-4, 0, -6)), k=0.006)
    b.add(rbox((0, -0.08, 0.115), (0.16, 0.14, 0.014), 0.008), k=0.006)
    b.add(limb((0.15, 0.52, -0.06), (-0.12, 0.1, -0.12), 0.015), "dark", k=0.006)     # bandolier strap
    b.add(limb((0.15, 0.52, 0.06), (-0.12, 0.1, 0.12), 0.015), "dark", k=0.006)
    for k in range(5):
        t = 0.12 + 0.17 * k
        px, py, pz = 0.15 - 0.27 * t, 0.52 - 0.42 * t, -0.075 - 0.05 * t
        b.add(cyl((px, py, pz), (px, py, pz - 0.014), 0.034, 0.004), "metal", k=0.004)  # disk
        b.paint(cyl((px, py, pz - 0.006), (px, py, pz - 0.02), 0.016, 0.002), "glow")
    b.add(rbox((-0.2, 0.0, 0.0), (0.04, 0.09, 0.1), 0.02), "accent", k=0.01)            # satchel
    c.sculpt("Hips", "body", b, 0.0048, 3000)


def _body_chip(c):
    """The circuitwright: a long teal work coat, a chip-socket apron, a tool belt."""
    b = Sculpt("main")
    _torso(b, 0.92)
    b.add(rbox((0, -0.15, 0.0), (0.17, 0.27, 0.13), 0.05), k=0.02)                      # coat skirts
    b.carve(rbox((0, -0.22, -0.14), (0.015, 0.3, 0.02), 0.0), k=0.006)                    # coat split
    b.add(rbox((0, 0.33, -0.125), (0.13, 0.25, 0.014), 0.01), "claw", k=0.006)           # apron
    for r in range(3):                                                                    # a rack of chip sockets
        for q in range(3):
            b.paint(rbox((-0.07 + 0.07 * q, 0.42 - 0.07 * r, -0.14), (0.022, 0.022, 0.02), 0.003), "glow")
    _belt(b, "dark", "metal", 0.92)
    for sx in (1, -1):                                                                    # tool loops
        b.add(rbox((0.15 * sx, 0.0, -0.06), (0.03, 0.06, 0.04), 0.01), "dark", k=0.006)
        b.add(limb((0.15 * sx, 0.06, -0.06), (0.15 * sx, 0.16, -0.06), 0.008), "metal", k=0.004)
    b.add(blob((0, 0.55, 0.0), (0.11, 0.05, 0.1)), "accent", k=0.04)
    c.sculpt("Hips", "body", b, 0.0048, 3000)


def _body_armory(c):
    """The armourer: a broad man in a riveted cuirass, pauldrons and a leather apron."""
    b = Sculpt("main")
    _torso(b, 1.18)
    b.add(blob((0, 0.42, -0.04), (0.215, 0.16, 0.115), (-6, 0, 0)), "metal", k=0.02)     # cuirass
    b.add(rbox((0, 0.28, -0.14), (0.1, 0.05, 0.02), 0.01), "metal", k=0.008)             # plate waist
    b.paint(rbox((0, 0.5, -0.15), (0.13, 0.006, 0.02), 0.002), "dark")                    # seam
    for k in range(6):
        b.paint(ball((-0.15 + 0.06 * k, 0.5, -0.145), 0.008), "claw")                     # rivets
    for sx in (1, -1):
        b.add(blob((0.27 * sx, 0.55, 0.0), (0.12, 0.08, 0.13), (0, 0, -18 * sx)), "metal", k=0.02)   # pauldrons
        b.add(blob((0.29 * sx, 0.6, 0.0), (0.09, 0.04, 0.1), (0, 0, -22 * sx)), "accent", k=0.01)
    b.add(blob((0, 0.55, 0.02), (0.1, 0.05, 0.1)), "dark", k=0.04)                        # gorget
    _belt(b, "dark", "metal", 1.18)
    b.add(rbox((0, -0.15, -0.16), (0.14, 0.2, 0.014), 0.008, (-5, 0, 0)), "dark", k=0.006)   # leather apron
    b.add(rbox((0, -0.15, 0.15), (0.17, 0.2, 0.014), 0.008, (5, 0, 0)), "dark", k=0.006)
    c.sculpt("Hips", "body", b, 0.0048, 3200)


def _body_arms(c):
    """The arms dealer: a long dark coat with a high collar, a knife bandolier, a short sword."""
    b = Sculpt("main")
    _torso(b, 0.96)
    b.add(rbox((0, -0.17, 0.0), (0.18, 0.3, 0.13), 0.055), k=0.02)                      # long coat skirts
    b.carve(rbox((0, -0.3, -0.14), (0.012, 0.3, 0.02), 0.0), k=0.006)
    b.add(blob((0, 0.58, 0.02), (0.13, 0.09, 0.11)), "accent", k=0.04)                  # high collar
    b.carve(blob((0, 0.6, -0.08), (0.06, 0.09, 0.05)), k=0.02, slot="belly")
    for sx in (1, -1):                                                                  # lapels
        b.add(rbox((0.07 * sx, 0.4, -0.125), (0.045, 0.16, 0.012), 0.008, (0, 0, 14 * sx)), "accent", k=0.006)
    for k in range(4):
        b.add(ball((0.0, 0.46 - 0.07 * k, -0.135), 0.011), "metal", k=0.004)            # coat buttons
    b.add(limb((0.15, 0.52, -0.06), (-0.12, 0.1, -0.12), 0.013), "dark", k=0.006)       # bandolier
    b.add(limb((0.15, 0.52, 0.06), (-0.12, 0.1, 0.12), 0.013), "dark", k=0.006)
    for k in range(4):
        t = 0.15 + 0.2 * k
        px, py, pz = 0.15 - 0.27 * t, 0.52 - 0.42 * t, -0.08 - 0.05 * t
        b.add(limb((px, py + 0.03, pz), (px, py - 0.05, pz), 0.011), "dark", k=0.004)   # knife grips
        b.add(tip((px, py - 0.05, pz), (px, py - 0.1, pz), 0.011), "metal", k=0.004)
    _belt(b, "dark", "metal", 0.96)
    b.add(limb((-0.2, 0.04, -0.02), (-0.34, -0.3, 0.12), 0.02), "dark", k=0.006)         # scabbard
    b.add(limb((-0.2, 0.06, -0.02), (-0.18, 0.12, -0.03), 0.018), "metal", k=0.006)      # hilt
    b.add(rbox((-0.19, 0.1, -0.03), (0.05, 0.008, 0.012), 0.003), "metal", k=0.003)      # guard
    c.sculpt("Hips", "body", b, 0.0048, 3200)


def _body_forge(c):
    """The smith: sleeveless and thickly built, a long scorched apron, tongs and a hammer at the belt."""
    b = Sculpt("main")
    _torso(b, 1.22)
    b.paint(blob((0, 0.46, -0.02), (0.14, 0.12, 0.12)), "belly")                            # bare chest at the vest opening
    b.add(rbox((0.11, 0.4, -0.12), (0.06, 0.17, 0.012), 0.008, (0, 0, 4)), "dark", k=0.006, sym=True)   # vest
    b.add(rbox((0, 0.18, -0.16), (0.16, 0.34, 0.016), 0.01, (-4, 0, 0)), "dark", k=0.008)  # apron bib to knee
    b.paint(rbox((0.05, 0.28, -0.176), (0.04, 0.05, 0.01), 0.004), "accent")               # scorch patch
    b.add(limb((0.12, 0.52, -0.1), (0.1, 0.34, -0.15), 0.012), "dark", k=0.006)           # straps
    b.add(limb((-0.12, 0.52, -0.1), (-0.1, 0.34, -0.15), 0.012), "dark", k=0.006)
    _belt(b, "dark", "metal", 1.22)
    b.add(limb((0.2, 0.0, -0.02), (0.22, -0.28, -0.02), 0.014), "dark", k=0.006)          # hammer haft in the loop
    b.add(rbox((0.22, -0.3, -0.02), (0.05, 0.035, 0.035), 0.01), "metal", k=0.005)         # hammer head
    b.add(rbox((0, 0.02, 0.17), (0.12, 0.09, 0.05), 0.03), "dark", k=0.01)                 # coal pouch behind
    c.sculpt("Hips", "body", b, 0.0048, 3200)


def _body_shrine(c):
    """The shrine keeper: a floor-length gold-trimmed robe, a hooded mantle and a sash of glowing sigils."""
    b = Sculpt("main")
    _torso(b, 0.9)
    b.add(limb((0, 0.05, 0.0), (0, -0.84, 0.0), 0.19, 0.27), k=0.04)                                  # the robe, hip to floor
    b.carve(rbox((0, -1.1, 0.0), (0.5, 0.15, 0.5), 0.0), k=0.004)                         # a flat hem on the floor
    b.add(torus((0, -0.87, 0.0), 0.262, 0.022), "accent", k=0.01)                              # hem trim
    b.add(cyl((0, 0.02, 0.0), (0, 0.1, 0.0), 0.2, 0.02), "accent", k=0.01)                  # sash
    b.add(rbox((0.0, -0.3, -0.18), (0.03, 0.4, 0.014), 0.006), "accent", k=0.004)          # sash tail
    for k in range(5):
        b.paint(rbox((0.0, -0.1 - 0.13 * k, -0.2), (0.016, 0.03, 0.01), 0.003, (0, 0, 45)), "glow")
    b.add(blob((0, 0.54, 0.02), (0.26, 0.07, 0.16), (4, 0, 0)), "accent", k=0.03)           # mantle
    b.add(blob((0, 0.58, 0.1), (0.12, 0.08, 0.07)), "accent", k=0.04)                        # hood bunch
    b.add(torus((0, 0.52, 0.02), 0.22, 0.014), "metal", k=0.004)                              # mantle trim
    b.add(blob((0, 0.46, -0.13), (0.03, 0.03, 0.012)), "glow", k=0.006)                      # breast gem
    c.sculpt("Hips", "body", b, 0.005, 3200)


def _body_modes(c):
    """The mode-stone keeper: a wandering monk's wrap-coat and wide sash, with prayer beads."""
    b = Sculpt("main")
    _torso(b, 1.0)
    for sx in (1, -1):                                                                      # crossed wrap lapels
        b.add(rbox((0.05 * sx, 0.42, -0.125), (0.04, 0.17, 0.012), 0.008, (0, 0, -22 * sx)), "claw", k=0.006)
    b.add(rbox((0, 0.4, -0.12), (0.045, 0.13, 0.012), 0.008), "belly", k=0.006)             # a strip of chest
    b.add(rbox((0, 0.07, 0.0), (0.195, 0.07, 0.14), 0.03), "accent", k=0.01)                 # wide sash
    b.add(rbox((0.1, -0.1, -0.15), (0.03, 0.16, 0.012), 0.006, (0, 0, 6)), "accent", k=0.004)  # sash ends
    b.add(rbox((0.15, -0.08, -0.14), (0.03, 0.14, 0.012), 0.006, (0, 0, -8)), "accent", k=0.004)
    b.add(rbox((0, -0.16, -0.12), (0.17, 0.2, 0.014), 0.01), "main", k=0.006)                # coat flaps
    b.add(rbox((0, -0.16, 0.12), (0.17, 0.2, 0.014), 0.01), "main", k=0.006)
    for k in range(9):                                                                        # prayer beads at the neck
        a = -0.9 + 0.225 * k
        b.add(ball((0.12 * math.sin(a), 0.5 - 0.1 * math.cos(a) * 0.6 - 0.12, -0.12), 0.015), "claw", k=0.004)
    b.add(blob((0, 0.55, 0.01), (0.12, 0.05, 0.1)), "claw", k=0.04)                        # collar
    c.sculpt("Hips", "body", b, 0.0048, 3000)
    c.balls("Hips", "beads", [((0, 0.31, -0.12), (0.026, 0.026, 0.026), "glow")], segs=10)   # the focus bead


def _body_shard(c):
    """The Shardkeeper: an elder in an alloy-trimmed long coat, a ledger under one arm, a shard pendant."""
    b = Sculpt("main")
    _torso(b, 1.02)
    b.add(rbox((0, -0.13, 0.0), (0.18, 0.28, 0.13), 0.05), k=0.02)                          # long coat
    b.add(rbox((0.0, 0.1, -0.135), (0.015, 0.55, 0.012), 0.004), "metal", k=0.003)         # alloy seam
    for sx in (1, -1):
        b.add(rbox((0.08 * sx, 0.4, -0.125), (0.05, 0.17, 0.012), 0.008, (0, 0, 10 * sx)), "accent", k=0.006)  # lapels
        b.paint(rbox((0.12 * sx, 0.53, -0.02), (0.07, 0.014, 0.1), 0.004), "metal")        # epaulette trim
    b.add(blob((0, 0.55, 0.01), (0.12, 0.05, 0.1)), "accent", k=0.04)
    _belt(b, "dark", "metal", 1.02)
    b.add(limb((0, 0.5, -0.1), (0, 0.4, -0.14), 0.004), "metal", k=0.003)                   # pendant chain
    b.add(tip((0, 0.35, -0.14), (0, 0.4, -0.14), 0.02), "glow", k=0.004)                    # pendant shard
    b.add(rbox((0.0, 0.02, 0.16), (0.14, 0.12, 0.04), 0.02), "dark", k=0.01)                # a strongbox on the back
    c.sculpt("Hips", "body", b, 0.0048, 3200)


# --- keeper heads (Head space): hair, hats and what's worn on the face ---------------------------------

def _hair(c, kind, top="dark"):
    """Hair styles: 'short', 'bald', 'bun', 'long', 'tuft'."""
    r = Sculpt("dark")
    if kind == "bald":
        r.add(blob((0.097, 0.1, 0.02), (0.014, 0.045, 0.05)), k=0.02, sym=True)             # side fringe
        r.add(blob((0, 0.085, 0.092), (0.07, 0.04, 0.018)), k=0.02)
    else:
        r.add(blob((0, 0.17, 0.02), (0.1, 0.09, 0.108)))
        r.add(blob((0, 0.14, 0.07), (0.09, 0.09, 0.06)), k=0.03)
        r.add(blob((0.05, 0.215, -0.045), (0.05, 0.03, 0.05), (0, 0, -25)), k=0.03, sym=True)
        if kind == "bun":
            r.add(ball((0, 0.26, 0.06), 0.045), k=0.03)
            r.add(torus((0, 0.235, 0.06), 0.04, 0.008), "metal", k=0.003)
        if kind == "long":
            r.add(blob((0, 0.0, 0.1), (0.1, 0.17, 0.06)), k=0.04)
            r.add(blob((0.1, 0.07, 0.0), (0.02, 0.1, 0.06)), k=0.03, sym=True)
    c.sculpt("Head", "hair", r, 0.0035, 900)


def _head_disk(c):
    _person_face(c)
    _hair(c, "short")
    ht = Sculpt("main")                                                                      # a courier's cap, visor forward
    ht.add(blob((0, 0.23, 0.0), (0.105, 0.065, 0.11)))
    ht.add(rbox((0, 0.205, -0.12), (0.08, 0.008, 0.055), 0.006, (-8, 0, 0)), "dark", k=0.006)
    ht.add(torus((0, 0.205, 0.0), 0.105, 0.01), "accent", k=0.004)
    ht.add(rbox((0, 0.24, -0.1), (0.022, 0.022, 0.012), 0.004), "glow", k=0.003)              # cap badge
    c.sculpt("Head", "cap", ht, 0.0035, 700)


def _head_chip(c):
    _person_face(c)
    _hair(c, "bun")
    vs = Sculpt("glow")                                                                      # a holo-loupe over the left eye
    vs.paint(cyl((-0.04, 0.138, -0.09), (-0.04, 0.138, -0.105), 0.03, 0.002), "glow")
    vs.add(torus((-0.04, 0.138, -0.098), 0.032, 0.006, (90, 0, 0)), "metal", k=0.003)
    vs.add(limb((-0.07, 0.14, -0.09), (-0.098, 0.14, -0.03), 0.006), "metal", k=0.003)
    vs.add(limb((-0.098, 0.14, -0.03), (-0.095, 0.17, 0.04), 0.006), "metal", k=0.003)
    c.sculpt("Head", "loupe", vs, 0.003, 500)
    pn = Sculpt("metal")                                                                     # chip-pins in the bun
    for k in range(3):
        pn.add(limb((0.0, 0.25, 0.06), (0.05 * (k - 1), 0.31, 0.12), 0.007), k=0.003)
    c.sculpt("Head", "pins", pn, 0.003, 300)


def _head_armory(c):
    _person_face(c)
    _hair(c, "bald")
    m = Sculpt("dark")                                                                       # a great moustache and thick brows
    m.add(blob((0.03, 0.062, -0.102), (0.04, 0.02, 0.016), (0, 0, 14)), k=0.012, sym=True)
    m.add(blob((0.04, 0.165, -0.088), (0.042, 0.016, 0.02), (0, 0, -10)), k=0.012, sym=True)
    m.add(blob((0, 0.012, -0.07), (0.04, 0.03, 0.03)), k=0.02)                                # chin tuft
    m.add(blob((0.04, 0.04, -0.07), (0.02, 0.05, 0.03)), k=0.015, sym=True)
    c.sculpt("Head", "hair2", m, 0.0035, 700)
    hb = Sculpt("metal")                                                                     # a plain steel skullcap band
    hb.add(torus((0, 0.19, 0.0), 0.1, 0.012), k=0.004)
    hb.add(rbox((0, 0.2, -0.1), (0.012, 0.03, 0.01), 0.004), k=0.003)                         # nasal bar
    c.sculpt("Head", "band", hb, 0.003, 400)


def _head_arms(c):
    _person_face(c)
    _hair(c, "short")
    ep = Sculpt("dark")                                                                      # an eyepatch, its strap and a scar
    ep.add(blob((-0.04, 0.138, -0.09), (0.03, 0.03, 0.012)), k=0.006)
    ep.add(torus((0, 0.15, -0.003), 0.101, 0.006, (-12, 0, 0)), k=0.003)
    ep.paint(limb((0.052, 0.19, -0.075), (0.065, 0.06, -0.085), 0.004), "claw")                # scar
    c.sculpt("Head", "patch", ep, 0.003, 500)


def _head_forge(c):
    _person_face(c)
    _hair(c, "bald")
    bd = Sculpt("dark")                                                                      # a heavy braided beard
    bd.add(blob((0, 0.03, -0.07), (0.075, 0.07, 0.05)))
    bd.add(blob((0.03, 0.062, -0.1), (0.032, 0.016, 0.014), (0, 0, 10)), k=0.012, sym=True)
    bd.add(blob((0.07, 0.07, -0.05), (0.014, 0.05, 0.04)), k=0.02, sym=True)
    for k in range(4):
        bd.add(ball((0, -0.03 - 0.035 * k, -0.075), 0.022 - 0.002 * k), k=0.01)               # the braid
    bd.add(torus((0, -0.12, -0.075), 0.016, 0.006, (90, 0, 0)), "metal", k=0.003)
    c.sculpt("Head", "beard", bd, 0.0035, 900)
    gl = Sculpt("metal")                                                                     # smith's goggles pushed up on the head
    gl.add(torus((0.04, 0.215, -0.06), 0.032, 0.007, (-60, 0, 0)), k=0.003, sym=True)
    gl.add(limb((-0.04, 0.22, -0.06), (0.04, 0.22, -0.06), 0.006), k=0.003)
    gl.paint(cyl((0.04, 0.21, -0.07), (0.04, 0.226, -0.052), 0.026, 0.002), "dark", sym=True)
    gl.add(torus((0, 0.19, -0.002), 0.103, 0.01), "dark", k=0.004)
    c.sculpt("Head", "goggles", gl, 0.003, 700)


def _head_shrine(c):
    _person_face(c)
    _hair(c, "long")
    ci = Sculpt("metal")                                                                     # a circlet with a bright stone
    ci.add(torus((0, 0.205, -0.004), 0.102, 0.007, (-8, 0, 0)))
    ci.add(blob((0, 0.205, -0.104), (0.014, 0.022, 0.01)), "glow", k=0.003)
    ci.add(tip((0.09, 0.2, -0.04), (0.11, 0.25, -0.03), 0.008), k=0.003, sym=True)
    c.sculpt("Head", "circlet", ci, 0.003, 500)
    hd = Sculpt("accent")                                                                    # a soft hood pushed back
    hd.add(blob((0, 0.1, 0.12), (0.12, 0.12, 0.07)))
    c.sculpt("Head", "hood", hd, 0.004, 500)


def _head_modes(c):
    _person_face(c)
    _hair(c, "bald")
    tb = Sculpt("accent")                                                                    # a wrapped head cloth with a knot
    tb.add(blob((0, 0.22, 0.01), (0.108, 0.06, 0.11)))
    tb.add(torus((0, 0.19, 0.0), 0.105, 0.018, (6, 0, 0)), k=0.005)
    tb.add(blob((0.06, 0.2, -0.1), (0.04, 0.025, 0.02)), k=0.01)
    tb.add(limb((0.06, 0.2, -0.1), (0.12, 0.1, -0.06), 0.014, 0.01), k=0.006)                # a loose tail
    c.sculpt("Head", "wrap", tb, 0.0035, 700)
    dt = Sculpt("glow")                                                                      # a painted third-eye dot
    dt.add(ball((0, 0.195, -0.093), 0.01))
    c.sculpt("Head", "dot", dt, 0.003, 150)


def _head_shard(c):
    _person_face(c)
    r = Sculpt("claw")                                                                       # white hair at the sides, neat beard
    r.add(blob((0.094, 0.15, 0.0), (0.014, 0.05, 0.07)), k=0.02, sym=True)
    r.add(blob((0, 0.16, 0.085), (0.09, 0.07, 0.04)), k=0.03)
    r.add(blob((0, 0.03, -0.07), (0.045, 0.045, 0.035)), k=0.02)                              # goatee
    r.add(blob((0.03, 0.065, -0.1), (0.03, 0.012, 0.012), (0, 0, 10)), k=0.01, sym=True)
    r.add(blob((0.045, 0.172, -0.09), (0.042, 0.013, 0.02), (0, 0, -10)), k=0.01, sym=True)    # white brows
    c.sculpt("Head", "hair", r, 0.0035, 900)
    mo = Sculpt("metal")                                                                     # a monocle on a chain
    mo.add(torus((0.04, 0.138, -0.1), 0.028, 0.006, (90, 0, 0)), k=0.003)
    mo.add(limb((0.066, 0.12, -0.1), (0.09, 0.0, -0.09), 0.003), k=0.002)
    c.sculpt("Head", "monocle", mo, 0.003, 400)
    cp = Sculpt("accent")                                                                    # a flat scholar's cap
    cp.add(cyl((0, 0.2, 0.0), (0, 0.235, 0.0), 0.11, 0.012))
    cp.add(torus((0, 0.205, 0.0), 0.108, 0.012), "metal", k=0.004)
    c.sculpt("Head", "cap", cp, 0.0035, 600)


# --- what the keepers hold ---------------------------------------------------------------------------

def _hold_disk(c, i, s):
    if s > 0:   # a fresh data disk, offered
        d = Sculpt("metal")
        d.add(cyl((0, -0.68, -0.14), (0, -0.68, -0.158), 0.065, 0.006))
        d.paint(cyl((0, -0.68, -0.15), (0, -0.68, -0.17), 0.03, 0.002), "glow")
        c.sculpt(f"Arm{i}", "disk", d, 0.0035, 500)


def _hold_chip(c, i, s):
    if s > 0:
        d = Sculpt("dark")
        d.add(rbox((0, -0.67, -0.145), (0.04, 0.05, 0.012), 0.004))
        for k in range(4):
            d.add(rbox((-0.03 + 0.02 * k, -0.62, -0.145), (0.005, 0.014, 0.008), 0.002), "metal", k=0.002)
        d.paint(rbox((0, -0.68, -0.155), (0.022, 0.022, 0.01), 0.003), "glow")
        c.sculpt(f"Arm{i}", "chip", d, 0.003, 400)


def _hold_armory(c, i, s):
    if s < 0:   # a round shield strapped to the left forearm
        d = Sculpt("metal")
        d.add(cyl((-0.08, -0.4, -0.04), (-0.08, -0.4, -0.065), 0.13, 0.012))
        d.add(ball((-0.08, -0.4, -0.075), 0.03), "accent", k=0.01)
        d.add(torus((-0.08, -0.4, -0.065), 0.12, 0.008, (90, 0, 0)), "claw", k=0.003)
        c.sculpt(f"Arm{i}", "shield", d, 0.0035, 900)


def _hold_arms(c, i, s):
    if s > 0:   # a short blade held up for show
        d = Sculpt("metal")
        d.add(tip((0, -0.58, -0.12), (0, -0.2, -0.2), 0.022))
        d.add(rbox((0, -0.6, -0.1), (0.05, 0.008, 0.012), 0.003), k=0.003)
        d.add(limb((0, -0.57, -0.1), (0, -0.64, -0.1), 0.014), "dark", k=0.003)
        c.sculpt(f"Arm{i}", "blade", d, 0.003, 600)


def _hold_forge(c, i, s):
    if s > 0:   # tongs gripping a glowing ingot
        d = Sculpt("metal")
        d.add(limb((0.0, -0.58, -0.1), (0.02, -0.2, -0.26), 0.012))
        d.add(limb((0.04, -0.58, -0.1), (0.04, -0.2, -0.26), 0.012), k=0.004)
        c.sculpt(f"Arm{i}", "tongs", d, 0.003, 500)
        g = Sculpt("glow")
        g.add(rbox((0.03, -0.18, -0.28), (0.035, 0.02, 0.06), 0.008))
        c.sculpt(f"Arm{i}", "ingot", g, 0.003, 300)


def _hold_shrine(c, i, s):
    if s > 0:   # an orb of light hovering above the open palm
        c.balls(f"Arm{i}", "orb", [((0, -0.7, -0.14), (0.04, 0.04, 0.04), "glow")], segs=12)


def _hold_modes(c, i, s):
    if s < 0:   # a rune stone
        d = Sculpt("dark")
        d.add(rbox((0, -0.66, -0.15), (0.05, 0.065, 0.02), 0.012, (-12, 0, 0)))
        d.paint(rbox((0, -0.66, -0.168), (0.025, 0.035, 0.012), 0.004, (-12, 0, 0)), "glow")
        c.sculpt(f"Arm{i}", "stone", d, 0.003, 400)


def _hold_shard(c, i, s):
    if s < 0:   # a ledger under the left arm
        d = Sculpt("accent")
        d.add(rbox((-0.01, -0.42, -0.11), (0.07, 0.1, 0.02), 0.008, (0, 0, 8)))
        d.paint(rbox((-0.01, -0.42, -0.132), (0.04, 0.012, 0.008), 0.002), "metal")
        c.sculpt(f"Arm{i}", "ledger", d, 0.003, 500)
    else:       # a glowing shard held out
        c.balls(f"Arm{i}", "shard", [((0, -0.66, -0.14), (0.022, 0.04, 0.022), "glow")], segs=8)


KEEPERS = {
    "keeper_disk":   (_body_disk, _head_disk, "boots", "sleeve", _hold_disk, False),
    "keeper_chip":   (_body_chip, _head_chip, "boots", "sleeve", _hold_chip, True),
    "keeper_armory": (_body_armory, _head_armory, "work", "bare", _hold_armory, True),
    "keeper_arms":   (_body_arms, _head_arms, "boots", "sleeve", _hold_arms, True),
    "keeper_forge":  (_body_forge, _head_forge, "work", "bare", _hold_forge, True),
    "keeper_shrine": (_body_shrine, _head_shrine, "robe", "wide", _hold_shrine, False),
    "keeper_modes":  (_body_modes, _head_modes, "boots", "wide", _hold_modes, False),
    "keeper_shard":  (_body_shard, _head_shard, "boots", "sleeve", _hold_shard, True),
}


def _keeper(c: Creature, cid: str):
    body, head, legs, sleeve, held, glove = KEEPERS[cid]
    _kp_legs(c, legs)
    body(c)
    head(c)
    _kp_arms(c, sleeve, held, glove)


def _keeper_builder(cid):
    return lambda c: _keeper(c, cid)


def scout(c: Creature):
    _human(c, True)


def traveler(c: Creature):
    _human(c, False)


def siltmaw(c: Creature):
    """Ground emerger: a banded sand-worm reared out of a soil collar, back plates, a spade-shaped
    armoured head over a round toothed maw with a glowing throat, two short digging claws."""
    b = Sculpt("main")   # body (hips at 0.45: the ground is at y = -0.45)
    b.add(limb((0, -0.55, 0.04), (0, 0.66, -0.06), 0.38, 0.28))
    b.add(blob((0, 0.12, 0.0), (0.39, 0.55, 0.37), (-8, 0, 0)), k=0.08)
    b.paint(blob((0, 0.2, -0.24), (0.26, 0.66, 0.16), (-8, 0, 0)), "belly")
    for y in (-0.22, 0.04, 0.3, 0.56):   # segment bands
        b.paint(rbox((0, y, 0), (0.6, 0.026, 0.6), 0.0, (-8, 0, 0)), "dark")
    for i, y in enumerate((0.62, 0.34, 0.06, -0.22)):   # back plates
        b.add(blob((0, y, 0.31 + i * 0.012), (0.27 - i * 0.01, 0.12, 0.1), (-25, 0, 0)), "accent", k=0.03)
    b.add(torus((0, -0.42, 0), 0.4, 0.15), "dark", k=0.08)                 # soil collar
    for a in range(7):
        ang = 2 * math.pi * a / 7 + 0.3
        b.add(ball((math.cos(ang) * 0.55, -0.42, math.sin(ang) * 0.55), 0.11 + 0.03 * (a % 3)), "dark", k=0.06)
    b.carve(rbox((0, -1.0, 0), (1.0, 0.53, 1.0), 0.0), k=0.01)   # everything below the ground
    c.sculpt("Hips", "body", b, 0.008, 3600)

    h = Sculpt("main")   # head
    h.add(blob((0, 0.0, -0.14), (0.31, 0.21, 0.36)))
    h.add(limb((0, -0.26, 0.06), (0, -0.06, -0.05), 0.26), k=0.08)               # neck into the body
    h.add(blob((0, 0.16, -0.1), (0.38, 0.11, 0.42)), "accent", k=0.03)          # head plate
    h.add(blob((0, 0.13, -0.44), (0.24, 0.05, 0.18)), "accent", k=0.05)          # spade nose
    h.paint(rbox((0, 0.22, -0.15), (0.02, 0.06, 0.45), 0.0), "dark")            # plate ridge
    h.carve(ball((0, -0.04, -0.47), 0.15), k=0.02, slot="dark")                  # round maw
    h.add(torus((0, -0.04, -0.43), 0.16, 0.035, (90, 0, 0)), "dark", k=0.02)     # lips
    for i in range(8):   # a ring of teeth pointing in
        a = 2 * math.pi * i / 8
        h.add(tip((math.cos(a) * 0.16, -0.04 + math.sin(a) * 0.15, -0.43),
                  (math.cos(a) * 0.06, -0.04 + math.sin(a) * 0.05, -0.47), 0.03), "claw", k=0.005)
    h.add(limb((0.17, -0.13, -0.38), (0.29, -0.3, -0.44), 0.04, 0.022), k=0.02, sym=True)  # barbels
    h.carve(ball((0.25, 0.07, -0.3), 0.06), k=0.012, sym=True)
    c.sculpt("Head", "head", h, 0.005, 3400)
    c.balls("Head", "throat", [((0, -0.04, -0.36), (0.1, 0.09, 0.05), "glow")], segs=12)
    c.eyes("Head", 0.05, (0.25, 0.07, -0.3), (0.8, 0.05, -1.0), lid=0.4, lid_slot="accent", iris=0.72, segs=12)

    for i in range(2):   # digging claws
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0.06 * s, -0.24, -0.1), 0.085, 0.07))
        a.add(blob((0.1 * s, -0.3, -0.15), (0.12, 0.05, 0.11)), "accent", k=0.04)   # shovel paw
        for k in (-1, 0, 1):
            x = 0.1 * s + k * 0.06
            a.add(tip((x, -0.31, -0.22), (x * 1.05, -0.36, -0.33), 0.03), "claw", k=0.006)
        c.sculpt(f"Arm{i}", "claw", a, 0.006, 600)


def reedlash(c: Creature):
    """Water rooted plant: a reed clump on a root mound; a stalk carries a cattail seed head with
    a thorny slit mouth and two eyes; two long thorned whip-reeds hang from it."""
    r = Sculpt("main")   # root mound and stalk (hips at 0.25: the ground is at y = -0.25)
    r.add(blob((0, -0.16, 0), (0.48, 0.2, 0.48)))
    for i in range(6):   # roots gripping the mud
        a = 2 * math.pi * i / 6 + 0.4
        r.add(limb((math.cos(a) * 0.2, -0.12, math.sin(a) * 0.2), (math.cos(a) * 0.62, -0.25, math.sin(a) * 0.62), 0.08, 0.03), "dark", k=0.05)
    r.paint(blob((0, -0.3, 0), (0.6, 0.12, 0.6)), "dark")
    r.add(limb((0, -0.05, 0), (0, 1.02, 0), 0.15, 0.1), "belly", k=0.08)         # stalk
    for y in (0.3, 0.66):   # nodes on the stalk
        r.add(torus((0, y, 0), 0.13, 0.03), "dark", k=0.03)
    r.carve(rbox((0, -0.4, 0), (1.0, 0.13, 1.0), 0.0), k=0.01)
    c.sculpt("Hips", "root", r, 0.007, 2600)
    c.balls("Hips", "beads", [((math.cos(a) * 0.4, -0.08, math.sin(a) * 0.4), (0.05, 0.05, 0.05), "glow")
                              for a in (0.9, 2.6, 4.4)], segs=10)

    rd = Sculpt("belly")   # reed blades round the stalk
    for i in range(9):
        a = 2 * math.pi * i / 9 + 0.3
        top = 0.75 + 0.35 * ((i * 5) % 3) / 2
        rd.add(limb((math.cos(a) * 0.22, -0.12, math.sin(a) * 0.22),
                    (math.cos(a) * 0.44, top, math.sin(a) * 0.44), 0.035, 0.008), k=0.01)
    c.sculpt("Hips", "reeds", rd, 0.005, 2000, max_cell=0.012)

    h = Sculpt("main")   # the cattail seed head
    h.add(blob((0, 0.3, 0), (0.2, 0.34, 0.2)))
    for yaw in (0, 60, 120):   # seed rows down the head
        h.paint(rbox((0, 0.36, 0), (0.024, 0.3, 0.3), 0.0, (0, yaw + 30, 0)), "dark")
    h.add(limb((0, -0.08, 0), (0, 0.06, 0), 0.1), "main", k=0.05)
    h.carve(rbox((0, 0.2, -0.19), (0.045, 0.14, 0.08), 0.015), k=0.012, slot="pupil")   # slit mouth
    h.add(limb((0.055, 0.07, -0.18), (0.055, 0.33, -0.18), 0.022), "dark", k=0.012, sym=True)   # lips
    for k in range(3):   # thorny teeth on both lips
        y = 0.11 + k * 0.08
        h.add(tip((0.06, y, -0.18), (0.01, y - 0.01, -0.2), 0.02), "claw", k=0.004, sym=True)
    h.carve(ball((0.11, 0.42, -0.15), 0.06), k=0.01, sym=True)
    h.add(tip((0, 0.58, 0), (0, 0.84, 0), 0.04), "claw", k=0.01)                 # spike on top
    for i in range(6):   # the thorns it throws, bristling round the head
        a = 2 * math.pi * i / 6 + 0.5
        base = (math.cos(a) * 0.15, 0.48, math.sin(a) * 0.15)
        h.add(tip(base, (math.cos(a) * 0.27, 0.56, math.sin(a) * 0.27), 0.025), "claw", k=0.005)
    c.sculpt("Head", "head", h, 0.005, 1800)
    c.balls("Head", "throat", [((0, 0.2, -0.13), (0.05, 0.11, 0.03), "glow")], segs=10)
    c.eyes("Head", 0.058, (0.11, 0.42, -0.15), (0.5, 0.1, -1.0), lid=0.35, lid_slot="main", iris=0.72, segs=12)

    for i in range(2):   # whip-reeds, curling at the tip, thorned
        s = _side(c, f"Arm{i}")
        w = Sculpt("main")   # out from the stalk, then drooping, then curling up at the tip
        pts = [(0, 0, 0), (0.3 * s, -0.08, -0.02), (0.56 * s, -0.36, -0.06), (0.66 * s, -0.56, -0.1), (0.62 * s, -0.66, -0.2)]
        rads = [0.06, 0.05, 0.038, 0.026, 0.014]
        for k in range(4):
            w.add(limb(pts[k], pts[k + 1], rads[k], rads[k + 1]), k=0.02)
        for k in range(3):
            a, b = np.array(pts[k + 1]), np.array(pts[k + 2])
            at = tuple((a + b) * 0.5)
            w.add(tip(at, (at[0] + 0.03 * s, at[1] + 0.06, at[2] - 0.06), 0.02), "claw", k=0.004)
        c.sculpt(f"Arm{i}", "whip", w, 0.005, 700, max_cell=0.012)


def brinecrab_sentinel(c: Creature):
    """Guard brute: a tall barnacled crab on six legs, eyes on stalks over a brow and mouthparts,
    one huge flat crusher claw held up in front like a shield, one small snipping pincer."""
    for i in range(6):   # legs: ground at y = -0.6 from the joint
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("dark")
        g.add(limb((0, 0, 0), (0.34 * s, 0.2, 0), 0.11, 0.095))
        g.add(ball((0.35 * s, 0.2, 0), 0.1), "accent", k=0.03)                       # knee
        g.add(limb((0.35 * s, 0.2, 0), (0.55 * s, -0.5, 0), 0.09, 0.055), k=0.03)
        g.paint(rbox((0.46 * s, -0.12, 0), (0.1, 0.025, 0.1), 0.0, (0, 0, -16 * s)), "accent")
        g.add(tip((0.55 * s, -0.5, 0), (0.58 * s, -0.62, 0), 0.05), "claw", k=0.006)
        c.sculpt(jn, "leg", g, 0.008, 330)

    b = Sculpt("main")   # body (hips at 0.8)
    b.add(blob((0, 0.12, 0.08), (0.78, 0.3, 0.56)))                                  # carapace
    b.add(blob((0, -0.1, 0.05), (0.58, 0.22, 0.5)), "belly", k=0.06)                 # underside
    b.add(blob((0, 0.03, 0.05), (0.78, 0.07, 0.66)), "accent", k=0.03)              # rim
    b.add(blob((0, 0.18, -0.5), (0.42, 0.1, 0.12)), "accent", k=0.05)               # front ridge
    for s in (1.0, -1.0):
        b.paint(rbox((0.32 * s, 0.38, 0.05), (0.022, 0.2, 0.62), 0.0, (0, 0, 28 * s)), "dark")   # grooves
        for k in range(3):   # gill slits glow along the sides
            b.paint(rbox((0.74 * s, -0.02, -0.12 + 0.22 * k), (0.06, 0.022, 0.06), 0.0), "glow")
    b.paint(rbox((0, 0.44, 0.05), (0.02, 0.1, 0.55), 0.0), "dark")                  # centre seam
    for (x, z, r) in ((0.35, 0.25, 0.07), (-0.42, 0.12, 0.06), (0.1, 0.4, 0.05),
                      (0.48, -0.05, 0.05), (-0.3, 0.42, 0.06)):   # barnacles
        y = 0.12 + 0.3 * math.sqrt(max(0.0, 1 - (x / 0.78) ** 2 - ((z - 0.08) / 0.56) ** 2))
        b.add(cyl((x, y - 0.02, z), (x, y + 0.05, z), r, 0.02), "belly", k=0.02)
        b.carve(ball((x, y + 0.07, z), r * 0.5), k=0.01, slot="dark")
    for s in (1.0, -1.0):   # rim spikes at the front corners
        for k in range(3):
            z = -0.42 + k * 0.18
            x = 0.62 + 0.04 * k
            b.add(tip((x * s, 0.04, z), ((x + 0.18) * s, 0.06, z - 0.06), 0.045), "claw", k=0.006)
    c.sculpt("Hips", "body", b, 0.01, 2500)

    h = Sculpt("main")   # head (the face under the carapace's front)
    h.add(blob((0, 0, -0.05), (0.28, 0.16, 0.17)))
    h.add(blob((0, 0.1, -0.08), (0.31, 0.06, 0.13)), "accent", k=0.03)            # brow
    h.add(limb((0.12, 0.08, -0.1), (0.16, 0.42, -0.12), 0.04, 0.032), "dark", k=0.03, sym=True)   # eyestalks
    h.add(blob((0, -0.08, -0.17), (0.15, 0.08, 0.06)), "dark", k=0.03)           # mouth plates
    h.paint(rbox((0, -0.08, -0.23), (0.11, 0.012, 0.03), 0.0), "pupil")          # mouth line
    h.add(tip((0.07, -0.1, -0.2), (0.03, -0.22, -0.28), 0.03), "claw", k=0.006, sym=True)   # mandibles
    h.add(limb((0.12, -0.04, -0.17), (0.24, 0.02, -0.34), 0.012, 0.008), "dark", k=0.01, sym=True)  # feelers
    h.carve(ball((0.16, 0.42, -0.12), 0.058), k=0.012, sym=True)
    c.sculpt("Head", "head", h, 0.006, 1100)
    c.eyes("Head", 0.06, (0.16, 0.42, -0.12), (0.5, 0.05, -1.0), lid=0.35, lid_slot="accent", iris=0.7, segs=10)

    a = Sculpt("main")   # the big claw, held up in front like a shield (Arm0, right)
    a.add(limb((0, 0, 0), (-0.22, 0.06, -0.3), 0.15, 0.14))                         # forearm
    a.add(ball((-0.28, 0.08, -0.36), 0.15), "accent", k=0.05)                       # wrist
    a.add(blob((-0.5, 0.25, -0.5), (0.55, 0.42, 0.17), (0, 0, 8)), "accent", k=0.06)   # crusher palm
    a.add(blob((-0.5, 0.27, -0.58), (0.42, 0.3, 0.09), (0, 0, 8)), "accent", k=0.06)   # its bulge
    a.add(limb((-0.9, 0.5, -0.5), (-0.96, 1.02, -0.53), 0.16, 0.06), "accent", k=0.06)   # fixed finger
    a.add(tip((-0.96, 1.02, -0.53), (-0.9, 1.12, -0.53), 0.06), "accent", k=0.03)
    a.add(limb((-0.16, 0.56, -0.5), (-0.34, 0.98, -0.53), 0.13, 0.05), "accent", k=0.06)  # moving finger
    for k in range(4):   # crushing teeth on the inner edges
        y = 0.62 + k * 0.1
        a.add(tip((-0.86 + 0.0 * k, y, -0.51), (-0.74, y + 0.02, -0.51), 0.035), "claw", k=0.005)
        a.add(tip((-0.25 - 0.04 * k, y, -0.51), (-0.37 - 0.04 * k, y + 0.02, -0.51), 0.03), "claw", k=0.005)
    for y in (0.08, 0.34):   # growth ridges across the plate
        a.paint(rbox((-0.5, y, -0.55), (0.6, 0.04, 0.3), 0.0, (0, 0, 8)), "dark")
    for (x, y, r) in ((-0.75, 0.05, 0.06), (-0.3, 0.3, 0.05), (-0.6, 0.42, 0.045)):   # barnacles
        a.add(blob((x, y, -0.68), (r, r, r * 0.7)), "belly", k=0.02)
    for (x, y) in ((-0.2, -0.05), (-0.95, 0.25)):   # glowing brine pores
        a.paint(ball((x, y, -0.62), 0.04), "glow")
    c.sculpt("Arm0", "claw", a, 0.008, 2200)

    p = Sculpt("main")   # the small pincer (Arm1, left)
    p.add(limb((0, 0, 0), (0, -0.1, -0.3), 0.085, 0.07))
    p.add(blob((0, -0.1, -0.4), (0.1, 0.09, 0.13)), "accent", k=0.04)
    p.add(limb((0.03, -0.06, -0.48), (0.03, -0.05, -0.62), 0.045, 0.02), "accent", k=0.02)
    p.add(tip((0.03, -0.05, -0.62), (0.025, -0.07, -0.69), 0.02), "accent", k=0.01)
    p.add(limb((-0.03, -0.15, -0.48), (-0.02, -0.16, -0.6), 0.035, 0.016), "accent", k=0.02)
    c.sculpt("Arm1", "pincer", p, 0.006, 600)


def gullrake(c: Creature):
    """Swarm flyer: a lean raptor-gull, pale with a dark cap and wingtips, a long hooked bill,
    and three long raking talons on each foot hung forward to strike."""
    b = Sculpt("main")   # body (hips at 0.55)
    b.add(blob((0, 0, 0), (0.17, 0.15, 0.3)))
    b.add(limb((0, 0.03, -0.2), (0, 0.08, -0.3), 0.09, 0.08), k=0.06)                # neck
    b.paint(blob((0, -0.07, -0.08), (0.14, 0.1, 0.24)), "belly")
    c.sculpt("Hips", "body", b, 0.006, 850)

    for i in range(2):   # rake feet
        s = _side(c, f"Arm{i}")
        f = Sculpt("accent")
        f.add(limb((0, 0.02, 0), (0, -0.12, -0.02), 0.03, 0.022))
        f.add(ball((0, -0.13, -0.03), 0.03), k=0.015)
        for k in range(3):
            f.add(tip((0, -0.13, -0.04), ((k - 1) * 0.05 * s, -0.2, -0.2), 0.02), "claw", k=0.004)
        f.add(tip((0, -0.13, -0.01), (0, -0.2, 0.06), 0.016), "claw", k=0.004)        # hind talon
        c.sculpt(f"Arm{i}", "foot", f, 0.004, 260)

    h = Sculpt("main")   # head
    h.add(blob((0, 0, -0.03), (0.11, 0.1, 0.12)))
    h.paint(blob((0, 0.07, -0.01), (0.12, 0.06, 0.11)), "dark")                      # cap
    h.add(limb((0, 0.0, -0.11), (0, -0.01, -0.3), 0.035, 0.02), "accent", k=0.02)  # upper bill
    h.add(tip((0, -0.01, -0.3), (0, -0.06, -0.33), 0.02), "accent", k=0.01)        # hook
    h.add(limb((0, -0.035, -0.11), (0, -0.04, -0.24), 0.022, 0.01), "dark", k=0.01) # lower bill
    h.paint(rbox((0, -0.024, -0.16), (0.04, 0.006, 0.06), 0.0), "pupil")            # gape line
    h.carve(ball((0.07, 0.02, -0.11), 0.031), k=0.008, sym=True)
    c.sculpt("Head", "head", h, 0.005, 700)
    c.eyes("Head", 0.03, (0.07, 0.02, -0.11), (0.7, 0.05, -0.7), lid=0.0, iris=0.72, segs=8)

    for i in range(2):   # long narrow wings, dark-tipped
        s = _side(c, f"Wing{i}")
        w = Sculpt("main")
        w.add(blob((0.26 * s, 0, 0.03), (0.28, 0.022, 0.14)))
        for k in range(5):   # primaries fanned out and back from the wrist
            yaw = (95.0 - 15.0 * k) * s
            d = np.array((math.sin(math.radians(yaw)), 0.0, math.cos(math.radians(yaw))))
            ln = 0.36 - k * 0.05
            at = np.array((0.46 * s, -0.003 * k, 0.04)) + d * ln * 0.5
            w.add(blob(tuple(at), (0.05, ln / 2, 0.012), (90, yaw, 0)), "dark" if k < 2 else "main", k=0.012)
        c.sculpt(f"Wing{i}", "wing", w, 0.005, 650, max_cell=0.008)

    t = Sculpt("main")   # forked tail
    t.add(blob((0, 0, 0.1), (0.08, 0.014, 0.12)))
    t.add(blob((0.05, 0, 0.22), (0.03, 0.012, 0.08), (0, 15, 0)), "dark", k=0.02, sym=True)
    c.sculpt("Tail0", "tail", t, 0.004, 300, max_cell=0.007)


def sentry(c: Creature):
    """Region 3's rooted security turret (step 221): a bolted base, a column, a turret head with a
    hood and one amber lens slit; the right arm a long cannon, the left a sensor mast with a dish.
    Rear armour block (its plated front is the lens side; the back is soft)."""
    b = Sculpt("dark")   # base and column (hips at 0.35)
    b.add(cyl((0, -0.37, 0), (0, -0.23, 0), 0.55, 0.03))                              # bolted base plate
    b.add(cyl((0, -0.23, 0), (0, -0.05, 0), 0.38, 0.03), "main", k=0.02)              # pedestal
    b.add(cyl((0, -0.05, 0), (0, 0.72, 0), 0.18, 0.02), k=0.02)                       # column (under the head)
    b.add(rbox((0, 0.2, 0.2), (0.23, 0.25, 0.2), 0.03), "main", k=0.02)               # rear armour block
    b.paint(rbox((0, -0.14, 0), (0.39, 0.03, 0.39), 0.0), "accent")                  # warning band
    for k in range(6):   # base bolts
        a = math.tau * k / 6.0
        b.add(cyl((0.46 * math.cos(a), -0.23, 0.46 * math.sin(a)), (0.46 * math.cos(a), -0.2, 0.46 * math.sin(a)), 0.035, 0.01), "metal", k=0.01)
    b.paint(rbox((0, 0.3, 0.41), (0.12, 0.03, 0.01), 0.0), "glow")                   # a status light
    c.sculpt("Hips", "body", b, 0.01, 1800)

    h = Sculpt("main")   # turret head (joint at hips + 0.7)
    h.add(rbox((0, 0.1, 0), (0.31, 0.21, 0.31), 0.04))                                # housing
    h.add(rbox((0, 0.34, -0.04), (0.33, 0.05, 0.25), 0.02), "accent", k=0.02)         # roof plate
    h.add(rbox((0, 0.08, -0.34), (0.25, 0.1, 0.1), 0.02), "dark", k=0.02)             # lens hood
    h.add(rbox((0.38, 0.08, -0.04), (0.05, 0.17, 0.25), 0.02), "dark", k=0.02, sym=True)   # cheek plates
    h.add(cyl((0.22, 0.3, 0.1), (0.22, 0.74, 0.1), 0.025, 0.005), "metal", k=0.01)    # antenna
    h.paint(rbox((0, 0.08, -0.45), (0.18, 0.035, 0.03), 0.0), "glow")                 # the amber lens slit
    h.paint(rbox((0, 0.18, -0.31), (0.29, 0.012, 0.01), 0.0), "accent")               # hood stripe
    for k in range(3):   # vents on the roof
        h.carve(rbox((-0.14 + 0.14 * k, 0.39, 0.0), (0.04, 0.02, 0.12), 0.0), k=0.005, slot="dark")
    c.sculpt("Head", "head", h, 0.008, 2000)

    a = Sculpt("dark")   # the cannon (Arm0, right)
    a.add(rbox((0.05, 0, -0.1), (0.11, 0.13, 0.25), 0.02))
    a.add(cyl((0.05, 0, -0.25), (0.05, 0, -1.1), 0.055, 0.01), "metal", k=0.02)       # barrel
    a.add(cyl((0.05, 0, -1.0), (0.05, 0, -1.16), 0.085, 0.01), "accent", k=0.02)      # muzzle
    a.paint(rbox((0.05, 0.0, -0.6), (0.06, 0.06, 0.02), 0.0), "accent")               # barrel band
    a.paint(rbox((0.05, 0.0, -1.17), (0.03, 0.03, 0.01), 0.0), "glow")                # muzzle glow
    c.sculpt("Arm0", "cannon", a, 0.008, 1500)

    m = Sculpt("metal")   # the sensor mast (Arm1, left)
    m.add(cyl((0, 0, 0), (0, 0.6, 0), 0.035, 0.005))
    m.add(blob((0, 0.62, 0), (0.15, 0.05, 0.15), (20, 0, 0)), "accent", k=0.02)       # dish
    m.add(ball((0, 0.64, -0.03), 0.03), "glow", k=0.01)                               # feed horn
    c.sculpt("Arm1", "mast", m, 0.006, 800)


def overseer(c: Creature):
    """Region 3's commander drone (step 225): a hovering pod over a thruster ring and cone, side armour
    plates, a long antenna, a dark visor with one amber slit; the right arm a command baton, the left
    a relay dish. Hips at 0.9, the head joint 0.15 above."""
    b = Sculpt("main")   # pod and thruster
    b.add(blob((0, 0, 0), (0.4, 0.34, 0.4)), k=0.05)
    b.add(torus((0, -0.24, 0), 0.42, 0.04), "dark", k=0.02)                           # thruster ring
    b.add(tip((0, -0.3, 0), (0, -0.64, 0), 0.22), "metal", k=0.02)                    # thruster cone
    b.add(cyl((0, 0.31, 0), (0, 0.36, 0), 0.3, 0.01), "accent", k=0.02)               # top plate
    b.add(blob((0.38, 0, 0), (0.06, 0.24, 0.26)), "accent", k=0.02, sym=True)         # side plates
    c.sculpt("Hips", "pod", b, 0.008, 3000)
    an = Sculpt("metal")
    an.add(cyl((0.2, 0.34, 0), (0.2, 0.86, 0), 0.025, 0.006))                         # antenna
    c.sculpt("Hips", "antenna", an, 0.004, 400)
    g = Sculpt("glow")
    g.add(ball((0.2, 0.9, 0), 0.05))                                                  # antenna light
    g.add(ball((0, -0.66, 0), 0.07))                                                  # thruster glow
    g.add(rbox((0, 0.12, -0.39), (0.08, 0.012, 0.01), 0.004))                         # status strip
    c.sculpt("Hips", "lights", g, 0.005, 400)
    h = Sculpt("dark")   # the visor head (joint at hips + 0.15)
    h.add(blob((0, 0.05, -0.28), (0.23, 0.18, 0.15)), k=0.04)
    c.sculpt("Head", "visor", h, 0.006, 1400)
    e = Sculpt("eye")
    e.add(rbox((0, 0.07, -0.425), (0.17, 0.03, 0.02), 0.008))                          # the amber slit
    c.sculpt("Head", "slit", e, 0.004, 200)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        m = Sculpt("main")
        m.add(limb((0, 0, 0), (0.04 * s, -0.3, -0.1), 0.06, 0.05))
        if s > 0:   # the command baton
            m.add(cyl((0.04, -0.3, -0.1), (0.04, -0.3, -0.7), 0.035, 0.008), "metal", k=0.01)
            m.add(ball((0.04, -0.3, -0.76), 0.06), "glow", k=0.01)
        else:       # the relay dish
            m.add(blob((-0.02, -0.36, -0.18), (0.2, 0.035, 0.2), (70, 0, 0)), "accent", k=0.01)
            m.add(ball((-0.02, -0.36, -0.22), 0.04), "glow", k=0.01)
        c.sculpt(f"Arm{i}", "arm", m, 0.004, 1500)


def guard_drone(c: Creature):
    """The Overseer's Guard Drone (step 225): a grey disc with a gold dome, a thruster and a round
    shield on the right arm. Hips at 0.7."""
    b = Sculpt("main")
    b.add(blob((0, 0, 0), (0.3, 0.1, 0.3)), k=0.04)
    b.add(torus((0, -0.05, 0), 0.32, 0.03), "dark", k=0.02)
    b.add(blob((0, 0.14, 0), (0.2, 0.13, 0.2)), "accent", k=0.04)                     # dome
    b.add(tip((0, -0.1, 0), (0, -0.4, 0), 0.12), "metal", k=0.02)                     # thruster
    c.sculpt("Hips", "disc", b, 0.007, 1700)
    g = Sculpt("glow")
    g.add(ball((0, -0.42, 0), 0.05))
    c.sculpt("Hips", "glow", g, 0.005, 200)
    e = Sculpt("eye")
    e.add(ball((0, 0.12, -0.2), 0.045))                                               # the lens
    c.sculpt("Hips", "lens", e, 0.004, 160)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        m = Sculpt("main")
        m.add(limb((0, 0, 0), (0.02 * s, -0.26, 0), 0.045, 0.04))
        if s > 0:   # the round shield
            m.add(cyl((0.1, -0.2, -0.18), (0.1, -0.2, -0.23), 0.26, 0.01), "accent", k=0.01)
            m.add(torus((0.1, -0.2, -0.205), 0.26, 0.02, (90, 0, 0)), "metal", k=0.01)
            m.add(blob((0.1, -0.2, -0.25), (0.07, 0.07, 0.03)), "glow", k=0.01)
        c.sculpt(f"Arm{i}", "arm", m, 0.005, 700 if s > 0 else 350)


def repair_drone(c: Creature):
    """The Overseer's Repair Drone (step 225): a green-grey sphere with a glowing cross, a rotor ring
    and a repair wand on the right arm. Hips at 0.7."""
    b = Sculpt("main")
    b.add(blob((0, 0, 0), (0.28, 0.26, 0.28)), k=0.05)
    b.add(torus((0, 0.34, 0), 0.31, 0.03), "metal", k=0.01)                          # rotor ring
    b.add(cyl((0, 0.24, 0), (0, 0.34, 0), 0.02, 0.005), "dark", k=0.01)
    b.add(tip((0, -0.2, 0), (0, -0.5, 0), 0.11), "dark", k=0.02)
    c.sculpt("Hips", "body", b, 0.005, 2800)
    g = Sculpt("glow")
    g.add(rbox((0, 0.03, -0.27), (0.1, 0.025, 0.012), 0.005))                         # the cross
    g.add(rbox((0, 0.03, -0.27), (0.025, 0.1, 0.012), 0.005))
    g.add(ball((0, -0.52, 0), 0.04))
    c.sculpt("Hips", "cross", g, 0.005, 300)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        m = Sculpt("main")
        m.add(limb((0, 0, 0), (0.02 * s, -0.28, -0.02), 0.045, 0.04))
        if s > 0:   # the wand
            m.add(cyl((0.08, -0.25, -0.22), (0.08, -0.3, -0.5), 0.02, 0.006), "dark", k=0.01)
            m.add(ball((0.08, -0.3, -0.46), 0.06), "glow", k=0.01)
        c.sculpt(f"Arm{i}", "arm", m, 0.004, 1000)


def bulwark(c: Creature):
    """Region 3's loader-mech guard (step 221): a squat armoured biped with a slab shield on the
    right arm, a ram fist on the left, shoulder and chest plates, a low sensor head."""
    for i in range(2):   # legs (ground at y = -0.95 from the joint... feet at -0.86)
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("dark")
        g.add(rbox((0, -0.05, 0), (0.2, 0.25, 0.21), 0.03))                          # thigh
        g.add(rbox((0, -0.55, -0.02), (0.15, 0.25, 0.17), 0.03), "main", k=0.02)     # shin
        g.add(rbox((0, -0.86, -0.12), (0.25, 0.09, 0.35), 0.03), k=0.02)             # foot
        g.add(rbox((0, -0.3, -0.12), (0.17, 0.09, 0.07), 0.02), "accent", k=0.02)    # knee guard
        g.paint(rbox((0, -0.86, -0.3), (0.2, 0.012, 0.02), 0.0), "accent")           # toe stripe
        c.sculpt(jn, "leg", g, 0.01, 1500)

    b = Sculpt("main")   # torso (hips at 1.15)
    b.add(rbox((0, 0.25, 0), (0.575, 0.35, 0.4), 0.05))                               # torso
    b.add(rbox((0, -0.2, 0), (0.45, 0.2, 0.35), 0.04), "dark", k=0.03)                # pelvis block
    b.add(rbox((0, 0.3, -0.45), (0.475, 0.25, 0.1), 0.03), "accent", k=0.02)          # chest plate
    b.add(rbox((0.62, 0.62, 0), (0.25, 0.1, 0.3), 0.03), "accent", k=0.02, sym=True)  # shoulder plates
    b.add(rbox((0, 0.3, 0.5), (0.3, 0.275, 0.15), 0.03), "dark", k=0.02)              # power pack
    b.paint(rbox((0, 0.12, -0.56), (0.35, 0.05, 0.03), 0.0), "glow")                  # vent glow
    for x in (-0.38, 0.38):   # chest bolts
        for y in (0.15, 0.45):
            b.add(ball((x, y, -0.56), 0.03), "metal", k=0.01)
    b.paint(rbox((0, 0.02, -0.46), (0.4, 0.012, 0.01), 0.0), "dark")                  # plate seam
    b.paint(rbox((0, 0.3, 0.66), (0.18, 0.03, 0.01), 0.0), "glow")                   # power pack light
    c.sculpt("Hips", "body", b, 0.01, 3500)

    h = Sculpt("main")   # low sensor head
    h.add(rbox((0, 0.12, 0), (0.25, 0.15, 0.225), 0.04))
    h.add(rbox((0, 0.3, -0.02), (0.27, 0.04, 0.2), 0.02), "accent", k=0.02)           # brow plate
    h.add(rbox((0, 0.12, -0.2), (0.22, 0.07, 0.05), 0.02), "dark", k=0.02)            # visor
    h.paint(rbox((0, 0.14, -0.24), (0.2, 0.035, 0.03), 0.0), "glow")                  # amber optic slit
    c.sculpt("Head", "head", h, 0.008, 1400)

    a = Sculpt("dark")   # the shield (Arm0, right): slab in front of the body
    a.add(rbox((0.0, -0.05, -0.12), (0.1, 0.15, 0.15), 0.02))                        # upper arm
    a.add(rbox((-0.38, 0.2, -0.55), (0.5, 0.675, 0.07), 0.02), "accent", k=0.02)     # slab
    a.add(rbox((-0.38, 0.82, -0.55), (0.45, 0.06, 0.08), 0.02), k=0.02)              # top bar
    a.add(rbox((-0.38, 0.25, -0.65), (0.25, 0.25, 0.03), 0.02), "main", k=0.02)      # inner plate
    for k in range(5):   # hazard stripes along the lower edge
        a.paint(rbox((-0.75 + 0.18 * k, -0.4, -0.63), (0.05, 0.1, 0.01), 0.0, (0, 0, 35)), "dark")
    for (x, y) in ((-0.8, 0.7), (0.04, 0.7), (-0.8, -0.3), (0.04, -0.3)):   # bolts
        a.add(ball((x, y, -0.64), 0.03), "metal", k=0.01)
    c.sculpt("Arm0", "shield", a, 0.01, 2500)

    f = Sculpt("dark")   # the ram fist (Arm1, left)
    f.add(rbox((0, -0.25, -0.05), (0.14, 0.25, 0.14), 0.03))
    f.add(rbox((0, -0.62, -0.1), (0.25, 0.225, 0.25), 0.04), "main", k=0.03)
    f.add(rbox((0, -0.4, -0.1), (0.27, 0.05, 0.27), 0.02), "accent", k=0.02)
    c.sculpt("Arm1", "fist", f, 0.01, 1500)


def specimen_zero(c: Creature):
    """The Crucible's boss (step 247, R3-16): a hunched grafted creature locked in a containment harness mech (the
    game scales it x2.2). Heavy hydraulic mech legs; a cage of alloy ribs and side struts round a swollen creature
    torso with splice seams; a glowing core in its chest behind a collar ring (Hips__core); vent housings on the
    flanks; the emitter array on its shoulders, two banks of three barrels (Hips__array*, hidden when it breaks);
    the creature's head pushed out through a steel collar, lidded eyes, a jaw of fangs; a grafted creature claw for
    the right arm (clamped at the elbow) and a harness ram for the left."""
    for i in range(2):   # mech legs: the joint at (+-0.46, 1.0), feet at -0.9
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("dark")
        g.add(rbox((0, -0.06, 0), (0.22, 0.26, 0.23), 0.04))                                 # thigh frame
        g.add(cyl((0.12 * s, 0.1, -0.16), (0.12 * s, -0.42, -0.2), 0.045, 0.01), "metal", k=0.01)   # hydraulic ram
        g.add(rbox((0, -0.56, -0.02), (0.17, 0.26, 0.19), 0.04), "metal", k=0.02)           # shin
        g.add(rbox((0, -0.32, -0.14), (0.18, 0.1, 0.08), 0.03), "accent", k=0.02)           # knee guard
        g.add(rbox((0, -0.9, -0.12), (0.28, 0.1, 0.39), 0.04), k=0.02)                      # foot
        g.add(rbox((0, -0.86, -0.46), (0.22, 0.07, 0.08), 0.03), "metal", k=0.02)           # toe cap
        g.add(rbox((0, -0.86, 0.24), (0.14, 0.07, 0.07), 0.03), "metal", k=0.02)            # heel spur
        g.carve(rbox((0, -1.1, 0), (0.6, 0.1, 0.8), 0.0), k=0.006)
        c.sculpt(jn, "leg", g, 0.01, 2200)

    b = Sculpt("main")   # the creature's torso (hips at 1.2), hunched forward, swollen
    b.add(blob((0, 0.42, 0.06), (0.5, 0.45, 0.42)))
    b.add(blob((0, 0.62, 0.2), (0.42, 0.3, 0.32)), k=0.1)                                   # the hunch
    b.add(blob((0, 0.3, -0.2), (0.32, 0.3, 0.26)), "belly", k=0.08)                          # pale chest
    for i in range(3):   # splice seams across the flank
        b.paint(rbox((0.0, 0.24 + i * 0.16, 0.38), (0.36, 0.012, 0.02), 0.0, (0, 0, 8 - i * 8)), "glow")
    for j in range(10):   # graft scars and lumps
        a, h = _jit(j, 2) * 6.28, _jit(j, 5)
        b.add(ball((math.cos(a) * 0.42, 0.2 + h * 0.5, 0.1 + math.sin(a) * 0.32), 0.03 + _jit(j, 9) * 0.03), "dark", k=0.02)
    c.sculpt("Hips", "body", b, 0.012, 5000)

    h = Sculpt("metal")   # the harness: pelvis frame, cage ribs, side struts, vent housings, collar ring
    h.add(rbox((0, -0.15, 0), (0.48, 0.2, 0.38), 0.05), "dark")                              # pelvis frame
    for k in range(4):   # cage ribs, open front and back where the body shows
        y = 0.12 + k * 0.2
        h.add(rbox((0.56, y, 0.02), (0.035, 0.035, 0.46), 0.015), sym=True)
        h.add(rbox((0, y, 0.5), (0.5, 0.03, 0.03), 0.012))
    h.add(rbox((0.56, 0.42, 0.02), (0.05, 0.42, 0.05), 0.02), sym=True)                      # side struts
    h.add(rbox((0.58, 0.45, 0.3), (0.07, 0.17, 0.22), 0.03), "accent", sym=True)             # vent housings
    for k in range(3):
        h.paint(rbox((0.655, 0.36 + k * 0.08, 0.3), (0.01, 0.015, 0.18), 0.0), "dark", sym=True)   # vent slats
    h.add(rbox((0, 0.9, 0.1), (0.52, 0.07, 0.4), 0.03), "dark")                              # shoulder yoke
    h.add(rbox((0, 0.45, 0.55), (0.3, 0.3, 0.12), 0.04), "dark")                             # power pack
    h.paint(rbox((0, 0.45, 0.675), (0.16, 0.03, 0.01), 0.0), "glow")
    c.sculpt("Hips", "harness", h, 0.01, 6000)

    cr = Sculpt("glow")   # the core, in its collar ring, in the chest
    cr.add(ball((0, 0.42, -0.44), 0.15))
    cr.add(cyl((0, 0.42, -0.4), (0, 0.42, -0.5), 0.22, 0.02), "accent", k=0.01)
    cr.carve(cyl((0, 0.42, -0.45), (0, 0.42, -0.6), 0.15, 0.0), k=0.005)
    cr.add(ball((0, 0.42, -0.47), 0.13), k=0.01)
    c.sculpt("Hips", "core", cr, 0.006, 1200)

    ar = Sculpt("dark")   # the emitter array: two banks of three barrels on the shoulders
    for s in (1.0, -1.0):
        ar.add(rbox((0.48 * s, 0.98, 0.15), (0.2, 0.1, 0.26), 0.03))
        for j in range(3):
            x = (0.36 + j * 0.12) * s
            ar.add(cyl((x, 1.05, 0.05), (x, 1.22, -0.32), 0.04, 0.01), "metal", k=0.01)
            ar.add(ball((x, 1.23, -0.34), 0.035), "glow", k=0.005)
    c.sculpt("Hips", "array", ar, 0.008, 3000)

    hd = Sculpt("main")   # the creature's head through a steel collar
    hd.add(cyl((0, -0.1, 0.05), (0, 0.02, 0.05), 0.26, 0.02), "metal")                       # collar
    hd.add(blob((0, 0.1, -0.12), (0.21, 0.17, 0.26)), k=0.04)                                # skull
    hd.add(blob((0, 0.2, -0.2), (0.17, 0.06, 0.14)), "dark", k=0.04)                         # heavy brow
    hd.add(blob((0, -0.01, -0.3), (0.16, 0.07, 0.17)), "belly", k=0.04)                      # jaw
    for k in range(5):   # fangs
        x = (k - 2) * 0.055
        hd.add(tip((x, 0.03, -0.42), (x, -0.04, -0.44), 0.02), "claw", k=0.004)
    hd.add(rbox((0, 0.24, 0.04), (0.11, 0.04, 0.12), 0.02), "metal", k=0.01)                 # cranial plate
    hd.add(ball((0, 0.27, 0.0), 0.04), "glow", k=0.005)
    c.sculpt("Head", "head", hd, 0.007, 2500)
    _sz_eyes(c)

    a = Sculpt("main")   # the grafted claw (Arm0, right)
    a.add(ball((0, -0.05, 0), 0.19))
    a.add(limb((0, -0.05, 0), (0.04, -0.62, -0.06), 0.15, 0.12), k=0.05)
    a.add(cyl((0.04, -0.28, -0.04), (0.04, -0.36, -0.05), 0.16, 0.02), "metal", k=0.01)    # elbow clamp
    a.add(blob((0.04, -0.72, -0.1), (0.14, 0.12, 0.14)), k=0.04)                             # hand
    for k in range(3):
        x = 0.04 + (k - 1) * 0.09
        a.add(tip((x, -0.78, -0.16), (x, -1.02, -0.26), 0.04), "claw", k=0.01)
    c.sculpt("Arm0", "claw", a, 0.008, 2500)

    f = Sculpt("dark")   # the harness ram (Arm1, left)
    f.add(rbox((0, -0.26, -0.05), (0.15, 0.26, 0.15), 0.03))
    f.add(rbox((0, -0.66, -0.1), (0.26, 0.24, 0.26), 0.04), "metal", k=0.03)
    f.add(rbox((0, -0.44, -0.1), (0.28, 0.05, 0.28), 0.02), "accent", k=0.02)
    for k in range(4):   # bolts round the ram head
        a2 = k * 1.5708
        f.add(ball((math.cos(a2) * 0.2, -0.66, -0.1 + math.sin(a2) * 0.2), 0.03), "accent", k=0.005)
    c.sculpt("Arm1", "ram", f, 0.01, 1800)


def _sz_eyes(c: Creature):
    """Small, lidded, glowing eyes under the brow (the creature looks out of the harness, not up)."""
    e = Sculpt("eye")
    for s in (1.0, -1.0):
        e.add(ball((0.12 * s, 0.15, -0.33), 0.04))
        e.add(rbox((0.12 * s, 0.19, -0.33), (0.05, 0.015, 0.045), 0.01, (0, 0, -12 * s)), "dark", k=0.005)
    c.sculpt("Head", "eyes", e, 0.004, 500)


def custodian(c: Creature):
    """The Custodian (step 249, R3-15b): the Bulwark's loader-mech frame (the game scales it x2) with a glowing
    sweeper emitter ring on the chest, a back heat-sink vent panel with louvres and a sensor mast."""
    bulwark(c)
    t = Sculpt("dark")
    t.add(cyl((0, 0.3, -0.56), (0, 0.3, -0.64), 0.27, 0.02), "accent", k=0.01)       # emitter housing
    t.add(cyl((0, 0.3, -0.64), (0, 0.3, -0.68), 0.17, 0.02), "glow", k=0.01)         # the lens
    t.add(rbox((0, 0.3, 0.67), (0.36, 0.26, 0.03), 0.01), "accent", k=0.01)          # vent panel
    for i in range(4):   # louvres
        t.paint(rbox((0, 0.12 + i * 0.12, 0.7), (0.3, 0.025, 0.01), 0.0), "glow")
    t.add(limb((0.3, 0.7, 0.3), (0.3, 1.5, 0.3), 0.04, 0.03), k=0.01)               # mast
    t.add(ball((0.3, 1.52, 0.3), 0.05), "glow", k=0.01)
    c.sculpt("Hips", "gear", t, 0.006, 1500)


def tidepot(c: Creature, urn=True, legs=True, head=True):
    """The mimic: a hermit living in a barnacled amphora. Four jointed crab legs come out of holes
    at the urn's base, two small pincers hang over its lip, and a soft head with stalked eyes, a
    siphon spout and a barnacled lid on top peers out of the urn's mouth.
    `urn` / `legs` / `head` off: an evolved form (Hollowstump) puts its own there."""
    for i in (range(4) if legs else ()):   # legs: ground at y = -0.46 from the joint
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("dark")
        g.add(limb((0, 0, 0), (0.21 * s, 0.1, 0), 0.052, 0.045))
        g.add(ball((0.22 * s, 0.1, 0), 0.05), "accent", k=0.02)                         # knee
        g.add(limb((0.22 * s, 0.1, 0), (0.34 * s, -0.38, 0), 0.042, 0.026), k=0.02)
        g.paint(rbox((0.28 * s, -0.12, 0), (0.07, 0.02, 0.07), 0.0, (0, 0, -14 * s)), "accent")
        g.add(tip((0.34 * s, -0.38, 0), (0.355 * s, -0.47, 0), 0.026), "claw", k=0.005)
        c.sculpt(jn, "leg", g, 0.006, 300)

    if urn:
        _tidepot_urn(c)
    if head:
        _tidepot_head(c)
    for i in range(2):   # the pincers over the lip
        s = _side(c, f"Arm{i}")
        p = Sculpt("main")
        p.add(limb((0, 0, 0), (0.02 * s, -0.15, -0.17), 0.04, 0.034))
        p.add(blob((0.02 * s, -0.18, -0.22), (0.07, 0.06, 0.1)), "accent", k=0.03)
        p.add(limb((0.04 * s, -0.15, -0.3), (0.04 * s, -0.15, -0.38), 0.03, 0.012), "accent", k=0.015)
        p.add(tip((0.04 * s, -0.15, -0.38), (0.04 * s, -0.17, -0.42), 0.012), "accent", k=0.006)
        p.add(limb((0.0, -0.21, -0.3), (0.0, -0.21, -0.36), 0.022, 0.01), "accent", k=0.012)
        c.sculpt(f"Arm{i}", "pincer", p, 0.005, 420)


def _tidepot_urn(c: Creature):
    b = Sculpt("main")   # the urn (hips at 0.5)
    b.add(blob((0, 0.3, 0), (0.4, 0.39, 0.4)))                                       # belly
    b.add(blob((0, 0.58, 0), (0.27, 0.12, 0.27)), k=0.08)                            # shoulder
    b.add(cyl((0, 0.55, 0), (0, 0.8, 0), 0.17, 0.03), k=0.06)                        # neck
    b.add(torus((0, 0.81, 0), 0.19, 0.045), "accent", k=0.03)                        # lip
    b.add(cyl((0, -0.13, 0), (0, 0.0, 0), 0.21, 0.03), "dark", k=0.05)              # foot
    b.carve(cyl((0, 0.68, 0), (0, 0.95, 0), 0.13, 0.03), k=0.02, slot="dark")       # the mouth
    for y, hw in ((0.44, 0.38), (0.14, 0.4)):                                        # painted bands
        b.paint(rbox((0, y, 0), (hw + 0.05, 0.024, hw + 0.05), 0.0), "dark" if y > 0.3 else "accent")
    for k in range(8):   # a ring of painted dots between the bands
        a = math.radians(k * 45 + 10)
        b.paint(ball((0.405 * math.sin(a), 0.29, 0.405 * math.cos(a)), 0.035), "accent")
    for x, z in ((0.24, -0.18), (-0.24, -0.18), (0.24, 0.18), (-0.24, 0.18)):      # leg holes
        b.carve(ball((x, -0.04, z), 0.08), k=0.02, slot="dark")
    for (yaw, y, r) in ((40, 0.2, 0.06), (130, 0.36, 0.05), (200, 0.12, 0.065), (290, 0.4, 0.05),
                        (340, 0.05, 0.045), (95, 0.0, 0.05), (250, 0.25, 0.04)):   # barnacles
        a = math.radians(yaw)
        rr = 0.4 * math.sqrt(max(0.0, 1 - ((y - 0.3) / 0.39) ** 2))
        n = np.array((math.sin(a), 0.0, math.cos(a)))
        at = np.array((0.0, y, 0.0)) + n * rr
        b.add(cyl(tuple(at - n * 0.02), tuple(at + n * 0.05), r, 0.02), "belly", k=0.02)
        b.carve(ball(tuple(at + n * 0.07), r * 0.5), k=0.01, slot="dark")
    c.sculpt("Hips", "urn", b, 0.008, 2600)

    w = Sculpt("accent")   # weed draped over the lip and down the side
    for (yaw, ln) in ((60, 0.42), (75, 0.3), (215, 0.36)):
        a = math.radians(yaw)
        n = np.array((math.sin(a), 0.0, math.cos(a)))
        top = np.array((0.0, 0.82, 0.0)) + n * 0.22
        mid = np.array((0.0, 0.6, 0.0)) + n * 0.33
        low = np.array((0.0, 0.82 - ln - 0.2, 0.0)) + n * 0.42
        w.add(limb(tuple(top), tuple(mid), 0.022, 0.02))
        w.add(limb(tuple(mid), tuple(low), 0.02, 0.008), k=0.01)
    c.sculpt("Hips", "weed", w, 0.005, 500, max_cell=0.008)


def _tidepot_head(c: Creature):
    h = Sculpt("belly")   # the hermit's head in the urn's mouth
    h.add(blob((0, 0.05, -0.06), (0.14, 0.11, 0.13)))
    h.add(blob((0, 0.19, 0.02), (0.19, 0.035, 0.19), (-15, 0, 0)), "accent", k=0.03)   # lid
    for (x, z) in ((0.08, 0.05), (-0.09, 0.0), (0.0, 0.12)):                            # its barnacles
        h.add(cyl((x, 0.2, z), (x, 0.25, z), 0.032, 0.012), "main", k=0.012)
        h.carve(ball((x, 0.265, z), 0.016), k=0.006, slot="dark")
    h.add(limb((0, 0.0, -0.12), (0, -0.03, -0.33), 0.055, 0.042), "dark", k=0.03)      # siphon spout
    h.carve(ball((0, -0.03, -0.35), 0.03), k=0.008, slot="pupil")
    h.add(limb((0.06, 0.1, -0.1), (0.1, 0.28, -0.14), 0.026, 0.02), "dark", k=0.02, sym=True)   # eyestalks
    h.paint(rbox((0, -0.02, -0.17), (0.07, 0.01, 0.03), 0.0), "pupil")                 # mouth line
    h.carve(ball((0.1, 0.3, -0.14), 0.045), k=0.01, sym=True)
    c.sculpt("Head", "head", h, 0.005, 1000)
    c.eyes("Head", 0.045, (0.1, 0.3, -0.14), (0.5, 0.0, -1.0), lid=0.3, lid_slot="accent", iris=0.7, segs=8)


def bogmarshal(c: Creature):
    """Evolved Warcaller (step 126): the same tall commander's rig, staff and gourd-drum, but
    mud-caked and hunched: a wide bracket-fungus cap with antler-spurs instead of horns, a tattered
    reed cloak hanging down its back, mud crusting its shins and shoulders, a bundle of glowing
    spore pods on the staff instead of the pennant and a spore sac swelling on its back."""
    warcaller(c, horns=False, pennant=False)
    cap = Sculpt("accent")   # a bracket-fungus cap over the head (head origin at the neck pivot)
    cap.add(blob((0, 0.3, 0.0), (0.27, 0.07, 0.25), (-6, 0, 0)))
    cap.add(blob((0, 0.34, 0.02), (0.16, 0.06, 0.14)), k=0.03)
    cap.add(cyl((0, 0.2, 0.0), (0, 0.3, 0.0), 0.1, 0.05), "dark", k=0.02)
    for s in (1.0, -1.0):   # short antler-spurs under the cap's rim
        cap.add(limb((0.14 * s, 0.26, 0.04), (0.3 * s, 0.34, 0.12), 0.03, 0.012), "claw", k=0.015)
        cap.add(tip((0.3 * s, 0.34, 0.12), (0.36 * s, 0.46, 0.14), 0.014), "claw", k=0.005)
    for k in range(5):
        a = math.radians(k * 72 + 10)
        cap.paint(ball((0.17 * math.sin(a), 0.345, 0.15 * math.cos(a)), 0.02), "glow")   # glowing pocks
    c.sculpt("Head", "cap", cap, 0.006, 650)
    cl = Sculpt("dark")   # the tattered reed cloak: long slabs hanging from the shoulders (hips at 1.06)
    for k, x in enumerate((-0.3, -0.15, 0.0, 0.15, 0.3)):
        ln = 0.78 - 0.1 * abs(k - 2) + 0.05 * (k % 2)
        cl.add(limb((x, 0.8, 0.2), (x * 1.15, 0.8 - ln, 0.3), 0.045, 0.012), k=0.02)
        cl.add(tip((x * 1.15, 0.8 - ln, 0.3), (x * 1.2, 0.8 - ln - 0.12, 0.31), 0.012), "accent", k=0.005)
    cl.add(limb((0.34, 0.84, 0.1), (-0.34, 0.84, 0.1), 0.06), k=0.04)
    c.sculpt("Hips", "cloak", cl, 0.006, 650, max_cell=0.012)
    sac = Sculpt("glow")   # a swelling spore sac on the shoulder blades
    sac.add(blob((0.08, 0.66, 0.26), (0.1, 0.12, 0.09)))
    sac.add(blob((-0.1, 0.56, 0.25), (0.07, 0.08, 0.07)))
    c.sculpt("Hips", "sac", sac, 0.006, 250)
    mud = Sculpt("belly")   # mud crusting the shoulders and ribs
    for s in (1.0, -1.0):
        mud.add(blob((0.3 * s, 0.9, 0.0), (0.14, 0.05, 0.16), (0, 0, -20 * s)), k=0.04)
    mud.add(blob((0, 0.3, -0.19), (0.15, 0.1, 0.05)), k=0.04)
    c.sculpt("Hips", "mud", mud, 0.007, 350)
    for i in range(2):   # mud up the shins
        m = Sculpt("belly")
        m.add(limb((0, -0.62, 0.0), (0, -0.96, 0.02), 0.095, 0.1), k=0.05)
        m.add(blob((0, -0.98, -0.06), (0.12, 0.05, 0.17)), k=0.04)
        c.sculpt(f"Leg{i}", "mud", m, 0.007, 200)
    for i in range(2):
        s = _side(c, f"Arm{i}")
        if s > 0:   # spore pods hung on the staff where the pennant was
            pd = Sculpt("glow")
            for j, (x, y) in enumerate(((0.12, 0.6), (0.2, 0.46), (0.08, 0.38))):
                pd.add(blob((x, y, -0.17), (0.07, 0.085, 0.07)))
                pd.add(limb((0.0, 0.64, -0.17), (x, y + 0.08, -0.17), 0.01, 0.008), "dark", k=0.006)
            c.sculpt(f"Arm{i}", "pods", pd, 0.006, 300)


def hollowstump(c: Creature):
    """Evolved Tidepot (step 125): the same hermit's rig and pincers, but the urn is a hollow,
    rotten stump (bark grooves, a ring-cut rim, a fungus shelf, moss), the crab legs are twisted
    roots, and a pale grub with a hooded brow and a wide spitting mouth peers out of the hollow."""
    tidepot(c, urn=False, legs=False, head=False)
    for i in range(4):   # root legs: gnarled, knotted, splaying to root tips (ground y = -0.46)
        jn = f"Leg{i}"
        s = _side(c, jn)
        g = Sculpt("main")
        g.add(limb((0, 0, 0), (0.18 * s, 0.06, 0), 0.07, 0.055))
        g.add(ball((0.19 * s, 0.05, 0), 0.06), "dark", k=0.03)                          # knot
        g.add(limb((0.19 * s, 0.05, 0), (0.3 * s, -0.25, 0.03), 0.05, 0.035), k=0.03)
        g.add(limb((0.3 * s, -0.25, 0.03), (0.38 * s, -0.42, -0.02), 0.035, 0.02), k=0.02)
        g.add(limb((0.3 * s, -0.25, 0.03), (0.22 * s, -0.42, 0.08), 0.022, 0.012), "dark", k=0.015)   # a side root
        g.add(tip((0.38 * s, -0.42, -0.02), (0.4 * s, -0.47, -0.03), 0.02), "claw", k=0.005)
        c.sculpt(jn, "root", g, 0.006, 420)

    b = Sculpt("main")   # the stump (hips at 0.5): a flared trunk, broken and hollow on top
    b.add(cyl((0, -0.1, 0), (0, 0.72, 0), 0.36, 0.06))
    b.add(cyl((0, -0.14, 0), (0, 0.12, 0), 0.44, 0.08), k=0.12)                    # flared base
    for k in range(5):   # buttress roots running down into the ground
        a = math.radians(k * 72 + 20)
        n = np.array((math.sin(a), 0.0, math.cos(a)))
        b.add(limb(tuple(n * 0.3 + np.array((0, 0.25, 0))), tuple(n * 0.52 + np.array((0, -0.12, 0))), 0.08, 0.04), k=0.06)
    for (yaw, h) in ((0, 0.86), (70, 0.78), (150, 0.9), (220, 0.8), (300, 0.84)):  # a jagged broken rim
        a = math.radians(yaw)
        b.add(tip((0.3 * math.sin(a), 0.68, 0.3 * math.cos(a)), (0.3 * math.sin(a), h, 0.3 * math.cos(a)), 0.07), k=0.04)
    b.carve(cyl((0, 0.45, 0), (0, 1.0, 0), 0.24, 0.04), k=0.03, slot="dark")       # the hollow
    b.paint(cyl((0, 0.66, 0), (0, 0.74, 0), 0.29, 0.0), "belly")                    # pale heartwood ring
    for k in range(12):   # bark grooves: thin dark slabs down the trunk
        a = math.radians(k * 30 + 8)
        b.paint(rbox((0.37 * math.sin(a), 0.3, 0.37 * math.cos(a)), (0.022, 0.36, 0.022), 0.0, (0, k * 30 + 8, 0)), "dark")
    b.add(blob((0.3, 0.42, 0.12), (0.17, 0.035, 0.12), (0, -20, 8)), "accent", k=0.03)   # fungus shelf
    b.add(blob((0.26, 0.3, 0.2), (0.11, 0.03, 0.08), (0, -30, 5)), "accent", k=0.03)
    b.paint(blob((-0.2, 0.55, 0.2), (0.22, 0.12, 0.2)), "accent")                       # moss
    for (yaw, y) in ((200, 0.2), (250, 0.45), (110, 0.15)):   # glowing poison pocks
        a = math.radians(yaw)
        b.paint(ball((0.37 * math.sin(a), y, 0.37 * math.cos(a)), 0.04), "glow")
    c.sculpt("Hips", "stump", b, 0.008, 3000)

    h = Sculpt("belly")   # the grub in the hollow: soft, ringed, a hooded brow, a wide mouth
    h.add(blob((0, 0.05, -0.04), (0.15, 0.13, 0.14)))
    for y in (-0.03, 0.05):
        h.paint(rbox((0, y, -0.04), (0.17, 0.012, 0.17), 0.0), "main")                # rings
    h.add(blob((0, 0.15, -0.06), (0.17, 0.06, 0.13), (-12, 0, 0)), "accent", k=0.03)   # mossy hood
    h.add(blob((0, -0.01, -0.17), (0.08, 0.05, 0.06)), k=0.03)                          # snout
    h.carve(blob((0, -0.02, -0.23), (0.06, 0.025, 0.04)), k=0.01, slot="pupil")         # the mouth
    h.carve(ball((0.08, 0.1, -0.15), 0.04), k=0.01, sym=True)
    c.sculpt("Head", "grub", h, 0.005, 1100)
    c.eyes("Head", 0.04, (0.08, 0.1, -0.15), (0.5, 0.0, -1.0), lid=0.45, lid_slot="accent", iris=0.7, segs=8)


def gloomtoad(c: Creature):
    """Region 2's brute: a squat, warty swamp toad. Broad flat head with a wide mouth and bulging
    eyes on top, a pale throat sac, thick forelegs with splayed hands, big folded hind legs with
    webbed feet, and a few glowing toxin warts along the back."""
    for i in range(2):   # hind legs: ground at y = -0.5
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(blob((0.04 * s, 0.0, 0.0), (0.26, 0.3, 0.36)))                                  # haunch
        g.add(limb((0.1 * s, -0.08, -0.04), (0.16 * s, -0.36, -0.3), 0.12, 0.075), k=0.07)    # folded shin
        g.add(blob((0.16 * s, -0.45, -0.38), (0.15, 0.05, 0.26)), k=0.04)                      # foot
        g.paint(blob((0.16 * s, -0.48, -0.38), (0.12, 0.03, 0.22)), "belly")
        for k in range(3):
            g.add(ball(((0.16 + (k - 1) * 0.1) * s, -0.46, -0.62), 0.045), "dark", k=0.02)     # toe pads
        g.carve(rbox((0, -0.6, 0), (0.6, 0.1, 0.9), 0.0), k=0.008)
        c.sculpt(f"Leg{i}", "leg", g, 0.01, 1500)

    b = Sculpt("main")   # body (hips at 0.62)
    b.add(blob((0, 0.18, 0), (0.7, 0.47, 0.64)))
    b.paint(blob((0, -0.06, -0.16), (0.5, 0.3, 0.45)), "belly")
    for at, r in (((0.4, 0.55, 0.05), 0.075), ((-0.34, 0.52, 0.3), 0.07), ((0.08, 0.62, 0.32), 0.08), ((-0.12, 0.58, -0.16), 0.065)):
        b.add(ball(at, r), "glow", k=0.025)                                                   # toxin warts
    for at in ((0.5, 0.4, -0.2), (-0.46, 0.44, 0.15), (0.3, 0.5, 0.42), (-0.28, 0.5, -0.3), (0.52, 0.2, 0.3)):
        b.add(ball(at, 0.05), "dark", k=0.02)
    c.sculpt("Hips", "body", b, 0.012, 2600)

    h = Sculpt("main")   # head
    h.add(blob((0, 0.0, -0.05), (0.48, 0.25, 0.36)))
    h.paint(blob((0, -0.2, -0.06), (0.4, 0.1, 0.3)), "belly")                                  # throat sac
    h.add(ball((0.28, 0.3, -0.05), 0.12), k=0.05, sym=True)                                    # eye bulges
    h.carve(limb((-0.4, -0.06, -0.36), (0.4, -0.06, -0.36), 0.016), k=0.008, slot="dark")      # the wide mouth
    h.add(ball((0.07, 0.05, -0.38), 0.025), "dark", k=0.01, sym=True)                          # nostrils
    c.sculpt("Head", "head", h, 0.01, 2200)
    c.eyes("Head", 0.085, (0.28, 0.34, -0.12), (0.3, 0.2, -1.0), lid=0.0, iris=0.72, segs=12)

    for i in range(2):   # thick forelegs, splayed hands
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0, -0.52, -0.14), 0.14, 0.1))
        a.add(blob((0, -0.62, -0.2), (0.17, 0.06, 0.22)), k=0.05)
        for k in range(3):
            a.add(ball(((k - 1) * 0.12, -0.63, -0.42), 0.045), "dark", k=0.02)
        c.sculpt(f"Arm{i}", "arm", a, 0.01, 1300)


def dawn_lion(c: Creature):
    """The Sun guard (step 305, R4-09): a tawny, long-bodied lion with a halo mane of gold-white light,
    a pale belly and a sun-tuft on its tail. About 1.6 m at the shoulder."""
    for i in range(2):   # hind legs: a haunch, a long shin, a pale paw
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(blob((0.02 * s, 0.0, 0.0), (0.17, 0.25, 0.22)))
        g.add(limb((0.03 * s, -0.12, -0.02), (0.04 * s, -0.56, -0.12), 0.09, 0.06), k=0.05)
        g.add(blob((0.04 * s, -0.62, -0.14), (0.1, 0.05, 0.15)), "belly", k=0.04)
        c.sculpt(f"Leg{i}", "leg", g, 0.01, 1500)
    b = Sculpt("main")   # body
    b.add(blob((0, 0.05, -0.1), (0.39, 0.35, 0.75)))
    b.paint(blob((0, -0.14, -0.12), (0.3, 0.2, 0.55)), "belly")
    b.add(ball((0, 0.12, -0.7), 0.075), "glow", k=0.03)                                       # the sun seal
    c.sculpt("Hips", "body", b, 0.012, 3000)
    h = Sculpt("main")   # head
    h.add(blob((0, 0, 0), (0.26, 0.22, 0.26)))
    h.add(blob((0, -0.1, -0.26), (0.15, 0.1, 0.14)), "belly", k=0.04)                         # muzzle
    h.add(ball((0, -0.04, -0.4), 0.035), "dark", k=0.015)                                      # nose
    h.add(ball((0.19, 0.24, 0.0), 0.06), k=0.03, sym=True)                                     # ears
    c.sculpt("Head", "head", h, 0.008, 2400)
    c.eyes("Head", 0.05, (0.14, 0.07, -0.22), (0.3, 0.0, -1.0), lid=0.0, iris=0.72, segs=12)
    m = Sculpt("glow")   # the mane: a halo of light with a warm inner ruff
    m.add(blob((0, 0.0, 0.2), (0.48, 0.45, 0.25)))
    m.paint(blob((0, 0.0, 0.26), (0.37, 0.35, 0.2)), "accent")
    for k in range(8):
        a = math.radians(45 * k)
        m.add(tip((math.sin(a) * 0.42, math.cos(a) * 0.4, 0.2), (math.sin(a) * 0.62, math.cos(a) * 0.6, 0.3), 0.05), k=0.02)
    c.sculpt("Head", "mane", m, 0.01, 2600)
    for i in range(2):   # forelegs with raking claws
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0.0, 0), (0, -0.6, -0.1), 0.1, 0.075))
        a.add(blob((0, -0.62, -0.1), (0.11, 0.06, 0.16)), "belly", k=0.04)
        for k in range(3):
            a.add(tip(((k - 1) * 0.06, -0.64, -0.24), ((k - 1) * 0.06, -0.66, -0.34), 0.02), "claw", k=0.008)
        c.sculpt(f"Arm{i}", "arm", a, 0.01, 1300)
    t = Sculpt("main")   # tail with a sun-tuft
    t.add(limb((0, 0.0, 0.0), (0, 0.18, 0.62), 0.045, 0.035))
    t.add(blob((0, 0.3, 0.66), (0.1, 0.1, 0.15)), "glow", k=0.05)
    c.sculpt("Tail0", "tail", t, 0.008, 700)


def tidemoth(c: Creature):
    """The Moon guard (step 305, R4-09): a silver-violet moth, furred, with four-lobed wings and a pale
    ring-eye on each (the gravity ring it pulses), feathered antennae. Hovers about 1.9 m up."""
    b = Sculpt("main")   # furred body
    b.add(blob((0, 0, 0), (0.23, 0.2, 0.35)))
    b.paint(blob((0, -0.06, -0.08), (0.17, 0.15, 0.25)), "belly")
    c.sculpt("Hips", "body", b, 0.008, 2200)
    c.balls("Hips", "core", [((0, 0.0, -0.3), (0.08, 0.08, 0.05), "glow")], segs=10)
    h = Sculpt("main")   # head
    h.add(blob((0, 0, 0), (0.15, 0.13, 0.14)))
    for sd in (1.0, -1.0):   # feathered antennae
        h.add(limb((0.08 * sd, 0.12, -0.08), (0.2 * sd, 0.4, -0.16), 0.014, 0.008), "dark", k=0.01)
        for k in range(3):
            h.add(tip((0.15 * sd, 0.26 + 0.04 * k, -0.1), (0.26 * sd, 0.3 + 0.05 * k, -0.12), 0.01), "accent", k=0.005)
    c.sculpt("Head", "head", h, 0.006, 1200)
    c.eyes("Head", 0.06, (0.1, 0.03, -0.12), (0.4, 0.0, -1.0), lid=0.0, iris=0.72, segs=10)
    for i in range(2):   # four-lobed wings with a ring-eye on each
        s = _side(c, f"Wing{i}")
        w = Sculpt("accent")
        w.add(blob((0.5 * s, 0.0, -0.12), (0.45, 0.025, 0.31)))
        w.add(blob((0.42 * s, -0.01, 0.38), (0.35, 0.02, 0.25)), "main", k=0.04)
        w.paint(torus((0.62 * s, 0.03, -0.12), 0.1, 0.02, (0, 0, 0)), "glow")
        w.paint(ball((0.62 * s, 0.03, -0.12), 0.05), "dark")
        c.sculpt(f"Wing{i}", "wing", w, 0.006, 2000, max_cell=0.01)
    t = Sculpt("main")   # abdomen tip
    t.add(blob((0, 0, 0.16), (0.09, 0.07, 0.17)))
    c.sculpt("Tail0", "tail", t, 0.006, 500)


def starstag(c: Creature):
    """The Star guard (step 305, R4-09): a tall, slender blue-grey stag with white star points on its
    flank and branching antlers that end in glowing star nodes."""
    for i in range(2):   # hind legs
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(blob((0, 0, 0), (0.12, 0.25, 0.17)))
        g.add(limb((0.02 * s, -0.2, -0.02), (0.02 * s, -0.9, -0.1), 0.055, 0.035), k=0.04)
        g.add(blob((0.02 * s, -0.92, -0.1), (0.05, 0.04, 0.08)), "dark", k=0.02)
        c.sculpt(f"Leg{i}", "leg", g, 0.01, 1400)
    b = Sculpt("main")   # body
    b.add(blob((0, 0.05, -0.05), (0.31, 0.3, 0.65)))
    b.paint(blob((0, -0.12, -0.08), (0.22, 0.17, 0.45)), "belly")
    b.add(limb((0, 0.2, -0.45), (0, 0.55, -0.78), 0.12, 0.09), k=0.06)                        # the neck
    for at in ((0.28, 0.2, -0.3), (-0.26, 0.24, 0.1), (0.2, 0.3, 0.3), (-0.12, 0.3, -0.4), (0.3, 0.05, 0.4)):
        b.add(ball(at, 0.035), "glow", k=0.015)                                                # star points
    c.sculpt("Hips", "body", b, 0.012, 3000)
    h = Sculpt("main")   # head
    h.add(blob((0, 0, 0), (0.15, 0.14, 0.23)))
    h.add(blob((0, -0.04, -0.26), (0.08, 0.07, 0.1)), "belly", k=0.04)
    h.add(ball((0.13, 0.12, 0.08), 0.05), k=0.03, sym=True)                                    # ears
    c.sculpt("Head", "head", h, 0.008, 2200)
    c.eyes("Head", 0.045, (0.12, 0.05, -0.12), (0.5, 0.0, -1.0), lid=0.0, iris=0.72, segs=10)
    an = Sculpt("accent")   # antlers: a main beam, two tines and a star node at the tips
    for sd in (1.0, -1.0):
        an.add(limb((0.1 * sd, 0.12, 0.06), (0.14 * sd, 0.62, 0.04), 0.022, 0.014), k=0.01)
        an.add(limb((0.14 * sd, 0.4, 0.05), (0.42 * sd, 0.7, 0.0), 0.016, 0.01), k=0.01)
        an.add(limb((0.12 * sd, 0.5, 0.05), (0.06 * sd, 0.88, 0.04), 0.014, 0.009), k=0.01)
        an.add(ball((0.42 * sd, 0.72, 0.0), 0.05), "glow", k=0.02)
        an.add(ball((0.06 * sd, 0.9, 0.04), 0.045), "glow", k=0.02)
    c.sculpt("Head", "antlers", an, 0.006, 1800)
    for i in range(2):   # forelegs
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0, -0.92, -0.06), 0.06, 0.035))
        a.add(blob((0, -0.93, -0.08), (0.05, 0.04, 0.08)), "dark", k=0.02)
        c.sculpt(f"Arm{i}", "arm", a, 0.01, 1200)
    t = Sculpt("belly")
    t.add(blob((0, 0, 0.1), (0.06, 0.06, 0.12)))
    c.sculpt("Tail0", "tail", t, 0.006, 400)


def _jit(i, k=0):
    """A fixed pseudo-random number in [0, 1) (scatter that rebuilds the same every time)."""
    return math.sin(i * 12.9898 + k * 78.233) * 43758.5453 % 1.0


def gloam_matriarch(c: Creature):
    """Blightroot Hollow's boss (steps 156, 162): a colossal toad queen on the Gloomtoad's rig (the
    game scales it x3.0), her own body, about 33k triangles (bosses may use 35k): organic forms over
    primitives, built to read as a boss from the game camera:
    - a crown of knotted rot-bark spires round the back of her skull, thorns and glowing fungal caps;
    - a scowling, knobbed brow over violet eyes, eardrums behind them, cheek pads, a wide lipped maw
      parted on a row of fangs over a heavy lower lip, a sagging pale throat pouch;
    - a moss mantle draped over the shoulders, bark slabs, fungus shelves, hanging roots;
    - a hunched, folded back crusted with warts (some glowing), a thorn ridge, mottled skin, a sagging
      pale belly;
    - the venom sac (Hips__sac*, hidden in game when it bursts): lobed, bumpy, a net of branching veins,
      a clutch of eggs on top (the brood);
    - heavy forelegs with elbow knobs and jointed clawed fingers; huge folded haunches, clawed toes."""
    for i in range(2):   # hind legs: ground at y = -0.5; huge haunches, jointed clawed toes
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(blob((0.05 * s, 0.02, 0.02), (0.3, 0.34, 0.4)))                                  # haunch
        g.add(blob((0.14 * s, -0.06, 0.16), (0.16, 0.2, 0.2)), k=0.1)                          # the thigh's fold
        g.add(limb((0.1 * s, -0.08, -0.04), (0.17 * s, -0.36, -0.3), 0.14, 0.085), k=0.07)    # folded shin
        g.add(limb((0.2 * s, -0.14, -0.12), (0.2 * s, -0.36, -0.32), 0.035, 0.025), k=0.03)   # tendon
        g.add(blob((0.17 * s, -0.45, -0.38), (0.16, 0.055, 0.22)), k=0.04)                     # foot
        g.paint(blob((0.17 * s, -0.49, -0.4), (0.14, 0.03, 0.24)), "belly")
        for j in range(9):   # warts scattered over the haunch
            a, h = _jit(j, i) * 2.4 - 0.4, _jit(j, 7 + i)
            at = ((0.05 + math.cos(a) * 0.29) * s, -0.15 + h * 0.4, 0.02 + math.sin(a) * 0.36)
            g.add(ball(at, 0.025 + _jit(j, 3) * 0.03), "dark" if j % 3 else "main", k=0.015)
        for k in range(3):
            x = (0.17 + (k - 1) * 0.1) * s
            g.add(limb((0.17 * s, -0.46, -0.46), (x, -0.47, -0.62), 0.04, 0.03), k=0.03)       # toe
            g.add(ball((x, -0.46, -0.64), 0.042), "dark", k=0.015)                              # toe pad
            g.add(tip((x, -0.46, -0.66), (x + (k - 1) * 0.03 * s, -0.48, -0.8), 0.033), "claw")
        g.carve(rbox((0, -0.6, 0), (0.6, 0.1, 0.9), 0.0), k=0.008)
        c.sculpt(f"Leg{i}", "leg", g, 0.008, 2000)

    b = Sculpt("main")   # body (hips at 0.62): hunched, folded, sagging
    b.add(blob((0, 0.2, 0.02), (0.76, 0.5, 0.68)))
    b.add(blob((0, 0.42, -0.28), (0.6, 0.32, 0.4)), k=0.12)                                   # hunched shoulders
    b.add(blob((0, -0.12, -0.08), (0.6, 0.3, 0.5)), "belly", k=0.12)                          # sagging belly
    for sx in (1, -1):
        b.add(blob((0.6 * sx, 0.08, 0.06), (0.2, 0.16, 0.42), (0, 0, 20 * sx)), k=0.1)        # flank roll
        b.add(limb((0.5 * sx, 0.1, -0.4), (0.62 * sx, 0.12, 0.48), 0.04, 0.03), k=0.05)        # skin fold
    b.add(limb((0, 0.62, -0.4), (0, 0.6, 0.0), 0.06, 0.05), k=0.08)                            # spine ridge
    b.paint(blob((0, -0.14, -0.16), (0.52, 0.28, 0.46)), "belly")
    for j in range(12):   # mottling
        a, h = _jit(j, 1) * math.tau, _jit(j, 2)
        at = (math.cos(a) * (0.5 + h * 0.2), 0.12 + h * 0.4, math.sin(a) * (0.45 + h * 0.2))
        b.paint(ball(at, 0.08 + _jit(j, 4) * 0.08), "dark")
    for j in range(30):   # warts: a crust over the back, every fifth one glowing
        a, h = _jit(j, 5) * math.tau, _jit(j, 6)
        at = (math.cos(a) * (0.62 - h * 0.3), 0.18 + h * 0.46, math.sin(a) * (0.58 - h * 0.3))
        b.add(ball(at, 0.028 + _jit(j, 8) * 0.04), "glow" if j % 5 == 0 else "main", k=0.02)
    for k in range(6):   # a ridge of thorns down the spine, ahead of the sac and behind it
        z = (-0.42, -0.3, -0.18, 0.62, 0.72, 0.8)[k]
        y = 0.62 - (0.06 if k < 3 else 0.32) - abs(z) * 0.05
        b.add(tip((0, y, z), (0, y + 0.22 - k % 3 * 0.03, z + 0.06), 0.055), "claw")
    c.sculpt("Hips", "body", b, 0.008, 4600)

    m = Sculpt("dark")   # the moss mantle: lumpy moss over the shoulders, bark slabs, fungus shelves
    m.add(blob((0, 0.6, -0.34), (0.58, 0.11, 0.28)))
    for sx in (1, -1):
        for at, rr in (((0.5, 0.52, -0.38), (0.2, 0.13, 0.2)), ((0.62, 0.36, -0.2), (0.14, 0.16, 0.18)),
                       ((0.36, 0.62, -0.18), (0.16, 0.09, 0.16)), ((0.66, 0.26, -0.38), (0.09, 0.14, 0.1)),
                       ((0.24, 0.66, -0.44), (0.12, 0.07, 0.12))):
            m.add(blob((at[0] * sx, at[1], at[2]), rr), k=0.07)                                  # moss lumps
        for j in range(5):   # moss tufts
            at = ((0.3 + _jit(j, 11) * 0.36) * sx, 0.5 + _jit(j, 12) * 0.16, -0.5 + _jit(j, 13) * 0.36)
            m.add(ball(at, 0.04 + _jit(j, 14) * 0.03), k=0.03)
        m.add(blob((0.46 * sx, 0.66, -0.42), (0.16, 0.045, 0.13), (0, 25, -30 * sx)), "accent", k=0.02)  # bark slab
        m.add(blob((0.3 * sx, 0.7, -0.22), (0.11, 0.035, 0.1), (0, -20, -15 * sx)), "accent", k=0.02)
        for k in range(4):   # fungus shelves on the flanks
            m.add(blob(((0.72 - k * 0.04) * sx, 0.1 + k * 0.09, 0.04 + k * 0.14), (0.12 - k * 0.012, 0.022, 0.09),
                       (0, 0, 10 * sx)), "belly", k=0.02)
    c.sculpt("Hips", "mantle", m, 0.01, 2800)
    r = Sculpt("dark")   # roots hanging off the mantle's edge, down the flanks; some fork
    for k in range(12):
        a = -1.3 + k * 0.236
        top = (math.sin(a) * 0.68, 0.42 - abs(math.sin(a)) * 0.1, -0.3 - math.cos(a) * 0.28)
        mid = (top[0] * 1.05, top[1] - 0.2 - (k % 3) * 0.05, top[2] - 0.02)
        end = (top[0] * 1.1, mid[1] - 0.18 - _jit(k, 21) * 0.1, top[2] - 0.05)
        r.add(limb(top, mid, 0.04, 0.026))
        r.add(limb(mid, end, 0.026, 0.012), k=0.015)
        if k % 3 == 1:
            r.add(limb(mid, (mid[0] * 1.15, mid[1] - 0.14, mid[2] + 0.06), 0.018, 0.008), k=0.01)
    c.sculpt("Hips", "roots", r, 0.006, 1700, max_cell=0.012)

    v = Sculpt("glow")   # the venom sac: three lobes, bumpy, a net of dark veins, a darker cap
    v.add(blob((0, 0.74, 0.22), (0.5, 0.38, 0.44)))
    v.add(blob((0.26, 0.7, 0.4), (0.24, 0.22, 0.22)), k=0.1)
    v.add(blob((-0.24, 0.72, 0.42), (0.22, 0.2, 0.22)), k=0.1)
    v.add(blob((0, 0.96, 0.28), (0.17, 0.12, 0.15)), k=0.08)
    for j in range(14):   # blisters
        a, h = _jit(j, 31) * math.tau, _jit(j, 32)
        at = (math.cos(a) * 0.42 * (1.0 - h * 0.5), 0.72 + h * 0.3, 0.22 + math.sin(a) * 0.38 * (1.0 - h * 0.5))
        v.add(ball(at, 0.035 + _jit(j, 33) * 0.03), k=0.03)
    def on_sac(phi, th):   # a point on the main lobe's surface (phi from the top), just proud of it
        return (math.sin(phi) * math.sin(th) * 0.5 * 1.01, 0.74 + math.cos(phi) * 0.38 * 1.01,
                0.22 + math.sin(phi) * math.cos(th) * 0.44 * 1.01)
    for a in range(7):   # thin raised veins wandering down from the crown, each with a fork (on the surface)
        t = math.tau * a / 7.0 + _jit(a, 51) * 0.4
        pts = [on_sac(0.32 + j * 0.24, t + math.sin(j * 1.9 + a * 2.3) * 0.22) for j in range(6)]
        for j in range(5):
            v.add(limb(pts[j], pts[j + 1], 0.027 - j * 0.002, 0.025 - j * 0.002), "dark", k=0.014)
        side = 1.0 if a % 2 else -1.0
        fork = [pts[2], on_sac(1.15, t + 0.3 * side), on_sac(1.42, t + 0.55 * side)]
        v.add(limb(fork[0], fork[1], 0.02, 0.018), "dark", k=0.012)
        v.add(limb(fork[1], fork[2], 0.018, 0.016), "dark", k=0.012)
    c.sculpt("Hips", "sac", v, 0.007, 3400)
    eggs = []
    for j in range(9):
        a = j * 2.4
        rr = 0.05 + (j % 3) * 0.06
        eggs.append(((math.sin(a) * rr, 1.06 - rr * 0.25, 0.26 + math.cos(a) * rr), (0.06, 0.052, 0.06), "glow"))
    c.balls("Hips", "sac_eggs", eggs, segs=8)

    h = Sculpt("main")   # head: a broad skull under a scowling brow, cheeks, eardrums, a fanged maw
    h.add(blob((0, 0.0, -0.06), (0.52, 0.26, 0.4)))
    h.add(blob((0, -0.26, -0.0), (0.44, 0.15, 0.32)), "belly", k=0.07)                       # sagging throat pouch
    h.add(blob((0, -0.18, -0.3), (0.4, 0.08, 0.14)), k=0.05)                                   # the heavy lower jaw
    h.add(ball((0.29, 0.29, -0.06), 0.13), k=0.05, sym=True)                                   # eye bulges
    h.add(blob((0.4, 0.02, -0.2), (0.14, 0.12, 0.14)), k=0.06, sym=True)                       # cheek pads
    h.add(limb((0.12, 0.38, -0.2), (0.42, 0.34, -0.12), 0.07, 0.05), "dark", k=0.04, sym=True) # the scowling brow
    for t in (0.2, 0.5, 0.8):                                                                  # brow knobs
        h.add(ball((0.12 + 0.3 * t, 0.42 - 0.04 * t, -0.2 + 0.08 * t), 0.035), "dark", k=0.02, sym=True)
    h.add(blob((0.44, 0.16, 0.08), (0.03, 0.09, 0.09)), "dark", k=0.02, sym=True)              # eardrum
    h.add(limb((0.44, 0.16, 0.08), (0.44, 0.16, 0.08), 0.1), k=0.02, sym=True)                  # its rim
    h.carve(blob((0, -0.08, -0.42), (0.44, 0.055, 0.13)), k=0.02, slot="dark")                # the maw, parted
    h.add(limb((-0.43, -0.01, -0.38), (0.43, -0.01, -0.38), 0.036), k=0.03)                    # upper lip
    h.add(limb((-0.4, -0.15, -0.37), (0.4, -0.15, -0.37), 0.032), k=0.03)                      # lower lip
    h.paint(blob((0, -0.09, -0.44), (0.4, 0.03, 0.05)), "dark")                                # the throat inside
    for j in range(10):   # head warts
        a, hh = _jit(j, 41) * 2.6 - 1.3, _jit(j, 42)
        at = (math.sin(a) * (0.3 + hh * 0.15), 0.12 + hh * 0.12, 0.05 + math.cos(a) * 0.18)
        h.add(ball(at, 0.022 + _jit(j, 43) * 0.025), "dark" if j % 2 else "main", k=0.015)
    h.carve(ball((0.07, 0.07, -0.45), 0.028), k=0.01, slot="dark", sym=True)                  # nostril pits
    for k in range(11):   # fangs from the upper lip, longest at the corners; a few from the lower
        x = (k - 5) * 0.072
        n = 0.08 + abs(k - 5) * 0.012
        h.add(tip((x, -0.04, -0.42 + abs(x) * 0.18), (x * 0.96, -0.04 - n, -0.44 + abs(x) * 0.18), 0.022), "claw")
    for x in (-0.3, -0.12, 0.12, 0.3):
        h.add(tip((x, -0.13, -0.4 + abs(x) * 0.15), (x * 0.95, -0.06, -0.42 + abs(x) * 0.15), 0.02), "claw")
    c.sculpt("Head", "head", h, 0.007, 4200)
    c.eyes("Head", 0.09, (0.29, 0.33, -0.13), (0.3, 0.1, -1.0), lid=0.5, lid_slot="dark", iris=0.68, segs=14)

    k = Sculpt("accent")   # the crown: knotted rot-bark spires fanned round the back of the skull
    k.add(torus((0, 0.22, 0.06), 0.36, 0.07, (-20, 0, 0)))
    for i in range(7):
        a = (i - 3) * 0.36
        base = (math.sin(a) * 0.36, 0.24, 0.08 + math.cos(a) * 0.04)
        top = (math.sin(a) * 0.68, 0.98 - abs(i - 3) * 0.1, 0.3 + math.cos(a) * 0.06)
        knee = (base[0] * 0.4 + top[0] * 0.6 + 0.04 * math.sin(i * 2.0), base[1] * 0.45 + top[1] * 0.55,
                base[2] * 0.4 + top[2] * 0.6 + 0.05)
        k.add(limb(base, knee, 0.085, 0.06), k=0.04)
        k.add(limb(knee, top, 0.06, 0.035), k=0.03)
        k.add(ball(knee, 0.07), k=0.03)                                                        # the knot
        k.add(tip(top, (top[0] * 1.12, top[1] + 0.3, top[2] + 0.04), 0.045), "claw")
        k.add(tip(knee, (knee[0] * 1.35, knee[1] + 0.08, knee[2] + 0.06), 0.022), "claw")      # a side thorn
        if i % 2 == 0:
            mid = tuple(base[j] * 0.45 + top[j] * 0.55 for j in range(3))
            k.add(blob((mid[0] * 1.15, mid[1], mid[2] + 0.02), (0.07, 0.035, 0.06)), "glow", k=0.02)  # fungal caps
            k.add(blob((mid[0] * 1.2, mid[1] + 0.1, mid[2] + 0.04), (0.045, 0.025, 0.04)), "glow", k=0.02)
    c.sculpt("Head", "crown", k, 0.007, 2500)

    for i in range(2):   # heavy forelegs: elbow knob, jointed clawed fingers
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(blob((0, -0.04, 0.0), (0.2, 0.2, 0.2)))                                          # shoulder
        a.add(limb((0, 0, 0), (0, -0.3, -0.02), 0.17, 0.13), k=0.06)                           # upper arm
        a.add(limb((0, -0.3, -0.02), (0, -0.56, -0.16), 0.13, 0.1), k=0.05)                    # forearm
        a.add(ball((0.07 * s, -0.3, 0.06), 0.07), k=0.04)                                      # elbow knob
        a.add(blob((0, -0.63, -0.22), (0.17, 0.06, 0.16)), k=0.05)                             # palm
        for j in range(4):
            a.add(ball((((j % 3) * 0.08 - 0.08) * s, -0.2 - j * 0.1, 0.1 - j * 0.02), 0.03), "dark", k=0.015)
        for j in range(3):
            x = (j - 1) * 0.12
            kn = (x * 0.9, -0.64, -0.36)
            a.add(limb((x * 0.6, -0.63, -0.28), kn, 0.045, 0.04), k=0.03)                       # finger
            a.add(limb(kn, (x, -0.65, -0.45), 0.04, 0.035), k=0.02)
            a.add(ball(kn, 0.045), "dark", k=0.015)                                             # knuckle
            a.add(tip((x, -0.65, -0.47), (x * 1.3, -0.67, -0.63), 0.035), "claw")
        c.sculpt(f"Arm{i}", "arm", a, 0.008, 2000)


def leechling(c: Creature):
    """Region 2's swarm: a small leech-slug, dark and ribbed, pale underneath, a round toothed
    sucker for a mouth and a wriggling two-part tail."""
    b = Sculpt("main")   # body (hips at 0.2)
    b.add(blob((0, 0, 0), (0.15, 0.13, 0.29)))
    b.paint(blob((0, -0.07, -0.02), (0.11, 0.07, 0.22)), "belly")
    for z in (-0.12, 0.0, 0.12):
        b.paint(rbox((0, 0.0, z), (0.16, 0.14, 0.014), 0.0), "dark")                          # ribs
    b.add(ball((0, 0.12, 0.05), 0.04), "glow", k=0.015)
    c.sculpt("Hips", "body", b, 0.006, 1700)

    h = Sculpt("main")   # head and sucker
    h.add(blob((0, 0, -0.04), (0.12, 0.11, 0.1)))
    h.add(torus((0, -0.01, -0.14), 0.065, 0.028, (90, 0, 0)), "dark", k=0.012)
    for k in range(6):
        a = math.tau * k / 6.0
        h.add(tip((math.cos(a) * 0.06, math.sin(a) * 0.06 - 0.01, -0.145),
                  (math.cos(a) * 0.035, math.sin(a) * 0.035 - 0.01, -0.2), 0.014), "claw", k=0.004)
    c.sculpt("Head", "head", h, 0.005, 1100)
    c.eyes("Head", 0.025, (0.07, 0.07, -0.1), (0.6, 0.2, -1.0), iris=0.72, segs=8)

    t = Sculpt("main")   # tail
    t.add(blob((0, 0, 0.12), (0.09, 0.08, 0.15)))
    c.sculpt("Tail0", "tail", t, 0.005, 400)
    t1 = Sculpt("dark")
    t1.add(blob((0, 0, 0.1), (0.05, 0.05, 0.11)))
    c.sculpt("Tail1", "tail", t1, 0.005, 250)


def rootstalker(c: Creature):
    """Region 2's emerger: a hunched tangle of roots on two thick root legs, long raking root arms
    with claw tips, a bark skull with a split jaw and two sickly glowing eye hollows under a heavy
    brow, root tendrils trailing off its back and a glowing heart knot in the chest."""
    for i in range(2):   # root legs: ground at y = -0.62
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(limb((0.0, 0.05, 0.0), (0.02 * s, -0.5, 0.0), 0.13, 0.1))
        g.add(limb((0.0, -0.1, 0.06), (0.05 * s, -0.45, 0.08), 0.06, 0.04), "dark", k=0.04)   # twisting root
        for k in range(3):   # splayed root toes
            a = math.radians(-40.0 + 40.0 * k)
            g.add(limb((0.02 * s, -0.52, 0.0), (math.sin(a) * 0.24 * s, -0.6, -math.cos(a) * 0.24), 0.06, 0.03),
                  "dark", k=0.04)
        g.carve(rbox((0, -0.72, 0), (0.6, 0.1, 0.6), 0.0), k=0.006)
        c.sculpt(f"Leg{i}", "leg", g, 0.01, 1300)

    b = Sculpt("main")   # hunched trunk (hips at 0.66): a core wrapped in braided roots
    b.add(blob((0, 0.3, -0.02), (0.31, 0.37, 0.28), (-28, 0, 0)))
    for i in range(9):   # braided roots winding up round the core, standing proud of it
        a0 = math.tau * i / 9.0
        a1 = a0 + 0.9
        p0 = (math.sin(a0) * 0.3, -0.06, math.cos(a0) * 0.26 + 0.04)
        p1 = (math.sin(a1) * 0.27, 0.62, math.cos(a1) * 0.22 - 0.12)
        b.add(limb(p0, p1, 0.075, 0.05), "dark" if i % 3 == 0 else None, k=0.03)
    b.add(ball((0, 0.3, -0.29), 0.045), "glow", k=0.01)                                       # heart knot
    b.add(blob((0, 0.56, 0.02), (0.3, 0.13, 0.19)), k=0.06)                                   # shoulders
    c.sculpt("Hips", "body", b, 0.011, 2500)
    t = Sculpt("dark")   # root tendrils trailing off the back
    for i in range(4):
        x = (i - 1.5) * 0.13
        t.add(limb((x, 0.55, 0.12), (x * 1.5, 0.82, 0.42), 0.04, 0.025), k=0.02)
        t.add(limb((x * 1.5, 0.82, 0.42), (x * 1.8, 0.78, 0.66), 0.025, 0.01), k=0.02)
    c.sculpt("Hips", "tendrils", t, 0.009, 600, max_cell=0.016)

    h = Sculpt("belly")   # pale bark skull, a mossy brow
    h.add(blob((0, 0.04, -0.1), (0.21, 0.17, 0.25)))
    h.add(blob((0, 0.15, -0.2), (0.2, 0.06, 0.13)), "accent", k=0.05)                         # heavy mossy brow
    h.carve(ball((0.1, 0.08, -0.33), 0.07), k=0.02, slot="dark", sym=True)                    # eye hollows
    h.carve(rbox((0, -0.11, -0.3), (0.15, 0.03, 0.12), 0.01), k=0.02, slot="dark")            # split jaw
    for x in (-0.1, 0.0, 0.1):
        h.paint(rbox((x, 0.12, 0.06), (0.012, 0.12, 0.1), 0.0), "main")                        # bark grain, behind the brow
    for x, z in ((0.07, -0.36), (-0.07, -0.36), (0.12, -0.3), (-0.12, -0.3)):
        h.add(tip((x, -0.1, z), (x, -0.2, z - 0.02), 0.022), "claw", k=0.005)                 # fangs
    c.sculpt("Head", "head", h, 0.008, 2200)
    c.eyes("Head", 0.04, (0.1, 0.08, -0.31), (0.3, -0.1, -1.0), lid=0.5, iris=0.8, segs=10)

    for i in range(2):   # long raking root arms
        s = _side(c, f"Arm{i}")
        a = Sculpt("main")
        a.add(limb((0, 0, 0), (0.08 * s, -0.42, -0.1), 0.09, 0.07))
        a.add(limb((0.08 * s, -0.42, -0.1), (0.08 * s, -0.78, -0.26), 0.07, 0.05), k=0.04)
        a.add(limb((0.0, -0.05, 0.04), (0.1 * s, -0.5, -0.04), 0.035, 0.025), "dark", k=0.03)   # sinew root
        for k in range(3):   # root claws
            a.add(tip((0.08 * s + (k - 1) * 0.05, -0.78, -0.26), (0.08 * s + (k - 1) * 0.07, -0.94, -0.4), 0.03), "claw")
        c.sculpt(f"Arm{i}", "arm", a, 0.009, 1500)



def thornwarden(c: Creature):
    """Blightroot Hollow's mini-boss (step 149): a hulking warden of living root, about 3 m tall. A
    barrel trunk braided from roots under overlapping bark plates, a mossy hump bristling with
    thorns, a small bark head sunk between the shoulders with two glowing knots for eyes and antler
    roots, thick root-bound legs splaying into the ground, a maul of knotted root and stone for a
    right fist and a long-clawed root hand on the left. A glowing heart-knot in the chest."""
    for i in range(2):   # legs: joint at the hip, ground at y = -1.12
        s = _side(c, f"Leg{i}")
        g = Sculpt("main")
        g.add(limb((0, 0.04, 0), (0.02 * s, -0.55, 0.0), 0.22, 0.18))                     # thigh
        g.add(limb((0.02 * s, -0.55, 0.0), (0.0, -0.98, 0.05), 0.18, 0.16), k=0.06)       # shin
        g.add(blob((0, -0.5, -0.15), (0.17, 0.13, 0.12)), "accent", k=0.03)                # bark knee
        for k in range(4):   # roots twisting round the leg
            a0 = math.tau * k / 4.0
            g.add(limb((math.sin(a0) * 0.2, -0.1, math.cos(a0) * 0.2),
                       (math.sin(a0 + 1.2) * 0.17, -0.85, math.cos(a0 + 1.2) * 0.17), 0.04, 0.03), "dark", k=0.03)
        for k in range(4):   # splayed root toes
            a = math.radians(-60.0 + 40.0 * k)
            g.add(limb((0, -1.0, 0.02), (math.sin(a) * 0.36 * s, -1.1, -math.cos(a) * 0.36), 0.08, 0.035), "dark", k=0.05)
        g.carve(rbox((0, -1.22, 0), (0.8, 0.1, 0.8), 0.0), k=0.006)
        c.sculpt(f"Leg{i}", "leg", g, 0.012, 1400)

    b = Sculpt("main")   # trunk (hips at 1.12)
    b.add(blob((0, 0.1, 0.02), (0.4, 0.24, 0.3)), "dark")                                 # pelvis of roots
    b.add(blob((0, 0.72, 0.02), (0.64, 0.6, 0.5)), k=0.12)                                # barrel trunk
    for i in range(10):   # braided roots winding up round the trunk
        a0 = math.tau * i / 10.0
        a1 = a0 + 0.8
        p0 = (math.sin(a0) * 0.5, 0.15, math.cos(a0) * 0.4)
        p1 = (math.sin(a1) * 0.55, 1.05, math.cos(a1) * 0.42)
        b.add(limb(p0, p1, 0.07, 0.06), "dark" if i % 3 == 0 else None, k=0.04)
    for (y, xs, tilt) in ((0.42, (-0.2, 0.2), -4), (0.7, (-0.3, 0.0, 0.3), -8), (0.98, (-0.17, 0.17), -16)):
        for x in xs:   # overlapping bark plates on the chest, like scales
            b.add(blob((x, y, -0.5 + 0.08 * abs(x)), (0.16, 0.13, 0.05), (tilt, 0, -12 * x)), "accent", k=0.02)
    b.add(blob((0, 1.2, 0.22), (0.55, 0.3, 0.4)), "belly", k=0.1)                         # mossy hump
    for (x, y, z) in ((0.3, 1.4, 0.3), (-0.28, 1.38, 0.36), (0.0, 1.48, 0.12), (0.42, 1.2, 0.48), (-0.4, 1.15, 0.45)):
        b.add(tip((x, y - 0.12, z), (x * 1.1, y + 0.2, z + 0.12), 0.06), "claw", k=0.01)  # thorns
    b.add(ball((0, 0.66, -0.52), 0.08), "glow", k=0.01)                                   # heart-knot
    c.sculpt("Hips", "body", b, 0.014, 3600)

    h = Sculpt("main")   # bark head, a heavy brow, antler roots
    h.add(blob((0, 0.08, -0.04), (0.23, 0.2, 0.22)))
    h.add(blob((0, 0.22, -0.13), (0.25, 0.06, 0.14), (-10, 0, 0)), "accent", k=0.04)         # bark brow
    h.carve(ball((0.12, 0.12, -0.24), 0.07), k=0.02, slot="dark", sym=True)                  # eye hollows
    h.carve(rbox((0, -0.04, -0.24), (0.12, 0.025, 0.06), 0.01), k=0.02, slot="dark")          # mouth split
    for sx in (1.0, -1.0):
        h.add(limb((0.12 * sx, 0.24, 0.0), (0.28 * sx, 0.46, 0.1), 0.05, 0.03), "claw", k=0.02)
        h.add(limb((0.28 * sx, 0.46, 0.1), (0.3 * sx, 0.62, 0.02), 0.03, 0.015), "claw", k=0.01)
    c.sculpt("Head", "head", h, 0.009, 1800)
    c.eyes("Head", 0.06, (0.12, 0.12, -0.22), (0.3, 0.0, -1.0), lid=0.4, lid_slot="accent", iris=0.8, segs=10)

    for i in range(2):   # arms: bark pauldron, root arm; the maul (right) or root claws (left)
        jn = f"Arm{i}"
        s = _side(c, jn)
        a = Sculpt("main")
        a.add(blob((0, 0.02, 0), (0.29, 0.22, 0.29)), "accent")                               # pauldron
        a.add(limb((0, -0.05, 0), (0, -0.66, -0.02), 0.17, 0.15), k=0.05)
        a.add(limb((0, -0.66, -0.02), (0, -1.12, -0.12), 0.15, 0.13), k=0.05)
        a.add(limb((0.06 * s, -0.1, 0.1), (0.08 * s, -1.0, 0.02), 0.035, 0.025), "dark", k=0.03)   # sinew root
        if s > 0:
            a.add(blob((0, -1.3, -0.12), (0.31, 0.28, 0.31)), "dark", k=0.06)                   # the maul
            a.add(blob((0.12, -1.42, -0.3), (0.15, 0.13, 0.15)), "accent", k=0.03)              # stone set in it
            for (x, z) in ((0.28, -0.1), (-0.25, -0.15), (0.05, -0.42)):
                a.add(tip((x * 0.8, -1.3, z * 0.8 - 0.12), (x * 1.3, -1.32, z * 1.3 - 0.12), 0.05), "claw", k=0.01)
        else:
            a.add(blob((0, -1.2, -0.12), (0.17, 0.13, 0.17)), "dark", k=0.04)
            for k in range(3):
                x = (k - 1) * 0.09
                a.add(limb((x, -1.26, -0.15), (x * 1.3, -1.6, -0.28), 0.04, 0.02), "claw", k=0.02)
        c.sculpt(jn, "arm", a, 0.011, 2000)


BUILDERS = {
    "keeper_disk": _keeper_builder("keeper_disk"),
    "keeper_chip": _keeper_builder("keeper_chip"),
    "keeper_armory": _keeper_builder("keeper_armory"),
    "keeper_arms": _keeper_builder("keeper_arms"),
    "keeper_forge": _keeper_builder("keeper_forge"),
    "keeper_shrine": _keeper_builder("keeper_shrine"),
    "keeper_modes": _keeper_builder("keeper_modes"),
    "keeper_shard": _keeper_builder("keeper_shard"),
    "voltoad": voltoad,
    "specimen_zero": specimen_zero,
    "patient_nine": patient_nine,
    "splicerling": splicerling,
    "cablestalker": cablestalker,
    "overseer": overseer,
    "guard_drone": guard_drone,
    "repair_drone": repair_drone,
    "scout": scout,
    "traveler": traveler,
    # "cindrel" is not built here any more: her look is the fox character, converted by
    # tools/blender/fox_to_cindrel.py (the salamander builder above is kept for reference).
    "pyrefang": pyrefang,
    "magmaul": magmaul,
    "gristlehop": gristlehop,
    "mirebulb": mirebulb,
    "rustcarapace": rustcarapace,
    "stormwing": stormwing,
    "hexlantern": hexlantern,
    "warden": warden,
    "mender": mender,
    "sluiceguard": sluiceguard,
    "thornwarden": thornwarden,
    "spire_leviathan": spire_leviathan,
    "spire_leviathan_coil": leviathan_coil,
    "warcaller": warcaller,
    "siltmaw": siltmaw,
    "reedlash": reedlash,
    "brinecrab_sentinel": brinecrab_sentinel,
    "gullrake": gullrake,
    "tidepot": tidepot,
    "sporewing": sporewing,
    "hollowstump": hollowstump,
    "gloomtoad": gloomtoad,
    "dawn_lion": dawn_lion,
    "tidemoth": tidemoth,
    "starstag": starstag,
    "sentry": sentry,
    "bulwark": bulwark,
    "custodian": custodian,
    "gloam_matriarch": gloam_matriarch,
    "leechling": leechling,
    "rootstalker": rootstalker,
    "bogmarshal": bogmarshal,
}


def main(ids):
    os.makedirs(SRC, exist_ok=True)
    for cid in ids or BUILDERS:
        rig = RIG[cid] if cid in RIG else {"joints": [], "colors": RIG["spire_leviathan"]["colors"]}
        c = Creature(rig, rig["colors"])
        BUILDERS[cid](c)
        tris = c.write(os.path.join(OUT, cid + ".glb"), os.path.join(SRC, cid + ".blend"))
        print(f"{cid}: {tris} triangles, {len(c.objects)} parts")


if __name__ == "__main__":
    main([a for a in sys.argv[1:] if not a.startswith("-")])
