#!/usr/bin/env python3
"""Step 431: the fields, the Moon and Star Royals and Overload on Hard and above, played by a mortal bot
(tools/balance_run.gd --person): real HP, the skilled player's odds per blow, 10 HP disks, swinging 60% of the time.

  . tools/sh/env.sh; python3 tools/hard_pass.py set=fields|royals|overload [seeds=3] [jobs=4] [out=.logs/hard_pass.jsonl]
      [only=<text the case name must hold>]      (set=report reads only)
  overload: dungeons=spire,hollow kits=expected,strong,omega,aether levels=1,5,10

A run appends one JSON line; a rerun skips what is there (delete the file after a tuning change). Background: hours for a whole set.
"""
import json, os, statistics as st, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

opt = {"seeds": "3", "jobs": "4", "out": ".logs/hard_pass.jsonl", "set": "report", "only": "", "dungeons": "spire,hollow",
       "kits": "expected,strong,omega,aether", "levels": "1,5,10", "up": "0.6"}
opt.update(a.split("=", 1) for a in sys.argv[1:])
MODES = ["hard", "very_hard", "nightmare"]
TIERS = ["thin", "expected", "strong"]
FIELDS = ["saltmere", "gloamfen", "aetherworks", "skyreach"]
LEVELS = {"hard": [58, 62, 66, 72], "very_hard": [85, 88, 91, 94], "nightmare": [99, 99, 99, 99]}   # a player going region by region
DUNGEON = {"spire": ["--spire"], "hollow": ["--region", "gloamfen", "--at", "dungeon"], "crucible": ["--region", "aetherworks", "--at", "dungeon"],
           "moon": ["--region", "skyreach", "--at", "moon"], "star": ["--region", "skyreach", "--at", "star"]}
VARIANTS = ["N", "Rare", "Elite", "Super"]


def cases():
    out = []
    if opt["set"] == "fields":
        for m in MODES:
            for i, f in enumerate(FIELDS):
                for t in TIERS:
                    out.append((f"field/{m}/{f}/{t}", ["--region", f, "--stage", f"{m}:{t}", "--lv", LEVELS[m][i], "--no-siege", "--cap", 3000]))
    elif opt["set"] == "royals":
        for m in MODES:
            for at in ("moon", "star"):
                for t in TIERS:
                    out.append((f"royal/{m}/{at}/{t}", [*DUNGEON[at], "--boss-only", "--stage", f"{m}:{t}", "--lv", LEVELS[m][3], "--cap", 1500]))
    elif opt["set"] == "overload":
        for d in opt["dungeons"].split(","):
            for k in opt["kits"].split(","):
                for n in opt["levels"].split(","):
                    kit = ["--stage", f"nightmare:{k}"] if k in TIERS else ["--stage", "nightmare", "--kit", k]
                    over = ["--overload", n] if int(n) > 0 else []
                    out.append((f"overload/{d}/{k}/{int(n):02d}", [*DUNGEON[d], *kit, *over, "--wall", 5, "--cap", 5400]))
    return [c for c in out if opt["only"] in c[0]]


def load():
    if not os.path.exists(opt["out"]):
        return []
    return [json.loads(x) for x in open(opt["out"]) if x.strip()]


def play(job):
    name, args, seed = job
    cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/balance_run.gd", "--",
           "--normal-only", "--person", "--no-hud", "--up", opt["up"], *map(str, args)]
    log = os.path.join(".logs", "hp", f"{name.replace('/', '_')}_{seed}.log")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    try:
        with open(log, "w", errors="replace") as f:
            subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=5400)
    except subprocess.TimeoutExpired:
        return print("TIMED OUT", name, seed, flush=True)
    lines = open(log, errors="replace").read().splitlines()
    line = next((x for x in lines if x.startswith("BALANCE {")), None)
    why = next((x[:150] for x in lines if x.startswith(("FAIL stalled", "timed out"))), "")
    if line is None:
        return print("NO RESULT", name, seed, why, flush=True)
    r = json.loads(line[8:])
    r.pop("loot", None)
    r.update(case=name, seed=seed, note=why, errors=sum(x.startswith("SCRIPT ERROR") for x in lines))
    with open(opt["out"], "a") as f:
        f.write(json.dumps(r) + "\n")
    print(f"{name} #{seed}: {r['game_s']:.0f} s, {len(r['falls'])} falls, {r['disks_used']} disks, walled '{r['walled']}' {why}", flush=True)


def med(xs):
    return st.median(xs) if xs else float("nan")


def spread(xs, f="%.0f"):
    return (f % med(xs)) + " (" + " ".join(f % x for x in sorted(xs)) + ")" if xs else "-"


def hits(r, area):
    return sum(v.get("skilled", 0.0) for a, v in r["hits"].items() if a.startswith(area)) * 100


def took(r):
    return sum(f["took"] for f in r["fights"]) * 100


