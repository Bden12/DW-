class_name PrimeUpgrade
## Prime weapon upgrades at the Forge (GDD 04). Upgrades never fail. Step 706: a level costs Weapon Parts, and at four of
## them a Prime Heart; spare weapons are dismantled for Parts instead of being fed in.


## Weapon Parts the level `next_level` costs.
static func parts_needed(next_level: int) -> int:
	return roundi(Tuning.PRIME_PARTS_BASE * pow(next_level, Tuning.PRIME_PARTS_EXP))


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


## Why the next upgrade can't happen yet ("" if it can).
static func blocker(target: GearItem, p: PlayerProgress) -> String:
	if not target.prime:
		return "not a Prime weapon"
	if target.is_ascended():
		return Ascension.CLOSED
	if target.prime_level >= Tuning.PRIME_MAX_LEVEL:
		return "already +%d" % Tuning.PRIME_MAX_LEVEL
	var short := shortages(target, p)
	return "" if short.is_empty() else "short of " + " + ".join(short)


## Everything the next level is short of: ["20 Weapon Parts", "1 Prime Heart"] (step 705).
static func shortages(target: GearItem, p: PlayerProgress) -> Array[String]:
	var out: Array[String] = []
	var next := target.prime_level + 1
	if next > Tuning.PRIME_MAX_LEVEL:
		return out
	var parts := parts_needed(next) - Materials.count(p, Materials.PARTS)
	if parts > 0:
		out.append(Materials.amount(Materials.PARTS, parts))
	if needs_material(next) and Materials.count(p, Materials.HEART) < 1:
		out.append("1 Prime Heart")
	return out


## Raises `target` one level. Returns false (and changes nothing) if blocker() isn't empty.
static func upgrade(target: GearItem, p: PlayerProgress) -> bool:
	if blocker(target, p) != "":
		return false
	var next := target.prime_level + 1
	if needs_material(next):
		p.inventory.materials[Materials.HEART] -= 1
	p.inventory.materials[Materials.PARTS] -= parts_needed(next)
	target.prime_level = next
	return true


## The plain spare weapons the Forge offers to dismantle: in the bag and free to go (not worn, locked, bought or in a loadout), and
## nothing you may regret (`Dismantle.needs_warning`: a Prime, Epic and up, Delta and up, masterworked).
static func spares(p: PlayerProgress) -> Array:
	return p.inventory.weapons().filter(func(w): return Dismantle.blocker(p, w) == "" and not Dismantle.needs_warning(w) and Loadouts.badge(p, w) == "")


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


## Weapons `from` can lift: worn or bagged, of its weapon type, not ascended, and not Prime or a Prime of a lower level (step 706).
static func imprint_targets(p: PlayerProgress, from: GearItem) -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g: GearItem in p.all_gear():
		if g != from and g.is_weapon() and g.weapon.type == from.weapon.type and not g.is_ascended() \
				and (not g.prime or g.prime_level < from.prime_level):
			out.append(g)
	return out


## The Primes of yours that could lift `to` but for a reason, best first: [{"from", "why"}] (step 730: the one in your hand was simply not
## shown, so a Prime's levels looked stuck to it).
static func imprint_held_back(p: PlayerProgress, to: GearItem) -> Array:
	var out := []
	for g: GearItem in p.all_gear():
		if g.is_weapon() and g.prime and not g.is_ascended() and imprint_source_blocker(p, g) != "" and imprint_targets(p, g).has(to):
			out.append({"from": g, "why": imprint_source_blocker(p, g)})
	out.sort_custom(func(a, b): return a.from.prime_level > b.from.prime_level)
	return out


## What an imprint onto `to` should warn of: "" when you can use it. It never blocks: tech grows.
static func tech_warning(p: PlayerProgress, to: GearItem) -> String:
	if p.tech.can_equip(to.weapon.type, to.weapon.grade):
		return ""
	return "You can't use it yet: it needs %s tech %d, you have %d." % [Enums.WEAPON_TYPE_NAMES[to.weapon.type], to.weapon.tech_required(), p.tech.display(to.weapon.type)]


