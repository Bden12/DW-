class_name Reroll
extends RefCounted
## Step 165 (Builds B10, GDD 22 Crafting and targeting, GDD 06): the Forge reroll. ONE rolled perk or ONE
## affix on an item changes; everything else on it is locked. You pay first, see the new roll next to the old
## one, and keep either (the price is spent either way). Each reroll on the same item costs more
## (`GearItem.rerolls`). Pay with Sapstones (`Sapstones.cost`) and gold.
## Targets: {"kind": "perk"} or {"kind": "affix", "index": i}.

static func multiplier(g: GearItem) -> float:
	return minf(1.0 + Tuning.REROLL_STEP * g.rerolls, Tuning.REROLL_MAX_MULT)


static func gold_cost(g: GearItem) -> int:
	return roundi(Tuning.REROLL_GOLD[g.grade()] * multiplier(g))


## What can be rerolled on `g`: perk (when it has one, and it isn't a fixed one, step 676) and each affix.
static func targets(g: GearItem) -> Array:
	var out: Array = []
	if g.perk != &"" and not FixedPower.is_on(g):
		out.append({"kind": "perk"})
	for i in g.affixes.size():
		out.append({"kind": "affix", "index": i})
	return out


static func target_name(g: GearItem, t: Dictionary) -> String:
	return "Perk: " + g.perk_name() if t.kind == "perk" else "Affix: " + affix_text(g.affixes[int(t.index)])


## "+4.2% HP", "+9 Fire res", "+1.5% crit".
static func affix_text(a: Dictionary) -> String:
	match String(a.get("kind", "")):
		"pct": return "+%s%% %s" % [snappedf(float(a.value) * 100.0, 0.1), GearItem.STAT_SHORT[clampi(int(a.key), 0, GearItem.STAT_SHORT.size() - 1)]]
		"res": return "+%d %s res" % [roundi(float(a.value)), ChipDef.ELEMENT_NAMES[clampi(int(a.key), 0, ChipDef.ELEMENT_NAMES.size() - 1)]]
		"crit": return "+%s%% crit" % snappedf(float(a.value) * 100.0, 0.1)
	return "+%s" % a.get("value", 0)


## Why `g` can't be rerolled at `t` ("" = it can). Gear in the bag or worn both work.
static func blocker(p: PlayerProgress, g: GearItem, t: Dictionary) -> String:
	if g == null:
		return "no item"
	if g.is_ascended():
		return Ascension.CLOSED
	if t.is_empty():
		return "nothing to reroll"
	if t.kind == "perk" and FixedPower.is_on(g):
		return FixedPower.blocker(g.perk)
	if t.kind == "perk" and (g.perk == &"" or pool_for(g).size() < 2):
		return "no other perk to roll"
	if t.kind == "affix" and int(t.index) >= g.affixes.size():
		return "no such affix"
	if p.gold < gold_cost(g):
		return "needs %d gold" % gold_cost(g)
	if not Sapstones.can_pay(p, g):
		return "needs %s" % Sapstones.words(Sapstones.cost(g))
	return ""


## Takes the payment and counts the reroll. Returns false (nothing taken) if it can't be paid.
static func pay(p: PlayerProgress, g: GearItem, t: Dictionary) -> bool:
	if blocker(p, g, t) != "":
		return false
	p.gold -= gold_cost(g)
	Sapstones.pay(p, g)
	g.rerolls += 1
	return true


static func pool_for(g: GearItem) -> Array:
	return WeaponPerks.pool(g.weapon.family) if g.is_weapon() else ArmorPerks.pool(g.armor.family)


## A new roll for `t`, WITHOUT changing the item: {"perk": id} or {"affix": Dictionary}. A perk never rolls
## the one it already has.
static func roll_new(rng: RandomNumberGenerator, g: GearItem, t: Dictionary) -> Dictionary:
	if t.kind == "perk":
		var pool := pool_for(g).filter(func(id): return id != g.perk)
		return {"perk": pool[rng.randi() % pool.size()]} if not pool.is_empty() else {"perk": g.perk}
	return {"affix": LootFactory.affix_for(rng, g)}


## Puts a rolled result on the item (only the targeted slot changes).
static func apply(g: GearItem, t: Dictionary, result: Dictionary) -> void:
	if t.kind == "perk":
		g.perk = result.perk
	else:
		g.affixes[int(t.index)] = result.affix


static func result_text(g: GearItem, result: Dictionary) -> String:
	if result.has("perk"):
		var id: StringName = result.perk
		if GlassPerks.has(id):
			return "%s - %s" % [GlassPerks.display_name(id), GlassPerks.describe(id)]
		return "%s - %s" % [WeaponPerks.display_name(id) if g.is_weapon() else ArmorPerks.display_name(id),
			WeaponPerks.describe(id) if g.is_weapon() else ArmorPerks.describe(id)]
	return affix_text(result.affix)


## Just the name: the perk's name, or the affix line (short enough for a list row).
static func result_name(g: GearItem, result: Dictionary) -> String:
	if result.has("perk"):
		var id: StringName = result.perk
		return WeaponPerks.display_name(id) if g.is_weapon() else ArmorPerks.display_name(id)
	return affix_text(result.affix)


## What `t` holds now, in the same words as result_text.
static func current(g: GearItem, t: Dictionary) -> Dictionary:
	return {"perk": g.perk} if t.kind == "perk" else {"affix": g.affixes[int(t.index)].duplicate()}