def report(runs):
    by = defaultdict(list)
    for r in runs:
        if opt["only"] in r["case"]:
            by[r["case"]].append(r)
    print("\n== Fields: kill time in s of regulars / Elites / Super Elites (median, first blow to death) | took = what this player lost over the route, share of max HP; model = GDD 09's skilled share |"
          " falls a run | disks a run | near ones = fights that went under 25% HP, of all fights | biggest single blow that landed | fights: longest")
    for c in sorted(by):
        if not c.startswith("field"):
            continue
        rs = by[c]
        kt = lambda v: [k["t"] for r in rs for k in r["kills"] if k["v"] in v]
        near = [sum(f["low"] < 0.25 for f in r["fights"]) for r in rs]
        print(f"  {c:36s} n{len(rs)} kill {med(kt([0])):4.1f} / {med(kt([2])):5.1f} / {med(kt([3])):5.1f} | took {spread([took(r) for r in rs])}% | model {spread([hits(r, 'field') for r in rs])}% | falls "
              f"{spread([len(r['falls']) for r in rs])} | disks {spread([r['disks_used'] for r in rs])} | near {spread(near)} of {med([len(r['fights']) for r in rs]):.0f}"
              f" | top {max([f['top'] for r in rs for f in r['fights']] or [0]) * 100:.0f}% | longest {med([max([f['dur'] for f in r['fights']] or [0]) for r in rs]):.0f} s"
              f" | {med([r['game_s'] for r in rs]):.0f} s {' '.join(r['note'][:40] for r in rs if r['note'])}")
        fell = defaultdict(int)
        for r in rs:
            for x in r["falls"]:
                fell[x["by"]] += 1
        if fell:
            print("       felled by " + ", ".join(f"{k} {v}" for k, v in sorted(fell.items(), key=lambda kv: -kv[1])[:5]))
    print("\n== Royals: fight s | phase 1 / 2 / 3 s | of it held at a phase floor | falls | skilled damage at this pace, % of max HP | moves by the end of each phase (last run)")
    for c in sorted(by):
        if not c.startswith("royal"):
            continue
        rs = [r for r in by[c] if r["bosses"]]
        bs = [r["bosses"][0] for r in rs]
        ph = lambda k, n: med([b[k].get(n, 0.0) for b in bs])
        print(f"  {c:32s} n{len(rs)} {spread([b['t_dead'] - b['start'] for b in bs])} | {ph('phases', '1'):.0f} / {ph('phases', '2'):.0f} / {ph('phases', '3'):.0f}"
              f" | held {ph('held', '1'):.0f} / {ph('held', '2'):.0f} / {ph('held', '3'):.0f} | falls {spread([b['falls'] for b in bs])}"
              f" | took {spread([took(r) for r in rs])}% | model {spread([hits(r, 'N:') for r in rs])}% | HP {bs[0]['hp'] if bs else 0} | {bs[-1]['moves'] if bs else ''}")
    print("\n== Overload: run s | cleared (0 falls in every room and boss) | the end boss: fight s, falls | rooms with a fall | walled in | XP, shards, gold")
    for c in sorted(by):
        if not c.startswith("overload"):
            continue
        rs = by[c]
        bs = [b for r in rs for b in r["bosses"] if b["t_dead"] > 0]
        rooms = defaultdict(int)
        for r in rs:
            for a in {x["area"] for x in r["falls"]}:
                rooms[a] += 1
        kt = [k["t"] for r in rs for k in r["kills"] if k["v"] == 0]
        ec = lambda k: med([sum(e.get(k, 0) for e in r["econ"].values()) for r in rs])
        print(f"  {c:30s} n{len(rs)} {spread([r['game_s'] for r in rs])} s | kill {med(kt):.1f} | clean {sum(not r['falls'] and r['clear'] for r in rs)}, done {sum(r['clear'] for r in rs)}"
              f" | falls {spread([len(r['falls']) for r in rs])} disks {med([r['disks_used'] for r in rs]):.0f} | boss {spread([b['t_dead'] - b['start'] for b in bs])} s falls {[b['falls'] for b in bs]}"
              f" | {dict(rooms)} | {[r['walled'] for r in rs if r['walled']]} | xp {ec('xp'):.0f} sh {ec('shards'):.0f} g {ec('gold'):.0f} {' '.join(r['note'][:40] for r in rs if r['note'])}")


def main():
    runs = load()
    if opt["set"] != "report":
        had = {(r["case"], r["seed"]) for r in runs}
        jobs = [(n, a, s) for s in range(1, int(opt["seeds"]) + 1) for n, a in cases() if (n, s) not in had]
        print(len(jobs), "runs to play", flush=True)
        with ThreadPoolExecutor(int(opt["jobs"])) as pool:
            for _ in pool.map(play, jobs):
                pass
        runs = load()
    report(runs)


main()
