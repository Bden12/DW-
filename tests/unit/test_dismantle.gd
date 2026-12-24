extends TestCase
## Step 78 F2: dismantling weapons for gold, shards and family components; components pay for Prime upgrades.


func _w(family: String, grade: Enums.Grade = Enums.Grade.ALPHA, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity)


func test_every_family_has_its_own_component() -> void:
	var names := {}
	var ids := {}
	for fam in SliceContent.known_families():
		check(SliceContent.FAMILY_COMPONENT.has(fam), "%s has a component" % fam)
		names[SliceContent.component_name(fam)] = true
		ids[SliceContent.component_id(fam)] = true
	eq(names.size(), SliceContent.known_families().size(), "component names are unique")
	eq(ids.size(), SliceContent.known_families().size(), "component ids are unique")
	eq(SliceContent.FAMILY_COMPONENT.size(), SliceContent.known_families().size(), "no stray component entries")
	eq(SliceContent.component_name("Longblade"), "Blade Fragments")


func test_yield_grows_with_grade_and_rarity() -> void:
	var prev := 0
	for g in 7:
		var n := Dismantle.components(_w("Spear", g))
		check(n >= prev, "grade %d yields no less than the one below" % g)
		prev = n
	eq(Dismantle.components(_w("Spear", Enums.Grade.ALPHA)), 1)
	eq(Dismantle.components(_w("Spear", Enums.Grade.OMEGA, Enums.Rarity.MYTHIC)), 12 + 6)
	check(Dismantle.components(_w("Spear", 2, Enums.Rarity.EPIC)) > Dismantle.components(_w("Spear", 2)), "rarity adds")
	var prime := SliceContent.prime_longblade()
	prime.prime_level = 4
	eq(Dismantle.components(prime), 1 + 1 + 4, "a Prime adds its level")
	check(Dismantle.shards(_w("Spear", 3)) > Dismantle.shards(_w("Spear", 0)), "shards grow with grade")
	var w := _w("Spear", 3)
	check(Dismantle.gold(w) < w.sell_price(), "selling stays the better gold deal")
	check(Dismantle.gold(w) >= 1, "at least 1 gold")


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
	eq(p.gold, gold0 + r.gold)
	eq(p.shards_carried, sh0 + r.shards)
	eq(Dismantle.count(p, "Rifle"), r.components, "the Rifle's own component")
	eq(Dismantle.count(p, "Longblade"), 0, "no other family's")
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


func test_prime_upgrade_costs_components() -> void:
	var p := PlayerProgress.new()
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	var fodder: Array = []
	for i in 3:
		var f := _w("Greatblade", 2, Enums.Rarity.LEGENDARY)
		p.inventory.add_gear(f)
		fodder.append(f)
	var why := PrimeUpgrade.blocker(prime, fodder, p)
	check(why.contains("Blade Fragments"), "blocked on the missing component: %s" % why)
	check(not PrimeUpgrade.upgrade(prime, fodder, p), "refused")
	eq(p.inventory.gear.size(), 4, "nothing consumed when only components are missing")
	eq(prime.prime_level, 0)
	# A Greatblade's parts do not pay for a Longblade.
	p.inventory.add_material(SliceContent.component_id("Greatblade"), 9)
	check(not PrimeUpgrade.upgrade(prime, fodder, p), "another family's component does not count")
	p.inventory.add_material(Dismantle.component_id(prime), 2)
	check(PrimeUpgrade.upgrade(prime, fodder, p), "upgrades with its own component")
	eq(Dismantle.count(p, "Longblade"), 2 - Dismantle.upgrade_cost(1), "cost spent")
	eq(Dismantle.count(p, "Greatblade"), 9, "the other family untouched")


func test_cost_curve_is_sane() -> void:
	var total := 0
	for l in range(1, Tuning.PRIME_MAX_LEVEL + 1):
		var c := Dismantle.upgrade_cost(l)
		check(c >= 1, "level %d costs something" % l)
		total += c
	check(total >= 15 and total <= 40, "+10 costs %d components" % total)
	# A mid-grade (Gamma Rare) spare gives about 5: a dozen or so spares reach +10, not hundreds.
	var mid := Dismantle.components(_w("Longblade", 2, Enums.Rarity.RARE))
	check(total <= mid * 8, "reachable with %d mid spares" % ceili(float(total) / mid))


func test_components_save_and_old_saves() -> void:
	var p := PlayerProgress.new()
	p.inventory.add_material(SliceContent.component_id("Longblade"), 7)
	p.inventory.add_material(SliceContent.component_id("Rifle"), 2)
	p.inventory.add_material(Tuning.PRIME_MATERIAL, 3)
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq(Dismantle.count(back, "Longblade"), 7, "Blade Fragments kept")
	eq(Dismantle.count(back, "Rifle"), 2, "Rifled Barrels kept")
	eq(back.inventory.materials.get(Tuning.PRIME_MATERIAL, 0), 3, "Spire Cores kept")
	# Old saves: no materials at all, or only a Spire Core.
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("materials")
	var none := SaveService.from_dict(d)
	eq(Dismantle.count(none, "Longblade"), 0, "no materials key: zero components")
	d["materials"] = {"spire_core": 2}
	var old := SaveService.from_dict(d)
	eq(old.inventory.materials.get(Tuning.PRIME_MATERIAL, 0), 2, "the core survives")
	eq(Dismantle.count(old, "Spear"), 0, "and components start at zero")
	# Components take no bag slots.
	var q := PlayerProgress.new()
	q.inventory.add_material(SliceContent.component_id("Mace"), 99)
	eq(q.inventory.gear.size(), PlayerProgress.new().inventory.gear.size(), "components add no gear")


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
	check(p.inventory.materials.is_empty() or p.inventory.materials.values().all(func(v): return v == 0), "no components")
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
	var target := SliceContent.prime_longblade()
	p.inventory.add_gear(target)
	check(not PrimeUpgrade.fodder_candidates(target, p).has(g), "not forge fodder")
	g.locked = false
	check(PrimeUpgrade.fodder_candidates(target, p).has(g), "unlocked, it is")
	check(Dismantle.destroy(p, g), "unlocked can be destroyed")
