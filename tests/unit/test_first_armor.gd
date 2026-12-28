extends TestCase
## Step 473 (PLAN-first-ten T5): the first armor, the pausing boxes and the menu's pointer.


func test_one_of_each_so_the_first_box_is_true() -> void:
	var two := FirstArmor.make_pieces()
	eq(two.map(func(g): return g.armor.slot), [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD], "a core and a board")
	var p := PlayerProgress.new()
	for g in two:
		eq(g.rarity, Enums.Rarity.COMMON, "Common")
		eq(Equipment.blocker(g, p), "", "%s can be worn at once" % g.full_name())


func test_boxes_are_two_sentences() -> void:
	for id in FirstArmor.BOXES:
		var b: Array = FirstArmor.BOXES[id]
		check((b[2] as String).count(".") <= 3 and (b[2] as String).length() <= 95, "%s is short (%d)" % [id, b[2].length()])
	check("{Gain}" in FirstArmor.BOXES.gear[2], "the better colour is named as the player sees it")


func test_camp_wears_what_you_carry_and_never_doubles() -> void:
	var p := PlayerProgress.new()
	var two := FirstArmor.make_pieces()
	p.inventory.add_loot(two[0])   # the core picked up, not worn; the board never picked up
	Opening.grant_armor(p)
	check(p.equipment.core == two[0], "the core in the bag goes on")
	check(p.equipment.board != null, "and the missing board is given")
	Opening.grant_armor(p)
	eq(p.inventory.gear.filter(func(g): return not g.is_weapon()).size(), 2, "one of each, however often it runs")


func _armor(p: PlayerProgress) -> FirstArmor:
	var a := FirstArmor.new()
	a._player = PlayerController.new()
	a._player.progress = p
	a.pieces = FirstArmor.make_pieces()
	return a


func test_pointer_leads_to_the_nearest_thing() -> void:
	var p := PlayerProgress.new()
	var a := _armor(p)
	var root := [{"id": "equipment"}, {}, {"id": "compendium"}]
	var worn := [{}, {"id": "core"}, {"id": "board"}]
	eq(a._point(root), {}, "nothing before it starts")
	a.step = FirstArmor.Step.WEAR
	eq(a._point(root).row, 0, "Equipment")
	eq(a._point(worn).row, 1, "then the core's row")
	eq(a._point([{}, {"new_of": a.pieces[0]}]).row, 1, "then the piece itself")
	for g in a.pieces:
		p.inventory.add_loot(g)
	p.equipment.equip(a.pieces[0], p)
	eq(a._point(worn).row, 2, "the board next")
	check(a._point([{"new_of": a.pieces[0]}]).row == -1 and "back" in a._point([{}]).line, "a page without it says to go back")
	p.equipment.equip(a.pieces[1], p)
	eq(a._point(root), {}, "both worn: nothing to point at")
	a.step = FirstArmor.Step.READ
	eq(a._point(root).row, 2, "the Compendium")
	eq(a._point([{"id": "stats"}, {"id": "start"}]).row, 1, "New players")
	a._player.free()
	a.free()


func test_the_real_pages_have_the_rows_it_looks_for() -> void:
	var p := Compendium.sample_progress()
	var ids := Compendium.root(null, p).map(func(e): return e.get("id", "")).filter(func(id): return not id in ["", "search"])   # headings have none
	eq(ids[0], "start", "New players is the first section, right under the search")
	check(CompendiumPages.start_entries({}).all(func(e): return e.get("id", "") == "start_page"), "its pages are known")


func test_a_box_stops_the_game_and_gives_it_back() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	for before in [false, true]:   # over the game, and over a menu that has already stopped it
		tree.paused = before
		var b := TipBox.open(tree.root, "Armor", "core", "A core takes the hits.")
		check(tree.paused, "stopped")
		b.close()
		check(b.is_inside_tree(), "a button still held from the fight doesn't close it")
		b._t = 1.0
		b.close()
		eq(tree.paused, before, "back as it was")
	tree.paused = false


func test_a_page_opens_on_its_first_row() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var m := MenuScreen.new()
	m.pauses_tree = false
	tree.root.add_child(m)
	var rows := func(): return range(6).map(func(i): return {"text": "row %d" % i, "desc": ""})
	m.open("One", rows)
	m._focus_later(m._list.get_child(4))
	m.pointer = func(_e): return {"row": 2, "line": "go"}
	m.push("Two", rows)
	eq(m._card_title.text, "row 0", "not on the row number you came from")
	check(m._list.get_child(2).has_node("Pointed") and not m._list.get_child(1).has_node("Pointed"), "the pointed row is framed")
	eq(m._status.text, "go", "and the foot says so")
	m.pointer = Callable()
	m.refresh()
	check(not m._list.get_child(2).has_node("Pointed") and m._status.text == "", "and it goes when the lesson does")
	m.close()
	m.free()
