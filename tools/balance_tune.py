#!/usr/bin/env python3
"""Step 621: looks for small number changes that bring the scorecard onto its targets, proves them on seeds it never tuned on, and writes a proposal.
It never edits the game, commits or merges by itself: `apply` writes the numbers into the files once the owner has said yes.

  . tools/sh/env.sh
  python tools/balance_tune.py run name=first [sets=normal,hard] [seeds=8] [proof=16] [tries=6] [reach=0.20] [jobs=6] [hands=skilled]
  python tools/balance_tune.py show name=first
  python tools/balance_tune.py apply name=first      only with the owner's yes; then check.sh, GDD 09, and verify-and-ship
  python tools/balance_tune.py selftest [all]        the search against a made-up game whose answer is known (a minute or two, no Godot)

How it works: take the goal furthest off (drift lines never start a change), move the lever that acts most on it by at most 15% (a third of `reach` if that is more), play the same seeds,
keep the change if the goal came closer and nothing else went clearly off. A lever never ends more than `reach` from where the game has it.
Then game and proposal both play new seeds, and only what still holds there is called proven: a search that keeps the best of several
noisy tries always looks better on the seeds it chose from than it is.
Stopped (python tools/balance_lab.py stop) or cut off, the same command carries on: finished runs are remembered.
"""
import json, math, os, random, statistics as st, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_card as card
import balance_lab as lab

LEVERS = os.path.join(lab.ROOT, "tools", "balance_levers.json")
STEP = 0.15                   # the most one try moves a lever, or a third of `reach` (the most it ends from the game's own value) when that is more
SMALL = 0.03                  # a change under this share isn't worth playing
PROOF_FROM = 101              # the first of the seeds kept for the proof


def goals(rows, begun=()):
    """What the search may act on, worst first: clearly off, or off at all when a change for it was already kept; never a drift line or a table."""
    return sorted((r for r in rows if r["from"] != "stands" and "table" not in r and (r["verdict"] in ("HIGH", "LOW") or r["id"] in begun and r["off"] > 0)),
                  key=lambda r: -r["off"] * r.get("weight", 1.0))


def aim(want, mean):
    """A little inside the edge it passed, so noise doesn't put it straight back out."""
    lo, hi = want
    if hi is not None and mean > hi:
        return hi - 0.25 * (hi - (lo or 0.0))
    return lo + 0.25 * ((hi if hi is not None else lo * 1.5) - lo)


def next_value(lever, power, now, start, row, reach):
    """Where to put the lever for this goal, or None when it can't usefully move."""
    want = max(aim(row["want"], row["mean"]), 0.05)
    factor = (want / max(row["mean"], 0.05)) ** (1.0 / power)
    step = max(STEP, reach / 3.0)
    factor = min(max(factor, 1.0 - min(step, 0.5)), 1.0 + step)
    v = now * factor
    v = min(max(v, start * max(1.0 - reach, 0.1), lever["within"][0]), start * (1.0 + reach), lever["within"][1])
    v = round(v, 3 if abs(start) < 3 else 1)
    return v if abs(v / now - 1.0) >= SMALL else None


def choices(row, levers, values, start, failed, reach):
    """[(lever, its new value)] for this goal, the strongest lever first."""
    out = []
    for lever in levers:
        power = lever["moves"].get(row["id"], 0.0)
        if abs(power) < 0.35:
            continue   # a side effect, not a way to do it
        v = next_value(lever, power, values.get(lever["id"], start[lever["id"]]), start[lever["id"]], row, reach)
        if v is not None and (lever["id"], row["id"], v > values.get(lever["id"], start[lever["id"]])) not in failed:
            out.append((abs(power), lever, v))
    return [(l, v) for _p, l, v in sorted(out, key=lambda x: -x[0])]


def total_off(rows):
    return sum(r["off"] * r.get("weight", 1.0) for r in rows if r["from"] != "stands")


