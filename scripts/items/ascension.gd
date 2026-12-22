class_name Ascension
extends RefCounted
## Step 405 (docs/PLAN-top-tier.md D1-D6, GDD 11): FULL corruption, the Blightwell's second gamble. A try costs one
## Blightseed that fits the piece. Only two results end it: ASCEND (an implicit and a mythic name; the piece is then
## closed to all Forge work) and SHATTER (the piece is gone; chips and special materials come back). Reforge, twist and
## none leave it open for another seed. The early corruption (`Corruption`, gold and a Sapstone) is apart from this.

const CLOSED := "ascended: its shape is final"


static func odds(g: GearItem) -> Dictionary:
	return Tuning.ASCEND_ODDS_PRIME if g.prime and g.prime_level >= Tuning.PRIME_MAX_LEVEL else Tuning.ASCEND_ODDS


## The seed type made for this piece.
static func seed_type(g: GearItem) -> StringName:
	return StringName(String(Enums.WEAPON_TYPE_NAMES[g.weapon.type]).to_lower()) if g.is_weapon() else &"armor"


## The seed a try would spend: the piece's own type first, else a Prism, else &"" (none held).
static func seed_for(p: PlayerProgress, g: GearItem) -> StringName:
	for t in [seed_type(g), BlightSeeds.PRISM]:
		if BlightSeeds.count(p, t) > 0:
			return t
	return &""


## Why `g` can't be corrupted in full now ("" = it can). A worn piece comes off first, as for dismantling: a shatter
## must never leave you without a weapon in hand.
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null:
		return "no item"
	if g.is_ascended():
		return "already ascended"
	if g.rarity < Tuning.ASCEND_MIN_RARITY:
		return "%s or better only" % Enums.RARITY_NAMES[Tuning.ASCEND_MIN_RARITY]
	if p.equipment.is_equipped(g):
		return "Unequip first"
	if not p.inventory.gear.has(g):
		return "not in the bag"
	if g.locked:
		return "Locked"
	if seed_for(p, g) == &"":
		return "needs a %s" % BlightSeeds.name_of(seed_type(g))
	return ""


static func outcome_for(g: GearItem, r: float) -> String:
	var acc := 0.0
	var o := odds(g)
	for k in o:
		acc += float(o[k])
		if r < acc:
			return k
	return "none"


## Spends the seed, rolls and applies. Returns {"kind", "text"}; {} if blocked (nothing spent). `force` skips the dice (tests).
static func corrupt(rng: RandomNumberGenerator, p: PlayerProgress, g: GearItem, force: String = "") -> Dictionary:
	if blocker(p, g) != "":
		return {}
	BlightSeeds.add(p, seed_for(p, g), -1)
	var kind := force if force != "" else outcome_for(g, rng.randf())
	match kind:
		"ascend":
			g.implicit = Implicits.roll(rng, g)
			if g.implicit == &"overfull":
				g.set_chip_slots(g.chip_slots + 1)
			return {"kind": kind, "text": "It ascends: %s. %s" % [g.row_name(), Implicits.describe(g.implicit)]}
		"reforge":
			if not g.affixes.is_empty():
				for i in g.affixes.size():
					g.affixes[i] = LootFactory.roll_affix(rng, g.grade(), LootFactory.lean_stats_for(g), LootFactory.lean_res_for(g))
				return {"kind": kind, "text": "Every affix is new: %s." % ", ".join(g.affixes.map(func(a): return Reroll.affix_text(a)))}
		"twist":
			var t := _twist(rng, g)
			if t != "":
				return {"kind": kind, "text": t}
		"shatter":
			var name := g.full_name()
			var back := refund_text(g)
			_shatter(p, g)
			return {"kind": kind, "text": "%s shatters.%s" % [name, " You get back %s." % back if back != "" else ""]}
	return {"kind": "none", "text": "The blight settles. Nothing changed, and it can be tried again."}


