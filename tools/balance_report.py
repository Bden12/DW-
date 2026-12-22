#!/usr/bin/env python3
"""Medians over several balance runs (tools/balance_run.gd logs).

Usage: python3 tools/balance_report.py run1.log run2.log ...
Each log holds one line starting "BALANCE {json}". Prints, per Normal and Hard:
time to kill by kind and rank, damage per room (share of real max HP), would-be knock-outs and
disks for the bot, a dodger (steps out of 3/4 of telegraphs, nothing else) and a skilled player
(also parries 1/4 and guards 1/2 of blows and shots), levels by area, loot, economy.
"""
import json
import statistics
import sys
from collections import defaultdict

VARIANTS = ["N", "Rare", "Elite", "Super"]
RARITY = ["Common", "Rare", "Epic", "Legendary", "Mythic"]
GRADE = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Omega"]


## A person's boss fight lasts this many times the bot's (GDD 09 bot reference: two to three).
PERSON_PACE = 2.5

# Tuning.GRADE_TECH_REQ (tech needed for each grade, Alpha..Omega).
GRADE_TECH_REQ = [0, 150, 400, 800, 1300, 1900, 2600]


def load(paths):
    runs = []
    for p in paths:
        with open(p, errors="replace") as f:
            for line in f:
                if line.startswith("BALANCE {"):
                    runs.append(json.loads(line[len("BALANCE "):]))
    return runs


def med(xs):
    return statistics.median(xs) if xs else float("nan")


def mode_of(area):
    return "Hard" if area.startswith("H:") else ("Normal" if area.startswith("N:") else "Field")


