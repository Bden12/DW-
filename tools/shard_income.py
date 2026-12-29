#!/usr/bin/env python3
"""Step 573: shards from one trip and clear in every region, Normal then Hard, by source (GDD 22 "Shard pass").

  . tools/sh/env.sh; python tools/shard_income.py run [seeds=2] [jobs=5] [only=<text>] [out=.logs/shard_income.jsonl]
  python tools/shard_income.py report
  python tools/shard_income.py fill [share=0.75] [cost=240,600,1200 climb=0.30]   (how fast both trees fill; prices from Tuning unless given)

Plays tools/balance_run.gd with every enemy at a share of its HP (--soft): pay does not depend on how long a fight lasts. One JSON line
a run; a rerun skips what is there. In the fields the roll of an Elite moves a run by a third, so the report prices a field's kills at
tools/shard_census.gd's mean pay for a body there (many seeds) times the bodies the bot beat.
"""
import json, os, re, statistics as st, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

opt = {"seeds": "2", "jobs": "5", "only": "", "out": ".logs/shard_income.jsonl", "soft": "0.25", "share": "0.75", "cost": "", "climb": ""}
opt.update(a.split("=", 1) for a in sys.argv[2:])
PARTS = [("saltmere", "field"), ("saltmere", "siege"), ("saltmere", "spire"), ("gloamfen", "field"), ("gloamfen", "dungeon"), ("aetherworks", "field"),
         ("aetherworks", "dungeon"), ("skyreach", "field"), ("skyreach", "sun"), ("skyreach", "moon"), ("skyreach", "star"), ("skyreach", "citadel")]
# A player going region by region: the measured Normal arrivals (BuildStages); Hard as in tools/hard_pass.py.
LEVEL = {"normal": {"saltmere": 5, "gloamfen": 13, "aetherworks": 41, "skyreach": 51}, "hard": {"saltmere": 58, "gloamfen": 62, "aetherworks": 66, "skyreach": 72}}
STAGE = {"saltmere": "spire", "gloamfen": "gloamfen", "aetherworks": "aetherworks", "skyreach": "skyreach"}

# Goals, first job and story pay the first time through each region (Goals.all, QuestLog.PAID), added by hand: a bot starts mid-game.
GOALS = {"normal": {"saltmere": 2700, "gloamfen": 2600, "aetherworks": 3200, "skyreach": 8500}, "hard": {"saltmere": 600, "gloamfen": 800, "aetherworks": 1100, "skyreach": 1800}}


def play(job):
    mode, region, at, seed = job
    name = f"{mode}/{region}/{at}"
    where = ["--spire"] if at == "spire" else ["--region", region] + ([] if at == "field" else ["--at", at])
    stage = f"{STAGE[region] if mode == 'normal' else 'hard'}:strong"
    cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/balance_run.gd", "--", "--normal-only", "--no-hud",
           "--soft", opt["soft"], "--stage", stage, "--lv", str(LEVEL[mode][region]), "--cap", "4000", *where]
    log = os.path.join(".logs", "income", f"{name.replace('/', '_')}_{seed}.log")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    try:
        with open(log, "w", errors="replace") as f:
            subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=2400)
    except subprocess.TimeoutExpired:
        return print("TIMED OUT", name, seed, flush=True)
    lines = open(log, errors="replace").read().splitlines()
    line = next((x for x in lines if x.startswith("BALANCE {")), None)
    why = next((x[:120] for x in lines if x.startswith(("FAIL stalled", "timed out", "BALANCE hard run timed"))), "")
    beats = [x.split(" ", 2) for x in lines if x.startswith("SRC ")]
    if line is None and not beats:
        return print("NO RESULT", name, seed, why, flush=True)
    r = json.loads(line[8:]) if line else {"src": json.loads(beats[-1][2]), "econ": {}, "level_end": 0, "game_s": float(beats[-1][1]), "clear": False}
    keep = {k: r[k] for k in ("src", "econ", "level_end", "game_s", "clear")}
    keep.update(case=name, seed=seed, note=why, lv=LEVEL[mode][region])
    with open(opt["out"], "a") as f:
        f.write(json.dumps(keep) + "\n")
    print(name, seed, json.dumps(keep["src"]), f"{r['game_s']:.0f}s", why, flush=True)


def load():
    return [json.loads(x) for x in open(opt["out"]) if x.strip()] if os.path.exists(opt["out"]) else []


