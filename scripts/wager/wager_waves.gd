class_name WagerWaves
extends RefCounted
## Builds The Long Wager's waves one at a time (GDD 23) from every region's Encounter recipes: the
## recipe's own line-up, grown by its extras until it costs WAGER_GROWTH more per wave.

## Recipes that need nothing from the ground they were written for (no hazard, no urn, no cocoon).
const RECIPES := ["skirmish", "crossfire", "guard", "swarm", "elite", "warband", "burrow_ambush",
	"fen_skirmish", "fen_crossfire", "fen_guard", "fen_elite", "fen_warband", "fen_rockslide",
	"aw_skirmish", "aw_crossfire", "aw_guard", "aw_elite", "aw_warband", "aw_rockslide",
	"sky_skirmish", "sky_swarm", "sky_guard", "sky_crossfire", "sky_elite", "sky_warband", "sky_burrow_ambush"]


static func growth(n: int) -> float:
	return minf(1.0 + Tuning.WAGER_GROWTH * (n - 1), Tuning.WAGER_GROWTH_MAX)


## A recipe other than the last one.
static func pick(rng: RandomNumberGenerator, last: String = "") -> String:
	var pool := RECIPES.filter(func(id): return id != last)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Wave `n` of recipe `id` as single bodies: [{"kind", "style", and "variant" / "affinity" where the
## recipe fixes them}], in the order they arrive.
static func build(id: String, rng: RandomNumberGenerator, n: int, mode: int) -> Array:
	var line: Array = []
	for w in Encounter.waves(id, rng, mode):
		line.append_array(w)
	var cost := Encounter.wave_cost(line)
	var target := cost * growth(n)
	var extras: Array = Encounter.RECIPES[id].get("extras", [])
	var affinity: int = line[0].get("affinity", -1)
	var next := 0
	var missed := 0
	while missed < extras.size():   # the next extra in turn that still fits; stop when none does
		var kind: String = extras[next % extras.size()]
		next += 1
		var c := Encounter.cost_of(kind)
		if cost + c > target + 0.01:
			missed += 1
			continue
		missed = 0
		cost += c
		var e := {"kind": kind, "count": 1}
		if affinity >= 0:
			e["affinity"] = affinity
		line.append(e)
	line = Encounter.add_extra([line], &"wager", extras)[0]
	var out: Array = []
	for entry in line:
		for _i in int(entry.get("count", 1)):
			var one := {"kind": entry.kind, "style": entry.get("style", "drop")}
			for key in ["variant", "affinity"]:
				if entry.has(key):
					one[key] = entry[key]
			out.append(one)
	return out
