#!/usr/bin/env python3
"""Step 603: gives the balance bot a person's hands, from their fight log (scripts/core/fight_log.gd).

  . tools/sh/env.sh
  python tools/fight_fit.py show  [log=<file>] [place=drowned_spire] [mode=0] [who=player]   what the person's fights cost, place by place
  python tools/fight_fit.py fit   [log=<file>] [place= mode= who=]   their hands -> tools/fitted_hands.json; then balance_batch.py run hands=fitted
  python tools/fight_fit.py train [runs=40] [jobs=4]   plays bots with hands drawn at random, watched by the same log (.logs/fit/); reruns fill the gaps
  python tools/fight_fit.py learn                      what a log looks like for which hands -> tools/fight_fit_model.json, with how far off it is

Without log= it reads the game's own file on this computer. The hands (tools/human_hand.gd, SKILLS) can't be read straight off a log: a late
answer and a missed one look alike. So `learn` fits each number on every measure at once (ridge regression) and checks it on runs it hasn't seen
("off by"). A number it can't tell better than a guess keeps the average level's value, and so does everything a short log says too little about.
Train again when the hands, the log's measures or the Normal Spire's fights change much.
"""
import json, os, random, statistics as st, subprocess, sys
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
MODEL, HANDS, FIT = os.path.join(HERE, "fight_fit_model.json"), os.path.join(HERE, "fitted_hands.json"), os.path.join(".logs", "fit")
opt = {"log": "", "place": "drowned_spire", "mode": "0", "who": "player", "runs": "40", "jobs": "4"}
RANGE = {"react": (0.25, 0.60), "jitter": (0.04, 0.14), "err": (0.03, 0.16), "miss": (0.0, 0.35), "slip": (0.0, 0.35), "parry": (0.05, 0.90),
         "stand": (0.0, 0.50), "greed": (0.0, 0.60), "gap": (0.0, 0.40), "heal": (0.20, 0.60)}
AVERAGE = {"react": 0.45, "jitter": 0.09, "err": 0.09, "miss": 0.12, "slip": 0.12, "parry": 0.40, "stand": 0.15, "greed": 0.3, "gap": 0.15, "heal": 0.45}
SAYS = {"react": "s to react", "jitter": "how much that varies", "err": "s off on a parry", "miss": "blows not answered", "slip": "marks misjudged",
        "parry": "parries, not guards", "stand": "parries a red mark", "greed": "finishes the swing", "gap": "s lost between swings", "heal": "drinks below (HP)"}
NEED = {"blows": 60, "marks": 40}   # fewer than these say too little
TELLS = 0.7                         # a number off by more than this share of a plain guess's error isn't told


def rows_of(path):
    out = []
    for line in open(path, encoding="utf-8", errors="replace"):
        try:
            out.append(json.loads(line))
        except ValueError:
            pass   # a line cut off by a crash
    return out


def own_log():
    base = os.path.join(os.environ.get("APPDATA", os.path.expanduser("~/.local/share")), "Godot" if os.name == "nt" else "godot", "app_userdata", "EvoShard")
    return os.path.join(base, "fight_log.jsonl")


def quantile(xs, q):
    xs = sorted(xs)
    return xs[min(int(len(xs) * q), len(xs) - 1)] if xs else None


def measures(rows):
    """What the hands did, over all these fights. None: too little to say."""
    b, m = Counter(), Counter()
    for f in rows:
        b.update(f["blows"])
        m.update(f["marks"])
    many = {k: [x for f in rows for x in f[k]] for k in ("lead", "gap", "react", "heal_at")}
    blows, marks = sum(b.values()), sum(m.values())
    met = b["parried"] + b["guarded"] + b["hit"]
    tries = [x for x in many["lead"] if -0.12 < x < 0.32]
    share = lambda n, of: n / of if of else None
    spread = lambda xs: quantile(xs, 0.75) - quantile(xs, 0.25) if len(xs) > 7 else None
    return {"blows": blows, "marks": marks}, {
        "blows hit": share(b["hit"], met), "blows parried": share(b["parried"], met), "blows clear": share(b["clear"], blows),
        "marks out": share(m["out"], marks), "marks parried": share(m["parried"], marks), "marks none": share(m["none"], marks),
        "react mid": quantile(many["react"], 0.5), "react spread": spread(many["react"]),
        "lead mid": quantile(many["lead"], 0.5), "lead spread": spread(tries), "early leads": share(len(many["lead"]) - len(tries), len(many["lead"])),
        "gap mid": quantile(many["gap"], 0.5), "gap spread": spread(many["gap"]), "swung": share(sum(f["swung"] for f in rows), blows),
        "heal at": st.median(many["heal_at"]) if many["heal_at"] else None}


