extends TestCase
## Step 78 F2: dismantling weapons for gold, shards and family components; components pay for Prime upgrades.


func _w(family: String, grade: Enums.Grade = Enums.Grade.ALPHA, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity)


func test_every_family_has_its_own_component() -> void:
	var names := {}
	var ids := {}
	for fam in SliceContent.FAMILIES:
		check(SliceContent.FAMILY_COMPONENT.has(fam), "%s has a component" % fam)
		names[SliceContent.component_name(fam)] = true
		ids[SliceContent.component_id(fam)] = true
	eq(names.size(), SliceContent.FAMILIES.size(), "component names are unique")
	eq(ids.size(), SliceContent.FAMILIES.size(), "component ids are unique")
	eq(SliceContent.FAMILY_COMPONENT.size(), SliceContent.FAMILIES.size(), "no stray component entries")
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