## Gold to bring the Masterwork of `from` along too (step 706): what its Mks cost on the new weapon, less what they cost on
## the old one and never under 0. 0 as well when `to` has as many Mks already.
static func carry_gold(from: GearItem, to: GearItem) -> int:
	if from.masterwork <= to.masterwork:
		return 0
	return maxi(Masterwork.cost_between(to, to.masterwork, from.masterwork) - Masterwork.cost_between(from, 0, from.masterwork), 0)


## `carry`: with its Masterwork.
static func imprint_blocker(p: PlayerProgress, from: GearItem, to: GearItem, carry := false) -> String:
	var why := imprint_source_blocker(p, from)
	if why != "":
		return why
	if not imprint_targets(p, from).has(to):
		return "needs another %s weapon, not Prime or of a lower level" % Enums.WEAPON_TYPE_NAMES[from.weapon.type]
	if Materials.count(p, Materials.HEART) < Tuning.PRIME_IMPRINT_HEARTS:
		return "needs a Prime Heart"
	if carry and p.gold < carry_gold(from, to):
		return "needs %d gold" % carry_gold(from, to)
	return ""


## Uses up `from`: `to` becomes Prime with its level and effect picks, and with `carry` its Masterwork too. The chips of
## `from` come back; everything else on it is gone. False (and nothing changes) if blocked.
static func imprint(p: PlayerProgress, from: GearItem, to: GearItem, carry := false) -> bool:
	if imprint_blocker(p, from, to, carry) != "":
		return false
	p.inventory.materials[Materials.HEART] -= Tuning.PRIME_IMPRINT_HEARTS
	if carry:
		p.gold -= carry_gold(from, to)
		to.masterwork = maxi(to.masterwork, from.masterwork)
	to.prime = true
	to.prime_level = from.prime_level
	to.prime_choice = from.prime_choice.duplicate()
	for c in from.unsocket_all():
		p.inventory.add_chip(c)
	p.inventory.remove_gear(from)
	return true


## The fixed Prime effects for each weapon type (GDD 04), by unlock order (+3, +6, +10).
static func effect_texts(t: Enums.WeaponType, family := "") -> Array:
	var crit := "+%d%% crit damage" % roundi(Tuning.PRIME_CRIT_DMG * 100)
	match t:
		Enums.WeaponType.SLASH:
			return ["Every %dth swing releases a slash wave" % Tuning.PRIME_EVERY_N, crit,
				"The slash wave splits in three; one enemy takes the extra waves at %d%%" % roundi(Tuning.PRIME_WAVE_AGAIN * 100)]
		Enums.WeaponType.BLUNT:
			return ["Every %dth swing sends out a shockwave" % Tuning.PRIME_EVERY_N, crit, "The shockwave grows and hits harder"]
		Enums.WeaponType.SHOT:
			if family == "Rifle":
				return ["Every %dth shot hits %d%% harder" % [Tuning.PRIME_EVERY_N, roundi((Tuning.PRIME_RIFLE_POWER - 1.0) * 100)], crit, "That shot fires three rounds, the middle one harder"]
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


## Rounds one pull fires (step 727). A relic's split and the +10's land on the same 4th shot: they add up, they don't multiply
## (three times three made nine rounds of it).
static func rounds(pellets: int, relic_split: bool, prime_split: bool) -> int:
	return maxi(pellets, 1) * (1 + (2 if relic_split else 0) + (Tuning.PRIME_SPLIT - 1 if prime_split else 0)) if relic_split or prime_split else pellets


static func crit_dmg_bonus(g: GearItem) -> float:
	return Tuning.PRIME_CRIT_DMG if g and g.prime and effects_unlocked(g.prime_level) >= 2 and PrimeEffects.chosen(g, 1) == 0 else 0.0
