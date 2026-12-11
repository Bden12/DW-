#!/usr/bin/env python3
"""Numbers for sounds you can't hear (the sfx-rework skill): a sanity check, never a verdict.

    python3 tools/audio/sfx_measure.py NAME [NAME ...] [--ref origin/main] [--old-wav DIR]

For each sound, new (rendered now by sfx_forge) and old (baked at --ref, else --old-wav):
  length, peak, loudness (peak 50 ms RMS), energy share below 150 Hz / 150-1k / 1-6k / above 6k,
  and how much the first 25 ms differs across variants (attack time and brightness, mean ± spread:
  a small spread means every variant *starts* the same, which the ear catches first).
Then, across the names given, the closest pairs (octave-band balance + length): a small distance
means two sounds will read as the same sound. Round 2's weapon hits went 2.88 -> 3.65 mean.
Watch for: >60 % below 150 Hz (drowned in its own thump), attack spread under ~2 ms on anything
that repeats (steps, swings), a closest pair under ~1.0 in a family that should differ.
"""
import argparse
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sfx_forge as F  # noqa: E402
import listen_page as L  # noqa: E402

SR = F.SR
EDGES = [30, 80, 160, 320, 640, 1280, 2560, 5120, 10240, 20000]


def bands(x):
    X = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    tot = X.sum() + 1e-12
    return [100 * X[(f >= lo) & (f < hi)].sum() / tot for lo, hi in ((0, 150), (150, 1000), (1000, 6000), (6000, SR))]


def onset(x):
    a = np.abs(x)
    i = int(np.argmax(a > a.max() * 0.05))
    seg = x[i:i + int(0.025 * SR)]
    X = np.abs(np.fft.rfft(seg, 2048)) ** 2
    f = np.fft.rfftfreq(2048, 1 / SR)
    e = np.cumsum(seg ** 2)
    return (f * X).sum() / (X.sum() + 1e-12), np.argmax(e > 0.5 * e[-1]) / SR * 1000


def feat(x):
    X = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    b = np.array([X[(f >= lo) & (f < hi)].sum() for lo, hi in zip(EDGES, EDGES[1:])])
    b = 10 * np.log10(b / b.sum() + 1e-9)
    e = x * x
    c = np.cumsum(e) / e.sum()
    return np.concatenate([b / 10, [np.searchsorted(c, 0.9) / SR * 10]])


def describe(xs):
    xs = [x for x in xs if x is not None]
    if not xs:
        return None, "none"
    x = xs[0]
    b = bands(x)
    on = np.array([onset(v) for v in xs])
    return np.mean([feat(v) for v in xs], axis=0), (
        "%.2fs pk %.2f %5.1f dB | <150 %2.0f%% mid %2.0f%% 1-6k %2.0f%% >6k %2.0f%% | attack %4.1f±%3.1f ms, bright %4.0f±%4.0f Hz"
        % (len(x) / SR, np.abs(x).max(), F.short_rms_db(x), *b, on[:, 1].mean(), on[:, 1].std(), on[:, 0].mean(), on[:, 0].std()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="+")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--old-wav", default="")
    args = ap.parse_args()
    fe = {"old": {}, "new": {}}
    for n in args.names:
        nv = L.variants(n)
        for kind in ("old", "new"):
            f, text = describe([L.get(kind, n, v, args) for v in range(nv)])
            if f is not None:
                fe[kind][n] = f
            print("%-18s %s %s" % (n, kind, text))
    for kind in ("old", "new"):
        names = list(fe[kind])
        if len(names) < 3:
            continue
        d = {a: min((np.linalg.norm(fe[kind][a] - fe[kind][b]), b) for b in names if b != a) for a in names}
        allp = [np.linalg.norm(fe[kind][a] - fe[kind][b]) for a in names for b in names if a < b]
        print("%s: mean distance %.2f; closest: %s" % (kind, np.mean(allp), ", ".join(
            "%s~%s %.2f" % (a, d[a][1], d[a][0]) for a in sorted(names, key=lambda a: d[a][0])[:6])))


if __name__ == "__main__":
    main()
