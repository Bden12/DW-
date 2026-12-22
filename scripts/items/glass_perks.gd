class_name GlassPerks
extends RefCounted
## Step 169 (Builds B11, GDD 22 Trade-offs): glass perks. A dropped piece on Hard and up may roll one of these
## in place of its family's perk, and the Blightwell's early corruption can twist a perk into one. Each gives a big
## upside (a share of weapon damage, crit, spell power or haste) and makes you take more damage
## (`Tuning.GLASS_PERK_RATIO` of the upside). Numbers: `Tuning.GLASS_PERKS`. The id is saved in `GearItem.perk`,
## so an old build that doesn't know it just loads no perk.


static func has(id: StringName) -> bool:
	return Tuning.GLASS_PERKS.has(id)


## Whether a saved id is a glass perk this kind of piece may hold.
static func valid(is_weapon: bool, id: StringName) -> bool:
	return has(id) and Tuning.GLASS_PERKS[id].slot == ("weapon" if is_weapon else "armor")


static func pool(is_weapon: bool) -> Array:
	return Tuning.GLASS_PERKS.keys().filter(func(id): return valid(is_weapon, id))


static func roll(rng: RandomNumberGenerator, is_weapon: bool) -> StringName:
	var p := pool(is_weapon)
	return p[rng.randi() % p.size()]


static func display_name(id: StringName) -> String:
	return Tuning.GLASS_PERKS[id].name if has(id) else ""


static func up(id: StringName) -> float:
	return float(Tuning.GLASS_PERKS[id].up) if has(id) else 0.0


## The extra damage taken.
static func down(id: StringName) -> float:
	return up(id) * Tuning.GLASS_PERK_RATIO


static func describe(id: StringName) -> String:
	if not has(id):
		return ""
	return "GLASS: +%d%% %s, but you take +%d%% damage." % [roundi(up(id) * 100), Tuning.GLASS_PERKS[id].what, roundi(down(id) * 100)]
