#!/usr/bin/env python3
"""The sound tracks of the boss finishers (step 586), with the instruments of evolution_score.py.

    python3 tools/audio/finish_score.py [dance] [hunt] [mountain] [battery] [candle] [--out DIR]

Writes assets/audio/cinematics/finish_<film>_score.ogg (the Music volume) and finish_<film>_fx.ogg (the Effects volume).
The times are the consts of scripts/cinematics/finish_<film>.gd: move a beat there and bake again.
Every boss plays in every film, so its voice is one big beast's; effects are the game's own baked sounds, slowed.
All five are in D: minor while it lives, major when its killer's name lands, with the falling shard's tune on top (title_score.py).
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evolution_score import (OUT, ROOT, SR, Track, bell, boom, brass, cannon, choir, drone, drum, fire, fuse, gust, heart,  # noqa: E402
                             howl, pluck, riser, rumble, scratch, sf, sfx, snare, strings, suck, whistle)
from title_score import groove, steps, tune  # noqa: E402

FILMS = ("dance", "hunt", "mountain", "battery", "candle")


def beats(film):
    src = open(os.path.join(ROOT, "scripts", "cinematics", "finish_%s.gd" % film), encoding="utf8").read()
    out = {k: float(v) for k, v in re.findall(r"^const (\w+) := ([\d.]+)", src, re.M)}
    for k, v in re.findall(r"^const (\w+) := \[([-\d., ]+)\]", src, re.M):
        out[k] = [float(x) for x in v.split(",")]
    return out


def stands(m, f, until, low=26):
    """How they all begin: the white of the blow before, and the boss, not finished."""
    m.put(boom(2.2, 40), 0.0, 0.5, wet=0.4)
    m.put(drone(low + 12, until + 0.4, 0.1, 0.4), 0.0, 0.42)
    m.put(brass([low, low + 12, low + 13], min(until, 1.4), 0.08, 0.7, 1500), 0.05, 0.34, wet=0.45)
    f.put(sfx("beast_roar", 0, 0.66), 0.08, 0.85, 0.2, 0.5)
    f.put(sfx("beast_roar", 2, 0.5), 0.14, 0.5, -0.2, 0.5)
    f.put(gust(until + 1.0, 700, 300), 0.0, 0.12, -0.3, 0.3)


def swipe(f, at, k=1.0, pan=0.2):
    """The boss's own blow, coming down where nobody is."""
    f.put(sfx("whoosh_heavy", 1, 0.62), at - 0.24, 0.6 * k, pan, 0.25)
    f.put(sfx("slam_heavy", 1, 0.72), at, 0.75 * k, pan, 0.35)
    f.put(sfx("beast_roar", 1, 0.85), at - 0.3, 0.3 * k, pan, 0.4)


def cut(m, f, at, blade, v, pan, k=1.0):
    f.put(sfx("swing_" + blade, v % 5, 1.0), at - 0.06, 0.55 * k, pan, 0.2)
    f.put(sfx("hit_" + blade, v % 5, 0.92), at, 0.7 * k, pan, 0.25)
    f.put(sfx("hit_spell_fire", v % 5, 1.0), at + 0.02, 0.3 * k, -pan, 0.35)
    m.put(drum(58, 0.3, 0.9, 0.7), at, 0.55 * k)


def blown(f, at):
    """It goes up."""
    f.put(sfx("slam_heavy", 0, 0.7), at, 0.95, 0.0, 0.4)
    f.put(sfx("finish_burst", 1, 0.75), at, 0.8, 0.0, 0.4)
    f.put(sfx("rock_crash", 0, 0.8), at + 0.12, 0.5, 0.25, 0.4)
    f.put(fire(2.2, 0.03, 1.6), at, 0.4, 0.0, 0.25)
    f.put(rumble(1.8, 0.02, 1.4), at, 0.3, 0.0, 0.2)


