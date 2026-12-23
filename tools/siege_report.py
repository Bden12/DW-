"""Medians over siege runs (step 429, GDD 19 "Siege measurements"): python tools/siege_report.py <logs of tools/siege_run.gd>.
Groups by region, stage and ward policy. Times are game seconds; damage is a share of max HP (skilled / bot);
heart rows read the last try that saw the heart."""
import json
import sys
from collections import defaultdict
from statistics import median

runs = defaultdict(list)
for path in sys.argv[1:]:
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("SIEGE "):
                d = json.loads(line[6:])
                if d["tries"]:
                    runs[(d["region"], d["stage"], d["wards"] + " bot " + d.get("bot", "chase") + (f" deal {d['offer']}" if d.get("offer") else "") + (" forks" if d.get("forks") else "") + (" rejoin" if d.get("rejoin") else "")
                          + (f" heart x{d['heart_hp']}" if d.get("heart_hp") else "")
                          + (f" siege +{d['siege_lv']} Lv" if d.get("siege_lv") else ""), d["arrival_lv"])].append(d)


def rng(values, fmt="{:.0f}"):
    v = sorted(values)
    if not v:
        return "-"
    m = fmt.format(median(v))
    return m if len(v) == 1 else f"{m} ({fmt.format(v[0])}-{fmt.format(v[-1])})"


def per_seg(tries, key, prefix):
    return [sum(s[key] for n, s in t["segs"].items() if n.startswith(prefix)) for t in tries]


for key in sorted(runs):
    rs = runs[key]
    first = [r["tries"][0] for r in rs]
    wins = [t for r in rs for t in r["tries"] if t["result"] == "WON"]
    print(f"\n== {key[0]} | stage {key[1]} | wards {key[2]} | player Lv {key[3]} vs Lv {first[0]['enemy_lv']} | {len(rs)} runs | HP {rs[0]['max_hp']:.0f}, speed {rs[0]['speed']}")
    print(f"  won on try: {', '.join(str(next((i + 1 for i, t in enumerate(r['tries']) if t['result'] == 'WON'), 'never')) for r in rs)}"
          f"; every try: {', '.join(t['result'] + '@w' + str(t.get('wave', '?')) for r in rs for t in r['tries'])}")
    if not wins:
        wins = first
    print(f"  length of a win {rng([t['len'] for t in wins])} s; Wardheart left {rng([t.get('wardheart', 0) for t in wins])}%, leaks {rng([t.get('leaks', 0) for t in wins])}; walkers jammed on their lane {rng([t.get('jams', 0) for t in wins])}")
    if wins[0].get("lived"):   # step 471: how long a walker lasts and how close it gets, steadier than the Wardheart's figure
        print(f"  a walker lives {rng([sum(t['lived']) / len(t['lived']) for t in wins], '{:.1f}')} s and comes within {rng([sum(t['near']) / len(t['near']) for t in wins], '{:.1f}')} m;"
              f" deal taken in wave {rng([t['deal']['wave'] for t in wins if 'deal' in t])}")
    n = max(len(t["waves"]) for t in wins)
    row = []
    for i in range(n):
        lens, clears = [], []
        for t in wins:
            if i < len(t["waves"]):
                w = t["waves"][i]
                end = t["waves"][i + 1]["t"] if i + 1 < len(t["waves"]) else t["heart"].get("rise")
                if end:
                    lens.append(end - w["t"])
                if w["clear"] > 0:
                    clears.append(w["clear"] - w["t"])
        row.append(f"w{i + 1} {rng(lens)}/{rng(clears)}")
    print("  wave length / its last walker gone: " + "; ".join(row))
    print("  wardheart lost per wave: " + ", ".join(
        f"w{i + 1} {rng([t['segs'].get('w%d' % (i + 1), {}).get('wardheart', 0) for t in wins])}" for i in range(n)))
    print(f"  damage taken, waves: skilled {rng([100 * x for x in per_seg(wins, 'skilled', 'w')])}%, bot {rng([100 * x for x in per_seg(wins, 'bot', 'w')])}%"
          f"; heart: skilled {rng([100 * x for x in per_seg(wins, 'skilled', 'h')])}%, bot {rng([100 * x for x in per_seg(wins, 'bot', 'h')])}%")
    print(f"  knock-outs (skilled / dodger / bot): {rng([len(t['sims']['skilled']['kos']) for t in wins if 'sims' in t])} / "
          f"{rng([len(t['sims']['dodger']['kos']) for t in wins if 'sims' in t])} / {rng([len(t['sims']['bot']['kos']) for t in wins if 'sims' in t])}")
    print(f"  sap: start {wins[0].get('start_sap')}, earned {rng([t.get('earned', 0) for t in wins])}, spent {rng([t['spent'] for t in wins])}, left {rng([t.get('sap_left', 0) for t in wins])}"
          f"; wards built {rng([t['built'] for t in wins])}, upgraded {rng([t['upgraded'] for t in wins])}, choked {rng([t['chokes'] for t in wins])} times"
          f" ({rng([100 * t['choked_s'] / max(t['ward_s'], 1) for t in wins])}% of ward time)")
    hs = [t for t in wins if t["heart"].get("died", -1) > 0 and t["heart"]["first"] > 0]
    if hs:
        ph = {1: [], 2: [], 3: []}
        for t in hs:
            h = t["heart"]
            marks = [h["first"]] + [p[1] for p in h["phases"]] + [h["died"]]
            for i in range(len(marks) - 1):
                ph[i + 1].append(marks[i + 1] - marks[i])
        print(f"  heart {hs[0]['heart']['hp']:.0f} HP: rise to first blow {rng([t['heart']['first'] - t['heart']['rise'] for t in hs])} s; "
              f"fight {rng([t['heart']['died'] - t['heart']['first'] for t in hs], '{:.1f}')} s; phases "
              + " / ".join(rng(ph[i], "{:.1f}") for i in ph)
              + f"; open {rng(per_seg(hs, 'open', 'h'), '{:.1f}')} s, locked {rng(per_seg(hs, 'locked', 'h'), '{:.1f}')} s"
              + f"; coils {rng([t['heart'].get('coils', 0) for t in hs])}, reboots landed {rng([t['heart'].get('reboots', 0) for t in hs])}")
        moves = defaultdict(list)
        for t in hs:
            for m, c in t["heart"]["moves"].items():
                moves[m].append(c)
        print("  heart moves (mean): " + ", ".join(f"{m} {sum(c) / len(hs):.1f}" for m, c in sorted(moves.items())))