def newly_off(before, after):
    was = {r["id"]: r for r in before}
    return [r for r in after if r["verdict"] in ("HIGH", "LOW") and r["id"] in was and was[r["id"]]["verdict"] != r["verdict"]
            and r["off"] > was[r["id"]]["off"] + 0.02]


def search(measure, levers, start, tries, reach=0.20, say=lambda x: print(x, flush=True)):
    """`measure(values)` gives scorecard rows. Returns (values, story): the numbers kept and every try, in order."""
    values, failed, story = {}, set(), []
    rows = measure({})
    first = rows
    for _ in range(tries):
        pick = next(((g, lv) for g in goals(rows, {s["goal"] for s in story if s["kept"]}) for lv in choices(g, levers, values, start, failed, reach)[:1]), None)
        if pick is None:
            break
        goal, (lever, v) = pick
        now = values.get(lever["id"], start[lever["id"]])
        say(f"try {len(story) + 1}: {goal['title']} [{goal['set']}] is {goal['mean']:.1f}, wanted {card.band(goal['want'])}: {lever['title']} {now:g} -> {v:g}")
        new = measure({**values, lever["id"]: v})
        got = next(r for r in new if r["id"] == goal["id"])
        hurt = newly_off(first, new)
        kept = got["off"] < goal["off"] and total_off(new) < total_off(rows) and not hurt
        why = "closer" if kept else ("now clearly off: " + ", ".join(r["title"] for r in hurt) if hurt else "no closer")
        say(f"  {'kept' if kept else 'dropped'} ({why}): it is {got['mean']:.1f} now")
        story.append({"goal": goal["id"], "goal_title": goal["title"], "lever": lever["id"], "lever_title": lever["title"], "from": now, "to": v,
                      "was": goal["mean"], "got": got["mean"], "kept": kept, "why": why})
        if kept:
            values[lever["id"]] = v
            rows = new
        else:
            failed.add((lever["id"], goal["id"], v > now))
    return values, story


def proof(before, after):
    """For every target on seeds neither side was tuned on: fixed, better, worse, or no clear change (the 90% range of the difference holds 0)."""
    out = []
    was = {r["id"]: r for r in before}
    for b in after:
        a = was.get(b["id"])
        if a is None or "table" in b:
            continue
        lo, hi = lab.spread(lambda rng: b["draw"](rng) - a["draw"](rng))
        apart = lo > 0 or hi < 0
        if a["off"] > 0 and b["off"] < a["off"] and apart:
            word = "fixed" if b["verdict"] == "ON" else "better"
        elif b["off"] > a["off"] + 0.02 and b["verdict"] in ("HIGH", "LOW") and apart:
            word = "worse"
        else:
            word = "no clear change"
        out.append({**b, "was": a["mean"], "word": word})
    return out


# --- The proposal ------------------------------------------------------------------------------------

def folder(name):
    return os.path.join(lab.LAB, "proposals", name)


def judged(values, story, rows):
    """PROVEN = a goal it set out to fix is closer on the new seeds (not always on target: the report says so), and nothing is worse there."""
    if not values:
        return "NOTHING TO PROPOSE"
    aimed = {s["goal"] for s in story if s["kept"]}
    good = any(r["word"] in ("fixed", "better") for r in rows if r["id"] in aimed)
    return "PROVEN" if good and not any(r["word"] == "worse" for r in rows) else "NOT PROVEN"


