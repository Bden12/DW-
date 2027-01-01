extends TestCase
## Step 78 F2: dismantling weapons for Weapon Parts and shards (step 706: one kind for every family, and no gold); Parts pay for Prime upgrades.


func _w(family: String, grade: Enums.Grade = Enums.Grade.ALPHA, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity)


func test_yield_grows_with_grade_and_rarity() -> void:
	for g in range(1, 7):
		eq(Dismantle.parts(_w("Spear", g)), 2 * Dismantle.parts(_w("Spear", g - 1)), "each grade gives twice the one below")
	eq(Dismantle.parts(_w("Spear", Enums.Grade.ALPHA)), 1)
	eq(Dismantle.parts(_w("Spear", Enums.Grade.OMEGA, Enums.Rarity.MYTHIC)), 64 * 16)
	eq(Dismantle.parts(_w("Rifle", 2, Enums.Rarity.EPIC)), Dismantle.parts(_w("Spear", 2, Enums.Rarity.EPIC)), "every family gives the same Parts")
	check(Dismantle.shards(_w("Spear", 3)) > Dismantle.shards(_w("Spear", 0)), "shards grow with grade")


func test_dismantle_pays_and_refuses() -> void:
	var p := PlayerProgress.new()
	var g := _w("Rifle", 2, Enums.Rarity.RARE)
	p.inventory.add_gear(g)
	var chip := ChipDef.make(ChipDef.Family.POWER)
	g.set_chip_slots(2)
	g.socket(chip, 0)
	var gold0 := p.gold
	var sh0 := p.shards_carried
	var r := Dismantle.dismantle(p, g)
	check(not r.is_empty(), "dismantled")
	eq(p.gold, gold0, "gold comes from selling")
	eq(p.shards_carried, sh0 + r.shards)
	eq([r.parts, Materials.count(p, Materials.PARTS)], [8, 8], "a Gamma Rare: 4 x 2")
	check(not p.inventory.gear.has(g), "weapon gone")
	eq(p.inventory.chip_count(chip.id()), 1, "the socketed chip came back")
	check(Dismantle.dismantle(p, g).is_empty(), "not in the bag any more")
	# Never the equipped weapon, never armor.
	var eq_w := _w("Mace")
	p.inventory.add_gear(eq_w)
	p.equipment.weapon = eq_w
	eq(Dismantle.blocker(p, eq_w), "Unequip first")
	check(Dismantle.dismantle(p, eq_w).is_empty(), "equipped is refused")
	check(p.inventory.gear.has(eq_w), "and stays")
	eq(Dismantle.blocker(p, null), "only weapons can be dismantled")


func test_warning_for_high_tier() -> void:
	check(not Dismantle.needs_warning(_w("Mace")), "a common Alpha is quick")
	check(Dismantle.needs_warning(_w("Mace", 3)), "Delta and up asks twice")
	check(Dismantle.needs_warning(_w("Mace", 0, Enums.Rarity.EPIC)), "Epic and up asks twice")
	check(Dismantle.needs_warning(SliceContent.prime_longblade()), "a Prime asks twice")


func test_prime_upgrade_costs_parts() -> void:
	var p := PlayerProgress.new()
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	p.inventory.add_material(Materials.PARTS, 9)
	eq(PrimeUpgrade.blocker(prime, p), "short of 1 Weapon Parts")
	check(not PrimeUpgrade.upgrade(prime, p) and prime.prime_level == 0, "refused")
	eq(Materials.count(p, Materials.PARTS), 9, "and nothing spent")
	p.inventory.add_material(Materials.PARTS, 2)
	check(PrimeUpgrade.upgrade(prime, p), "upgrades")
	eq(Materials.count(p, Materials.PARTS), 1, "10 spent")


func test_a_prime_gives_back_what_a_shatter_would() -> void:
	var g := SliceContent.prime_longblade()
	g.prime_level = Tuning.PRIME_MAX_LEVEL
	var back := Dismantle.refund(g)
	eq([back.hearts, back.parts, back.glass], [4, floori(1735 * Tuning.PRIME_REFUND), 0], "every Heart and a quarter of the Parts")
	check(Ascension.refund_text(g).contains("4 Prime Hearts"), Ascension.refund_text(g))
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	var r := Dismantle.dismantle(p, g)
	eq([r.hearts, r.parts], [4, back.parts + Dismantle.parts(g)])
	eq(Materials.count(p, Materials.HEART), 4)


func test_materials_save() -> void:
	var p := PlayerProgress.new()
	p.inventory.add_material(Materials.PARTS, 7)
	p.inventory.add_material(Materials.HEART, 3)
	Sapstones.add(p, 5)
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq([Materials.count(back, Materials.PARTS), Materials.count(back, Materials.HEART), Sapstones.count(back)], [7, 3, 5])
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("materials")
	eq(Materials.count(SaveService.from_dict(d), Materials.PARTS), 0, "no materials key: none")


# --- Step 92: bought flag, destroy, bag dismantle disks, lock ------------------------------

func _shop_item(shop: Shop, p: PlayerProgress) -> GearItem:
	p.gold = 100000
	var before := p.inventory.gear.size()
	eq(Shop.buy(p, shop.entries[0]), "")
	eq(p.inventory.gear.size(), before + 1)
	return p.inventory.gear[p.inventory.gear.size() - 1]


