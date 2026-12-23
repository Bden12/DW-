class_name DeepShop
extends RefCounted
## Marrow's trade (step 409, GDD 20), as rules only: what an upgrade costs and does, what he sells to throw, and which
## quick slots those take while you are below. Paid in banked deepglass. Numbers: Tuning.DEEP_PRICES, DEEP_STOCK.

const SEED := &"glowseed"
const CAP := &"blast_cap"
const THROWN: Array[StringName] = [SEED, CAP]
const UPGRADES: Array[StringName] = [&"lamp", &"ward", &"pouch", &"belt", &"moss"]


static func rank(p: PlayerProgress, id: StringName) -> int:
	return clampi(int(p.deep_ranks.get(id, 0)), 0, Tuning.DEEP_PRICES.size())


## What the next rank costs; 0 once it is as good as it gets.
static func price(p: PlayerProgress, id: StringName) -> int:
	var r := rank(p, id)
	return Tuning.DEEP_PRICES[r] if r < Tuning.DEEP_PRICES.size() else 0


## Why you can't buy the next rank ("" when you can).
static func upgrade_blocker(p: PlayerProgress, id: StringName) -> String:
	var cost := price(p, id)
	if cost == 0:
		return "best there is"
	return "" if p.deepglass >= cost else "needs %d more" % (cost - p.deepglass)


static func buy_upgrade(p: PlayerProgress, id: StringName) -> bool:
	if not id in UPGRADES or upgrade_blocker(p, id) != "":
		return false
	p.deepglass -= price(p, id)
	p.deep_ranks[id] = rank(p, id) + 1
	sync(p)
	return true


## Why he won't sell you one more to throw.
static func stock_blocker(p: PlayerProgress, id: StringName) -> String:
	if p.inventory.disk_count(id) >= carry(p, id):
		return "can't carry more"
	var cost: int = Tuning.DEEP_STOCK[id].price
	return "" if p.deepglass >= cost else "needs %d more" % (cost - p.deepglass)


static func buy_stock(p: PlayerProgress, id: StringName) -> bool:
	if not id in THROWN or stock_blocker(p, id) != "":
		return false
	p.deepglass -= int(Tuning.DEEP_STOCK[id].price)
	p.inventory.add_disk(SliceContent.disk(id))
	return true


## Glowmoss, one at a time (step 413).
static func moss_blocker(p: PlayerProgress) -> String:
	if p.deep_moss >= moss_cap(p):
		return "can't carry more"
	var cost: int = Tuning.DEEP_MOSS.price
	return "" if p.deepglass >= cost else "needs %d more" % (cost - p.deepglass)


static func buy_moss(p: PlayerProgress) -> bool:
	if moss_blocker(p) != "":
		return false
	p.deepglass -= int(Tuning.DEEP_MOSS.price)
	p.deep_moss += 1
	return true


## The first time you meet him he hands you a few to throw. True if he just did.
static func meet(p: PlayerProgress) -> bool:
	if p.deep_met:
		return false
	p.deep_met = true
	sync(p)
	for id in THROWN:
		p.inventory.add_disk(SliceContent.disk(id), int(Tuning.DEEP_STOCK[id].gift))
	return true


# --- What the ranks do ------------------------------------------------------------------------------

static func lamp_radius(p: PlayerProgress) -> float:
	return Tuning.DEEP_LAMP.x + Tuning.DEEP_LAMP.y * rank(p, &"lamp")


## How fast the Hush builds on you, 1 = as it does on everyone.
static func hush_rate(p: PlayerProgress) -> float:
	return 1.0 - Tuning.DEEP_WARD * rank(p, &"ward")


static func carry(p: PlayerProgress, id: StringName) -> int:
	return int(Tuning.DEEP_STOCK[id].carry) + rank(p, &"pouch" if id == SEED else &"belt")


static func seed_burn(p: PlayerProgress) -> float:
	return Tuning.DEEP_SEED.burn + Tuning.DEEP_SEED.burn_rank * rank(p, &"pouch")


static func cap_radius(p: PlayerProgress) -> float:
	return Tuning.DEEP_CAP.radius + Tuning.DEEP_CAP.radius_rank * rank(p, &"belt")


static func cap_power(p: PlayerProgress) -> float:
	return Tuning.DEEP_CAP.power + Tuning.DEEP_CAP.power_rank * rank(p, &"belt")


static func moss_cap(p: PlayerProgress) -> int:
	return int(Tuning.DEEP_MOSS.cap) + int(Tuning.DEEP_MOSS.cap_rank) * rank(p, &"moss")


## What an upgrade gives at its present rank, in words.
static func effect_text(p: PlayerProgress, id: StringName) -> String:
	match id:
		&"lamp":
			return "lights %d m round the Glimmerwick" % roundi(lamp_radius(p))
		&"ward":
			return "the Hush builds at %d%% speed" % roundi(hush_rate(p) * 100.0)
		&"pouch":
			return "carry %d glowseeds, each burns %d s" % [carry(p, SEED), roundi(seed_burn(p))]
		&"moss":
			return "carry %d glowmoss" % moss_cap(p)
		_:
			return "carry %d blast caps, each clears %.1f m" % [carry(p, CAP), cap_radius(p)]


## The same, one rank on ("" at the best).
static func next_text(p: PlayerProgress, id: StringName) -> String:
	if price(p, id) == 0:
		return ""
	var probe := PlayerProgress.new()
	probe.deep_ranks = p.deep_ranks.duplicate()
	probe.deep_ranks[id] = rank(p, id) + 1
	return effect_text(probe, id)


# --- The quick slots ----------------------------------------------------------------------------------

## The bag holds as many as you can carry.
static func sync(p: PlayerProgress) -> void:
	for id in THROWN:
		p.inventory.disk_caps[id] = carry(p, id)


## Going down: what you throw takes the slots you gave it last time, or empty ones. In camp your slots are as they were.
static func equip(p: PlayerProgress) -> void:
	sync(p)
	var inv := p.inventory
	if not inv.camp_quick.is_empty():
		return
	inv.camp_quick = inv.quick_slots.duplicate()
	for id in THROWN:
		if inv.disk_count(id) <= 0 or inv.quick_slots.has(id):
			continue
		var slot := int(p.deep_slots.get(id, -1))
		if slot < 0 or slot >= inv.quick_slots.size() or inv.quick_slots[slot] in THROWN:
			slot = inv.quick_slots.find(&"")
		if slot >= 0:
			inv.quick_slots[slot] = id


## Back up: remembers where they sat, and puts back what was there.
static func unequip(p: PlayerProgress) -> void:
	var inv := p.inventory
	if inv.camp_quick.is_empty():
		return
	for id in THROWN:
		var slot := inv.quick_slots.find(id)
		if slot >= 0:
			p.deep_slots[id] = slot
		elif inv.disk_count(id) > 0:
			p.deep_slots.erase(id)
	inv.quick_slots = inv.camp_slots()
	inv.camp_quick = []


## True if you carry some that no slot holds (they can't be thrown until one does).
static func unslotted(p: PlayerProgress) -> bool:
	return THROWN.any(func(id: StringName) -> bool: return p.inventory.disk_count(id) > 0 and not p.inventory.quick_slots.has(id))
