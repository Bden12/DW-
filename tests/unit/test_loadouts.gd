extends TestCase
## Step 382: three loadouts of weapon, armor, relics and spells; what is skipped, and the save round trip.


func _pc() -> PlayerController:
	var pc := PlayerController.new()
	own(pc)
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _add_weapon(pc: PlayerController, fam: String, grade: Enums.Grade = Enums.Grade.ALPHA) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon(fam, grade), Enums.Rarity.COMMON, 1)
	pc.progress.inventory.add_gear(g)
	return g


func _add_armor(pc: PlayerController, fam: String) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(fam), Enums.Rarity.COMMON, 1)
	pc.progress.inventory.add_gear(g)
	return g


func test_save_and_wear() -> void:
	var pc := _pc()
	var p := pc.progress
	var start := pc.weapon_item
	var core := _add_armor(pc, "Bark Plate")
	var other := _add_weapon(pc, "Twinblades")
	pc.toggle_armor(core)
	Loadouts.store(pc, 0)
	check(Loadouts.is_worn(pc, 0), "just saved")
	pc.equip_weapon(other)
	pc.toggle_armor(core)
	check(not Loadouts.is_worn(pc, 0), "not Loadouts.is_worn(pc, 0)")
	eq(Loadouts.apply(pc, 0), [] as Array[String])
	check(pc.weapon_item == start and p.equipment.core == core, "weapon and core are back")
	check(Loadouts.is_worn(pc, 0), "Loadouts.is_worn(pc, 0)")


func test_an_empty_slot_takes_off_what_is_worn() -> void:
	var pc := _pc()
	Loadouts.store(pc, 1)
	var core := _add_armor(pc, "Bark Plate")
	pc.toggle_armor(core)
	Loadouts.apply(pc, 1)
	check(pc.progress.equipment.core == null, "saved with no core")


func test_a_gone_piece_is_named_and_the_rest_applies() -> void:
	var pc := _pc()
	var core := _add_armor(pc, "Bark Plate")
	var board := _add_armor(pc, "Scout Board")
	pc.toggle_armor(core)
	pc.toggle_armor(board)
	Loadouts.store(pc, 0)
	pc.toggle_armor(core)
	pc.toggle_armor(board)
	pc.progress.inventory.remove_gear(core)
	var skipped := Loadouts.apply(pc, 0)
	eq(skipped, ["%s (gone)" % core.full_name()] as Array[String])
	check(pc.progress.equipment.board == board, "the board still goes on")
	check(pc.progress.equipment.core == null, "pc.progress.equipment.core == null")


func test_an_unusable_piece_keeps_what_is_worn() -> void:
	var pc := _pc()
	var high := _add_weapon(pc, "Greatblade", Enums.Grade.ZETA)
	var start := pc.weapon_item
	Loadouts.store(pc, 0)
	pc.progress.loadouts[0].gear[0] = high
	pc.progress.loadouts[0].names[0] = high.full_name()
	var skipped := Loadouts.apply(pc, 0)
	eq(skipped.size(), 1)
	check(skipped[0].contains("needs"), skipped[0])
	check(pc.weapon_item == start, "pc.weapon_item == start")


func test_a_relic_that_does_not_fit_is_skipped() -> void:
	var pc := _pc()
	Loadouts.store(pc, 0)
	var wrong: RelicDef = null
	for r in RelicDef.owned_list(SliceContent.relics(), pc.progress):
		if r.slot == 1 and not r.active_for(pc.weapon):
			wrong = r
	check(wrong != null, "a starter relic of another weapon type")
	pc.progress.loadouts[0].relic = wrong.id
	var skipped := Loadouts.apply(pc, 0)
	eq(skipped.size(), 1)
	check(skipped[0].contains("doesn't fit"), skipped[0])
	check(pc.relic == null or pc.relic.id != wrong.id, "pc.relic == null or pc.relic.id != wrong.id")


func test_a_gear_granted_spell_comes_with_its_gear() -> void:
	var pc := _pc()
	var board := _add_armor(pc, "Sage Board")
	board.spell = &"purge"
	pc.toggle_armor(board)
	check(pc.pick_spell(0, &"purge"), "pc.pick_spell(0, &'purge')")
	Loadouts.store(pc, 0)
	pc.toggle_armor(board)
	check(pc.caster.slots[0].id != &"purge", "pc.caster.slots[0].id != &'purge'")
	eq(Loadouts.apply(pc, 0), [] as Array[String])
	eq(pc.caster.slots[0].id, &"purge", "the board goes on before the spell is picked")
	pc.toggle_armor(board)
	pc.progress.inventory.remove_gear(board)
	var skipped := Loadouts.apply(pc, 0)
	eq(skipped.size(), 2, "the board and its spell: %s" % str(skipped))


func test_save_round_trip_keeps_loadouts_and_names_a_gone_piece() -> void:
	var pc := _pc()
	var p := pc.progress
	var core := _add_armor(pc, "Bark Plate")
	var board := _add_armor(pc, "Scout Board")
	pc.toggle_armor(core)
	pc.toggle_armor(board)
	Loadouts.store(pc, 2)
	pc.toggle_armor(board)
	p.inventory.remove_gear(board)
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	check(back.loadouts[0] == null and back.loadouts[1] == null, "back.loadouts[0] == null and back.loadouts[1] == null")
	var lo: Dictionary = back.loadouts[2]
	check(lo.gear[1] == back.equipment.core and lo.gear[1] != null, "the core is the same bag item")
	check(lo.gear[2] == null, "lo.gear[2] == null")
	eq(lo.names[2], board.full_name(), "the gone board keeps its name")
	eq(lo.spells, p.loadouts[2].spells)
	eq(lo.relic, p.loadouts[2].relic)
	var again := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(back))))
	eq(again.loadouts[2].names, lo.names)


func test_an_old_save_has_no_loadouts() -> void:
	var d := SaveService.to_dict(_pc().progress)
	d.erase("loadouts")
	eq(SaveService.from_dict(d).loadouts, [null, null, null])


func test_pieces_in_a_loadout_are_tagged_and_left_out_of_the_spares() -> void:
	var pc := _pc()
	var p := pc.progress
	var spare := _add_weapon(pc, "Twinblades")
	eq(Loadouts.badge(p, spare), "")
	eq(Loadouts.note(p, spare), "")
	var start := pc.weapon_item
	pc.equip_weapon(spare)
	Loadouts.store(pc, 0)
	Loadouts.store(pc, 2)
	pc.equip_weapon(start)
	eq(Loadouts.badge(p, spare), "LOADOUT 1+3")
	eq(Loadouts.note(p, spare), "It is in loadouts 1 and 3.")
	start.prime = true
	var junk := GearItem.of_weapon(SliceContent.weapon("Mace"))
	p.inventory.add_gear(junk)
	var left := PrimeUpgrade.spares(p)
	check(left.has(junk) and not left.has(spare) and not left.has(start), "the Forge marks plain spares only, never a loadout's piece or a Prime")


func test_the_card_shows_the_change_against_what_you_wear() -> void:
	var pc := _pc()
	var core := _add_armor(pc, "Bark Plate")
	pc.toggle_armor(core)
	Loadouts.store(pc, 0)
	pc.toggle_armor(core)
	var card := GameMenus._loadout_card(pc, 0)
	check(card.compare.DEF > 0.0, "the saved core adds DEF: %s" % str(card.compare))
	check("\n".join(card.sections[0].lines).contains(core.full_name()), "the card lists the core")