if sys.argv[1] == "run":
    done = {(r["case"], r["seed"]) for r in load()}
    jobs = [(m, r, a, s) for s in range(int(opt["seeds"])) for m in ("normal", "hard") for r, a in PARTS
            if (f"{m}/{r}/{a}", s) not in done and opt["only"] in f"{m}/{r}/{a}"]
    with ThreadPoolExecutor(int(opt["jobs"])) as ex:
        list(ex.map(play, jobs))
else:
    by = defaultdict(list)
    for r in load():
        by[r["case"]].append(r)
    census = {}
    for x in (open(".logs/census.log") if os.path.exists(".logs/census.log") else []):
        if x.startswith("CENSUS"):
            c = json.loads(x[7:])
            census[(["normal", "hard"][c["mode"]], c["region"])] = c["a_body"]
    print(f"{'part':28} n   total | enemies (bodies, a body here / census) | siege (bodies) | floor | goals | scrap | totals of each run")
    whole, sieges = defaultdict(float), defaultdict(float)
    for m in ("normal", "hard"):
        for reg, at in PARTS:
            rs = by.get(f"{m}/{reg}/{at}", [])
            if not rs:
                continue
            md = lambda k: st.mean(r["src"][k] for r in rs)
            here = md("enemies") / max(1, md("bodies"))
            each = census.get((m, reg), here) if at == "field" else here
            kills = each * md("bodies")
            tot = kills + md("siege") + md("floor") + md("goals") + md("scrap")
            whole[(m, reg)] += tot
            raw = [sum(r["src"][k] for k in ("enemies", "siege", "floor", "goals", "scrap")) for r in rs]
            print(f"{m + '/' + reg + '/' + at:28} {len(rs)} {tot:7.0f} | {kills:6.0f} ({md('bodies'):.0f}, {here:.0f} / {each:.0f}) | {md('siege'):6.0f} ({md('siege_bodies'):.0f}) | {md('floor'):5.0f} | "
                  f"{md('goals'):4.0f} | {md('scrap'):5.0f} | {' '.join(str(x) for x in raw)} | lv {rs[0]['lv']}->{'/'.join(str(r['level_end']) for r in rs)} {' '.join(r['note'][:50] for r in rs)}")
            if at == "siege" or md("siege"):
                sieges[(m, reg)] += md("siege") + (md("enemies") if at == "siege" else 0)
    for k, v in whole.items():
        print("WHOLE", *k, round(v), "+ goals", GOALS[k[0]][k[1]], "| of it sieges", round(sieges[k]))
    if sys.argv[1] == "fill":
        src = open("scripts/core/tuning.gd", encoding="utf-8").read()
        cost = [float(x) for x in opt["cost"].split(",")] if opt["cost"] else [float(x) for x in re.findall(r"&\"\w+\": ([\d.]+)", re.search(r"const TREE_COST := (.*)", src)[1])]
        climb = float(opt["climb"] or re.search(r"const TREE_CLIMB := ([\d.]+)", src)[1])
        # The 31 nodes one player can own, in the order a build meets them: about three small nodes to two notables, the keystone at 20.
        kinds = (["s", "s", "n", "s", "n"] * 6)[:30]
        kinds.insert(20, "k")
        cum = [0.0]
        for i, k in enumerate(kinds):
            cum.append(cum[-1] + cost["snk".index(k)] * (1 + climb * i))
        fits = lambda b: max(i for i, c in enumerate(cum) if c <= b)
        share, first, main, evolved = float(opt["share"]), 0.0, 0.0, False
        print(f"cost {cost} climb {climb}: 5 nodes {cum[5]:.0f}, 10 {cum[10]:.0f}, 20 {cum[20]:.0f}, all 31 {cum[31]:.0f}")
        for m in ("normal", "hard"):
            for reg in ("saltmere", "gloamfen", "aetherworks", "skyreach"):
                got = whole[(m, reg)] + GOALS[m][reg] - (sieges[(m, reg)] if m == "hard" else 0)   # a gate stays open on Hard
                if reg == "saltmere" and m == "normal":
                    first += got * max(share, 0.9)   # nothing else to spend on yet
                elif not evolved:   # Lv 15 and 300 tech come about halfway through Gloamfen: the first tree stops there
                    first += got * share / 2
                    main += got * share / 2 + first - cum[fits(first)]
                    first, evolved = cum[fits(first)], True
                else:
                    main += got * share
                over = max(0.0, main - cum[31])   # the form's own tree first, then the earlier one's
                print(f"  after {m:6} {reg:12} income {got:7.0f}  first tree {fits(first + over):2d}/31  form tree {fits(main):2d}/31")
