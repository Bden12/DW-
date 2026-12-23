class_name OverloadLadder
## Overload N, the endless dungeon difficulty (GDD 10, step 400). It opens when the Zenith Sovereign falls on
## Nightmare. You arm a level for one dungeon at the Mode Stone; the next build of that dungeon is Nightmare with
## the level's multipliers on top (`DungeonBase.overload`). One run per arming; the field keeps story mode.
## (The Shock + Burn reaction of the same name is `Reactions`' &"overload"; the two share nothing.)

const BASE_MODE := Enums.Mode.NIGHTMARE


## The Overload level of the dungeon `n` stands in; 0 in a field, the camp or a dungeon without one. Hazards and
## spawners ask this, so whatever is built inside a dungeon, by anyone, is on its level.
static func of(n: Node) -> int:
	while n != null:
		if n is DungeonBase:
			return (n as DungeonBase).overload
		n = n.get_parent()
	return 0


## The `kills` counter that keeps a dungeon's best cleared level.
static func best_key(dungeon_id: StringName) -> StringName:
	return StringName("overload_best_" + String(dungeon_id))


## The `kills` counter that keeps the level a dungeon's caches are paid up to (step 458; a save from before it reads 0, so
## its next new best pays the ones it had passed).
static func paid_key(dungeon_id: StringName) -> StringName:
	return StringName("overload_paid_" + String(dungeon_id))


static func best(p: PlayerProgress, dungeon_id: StringName) -> int:
	return int(p.kills.get(best_key(dungeon_id), 0))


## The best level cleared in any dungeon.
static func best_any(p: PlayerProgress) -> int:
	var top := 0
	for k in p.kills:
		if String(k).begins_with("overload_best_"):
			top = maxi(top, int(p.kills[k]))
	return top


## The highest level that may be armed: a few past your best anywhere, so the ladder is climbed, not skipped.
static func top_pick(p: PlayerProgress) -> int:
	return best_any(p) + Tuning.OVERLOAD_REACH


## Dungeons you can take on: every cleared one, a region's several (region 4) each on their own.
## [{"id": records id, "name": title}]
static func dungeons(p: PlayerProgress) -> Array:
	var out: Array = []
	for def in RegionDef.all():
		if not def.listed:
			continue
		if def.dungeons.is_empty():
			if def.dungeon_script != null and p.dungeon_records.has(def.records_id):
				out.append({"id": def.records_id, "name": def.dungeon_name if def.dungeon_name != "" else DrownedSpire.NAME})
			continue
		for dd in def.dungeons:
			if dd.dungeon_script != null and p.dungeon_records.has(dd.records_id):
				out.append({"id": dd.records_id, "name": dd.name})
	return out


## Writes a clear. Returns the cache levels (Tuning.OVERLOAD_CACHES) it pays in this dungeon, each once.
static func record_clear(p: PlayerProgress, dungeon_id: StringName, n: int) -> Array[int]:
	var out: Array[int] = []
	var was := best(p, dungeon_id)
	if n <= was:
		return out
	p.kills[best_key(dungeon_id)] = n
	var paid := int(p.kills.get(paid_key(dungeon_id), 0))
	for at in Tuning.OVERLOAD_CACHES:
		if paid < at and n >= at:
			out.append(at)
	p.kills[paid_key(dungeon_id)] = n
	return out


## What level `n` does, for the menu.
static func describe(n: int) -> String:
	var hp := Difficulty.overload_hp_mult(n)
	return "On top of Nightmare: enemy HP ×%s, damage ×%.2f.\nXP ×%.2f, shards and gold ×%.2f, Legendary and Mythic odds ×%.2f." % [
		("%.2f" % hp) if hp < 1000.0 else String.num_scientific(hp), Difficulty.overload_dmg_mult(n),
		Difficulty.overload_xp_mult(n), Difficulty.overload_shard_mult(n), Difficulty.overload_top_rarity_mult(n)]