# --- Learning ----------------------------------------------------------------------------------------

def solve(a, b):
    n = len(b)
    a = [row[:] + [b[i]] for i, row in enumerate(a)]
    for i in range(n):
        p = max(range(i, n), key=lambda r: abs(a[r][i]))
        a[i], a[p] = a[p], a[i]
        for r in range(n):
            if r != i:
                k = a[r][i] / a[i][i]
                a[r] = [x - k * y for x, y in zip(a[r], a[i])]
    return [a[i][n] / a[i][i] for i in range(n)]


def ridge(xs, ys, lam):
    """[weights], mean of y; xs already have mean 0 and spread 1."""
    n, my = len(xs[0]), st.mean(ys)
    a = [[sum(x[i] * x[j] for x in xs) + (lam if i == j else 0.0) for j in range(n)] for i in range(n)]
    return solve(a, [sum(x[i] * (y - my) for x, y in zip(xs, ys)) for i in range(n)]), my


def scale_of(runs):
    keys = sorted(runs[0][1])
    mid = {k: st.median([r[1][k] for r in runs if r[1][k] is not None]) for k in keys}
    wide = {k: st.pstdev([r[1][k] if r[1][k] is not None else mid[k] for r in runs]) or 1.0 for k in keys}
    return keys, mid, wide


def vector(m, keys, mid, wide):
    return [((m[k] if m.get(k) is not None else mid[k]) - mid[k]) / wide[k] for k in keys]


def clamp(k, v):
    return min(max(v, RANGE[k][0]), RANGE[k][1])


def learn_one(train, p, lam):
    keys, mid, wide = scale_of(train)
    xs = [vector(m, keys, mid, wide) for _, m in train]
    mean = [st.mean(c) for c in zip(*xs)]
    w, my = ridge([[a - b for a, b in zip(x, mean)] for x in xs], [h[p] for h, _ in train], lam)
    return {"w": dict(zip(keys, w)), "c": my - sum(a * b for a, b in zip(w, mean)), "mid": mid, "wide": wide}


def told(model, p, m):
    keys = sorted(model["w"])
    return clamp(p, model["c"] + sum(model["w"][k] * v for k, v in zip(keys, vector(m, keys, model["mid"], model["wide"]))))


def off_by(runs, p, lam, folds=8):
    err = []
    for f in range(folds):
        model = learn_one([r for i, r in enumerate(runs) if i % folds != f], p, lam)
        err += [abs(told(model, p, m) - h[p]) for i, (h, m) in enumerate(runs) if i % folds == f]
    return st.mean(err)


def learn():
    runs = []
    for name in sorted(os.listdir(FIT)):
        if name.endswith(".jsonl") and os.path.exists(os.path.join(FIT, name[:-1])):
            n, m = measures([f for f in rows_of(os.path.join(FIT, name))])
            if n["blows"] >= NEED["blows"] and n["marks"] >= NEED["marks"]:
                runs.append((json.load(open(os.path.join(FIT, name[:-1])))["hands"], m))
    if len(runs) < 20:
        sys.exit(f"{len(runs)} runs to learn from; 20 at least (train)")
    out = {"runs": len(runs), "hands": {}}
    print(f"{len(runs)} runs. Off by, on runs it hasn't seen:")
    for p in RANGE:
        mean = st.mean(h[p] for h, _ in runs)
        guess = st.mean(abs(h[p] - mean) for h, _ in runs)
        lam = min((1.0, 3.0, 10.0, 30.0, 100.0), key=lambda x: off_by(runs, p, x))
        off = off_by(runs, p, lam)
        out["hands"][p] = {**learn_one(runs, p, lam), "off": off, "guess": guess, "told": off < TELLS * guess}
        print(f"  {p:7}{off:6.3f}   a plain guess {guess:.3f}   {'told' if off < TELLS * guess else 'NOT told: stays at the average level'}")
    json.dump(out, open(MODEL, "w"), indent=1)


