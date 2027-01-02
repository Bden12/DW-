#!/usr/bin/env python3
"""Step 621: one scorecard. Plays the bot on fixed seeds and holds what it measured against tools/balance_targets.json.

  . tools/sh/env.sh
  python tools/balance_card.py [sets=normal,hard] [seeds=8] [jobs=6] [hands=skilled]      seeds= overrides every set's own number
  python tools/balance_card.py show [sets=..]       only what is already played for the game as it is now
  python tools/balance_card.py sets                 the parts of the game it can play, and their targets

ON     the mean is inside the target
HIGH / LOW     outside it, and so is the whole 90% range: real
high? / low?   outside it, but the range reaches in: more seeds would tell
"drift" lines are how the game stood when they were written down, not goals (targets file, `from`).
Falls are printed under each part and never judged (step 712, owner): a count can show a fault, it can't say how hard a fight should be.
"""
import json, os, re, statistics as st, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_lab as lab

TARGETS = os.path.join(lab.ROOT, "tools", "balance_targets.json")
TABLES = os.path.join(lab.LAB, "tables.json")
FROM = {"owner": "goal (owner)", "model": "goal", "stands": "drift"}


def load(path=TARGETS):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def measure(run, what):
    """One number of one run: "falls", "disks", "level", "run_s", "taken N:a N:b" (% of max HP), "room N:a N:b" (the same, a room: for dungeons with
    different numbers of rooms), "falls_in N:boss", "time boss",
    "outside N:boss N:sluice" (% of max HP everywhere but there: a dungeon's whole walk)."""
    word, *areas = what.split()
    if word == "falls":
        return float(len(run["falls"]))
    if word == "falls_in":
        return float(sum(1 for f in run["falls"] if f["area"] in areas))
    if word == "disks":
        return float(run["disks_used"])
    if word == "level":
        return float(run["level_end"])
    if word == "run_s":
        return float(run["normal_run"])
    if word == "taken":
        return 100.0 * sum(run["hits"].get(a, {}).get("all", 0.0) for a in areas)
    if word == "room":
        return 100.0 * sum(run["hits"].get(a, {}).get("all", 0.0) for a in areas) / len(areas)
    if word == "outside":
        return 100.0 * sum(h.get("all", 0.0) for a, h in run["hits"].items() if a not in areas)
    if word == "time":
        return float(run["boss_time"].get(areas[0], 0.0))
    raise ValueError("unknown measure " + what)


def verdict(mean, lo, hi, want):
    a = -1e18 if want[0] is None else want[0]
    b = 1e18 if want[1] is None else want[1]
    if a <= mean <= b:
        return "ON"
    if mean > b:
        return "HIGH" if lo > b else "high?"
    return "LOW" if hi < a else "low?"


def off_by(mean, want):
    """How far outside, as a share of the edge it passed (0 inside); a count near 0 is measured against 1."""
    if want[1] is not None and mean > want[1]:
        return (mean - want[1]) / max(abs(want[1]), 1.0)
    if want[0] is not None and mean < want[0]:
        return (want[0] - mean) / max(abs(want[0]), 1.0)
    return 0.0


def causes(runs, areas, n=3):
    """What hurt most in these areas, a run: [(attacker | why, % of max HP)]."""
    total = {}
    for r in runs:
        for a in areas:
            for w, (share, _count) in r["hits"].get(a, {}).get("why", {}).items():
                total[w] = total.get(w, 0.0) + 100.0 * share / len(runs)
    return sorted(total.items(), key=lambda x: -x[1])[:n]


def tables():
    """The two tables that need no bot, once for each state of the game."""
    m = lab.mark({})
    have = load(TABLES) if os.path.exists(TABLES) else {}
    if have.get("mark") != m:
        have = {"mark": m}
        for name, args, line in [("hits", ["--script", "res://tools/hits_table.gd", "--", "save=res://tests/fixtures/spire_entry.json"], r"(\d+) below the minimum"),
                                 ("power", ["--fixed-fps", "60", "--script", "res://tools/power_table.gd"], r"(\d+) off target")]:
            p = subprocess.run([os.environ["GODOT"], "--headless", "--path", lab.ROOT, *args], capture_output=True, text=True, errors="replace", timeout=900)
            got = re.search(line, p.stdout)
            have[name] = int(got.group(1)) if got else None
        os.makedirs(lab.LAB, exist_ok=True)
        with open(TABLES, "w") as f:
            json.dump(have, f)
    return have


