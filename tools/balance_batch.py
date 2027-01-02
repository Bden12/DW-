#!/usr/bin/env python3
"""Step 598: plays a set of balance runs with a bot that really plays, on the same seeds every time, and compares two sets.

  . tools/sh/env.sh
  python tools/balance_batch.py run name=before [seeds=6] [jobs=3] [hands=skilled] [args="--spire --normal-only"]
  python tools/balance_batch.py show name=before
  python tools/balance_batch.py compare a=before b=after      (paired by seed: the same dice, before and after a change)

Keeps one JSON line a run in .logs/batch/<name>.jsonl; a rerun plays only the seeds that are missing, so give a changed game a new name.
Runs that broke (no result, a stall, one kill or fight that never ended) are named and left out of every number.
A range is a 90% bootstrap interval of the mean. A difference whose range holds 0 is noise: more seeds, or no change.
"""
import json, os, random, statistics as st, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

opt = {"seeds": "6", "jobs": "3", "hands": "skilled", "args": "--spire --normal-only", "name": "", "a": "", "b": "", "from": "1"}
LONG_KILL, LONG_FIGHT = 180.0, 400.0   # s: past these the bot was stuck, not fighting
KEEP = ["hits", "falls", "disks_used", "boss_time", "normal_run", "clear", "walled", "hand", "track", "area_level", "level_end", "passed_by", "hands", "seed", "stage", "bosses", "fights"]


def path(name):
    return os.path.join(".logs", "batch", name + ".jsonl")


def load(name):
    if not os.path.exists(path(name)):
        sys.exit(f"no set called {name} ({path(name)})")
    return {r["seed"]: r for r in map(json.loads, filter(str.strip, open(path(name))))}


def broken(run, log_text):
    """Why this run can't be counted ("" when it can)."""
    if run is None:
        return "no result"
    if "FAIL stalled" in log_text or "timed out in phase" in log_text:
        return "stalled"
    bosses = {b.get("kind") for b in run.get("bosses", [])}   # a main boss may take longer: the Sovereign does, 200 s on Very Hard (LONG_FIGHT still holds)
    k = max((k for k in run["kills"] if k["kind"] not in bosses), key=lambda k: k["t"], default=None)
    if k and k["t"] > LONG_KILL and len(run["falls"]) < 3:   # a run that keeps falling is slow because it is hard: leaving it out would hide that
        return f"a {k['kind']} took {k['t']:.0f} s"
    f = max((f for f in run["fights"] if f["kills"] < f["dur"] / 30.0), key=lambda f: f["dur"], default=None)   # one long string of kills is no stall
    if f and f["dur"] > LONG_FIGHT:
        return f"a fight in {f['area']} took {f['dur']:.0f} s"
    return ""


def play(seed):
    log = os.path.join(".logs", "batch", f"{opt['name']}_{seed}.log")
    cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/balance_run.gd", "--",
           "--no-hud", "--hands", opt["hands"], "--seed", str(seed), *opt["args"].split()]
    with open(log, "w") as f:
        try:
            subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=3600)
        except subprocess.TimeoutExpired:
            pass
    text = open(log, errors="replace").read()
    run = next((json.loads(x[8:]) for x in text.splitlines() if x.startswith("BALANCE {")), None)
    why = broken(run, text)
    out = {k: run[k] for k in KEEP if k in run} if run else {}
    out.update(seed=seed, broken=why, args=opt["args"])
    print(f"  seed {seed}: {why or 'ok'}", flush=True)
    return out


def measures(run):
    out = {"falls": len(run["falls"]), "disks": run["disks_used"], "run s": run["normal_run"]}
    for k, v in run["boss_time"].items():
        out[f"{k} s"] = v
    for a, h in run["hits"].items():
        if a != "N:open" and a.startswith(("N:", "field")):
            out[f"{a} taken %"] = h["all"] * 100
    h = run["hand"]
    out["parried"] = h["parried"]
    return out


def interval(xs, n=2000):
    rng = random.Random(598)
    ms = sorted(st.mean(rng.choices(xs, k=len(xs))) for _ in range(n))
    return ms[int(n * 0.05)], ms[int(n * 0.95)]


def good(runs):
    for r in runs.values():
        if r["broken"]:
            print(f"  left out: seed {r['seed']} ({r['broken']})")
    return {s: measures(r) for s, r in runs.items() if not r["broken"]}


def show(name):
    runs = good(load(name))
    print(f"{name}: {len(runs)} runs counted")
    if not runs:
        return
    keys = sorted({k for r in runs.values() for k in r})
    print(f"  {'':22}{'mean':>8}   90% range of the mean      lowest-highest run")
    for k in keys:
        xs = [r.get(k, 0.0) for r in runs.values()]
        lo, hi = interval(xs)
        print(f"  {k:22}{st.mean(xs):8.1f}   {lo:7.1f} to {hi:<7.1f}   {min(xs):10.1f} - {max(xs):.1f}")


def compare(a, b):
    ra, rb = good(load(a)), good(load(b))
    seeds = sorted(ra.keys() & rb.keys())
    print(f"{a} -> {b}: {len(seeds)} seeds in both")
    if len(seeds) < 3:
        sys.exit("too few seeds in both to say anything")
    for k in sorted({k for s in seeds for k in (*ra[s], *rb[s])}):
        d = [rb[s].get(k, 0.0) - ra[s].get(k, 0.0) for s in seeds]
        base = st.mean(ra[s].get(k, 0.0) for s in seeds)
        lo, hi = interval(d)
        verdict = "same" if lo == hi == 0 else ("noise" if lo <= 0 <= hi else ("UP" if lo > 0 else "DOWN"))
        print(f"  {k:22}{base:8.1f} -> {base + st.mean(d):8.1f}   change {lo:+8.1f} to {hi:<+8.1f}  {verdict}")


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    opt.update(a.split("=", 1) for a in sys.argv[2:])
    if what == "run" and opt["name"]:
        os.makedirs(os.path.dirname(path(opt["name"])), exist_ok=True)
        done = load(opt["name"]) if os.path.exists(path(opt["name"])) else {}
        first = int(opt["from"])
        todo = [s for s in range(first, first + int(opt["seeds"])) if s not in done]
        with ThreadPoolExecutor(int(opt["jobs"])) as pool:
            for r in pool.map(play, todo):
                with open(path(opt["name"]), "a") as f:
                    f.write(json.dumps(r) + "\n")
        show(opt["name"])
    elif what == "show" and opt["name"]:
        show(opt["name"])
    elif what == "compare" and opt["a"] and opt["b"]:
        compare(opt["a"], opt["b"])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
