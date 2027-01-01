extends TestCase
## Step 8: the slice's evolution tree, the in-game form change, and Forge upgrades.


func _ready_for_both(p: PlayerProgress) -> void:
	p.form_id = &"cindrel"
	p.level = 15
	p.tech.values[Enums.WeaponType.SLASH] = 300.0
	p.tech.values[Enums.WeaponType.BLUNT] = 300.0
	p.record_clear(&"drowned_spire", 600.0, Enums.Mode.NORMAL)


func test_slice_tree_matches_gdd() -> void:
	var evos := SliceContent.evolutions()
	eq(evos.size(), 4)
	eq(evos[0].to_form, &"pyrefang")
	eq(evos[1].to_form, &"magmaul")
	eq(evos[2].to_form, &"flarelock")
	eq(evos[3].to_form, &"ashveil")
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	var weak := StatBlock.make(150, 60, 110, 95, 55, 55, 75)
	var strong := StatBlock.make(150, 60, 125, 95, 55, 55, 75)
	check(not EvolutionService.can_evolve(evos[0], p, weak), "nothing met at the start")
	_ready_for_both(p)
	check(EvolutionService.can_evolve(evos[0], p, weak), "Pyrefang: Lv 15, tech 300, any clear")
	check(not EvolutionService.can_evolve(evos[1], p, weak), "Magmaul needs STR 120")
	check(EvolutionService.can_evolve(evos[1], p, strong), "Magmaul with STR 125")
	var slow := PlayerProgress.new()
	_ready_for_both(slow)
	slow.dungeon_records.clear()
	slow.record_clear(&"drowned_spire", 1250.0, Enums.Mode.NORMAL)
	check(EvolutionService.can_evolve(evos[0], slow, strong), "any clear is enough for Pyrefang")
	check(not EvolutionService.can_evolve(evos[1], slow, strong), "20:50 is too slow for Magmaul")
	eq(evos[1].requirements[3].describe(), "Clear Drowned Spire under 20:00")
	eq(evos[0].requirements[2].describe(), "Clear Drowned Spire (any mode)")


func _sum(s: StatBlock) -> float:
	var t := 0.0
	for st in Enums.Stat.values():
		t += s.get_stat(st)
	return t


func test_forms() -> void:
	var c := SliceContent.cindrel()
	var py := SliceContent.form(&"pyrefang")
	var mm := SliceContent.form(&"magmaul")
	check(py.is_specialist("Longblade") and not py.is_specialist("Greatblade"), "Pyrefang takes the quick blades")
	check(mm.is_specialist("Greatblade") and mm.is_specialist("Warhammer"), "Magmaul takes heavy weapons of any type")
	check(py.spells.has(&"flare_burst") and mm.spells.has(&"flare_burst"), "both learn Flare Burst")
	for lv in [15, 30]:
		var a := c.stats_at(lv)
		check(_sum(py.stats_at(lv)) > _sum(a), "Pyrefang beats Cindrel at Lv %d" % lv)
		check(_sum(mm.stats_at(lv)) > _sum(a), "Magmaul beats Cindrel at Lv %d" % lv)
	check(py.stats_at(15).speed > mm.stats_at(15).speed, "Pyrefang is faster")
	check(mm.stats_at(15).defense > py.stats_at(15).defense, "Magmaul is tougher")
	check(mm.body_radius > c.body_radius, "Magmaul is bigger")
	eq(SliceContent.form(&"cindrel").id, &"cindrel")