def write_proposal(name, levers, start, values, story, rows, opt):
    os.makedirs(folder(name), exist_ok=True)
    titles = {l["id"]: l for l in levers}
    verdict = judged(values, story, rows)
    out = [f"# Balance proposal: {name}", "", f"**{verdict}** (sets {opt['sets']}, {opt['seeds']} seeds to tune, {opt['proof']} new ones to prove, {opt['hands']} hands)", ""]
    aimed = {x["goal"] for x in story if x["kept"]}
    short = [r for r in rows if r["id"] in aimed and r["word"] != "worse" and r["off"] > 0]
    out += [f"**Better isn't there yet:** {r['title']} ({r['set']}) reaches {r['mean']:.1f}, wanted {card.band(r['want'])}." for r in short] + ([""] if short else [])
    stops = [k for k, v in values.items() if v in titles[k]["within"]]
    out += [f"**At its limit:** {titles[k]['title']} may not go past {values[k]:g}; more needs another number or a design change." for k in stops] + ([""] if stops else [])
    if values:
        out += ["| Number | Now | Proposed | |", "|---|---|---|---|"]
        out += [f"| {titles[k]['title']} (`{titles[k]['file']}`) | {start[k]:g} | {v:g} | {100 * (v / start[k] - 1):+.0f}% |" for k, v in values.items()]
        out += ["", "On seeds it was not tuned on:", "", "| Target | Wanted | Now | With the change | |", "|---|---|---|---|---|"]
        out += [f"| {r['title']} ({r['set']}) | {card.band(r['want'])} | {r['was']:.1f} | {r['mean']:.1f} ({r['lo']:.1f} to {r['hi']:.1f}) | {r['word']} |"
                for r in sorted(rows, key=lambda r: ["worse", "fixed", "better", "no clear change"].index(r["word"]))]
    out += ["", "Tried:", ""] + [f"- {s['goal_title']}: {s['lever_title']} {s['from']:g} -> {s['to']:g}, {s['was']:.1f} -> {s['got']:.1f}: {'kept' if s['kept'] else 'dropped'} ({s['why']})" for s in story]
    if not story:
        out.append("- nothing: no goal was clearly off, or no lever may move the ones that were")
    text = "\n".join(out) + "\n"
    with open(os.path.join(folder(name), "proposal.md"), "w", encoding="utf-8") as f:
        f.write(text)
    with open(os.path.join(folder(name), "values.json"), "w", encoding="utf-8") as f:
        json.dump({"verdict": verdict, "start": {k: start[k] for k in values}, "values": values}, f, indent=1)
    return text


def run(opt):
    targets = card.load()
    levers = card.load(LEVERS)["levers"]
    names = card.names_from(targets, opt)
    opt["sets"] = ",".join(names)
    start = {l["id"]: lab.value_of(l) for l in levers}
    usable = [l for l in levers if set(l["sets"]) & set(names)]

    def measure(values, seeds=None, first=1):
        seeds = seeds or opt["seeds"]
        changed = {l["id"]: l for l in levers if l["id"] in values}
        results = {}
        for n in names:   # a set no changed lever reaches is the game's own
            mine = {k: v for k, v in values.items() if n in changed[k]["sets"]}
            results.update(lab.get(card.plan_for(targets, [n], seeds, opt["hands"], first), int(opt["jobs"]), levers, mine))
        return card.score(results, targets, opt["hands"])

    values, story = search(measure, usable, start, int(opt["tries"]), float(opt["reach"]))
    rows = []
    if values:
        print("proof: the game and the proposal on new seeds")
        rows = proof(measure({}, opt["proof"], PROOF_FROM), measure(values, opt["proof"], PROOF_FROM))
    print("\n" + write_proposal(opt["name"], levers, start, values, story, rows, opt))
    print(f"written to {folder(opt['name'])}")
    lab.drop_copies()


def apply(name):
    with open(os.path.join(folder(name), "values.json"), encoding="utf-8") as f:
        p = json.load(f)
    if p["verdict"] != "PROVEN":
        sys.exit(f"{name}: {p['verdict']}, so there is nothing to apply")
    levers = card.load(LEVERS)["levers"]
    for l in levers:
        if l["id"] in p["values"] and abs(lab.value_of(l) - p["start"][l["id"]]) > 1e-6:
            sys.exit(f"{l['title']} is {lab.value_of(l):g} now, it was {p['start'][l['id']]:g} when this was measured: run the tuner again")
    for rel, text in lab.changed_files(levers, p["values"]).items():
        with open(os.path.join(lab.ROOT, rel), "w", encoding="utf-8", newline="") as f:
            f.write(text)
        print("changed " + rel)
    print("not committed. Next: tools/sh/check.sh, the numbers' comments, GDD 09, then verify-and-ship")


