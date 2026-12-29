#!/usr/bin/env python3
"""Step 407 (PLAN-top-tier row T8): how high can a finished build climb the Aether Faults? Plays whole Faults with
tools/fault_ceiling.gd, a few at once, and works out the tier at which each build runs out of clock.

  . tools/sh/env.sh; python3 tools/fault_ceiling.py [seeds=3] [jobs=4] [out=.logs/ceiling.jsonl] [set=builds|sides|check|chips|wardens] [kits=strong,omega]

Time spent hitting grows with the enemies' HP (x OVERLOAD_HP_BASE a tier), as does the whole Warden fight (its dives come
with every opening); walking, waiting for waves and falls do not. So one Fault played to its end by a player who is never felled (care=clean) gives that build's
limit: the tier where the two add up to the clock. `set=check` plays two
tiers below the limits found so far, and the limits, against the clock with a player who can fall (care=person).
`set=chips` (step 436) plays the top build with Gamma, Delta and Delta +5 chips, each seed with another Warden, the same for all three.
`set=wardens` times each Warden's fight alone (step 426), for the HP shares in FaultWardens.DATA; it is not kept in `out`.
Runs append to `out`, one JSON line each, so a set can be stopped and rerun: a line already there is not played again.
A whole Fault takes about 3 minutes; the sets take 10 to 20.
"""
import json, math, os, re, statistics, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

CLOCK, GROWTH = 720.0, 1.18   # Tuning.fault_time(), OVERLOAD_HP_BASE
KITS = {"expected": 1, "strong": 2, "zeta": 5, "omega": 7, "ascended": 8, "perfect": 9, "aether": 10, "delta": 10, "plus5": 10}   # tier to play first
SIDES = [("omega", 7, "pyrefang", "burn", 0.6), ("omega", 6, "pyrefang", "tank", 0.6),
         ("omega", 7, "magmaul", "crit", 0.6), ("omega", 10, "pyrefang", "crit", 1.0),
         ("aether", 14, "pyrefang", "burn", 1.0)]
opt = {"seeds": "3", "jobs": "4", "out": ".logs/ceiling.jsonl", "set": "builds", "kits": ""}
opt.update(a.split("=", 1) for a in sys.argv[1:])


def key(r):
    return (r["kit"], r["form"], r["build"], r["up"])


def limit(r):
    """The tier this run's build would have closed on the last second."""
    t = r["time"]
    grows = t["hit"] + t["boss_hit"] + t["boss_walk"] + t["boss_wait"]
    return r["tier"] + math.log(max(CLOCK - (r["used"] - grows), 1.0) / grows) / math.log(GROWTH)


def load():
    if not os.path.exists(opt["out"]):
        return []
    return [json.loads(x) for x in open(opt["out"]) if x.strip()]


def play(job):
    kit, tier, form, build, up, seed, secs, care, warden = job
    cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/fault_ceiling.gd", "--",
           f"kit={kit}", f"tier={tier}", f"form={form}", f"build={build}", f"up={up}", f"seed={seed}", f"secs={secs}", f"care={care}", f"warden={warden}"]
    line = None
    for _try in range(2):   # about 1 start in 25 died before its first line when four began together: say so, once more
        try:
            done = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
        except subprocess.TimeoutExpired:
            return print("TIMED OUT", job, flush=True)
        line = next((x for x in done.stdout.splitlines() if x.startswith("FAULT ")), None)
        if line is not None:
            break
        print("NO RESULT", job, "exit", done.returncode, (done.stdout + done.stderr)[-300:], flush=True)
    if line is None:
        return
    r = json.loads(line[6:])
    r["secs"] = secs
    with open(opt["out"], "a") as f:
        f.write(json.dumps(r) + "\n")
    print("%-9s %-8s %-5s up %.1f %-6s tier %2d seed %d: %4.0f s, %d falls%s" % (*key(r), care, tier, seed, r["used"], r["falls"],
          "" if r["done"] else ", not done"), flush=True)


def pool():
    return re.findall(r'^\t&"(\w+)": \{"kind"', open("scripts/fault/fault_wardens.gd").read(), re.M)