func test_shop_items_are_bought_and_survive_a_save() -> void:
	var p := PlayerProgress.new()
	var w := _shop_item(Shop.arms_dealer(), p)
	var a := _shop_item(Shop.armory(), p)
	check(w.bought and a.bought, "shops mark what they sell")
	var found := GearItem.of_weapon(SliceContent.weapon("Mace"))
	check(not found.bought and not found.locked, "found gear is neither")
	w.locked = true
	p.inventory.add_gear(found)
	var q := SaveService.from_dict(SaveService.to_dict(p))
	var qw: GearItem = q.inventory.gear[q.inventory.gear.size() - 3]
	check(qw.bought and qw.locked, "bought and locked round-trip")
	check(q.inventory.gear[q.inventory.gear.size() - 2].bought, "armor too")
	var qf: GearItem = q.inventory.gear[q.inventory.gear.size() - 1]
	check(not qf.bought and not qf.locked, "found gear stays plain")
	# An old save has neither key.
	var d := SaveService.to_dict(p)
	for gd in d.gear:
		gd.erase("bought")
		gd.erase("locked")
	for g in SaveService.from_dict(d).inventory.gear:
		check(not g.bought and not g.locked, "old saves load with both false")


func test_bought_cannot_be_dismantled_but_sells_and_destroys() -> void:
	var p := PlayerProgress.new()
	var w := _shop_item(Shop.arms_dealer(), p)
	w.set_chip_slots(1)
	var chip := ChipDef.make(ChipDef.Family.POWER)
	w.socket(chip, 0)
	eq(Dismantle.blocker(p, w), "Bought from a shop - destroy or sell it")
	check(Dismantle.dismantle(p, w).is_empty(), "refused")
	eq(Shop.sell_blocker(p, w), "")
	var gold0 := p.gold
	var sh0 := p.shards_carried
	check(Dismantle.destroy(p, w), "destroyed")
	eq(p.gold, gold0, "no gold")
	eq(p.shards_carried, sh0, "no shards")
	check(p.inventory.materials.is_empty() or p.inventory.materials.values().all(func(v): return v == 0), "no Parts")
	eq(p.inventory.chip_count(chip.id()), 1, "chip came back")
	check(not p.inventory.gear.has(w), "gone")
	# Armor can be destroyed too; equipped and locked are refused; sell still works.
	var a := _shop_item(Shop.armory(), p)
	a.locked = true
	eq(Dismantle.destroy_blocker(p, a), "Locked")
	a.locked = false
	p.equipment.core = a
	eq(Dismantle.destroy_blocker(p, a), "Unequip first")
	p.equipment.core = null
	check(Dismantle.destroy(p, a), "armor destroyed")
	var b := _shop_item(Shop.arms_dealer(), p)
	check(Shop.sell(p, b) > 0, "a bought item still sells")


func test_disk_roll_pool_and_chance() -> void:
	check(not Dismantle.disk_pool().has(&"gate_disk"), "no Gate Disk")
	check(Dismantle.disk_pool().size() == SliceContent.DISK_IDS.size() - 1, "pool is the disks minus Gate")
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var hits := 0
	var n := 4000
	var seen := {}
	for i in n:
		var r := Dismantle.roll_disks(rng)
		check(r.size() <= 2, "0 to 2 disks")
		if not r.is_empty():
			hits += 1
		for id in r:
			check(id != &"gate_disk", "never the Gate Disk")
			seen[id] = true
	var rate := float(hits) / n
	check(absf(rate - Tuning.DISMANTLE_DISK_CHANCE) < 0.03, "about the tuned chance (%.3f)" % rate)
	eq(seen.size(), Dismantle.disk_pool().size(), "every pool disk shows up")


func test_dismantle_adds_the_rolled_disks_anywhere() -> void:
	var p := PlayerProgress.new()
	var total := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		var g := _w("Spear")
		p.inventory.add_gear(g)
		var r := Dismantle.dismantle(p, g, rng)
		check(not r.is_empty(), "dismantled with no camp station in sight")
		total += r.disks.size()
	var held := 0
	for id in p.inventory.disk_ids():
		held += p.inventory.disk_count(id)
	eq(held, total, "every rolled disk is in the bag")
	check(total > 0, "40 dismantles gave some disks")
	check(p.inventory.disk_count(&"gate_disk") == 0, "no Gate Disk")
	# Destroy never rolls disks.
	var h := _w("Spear")
	p.inventory.add_gear(h)
	Dismantle.destroy(p, h)
	var held2 := 0
	for id in p.inventory.disk_ids():
		held2 += p.inventory.disk_count(id)
	eq(held2, held, "destroy gives no disks")


func test_locked_items_are_protected() -> void:
	var p := PlayerProgress.new()
	var g := _w("Mace")
	p.inventory.add_gear(g)
	g.locked = true
	eq(Dismantle.blocker(p, g), "Locked")
	eq(Shop.sell_blocker(p, g), "Locked")
	check(Dismantle.dismantle(p, g).is_empty() and Shop.sell(p, g) == 0, "neither works")
	check(not Dismantle.destroy(p, g), "nor destroy")
	check(p.inventory.gear.has(g), "still there")
	g.locked = false
	check(Dismantle.destroy(p, g), "unlocked can be destroyed")
