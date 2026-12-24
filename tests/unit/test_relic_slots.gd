extends TestCase
## Step 153 (Builds B5, GDD 22): relics chosen by hand in two slots. Slot 1 is type-locked and remembered per
## weapon; slot 2 is universal, written as BuildEvents rules, and opens after the first Spire Leviathan clear.


func _pc(p: PlayerProgress = null) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(p if p != null else PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _relic(id: StringName) -> RelicDef:
	for r in SliceContent.relics():
		if r.id == id:
			return r
	return null


func _clear_leviathan(p: PlayerProgress) -> void:
	p.add_kill(&"spire_leviathan", 1)


func test_each_type_has_three_or_four_slot_one_relics_and_no_tiers() -> void:
	var count := {}
	for r in SliceContent.relics():
		if r.slot == 1:
			count[r.weapon_type] = int(count.get(r.weapon_type, 0)) + 1
	for t in [Enums.WeaponType.SLASH, Enums.WeaponType.BLUNT, Enums.WeaponType.SHOT, Enums.WeaponType.PIERCE,
			Enums.WeaponType.CRUSH, Enums.WeaponType.BLAST, Enums.WeaponType.FORCE]:
		var n := int(count.get(t, 0))
		check(n >= 3 and n <= 4, "%s has %d slot-1 relics (want 3-4)" % [Enums.WEAPON_TYPE_NAMES[t], n])
	check(not count.has(Enums.WeaponType.CAST), "no slot-1 relic for Cast on show until its weapons are (test_cast_pieces)")


func test_slot_two_relics_are_valid_rules_and_include_the_cast_pair() -> void:
	var uni := RelicDef.universal(SliceContent.relics())
	check(uni.size() >= 6, "about six universal relics (%d)" % uni.size())
	for r in uni:
		check(not r.rules().is_empty(), "%s has a rule" % r.display_name)
		for rule in r.rules():
			check(BuildEvents.ALL.has(rule.trigger), "%s: a real trigger" % r.display_name)
			check(rule.effect.has("kind"), "%s: an effect" % r.display_name)
			eq(rule.source, &"relic2")
	check(_relic(&"hex_echo").slot == 2 and _relic(&"hunters_lens").slot == 2, "Hex Echo and Hunter's Lens are universal")
	check(_relic(&"hunters_lens").rules().size() == 2, "the Lens bites on weapon hits and spell hits")


func test_each_weapon_remembers_its_slot_one_relic() -> void:
	var kit := PlayerProgress.new()
	SliceContent.starter_kit(kit)
	var pc := _pc(kit)
	var starter := pc.weapon_item
	check(pc.relic != null, "the starter kit's relic is kept")
	var b := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	pc.progress.inventory.add_gear(b)
	var spear := GearItem.of_weapon(SliceContent.weapon("Spear", 0), Enums.Rarity.COMMON)
	pc.progress.inventory.add_gear(spear)
	check(pc.set_relic(_relic(&"wind_seam")), "choose Wind Seam on the first blade")
	check(pc.equip_weapon(b), "draw a second blade")
	eq(pc.relic.id, &"wind_seam", "a blade with no memory keeps the slash relic you wear")
	pc.set_relic(_relic(&"echo_edge"))
	pc.equip_weapon(starter)
	eq(pc.relic.id, &"wind_seam", "the first blade remembers Wind Seam")
	pc.equip_weapon(b)
	eq(pc.relic.id, &"echo_edge", "the second remembers Echo Edge")
	check(pc.equip_weapon(spear), "draw a spear")
	check(pc.relic == null, "no pierce relic chosen yet: the slot is empty, nothing is picked for you")
	check(not pc.set_relic(_relic(&"echo_edge")), "a slash relic cannot go on a spear")
	pc.set_relic(_relic(&"gale_tip"))
	pc.equip_weapon(b)
	pc.equip_weapon(spear)
	eq(pc.relic.id, &"gale_tip", "and the spear remembers its own")
	pc.free()


func test_slot_two_needs_the_first_leviathan_clear() -> void:
	var p := PlayerProgress.new()
	var pc := _pc(p)
	check(not RelicDef.slot2_open(p), "closed on a fresh save")
	check(not pc.set_relic2(_relic(&"bloodtithe")), "cannot equip while locked")
	check(pc.relic2 == null, "slot 2 empty")
	_clear_leviathan(p)
	check(RelicDef.slot2_open(p), "open after the Leviathan dies once")
	check(pc.set_relic2(_relic(&"bloodtithe")), "now it equips")
	check(not pc.set_relic2(_relic(&"echo_edge")), "slot 2 refuses a type-locked relic")
	check(not pc.build.rules.filter(func(r): return r.source == &"relic2").is_empty(), "its rule is on the bus")
	pc.set_relic2(null)
	check(pc.build.rules.filter(func(r): return r.source == &"relic2").is_empty(), "taking it off removes the rule")
	pc.free()


func test_slot_two_rule_fires_for_any_weapon() -> void:
	var p := PlayerProgress.new()
	_clear_leviathan(p)
	var pc := _pc(p)
	pc.refresh_relics()
	pc.set_relic2(_relic(&"parry_ember"))
	pc.build.fire(BuildEvents.PARRY, {})
	check(pc.chip_dmg_t > 0.0 and pc.chip_dmg_v > 0.2, "a parry fires Parry Ember's damage buff")
	pc.free()


func test_hunters_lens_condition_reads_the_enemys_health() -> void:
	var p := PlayerProgress.new()
	var pc := _pc(p)
	var e := Combatant.new()
	e.max_hp = 100.0
	e.hp = 20.0
	var rule: Dictionary = _relic(&"hunters_lens").rules()[0]
	check(pc.build.conditions_hold(rule.conds, {"enemy": e}), "under 25%: holds")
	e.hp = 60.0
	check(not pc.build.conditions_hold(rule.conds, {"enemy": e}), "above: does not")
	e.free()
	pc.free()


func test_save_keeps_slots_and_per_weapon_memory_and_old_saves_default() -> void:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	_clear_leviathan(p)
	p.equipment.relic = _relic(&"wind_seam")
	p.equipment.relic2 = _relic(&"disk_surge")
	p.equipment.weapon.relic_id = &"wind_seam"
	var q := SaveService.from_dict(SaveService.to_dict(p))
	eq(q.equipment.relic.id, &"wind_seam")
	eq(q.equipment.relic2.id, &"disk_surge")
	eq(q.equipment.weapon.relic_id, &"wind_seam", "the weapon's memory loads")
	# An old save has none of the new fields and keeps its single relic in slot 1; the weapon adopts it.
	var d := SaveService.to_dict(p)
	d.equipped.erase("relic2")
	for g in d.gear:
		g.erase("relic")
	var old := SaveService.from_dict(d)
	check(old.equipment.relic2 == null, "no slot-2 relic by default")
	eq(old.equipment.weapon.relic_id, &"", "no memory by default")
	var pc := _pc(old)
	eq(pc.relic.id, &"wind_seam", "the old single relic stays in slot 1")
	eq(pc.weapon_item.relic_id, &"wind_seam", "and the weapon remembers it")
	# An old save that wore a Cast relic moves it to slot 2.
	d.equipped["relic"] = "hex_echo"
	var moved := SaveService.from_dict(d)
	eq(moved.equipment.relic2.id, &"hex_echo")
	check(moved.equipment.relic == null, "slot 1 empty")
	pc.free()
	# Owned reward relics stay owned: owned_by reads the goal, not a save field.
	var r := PlayerProgress.new()
	r.level = 20
	check(_relic(&"hex_echo").owned_by(r), "Hex Echo is still earned at level 20")
