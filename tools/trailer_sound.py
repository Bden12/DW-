#!/usr/bin/env python3
"""How far the game's sound pokes over the music in each trailer shot, by pitch band (skill `trailer`, "Sound").
Prints, per band, the loud moments (95th percentile of 50 ms slices) of the game's sound minus the music's
middle level, in dB: above a few dB it will be heard over the music. The average level hides short clicks.
Usage: python3 tools/trailer_sound.py <clip dir>
"""
import os
import sys

import numpy as np

import trailer_cut as T

BANDS = ((20, 200), (200, 2000), (2000, 12000))


def band(x, lo, hi):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / T.RATE)
    spec[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(spec, len(x))


def slices(x):
    w = T.RATE // 20
    return 20 * np.log10(np.sqrt(np.array([(x[i:i + w] ** 2).mean() for i in range(0, len(x) - w, w)])) + 1e-6)


def main():
    src = sys.argv[1]
    music = T.read_music(sum(c[2] for c in T.CUT) * T.BEAT).mean(axis=0) * 0.95
    print(f"{'shot':12}{'lows':>7}{'mids':>7}{'highs':>7}")
    at = 0.0
    for c in T.CUT:
        d = c[2] * T.BEAT
        if c[6] > -90 and os.path.exists(os.path.join(src, c[0] + ".avi")):
            rec = int(open(os.path.join(src, c[0] + ".rec")).read()) / T.FPS
            game = T.game_sound([c], [rec], [0.0], [d], src, d).mean(axis=0)
            bed = music[int(at * T.RATE):][:len(game)]
            print(f"{c[0]:12}" + "".join(f"{np.percentile(slices(band(game, *b)), 95) - np.median(slices(band(bed, *b))):7.1f}" for b in BANDS))
        at += d


if __name__ == "__main__":
    main()
