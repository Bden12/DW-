extends TestCase
## Step 542 (docs/PLAN-new-forms.md row A4): Ashveil can be chosen, and players can find the staff and the wand that lead to it.

const CAST := Enums.WeaponType.CAST


func _caster(cast := 0.0) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 15
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	p.tech.values[CAST] = cast
	return p


func _player(p: PlayerProgress) -> PlayerController:
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	return pc


func test_cast_tech_opens_ashveil_and_it_closes_the_others() -> void:
	var evos := SliceContent.evolutions()
	var p := _caster(149.0)
	var pc := _player(p)
	eq(evos[3].to_form, &"ashveil")
	check(not pc.evolve(evos[3], evos), "149 is not enough")
	p.tech.values[CAST] = 150.0
	check(pc.evolve(evos[3], evos), "150 Cast is")
	eq(pc.form.id, &"ashveil")
	eq(pc.caster.slots.map(func(s): return s.id), [&"ember_bolt", &"inferno_pillar"], "its new spell is in hand")
	for id in [&"pyrefang", &"magmaul", &"flarelock"]:
		check(p.locked_forms.has(id), "%s is closed" % id)
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(back.form_id, &"ashveil", "a save keeps the form")
	eq(back.locked_forms.size(), 3, "and what it closed")


func test_the_shrine_says_how_to_get_there() -> void:
	var pc := _player(_caster(96.0))
	var all := SliceContent.evolutions()
	var row: Dictionary = GameMenus._evolution_page(null, pc, all).filter(func(r): return r.text == "Ashveil")[0]
	eq(row.tag, "2 / 3")
	check(String(row.desc).contains("staff or a wand"), "spells alone barely train Cast, so it says what does: %s" % row.desc)
	var page := GameMenus._evolution_form_page(null, pc, all, all[3], SliceContent.ashveil())
	check(String(page[0].desc).contains("Pyrefang, Magmaul and Flarelock will be closed for good."), "and what the choice closes")


## Cindrel must be able to hold one long before Lv 15.
func test_a_new_cindrel_can_buy_and_swing_both() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	var pc := _player(p)
	for fam in ["Staff", "Wand"]:
		var e: Dictionary = Shop.arms_dealer().entries.filter(func(x): return x.name.contains(fam))[0]
		var g: GearItem = e.make.call()
		p.inventory.add_gear(g)
		check(pc.equip_weapon(g), "%s at Lv 1, for %d gold" % [fam, e.price])


## The bot's `--build ashveil_*`: an Ashveil with a blade would measure nothing.
func test_its_presets_hold_a_staff() -> void:
	var p := _caster(0.0)
	p.form_id = &"ashveil"
	var pc := _player(p)
	BuildPresets.apply_progress(p, &"ashveil_caster")
	BuildPresets.apply_gear(pc, &"ashveil_caster")
	eq(pc.weapon.family, "Staff")
	eq(pc.relic.id, &"kindled_rim")
	check(p.equipment.weapon.chip_count() > 0, "with its chips in")
	var wand := GearItem.of_weapon(SliceContent.weapon("Wand"))
	p.inventory.add_gear(wand)
	pc.equip_weapon(wand)
	BuildPresets.apply_gear(pc, &"ashveil_caster")
	eq(pc.weapon.family, "Wand", "a wand in hand stays there")
