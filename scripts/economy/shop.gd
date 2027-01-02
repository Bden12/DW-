class_name Shop
extends RefCounted
## A camp shop (GDD 06). Each entry makes a fresh item when bought:
## {"name", "price", "desc", "type": "gear"|"chip"|"disk", "make": Callable}
## Step 731: a "gamble" entry (Arms Dealer, Armory) makes its plain Common as the sample on the shelf; paying rolls the real piece (`roll`).
## After a buy, "got" holds the piece that was handed over.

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
static func armory(hard_open: bool = false, families: Array = ArmorPool.ORIGINAL, very_hard_open: bool = false) -> Shop:
	var s := _new(&"armory", "Armory", "You pick the piece, luck picks the rarity. Cores take the hits, boards fine-tune you.")
	for g in _grades(hard_open, very_hard_open):
		for fam in families:
			var sample := GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": gamble_price(sample), "desc": sample.describe(),
				"type": "gear", "gamble": true, "group": "Cores" if sample.armor.slot == ArmorDef.Slot.CORE else "Boards",
				"make": func(): return GearItem.of_armor(SliceContent.armor(fam, g), Enums.Rarity.COMMON, 1)})
	return s


static func arms_dealer(hard_open: bool = false, very_hard_open: bool = false) -> Shop:
	var s := _new(&"arms_dealer", "Arms Dealer", "You pick the weapon, luck picks the rarity. Your tech decides what you can swing.")
	for g in _grades(hard_open, very_hard_open):
		for fam in SliceContent.FAMILIES:
			var sample := GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)
			s.entries.append({"name": sample.display_name(), "price": gamble_price(sample), "desc": sample.describe(),
				"type": "gear", "gamble": true, "group": Enums.WEAPON_TYPE_NAMES[sample.weapon.type],
				"make": func(): return GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)})
	return s


## Step 205 (grind pass): the Forge's stock, for gold: Sapstones. Never Weapon Parts (step 706).
static func forge_stock() -> Shop:
	var s := _new(&"forge_stock", "Forge stock", "Sapstones, for those who'd rather pay than hold a gate.")
	s.entries.append({"name": Sapstones.NAME, "price": Tuning.FORGE_SAPSTONE_PRICE, "type": "material", "id": Sapstones.ID,
		"desc": "Pays for a reroll here or a stir at the Blightwell: %d for an Alpha piece, %d for Beta, %d for Gamma and up." % Tuning.SAPSTONE_COST,
		"make": func(): return Sapstones.ID})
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


## Grades the Arms Dealer and Armory stock: Alpha and Beta, Gamma and Delta too once Hard is open (step 737), Epsilon once Very Hard is (step 739), never past
## `Tuning.SHOP_TOP_GRADE`.
static func _grades(hard_open: bool, very_hard_open: bool) -> Array:
	return range(0, top_grade(hard_open, very_hard_open) + 1)


## The highest grade the camp gear shops sell right now.
static func top_grade(hard_open: bool, very_hard_open: bool = false) -> int:
	var top := Enums.Grade.EPSILON if very_hard_open else (Enums.Grade.DELTA if hard_open else Enums.Grade.BETA)
	return mini(top, Tuning.SHOP_TOP_GRADE)


## What a mode that just opened adds to the camp shops, for its banner ("" = nothing new).
static func unlock_line(m: int) -> String:
	match m:
		Enums.Mode.HARD: return "The shops now stock Beta chips, and gear up to %s." % Enums.GRADE_NAMES[top_grade(true)]
		Enums.Mode.VERY_HARD: return "The shops now stock %s gear." % Enums.GRADE_NAMES[top_grade(true, true)]
	return ""


# --- The gamble (step 731) ---------------------------------------------------------------------

## What one try at `sample` (the plain piece on the shelf) costs.
static func gamble_price(sample: GearItem) -> int:
	return Tuning.GAMBLE_GOLD.get(sample.grade(), roundi(sample.price() * Tuning.GAMBLE_PRICE[sample.grade()]))


static func roll_rarity(rng: RandomNumberGenerator) -> Enums.Rarity:
	var total := 0.0
	for w in Tuning.GAMBLE_WEIGHTS:
		total += w
	var r := rng.randf() * total
	for i in Tuning.GAMBLE_WEIGHTS.size():
		r -= Tuning.GAMBLE_WEIGHTS[i]
		if r < 0.0:
			return i as Enums.Rarity
	return Enums.Rarity.COMMON


## Finishes a bare piece as a drop of a rolled rarity: its own stat roll, chip slots, affixes, perk, a Mythic's unique. Two
## differences from a drop: never Prime (gold must not buy Prime levels, step 706), and always at least one chip slot.
static func roll(g: GearItem, rng: RandomNumberGenerator) -> GearItem:
	var rarity := roll_rarity(rng)
	return LootFactory.finish_gear(rng, g, {"rarity": rarity, "grade": g.grade(), "prime": false,
		"chip_slots": maxi(1, LootRoller.chip_slots(rng, rarity)), "stat_roll": LootRoller.stat_roll(rng, rarity),
		"affixes": Tuning.AFFIX_COUNT[rarity]})


## "Common 72%", "Rare 21%" ...: the chances, a line each.
static func odds_lines() -> Array[String]:
	var total := 0.0
	for w in Tuning.GAMBLE_WEIGHTS:
		total += w
	var out: Array[String] = []
	for i in Tuning.GAMBLE_WEIGHTS.size():
		out.append("%s %s%%" % [Enums.RARITY_NAMES[i], String.num(Tuning.GAMBLE_WEIGHTS[i] / total * 100.0, 1).trim_suffix(".0")])
	return out


static func _new(p_id: StringName, n: String, hello: String) -> Shop:
	var s := Shop.new()
	s.id = p_id
	s.display_name = n
	s.greeting = hello
	return s


## Buys an entry. Returns "" on success, or why it failed. `rng`: the dice of a gamble (fresh ones if null).
static func buy(progress: PlayerProgress, entry: Dictionary, qty: int = 1, rng: RandomNumberGenerator = null) -> String:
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
			if entry.get("gamble", false):
				item = roll(item, rng if rng != null else Sim.dice())
			item.bought = true
			inv.add_gear(item)
			entry["got"] = item
		"chip": inv.add_chip(item, qty)
		"disk": inv.add_disk(item, qty)
		"material": inv.add_material(entry.id, qty)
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
			return int(progress.inventory.materials.get(entry.id, 0))
	return 0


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
