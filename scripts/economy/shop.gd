class_name Shop
extends RefCounted
## A camp shop (GDD 06). Each entry makes a fresh item when bought:
## {"name", "price", "desc", "type": "gear"|"chip"|"disk", "make": Callable}

var id: StringName
var display_name: String
var greeting: String = ""
var entries: Array = []


static func disk_shop() -> Shop:
	var s := _new(&"disk_shop", "Disk Shop", "Disks for the road. Keep a few in your quick slots.")
	for id in SliceContent.DISK_IDS:
		var d := SliceContent.disk(id)
		s.entries.append({"name": d.display_name, "price": d.price, "desc": d.description, "type": "disk",
			"make": func(): return SliceContent.disk(id)})
	return s


static func chip_shop() -> Shop:
	var s := _new(&"chip_shop", "Chip Shop", "Alpha chips. Beta and Gamma come from Hard mode or the Shardkeeper.")
	for c in SliceContent.shop_chips():
		s.entries.append({"name": c.display_name(), "price": c.price(), "desc": c.describe(), "type": "chip",
			"make": func(): return ChipDef.make(c.family, c.grade, c.element)})
	return s


static func armory() -> Shop:
	var s := _new(&"armory", "Armory", "Cores take the hits, boards fine-tune you. Every piece has one chip slot.")
	for g in [Enums.Grade.ALPHA, Enums.Grade.BETA]:
		for fam in SliceContent.ARMOR_FAMILIES:
			var sample := GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": sample.price(), "desc": sample.describe(),
				"type": "gear", "make": func(): return GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)})
	return s


static func arms_dealer() -> Shop:
	var s := _new(&"arms_dealer", "Arms Dealer", "Every weapon family, Alpha and Beta. Your tech decides what you can swing.")
	for g in [Enums.Grade.ALPHA, Enums.Grade.BETA]:
		for fam in SliceContent.FAMILIES:
			var sample := GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": sample.price(), "desc": sample.describe(),
				"type": "gear", "make": func(): return GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)})
	return s


static func _new(p_id: StringName, n: String, hello: String) -> Shop:
	var s := Shop.new()
	s.id = p_id
	s.display_name = n
	s.greeting = hello
	return s


## Buys an entry. Returns "" on success, or why it failed.
static func buy(progress: PlayerProgress, entry: Dictionary) -> String:
	if progress.gold < entry.price:
		return "Not enough gold (%d / %d)" % [progress.gold, entry.price]
	var inv := progress.inventory
	if entry.type == "gear" and inv.is_full():
		return "Your bag is full"
	var item = entry.make.call()
	match entry.type:
		"gear": inv.add_gear(item)
		"chip": inv.add_chip(item)
		"disk": inv.add_disk(item)
	progress.gold -= entry.price
	return ""


## Sells a gear piece. Equipped gear can't be sold. Returns the gold gained (0 = refused).
static func sell(progress: PlayerProgress, g: GearItem) -> int:
	if progress.equipment.is_equipped(g) or not progress.inventory.remove_gear(g):
		return 0
	# Socketed chips go back to the bag.
	for c in g.chips:
		if c:
			progress.inventory.add_chip(c)
	var gold := g.sell_price()
	progress.gold += gold
	return gold
