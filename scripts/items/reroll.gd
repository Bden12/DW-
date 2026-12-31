class_name Reroll
extends RefCounted
## Step 165 (Builds B10, GDD 22 Crafting and targeting, GDD 06): the Forge reroll. ONE rolled perk or ONE
## affix on an item changes; everything else on it is locked. You pay first, see the new roll next to the old
## one, and keep either (the price is spent either way). Each reroll on the same item costs more
## (`GearItem.rerolls`). Pay with a Sapstone of the item's tier, or with the weapon family's components.
## Targets: {"kind": "perk"} or {"kind": "affix", "index": i}.

const STONE := "stone"
const PARTS := "parts"


## The Sapstone grade an item of this grade asks for: Alpha Rough, Beta Clear, Gamma and up Radiant.
static func stone_grade(g: GearItem) -> int:
	return clampi(g.grade(), 0, 2)


static func multiplier(g: GearItem) -> float:
	return minf(1.0 + Tuning.REROLL_STEP * g.rerolls, Tuning.REROLL_MAX_MULT)


static func gold_cost(g: GearItem) -> int:
	return roundi(Tuning.REROLL_GOLD[g.grade()] * multiplier(g))


static func parts_cost(g: GearItem) -> int:
	return roundi(Tuning.REROLL_COMPONENTS[g.grade()] * multiplier(g))


## What can be rerolled on `g`: perk (when it has one, and it isn't a Deep one, step 676) and each affix.
static func targets(g: GearItem) -> Array:
	var out: Array = []
	if g.perk != &"" and not DeepGear.is_deep(g):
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


## Why `g` can't be rerolled at `t` paying with `method` ("" = it can). Gear in the bag or worn both work.
static func blocker(p: PlayerProgress, g: GearItem, t: Dictionary, method: String) -> String:
	if g == null:
		return "no item"
	if g.is_ascended():
		return Ascension.CLOSED
	if t.is_empty():
		return "nothing to reroll"
	if t.kind == "perk" and DeepGear.is_deep(g):
		return "a Deep perk is fixed"
	if t.kind == "perk" and (g.perk == &"" or pool_for(g).size() < 2):
		return "no other perk to roll"
	if t.kind == "affix" and int(t.index) >= g.affixes.size():
		return "no such affix"
	if p.gold < gold_cost(g):
		return "needs %d gold" % gold_cost(g)
	if method == PARTS:
		if not g.is_weapon():
			return "armor takes Sapstones"
		var have := int(p.inventory.materials.get(Dismantle.component_id(g), 0))
		if have < parts_cost(g):
			return "needs %d %s" % [parts_cost(g), Dismantle.component_name(g)]
	elif Sapstones.count(p, stone_grade(g)) < 1:
		return "needs a %s" % Sapstones.name_of(stone_grade(g))
	return ""


## Takes the payment and counts the reroll. Returns false (nothing taken) if it can't be paid.
static func pay(p: PlayerProgress, g: GearItem, t: Dictionary, method: String) -> bool:
	if blocker(p, g, t, method) != "":
		return false
	p.gold -= gold_cost(g)
	if method == PARTS:
		var id := Dismantle.component_id(g)
		p.inventory.materials[id] = int(p.inventory.materials.get(id, 0)) - parts_cost(g)
	else:
		p.items_held[Sapstones.item_id(stone_grade(g))] = Sapstones.count(p, stone_grade(g)) - 1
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