def train():
    os.makedirs(FIT, exist_ok=True)
    rng, n = random.Random(603), int(opt["runs"])
    # Every number's range is cut in n slices, each used once, so few runs cover it evenly.
    cuts = {p: rng.sample(range(n), n) for p in RANGE}
    todo = []
    for i in range(n):
        hands = {p: round(lo + (hi - lo) * (cuts[p][i] + rng.random()) / n, 3) for p, (lo, hi) in RANGE.items()}
        file = os.path.join(FIT, f"{n}_{i}.json")
        if not os.path.exists(file + ".done"):
            todo.append((i, file, hands))

    def play(job):
        i, file, hands = job
        json.dump({"hands": hands}, open(file, "w"))
        if os.path.exists(file + "l"):
            os.remove(file + "l")
        cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/balance_run.gd", "--", "--spire", "--normal-only",
               "--no-hud", "--hands", os.path.abspath(file), "--seed", str(1000 + i), "--fight-log", os.path.abspath(file + "l")]
        with open(file + ".log", "w") as f:
            subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=3600)
        if any(x.startswith("BALANCE {") for x in open(file + ".log", errors="replace")):
            open(file + ".done", "w").close()
            print(f"  {i}: ok", flush=True)
        else:
            os.remove(file)
            print(f"  {i}: no result", flush=True)

    with ThreadPoolExecutor(int(opt["jobs"])) as pool:
        list(pool.map(play, todo))


# --- A person ----------------------------------------------------------------------------------------

def person():
    path = opt["log"] or own_log()
    if not os.path.exists(path):
        sys.exit(f"no fight log yet ({path}): it is written while the game is played")
    rows = [f for f in rows_of(path) if f["who"].startswith(opt["who"]) and f["place"].startswith(opt["place"])
            and (opt["mode"] == "" or f["mode"] == int(opt["mode"])) and not f["run"]]
    if not rows:
        sys.exit(f"{path}: no fights of {opt['who']} at '{opt['place']}' in mode {opt['mode'] or 'any'} (place= and mode= widen it)")
    return rows


def show(rows):
    places = defaultdict(list)
    for f in rows:
        places[f["place"]].append(f)
    print(f"{len(rows)} fights, {rows[0]['at']} to {rows[-1]['at']}, level {min(f['level'] for f in rows)}-{max(f['level'] for f in rows)}")
    print(f"  {'':28}{'fights':>7}{'min':>6}{'taken %':>9}{'of it: plain':>14}{'mark':>6}{'guard':>7}{'floor':>7}{'status':>8}{'disks':>7}{'falls':>7}")
    for p, fs in places.items():
        t = Counter()
        for f in fs:
            t.update(f["taken"])
        print(f"  {p:28}{len(fs):7}{sum(f['secs'] for f in fs) / 60:6.1f}{sum(t.values()) * 100:9.0f}{t['plain'] * 100:14.0f}{t['mark'] * 100:6.0f}{t['guarded'] * 100:7.0f}"
              f"{t['floor'] * 100:7.0f}{t['status'] * 100:8.0f}{sum(f['disks'] for f in fs):7}{sum(f['fell'] for f in fs):7}")
    for f in rows:
        if f["boss"]:
            end = "fell" if f["fell"] else ("won" if f["boss"]["left"] <= 0.0 else f"left it at {f['boss']['left']:.0%}")
            print(f"  {f['boss']['kind']}: {end} in {f['secs']:.0f} s, took {sum(f['taken'].values()):.0%} of max HP, {f['disks']} disks")
    n, m = measures(rows)
    print(f"  {n['blows']} blows and {n['marks']} red marks aimed at them: " + ", ".join(f"{k} {v:.2f}" for k, v in m.items() if v is not None))


def fit(rows, write=True):
    if not os.path.exists(MODEL):
        sys.exit("nothing learnt yet (train, then learn)")
    model = json.load(open(MODEL))["hands"]
    n, m = measures(rows)
    short = [k for k in NEED if n[k] < NEED[k]]
    if short:
        sys.exit("too few to say: " + ", ".join(f"{n[k]} {k}, needs {NEED[k]}" for k in short) + ". Play on, or widen place= and mode=")
    hands = {}
    print(f"hands from {n['blows']} blows and {n['marks']} red marks ({len(rows)} fights):")
    for p in RANGE:
        hands[p] = round(told(model[p], p, m), 3) if model[p]["told"] else AVERAGE[p]
        print(f"  {p:7}{hands[p]:6.2f}  " + (f"give or take {model[p]['off']:.2f}" if model[p]["told"] else "(not told by a log: the average level's)") + f"   {SAYS[p]}")
    if write:
        json.dump({"hands": hands, "from": {"fights": len(rows), **n, "place": opt["place"], "mode": opt["mode"]}}, open(HANDS, "w"), indent=1)
        print(f"-> {os.path.relpath(HANDS)}. Check it: balance_batch.py run name=me hands=fitted, against `show`")
    return hands


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    opt.update(a.split("=", 1) for a in sys.argv[2:])
    if what in ("train", "learn"):
        globals()[what]()
    elif what in ("show", "fit"):
        globals()[what](person())
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