def main():
    runs = load(sys.argv[1:])
    print(f"{len(runs)} runs")
    stages = sorted({r["stage"] for r in runs if r.get("stage")})
    if stages:   # balance_run.gd --stage: the first run of the dungeon was not on Normal
        print(f"  STAGE {', '.join(stages)}: rows marked Normal / N: below are this stage's mode, not Normal")
    if not runs:
        return

    print("\n== Run time (s) and boss fights (s)")
    print("  Normal run", [round(r["normal_run"]) for r in runs], " Hard run", [round(r["hard_run"]) for r in runs])
    for key, label in (("boss_time", "Normal"), ("hard_boss_time", "Hard")):
        for b in ("sluice", "boss"):
            xs = [r[key].get(b, 0.0) for r in runs]
            print(f"  {label} {b}: median {med(xs):.1f} s  {[round(x, 1) for x in xs]}")

    print("\n== Time to kill (first hit to death), median s [count]")
    ttk = defaultdict(list)
    for r in runs:
        for k in r["kills"]:
            ttk[(mode_of(k["area"]), k["kind"], VARIANTS[k["v"]])].append(k["t"])
    for key in sorted(ttk):
        xs = ttk[key]
        print(f"  {key[0]:6} {key[1]:16} {key[2]:6} {med(xs):6.1f}  [{len(xs)}]")

    print("\n== Hits to kill, median [fewest] and the biggest blow as a share of max HP (GDD 09 minimums)")
    htk = defaultdict(list)
    top = defaultdict(list)
    for r in runs:
        for k in r["kills"]:
            if "hits" in k and k["hits"] > 0:
                key = (mode_of(k["area"]), k["kind"], VARIANTS[k["v"]])
                htk[key].append(k["hits"])
                top[key].append(k["top"])
    for key in sorted(htk):
        xs = htk[key]
        print(f"  {key[0]:6} {key[1]:18} {key[2]:6} {med(xs):5.1f} [{min(xs)}]  biggest blow {med(top[key]) * 100:4.0f}%  ({len(xs)})")

    print("\n== Damage taken per area, share of real max HP: median all (untelegraphed) [traps, all of it]")
    areas = sorted({a for r in runs for a in r["hits"]})
    for a in areas:
        al = [r["hits"].get(a, {}).get("all", 0.0) * 100 for r in runs]
        pl = [r["hits"].get(a, {}).get("plain", 0.0) * 100 for r in runs]
        # "dodge": boss blows aimed at the bot that it walked out of (SpireLeviathan.aimed_miss).
        dodge = [r["hits"].get(a, {}).get("plain", 0.0) * 75 + r["hits"].get(a, {}).get("all", 0.0) * 25
                 + r["hits"].get(a, {}).get("dodge", 0.0) * 100 for r in runs]
        ms = [r["hits"].get(a, {}).get("missed", 0.0) * 100 for r in runs]
        sk = [r["hits"].get(a, {}).get("skilled", 0.0) * 100 for r in runs if "skilled" in r["hits"].get(a, {})]
        sks = f"skilled {med(sk):4.0f}%" if sk else "skilled    -"
        tr = [r["hits"].get(a, {}).get("trap", 0.0) * 100 for r in runs if "skilled" in r["hits"].get(a, {})]
        trs = f"[traps {med(tr):4.0f}%]" if tr else "[traps    -]"
        print(f"  {a:16} {med(al):5.0f}% ({med(pl):4.0f}%) {trs}  dodger {med(dodge):4.0f}%  {sks}   runs {[round(x) for x in al]}"
              + (f"  aimed but walked out of {med(ms):4.0f}%" if max(ms) > 0 else ""))

    # The bot kills the boss two to three times faster than a person dodging (GDD 09 bot reference).
    # Its openings (stranded, toppled) come with the damage dealt, so a person gets the same ones;
    # what the slower fight adds is time the boss spends attacking. So: damage per second of the boss
    # not being open, pooled over the runs, times a person's attacking time (the bot's, plus the
    # extra PERSON_PACE - 1 fights' worth). Step 47.
    for a, key in (("N:boss", "boss_time"), ("H:boss", "hard_boss_time")):
        sk = dg = att = fight = 0.0
        for r in runs:
            t = r.get(key, {}) or {}
            if a not in r["hits"] or not t.get("boss"):
                continue
            h = r["hits"][a]
            sk += h.get("skilled", 0.0) * 100
            dg += h.get("plain", 0.0) * 75 + h.get("all", 0.0) * 25 + h.get("dodge", 0.0) * 100
            fight += t["boss"]
            att += t["boss"] - t.get("boss_open", 0.0)
        if att > 0:
            n = len([r for r in runs if (r.get(key, {}) or {}).get("boss")])
            person = (att + (PERSON_PACE - 1.0) * fight) / n
            print(f"  {a} at a person's pace: boss attacking {att / n:4.1f} of {fight / n:4.1f} s a fight;"
                  f" a person's fight {fight / n * PERSON_PACE:4.0f} s:"
                  f" skilled {sk / att * person:4.0f}%  dodger {dg / att * person:4.0f}%  (Normal accepted: skilled ~630%, GDD 09 step 235)")

    print("\n== Where the skilled player's damage comes from: share of max HP (hits, biggest blow), top five")
    for a in sorted({a for r in runs for a in r["hits"]}):
        tot, hits, top, n = defaultdict(float), defaultdict(int), defaultdict(float), 0
        for r in runs:
            if a in r["hits"]:
                n += 1
                for who, (sh, k, big) in r["hits"][a].get("by", {}).items():
                    tot[who] += sh
                    hits[who] += k
                    top[who] = max(top[who], big)
        best = sorted(tot, key=lambda w: -tot[w])[:5]
        if best:
            print(f"  {a:18s}" + ", ".join(f"{w} {tot[w] / n * 100:.0f}% ({hits[w] / n:.0f}, {top[w] * 100:.0f}%)" for w in best))

    print("\n== Would-be knock-outs and disks per run (4 HP disks, drink below 35%)")
    for n in ("bot", "dodger", "skilled"):
        for r in runs:
            if n not in r["sims"]:
                continue
            s = r["sims"][n]
            rs = s["runs"] + [{"kos": s["kos"], "disks": s["disks_used"]}]
            # Three segments: the field, the Normal Spire (plus the Hard hidden room), the Hard run.
            print(f"  {n:6} " + "  |  ".join(f"KOs {len(x['kos'])} {x['kos']} disks {x['disks']}" for x in rs))

    print("\n== Player level entering each area (median) and enemy levels met")
    for a in sorted({a for r in runs for a in r["area_level"]}):
        lv = [r["area_level"][a] for r in runs if a in r["area_level"]]
        el = [r["enemy_levels"][a] for r in runs if a in r["enemy_levels"]]
        rng = f"{min(e[0] for e in el)}-{max(e[1] for e in el)}" if el else "-"
        print(f"  {a:16} player Lv {med(lv):4.1f}   enemies Lv {rng}")
    print("  level after the Normal clear:", [r.get("normal_end_level") for r in runs], " at the end:", [r["level_end"] for r in runs])

    print("\n== Reactions and statuses landed on enemies per area, median per run (status: debuffs only)")
    for a in sorted({a for r in runs for a in r.get("reactions", {})}):
        keys = sorted({k for r in runs for k in r.get("reactions", {}).get(a, {})})
        row = ", ".join(f"{k.replace('status:', '').lower()} {med([r.get('reactions', {}).get(a, {}).get(k, 0) for r in runs]):g}"
                        for k in keys)
        print(f"  {a:16} {row}")

    print("\n== Weapon tech (GDD 04 tech pace): the run's top weapon type, median [grade]; accepted 18 Dec 2026 (GDD 09)")
    def top(t):
        return max(t.values()) if t else 0.0
    def grade(v):
        names = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Omega"]
        return names[max(i for i, req in enumerate(GRADE_TECH_REQ) if v >= req)]
    for a in sorted({a for r in runs for a in r.get("area_tech", {})}):
        xs = [top(r["area_tech"][a]) for r in runs if a in r.get("area_tech", {})]
        print(f"  {a:16} entering: {med(xs):6.1f} [{grade(med(xs))}]  runs {[round(x) for x in xs]}")
    for key, label in (("normal_end_tech", "after the Normal clear"), ("tech_end", "at the end")):
        xs = [top(r[key]) for r in runs if r.get(key)]
        if xs:
            print(f"  {label:22} {med(xs):6.1f} [{grade(med(xs))}]  runs {[round(x) for x in xs]}  "
                  f"types {[max(r[key], key=r[key].get) for r in runs if r.get(key)]}")

    print("\n== Loot per run (median count by mode)")
    for m in ("Field", "Normal", "Hard"):
        by_rar = defaultdict(list)
        by_grade = defaultdict(list)
        by_type = defaultdict(list)
        for r in runs:
            rows = [x for x in r["loot"] if mode_of(x["area"]) == m]
            c_r, c_g, c_t = defaultdict(int), defaultdict(int), defaultdict(int)
            for x in rows:
                c_t[x["type"]] += 1
                if "rarity" in x:
                    c_r[RARITY[x["rarity"]]] += 1
                if "grade" in x and x["type"] in ("weapon", "armor"):
                    c_g[GRADE[x["grade"]]] += 1
            for k in RARITY:
                by_rar[k].append(c_r[k])
            for k in GRADE:
                by_grade[k].append(c_g[k])
            for k in set(list(c_t) + ["weapon", "armor", "chip", "disk", "material", "key"]):
                by_type[k].append(c_t[k])
        sells = [sum(x.get("sell", 0) for x in r["loot"] if mode_of(x["area"]) == m) for r in runs]
        print(f"  {m}: gear sell value {med(sells):g} (what selling every dropped piece would add)")
        print(f"  {m}: rarity " + ", ".join(f"{k} {med(v):g}" for k, v in by_rar.items() if max(v) > 0)
              + " | grade " + ", ".join(f"{k} {med(v):g}" for k, v in by_grade.items() if max(v) > 0)
              + " | kind " + ", ".join(f"{k} {med(v):g}" for k, v in sorted(by_type.items()) if max(v) > 0))

    print("\n== Item rolls by source (summed over runs; Common/Rare/Epic/Legendary/Mythic; includes chips and disks)")
    tot = defaultdict(lambda: [0] * 5)
    for r in runs:
        for k, v in r.get("loot_sources", {}).items():
            tot[k] = [a + b for a, b in zip(tot[k], v)]
    for k in sorted(tot):
        print(f"  {k:24} " + " ".join(f"{x:4d}" for x in tot[k]))

    print("\n== Economy gained per area (median)")
    for key in sorted({k for r in runs for k in r["econ"]}):
        e = [r["econ"].get(key, {}) for r in runs]
        print(f"  {key:6} " + ", ".join(f"{k} {med([x.get(k, 0) for x in e]):g}" for k in ("gold", "shards", "xp")))


if __name__ == "__main__":
    main()
