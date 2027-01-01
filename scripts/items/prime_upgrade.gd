class_name PrimeUpgrade
## Prime weapon upgrades at the Forge (GDD 04). Upgrades never fail.


static func fodder_value(grade: Enums.Grade, rarity: Enums.Rarity) -> float:
	return Tuning.FODDER_GRADE_VALUE[grade] * Tuning.FODDER_RARITY_VALUE[rarity]


static func fodder_needed(next_level: int) -> int:
	return roundi(Tuning.PRIME_FODDER_BASE * pow(next_level, Tuning.PRIME_FODDER_EXP))


static func needs_material(next_level: int) -> bool:
	return next_level in Tuning.PRIME_MATERIAL_LEVELS


## Attack multiplier of a Prime weapon at an upgrade level (includes the +15% Prime bonus).
static func atk_mult(level: int) -> float:
	return (1.0 + Tuning.PRIME_ATK_BONUS) * (1.0 + Tuning.PRIME_ATK_PER_LEVEL * level)


static func effects_unlocked(level: int) -> int:
	var n := 0
	for l in Tuning.PRIME_EFFECT_LEVELS:
		if level >= l:
			n += 1
	return n


## Checks whether an upgrade can happen. fodder is an Array of {grade, rarity}.
static func can_upgrade(current_level: int, fodder: Array, p_has_material: bool) -> bool:
	var next := current_level + 1
	if next > Tuning.PRIME_MAX_LEVEL:
		return false
	if needs_material(next) and not p_has_material:
		return false
	var total := 0.0
	for f in fodder:
		total += fodder_value(f.grade, f.rarity)
	return total >= fodder_needed(next)


static func item_value(g: GearItem) -> float:
	return fodder_value(g.weapon.grade, g.rarity)


## Bag weapons that can be fed to `target`: not equipped, not Prime, not the target itself.
static func fodder_candidates(target: GearItem, p: PlayerProgress) -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g in p.inventory.weapons():
		if g != target and not g.prime and not g.is_ascended() and not g.aetherforged and not g.pure and not g.locked and not p.equipment.is_equipped(g):
			out.append(g)
	out.sort_custom(func(a, b): return item_value(a) < item_value(b))
	return out


## Points still missing for the next level, after the carried-over points.
static func points_missing(target: GearItem) -> float:
	return maxf(fodder_needed(target.prime_level + 1) - target.prime_points, 0.0)


## Cheapest-first pick that covers the next level. Pieces in a loadout are left for you to pick by hand (step 382).
static func auto_pick(target: GearItem, p: PlayerProgress) -> Array[GearItem]:
	var need := points_missing(target)
	var picked: Array[GearItem] = []
	var total := 0.0
	for g in fodder_candidates(target, p):
		if total >= need:
			break
		if not Loadouts.numbers_of(p, g).is_empty():
			continue
		picked.append(g)
		total += item_value(g)
	return picked


static func has_material(p: PlayerProgress) -> bool:
	return p.inventory.materials.get(Tuning.PRIME_MATERIAL, 0) > 0


## Why the next upgrade can't happen yet ("" if it can).
static func blocker(target: GearItem, fodder: Array, p: PlayerProgress) -> String:
	if not target.prime:
		return "not a Prime weapon"
	if target.is_ascended():
		return Ascension.CLOSED
	var next := target.prime_level + 1
	if next > Tuning.PRIME_MAX_LEVEL:
		return "already +%d" % Tuning.PRIME_MAX_LEVEL
	if needs_material(next) and not has_material(p):
		return "needs a Spire Core"
	var total := target.prime_points
	for g in fodder:
		total += item_value(g)
	if total < fodder_needed(next):
		return "needs %d more fodder points" % ceili(fodder_needed(next) - total)
	var have := Dismantle.count(p, target.weapon.family)
	if have < Dismantle.upgrade_cost(next):
		return "needs %d %s (you have %d)" % [Dismantle.upgrade_cost(next), SliceContent.component_name(target.weapon.family), have]
	return ""


## Everything the next level is short of, for the button: ["205 fodder points", "1 Blade Fragments"] (step 705).
static func shortages(target: GearItem, fodder: Array, p: PlayerProgress) -> Array[String]:
	var out: Array[String] = []
	var next := target.prime_level + 1
	if next > Tuning.PRIME_MAX_LEVEL:
		return out
	var total := target.prime_points
	for g in fodder:
		total += item_value(g)
	if total < fodder_needed(next):
		out.append("%d fodder points" % ceili(fodder_needed(next) - total))
	if needs_material(next) and not has_material(p):
		out.append("1 Spire Core")
	var parts := Dismantle.upgrade_cost(next) - Dismantle.count(p, target.weapon.family)
	if parts > 0:
		out.append("%d %s" % [parts, SliceContent.component_name(target.weapon.family)])
	return out


