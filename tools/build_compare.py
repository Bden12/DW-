#!/usr/bin/env python3
"""Compare build presets from balance runs (plan row B15 part 2, GDD 22 Economy targets).

Usage: python3 tools/build_compare.py /tmp/br/*.log      (logs of  balance_run.gd -- --spire --build <id>)
One row per preset (the "build" field of the BALANCE line; old logs count as `none`), medians over its runs:
Normal and Hard run time, the two boss fights, median time to kill and hits to kill over every kill, damage taken
as a share of max HP (the bot's own: Normal / Hard dungeon rooms and the dodger and skilled readings), would-be
KOs and disks used. A cell more than 25% from the median of the builds (probes and `none` apart) is flagged with *; Hard columns use only the Hard runs that finished (H timeouts counts the rest) (see GDD 22: always best / useless).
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


def hard_ok(r):
    """A Hard run that finished (the run time is -1 when the bot timed out or stalled)."""
    return r.get("hard_run", -1.0) > 0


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
    hs = [r for r in rs if hard_ok(r)]
    return {
        "n": len(rs),
        "N run s": med([r["normal_run"] for r in rs]),
        "N boss s": med([r["boss_time"].get("boss", 0.0) for r in rs]),
        "H run s": med([r["hard_run"] for r in hs]),
        "H boss s": med([r["hard_boss_time"].get("boss", 0.0) for r in hs]),
        "N ttk s": med([k["t"] for k in nk]),
        "H ttk s": med([k["t"] for r in hs for k in r["kills"] if k["area"].startswith("H:")]),
        "N hits": med([k["hits"] for k in nk if k.get("hits", 0) > 0]),
        "H hits": med([k["hits"] for r in hs for k in r["kills"] if k["area"].startswith("H:") and k.get("hits", 0) > 0]),
        "N taken %": med(taken("N:", "all")),
        "H taken %": med([x for r, x in zip(rs, taken("H:", "all")) if hard_ok(r)]),
        "N skilled %": med(taken("N:", "skilled")),
        "H skilled %": med([x for r, x in zip(rs, taken("H:", "skilled")) if hard_ok(r)]),
        "N KO dodger": med(sim("dodger", 1)),
        "H KO dodger": med(sim("dodger", 2)),
        "H timeouts": len(rs) - len(hs),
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
    # flag against the median of the builds (GDD 22: "always best / useless" is among builds), `none` is shown apart
    builds = [b for b in rows if b != "none" and "probe" not in b]
    base = {c: med([rows[b][c] for b in builds]) for c in cols} if len(builds) >= 3 else rows.get("none")
    print(f"{'build':18} runs " + " ".join(f"{c:>11}" for c in cols))
    for b in sorted(rows, key=lambda x: (x != "none", x)):
        r = rows[b]
        cells = []
        for c in cols:
            v = r[c]
            flag = ""
            if base and b != "none" and c != "H timeouts" and base[c] and v == v and abs(v - base[c]) / abs(base[c]) > 0.25:
                flag = "*"
            cells.append(f"{v:10.1f}{flag or ' '}")
        print(f"{b:18} {r['n']:4} " + " ".join(cells))


if __name__ == "__main__":
    main()
