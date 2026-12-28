#!/usr/bin/env python3
"""The sound tracks of the tool films (step 558), with the instruments of evolution_score.py.

    python3 tools/audio/tool_score.py [hook] [lens] [--out DIR]

Writes assets/audio/cinematics/tool_<tool>_score.ogg (the Music volume) and tool_<tool>_fx.ogg (the Effects volume).
The times are the consts of scripts/cinematics/tool_film_<film>.gd: move a beat there and bake again.
Effects are the game's own baked sounds, so a throw, a bite, a dial's chime sound here as they do in play. The strike has no
weapon's sound in it (it may be a sword or a gun): air and weight only.
Each star the hook takes rings the next note of the falling shard's tune (title_score.py): A, D, E, A'.
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evolution_score import (OUT, ROOT, SR, Track, bell, boom, brass, choir, drone, drum, fire, gust, pluck, riser,  # noqa: E402
                             sf, sfx, strings, suck)
from title_score import SHARD, steps, tune  # noqa: E402

TOOL = {"hook": "starhook", "lens": "sunlens"}


def beats(film):
    src = open(os.path.join(ROOT, "scripts", "cinematics", "tool_film_%s.gd" % film), encoding="utf8").read()
    out = {k: float(v) for k, v in re.findall(r"^const (\w+) := ([\d.]+)", src, re.M)}
    for k, v in re.findall(r"^const (\w+) := \[([-\d., ]+)\]", src, re.M):
        out[k] = [float(x) for x in v.split(",")]
    return out


def yours(m, f, at, end, root, bright):
    """The tool is in your hand: a major chord that opens, and the tune."""
    left = end - at
    m.put(boom(2.6, 42), at, 0.6, wet=0.4)
    m.put(drum(52, 0.5, 0.7, 1.4), at, 0.6)
    m.put(brass([root, root + 7, root + 12, root + 16], left, 0.04, 1.2, 2600), at, 0.42, wet=0.5)
    m.put(strings([root + 12, root + 19, root + 24, root + 28, root + 31], left + 0.4, 0.06, 1.4, (2800, 1300)), at, 0.40, wet=0.55)
    m.put(choir([root + 24, root + 28, root + 31], left + 0.3, 0.1, 1.3), at, 0.36, wet=0.65)
    tune(m, at + 0.1, 0.16, 0.17, (74, 78, 81, 86), 2.6)
    f.put(sfx(bright, 0, 0.8), at, 0.7, 0.0, 0.5)
    f.put(sfx("status_on", 2, 0.8), at + 0.05, 0.45, 0.0, 0.5)


def pulse(m, a, b, q, roots, k0=0.35, k1=0.75):
    """Light running eighths, two bars to a root, from `a` to `b`."""
    fig = (0, 7, 12, 7, 16, 12, 7, 12)
    n = int(round((b - a) / (q / 2)))
    for i in range(n):
        at = a + i * q / 2
        k = k0 + (k1 - k0) * i / max(n - 1, 1)
        root = roots[(i // 8) % len(roots)]
        m.put(pluck(root + 12 + fig[i % 8], bright=1500 + 2600 * k), at, 0.16 + 0.2 * k, 0.35 * (-1) ** i, 0.25)
        if i % 8 == 0:
            secs = min(4 * q, b - at)
            m.put(strings([root, root + 12, root + 16, root + 19], secs + 0.15, 0.08, 0.2, (700 + 900 * k, 1500 + 900 * k)), at, 0.22 + 0.12 * k, wet=0.45)
            m.put(brass([root - 12], secs, 0.06, 0.2, 900), at, 0.22 * k + 0.1, wet=0.3)
        if i % 4 == 0:
            m.put(drum(54, 0.3, 0.6, 0.9), at, 0.28 + 0.34 * k, 0.0, 0.2)
        elif i % 4 == 2:
            m.put(drum(96, 0.14, 0.9, 0.4), at, 0.12 + 0.2 * k, 0.25, 0.25)


def strike(m, f, at):
    f.put(sfx("whoosh_heavy", 2, 0.9), at - 0.22, 0.6, -0.2, 0.25)
    f.put(sfx("slam_heavy", 0, 1.0), at, 0.75, 0.0, 0.3)
    f.put(sfx("flash_blast", 1, 0.8), at, 0.4, 0.0, 0.4)
    m.put(drum(48, 0.6, 0.8, 1.5), at, 0.8, wet=0.35)
    m.put(boom(1.8, 46), at, 0.45, wet=0.35)


def last(m, f, at, end):
    left = end - at
    m.put(drum(50, 0.5, 0.7, 1.4), at, 0.55, wet=0.35)
    m.put(strings([38, 50, 57, 62, 66, 69], left, 0.25, 2.0, (2600, 900)), at, 0.42, wet=0.55)
    m.put(brass([38, 45, 50, 54], left - 0.6, 0.2, 1.8, 2200), at, 0.32, wet=0.5)
    m.put(choir([62, 66, 69, 74], left, 0.5, 1.8), at, 0.36, wet=0.65)
    tune(m, at + 0.45, 0.24, 0.18, (74, 78, 81, 86), 2.6)


# ---------------------------------------------------------------- the Starhook: air, height, one star after another

def hook(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    take, edge, throw, grab, land, run = b["TAKE"], b["EDGE"], b["THROW"], b["GRAB"], b["LAND"], b["RUN"]
    foe, pull, torn, hit, pose = b["FOE"], b["PULL"], b["TORN"], b["HIT"], b["POSE"]
    for at, secs in ((0.0, 5.0), (edge - 0.3, 4.4), (run, 5.6), (pose - 0.4, end - pose)):
        f.put(gust(secs, 700, 420), at, 0.13, 0.3, 0.3)
    # The altar.
    m.put(drone(38, take + 0.2, 0.9, 0.3), 0.0, 0.34)
    m.put(strings([57, 62, 64], take, 1.0, 0.15, (500, 1900)), 0.0, 0.22, wet=0.55)
    m.put(bell(81, 2.8), 0.5, 0.12, -0.3, 0.8)
    m.put(bell(76, 2.8), b["REACH"], 0.14, 0.3, 0.8)
    m.put(suck(strings([62, 69], 0.8, 0.05, 0.5, (1600, 700))), take - 0.8, 0.18, wet=0.4)
    m.put(riser(1.1, 400, 5200), take - 1.1, 0.16)
    steps(f, "step_stone", 0.12, 1.35, 0.42, 0.22, 0.9)
    f.put(sfx("star_node_charge", 0, 1.0), take - 0.9, 0.35, 0.0, 0.5)
    yours(m, f, take, edge, 38, "star_flare")
    # The gap.
    steps(f, "step_stone", edge + 0.05, edge + 0.6, 0.24, 0.26, 0.9)
    m.put(strings([45, 57, 62], throw - edge + 0.1, 0.4, 0.1, (500, 1700)), edge, 0.26, wet=0.45)
    m.put(drum(54, 0.4), edge + 0.7, 0.4)
    m.put(riser(throw - edge - 0.6, 300, 4200), edge + 0.6, 0.14)
    m.put(drum(50, 0.5, 0.7), throw, 0.6)
    m.put(brass([38, 45, 50, 54], run - throw, 0.05, 0.4, 2400), throw + 0.2, 0.34, wet=0.45)
    m.put(strings([50, 57, 62, 66, 69], run - throw, 0.1, 0.4, (2600, 1300)), throw + 0.2, 0.34, wet=0.5)
    for i, (t0, t1) in enumerate([(throw, grab)] + list(zip(b["THROWS"], b["GRABS"]))):
        f.put(sfx("hook_throw", i % 5, 1.0), t0, 0.75, -0.15, 0.25)
        f.put(sfx("hook_latch", i % 5, 1.0), t0 + 0.17, 0.62, 0.2, 0.35)
        f.put(sfx("whoosh", i % 5, 0.85), t0 + 0.2, 0.55, 0.2 * (-1) ** i, 0.3)
        m.put(bell(SHARD[i], 2.6), t1, 0.26, 0.2 * (-1) ** i, 0.6)
        m.put(bell(SHARD[i] + 12, 1.8), t1, 0.10, -0.2 * (-1) ** i, 0.7)
        m.put(drum(56, 0.35, 0.6), t1, 0.45)
    for at in (land, b["LAND2"]):
        f.put(sfx("step_stone", 3, 0.7), at, 0.5, 0.0, 0.2)
        f.put(sfx("star_land", 1, 1.2), at, 0.22, 0.0, 0.3)
    # Three in a row.
    steps(f, "step_stone", run, b["THROWS"][0] - 0.05, 0.22, 0.26, 0.9)
    pulse(m, run, foe - 0.35, 0.5, (38, 43), 0.35, 0.9)
    m.put(riser(1.6, 400, 6000), b["GRABS"][2] - 1.6, 0.2)
    m.put(choir([62, 66, 69], b["LAND2"] - b["GRABS"][1], 0.4, 0.4), b["GRABS"][1], 0.34, wet=0.6)
    # The shell.
    m.put(drone(33, pull - foe + 0.3, 0.3, 0.2), foe, 0.36)
    m.put(strings([45, 46, 52], pull - foe, 0.5, 0.1, (400, 1500)), foe, 0.22, wet=0.45)
    for i in range(3):
        m.put(drum(50, 0.5, 0.5), foe + 0.1 + 0.46 * i, 0.34 + 0.06 * i)
    f.put(sfx("hook_throw", 2, 0.95), pull, 0.8, -0.2, 0.25)
    f.put(sfx("hook_latch", 3, 0.9), pull + 0.14, 0.7, 0.3, 0.3)
    f.put(sfx("shell_tear", 0, 1.0), torn, 0.95, 0.25, 0.35)
    f.put(sfx("whoosh", 1, 0.7), torn + 0.1, 0.4, -0.1, 0.3)
    f.put(sfx("step_stone", 6, 0.6), torn + 0.42, 0.5, -0.4, 0.25)
    m.put(brass([33, 45, 52, 57], 1.1, 0.02, 0.5, 2600), torn, 0.44, wet=0.4)
    m.put(drum(48, 0.6, 0.8, 1.4), torn, 0.7)
    m.put(strings([45, 57, 61, 64], hit - torn, 0.3, 0.03, (700, 4200), 0.4), torn, 0.34, wet=0.4)
    steps(f, "step_stone", hit - 0.8, hit - 0.3, 0.16, 0.3, 0.9)
    strike(m, f, hit)
    m.put(brass([38, 50, 57, 62], pose - hit, 0.02, 0.6, 2800), hit, 0.44, wet=0.45)
    last(m, f, pose, end)
    return m.master(-22.5), f.master(-24.0)


# ---------------------------------------------------------------- the Sunlens: slow gold, a hum that is always there while you hold

def lens(b):
    end = b["END"]
    m, f = Track(end), Track(end)
    take, dial, glass, bend, night, lions, hit, pose = (b[k] for k in ("TAKE", "DIAL", "GLASS", "BEND", "NIGHT", "LIONS", "HIT", "POSE"))
    # The Solarch goes down, and its light comes over.
    f.put(sfx("lion_roar", 0, 0.72), 0.05, 0.7, 0.2, 0.6)
    f.put(sfx("slam_heavy", 1, 0.75), b["FALL"] + 0.75, 0.75, 0.15, 0.4)
    m.put(drone(33, take, 0.4, 0.4), 0.0, 0.4)
    m.put(brass([33, 40, 45], 1.5, 0.1, 0.8, 1300), 0.1, 0.32, wet=0.5)
    m.put(drum(46, 0.7, 0.5, 1.5), b["FALL"] + 0.75, 0.6, wet=0.4)
    s = b["STREAM"]
    f.put(sfx("star_drain", 0, 1.0), s, 0.6, 0.2, 0.5)
    f.put(sfx("status_on", 0, 0.6), s, 0.4, 0.3, 0.5)
    m.put(strings([57, 61, 64, 69], take - s, 0.5, 0.05, (600, 4200), 0.3), s, 0.36, wet=0.5)
    m.put(riser(take - s, 300, 6500), s, 0.22)
    for i, n in enumerate((69, 73, 76, 81, 85, 88)):
        m.put(bell(n, 1.6), s + 0.2 + 0.18 * i, 0.08 + 0.012 * i, 0.4 * (-1) ** i, 0.7)
    yours(m, f, take, dial, 38, "sun_flare")
    # Every use has the hum of the glass under it, for as long as the button is held.
    holds = ((b["AIM"], b["LIT"] + 0.55), (b["AIM2"], b["BURNT"] + 0.15), (b["AIM3"], b["LIT3"] + 0.7), (b["AIM4"], b["SHOWN"] + 0.4), (b["AIM5"], b["BLIND"] + 0.65))
    for i, (a, z) in enumerate(holds):
        f.put(sfx("sun_beam", i % 5, 1.0), a, 0.45, 0.0, 0.3)
        n = 0
        while a + 0.4 * n < z - 0.1:
            f.put(sfx("lens_hum", n % 5, 1.0 + 0.05 * n), a + 0.4 * n, 0.5, 0.0, 0.25)
            n += 1
        root = (38, 43, 45, 47, 38)[i]
        m.put(strings([root + 12, root + 19, root + 24, root + 28 - (i == 3)], z - a + 0.5, 0.15, 0.6, (900, 2600), 0.6), a, 0.32, wet=0.5)
        m.put(drum(54, 0.4, 0.6), a, 0.45)
    for a, z in ((dial, night), (night, pose)):
        m.put(drone(38 if a == dial else 35, z - a, 0.8, 0.6), a, 0.2)
    pulse(m, dial, dial + 6 * 0.575 - 0.05, 0.575, (38, 43), 0.2, 0.4)
    pulse(m, glass, bend - 0.2, 0.575, (43, 45), 0.3, 0.55)
    pulse(m, bend, night - 0.3, 0.575, (45, 38), 0.35, 0.6)
    steps(f, "step_stone", dial + 0.05, dial + 0.6, 0.24, 0.26, 0.9)
    steps(f, "step_stone", glass + 0.02, glass + 0.45, 0.2, 0.24, 0.9)
    for at, v in ((b["LIT"], 0), (b["LIT3"], 2)):
        f.put(sfx("moon_chime", v, 1.0), at, 0.7, 0.1, 0.5)
        f.put(sfx("gate_open", v, 0.9), at + 0.12, 0.7, 0.1, 0.35)
        m.put(bell(86, 2.4), at, 0.2, 0.0, 0.7)
        m.put(bell(81, 2.4), at + 0.12, 0.16, 0.2, 0.7)
    q = b["BURNT"]
    f.put(fire(q - b["AIM2"], 0.9, 0.05), b["AIM2"] + 0.1, 0.26, 0.0, 0.25)
    m.put(riser(q - b["AIM2"], 400, 6500), b["AIM2"], 0.2)
    f.put(sfx("glass_burn", 0, 1.0), q, 0.95, 0.0, 0.35)
    m.put(drum(50, 0.5, 0.7, 1.2), q, 0.65, wet=0.3)
    f.put(sfx("mirror_notch", 1, 1.0), b["AIM3"] + 0.05, 0.5, -0.1, 0.4)
    f.put(sfx("mirror_notch", 3, 1.12), b["AIM3"] + 0.17, 0.5, 0.35, 0.4)
    # Night: nothing, then a star.
    f.put(gust(lions - night, 700, 420), night, 0.14, -0.3, 0.3)
    m.put(strings([59, 66, 71], lions - night, 0.6, 0.4, (500, 1500)), night, 0.18, wet=0.6)
    at = b["SHOWN"]
    f.put(sfx("star_flare", 2, 1.0), at, 0.6, 0.2, 0.5)
    tune(m, at, 0.11, 0.2)
    # Lions.
    f.put(sfx("lion_roar", 2, 1.0), lions + 0.1, 0.75, 0.3, 0.4)
    f.put(sfx("lion_roar", 3, 0.9), lions + 0.35, 0.5, -0.3, 0.4)
    q = 0.4
    for i in range(int((b["BLIND"] - lions) / (q / 2))):
        m.put(drum(58 if i % 2 == 0 else 84, 0.25, 0.7, 0.7), lions + i * q / 2, 0.3 + 0.05 * i, 0.15 * (-1) ** i)
        f.put(sfx("step_stone", i % 12, 0.65), lions + i * q / 2 + 0.05, 0.3, 0.4 * (-1) ** i, 0.2)
    m.put(brass([33, 45, 46], b["BLIND"] - lions, 0.3, 0.1, 1900), lions, 0.3, wet=0.4)
    f.put(sfx("sun_flare", 1, 1.0), b["BLIND"], 0.8, 0.0, 0.4)
    f.put(sfx("status_on", 3, 0.9), b["BLIND"] + 0.05, 0.5, 0.3, 0.4)
    f.put(sfx("status_on", 4, 0.85), b["BLIND"] + 0.27, 0.45, -0.3, 0.4)
    f.put(sfx("lion_roar", 4, 1.25), b["BLIND"] + 0.12, 0.34, 0.2, 0.4)
    m.put(strings([45, 57, 61, 64, 69], hit - b["BLIND"], 0.3, 0.03, (700, 4600), 0.4), b["BLIND"], 0.38, wet=0.45)
    m.put(riser(1.2, 400, 6000), hit - 1.2, 0.2)
    steps(f, "step_stone", hit - 0.75, hit - 0.3, 0.16, 0.3, 0.9)
    strike(m, f, hit)
    m.put(brass([38, 50, 57, 62], pose - hit, 0.02, 0.6, 2800), hit, 0.44, wet=0.45)
    last(m, f, pose, end)
    return m.master(-22.5), f.master(-24.0)


def main(argv):
    out = OUT
    if "--out" in argv:
        i = argv.index("--out")
        out = argv[i + 1]
        del argv[i:i + 2]
    os.makedirs(out, exist_ok=True)
    for film in argv or ["hook", "lens"]:
        for part, x in zip(("score", "fx"), {"hook": hook, "lens": lens}[film](beats(film))):
            path = os.path.join(out, "tool_%s_%s.ogg" % (TOOL[film], part))
            sf.write(path, x, SR, format="OGG", subtype="VORBIS")
            print("%-26s %.1fs  peak %.2f  rms %.1f dB  %d KB" % (os.path.basename(path), len(x) / SR, np.abs(x).max(),
                  10 * np.log10(np.mean(x ** 2)), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main(sys.argv[1:])
