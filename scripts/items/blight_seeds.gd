class_name BlightSeeds
extends RefCounted
## Blightseeds (GDD 11 "Blightseeds: where they come from", step 340 R4-24): typed, rare, never guaranteed. Only bosses of
## `Tuning.SEED_MIN_LEVEL` or more drop them, on Hard or harder (`Tuning.SEED_CHANCE`, +0.25% per Overload level, capped).
## Each boss has its own pool of 2-3 types, so the right seed means farming the right boss. No pity. The seed is a material
## `seed_<type>`; the Blightwell's full corruption spends it (`Ascension`, step 405). The old Relic seed is the PRISM: it fits any
## weapon or armor (relics are never corrupted), under its old id so saves keep theirs.

const TYPES: Array[StringName] = [&"slash", &"pierce", &"blunt", &"crush", &"shot", &"blast", &"force", &"cast", &"armor", &"relic"]

const PRISM := &"relic"

## Boss kill key -> its seed types.
const POOLS := {
	&"spire_leviathan": [&"shot", &"pierce"],
	&"gloam_matriarch": [&"slash", &"crush", &"cast"],
	&"specimen_zero": [&"shot", &"blunt"],
	&"solarch": [&"slash", &"force", &"cast"],
	&"lunarch": [&"pierce", &"blast", &"armor"],
	&"astrarch": [&"blunt", &"crush", &"armor"],
	&"tolmarrow": [&"blunt", &"crush", &"armor"],   # step 427
	&"lode_warden": [&"blunt", &"force", &"armor"],   # step 435
	&"bellwether": [&"slash", &"force", &"armor"],   # step 434
	&"klaxon": [&"blunt", &"shot", &"armor"],   # step 438
	&"vesper": [&"force", &"pierce", &"relic"],   # step 445
	&"zenith_sovereign": [&"force", &"blast", &"relic"],
}


## Step 536: the types players can meet. Cast's drops from no boss and is on no page until a Cast weapon can be had.
static func open_types() -> Array:
	return TYPES.filter(func(t): return t != &"cast" or SliceContent.cast_open())


static func material_id(type: StringName) -> StringName:
	return StringName("seed_" + String(type))


static func name_of(type: StringName) -> String:
	return "%s Blightseed" % ("Prism" if type == PRISM else String(type).capitalize())


static func count(p: PlayerProgress, type: StringName) -> int:
	return int(p.inventory.materials.get(material_id(type), 0))


static func total(p: PlayerProgress) -> int:
	return TYPES.reduce(func(n, t): return n + count(p, t), 0)


static func add(p: PlayerProgress, type: StringName, n: int = 1) -> void:
	p.inventory.materials[material_id(type)] = maxi(count(p, type) + n, 0)


## The bosses whose pool holds `type`.
static func sources(type: StringName) -> Array:
	return POOLS.keys().filter(func(b): return POOLS[b].has(type))


# --- Trading (Tuning.SEED_TRADE seeds for one of your choice) ----------------------------------------------

## The seeds a trade for `want` would take, as {type: n}: from your largest piles of other types, Prisms last.
## Empty when you hold too few. A Prism can't be traded for.
static func trade_cost(p: PlayerProgress, want: StringName) -> Dictionary:
	var left := {}
	for t in TYPES:
		if t != want and count(p, t) > 0:
			left[t] = count(p, t)
	var out := {}
	if want == PRISM:
		return out
	for i in Tuning.SEED_TRADE:
		var best := &""
		for t in left:
			if left[t] > 0 and (best == &"" or (best == PRISM and t != PRISM) or (t != PRISM and left[t] > left[best])):
				best = t
		if best == &"":
			return {}
		left[best] -= 1
		out[best] = int(out.get(best, 0)) + 1
	return out


static func trade(p: PlayerProgress, want: StringName) -> bool:
	var cost := trade_cost(p, want)
	if cost.is_empty():
		return false
	for t in cost:
		add(p, t, -int(cost[t]))
	add(p, want)
	return true


static func pool(boss: StringName) -> Array:
	return POOLS.get(boss, []).filter(func(t): return t != &"cast" or SliceContent.cast_open())


## The chance of a seed from one kill (0 on Normal, below the level floor, or for a boss with no pool).
## `overload` is the Overload level (0 when not in Overload; it counts only on Very Hard or harder).
static func chance(boss: StringName, level: int, mode: Enums.Mode, overload: int = 0) -> float:
	if pool(boss).is_empty() or level < Tuning.SEED_MIN_LEVEL:
		return 0.0
	var c: float = Tuning.SEED_CHANCE[int(mode)]
	if c > 0.0 and overload > 0 and mode >= Enums.Mode.VERY_HARD:
		c = minf(Tuning.SEED_CAP, c + Tuning.SEED_OVERLOAD_STEP * overload)
	return c


## Rolls a kill: the seed's type, or &"" for none.
static func roll(rng: RandomNumberGenerator, boss: StringName, level: int, mode: Enums.Mode, overload: int = 0) -> StringName:
	var c := chance(boss, level, mode, overload)
	if c <= 0.0 or rng.randf() >= c:
		return &""
	var p := pool(boss)
	return p[rng.randi() % p.size()]
