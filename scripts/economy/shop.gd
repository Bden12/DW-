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
	for comp_id in SliceContent.DISK_IDS:
		var d := SliceContent.disk(comp_id)
		s.entries.append({"name": d.display_name, "price": d.price, "desc": d.description, "type": "disk",
			"make": func(): return SliceContent.disk(comp_id)})
	return s


## `hard_open`: once Hard is unlocked the shops stock one tier higher (GDD 10).
static func chip_shop(hard_open: bool = false, lab_open: bool = false, sky_chips: Array = []) -> Shop:
	var s := _new(&"chip_shop", "Chip Shop", "Alpha and Beta chips. Gamma comes from the Shardkeeper." if hard_open
		else "Alpha chips. Beta comes once you've tamed the Spire; Gamma from the Shardkeeper.")
	var stock := SliceContent.shop_chips()
	if hard_open:
		for c in SliceContent.shop_chips():
			stock.append(ChipDef.make(c.family, 1, c.element))
	for c in stock:
		s.entries.append({"name": c.display_name(), "price": c.price(), "desc": c.describe(), "type": "chip",
			"make": func(): return ChipDef.make(c.family, c.grade, c.element)})
	if lab_open:   # step 223 (R3-18): the lab band's stock, once you have met its machines (PlayerProgress.lab_open)
		for lc in SliceContent.lab_chips():
			s.entries.append({"name": lc.display_name(), "price": lc.price(), "desc": lc.describe(), "type": "chip",
				"make": func(): return ChipDef.make(lc.family, lc.grade, lc.element, lc.trig)})
	for sc in sky_chips:   # step 336 (R4-25): region 4's resistance chips (SkyLoot.shop_chips)
		s.entries.append({"name": sc.display_name(), "price": sc.price(), "desc": sc.describe(), "type": "chip",
			"make": func(): return ChipDef.make(sc.family, sc.grade, sc.element)})
	return s


## `families`: what this save can find (ArmorPool.open). Past 24 rows the page asks for cores or boards first.
static func armory(hard_open: bool = false, families: Array = ArmorPool.ORIGINAL) -> Shop:
	var s := _new(&"armory", "Armory", "Cores take the hits, boards fine-tune you. Every piece has one chip slot.")
	for g in _grades(hard_open):
		for fam in families:
			var sample := GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": sample.price(), "desc": sample.describe(),
				"type": "gear", "group": "Cores" if sample.armor.slot == ArmorDef.Slot.CORE else "Boards",
				"make": func(): return GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)})
	return s


static func arms_dealer(hard_open: bool = false) -> Shop:
	var s := _new(&"arms_dealer", "Arms Dealer", "Every weapon family, Alpha to %s. Your tech decides what you can swing." %
		Enums.GRADE_NAMES[top_grade(hard_open)])
	for g in _grades(hard_open):
		for fam in SliceContent.FAMILIES:
			var sample := GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": sample.price(), "desc": sample.describe(),
				"type": "gear", "group": Enums.WEAPON_TYPE_NAMES[sample.weapon.type],
				"make": func(): return GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)})
	return s


## Step 205 (grind pass): the Forge's stock, for gold: Sapstones (rerolls, corruption, masterwork) and each weapon
## family's component (Prime levels). Entries are type "material" with "mat": "stone" (+ "grade") or "component" (+ "id").
static func forge_stock() -> Shop:
	var s := _new(&"forge_stock", "Forge stock", "Sapstones and parts, for those who'd rather pay than dig.")
	for g in Sapstones.GRADE_NAMES.size():
		s.entries.append({"name": Sapstones.name_of(g), "price": Tuning.FORGE_SAPSTONE_PRICE[g], "type": "material",
			"mat": "stone", "grade": g, "group": "Sapstones",
			"desc": "Pays for a reroll, a stir at the Blightwell or a masterwork milestone on %s gear." % ["Alpha", "Beta", "Gamma and higher"][g],
			"make": func(): return Sapstones.item_id(g)})
	for fam in SliceContent.FAMILIES:
		var comp_id := SliceContent.component_id(fam)
		s.entries.append({"name": SliceContent.component_name(fam), "price": Tuning.FORGE_COMPONENT_PRICE, "type": "material",
			"mat": "component", "id": comp_id, "group": "Components",
			"desc": "%s's upgrade component: Prime upgrades spend these." % fam, "make": func(): return comp_id})
	return s


## Step 165 (B10): the Curio Trader. Each visit to camp is a new theme (a status, a weapon type or an armor
## family); the stock is Rare+ gear with perks at a premium, one of each (a sold slot stays sold this visit).
static func curio(p: PlayerProgress) -> Shop:
	var theme := BuildTargets.curio_theme(p.curio_visit, p)
	var s := _new(&"curio", "Curio Trader", "Today's curios: %s. Rare or better, perks and all, at a premium." % theme.name)
	var stock := BuildTargets.curio_stock(p.curio_visit, mini(BuildTargets.grade_for(p), Tuning.SHOP_TOP_GRADE) as Enums.Grade, p)
	for i in stock.size():
		var g: GearItem = stock[i].item
		s.entries.append({"name": g.full_name(), "price": stock[i].price, "desc": g.describe(), "type": "gear",
			"slot": i, "make": func(): return g})
	return s


