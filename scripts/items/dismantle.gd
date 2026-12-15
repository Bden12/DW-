class_name Dismantle
## Dismantling bag weapons (GDD 06): gold, shards and the weapon family's upgrade component.
## Components live in Inventory.materials (no bag slots) and are spent by PrimeUpgrade.


static func component_id(g: GearItem) -> StringName:
	return SliceContent.component_id(g.weapon.family)


static func component_name(g: GearItem) -> String:
	return SliceContent.component_name(g.weapon.family)


static func components(g: GearItem) -> int:
	return Tuning.DISMANTLE_COMPONENTS[g.grade()] + Tuning.DISMANTLE_RARITY_BONUS[g.rarity] + (g.prime_level if g.prime else 0)


static func gold(g: GearItem) -> int:
	return maxi(1, roundi(g.sell_price() * Tuning.DISMANTLE_GOLD_RATIO))


static func shards(g: GearItem) -> int:
	return roundi(Tuning.DISMANTLE_SHARDS[g.grade()] * Tuning.FODDER_RARITY_VALUE[g.rarity])


## True for anything the player may regret losing: high grade, high rarity, or a Prime.
static func needs_warning(g: GearItem) -> bool:
	return g.prime or g.grade() >= Tuning.DISMANTLE_WARN_GRADE or g.rarity >= Tuning.DISMANTLE_WARN_RARITY


## Why the weapon can't be dismantled ("" if it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null or not g.is_weapon():
		return "only weapons can be dismantled"
	if p.equipment.is_equipped(g):
		return "Unequip first"
	if not p.inventory.gear.has(g):
		return "not in the bag"
	return ""


## Dismantles `g`. Socketed chips go back to the bag. Returns {gold, shards, components, id}
## or an empty dictionary if refused (nothing changes then).
static func dismantle(p: PlayerProgress, g: GearItem) -> Dictionary:
	if blocker(p, g) != "":
		return {}
	var out := {"gold": gold(g), "shards": shards(g), "components": components(g), "id": component_id(g)}
	p.inventory.remove_gear(g)
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	p.gold += out.gold
	p.shards_carried += out.shards
	p.inventory.add_material(out.id, out.components)
	return out


## Components a family's upgrade to `level` costs.
static func upgrade_cost(level: int) -> int:
	return Tuning.PRIME_COMPONENT_COST[clampi(level - 1, 0, Tuning.PRIME_COMPONENT_COST.size() - 1)]


static func count(p: PlayerProgress, family: String) -> int:
	return p.inventory.materials.get(SliceContent.component_id(family), 0)
