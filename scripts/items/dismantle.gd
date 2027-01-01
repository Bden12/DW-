class_name Dismantle
## Dismantling bag weapons (GDD 06): Weapon Parts and shards, never gold (step 706: selling is for gold). Parts live in
## Inventory.materials (no bag slots) and raise Prime weapons (PrimeUpgrade).


## Weapon Parts `g` is worth by its grade and rarity.
static func parts(g: GearItem) -> int:
	return roundi(Tuning.PARTS_BY_GRADE[g.grade()] * Tuning.RARITY_VALUE[g.rarity])


static func shards(g: GearItem) -> int:
	return roundi(Tuning.DISMANTLE_SHARDS[g.grade()] * Tuning.RARITY_VALUE[g.rarity])


## What was put into `g` that comes back when it is dismantled, or shattered by a Blightseed (step 706: both give the same):
## {"parts", "hearts", "glass"}. Every Prime Heart, a share of the Weapon Parts (`Tuning.PRIME_REFUND`) and the Faultglass.
static func refund(g: GearItem) -> Dictionary:
	var out := {"parts": 0, "hearts": 0, "glass": Tuning.AETHERFORGE_COST if g.aetherforged else 0}
	if g.is_weapon() and g.prime:
		var spent := 0
		for l in range(1, g.prime_level + 1):
			spent += PrimeUpgrade.parts_needed(l)
			if PrimeUpgrade.needs_material(l):
				out.hearts += 1
		out.parts = floori(spent * Tuning.PRIME_REFUND)
	return out


## Everything a dismantle of `g` gives but the disks: {"shards", "parts", "hearts", "glass"}.
static func gains(g: GearItem) -> Dictionary:
	var out := refund(g)
	out.parts += parts(g)
	out["shards"] = shards(g)
	return out


## "12 shards, 8 Weapon Parts, 1 Prime Heart" for `gains`, or a `pay` or a bulk sum of them.
static func text(out: Dictionary) -> String:
	var bits: Array[String] = []
	if int(out.parts) > 0:
		bits.append(Materials.amount(Materials.PARTS, out.parts))
	if int(out.hearts) > 0:
		bits.append(Materials.amount(Materials.HEART, out.hearts))
	if int(out.glass) > 0:
		bits.append(Materials.amount(Aetherforge.GLASS, out.glass))
	bits.append("%d shards" % out.shards)
	return ", ".join(bits)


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


## Destroys `g` for nothing (no Parts, shards or disks). Its chips return to the bag first.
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
		Sim.reseed(rng)
	var out: Array = []
	if rng.randf() >= Tuning.DISMANTLE_DISK_CHANCE:
		return out
	var pool := disk_pool()
	for i in rng.randi_range(1, 2):
		out.append(pool[rng.randi() % pool.size()])
	return out


## Dismantles `g`. Socketed chips go back to the bag. Returns `gains` and {"disks"} (an Array of disk ids that were added),
## or an empty dictionary if refused (nothing changes then).
static func dismantle(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	if blocker(p, g) != "":
		return {}
	p.inventory.remove_gear(g)
	return pay(p, g, rng)


## Pays out a dismantle of `g` (already out of the bag, or never in it: the loot filter) without any
## check: `gains`, bonus disks, and its socketed chips back to the bag.
static func pay(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := gains(g)
	out["disks"] = roll_disks(rng)
	for id in out.disks:
		p.inventory.add_disk(SliceContent.disk(id))
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	p.shards_carried += out.shards
	give(p, out)
	return out


## Adds the materials of a `refund` or `gains` to the bag.
static func give(p: PlayerProgress, out: Dictionary) -> void:
	for k in [[Materials.PARTS, out.parts], [Materials.HEART, out.hearts], [Aetherforge.GLASS, out.glass]]:
		if int(k[1]) > 0:
			p.inventory.add_material(k[0], int(k[1]))
