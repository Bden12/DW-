class_name PureCut
extends RefCounted
## Step 418 (docs/PLAN-top-tier.md D4, row T10; GDD 11 Chase layers): a Pure Cut, from timed Faults of the top tiers,
## sets a Mythic's stat roll and every affix to the top of their range. Certain, once per piece, worn or bagged. The piece
## stays pure: a later reroll or reforge changes WHICH affix, always at top size (`LootFactory.affix_for`).

const CUT := &"pure_cut"   # Inventory.materials


static func count(p: PlayerProgress) -> int:
	return int(p.inventory.materials.get(CUT, 0))


## Why `g` can't be Pure-cut now ("" = it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null:
		return "no item"
	if g.pure:
		return "already Pure-cut"
	if g.is_ascended():
		return Ascension.CLOSED
	if g.rarity < Enums.Rarity.MYTHIC:
		return "Mythic only"
	return "needs a Pure Cut" if count(p) < 1 else ""


## Spends one and perfects `g`. False (and nothing spent) if blocked.
static func cut(p: PlayerProgress, g: GearItem) -> bool:
	if blocker(p, g) != "":
		return false
	p.inventory.materials[CUT] = count(p) - 1
	g.pure = true
	g.stat_roll = maxf(g.stat_roll, Tuning.STAT_ROLL[g.rarity][1])
	for i in g.affixes.size():
		g.affixes[i] = topped(g.affixes[i], g.grade())
	return true


## The affix at the top of its range.
static func topped(a: Dictionary, grade: int) -> Dictionary:
	var out := a.duplicate()
	out.value = maxf(float(a.value), Ascension.affix_top(a, grade))
	return out


## The chance a timed Fault of `tier` pays one: certain for the first, PURE_CUT_CHANCE after it.
static func chance(p: PlayerProgress, tier: int) -> float:
	if tier < Tuning.PURE_CUT_TIER:
		return 0.0
	return Tuning.PURE_CUT_CHANCE if p.fault_pure else 1.0