## Feeds `fodder` to `target` and raises it one level. Overflow points carry over.
## Returns false (and changes nothing) if blocker() isn't empty.
static func upgrade(target: GearItem, fodder: Array, p: PlayerProgress) -> bool:
	if blocker(target, fodder, p) != "":
		return false
	var next := target.prime_level + 1
	var total := target.prime_points
	for g in fodder:
		total += item_value(g)
		p.inventory.remove_gear(g)
	if needs_material(next):
		p.inventory.materials[Tuning.PRIME_MATERIAL] -= 1
	p.inventory.materials[SliceContent.component_id(target.weapon.family)] -= Dismantle.upgrade_cost(next)
	target.prime_level = next
	target.prime_points = total - fodder_needed(next)
	return true


# --- Prime Imprint (step 420; docs/PLAN-top-tier.md D7, row T11) --------------------------------------

## Why the Prime `from` can't be used up for an imprint ("" = it can). A worn one comes off first, as for dismantling.
static func imprint_source_blocker(p: PlayerProgress, from: GearItem) -> String:
	if from == null or not from.is_weapon() or not from.prime:
		return "not a Prime weapon"
	if from.is_ascended():
		return Ascension.CLOSED
	if p.equipment.is_equipped(from):
		return "Unequip first"
	if not p.inventory.gear.has(from):
		return "not in the bag"
	return "Locked" if from.locked else ""


## Weapons `from` can make Prime: worn or bagged, of its weapon type, not Prime and not ascended.
static func imprint_targets(p: PlayerProgress, from: GearItem) -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g: GearItem in p.all_gear():
		if g != from and g.is_weapon() and g.weapon.type == from.weapon.type and not g.prime and not g.is_ascended():
			out.append(g)
	return out


static func imprint_blocker(p: PlayerProgress, from: GearItem, to: GearItem) -> String:
	var why := imprint_source_blocker(p, from)
	if why != "":
		return why
	if not imprint_targets(p, from).has(to):
		return "needs another %s weapon that isn't Prime" % Enums.WEAPON_TYPE_NAMES[from.weapon.type]
	if int(p.inventory.materials.get(Tuning.PRIME_MATERIAL, 0)) < Tuning.PRIME_IMPRINT_CORES:
		return "needs a Spire Core"
	return ""


## Uses up `from`: `to` becomes Prime with its level, carried points and effect picks. The chips of `from` come back;
## everything else on it is gone. False (and nothing changes) if blocked.
static func imprint(p: PlayerProgress, from: GearItem, to: GearItem) -> bool:
	if imprint_blocker(p, from, to) != "":
		return false
	p.inventory.materials[Tuning.PRIME_MATERIAL] -= Tuning.PRIME_IMPRINT_CORES
	to.prime = true
	to.prime_level = from.prime_level
	to.prime_points = from.prime_points
	to.prime_choice = from.prime_choice.duplicate()
	for c in from.unsocket_all():
		p.inventory.add_chip(c)
	p.inventory.remove_gear(from)
	return true


## The fixed Prime effects for each weapon type (GDD 04), by unlock order (+3, +6, +10).
static func effect_texts(t: Enums.WeaponType) -> Array:
	var crit := "+%d%% crit damage" % roundi(Tuning.PRIME_CRIT_DMG * 100)
	match t:
		Enums.WeaponType.SLASH:
			return ["Every %dth swing releases a slash wave" % Tuning.PRIME_EVERY_N, crit, "The slash wave splits in three"]
		Enums.WeaponType.BLUNT:
			return ["Every %dth swing sends out a shockwave" % Tuning.PRIME_EVERY_N, crit, "The shockwave grows and hits harder"]
		Enums.WeaponType.SHOT:
			return ["Every %dth shot pierces" % Tuning.PRIME_EVERY_N, crit, "The piercing shot fires three rounds"]
		Enums.WeaponType.PIERCE:
			return ["Every %dth thrust throws a piercing spike" % Tuning.PRIME_EVERY_N, crit, "The spike flies further and hits harder"]
		Enums.WeaponType.CRUSH:
			return ["Every %dth blow leaves an aftershock where it lands" % Tuning.PRIME_EVERY_N, crit, "The aftershock grows and hits harder"]
		Enums.WeaponType.BLAST:
			return ["Every %dth round bursts wider" % Tuning.PRIME_EVERY_N, crit, "That round fires three shells"]
		Enums.WeaponType.FORCE:
			return ["Every %dth punch throws a force palm" % Tuning.PRIME_EVERY_N, crit, "The palm reaches further and hits harder"]
		Enums.WeaponType.CAST:
			return ["Every %dth blow calls a star down on its target" % Tuning.PRIME_EVERY_N, crit, "The star bursts wider and hits harder"]
	return ["", crit, ""]


static func crit_dmg_bonus(g: GearItem) -> float:
	return Tuning.PRIME_CRIT_DMG if g and g.prime and effects_unlocked(g.prime_level) >= 2 and PrimeEffects.chosen(g, 1) == 0 else 0.0
