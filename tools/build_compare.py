#!/usr/bin/env python3
"""Compare build presets from balance runs (plan row B15 part 2, GDD 22 Economy targets).

Usage: python3 tools/build_compare.py /tmp/br/*.log      (logs of  balance_run.gd -- --spire --build <id>)
One row per preset (the "build" field of the BALANCE line; old logs count as `none`), medians over its runs:
Normal and Hard run time, the two boss fights, median time to kill and hits to kill over every kill, damage taken
as a share of max HP (the bot's own: Normal / Hard dungeon rooms and the dodger and skilled readings), would-be
KOs and disks used. A row more than 25% from `none` on a column is flagged with * (see GDD 22: always best / useless).
"""
import json
import statistics
import sys
from collections import defaultdict


def med(xs):
    return statistics.median(xs) if xs else float("nan")


def load(paths):
    runs = []
    for p in paths:
        with open(p, errors="replace") as f:
            for line in f:
                if line.startswith("BALANCE {"):
                    runs.append(json.loads(line[len("BALANCE "):]))
    return runs


def row(rs):
    def kills(mode):
        return [k for r in rs for k in r["kills"] if k["area"].startswith(mode)]
    def taken(mode, key):
        return [sum(h.get(key, 0.0) for a, h in r["hits"].items() if a.startswith(mode) and a != mode + "boss") * 100 for r in rs]
    def sim(name, seg):
        out = []
        for r in rs:
            s = r["sims"].get(name)
            if s:
                runs = s["runs"] + [{"kos": s["kos"], "disks": s["disks_used"]}]
                if seg < len(runs):
                    out.append(len(runs[seg]["kos"]))
        return out
    nk, hk = kills("N:"), kills("H:")
    return {
        "n": len(rs),
        "N run s": med([r["normal_run"] for r in rs]),
        "N boss s": med([r["boss_time"].get("boss", 0.0) for r in rs]),
        "H run s": med([r["hard_run"] for r in rs]),
        "H boss s": med([r["hard_boss_time"].get("boss", 0.0) for r in rs]),
        "N ttk s": med([k["t"] for k in nk]),
        "H ttk s": med([k["t"] for k in hk]),
        "N hits": med([k["hits"] for k in nk if k.get("hits", 0) > 0]),
        "H hits": med([k["hits"] for k in hk if k.get("hits", 0) > 0]),
        "N taken %": med(taken("N:", "all")),
        "H taken %": med(taken("H:", "all")),
        "N skilled %": med(taken("N:", "skilled")),
        "H skilled %": med(taken("H:", "skilled")),
        "N KO dodger": med(sim("dodger", 1)),
        "H KO dodger": med(sim("dodger", 2)),
    }


def main():
    by = defaultdict(list)
    for r in load(sys.argv[1:]):
        by[r.get("build") or "none"].append(r)
    if not by:
        print("no runs")
        return
    rows = {b: row(rs) for b, rs in by.items()}
    cols = [c for c in next(iter(rows.values())) if c != "n"]
    base = rows.get("none")
    print(f"{'build':18} runs " + " ".join(f"{c:>11}" for c in cols))
    for b in sorted(rows, key=lambda x: (x != "none", x)):
        r = rows[b]
        cells = []
        for c in cols:
            v = r[c]
            flag = ""
            if base and b != "none" and base[c] and v == v and abs(v - base[c]) / abs(base[c]) > 0.25:
                flag = "*"
            cells.append(f"{v:10.1f}{flag or ' '}")
        print(f"{b:18} {r['n']:4} " + " ".join(cells))


if __name__ == "__main__":
    main()