def score(results, targets, hands, table=None):
    """A row a target that could be measured: {id, mean, lo, hi, verdict, off, n, ...}. `results` = balance_lab.get's."""
    sets = targets["sets"]
    good = {}
    for name, s in sets.items():
        runs = results.get((s["args"], hands), {})
        good[name] = [r for r in runs.values() if not r["broken"]]
    rows = []
    for t in targets["targets"]:
        if "table" in t:
            v = (table or {}).get(t["table"])
            if v is not None:
                rows.append({**t, "mean": float(v), "lo": float(v), "hi": float(v), "n": 1, "causes": []})
            continue
        runs = good.get(t["set"], [])
        base = good.get(t["over"], []) if "over" in t else None
        if len(runs) < 3 or (base is not None and len(base) < 3):
            continue
        xs = [measure(r, t["measure"]) for r in runs]
        if base is None:
            draw = lambda rng, xs=xs: lab.again(rng, xs)
            mean = st.mean(xs)
        else:   # one set as so many times another
            ys = [measure(r, t.get("over_measure", t["measure"])) for r in base]   # the other set's rooms may have other names
            floor = 0.01
            mid = st.median if t.get("typical") else st.mean   # "typical": the middle run, so one fight the bot can't finish doesn't decide it
            draw = lambda rng, xs=xs, ys=ys, mid=mid: mid(rng.choices(xs, k=len(xs))) / max(mid(rng.choices(ys, k=len(ys))), floor)
            mean = mid(xs) / max(mid(ys), floor)
        lo, hi = lab.spread(draw)
        areas = t["measure"].split()[1:] if t["measure"].startswith(("taken", "room")) else []
        rows.append({**t, "mean": mean, "lo": lo, "hi": hi, "n": len(xs), "causes": causes(runs, areas), "draw": draw})
    for r in rows:
        r["verdict"] = verdict(r["mean"], r["lo"], r["hi"], r["want"])
        r["off"] = off_by(r["mean"], r["want"])
    return rows


def band(want):
    a, b = want
    return f"at most {b:g}" if a is None else (f"at least {a:g}" if b is None else (f"{a:g}" if a == b else f"{a:g} to {b:g}"))


def show(rows, targets, results, hands):
    left_out = [(r["key"].split("|", 1)[1], r["broken"]) for runs in results.values() for r in runs.values() if r["broken"]]
    for k, why in left_out:
        print(f"  left out: {k} ({why})")
    order = {"HIGH": 0, "LOW": 0, "high?": 1, "low?": 1, "ON": 2}
    for part in ["tables"] + list(targets["sets"]):
        mine = [r for r in rows if r.get("set", "tables") == part]
        if not mine:
            continue
        title = targets["sets"][part]["title"] if part in targets["sets"] else "The whole game, from the formulas (no bot)"
        print(f"\n{title}" + (f"   ({mine[0]['n']} runs, {hands})" if part != "tables" else ""))
        print(f"  {'':8}{'':44}{'measured':>9}   {'90% range':17}{'target':16}")
        for r in sorted(mine, key=lambda r: (r["from"] == "stands", order[r["verdict"]], -r["off"])):
            rng = "" if part == "tables" else f"{r['lo']:.1f} to {r['hi']:.1f}"
            print(f"  {r['verdict']:8}{r['title'][:43]:44}{r['mean']:9.1f}   {rng:17}{band(r['want']):16}{FROM[r['from']]}")
            if r["verdict"] in ("HIGH", "high?") and r["causes"]:
                print(" " * 12 + "most of it: " + "; ".join(f"{w} {v:.0f}%" for w, v in r["causes"]))
        s = targets["sets"].get(part)
        runs = [r for r in results.get((s["args"], hands), {}).values() if not r["broken"]] if s else []
        if runs:
            falls = [measure(r, "falls") for r in runs]
            print(f"  {'':8}{'Falls a run (no target)':44}{st.mean(falls):9.1f}   {min(falls):.0f} to {max(falls):.0f} a run")
    n = {v: sum(r["verdict"] == v for r in rows) for v in order}
    print(f"\n{n['ON']} on target, {n['HIGH'] + n['LOW']} off, {n['high?'] + n['low?']} unclear")


def plan_for(targets, names, seeds, hands, first=1):
    return [(targets["sets"][n]["args"], hands, range(first, first + int(seeds or targets["sets"][n]["seeds"]))) for n in names]


def names_from(targets, opt):
    names = [n for n in opt["sets"].split(",") if n] or [n for n, s in targets["sets"].items() if s.get("usual")]
    for n in names:
        if n not in targets["sets"]:
            sys.exit(f"no set called {n} (known: {', '.join(targets['sets'])})")
    return names


def main():
    args = sys.argv[1:]
    what = args.pop(0) if args and "=" not in args[0] else "run"
    opt = {"sets": "", "seeds": "", "jobs": "6", "hands": "skilled"}
    for a in args:
        k, _, v = a.partition("=")
        if k not in opt:
            sys.exit(__doc__)
        opt[k] = v
    targets = load()
    if what == "sets":
        for n, s in targets["sets"].items():
            print(f"{n:12}{'usual  ' if s.get('usual') else '       '}{s['seeds']} seeds, {s['title']}: {sum(t.get('set') == n for t in targets['targets'])} targets")
        return
    if what not in ("run", "show"):
        sys.exit(__doc__)
    names = names_from(targets, opt)
    if what == "run":
        try:
            results = lab.get(plan_for(targets, names, opt["seeds"], opt["hands"]), int(opt["jobs"]))
        except lab.Stopped:
            sys.exit("stopped: run the same command to carry on")
        table = tables()
        lab.drop_copies()
    else:
        m = lab.mark({})
        known = [r["key"].split("|")[0] for r in lab.remembered().values()]
        if known and m not in known:
            m = known[-1]
            print("The game has changed since these runs: they show it as it was then.")
        results = {}
        for r in lab.remembered().values():
            mk, a, h, s = r["key"].split("|")
            if mk == m and h == opt["hands"] and int(s) < 100 and a in [targets["sets"][n]["args"] for n in names]:
                results.setdefault((a, h), {})[int(s)] = r
        table = load(TABLES) if os.path.exists(TABLES) and load(TABLES)["mark"] == m else None
    show(score(results, targets, opt["hands"], table), targets, results, opt["hands"])


if __name__ == "__main__":
    main()
