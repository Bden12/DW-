extends TestCase
## Step 377 (UI polish U5): found gear is NEW until its row has been highlighted once.


func _w() -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon("Spear"))


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _done(m: MenuScreen) -> void:
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func test_found_gear_is_new_and_bought_gear_is_not() -> void:
	var inv := Inventory.new()
	var found := _w()
	var bought := _w()
	check(inv.add_loot(found), "goes in")
	inv.add_gear(bought)
	check(found.is_new, "a drop is new")
	check(not bought.is_new, "a buy or a craft is not")
	eq(Inventory.new_count(inv.gear), 1)


func test_highlighting_clears_it_and_the_badge_waits_for_the_cursor() -> void:
	var a := _w()
	var b := _w()
	a.is_new = true
	b.is_new = true
	var m := _menu()
	m.open("Bag", func(): return [a, b].map(func(g): return {"text": "piece", "desc": "", "new_of": g}))
	check(not a.is_new, "the row under the cursor is seen")
	check(b.is_new, "opening the page clears nothing else")
	var first: Control = m._list.get_child(0)
	var badge := first.get_meta("new_badge") as Control
	check(badge.visible, "still badged while the cursor is on it")
	m.refresh()
	check(m._list.get_child(0).has_meta("new_badge"), "a rebuild keeps it")
	var rows := m._list.get_children()
	m._show_detail(1)
	check(not b.is_new, "seen")
	check(not (m._list.get_child(0).get_meta("new_badge") as Control).visible, "gone once the cursor moves off")
	check((m._list.get_child(1).get_meta("new_badge") as Control).visible, "the new row under the cursor is badged")
	eq(m._list.get_children(), rows, "nothing was rebuilt")
	_done(m)


func test_save_round_trip_and_old_saves() -> void:
	var p := PlayerProgress.new()
	var g := _w()
	p.inventory.add_loot(g)
	var d := SaveService.to_dict(p)
	var back := SaveService.from_dict(d)
	check(back.inventory.gear[0].is_new, "still new after loading")
	d.gear[0].erase("new")
	var old := SaveService.from_dict(d)
	check(not old.inventory.gear[0].is_new, "an older save's gear is not new")


func test_the_pause_menu_counts_new_gear() -> void:
	eq(GameMenus.new_tag([], "7 / 60"), "7 / 60")
	var g := _w()
	g.is_new = true
	eq(GameMenus.new_tag([g, _w()], "7 / 60"), "1 NEW  ·  7 / 60")