def felled(m, hit, name, end, tail=1.6):
    """The burst, and the name in D major."""
    left = end - name
    m.put(boom(3.0, 40), hit, 0.8, wet=0.4)
    m.put(drum(46, 0.6, 0.8, 1.6), hit, 0.85, wet=0.3)
    m.put(drum(50, 0.5, 0.8, 1.4), name, 0.6, wet=0.35)
    m.put(brass([26, 38, 45, 50, 54, 57], left, 0.03, tail, 3000), name, 0.5, wet=0.5)
    m.put(strings([38, 50, 57, 62, 66, 69, 74], left, 0.05, tail, (3000, 1200)), name, 0.42, wet=0.55)
    m.put(choir([62, 66, 69, 74], left, 0.1, tail), name, 0.44, wet=0.65)
    tune(m, name + 0.3, 0.16, 0.15, (74, 78, 81, 86), 2.4)


# ---------------------------------------------------------------- Ember Dance: quick, on its toes, then dead quiet for the blade going home

def dance(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    b1, b2, cuts, final, sheath, hit, name = (b[k] for k in ("BLOW1", "BLOW2", "CUTS", "LAST", "SHEATH", "HIT", "NAME"))
    stands(m, f, b1)
    m.put(strings([62, 65], b1, 0.6, 0.1, (900, 2600)), 0.0, 0.16, wet=0.5)
    groove(m, 0.7, cuts[0] - 0.05, 0.4, 38, 0.3, 0.8)
    for i, at in enumerate((b1, b2)):
        swipe(f, at, 0.9, 0.25)
        f.put(sfx("whoosh", i, 1.2), at - 0.14, 0.6, -0.4, 0.25)
        f.put(sfx("ember_burn", i, 1.1), at, 0.35, -0.3, 0.3)
        m.put(bell(81 + 5 * i, 1.6), at + 0.08, 0.14, -0.3, 0.6)
    m.put(strings([50, 57, 62, 65], final - cuts[0], 0.05, 0.05, (1400, 4800), 0.4), cuts[0], 0.36, wet=0.4)
    m.put(brass([38, 45, 50, 53], final - cuts[0], 0.05, 0.1, 2400), cuts[0], 0.32, wet=0.4)
    for i, at in enumerate(cuts):          # each cut a step higher
        cut(m, f, at, "longblade", i, 0.5 * (-1) ** i, 0.75 + 0.05 * i)
        f.put(sfx("whoosh", i, 1.35), at - 0.1, 0.35, 0.5 * (-1) ** (i + 1), 0.2)
        m.put(pluck((62, 65, 69, 72, 74)[i], 0.6, 4200), at, 0.4, 0.3 * (-1) ** i, 0.3)
        m.put(bell((74, 77, 81, 84, 86)[i], 1.4), at, 0.13, 0.3 * (-1) ** i, 0.6)
    gap = final - cuts[-1]
    m.put(suck(strings([62, 69, 74], gap, 0.02, gap * 0.8, (4200, 900))), cuts[-1], 0.3, wet=0.4)
    m.put(riser(gap, 500, 7000), cuts[-1], 0.24)
    cut(m, f, final, "greatblade", 2, 0.0, 1.15)
    f.put(sfx("whoosh_heavy", 3, 1.0), final - 0.1, 0.7, 0.3, 0.3)
    f.put(sfx("crit_ring", 1, 0.9), final, 0.5, 0.0, 0.6)
    m.put(boom(1.8, 46), final, 0.6, wet=0.4)
    # Nothing moves. One held note, the blade, and then the fire finds it.
    m.put(strings([74, 81], hit - final - 0.5, 0.5, 0.05, (1200, 2600)), final + 0.5, 0.18, wet=0.7)
    f.put(sfx("swing_rapier", 1, 0.7), sheath - 0.05, 0.4, -0.2, 0.3)
    f.put(sfx("strike_metal", 2, 1.5), sheath + 0.3, 0.45, -0.1, 0.6)
    m.put(bell(86, 2.0), sheath + 0.3, 0.2, 0.0, 0.7)
    f.put(fuse(hit - sheath - 0.35, 0.2, 0.02), sheath + 0.35, 0.22, 0.3, 0.2)
    m.put(riser(hit - sheath - 0.3, 300, 6000), sheath + 0.3, 0.2)
    blown(f, hit)
    felled(m, hit, name, end)
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- Red Hunt: running drums that never let it turn round, and a howl

def hunt(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    go, b1, ring, b2, pounce, rips, land, hw, hit, name = (b[k] for k in ("GO", "BLOW1", "RING", "BLOW2", "POUNCE", "RIPS", "LAND", "HOWL", "HIT", "NAME"))
    stands(m, f, go)
    for at in (0.2, 0.75):
        f.put(heart(), at, 0.8, wet=0.1)
    f.put(sfx("whoosh", 2, 0.9), go, 0.6, -0.3, 0.3)
    m.put(drum(50, 0.5, 0.8), go, 0.7)
    steps(f, "step_dirt", go + 0.05, pounce - 0.1, 0.11, 0.34, 0.9)
    groove(m, go, pounce - 0.1, 0.34, 38, 0.45, 1.0, (0, 0, 7, 0, 3, 0, 10, 7))
    m.put(brass([38, 45, 50], b2 - ring, 0.1, 0.2, 1900), ring, 0.32, wet=0.4)
    m.put(brass([41, 48, 53, 57], pounce - b2, 0.05, 0.2, 2600), b2, 0.36, wet=0.4)
    m.put(strings([50, 57, 62, 65], pounce - ring, 0.4, 0.1, (900, 4200), 0.4), ring, 0.32, wet=0.45)
    f.put(fire(land - ring, 0.4, 0.8), ring, 0.24, 0.0, 0.2)
    for i in range(6):                     # it goes past, and past
        f.put(sfx("whoosh", i % 5, 0.95), ring + 0.12 + 0.3 * i, 0.34, 0.6 * (-1) ** i, 0.2)
    swipe(f, b1, 0.9, 0.2)
    swipe(f, b2, 0.9, -0.2)
    m.put(riser(pounce - b2, 400, 5600), b2, 0.2)
    f.put(sfx("lion_pounce", 1, 0.9), pounce, 0.8, 0.0, 0.3)
    m.put(suck(strings([57, 62, 69], rips[0] - pounce, 0.02, 0.4, (3600, 900))), pounce, 0.3, wet=0.4)
    for i, at in enumerate(rips):
        cut(m, f, at, "talons", i, 0.35 * (-1) ** i, 1.0)
        f.put(sfx("break_flesh", i, 0.9), at, 0.4, 0.2 * (-1) ** i, 0.3)
        m.put(brass([(38, 41, 45)[i], (50, 53, 57)[i]], 0.4, 0.01, 0.3, 3000), at, 0.44, wet=0.35)
    f.put(sfx("step_dirt", 4, 0.6), land, 0.6, 0.0, 0.2)
    m.put(drum(50, 0.5, 0.7), land, 0.6)
    m.put(strings([50, 57, 62], hit - land, 0.3, 0.05, (700, 2600), 0.5), land, 0.26, wet=0.5)
    m.put(howl(1.9, 560), hw, 0.42, 0.0, 0.6)
    f.put(howl(1.7, 470), name + 0.55, 0.13, -0.6, 0.8)      # and the two behind it answer
    f.put(howl(1.7, 640), name + 0.75, 0.11, 0.6, 0.8)
    blown(f, hit)
    felled(m, hit, name, end)
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- Mountainfall: slow drums, one per step

def mountain(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    catch, fist, upper, pillar, top, hit, rise, name = (b[k] for k in ("CATCH", "FIST", "UPPER", "PILLAR", "TOP", "HIT", "RISE", "NAME"))
    stands(m, f, catch, 26)
    for i, at in enumerate(b["STEPS"]):
        m.put(drum(42, 0.6, 0.6, 1.5), at, 0.75 + 0.1 * i, wet=0.35)
        m.put(brass([26 + i, 38 + i], 0.5, 0.04, 0.35, 1300 + 300 * i), at, 0.36, wet=0.4)
        f.put(sfx("slam_heavy", i, 0.6), at, 0.5, -0.2, 0.3)
        f.put(sfx("step_stone", i, 0.5), at, 0.6, -0.2, 0.25)
    m.put(riser(catch - b["STEPS"][2], 200, 4200), b["STEPS"][2], 0.24)
    swipe(f, catch, 1.1, 0.1)
    f.put(sfx("block", 1, 0.6), catch, 0.9, 0.0, 0.5)
    f.put(sfx("impact_earth", 2, 0.7), catch, 0.6, 0.0, 0.4)
    m.put(boom(2.0, 38), catch, 0.7, wet=0.5)
    # Held. It pushes; nothing gives.
    f.put(rumble(fist - catch - 0.15, 0.1, 0.1), catch + 0.05, 0.34, 0.1, 0.2)
    f.put(sfx("beast_roar", 3, 0.95), catch + 0.4, 0.34, 0.3, 0.4)
    m.put(strings([38, 45, 50, 51], fist - catch - 0.1, 0.3, 0.03, (500, 2600), 0.6), catch + 0.05, 0.32, wet=0.4)
    for i, at in enumerate((fist, upper)):
        f.put(sfx("swing_breakers", i, 0.85), at - 0.12, 0.6, -0.2, 0.2)
        f.put(sfx("hit_breakers", i, 0.75), at, 0.95, 0.1, 0.3)
        f.put(sfx("impact_heavy", i, 0.75), at, 0.6, 0.1, 0.3)
        m.put(drum(44, 0.5, 0.9, 1.4), at, 0.85, wet=0.3)
        m.put(brass([(38, 41)[i], (45, 48)[i], (50, 53)[i]], 0.5, 0.01, 0.35, 2800), at, 0.46, wet=0.4)
    # The rock gets there first.
    f.put(rumble(top - pillar + 0.4, 0.05, 0.4), pillar, 0.55, 0.0, 0.25)
    f.put(sfx("rise_crack", 0, 0.8), pillar, 0.75, -0.1, 0.35)
    f.put(sfx("root_burst", 1, 0.6), pillar, 0.5, 0.1, 0.35)
    m.put(brass([33, 45, 52, 57], top - pillar, 0.3, 0.1, 2800), pillar, 0.42, wet=0.45)
    m.put(strings([57, 61, 64, 69], top - pillar, 0.2, 0.1, (700, 4600), 0.3), pillar, 0.34, wet=0.45)
    m.put(riser(top - pillar, 300, 6500), pillar, 0.26)
    m.put(choir([69, 73, 76], hit - top - 0.1, 0.1, 0.15), top, 0.34, wet=0.7)
    f.put(gust(hit - top, 900, 400), top, 0.2, 0.0, 0.4)
    f.put(sfx("whoosh_heavy", 0, 0.55), hit - 0.34, 0.8, 0.0, 0.3)
    f.put(sfx("comet_impact", 1, 0.8), hit, 0.9, 0.0, 0.4)
    f.put(sfx("vault_rock_fall", 0, 0.8), hit + 0.4, 0.4, 0.3, 0.4)
    blown(f, hit)
    f.put(fire(end - hit - 0.1, 0.3, 1.4), hit, 0.2, 0.0, 0.2)
    m.put(drone(26, name - hit, 0.05, 0.3), hit, 0.4)
    for at in (rise, name):
        m.put(drum(42, 0.6, 0.6, 1.5), at, 0.6, wet=0.35)
    felled(m, hit, name, end, 1.8)
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- Full Battery: a field drum that already knows the time

def battery(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    shots, b1, vault, air, down, lit, fires, turn, falls, hit, name = (b[k] for k in (
        "SHOTS", "BLOW1", "VAULT", "AIR", "DOWN", "LIT", "FIRES", "TURN", "FALLS", "HIT", "NAME"))
    stands(m, f, shots[0])
    q = 0.175
    at, i = shots[0], 0
    while at < fires[0] - 0.05:            # the snare is the count
        m.put(snare(1.0 if i % 4 == 0 else 0.55), at, 0.3 if i % 4 == 0 else 0.16, 0.2, 0.25)
        if i % 4 == 0:
            m.put(drum(52, 0.4, 0.7), at, 0.5)
            m.put(pluck((38, 38, 41, 43, 45)[(i // 4) % 5], 0.5, 1800), at, 0.4, -0.2, 0.2)
        at += q
        i += 1
    for i, at in enumerate(list(shots) + list(air)):
        f.put(sfx("fire_handcannon", i % 5, 0.9), at, 0.85, -0.3 + 0.12 * i, 0.3)
        f.put(sfx("hit_handcannon", i % 5, 0.85), at + 0.07, 0.45, 0.2, 0.3)
        m.put(brass([(38, 41, 45, 46, 50)[i], (50, 53, 57, 58, 62)[i]], 0.3, 0.01, 0.22, 2600), at, 0.36, wet=0.35)
    f.put(sfx("whoosh", 3, 0.8), vault, 0.6, -0.2, 0.3)
    swipe(f, b1, 1.0, 0.0)
    m.put(strings([50, 57, 62, 65, 69], down - vault, 0.15, 0.2, (1200, 3600), 0.6), vault, 0.34, wet=0.5)
    f.put(sfx("step_stone", 2, 0.7), down, 0.6, 0.1, 0.2)
    f.put(sfx("flash_ignite", 0, 0.8), lit, 0.55, 0.2, 0.3)
    f.put(fuse(fires[0] - lit, 0.05, 0.02), lit, 0.3, 0.2, 0.2)
    m.put(riser(fires[0] - lit + 0.3, 300, 5000), lit - 0.3, 0.2)
    for i, at in enumerate(fires):
        cannon(m, f, at, 0.62, -0.3 + 0.2 * i, i)
        f.put(whistle(0.9, 700, 2300)[::-1].copy(), at + 0.02, 0.14, -0.3 + 0.2 * i, 0.4)
    # It walks off. High strings, dry steps, and something coming down.
    m.put(strings([62, 69, 74], hit - turn, 0.4, 0.03, (700, 3600), 0.5), turn, 0.26, wet=0.6)
    m.put(drone(33, hit - turn, 0.2, 0.05), turn, 0.32)
    f.put(sfx("beast_roar", 4, 0.72), turn + 0.05, 0.42, -0.2, 0.6)
    steps(f, "step_stone", turn + 0.1, turn + 0.95, 0.27, 0.4, 0.8)
    land = list(falls) + [hit]
    for i, at in enumerate(land):
        f.put(whistle(1.0, 2400, 620), at - 1.0, 0.24, 0.45 - 0.3 * i, 0.4)
    for i, at in enumerate(falls):
        cannon(m, f, at, 0.6 + 0.08 * i, 0.3 - 0.2 * i, i)
    cannon(m, f, hit, 1.0, 0.0, 3)
    blown(f, hit)
    felled(m, hit, name, end)
    for i in range(12):
        m.put(snare(0.5), name + 0.5 + i * q, 0.13 * (1 - i / 14), 0.2, 0.3)
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- Last Candle: whispers, one great light, and then nothing at all

def candle(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    b1, k1, b2, k2, rings, bind, lift, cast, snuff, hit, name = (b[k] for k in (
        "BLOW1", "BACK1", "BLOW2", "BACK2", "RINGS", "BIND", "RAISE", "CAST", "SNUFF", "HIT", "NAME"))
    stands(m, f, b1)
    m.put(choir([50, 53, 57], rings[0], 0.8, 0.4), 0.0, 0.26, wet=0.7)
    m.put(strings([62, 63], rings[0], 1.0, 0.3, (500, 1600)), 0.0, 0.14, wet=0.6)
    for i, (at, back) in enumerate(((b1, k1), (b2, k2))):
        swipe(f, at, 0.9, 0.1)
        f.put(sfx("flame_out", i, 0.8), at - 0.04, 0.6, -0.3 + 0.5 * i, 0.5)
        f.put(gust(0.9, 1600, 300), at, 0.24, -0.3 + 0.5 * i, 0.5)
        f.put(sfx("veil_part", i, 1.0), back - 0.05, 0.5, 0.4 - 0.7 * i, 0.5)
        m.put(bell(74 + 3 * i, 2.4), back, 0.16, 0.4 - 0.7 * i, 0.8)
    for i, at in enumerate(rings):
        f.put(scratch(0.55), at, 0.26, 0.4 * (-1) ** i, 0.4)
        m.put(bell((69, 74, 77)[i], 2.2), at, 0.16, 0.3 * (-1) ** i, 0.7)
        m.put(strings([(45, 50, 53)[i], (57, 62, 65)[i]], cast - at, 0.2, 0.05, (700, 2800), 0.4), at, 0.2, wet=0.5)
    f.put(sfx("spell_snare", 1, 0.8), bind, 0.7, 0.1, 0.4)
    f.put(sfx("beast_roar", 3, 0.8), bind + 0.05, 0.44, 0.3, 0.5)
    m.put(drum(50, 0.5, 0.7, 1.4), bind, 0.65, wet=0.4)
    m.put(riser(cast - lift, 300, 7000), lift, 0.28)
    m.put(suck(choir([62, 69, 74], cast - lift, 0.05, 0.5)), lift, 0.34, wet=0.5)
    f.put(sfx("spell_chant", 0, 0.9), lift, 0.4, -0.2, 0.5)
    # The candle.
    burn = snuff - cast
    f.put(sfx("swing_staff", 1, 0.8), cast - 0.1, 0.55, -0.3, 0.3)
    f.put(sfx("spell_pillar", 0, 0.7), cast, 0.85, 0.1, 0.4)
    f.put(sfx("finish_fire", 1, 0.7), cast, 0.7, 0.1, 0.4)
    f.put(fire(burn, 0.03, 0.01), cast, 0.55, 0.1, 0.0)
    m.put(boom(1.2, 40), cast, 0.8)
    m.put(drum(46, 0.6, 0.8, 1.2), cast, 0.85)
    m.put(brass([26, 38, 45, 50, 53], burn, 0.02, 0.015, 2900), cast, 0.5)
    m.put(strings([50, 57, 62, 65, 69, 74], burn, 0.03, 0.015, (1800, 4600), 0.7), cast, 0.44)
    m.put(choir([62, 65, 69, 74], burn, 0.06, 0.015), cast, 0.46)
    # Shut. (No tails across the cut: everything under it is dry.)
    f.put(sfx("wick_snap", 0, 1.0), snuff, 0.55, 0.0, 0.3)
    f.put(sfx("rock_crash", 2, 0.7), hit, 0.42, 0.3, 0.5)
    f.put(sfx("ember_lay", 2, 0.6), hit + 0.1, 0.3, 0.3, 0.5)
    f.put(sfx("flame_take", 0, 1.1), name - 0.05, 0.4, -0.1, 0.5)
    f.put(fire(end - name, 0.2, 1.2), name, 0.06, -0.1, 0.2)
    # One flame: the tune, alone, and the chord so soft it could be the wind.
    left = end - name
    tune(m, name, 0.28, 0.28, (74, 78, 81, 86), 2.6)
    m.put(strings([38, 50, 57, 62, 66], left, 0.7, 1.5, (600, 1400)), name, 0.26, wet=0.7)
    m.put(choir([62, 66, 69], left, 0.9, 1.4), name, 0.24, wet=0.75)
    return m.master(-23.0), f.master(-24.5)


def main(argv):
    out = OUT
    if "--out" in argv:
        i = argv.index("--out")
        out = argv[i + 1]
        del argv[i:i + 2]
    os.makedirs(out, exist_ok=True)
    for film in argv or FILMS:
        for part, x in zip(("score", "fx"), globals()[film](beats(film))):
            path = os.path.join(out, "finish_%s_%s.ogg" % (film, part))
            sf.write(path, x, SR, format="OGG", subtype="VORBIS")
            print("%-26s %.1fs  peak %.2f  rms %.1f dB  %d KB" % (os.path.basename(path), len(x) / SR, np.abs(x).max(),
                  10 * np.log10(np.mean(x ** 2)), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main(sys.argv[1:])