def wardens():
    """Seconds from the hall's door to the Warden's fall, each Warden, the same builds and seeds."""
    ids = [w for w in pool() if not opt.get("only") or w in opt["only"].split(",")]
    kits = opt["kits"].split(",") if opt["kits"] else ["strong", "omega"]
    def one(job):
        w, k, s = job
        for _try in range(2):
            done = subprocess.run([os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tools/fault_ceiling.gd", "--",
                f"kit={k}", f"tier={KITS[k]}", f"seed={s}", "secs=600", "care=clean", "only=warden", f"warden={w}"], capture_output=True, text=True, timeout=900)
            for x in done.stdout.splitlines():
                if x.startswith("FAULT "):
                    r = json.loads(x[6:])
                    return w, k, r["used"], r["done"], r["twist"], r["boss_hp"]
        return w, k, 0.0, False, "no result", 1.0
    with ThreadPoolExecutor(int(opt["jobs"])) as ex:
        got = list(ex.map(one, [(w, k, s) for k in kits for s in range(1, int(opt["seeds"]) + 1) for w in ids]))
    for k in kits:
        for w in ids:
            rs = [r for r in got if r[:2] == (w, k)]
            print("%-9s %-18s median %4.0f s   %s" % (k, w, statistics.median(r[2] for r in rs),
                  "  ".join("%d%s%s" % (r[2], "p" if r[4] == "phase2" else "b", "" if r[3] else " NOT DONE (%.2f left)" % r[5]) for r in rs)))


def main():
    if opt["set"] == "wardens":
        return wardens()
    seeds = range(1, int(opt["seeds"]) + 1)
    runs = load()
    if opt["set"] == "check":
        full = {}
        for r in runs:
            if r["done"] and r["secs"] > CLOCK:
                full.setdefault(key(r), []).append(limit(r))
        jobs = [(*[k[0]], max(1, math.floor(statistics.median(v)) + up), *k[1:], s, CLOCK, "person") for k, v in full.items() if k[3] == 0.6
                and k[1:3] == ("pyrefang", "crit") for up in (-2, 0) for s in seeds]
    elif opt["set"] == "chips":
        jobs = [(k, 10, "pyrefang", "crit", 0.6, s, 1500.0, "clean", pool()[(s - 1) % len(pool())]) for s in seeds for k in ("aether", "delta", "plus5")]
    elif opt["set"] == "sides":
        jobs = [(*x, s, 1500.0, "clean") for x in SIDES for s in seeds]
    else:
        jobs = [(k, n, "pyrefang", "crit", 0.6, s, 1500.0, "clean") for s in seeds for k, n in KITS.items()]
    if opt["kits"]:
        jobs = [j for j in jobs if j[0] in opt["kits"].split(",")]
    jobs = [j if len(j) == 9 else (*j, "drowned_spire") for j in jobs]
    had = {(*key(r), r["tier"], r["seed"], r["secs"], r["care"], r.get("warden", "drowned_spire")) for r in runs}
    jobs = [j for j in dict.fromkeys(jobs) if (j[0], j[2], j[3], j[4], j[1], j[5], j[6], j[7], j[8]) not in had]
    with ThreadPoolExecutor(int(opt["jobs"])) as ex:
        list(ex.map(play, jobs))
    report(load())


def report(runs):
    by = {}
    for r in runs:
        by.setdefault(key(r), []).append(r)
    print("\n%-9s %-8s %-5s %4s %6s %6s  %-24s  %s" % ("kit", "form", "build", "up", "HP", "atk", "limit (median, each)", "played on the clock, able to fall"))
    for k, rs in by.items():
        full = [r for r in rs if r["done"] and r["secs"] > CLOCK]
        lim = sorted(limit(r) for r in full)
        timed = {}
        for r in rs:
            if r["secs"] == CLOCK:
                timed.setdefault(r["tier"], []).append(r["won"])
        print("%-9s %-8s %-5s %4.1f %6d %6d  %-24s  %s" % (*k, rs[0]["hp"], rs[0]["atk"],
              "%.1f (%s)" % (statistics.median(lim), " ".join("%.1f" % x for x in lim)) if lim else "-",
              ", ".join("tier %d: %d/%d" % (n, sum(w), len(w)) for n, w in sorted(timed.items()))))


main()
