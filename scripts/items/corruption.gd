class_name Corruption
extends RefCounted
## Step 169 (Builds B11, GDD 22 Crafting and targeting, GDD 06): EARLY corruption, the lighter gamble
## before the endgame's full one (GDD 11), done at the camp's Blightwell (step 398; at the Forge before). Once per item, paid with gold and a Sapstone of the item's tier. The
## result is rolled (`Tuning.CORRUPT_ODDS`) and lands at once; it NEVER destroys, shatters or locks the item:
##   reroll: one random perk or affix changes (built on `Reroll.roll_new` / `Reroll.apply`),
##   twist:  the perk becomes a GLASS perk (`GlassPerks`): a big upside with a real downside,
##   none:   the price is spent, nothing changes and the item may try again.
## A reroll or twist marks the piece `warped`, so it can't be stirred twice (a Blightseed still can take it). Players see the word "stir" only (step 705).

static func gold_cost(g: GearItem) -> int:
	return int(Tuning.CORRUPT_GOLD[clampi(g.grade(), 0, Tuning.CORRUPT_GOLD.size() - 1)])


## Why `g` can't be corrupted now ("" = it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null:
		return "no item"
	if g.is_ascended():
		return Ascension.CLOSED
	if g.warped:
		return "already stirred"
	if p.gold < gold_cost(g):
		return "needs %d gold" % gold_cost(g)
	if Sapstones.count(p, Reroll.stone_grade(g)) < 1:
		return "needs a %s" % Sapstones.name_of(Reroll.stone_grade(g))
	return ""


static func pay(p: PlayerProgress, g: GearItem) -> bool:
	if blocker(p, g) != "":
		return false
	p.gold -= gold_cost(g)
	p.items_held[Sapstones.item_id(Reroll.stone_grade(g))] = Sapstones.count(p, Reroll.stone_grade(g)) - 1
	return true


## Which outcome a roll in 0..1 gives (the odds in `Tuning.CORRUPT_ODDS`, in order).
static func outcome_for(r: float) -> String:
	var acc := 0.0
	for k in Tuning.CORRUPT_ODDS:
		acc += float(Tuning.CORRUPT_ODDS[k])
		if r < acc:
			return k
	return "none"


## Rolls and applies the outcome to `g` (the price is already paid). Returns {"kind", "text"}.
## `force` skips the dice (tests): "reroll", "twist" or "none".
static func resolve(rng: RandomNumberGenerator, g: GearItem, force: String = "") -> Dictionary:
	var kind := force if force != "" else outcome_for(rng.randf())
	if kind == "twist" and DeepGear.is_deep(g):   # step 676: a Deep perk is never lost here; an affix changes instead
		kind = "reroll"
	if kind == "reroll":
		var ts := Reroll.targets(g)
		if ts.is_empty():
			kind = "none" if DeepGear.is_deep(g) else "twist"
		else:
			var t: Dictionary = ts[rng.randi() % ts.size()]
			var old := Reroll.result_text(g, Reroll.current(g, t))
			var res := Reroll.roll_new(rng, g, t)
			Reroll.apply(g, t, res)
			g.warped = true
			return {"kind": kind, "text": "%s: %s -> %s" % [Reroll.target_name(g, t).split(":")[0], old, Reroll.result_text(g, res)]}
	if kind == "twist":
		var id := GlassPerks.roll(rng, g.is_weapon())
		g.perk = id
		g.warped = true
		return {"kind": kind, "text": "Twisted into %s: %s" % [GlassPerks.display_name(id), GlassPerks.describe(id)]}
	return {"kind": "none", "text": "The aether settles. Nothing changed."}
