class_name BlightSeeds
extends RefCounted
## Blightseeds (GDD 11 "Blightseeds: where they come from", step 340 R4-24): typed, rare, never guaranteed. Only bosses of
## `Tuning.SEED_MIN_LEVEL` or more drop them, on Hard or harder (`Tuning.SEED_CHANCE`, +0.25% per Overload level, capped).
## Each boss has its own pool of 2-3 types, so the right seed means farming the right boss. No pity. The seed is a material
## `seed_<type>` (the Blightwell's corruption spends it with the endgame, GDD 11).

const TYPES: Array[StringName] = [&"slash", &"pierce", &"blunt", &"crush", &"shot", &"blast", &"force", &"armor", &"relic"]

## Boss kill key -> its seed types.
const POOLS := {
	&"spire_leviathan": [&"shot", &"pierce"],
	&"zenith_sovereign": [&"force", &"blast", &"relic"],
}


static func material_id(type: StringName) -> StringName:
	return StringName("seed_" + String(type))


static func pool(boss: StringName) -> Array:
	return POOLS.get(boss, [])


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
