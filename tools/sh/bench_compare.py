#!/usr/bin/env python3
"""Compare two benchmark reports (tools/benchmark.gd JSON): python3 tools/sh/bench_compare.py old.json new.json

Prints each scenario's numbers side by side with the change. Counts (draw calls, objects,
triangles) are comparable across machines; timings only between runs on the same machine and
settings. Flags a regression: timings more than 10% worse, counts more than 5% higher."""
import json
import sys

KEYS = [  # key, label, higher_is_worse, is_timing
    ("fps_avg", "fps avg", False, True),
    ("fps_1pct_low", "fps 1% low", False, True),
    ("frame_ms_p99", "ms p99", True, True),
    ("gpu_ms_avg", "GPU ms", True, True),
    ("process_ms_avg", "script ms", True, True),
    ("draw_calls_avg", "draw calls", True, False),
    ("objects_avg", "objects", True, False),
    ("primitives_avg", "triangles", True, False),
]


def main(a_path, b_path):
    a, b = (json.load(open(p)) for p in (a_path, b_path))
    same_machine = a.get("adapter") == b.get("adapter") and a.get("resolution") == b.get("resolution")
    print(f"old: {a.get('adapter')} {a.get('resolution')} off={a.get('off')} ({a.get('date')})")
    print(f"new: {b.get('adapter')} {b.get('resolution')} off={b.get('off')} ({b.get('date')})")
    if not same_machine:
        print("note: different machine or resolution - compare the counts only")
    old = {s["scenario"]: s for s in a["scenarios"]}
    bad = 0
    print("| scenario | metric | old | new | change |")
    print("|---|---|---|---|---|")
    for s in b["scenarios"]:
        o = old.get(s["scenario"])
        if not o:
            continue
        for key, label, worse_up, timing in KEYS:
            x, y = o.get(key, 0.0), s.get(key, 0.0)
            ch = (y - x) / x * 100.0 if x else 0.0
            limit = 10.0 if timing else 5.0
            regress = (ch > limit if worse_up else ch < -limit) and (same_machine or not timing)
            bad += regress
            print(f"| {s['scenario']} | {label} | {x:.1f} | {y:.1f} | {ch:+.1f}%{' REGRESSION' if regress else ''} |")
    print(f"{bad} regression(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1], sys.argv[2]))
