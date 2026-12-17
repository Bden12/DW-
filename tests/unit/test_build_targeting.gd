extends TestCase
## Step 165 (Builds B10): Forge reroll (one slot changes, the rest locks, costs climb), targeted goal chests,
## the Curio Trader's themed stock, and the save fields reading with defaults.


func _rng(seed_: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


func _drop(rng: RandomNumberGenerator, family: String, grade := Enums.Grade.ALPHA, weapon := true) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon(family, grade)) if weapon else GearItem.of_armor(SliceContent.armor(family, grade))
	return LootFactory.finish_gear(rng, g, {"rarity": Enums.Rarity.EPIC, "grade": grade, "prime": false, "chip_slots": 2,
		"stat_roll": 1.0, "affixes": 3})


func test_reroll_changes_only_the_chosen_slot() -> void:
	var rng := _rng()
	var g := _drop(rng, "Longblade")
	eq(g.affixes.size(), 3)
	var perk := g.perk
	var aff := g.affixes.duplicate(true)
	var t := {"kind": "affix", "index": 1}
	Reroll.apply(g, t, Reroll.roll_new(rng, g, t))
	eq(g.perk, perk, "the perk is locked")
	eq(g.affixes[0], aff[0], "affix 0 is locked")
	eq(g.affixes[2], aff[2], "affix 2 is locked")
	var pt := {"kind": "perk"}
	var before := g.affixes.duplicate(true)
	for i in 5:
		var r := Reroll.roll_new(rng, g, pt)
		check(r.perk != g.perk, "a perk reroll never repeats the current perk")
		Reroll.apply(g, pt, r)
	eq(g.affixes, before, "affixes are locked while the perk is rerolled")
	var a := _drop(rng, "Bark Plate", Enums.Grade.ALPHA, false)
	var ap := a.perk
	check(Reroll.roll_new(rng, a, {"kind": "perk"}).perk != ap, "armor perk too")


func test_reroll_costs_pay_and_climb() -> void:
	var rng := _rng()
	var g := _drop(rng, "Spear")
	var p := PlayerProgress.new()
	var t := {"kind": "perk"}
	check(Reroll.blocker(p, g, t, Reroll.STONE) != "", "no gold, no stone: refused")
	p.gold = 10000
	check(Reroll.blocker(p, g, t, Reroll.STONE).contains("Rough"), "asks for a Rough Sapstone")
	check(not Reroll.pay(p, g, t, Reroll.STONE), "can't pay without a stone")
	eq(p.gold, 10000, "a refused payment takes nothing")
	Sapstones.add(p, 0, 2)
	var c0 := Reroll.gold_cost(g)
	check(Reroll.pay(p, g, t, Reroll.STONE), "paid with a stone")
	eq(p.gold, 10000 - c0)
	eq(Sapstones.count(p, 0), 1)
	eq(g.rerolls, 1)
	check(Reroll.gold_cost(g) > c0, "the next reroll costs more")
	# Components, weapons only.
	var comp := Dismantle.component_id(g)
	p.inventory.materials[comp] = Reroll.parts_cost(g)
	check(Reroll.pay(p, g, t, Reroll.PARTS), "paid with the family's components")
	eq(int(p.inventory.materials[comp]), 0)
	var arm := _drop(rng, "Tide Mail", Enums.Grade.ALPHA, false)
	check(Reroll.blocker(p, arm, t, Reroll.PARTS).contains("Sapstones"), "armor can't pay with components")
	# The climb stops at the cap.
	g.rerolls = 100
	eq(Reroll.multiplier(g), Tuning.REROLL_MAX_MULT)
	# A Beta piece asks for a Clear.
	check(Reroll.stone_grade(_drop(rng, "Spear", Enums.Grade.BETA)) == 1, "Beta asks a Clear")


func test_perkless_gear_has_no_perk_target() -> void:
	var g := GearItem.of_armor(SliceContent.armor("Bark Plate"))   # shop armor: no perk, no affixes
	check(Reroll.targets(g).is_empty(), "nothing to reroll on a shop piece")


