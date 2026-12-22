class_name Masterwork
extends RefCounted
## Step 205 (grind pass, GDD 06 Masterwork): the Forge's endless gold sink. Any piece of gear, worn or bagged, goes
## +1 at a time up to Tuning.MASTERWORK_MAX; each level adds MASTERWORK_PER_LEVEL to the piece's own ATK or armor
## stats (GearItem.masterwork_mult). The price climbs by MASTERWORK_GOLD_GROWTH a level, and the STONE_LEVELS also
## take a Sapstone of the piece's tier. No failure, no refund: the levels leave with the piece.


static func gold_cost(g: GearItem) -> int:
	var base: int = Tuning.PRICE_WEAPON[g.grade()] if g.is_weapon() else Tuning.PRICE_ARMOR[g.grade()]
	return roundi(base * Tuning.MASTERWORK_GOLD_SHARE * pow(Tuning.MASTERWORK_GOLD_GROWTH, g.masterwork) / 10.0) * 10


## True if the next level also takes a Sapstone of the piece's tier.
static func needs_stone(g: GearItem) -> bool:
	return Tuning.MASTERWORK_STONE_LEVELS.has(g.masterwork + 1)


## Why `g` can't go up a level now ("" = it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null:
		return "no item"
	if g.is_ascended():
		return Ascension.CLOSED
	if g.masterwork >= Tuning.MASTERWORK_MAX:
		return "fully masterworked"
	if p.gold < gold_cost(g):
		return "needs %d gold" % gold_cost(g)
	if needs_stone(g) and Sapstones.count(p, Reroll.stone_grade(g)) < 1:
		return "needs a %s" % Sapstones.name_of(Reroll.stone_grade(g))
	return ""


## Pays and raises `g` one level. False (and nothing spent) if blocked.
static func upgrade(p: PlayerProgress, g: GearItem) -> bool:
	if blocker(p, g) != "":
		return false
	p.gold -= gold_cost(g)
	if needs_stone(g):
		var sg := Reroll.stone_grade(g)
		p.items_held[Sapstones.item_id(sg)] = Sapstones.count(p, sg) - 1
	g.masterwork += 1
	return true


## Gold to take `g` from its level to the top (Sapstones not counted).
static func cost_to_max(g: GearItem) -> int:
	var probe := GearItem.new()
	probe.weapon = g.weapon
	probe.armor = g.armor
	var total := 0
	for lv in range(g.masterwork, Tuning.MASTERWORK_MAX):
		probe.masterwork = lv
		total += gold_cost(probe)
	return total


## "Mk 3 -> 4: +2% ATK, 4,050 gold + a Clear Sapstone".
static func next_text(g: GearItem) -> String:
	if g.masterwork >= Tuning.MASTERWORK_MAX:
		return "Mk %d: fully masterworked (+%d%%)" % [g.masterwork, roundi((g.masterwork_mult() - 1.0) * 100)]
	return "Mk %d → %d: +%d%% %s, %d gold%s" % [g.masterwork, g.masterwork + 1, roundi(Tuning.MASTERWORK_PER_LEVEL * 100),
		"ATK" if g.is_weapon() else "armor stats", gold_cost(g),
		(" + a %s" % Sapstones.name_of(Reroll.stone_grade(g))) if needs_stone(g) else ""]
