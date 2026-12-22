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
	return g.prime or g.is_ascended() or g.masterwork > 0 or g.grade() >= Tuning.DISMANTLE_WARN_GRADE or g.rarity >= Tuning.DISMANTLE_WARN_RARITY


## Why the weapon can't be dismantled ("" if it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null or not g.is_weapon():
		return "only weapons can be dismantled"
	if p.equipment.is_equipped(g):
		return "Unequip first"
	if not p.inventory.gear.has(g):
		return "not in the bag"
	if g.locked:
		return "Locked"
	if g.bought:
		return "Bought from a shop - destroy or sell it"
	return ""


## Why `g` can't be destroyed ("" if it can). Works on weapons and armor, bought or not.
static func destroy_blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null or not p.inventory.gear.has(g):
		return "not in the bag"
	if p.equipment.is_equipped(g):
		return "Unequip first"
	if g.locked:
		return "Locked"
	return ""


## Destroys `g` for nothing (no gold, shards, components or disks). Its chips return to the bag first.
## Returns true on success.
static func destroy(p: PlayerProgress, g: GearItem) -> bool:
	if destroy_blocker(p, g) != "":
		return false
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	p.inventory.remove_gear(g)
	return true


## The disks a dismantle may give: every disk except the Gate Disk.
static func disk_pool() -> Array:
	return SliceContent.DISK_IDS.filter(func(id): return id != &"gate_disk")


## Rolls the bonus disks of one dismantle: DISMANTLE_DISK_CHANCE for 1-2 disks, else none.
## Returns an Array of disk ids (repeats allowed). `rng` makes it deterministic in tests.
static func roll_disks(rng: RandomNumberGenerator = null) -> Array:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var out: Array = []
	if rng.randf() >= Tuning.DISMANTLE_DISK_CHANCE:
		return out
	var pool := disk_pool()
	for i in rng.randi_range(1, 2):
		out.append(pool[rng.randi() % pool.size()])
	return out


## Dismantles `g`. Socketed chips go back to the bag. Returns {gold, shards, components, id, disks}
## (disks: an Array of disk ids that were added) or an empty dictionary if refused (nothing changes then).
static func dismantle(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	if blocker(p, g) != "":
		return {}
	p.inventory.remove_gear(g)
	return pay(p, g, rng)


## Pays out a dismantle of `g` (already out of the bag, or never in it: the loot filter) without any
## check: gold, shards, components, bonus disks, and its socketed chips back to the bag.
static func pay(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {"gold": gold(g), "shards": shards(g), "components": components(g), "id": component_id(g),
		"disks": roll_disks(rng)}
	for id in out.disks:
		p.inventory.add_disk(SliceContent.disk(id))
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