func test_player_evolves_in_place() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.cindrel())
	_ready_for_both(p)
	pc.recompute_stats(true)
	var evos := SliceContent.evolutions()
	var hp_before := pc.max_hp
	var gear_before := p.inventory.gear.size()
	var fired := []
	pc.evolved.connect(func(_pl, a, b): fired.append([a.id, b.id]))
	check(pc.evolve(evos[0], evos), "evolves to Pyrefang")
	eq(pc.form.id, &"pyrefang")
	eq(p.form_id, &"pyrefang")
	eq(fired, [[&"cindrel", &"pyrefang"]], "signal")
	check(pc.max_hp > hp_before, "stats rebuilt from the new form")
	near(pc.hp, pc.max_hp, 0.001, "refilled")
	eq(p.level, 15, "level carries over")
	near(p.tech.get_tech(Enums.WeaponType.SLASH), 300.0, 0.001, "tech carries over")
	eq(p.inventory.gear.size(), gear_before, "gear carries over")
	eq(pc.caster.slots.map(func(s): return s.id), [&"ember_bolt", &"flare_burst"], "new spell list")
	check(p.locked_forms.has(&"magmaul"), "the other branch closes")
	check(not pc.evolve(evos[1], evos), "can't evolve twice from the base form")
	eq(EvolutionService.options(evos, p).size(), 0, "no slice evolutions from Pyrefang")
	pc.free()


func _weapon(family: String, grade: Enums.Grade, rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity)


func test_forge_upgrade() -> void:
	var p := PlayerProgress.new()
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	var atk0 := prime.atk()
	eq(PrimeUpgrade.blocker(prime, p), "short of 10 Weapon Parts")
	p.inventory.add_material(Materials.PARTS, 10)
	check(PrimeUpgrade.upgrade(prime, p), "upgrades")
	eq(prime.prime_level, 1)
	near(prime.atk() / atk0, 1.06, 0.001, "+6% ATK per level")
	check(prime.display_name().ends_with("+1"), "name shows the level")


func test_forge_material_gate_and_effects() -> void:
	var p := PlayerProgress.new()
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	prime.prime_level = 2
	p.inventory.add_material(Materials.PARTS, 100)
	eq(PrimeUpgrade.blocker(prime, p), "short of 1 Prime Heart", "+3 needs a boss's Heart")
	check(not PrimeUpgrade.upgrade(prime, p), "blocked")
	eq(Materials.count(p, Materials.PARTS), 100, "nothing consumed when blocked")
	p.inventory.add_material(Tuning.PRIME_MATERIAL)
	check(PrimeUpgrade.upgrade(prime, p), "+3 with a Heart")
	eq(p.inventory.materials[Tuning.PRIME_MATERIAL], 0, "Heart used")
	eq(PrimeUpgrade.effects_unlocked(prime.prime_level), 1)
	near(PrimeUpgrade.crit_dmg_bonus(prime), 0.0, 0.0001, "no crit bonus before +6")
	prime.prime_level = 6
	near(PrimeUpgrade.crit_dmg_bonus(prime), Tuning.PRIME_CRIT_DMG, 0.0001, "+6 crit damage")
	check(prime.describe().contains("Prime +3: Every 4th swing releases a slash wave"), "effect listed as active")
	check(prime.describe().contains("(locked) +10"), "+10 still locked")
	prime.prime_level = Tuning.PRIME_MAX_LEVEL
	eq(PrimeUpgrade.blocker(prime, p), "already +10")
	eq(PrimeUpgrade.effect_texts(Enums.WeaponType.BLUNT).size(), 3)


func test_prime_effect_cadence() -> void:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.cindrel())
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	check(pc.equip_weapon(prime), "equip the Prime")
	var fires := []
	for i in 8:
		fires.append(pc._prime_tick())
	eq(fires, [0, 0, 0, 0, 0, 0, 0, 0], "+0: no effect yet")
	prime.prime_level = 3
	fires.clear()
	for i in 8:
		fires.append(pc._prime_tick())
	eq(fires, [0, 0, 0, 1, 0, 0, 0, 1], "+3: every 4th attack")
	prime.prime_level = 10
	fires.clear()
	for i in 4:
		fires.append(pc._prime_tick())
	eq(fires[3], 3, "+10: the big version")
	pc.free()
