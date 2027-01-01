class_name Masterwork
extends RefCounted
## Step 205 (grind pass, GDD 06 Masterwork): the Forge's endless gold sink. Any piece of gear, worn or bagged, goes
## +1 at a time up to Tuning.MASTERWORK_MAX; each level adds MASTERWORK_PER_LEVEL to the piece's own ATK or armor
## stats (GearItem.masterwork_mult). The price climbs by MASTERWORK_GOLD_GROWTH a level, and takes
## nothing else (step 706). No failure, no refund: the levels leave with the piece, unless a Prime Imprint carries them over.


static func gold_cost(g: GearItem) -> int:
	var base: int = Tuning.PRICE_WEAPON[g.grade()] if g.is_weapon() else Tuning.PRICE_ARMOR[g.grade()]
	return roundi(base * Tuning.MASTERWORK_GOLD_SHARE * pow(Tuning.MASTERWORK_GOLD_GROWTH, g.masterwork) / 10.0) * 10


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
	return ""


## Pays and raises `g` one level. False (and nothing spent) if blocked.
static func upgrade(p: PlayerProgress, g: GearItem) -> bool:
	if blocker(p, g) != "":
		return false
	p.gold -= gold_cost(g)
	g.masterwork += 1
	return true


## Gold to take `g` from its level to the top.
static func cost_to_max(g: GearItem) -> int:
	return cost_between(g, g.masterwork, Tuning.MASTERWORK_MAX)


## Gold the Mks from `from` up to `to` cost on `g`.
static func cost_between(g: GearItem, from: int, to: int) -> int:
	var probe := GearItem.new()
	probe.weapon = g.weapon
	probe.armor = g.armor
	var total := 0
	for lv in range(from, to):
		probe.masterwork = lv
		total += gold_cost(probe)
	return total


## "Mk 3 -> 4: +2% ATK, 4,050 gold".
static func next_text(g: GearItem) -> String:
	if g.masterwork >= Tuning.MASTERWORK_MAX:
		return "Mk %d: fully masterworked (+%d%%)" % [g.masterwork, roundi((g.masterwork_mult() - 1.0) * 100)]
	return "Mk %d → %d: +%d%% %s, %d gold" % [g.masterwork, g.masterwork + 1, roundi(Tuning.MASTERWORK_PER_LEVEL * 100),
		"ATK" if g.is_weapon() else "armor stats", gold_cost(g)]