# --- The search against a made-up game ---------------------------------------------------------------

def selftest(full):
    """Games with known faults and the real runs' noise. The search has to find the fault, and mostly leave a sound game alone."""
    levers = [{"id": "dmg", "title": "damage", "sets": ["s"], "within": [0.1, 9.0], "moves": {"rooms": 0.9}},
              {"id": "boss", "title": "boss damage", "sets": ["s"], "within": [0.1, 9.0], "moves": {"boss": 0.9}}]
    targets = {"sets": {"s": {"title": "made up", "args": "s", "seeds": 10}}, "targets": [
        {"id": "rooms", "set": "s", "measure": "taken r", "title": "rooms", "want": [280.0, 420.0], "from": "owner"},
        {"id": "boss", "set": "s", "measure": "taken b", "title": "boss", "want": [170.0, 270.0], "from": "owner"},
        {"id": "side", "set": "s", "measure": "taken r", "title": "guard", "want": [200.0, 500.0], "from": "stands"}]}

    def trial(k, fault, seeds, reach):
        def measure(values, first=0, n=10):
            runs = {}
            for s in range(n):
                rng = random.Random(f"{k}|{sorted(values.items())}|{first + s}")
                hit = lambda base, sd: base * math.exp(rng.gauss(-sd * sd / 2, sd)) / 100.0
                runs[s] = {"broken": "", "hits": {"r": {"all": hit(350.0 * fault * values.get("dmg", 1.0), 0.3)}, "b": {"all": hit(220.0 * values.get("boss", 1.0), 0.32)}}}
            return card.score({("s", "h"): runs}, targets, "h")
        values, story = search(measure, levers, {"dmg": 1.0, "boss": 1.0}, 6, reach, say=lambda *_: None)
        rows = proof(measure({}, 1000, seeds), measure(values, 1000, seeds)) if values else []
        return values, judged(values, story, rows) == "PROVEN"

    ok = True
    for seeds, reach in [(16, 0.20)] + ([(16, 0.40), (30, 0.20)] if full else []):
        print(f"proof={seeds} reach={reach:.2f}")
        for name, fault in [("sound", 1.0), ("hits 60% too hard", 1.6), ("hits 40% too soft", 0.6)]:
            done = [trial(k, fault, seeds, reach) for k in range(60)]
            right = sum(p and fault != 1.0 and "dmg" in v and (v["dmg"] < 1.0) == (fault > 1.0) for v, p in done)
            wrong = sum(p for _v, p in done) - right
            print(f"  {name:20} proven and right {right}/60, proven and wrong {wrong}/60, nothing proven {60 - right - wrong}/60", flush=True)
            ok = ok and wrong <= 2 and (fault == 1.0 or right >= 24)
    print("selftest " + ("PASS" if ok else "FAIL"))
    sys.exit(0 if ok else 1)


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    opt = {"name": "", "sets": "", "seeds": "8", "proof": "16", "tries": "6", "reach": "0.20", "jobs": "6", "hands": "skilled"}
    for a in sys.argv[2:]:
        if what == "selftest":
            break
        k, _, v = a.partition("=")
        if k not in opt:
            sys.exit(__doc__)
        opt[k] = v
    if what == "selftest":
        selftest("all" in sys.argv)
    elif what in ("run", "show", "apply") and opt["name"]:
        if what == "run":
            try:
                run(opt)
            except lab.Stopped:
                sys.exit("stopped: run the same command to carry on")
        elif what == "show":
            print(open(os.path.join(folder(opt["name"]), "proposal.md"), encoding="utf-8").read())
        else:
            apply(opt["name"])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
