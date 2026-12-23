class_name ChipLevels
extends RefCounted
## Step 436 (PLAN-faults-2 C5): raising a Delta chip's level. Every Aether Fault closed inside the clock pays one
## attempt that remembers its tier (`PlayerProgress.chip_attempts`, tier -> count). An attempt can fail; only the
## attempt is lost, never the chip or a level.
## A chip is named by a `ref`: {"id"} for one in the bag, {"gear", "slot"} for one socketed in a worn piece.


static func attempts(p: PlayerProgress, tier: int) -> int:
	return int(p.chip_attempts.get(tier, 0))


static func total(p: PlayerProgress) -> int:
	return p.chip_attempts.values().reduce(func(a, b): return a + b, 0)


static func give(p: PlayerProgress, tier: int, n: int = 1) -> void:
	p.chip_attempts[tier] = attempts(p, tier) + n


## The chance a tier's attempt lifts a chip to `level`: full at twice the level, less for each tier short.
static func chance(level: int, tier: int) -> float:
	return clampf(Tuning.CHIP_LEVEL_CHANCE - Tuning.CHIP_LEVEL_SHORT * maxi(level * 2 - tier, 0), 0.0, 1.0)


static func can_level(c: ChipDef) -> bool:
	return c != null and c.grade == Enums.Grade.DELTA and c.level < Tuning.CHIP_LEVEL_TOP


## The tiers held for this chip's next level, best first: the highest chance, then the lowest tier that gives it.
static func tiers_for(p: PlayerProgress, c: ChipDef) -> Array:
	var out: Array = p.chip_attempts.keys().filter(func(t): return attempts(p, t) > 0)
	var want := c.level + 1
	out.sort_custom(func(a, b):
		var ca := chance(want, a)
		var cb := chance(want, b)
		return a < b if is_equal_approx(ca, cb) else ca > cb)
	return out


static func chip_of(p: PlayerProgress, ref: Dictionary) -> ChipDef:
	if ref.has("gear"):
		return (ref.gear as GearItem).chips[ref.slot]
	return p.inventory.chip_defs.get(ref.id) if p.inventory.chip_count(ref.id) > 0 else null


## Every Delta chip you can reach: worn ones first, then the bag's.
static func refs(p: PlayerProgress) -> Array:
	var out: Array = []
	for g in p.equipment.pieces():
		for i in g.chips.size():
			if g.chips[i] != null and g.chips[i].grade == Enums.Grade.DELTA:
				out.append({"gear": g, "slot": i})
	for id in p.inventory.chip_ids():
		if p.inventory.chip_defs[id].grade == Enums.Grade.DELTA:
			out.append({"id": id})
	return out


## Spends one attempt of `tier` on the chip. Returns "up", "failed", or "" when nothing was spent. On "up" a bag
## ref follows its chip to the new stack.
static func try_level(p: PlayerProgress, ref: Dictionary, tier: int, rng: RandomNumberGenerator) -> String:
	var c := chip_of(p, ref)
	if not can_level(c) or attempts(p, tier) <= 0 or chance(c.level + 1, tier) <= 0.0:
		return ""
	p.chip_attempts[tier] = attempts(p, tier) - 1
	if p.chip_attempts[tier] == 0:
		p.chip_attempts.erase(tier)
	if rng.randf() >= chance(c.level + 1, tier):
		return "failed"
	var up := c.at_grade(c.grade)   # its own copy: chips of one stack share a ChipDef
	up.level = c.level + 1
	if ref.has("gear"):
		ref.gear.chips[ref.slot] = up
	else:
		p.inventory.take_chip(ref.id)
		p.inventory.add_chip(up)
		ref.id = up.id()
	return "up"