## The most a rolled affix of this kind and grade can be.
static func affix_top(a: Dictionary, grade: int) -> float:
	match String(a.kind):
		"pct":
			var base: float = Tuning.AFFIX_PCT_BASE.hp if int(a.key) <= Enums.Stat.MP else Tuning.AFFIX_PCT_BASE.stat
			return snappedf(base * Tuning.AFFIX_PCT_GRADE_MULT[grade] * Tuning.AFFIX_ROLL[1], 0.001)
		"res":
			return roundf(Tuning.AFFIX_STAT_BASE.res * Tuning.ARMOR_GRADE_MULT[grade] * Tuning.AFFIX_ROLL[1])
	return float(a.value)   # crit affixes have one size


## One affix up (to its top roll at most), another down. "" when there is nothing to move.
static func _twist(rng: RandomNumberGenerator, g: GearItem) -> String:
	var can_rise := range(g.affixes.size()).filter(func(i): return float(g.affixes[i].value) < affix_top(g.affixes[i], g.grade()) - 0.0001)
	if can_rise.is_empty() or g.affixes.size() < 2:
		return ""
	var up: int = can_rise[rng.randi() % can_rise.size()]
	var others := range(g.affixes.size()).filter(func(i): return i != up)
	var down: int = others[rng.randi() % others.size()]
	var was := [Reroll.affix_text(g.affixes[up]), Reroll.affix_text(g.affixes[down])]
	for m in [[up, Tuning.TWIST_UP], [down, Tuning.TWIST_DOWN]]:
		var a: Dictionary = g.affixes[m[0]].duplicate()
		var v := minf(float(a.value) * m[1], affix_top(a, g.grade()))
		a.value = roundf(v) if a.kind in ["res", "stat"] else snappedf(v, 0.001)
		g.affixes[m[0]] = a
	return "%s rises to %s; %s falls to %s." % [was[0], Reroll.affix_text(g.affixes[up]), was[1], Reroll.affix_text(g.affixes[down])]


# --- Shatter ----------------------------------------------------------------------------------------

## What a shatter gives back besides the chips: {"cores", "parts", "stones", "glass"}, worked out from the piece's levels.
static func refund(g: GearItem) -> Dictionary:
	var out := {"cores": 0, "parts": 0, "stones": 0, "glass": Tuning.AETHERFORGE_COST if g.aetherforged else 0}
	if g.is_weapon() and g.prime:
		for l in range(1, g.prime_level + 1):
			out.parts += Dismantle.upgrade_cost(l)
			if PrimeUpgrade.needs_material(l):
				out.cores += 1
	out.stones = Tuning.MASTERWORK_STONE_LEVELS.filter(func(l): return l <= g.masterwork).size()
	return out


static func refund_text(g: GearItem) -> String:
	var r := refund(g)
	var parts: Array[String] = []
	if g.chip_count() > 0:
		parts.append("%d chip%s" % [g.chip_count(), "" if g.chip_count() == 1 else "s"])
	if r.cores > 0:
		parts.append("%d Spire Core%s" % [r.cores, "" if r.cores == 1 else "s"])
	if r.parts > 0:
		parts.append("%d %s" % [r.parts, Dismantle.component_name(g)])
	if r.stones > 0:
		parts.append("%d %s" % [r.stones, Sapstones.name_of(Reroll.stone_grade(g))])
	if r.glass > 0:
		parts.append("%d Faultglass" % r.glass)
	return ", ".join(parts)


static func _shatter(p: PlayerProgress, g: GearItem) -> void:
	var r := refund(g)
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	var m := p.inventory.materials
	if r.cores > 0:
		m[Tuning.PRIME_MATERIAL] = int(m.get(Tuning.PRIME_MATERIAL, 0)) + int(r.cores)
	if r.parts > 0:
		m[Dismantle.component_id(g)] = int(m.get(Dismantle.component_id(g), 0)) + int(r.parts)
	if r.stones > 0:
		Sapstones.add(p, Reroll.stone_grade(g), r.stones)
	if r.glass > 0:
		p.inventory.add_material(Aetherforge.GLASS, r.glass)
	p.inventory.remove_gear(g)
