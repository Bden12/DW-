#!/usr/bin/env python3
"""The sound tracks of the title films (step 551), with the instruments of evolution_score.py.

    python3 tools/audio/title_score.py [duel] [run] [below] [--out DIR]

Writes assets/audio/cinematics/title_<film>_score.ogg (the Music volume) and title_<film>_fx.ogg (the Effects volume).
The times are the consts of scripts/cinematics/title_<film>.gd: move a beat there and bake again.
One tune runs through all three, the falling shard's: A D E A' on bells. Each ends on D major as the picture goes white.
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evolution_score import (OUT, ROOT, SR, Track, bell, boom, brass, choir, drone, drum, fire, gust, heart, pluck, riser,  # noqa: E402
                             rumble, sf, sfx, strings, suck)

SHARD = (69, 74, 76, 81)


def beats(film):
    src = open(os.path.join(ROOT, "scripts", "cinematics", "title_%s.gd" % film), encoding="utf8").read()
    out = {k: float(v) for k, v in re.findall(r"^const (\w+) := ([\d.]+)", src, re.M)}
    for k, v in re.findall(r"^const (\w+) := \[([-\d., ]+)\]", src, re.M):
        out[k] = [float(x) for x in v.split(",")]
    return out


def tune(m, at, step, gain, notes=SHARD, secs=2.6):
    for i, note in enumerate(notes):
        m.put(bell(note, secs), at + i * step, gain, 0.35 * (-1) ** i, 0.7)


def finish(m, hit, end):
    """White: D major, everyone, and the tune on top."""
    left = end - hit
    m.put(boom(3.0, 40), hit, 0.85, wet=0.4)
    m.put(drum(48, 0.6, 0.8, 1.4), hit, 0.8)
    m.put(brass([26, 38, 45, 50, 54, 57], left, 0.02, 1.0, 3000), hit, 0.55, wet=0.5)
    m.put(strings([38, 50, 57, 62, 66, 69, 74], left, 0.03, 1.0, (3200, 1500)), hit, 0.44, wet=0.55)
    m.put(choir([62, 66, 69, 74], left, 0.05, 1.0), hit, 0.5, wet=0.65)
    tune(m, hit + 0.02, 0.12, 0.14, (74, 78, 81, 86), 2.0)


def groove(m, a, b, q, root, k0, k1, figure=(0, 0, 12, 0, 7, 0, 10, 12)):
    """Running eighths over drums from `a` to `b`, `k0`..`k1` hard."""
    i = 0
    while a + i * q / 2 < b - 0.04:
        at = a + i * q / 2
        k = k0 + (k1 - k0) * (at - a) / (b - a)
        note = root + figure[i % len(figure)]
        m.put(pluck(note, bright=1300 + 2600 * k), at, 0.34 + 0.2 * k, 0.25 if i % 2 else -0.25, 0.15)
        m.put(pluck(note + 12, bright=1700 + 3000 * k), at, 0.10 + 0.2 * k, -0.4 if i % 2 else 0.4, 0.2)
        if i % 2 == 0:
            m.put(drum(54 if i % 4 == 0 else 68, 0.28, 0.7, 0.8), at, (0.6 if i % 4 == 0 else 0.34) * (0.6 + 0.5 * k), 0.12 * (-1) ** (i // 2), 0.18)
        else:
            m.put(drum(125, 0.08, 1.0, 0.3), at, 0.10 + 0.18 * k, 0.5 * (-1) ** (i // 2), 0.2)
        i += 1


def steps(f, name, a, b, gap, gain, pitch=1.0, count=12):
    n = 0
    while a + n * gap < b - 0.05:
        f.put(sfx(name, n % count, pitch), a + n * gap, gain, 0.22 * (-1) ** n, 0.1)
        n += 1


# ---------------------------------------------------------------- Showdown: D minor at 100, two drums and a horn

def duel(b):
    m, f = Track(b["END"]), Track(b["END"])
    q = 0.6
    wake, horn, face, charge = b["WAKE"], b["HORN"], b["FACE"], b["CHARGE"]
    thrust, sweep, cut, clash, thrown = b["THRUST"], b["SWEEP"], b["CUT"], b["CLASH"], b["THROWN"]
    kindle, rush, leap, hit = b["KINDLE"], b["RUSH"], b["LEAP"], b["HIT"]
    # Two breaths before a fight.
    m.put(drone(26, face + 0.6, 0.8, 1.0), 0.0, 0.42)
    m.put(strings([50, 57], horn + 0.2, 1.4, 0.4, (320, 800)), 0.1, 0.2, wet=0.5)
    m.put(bell(81, 2.6), wake, 0.16, 0.2, 0.7)
    m.put(bell(86, 2.4), wake + 0.11, 0.10, -0.2, 0.7)
    for at, g in ((0.4, 0.75), (1.6, 0.9)):
        f.put(heart(), at, g, wet=0.1)
    f.put(gust(face, 260, 700), 0.0, 0.22, -0.2, 0.4)
    f.put(fire(horn, 0.6, 0.3), 0.0, 0.06)
    # The horn.
    f.put(sfx("war_horn", 0, 0.8), horn, 0.8, 0.25, 0.6)
    m.put(drum(44, 0.8, 0.5, 2.0), horn, 0.85, wet=0.4)
    m.put(brass([26, 33, 38], 1.6, 0.1, 0.7, 1300), horn, 0.55, wet=0.5)
    # Facing: a drum for each step, the tune low in the strings, wind.
    f.put(gust(charge - face, 300, 900), face, 0.26, 0.3, 0.4)
    for i in range(6):
        at = face + i * q
        f.put(sfx("war_drum", i % 5, 0.85), at, 0.42 + 0.04 * i, 0.3 * (-1) ** i, 0.35)
        m.put(drum(48, 0.5, 0.5, 1.2), at, 0.40 + 0.05 * i, wet=0.35)
        if i >= 3:
            m.put(drum(72, 0.2, 0.7, 0.5), at + q / 2, 0.22 + 0.05 * i, 0.3, 0.3)
    for i, note in enumerate((57, 62, 64, 69, 68, 65)):
        m.put(strings([note, note - 12], q * 1.15, 0.08, 0.2, (700, 1300 + 200 * i)), face + i * q, 0.30 + 0.02 * i, wet=0.45)
    m.put(choir([50, 57, 62], charge - face, 1.6, 0.2), face, 0.30, wet=0.65)
    m.put(riser(1.6, 260, 5200), charge - 1.6, 0.26)
    # The charge and the blows.
    groove(m, charge, clash, q / 2 * 1.0, 38, 0.45, 0.9)
    for at, ch in ((charge, [50, 57, 62]), (charge + 2 * q, [50, 58, 62]), (cut, [52, 57, 61])):
        m.put(strings(ch, 2 * q * 0.98, 0.04, 0.1, (1100, 2600)), at, 0.32, wet=0.3)
        m.put(brass([ch[0] - 12, ch[0]], q * 1.6, 0.04, 0.2, 1900), at, 0.32, wet=0.3)
    f.put(sfx("beast_roar", 1, 0.8), charge - 0.05, 0.5, 0.3, 0.4)
    steps(f, "step_stone", charge + 0.05, thrust - 0.2, 0.22, 0.5, 0.6)
    f.put(sfx("swing_spear", 0, 0.8), thrust - 0.1, 0.75, 0.0, 0.2)
    f.put(sfx("whoosh", 1, 0.9), thrust, 0.4, -0.4, 0.2)
    f.put(sfx("whoosh_heavy", 1, 0.8), sweep - 0.12, 0.75, 0.2, 0.25)
    f.put(sfx("swing_longblade", 0, 0.9), cut - 0.12, 0.7, -0.2, 0.2)
    f.put(sfx("hit_longblade", 1, 0.9), cut, 0.8, 0.1, 0.25)
    f.put(sfx("break_metal", 0, 1.1), cut + 0.01, 0.35, 0.2, 0.3)
    f.put(sfx("swing_longblade", 2, 0.85), clash - 0.12, 0.7, -0.1, 0.2)
    f.put(sfx("parry", 0, 0.7), clash, 0.95, 0.0, 0.5)
    f.put(sfx("break_metal", 2, 0.8), clash, 0.6, 0.0, 0.4)
    m.put(boom(1.6, 50), clash, 0.6, wet=0.3)
    m.put(drum(46, 0.5, 0.8, 1.2), clash, 0.7)
    f.put(sfx("impact_heavy", 0, 0.8), thrown, 0.9, 0.1, 0.3)
    f.put(sfx("whoosh_heavy", 3, 0.7), thrown + 0.02, 0.5, -0.5, 0.3)
    f.put(sfx("slam_light", 0, 0.8), thrown + 0.55, 0.7, -0.3, 0.3)
    f.put(sfx("sand_drag", 0, 1.0), thrown + 0.58, 0.45, -0.3, 0.2)
    # Down. Quiet, a heart; then the ember.
    m.put(drone(38, rush - thrown, 0.2, 0.3), thrown, 0.34)
    f.put(heart(1.4), thrown + 0.95, 0.95, wet=0.15)
    f.put(heart(1.4), kindle - 0.25, 0.8, wet=0.15)
    tune(m, thrown + 0.9, 0.3, 0.13)
    lit = kindle + 0.45
    f.put(suck(gust(0.5, 1500, 260)), kindle - 0.02, 0.4, 0.0, 0.3)
    f.put(sfx("flash_ignite", 0, 0.75), lit, 0.85, 0.0, 0.4)
    f.put(sfx("flame_take", 0, 0.8), lit, 0.6, 0.0, 0.3)
    f.put(fire(hit - lit, 0.1, 0.1), lit, 0.26)
    m.put(strings([50, 57, 62, 65], rush - kindle + 0.05, 0.5, 0.05, (500, 2800), 0.3), kindle, 0.42, wet=0.45)
    m.put(choir([62, 65, 69], rush - lit, 0.3, 0.1), lit, 0.36, wet=0.6)
    for i in range(6):
        m.put(drum(58, 0.3, 0.7, 0.7), rush - (6 - i) * q / 4, 0.18 + 0.08 * i, 0.2 * (-1) ** i)
    # Both.
    groove(m, rush, leap, q / 2, 38, 0.8, 1.0)
    m.put(brass([38, 45, 50], q * 1.9, 0.03, 0.2, 2400), rush, 0.42, wet=0.3)
    m.put(brass([40, 47, 52], q * 1.9, 0.03, 0.15, 2600), rush + q, 0.32, wet=0.3)
    steps(f, "step_grass", rush, rush + 0.6, 0.15, 0.6, 0.9)
    steps(f, "step_stone", rush + 0.6, leap, 0.2, 0.55, 0.6)
    f.put(sfx("beast_roar", 3, 0.8), leap - 0.25, 0.55, 0.3, 0.45)
    # In the air nothing moves but the strings.
    f.put(sfx("whoosh_heavy", 2, 0.55), leap, 0.7, 0.0, 0.4)
    m.put(strings([45, 57, 61, 64, 69, 73], hit - leap, 0.05, 0.02, (900, 4600), 0.35), leap, 0.5, wet=0.45)
    m.put(choir([57, 61, 64, 69], hit - leap, 0.2, 0.02), leap, 0.42, wet=0.6)
    m.put(riser(hit - leap, 300, 7000), leap, 0.3)
    f.put(sfx("swing_longblade", 3, 0.7), hit - 0.16, 0.8, -0.1, 0.3)
    f.put(sfx("parry", 2, 0.6), hit, 1.0, 0.0, 0.6)
    f.put(sfx("flash_blast", 1, 0.7), hit, 0.7, 0.0, 0.5)
    finish(m, hit, b["END"])
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- The Long Run: 128, D minor, a new chord for each region, D major

def run(b):
    m, f = Track(b["END"]), Track(b["END"])
    q = 60 / 128
    wake, salt, fen, lab, sky, all_, faces, leap, hit = (b[k] for k in ("WAKE", "SALT", "FEN", "LAB", "SKY", "ALL", "FACES", "LEAP", "HIT"))
    # A star comes down.
    m.put(drone(38, salt + 0.2, 0.7, 0.4), 0.0, 0.34)
    m.put(strings([50, 57, 62], salt, 1.2, 0.2, (320, 1500), 0.5), 0.05, 0.28, wet=0.5)
    tune(m, 0.1, q * 0.9, 0.17)
    f.put(sfx("star_fall", 0, 0.8), 0.15, 0.6, -0.3, 0.6)
    f.put(sfx("star_land", 1, 0.7), 1.72, 0.6, 0.4, 0.7)
    f.put(gust(salt, 300, 800), 0.0, 0.18, 0.2, 0.4)
    f.put(heart(), wake - 0.35, 0.8, wet=0.1)
    m.put(bell(86, 2.2), wake, 0.14, 0.0, 0.7)
    m.put(choir([62, 69], salt - wake, 0.6, 0.1), wake, 0.3, wet=0.6)
    m.put(riser(1.4, 250, 5200), salt - 1.4, 0.26)
    for i in range(4):
        m.put(drum(60, 0.3, 0.7, 0.7), salt - (4 - i) * q / 2, 0.24 + 0.1 * i, 0.2 * (-1) ** i)
    # Four worlds, two bars each: the same run, a different ground under it.
    worlds = ((salt, fen, 38, (62, 65, 69), 0.45), (fen, lab, 34, (62, 65, 70), 0.6), (lab, sky, 36, (60, 64, 67), 0.75), (sky, all_, 31, (62, 67, 70), 0.85))
    for a, z, root, chord, k in worlds:
        groove(m, a, z, q, root, k, k + 0.12)
        for bar in range(2):
            at = a + bar * 4 * q
            m.put(strings([n - 12 for n in chord] + list(chord), 4 * q + 0.03, 0.05, 0.1, (900, 2200 + 900 * k)), at, 0.32, wet=0.35)
            m.put(brass([root, root + 7], 3.6 * q, 0.04, 0.3, 1300 + 900 * k), at, 0.26, wet=0.3)
        m.put(boom(1.6, 46), a, 0.5, wet=0.3)
    # The tune, long, over all of it.
    for i, (note, at) in enumerate(zip((69, 74, 76, 77, 76, 72, 74, 79, 81, 79), (0, 2, 4, 8, 11, 12, 16, 20, 24, 28))):
        nxt = (2, 4, 8, 11, 12, 16, 20, 24, 28, 32)[i]
        m.put(brass([note - 12], (nxt - at) * q + 0.05, 0.05, 0.15, 2200), salt + at * q, 0.34, 0.1, 0.45)
        m.put(strings([note, note + 12], (nxt - at) * q + 0.05, 0.06, 0.15, (1600, 3000)), salt + at * q, 0.26, -0.1, 0.45)
    m.put(choir([62, 67, 70, 74], all_ - sky, 0.3, 0.2), sky, 0.36, wet=0.6)
    # Under its feet.
    steps(f, "step_grass", salt, fen, q / 2, 0.5)
    f.put(sfx("beast_roar", 2, 1.3), salt + 0.6, 0.22, 0.5, 0.4)
    f.put(sfx("whoosh", 0, 0.8), salt + 1.9, 0.35, 0.5, 0.3)
    f.put(sfx("whoosh", 2, 0.75), salt + 2.6, 0.35, -0.5, 0.3)
    steps(f, "step_mire", fen, lab, q / 2, 0.5, 0.95, len([1 for i in range(12) if os.path.exists(os.path.join(ROOT, "assets/audio/sfx/step_mire_%d.ogg" % i))]))
    f.put(sfx("toad_croak", 0, 0.6), fen + 1.0, 0.45, -0.3, 0.6)
    f.put(sfx("toad_croak", 2, 0.5), b["CRASH"] - 0.75, 0.6, 0.2, 0.5)
    f.put(sfx("whoosh_heavy", 0, 0.6), b["CRASH"] - 0.55, 0.5, 0.0, 0.3)
    f.put(sfx("toad_flop", 0, 0.7), b["CRASH"], 0.8, 0.1, 0.3)
    f.put(sfx("slam_heavy", 2, 0.75), b["CRASH"], 0.8, 0.0, 0.3)
    steps(f, "step_stone", lab, b["YARD"], q / 2, 0.6, 0.6)
    f.put(sfx("whoosh_heavy", 4, 0.7), b["BREAK"] - 0.35, 0.5, 0.0, 0.2)
    f.put(sfx("rock_crash", 0, 0.75), b["BREAK"], 0.9, 0.0, 0.3)
    f.put(sfx("break_metal", 1, 0.7), b["BREAK"], 0.7, 0.2, 0.3)
    f.put(sfx("slam_heavy", 0, 0.8), b["BREAK"], 0.7, 0.0, 0.3)
    f.put(sfx("rock_crash", 3, 1.0), b["BREAK"] + 0.4, 0.35, -0.4, 0.3)
    steps(f, "step_metal", b["YARD"], sky, q / 2, 0.35, 0.9, 5)
    for i, at in enumerate(b["SHOTS"]):
        f.put(sfx("fire_handcannon", i, 0.85), at, 0.85, 0.15, 0.3)
        f.put(sfx("break_metal", i + 1, 0.9), at + 0.05, 0.5, (-0.4, 0.4, 0.0)[i], 0.3)
        f.put(sfx("blast", i, 0.9), at + 0.05, 0.45, (-0.4, 0.4, 0.0)[i], 0.35)
    steps(f, "step_stone", sky, all_, q / 2, 0.32, 1.1)
    for i, at in enumerate(b["COMETS"]):
        f.put(sfx("comet_whoosh", i, 1.0), at - 0.45, 0.45, (0.7, 0.8, -0.6, 0.6, -0.7)[i], 0.4)
        f.put(sfx("comet_impact", i, 0.9), at, 0.6, (0.7, 0.8, -0.6, 0.6, -0.7)[i], 0.4)
        m.put(bell((81, 86, 88, 93, 98)[i], 2.0), at, 0.10, 0.4 * (-1) ** i, 0.7)
    # All five: half as fast, twice as wide; then the climb.
    m.put(boom(2.6, 42), all_, 0.8, wet=0.35)
    groove(m, all_, leap, q, 34, 0.9, 1.0)
    for at, secs, low, ch in ((all_, faces - all_, 34, (58, 62, 65, 70)), (faces, leap - faces, 36, (60, 64, 67, 72))):
        m.put(strings([n - 12 for n in ch] + list(ch), secs + 0.04, 0.04, 0.08, (1800, 3600)), at, 0.44, wet=0.45)
        m.put(brass([low, low + 7, low + 12, low + 16], secs, 0.03, 0.2, 2500), at, 0.44, wet=0.4)
        m.put(choir(list(ch), secs + 0.03, 0.08, 0.1), at, 0.46, wet=0.6)
        tune(m, at, q * 0.75, 0.13, [n + 12 for n in ch], 1.8)
    for part in range(5):
        steps(f, "step_stone", all_ + 0.037 * part, leap, q / 2, 0.26, 0.62 + 0.13 * part)
    # Over.
    f.put(sfx("whoosh_heavy", 1, 0.55), leap - 0.1, 0.8, 0.0, 0.4)
    m.put(strings([45, 57, 61, 64, 69, 73, 76], hit - leap, 0.03, 0.02, (1100, 5000), 0.4), leap, 0.54, wet=0.45)
    m.put(choir([57, 61, 64, 69, 73], hit - leap, 0.1, 0.02), leap, 0.46, wet=0.6)
    m.put(riser(hit - leap, 320, 7600), leap, 0.32)
    f.put(sfx("flash_blast", 0, 0.6), hit, 0.75, 0.0, 0.5)
    f.put(sfx("star_flare", 0, 0.8), hit, 0.6, 0.0, 0.6)
    finish(m, hit, b["END"])
    return m.master(-21.8), f.master(-25.0)


# ---------------------------------------------------------------- What Waits Below: the tune sinks, and something answers each time

def below(b):
    m, f = Track(b["END"]), Track(b["END"])
    crown, root, deep, land, look, giants, raise_, hit = (b[k] for k in ("CROWN", "ROOT", "DEEP", "LAND", "LOOK", "GIANTS", "RAISE", "HIT"))
    lab = b["LAB"]
    wakes = [b[k] for k in ("CROWN_WAKES", "LAB_WAKES", "ROOT_WAKES", "DEEP_WAKES")]
    f.put(gust(crown + 0.3, 500, 1500), 0.0, 0.32, 0.0, 0.5)
    m.put(drone(38, crown + 0.5, 0.6, 0.6), 0.0, 0.32)
    m.put(choir([69, 74], crown + 0.2, 1.0, 0.4), 0.0, 0.24, wet=0.7)
    tune(m, 0.3, 0.45, 0.2)
    ends = [lab, root, deep, land - 0.6]
    for i, (at, woken, end) in enumerate(zip((crown, lab, root, deep), wakes, ends)):
        low = (38, 36, 34, 31)[i]
        m.put(drone(low - 12, end - at + 0.3, 0.3, 0.4), at, 0.42 + 0.05 * i)
        # The tune again, a step lower and a little slower each time.
        tune(m, at + 0.15, 0.36, 0.17, [n + low - 38 for n in SHARD])
        f.put(sfx("star_fall", i, 0.8 - 0.06 * i), at + 0.2, 0.45, 0.35 * (-1) ** i, 0.6)
        m.put(riser(woken - at - 0.6, 160, 1600 + 500 * i), at + 0.6, 0.20)
        # It wakes.
        m.put(boom(2.4, 46 - 3 * i), woken, 0.7 + 0.06 * i, wet=0.4)
        m.put(drum(48 - 2 * i, 0.7, 0.6, 1.6), woken, 0.75)
        m.put(brass([low - 12, low - 5, low, low + 1], end - woken, 0.05, 0.6, 1500 + 300 * i), woken, 0.55 + 0.05 * i, wet=0.5)
        m.put(strings([low + 12, low + 13, low + 19], end - woken, 0.1, 0.5, (700, 2200)), woken, 0.26, wet=0.5)
        m.put(choir([low + 12, low + 13, low + 19], end - woken, 0.2, 0.5, ((420, 1.0), (800, 0.4), (2300, 0.08))), woken, 0.36, wet=0.7)
    f.put(sfx("zenith_chime", 0, 0.7), wakes[0], 0.7, 0.0, 0.6)
    f.put(sfx("zenith_drum", 0, 0.7), wakes[0], 0.7, 0.0, 0.5)
    for k in range(5):
        f.put(sfx("lamp_catch", k % 3, 0.8 + 0.07 * k), wakes[1] + 0.09 * k, 0.35, 0.4 * (-1) ** k, 0.3)
    f.put(sfx("core_reboot", 0, 0.7), wakes[1], 0.7, 0.0, 0.4)
    f.put(sfx("beast_roar", 4, 0.55), wakes[1] + 0.15, 0.45, 0.0, 0.6)
    f.put(sfx("spore_drop", 0, 0.8), root + 1.2, 0.4, 0.4, 0.5)
    f.put(sfx("toad_croak", 1, 0.45), wakes[2], 0.9, 0.0, 0.6)
    f.put(sfx("roots_creak", 0, 0.7), root + 0.4, 0.35, -0.4, 0.5)
    f.put(sfx("slam_water", 0, 1.2), b["SPLASH"], 0.55, 0.3, 0.5)
    f.put(sfx("lev_breach", 0, 0.8), wakes[3] - 0.1, 0.8, 0.0, 0.4)
    f.put(sfx("lev_roar", 0, 0.8), wakes[3] + 0.3, 0.9, 0.0, 0.6)
    f.put(rumble(land - 0.6 - wakes[3], 0.2, 0.3), wakes[3], 0.35)
    # The bottom: nothing, then it lands.
    f.put(sfx("comet_whoosh", 1, 0.9), land - 0.5, 0.5, 0.0, 0.4)
    f.put(sfx("star_land", 0, 0.8), land, 0.85, 0.0, 0.6)
    m.put(drum(50, 0.5, 0.5, 1.2), land, 0.5, wet=0.4)
    m.put(drone(38, raise_ - land + 0.3, 0.8, 0.4), land, 0.36)
    f.put(heart(), land + 0.6, 0.85, wet=0.1)
    f.put(heart(), look + 0.6, 0.95, wet=0.1)
    m.put(strings([57, 62], giants - look + 0.2, 0.4, 0.3, (500, 1200)), look, 0.24, wet=0.5)
    m.put(bell(81, 2.6), look + 0.1, 0.18, 0.0, 0.7)
    # And what stands round it: one stroke each.
    for i in range(4):
        at = giants + 0.2 + 0.36 * i
        m.put(drum(46 - i, 0.7, 0.6, 1.5), at, 0.6 + 0.06 * i, (-0.6, -0.2, 0.2, 0.6)[i], 0.45)
        m.put(brass([26 + i, 38 + (0, 1, 5, 7)[i]], raise_ - at + 0.1, 0.05, 0.2, 1500 + 200 * i), at, 0.34, (-0.6, -0.2, 0.2, 0.6)[i], 0.5)
        f.put(sfx("flash_ignite", i, 0.55), at, 0.5, (-0.6, -0.2, 0.2, 0.6)[i], 0.5)
    m.put(choir([50, 53, 57, 62], raise_ - giants, 0.9, 0.1), giants, 0.36, wet=0.7)
    # The blade goes up.
    f.put(sfx("swing_longblade", 1, 0.7), raise_, 0.6, 0.0, 0.4)
    f.put(sfx("star_flare", 1, 0.7), raise_ + 0.2, 0.6, 0.0, 0.6)
    tune(m, raise_, 0.24, 0.2, SHARD + (86,))
    m.put(strings([45, 57, 61, 64, 69, 73], hit - raise_, 0.2, 0.02, (700, 4800), 0.3), raise_, 0.52, wet=0.45)
    m.put(choir([57, 61, 64, 69], hit - raise_, 0.3, 0.02), raise_, 0.46, wet=0.65)
    m.put(riser(hit - raise_, 260, 7000), raise_, 0.3)
    for i in range(8):
        m.put(drum(56, 0.3, 0.7, 0.7), hit - (8 - i) * 0.15, 0.16 + 0.07 * i, 0.2 * (-1) ** i)
    f.put(sfx("flash_blast", 2, 0.6), hit, 0.75, 0.0, 0.5)
    finish(m, hit, b["END"])
    return m.master(-22.5), f.master(-24.5)


def main(argv):
    out = OUT
    if "--out" in argv:
        i = argv.index("--out")
        out = argv[i + 1]
        del argv[i:i + 2]
    os.makedirs(out, exist_ok=True)
    for film in argv or ["duel", "run", "below"]:
        for part, x in zip(("score", "fx"), {"duel": duel, "run": run, "below": below}[film](beats(film))):
            path = os.path.join(out, "title_%s_%s.ogg" % (film, part))
            sf.write(path, x, SR, format="OGG", subtype="VORBIS")
            print("%-22s %.1fs  peak %.2f  rms %.1f dB  %d KB" % (os.path.basename(path), len(x) / SR, np.abs(x).max(),
                  10 * np.log10(np.mean(x ** 2)), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main(sys.argv[1:])
