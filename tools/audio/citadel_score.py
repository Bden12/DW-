#!/usr/bin/env python3
"""The sound track of the Orrery Citadel's opening film (step 673), with the instruments of evolution_score.py.

    python3 tools/audio/citadel_score.py [--out DIR]

Writes assets/audio/cinematics/citadel_opens_score.ogg (the Music volume) and citadel_opens_fx.ogg (the Effects volume).
The times are the consts of scripts/cinematics/citadel_film.gd: move a beat there and bake again.
Each seal answers with a note of the falling shard's tune (A, D, E); its ring takes it up an octave higher, and the dial closes the chord on D.
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evolution_score import (OUT, ROOT, SR, Track, bell, boom, brass, choir, drone, drum, gust, pluck, riser,  # noqa: E402
                             sf, sfx, strings, suck)
from title_score import SHARD, tune  # noqa: E402


def beats():
    src = open(os.path.join(ROOT, "scripts", "cinematics", "citadel_film.gd"), encoding="utf8").read()
    out = {k: float(v) for k, v in re.findall(r"^const (\w+) := ([\d.]+)", src, re.M)}
    for k, v in re.findall(r"^const (\w+) := \[([-\d., ]+)\]", src, re.M):
        out[k] = [float(x) for x in v.split(",")]
    return out


def film(b):
    end, rise, align, opens, wide, name = b["END"], b["RISE"], b["ALIGN"], b["OPEN"], b["WIDE"], b["NAME"]
    m, f = Track(end), Track(end)
    f.put(gust(5.0, 700, 420), 0.0, 0.13, 0.3, 0.3)
    f.put(gust(end - wide, 700, 420), wide, 0.13, -0.2, 0.3)
    # Before the shut gate.
    m.put(drone(38, rise + 0.4, 0.6, 0.4), 0.0, 0.32)
    m.put(strings([50, 57], rise + 0.2, 0.6, 0.3, (500, 1500)), 0.0, 0.2, wet=0.55)
    for i, at in enumerate(b["LIT"]):
        m.put(bell(SHARD[i], 2.6), at, 0.24, (-0.4, 0.4, 0.0)[i], 0.65)
        f.put(sfx("status_on", i, 0.9 + 0.1 * i), at, 0.34, (-0.4, 0.4, 0.0)[i], 0.5)
    # They leave.
    for i in range(3):
        at = rise + 0.12 * i
        f.put(sfx("hook_throw", i, 0.8 + 0.08 * i), at, 0.4, (-0.4, 0.4, 0.0)[i], 0.45)
    f.put(sfx("whoosh_heavy", 1, 1.1), rise + 0.1, 0.45, 0.0, 0.4)
    m.put(riser(b["WAKE"][0] - rise, 300, 4800), rise, 0.16)
    m.put(strings([50, 57, 62], b["WAKE"][0] - rise + 0.1, 0.2, 0.15, (700, 2600)), rise, 0.28, wet=0.5)
    # Ring by ring; the bass climbs under them.
    for i, at in enumerate(b["WAKE"]):
        till = (b["WAKE"] + [align])[i + 1]
        side = (-0.3, 0.3, 0.0)[i]
        m.put(bell(SHARD[i] + 12, 2.8), at, 0.3, side, 0.65)
        m.put(drum(50 + 3 * i, 0.5, 0.6, 1.2), at, 0.5, wet=0.3)
        m.put(brass([(38, 43, 45)[i], (50, 55, 57)[i], (57, 62, 64)[i]], till - at + 0.1, 0.04, 0.2, 1500 + 400 * i), at, 0.26 + 0.05 * i, wet=0.45)
        m.put(choir([(62, 67, 69)[i], (66, 71, 73)[i]], till - at + 0.2, 0.1, 0.3), at, 0.2 + 0.06 * i, wet=0.65)
        f.put(sfx("star_flare", i, 0.75 + 0.1 * i), at, 0.5, side, 0.5)
        f.put(sfx("mirror_notch", i, 0.6), at + 0.16, 0.45, side, 0.45)
    for k in range(8):
        m.put(pluck((62, 69, 74, 78)[k % 4], bright=2600), align - 0.8 + 0.1 * k, 0.1 + 0.03 * k, 0.3 * (-1) ** k, 0.3)
    m.put(suck(strings([57, 61, 64], 0.7, 0.05, 0.4, (1600, 700))), align - 0.7, 0.2, wet=0.4)
    # One dial.
    f.put(sfx("gate_open", 0, 0.6), align - 0.05, 0.55, 0.0, 0.5)
    f.put(sfx("moon_chime", 0, 0.8), align, 0.6, 0.0, 0.55)
    m.put(boom(3.0, 42), align, 0.6, wet=0.4)
    m.put(brass([38, 45, 50, 57], opens - align, 0.03, 0.3, 2600), align, 0.38, wet=0.5)
    m.put(strings([50, 57, 62, 66, 69], opens - align, 0.05, 0.3, (2600, 1400)), align, 0.34, wet=0.5)
    # The door, and the stair behind it.
    f.put(sfx("gate_open", 2, 0.55), opens, 0.8, 0.0, 0.45)
    f.put(sfx("slam_heavy", 1, 0.6), opens + 0.02, 0.45, 0.0, 0.45)
    f.put(sfx("status_on", 4, 0.7), opens + 0.05, 0.35, 0.0, 0.5)
    m.put(drum(48, 0.6, 0.7, 1.5), opens, 0.65, wet=0.35)
    m.put(brass([43, 50, 55, 59], name - opens, 0.15, 0.2, 2400), opens, 0.34, wet=0.5)
    m.put(strings([43, 55, 62, 67, 71], name - opens, 0.2, 0.2, (1200, 3400), 0.5), opens, 0.34, wet=0.5)
    m.put(choir([67, 71, 74], name - opens, 0.3, 0.2), opens, 0.28, wet=0.65)
    for k in range(15):   # step after step
        at = opens + 0.55 + 0.165 * k
        m.put(bell((62, 64, 66, 69, 71)[k % 5] + 12 * (k // 5), 1.4), at, 0.09, -0.35 + 0.05 * k, 0.6)
        f.put(sfx("step_stone", k % 12, 0.8 + 0.02 * k), at, 0.2, -0.35 + 0.05 * k, 0.4)
    m.put(riser(name - wide + 0.5, 400, 6000), wide - 0.5, 0.18)
    # The name.
    left = end - name
    f.put(sfx("flash_blast", 1, 0.7), name, 0.35, 0.0, 0.5)
    m.put(boom(2.8, 40), name, 0.65, wet=0.4)
    m.put(drum(48, 0.6, 0.8, 1.5), name, 0.7, wet=0.35)
    m.put(brass([38, 45, 50, 54, 57], left, 0.03, 1.9, 2900), name, 0.44, wet=0.5)
    m.put(strings([38, 50, 57, 62, 66, 69, 74], left, 0.05, 2.0, (3000, 900)), name, 0.42, wet=0.55)
    m.put(choir([62, 66, 69, 74], left, 0.1, 1.9), name, 0.4, wet=0.65)
    tune(m, name + 0.15, 0.2, 0.18, (74, 78, 81, 86), 2.6)
    return m.master(-22.5), f.master(-24.0)


def main(argv):
    out = argv[argv.index("--out") + 1] if "--out" in argv else OUT
    os.makedirs(out, exist_ok=True)
    for part, x in zip(("score", "fx"), film(beats())):
        path = os.path.join(out, "citadel_opens_%s.ogg" % part)
        sf.write(path, x, SR, format="OGG", subtype="VORBIS")
        print("%-26s %.1fs  peak %.2f  rms %.1f dB  %d KB" % (os.path.basename(path), len(x) / SR, np.abs(x).max(),
              10 * np.log10(np.mean(x ** 2)), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main(sys.argv[1:])
