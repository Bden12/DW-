extends TestCase
## Playtest: "I tried launching the compendium and my game crashed." Opens the Compendium the way the
## title screen and the pause menu do, with a late-game save (every kind met and beaten, every hazard met,
## every dungeon cleared on every mode, gear of every family at every rarity), and shows every page.

const SAVE := "user://test_compendium_late.json"


func _late_game() -> PlayerProgress:
	var p := SaveService.load_progress("res://tests/fixtures/gloamfen_entry.json")
	if p == null:
		p = Compendium.sample_progress()
	p.level = 60
	p.mode = Enums.Mode.NIGHTMARE
	for k in CompendiumPages.all_kinds():
		Records.mark_met(p, k)
		p.add_kill(Goals.kill_key(k))
	for b in SliceContent.BOSSES:
		Records.mark_met(p, b)
		p.add_kill(Goals.kill_key(b))
	for h in FloorHazard.Kind.values():
		Records.mark_hazard(p, int(h))
	Records.mark_hazard(p, Records.LASER_MET)
	for id in ["drowned_spire", "gloamfen_cistern", "blightroot_hollow"]:
		p.record_clear(StringName(id), 600.0, Enums.Mode.NIGHTMARE)
	for f in SliceContent.FAMILIES:
		for r in Enums.Rarity.values():
			p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon(f), r, 3))
	for f in SliceContent.ARMOR_FAMILIES:
		for r in Enums.Rarity.values():
			p.inventory.add_gear(GearItem.of_armor(SliceContent.armor(f), r, 3))
	return p


func _walk(menu: MenuScreen, label: String) -> void:
	var root: Array = menu._stack[-1].build.call()
	check(root.size() >= 11, label + ": root rows")
	for row in root:
		if row.get("header", false):
			continue
		check(row.has("action"), label + ": row has an action")
		row.action.call()
		var n: int = menu._entries.size()
		check(n > 0, "%s / %s has entries" % [label, row.text])
		for i in n:
			if menu._entries[i].get("header", false):
				continue
			menu._show_detail(i)
			var bb: String = menu._detail.text
			check(bb != "", "%s / %s / %d has a body" % [label, row.text, i])
		menu.back()


func test_every_page_opens_from_the_title_with_a_late_game_save() -> void:
	var p := _late_game()
	check(SaveService.save(p, SAVE), "late-game save written")
	var loaded := Compendium.progress_for_title(SAVE)
	check(loaded != null, "loaded")
	var menu := MenuScreen.new()
	tree.root.add_child(menu)
	Compendium.open_alone(menu, loaded)
	_walk(menu, "title")
	menu.close()
	menu.free()
	SaveService.erase(SAVE)


func test_every_page_opens_from_the_pause_menu_with_a_late_game_save() -> void:
	var p := _late_game()
	var menu := MenuScreen.new()
	tree.root.add_child(menu)
	Compendium.push(menu, p)
	_walk(menu, "pause")
	menu.close()
	menu.free()


func test_hazard_pages_cover_every_kind_and_the_hp_example_formats() -> void:
	var p := _late_game()
	var c := Compendium.context(p)
	var rows := CompendiumPages.hazard_entries(c)
	eq(rows.size(), FloorHazard.Kind.size() + 1, "one page per hazard kind and one for the lasers, no unknown row")
	for k in FloorHazard.Kind.values():
		check(CompendiumPages.HAZARD_ICONS.has(k), "icon for hazard %d" % k)
	check(Compendium.stat_example("HP", c).contains("from gear and passive trees"), "HP example formats (a bare % broke it)")