func test_targeted_chest_rolls_inside_the_theme() -> void:
	var rng := _rng(3)
	var p := PlayerProgress.new()
	var burn := BuildTargets.status_theme(Enums.Status.BURN)
	check(not burn.families.is_empty(), "some weapon families apply Burn")
	check(BuildTargets.open_chest(p, burn, rng) == null, "no chest held")
	var held := p.inventory.gear.size()
	var goal := Goals.find(&"spire_clear")
	check(goal.reward.has("chest"), "a goal pays a targeted chest")
	p.items_held[BuildTargets.CHEST_ITEM] = 2
	for i in 6:
		var g := BuildTargets.open_chest(p, burn, rng)
		if g == null:
			break
		check(g.rarity >= Enums.Rarity.RARE, "Rare or better")
		eq(BuildTargets.perk_status(g.perk), Enums.Status.BURN, "the perk is a Burn perk")
	eq(p.inventory.gear.size() - held, 2, "two chests, two items")
	eq(BuildTargets.chests(p), 0)
	var afam := BuildTargets.armor_theme("Cinder Coat")
	p.items_held[BuildTargets.CHEST_ITEM] = 1
	var a := BuildTargets.open_chest(p, afam, rng)
	check(a != null and not a.is_weapon() and a.armor.family == "Cinder Coat", "an armor-family chest gives that family")
	check(a.perk != &"", "with a perk")


func test_claiming_a_chest_goal_adds_a_chest() -> void:
	var p := PlayerProgress.new()
	p.kills[&"x"] = 0
	var id := &"level_20"
	p.level = 20
	check(Goals.claim(p, id), "claimed")
	eq(BuildTargets.chests(p), 1)
	check(Goals.reward_text(Goals.find(id)).contains("targeted chest"), "reward text says so")


func test_curio_stock_is_themed_rare_and_stable() -> void:
	var seen := {}
	for visit in 12:
		var theme := BuildTargets.curio_theme(visit)
		seen[theme.id] = true
		var a := BuildTargets.curio_stock(visit, Enums.Grade.ALPHA)
		var b := BuildTargets.curio_stock(visit, Enums.Grade.ALPHA)
		eq(a.size(), Tuning.CURIO_STOCK)
		for i in a.size():
			var g: GearItem = a[i].item
			check(g.rarity >= Enums.Rarity.RARE, "Rare or better")
			check(g.perk != &"", "has a perk")
			eq(g.full_name(), (b[i].item as GearItem).full_name(), "the same visit is the same stock")
			check(a[i].price >= roundi(g.price() * Tuning.CURIO_PREMIUM), "premium price")
			if int(theme.status) > 0:
				eq(BuildTargets.perk_status(g.perk), int(theme.status), "status theme: the perk fits")
			elif theme.kind == "afam":
				check(not g.is_weapon() and g.armor.family == theme.families[0], "armor theme")
			else:
				check(g.is_weapon() and theme.families.has(g.weapon.family), "weapon theme")
	check(seen.size() >= 3, "the theme rotates across visits")


func test_curio_buying_and_restock() -> void:
	var p := PlayerProgress.new()
	p.gold = 1000000
	var shop := Shop.curio(p)
	eq(shop.entries.size(), Tuning.CURIO_STOCK)
	var e: Dictionary = shop.entries[0]
	eq(Shop.buy(p, e), "", "bought")
	check(Shop.buy(p, e) != "", "one of each: sold out")
	eq(p.curio_sold, [0])
	p.curio_visit += 1
	p.curio_sold.clear()
	var next := Shop.curio(p)
	eq(next.entries.size(), Tuning.CURIO_STOCK, "a new visit restocks")
	check(shop.greeting != next.greeting or BuildTargets.curio_theme(0).id == BuildTargets.curio_theme(1).id, "a new theme")


func test_saves_read_new_fields_with_defaults() -> void:
	var p := PlayerProgress.new()
	var rng := _rng()
	var g := _drop(rng, "Spear")
	g.rerolls = 3
	p.inventory.add_gear(g)
	p.curio_visit = 4
	p.curio_sold = [1, 3]
	var d := SaveService.to_dict(p)
	var q := SaveService.from_dict(d)
	eq(q.curio_visit, 4)
	eq(q.curio_sold, [1, 3])
	eq((q.inventory.gear[0] as GearItem).rerolls, 3)
	d.erase("curio_visit")
	d.erase("curio_sold")
	for gd in d.gear:
		gd.erase("rerolls")
	var old := SaveService.from_dict(d)
	eq(old.curio_visit, 0, "an old save has no visits")
	eq(old.curio_sold, [])
	eq((old.inventory.gear[0] as GearItem).rerolls, 0)


func test_worn_gear_can_be_rerolled() -> void:
	var rng := _rng(11)
	var p := PlayerProgress.new()
	var g := _drop(rng, "Longblade")
	p.equipment.weapon = g
	p.gold = 10000
	Sapstones.add(p, 0, 1)
	var t := {"kind": "perk"}
	check(p.equipment.is_equipped(g) and Reroll.blocker(p, g, t, Reroll.STONE) == "", "no unequip needed")
	check(Reroll.pay(p, g, t, Reroll.STONE), "paid on a worn weapon")