## Grades the Arms Dealer and Armory stock: Alpha and Beta, one more once Hard is open, never past
## `Tuning.SHOP_TOP_GRADE`.
static func _grades(hard_open: bool) -> Array:
	return range(0, top_grade(hard_open) + 1)


## The highest grade the camp gear shops sell right now.
static func top_grade(hard_open: bool) -> int:
	return mini(Enums.Grade.GAMMA if hard_open else Enums.Grade.BETA, Tuning.SHOP_TOP_GRADE)


static func _new(p_id: StringName, n: String, hello: String) -> Shop:
	var s := Shop.new()
	s.id = p_id
	s.display_name = n
	s.greeting = hello
	return s


## Buys an entry. Returns "" on success, or why it failed.
static func buy(progress: PlayerProgress, entry: Dictionary, qty: int = 1) -> String:
	if entry.type == "gear":
		qty = 1   # gear is one at a time
	qty = maxi(qty, 1)
	if progress.challenge != null and progress.challenge.shop_blocker() != "":   # step 545
		return progress.challenge.shop_blocker()
	if entry.has("slot") and progress.curio_sold.has(entry.slot):
		return "Sold"
	if progress.gold < entry.price * qty:
		return "Not enough gold (%d / %d)" % [progress.gold, entry.price * qty]
	if entry.type != "gear" and qty > max_buy(progress, entry):
		return "Too many (you can hold %d)" % stack_cap(entry)
	var inv := progress.inventory
	if entry.type == "gear" and inv.is_full():
		return "Your bag is full"
	var item = entry.make.call()
	match entry.type:
		"gear":
			item.bought = true
			inv.add_gear(item)
		"chip": inv.add_chip(item, qty)
		"disk": inv.add_disk(item, qty)
		"material": _add_material(progress, entry, qty)
		_:
			return "Can't buy that here"   # never take gold for a type this function doesn't hand over
	progress.gold -= entry.price * qty
	if entry.has("slot"):
		progress.curio_sold.append(entry.slot)
	return ""


## How many of a stackable entry you already hold.
static func owned(progress: PlayerProgress, entry: Dictionary) -> int:
	var item = entry.make.call()
	match entry.type:
		"chip": return progress.inventory.chip_count(item.id())
		"disk": return progress.inventory.disk_count(item.id)
		"material":
			if entry.mat == "stone":
				return Sapstones.count(progress, entry.grade)
			return int(progress.inventory.materials.get(entry.id, 0))
	return 0


static func _add_material(progress: PlayerProgress, entry: Dictionary, qty: int) -> void:
	if entry.mat == "stone":
		Sapstones.add(progress, entry.grade, qty)
	else:
		progress.inventory.materials[entry.id] = int(progress.inventory.materials.get(entry.id, 0)) + qty


## Most you can buy of `entry` right now (1 for gear).
static func max_buy(progress: PlayerProgress, entry: Dictionary) -> int:
	if entry.type == "gear":
		return 0 if progress.inventory.is_full() or progress.gold < entry.price else 1
	return ShopCompare.max_qty(progress.gold, entry.price, owned(progress, entry), stack_cap(entry))


## Most of one kind the bag holds: 10 disks, 99 chips.
static func stack_cap(entry: Dictionary) -> int:
	return Inventory.DISK_MAX if entry.type == "disk" else ShopCompare.STACK_MAX


## Why `g` can't be sold ("" if it can).
static func sell_blocker(progress: PlayerProgress, g: GearItem) -> String:
	if progress.equipment.is_equipped(g):
		return "Unequip first"
	if not progress.inventory.gear.has(g):
		return "not in the bag"
	if g.locked:
		return "Locked"
	return ""


## How many socketed chips go back to the bag when `g` is sold or dismantled.
static func chips_returned(g: GearItem) -> int:
	var n := 0
	for c in g.chips:
		if c:
			n += 1
	return n


## "2 chips will return to your bag." ("" with no chips).
static func chips_line(g: GearItem) -> String:
	var n := chips_returned(g)
	return "" if n == 0 else "%d chip%s will return to your bag." % [n, "" if n == 1 else "s"]


## Sells a gear piece. Equipped gear can't be sold. Returns the gold gained (0 = refused).
static func sell(progress: PlayerProgress, g: GearItem) -> int:
	if sell_blocker(progress, g) != "":
		return 0
	# Socketed chips go back to the bag.
	for c in g.chips:
		if c:
			progress.inventory.add_chip(c)
	var gold := g.sell_price()
	progress.inventory.remove_gear(g)   # the piece leaves the bag (it was never removed: sellable again and again)
	progress.gold += gold
	return gold
