extends "res://tests/test_case.gd"
## Step 692: the Compendium's own layout (CompendiumBook) and its model beside the list (CompendiumStage).


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	m.pauses_tree = false
	return m


func _progress() -> PlayerProgress:
	var p := Compendium.sample_progress()
	Records.mark_met(p, "Gristlehop")
	Records.mark_met(p, "Spire Leviathan")
	return p


func test_only_a_viewable_kind_gets_a_model() -> void:
	var rows := Compendium.section_entries("enemies", Compendium.context(_progress()))
	for e in rows:
		if e.text == "Gristlehop":
			eq(e.get("stage", ""), "Gristlehop", "met: its model")
		else:
			eq(e.get("stage", ""), "", "%s has no model (an overview, the unmet, a boss not beaten)" % e.text)


func test_book_layout_comes_and_goes() -> void:
	var m := _menu()
	Compendium.open_alone(m, _progress())
	check(m._book != null and m._book.tabs.visible, "the book's layout, with tabs")
	eq(m._book.tabs.count(), CompendiumBook.TABS.size(), "a pill a tab")
	eq(m._panel.custom_minimum_size, MenuScreen.FULL_RECT.size, "the full screen")
	m._book.go(5)
	eq(m._title.text, "Enemies", "the Enemies tab opens the enemies")
	eq(m._book.tabs.current, 5, "and shows as open")
	m._book.go(3)
	eq(m._title.text, "Compendium", "another tab is back on the front page")
	eq(m._book.tabs.current, 3, "on Gear's first row")
	m.close()
	check(m._book == null, "closing gives the plain menu back")
	m.open("Bag", func(): return [{"text": "a"}])
	eq(m._panel.custom_minimum_size, MenuScreen.PANEL_RECT.size, "at its own size")
	m.close()
	m.free()


func test_the_model_beside_the_list_takes_no_keys() -> void:
	var v := BestiaryView.new("Gristlehop", true)
	tree.root.add_child(v)
	var yaw := v.yaw
	var zoom := v.zoom
	Input.action_press("ui_up")
	Input.action_press("ui_left")
	v._taken = true   # no idle turn, so only a key could move it
	v._process(0.5)
	Input.action_release("ui_up")
	Input.action_release("ui_left")
	eq(v.zoom, zoom, "up and down are the list's")
	eq(v.yaw, yaw, "so are left and right")
	v.free()


func test_two_columns_only_for_long_words() -> void:
	var words := CompendiumBB.h("A") + CompendiumBB.p("x ".repeat(200)) + CompendiumBB.h("B") + CompendiumBB.p("y ".repeat(200))
	var two := CompendiumBook.columns(words)
	check(two.begins_with("[table=3]") and two.contains("x x") and two.contains("y y"), "a long page of words is split")
	eq(CompendiumBook.columns("short"), "short", "a short one is not")
	var table := words + CompendiumBB.table(["A"], [["b"]])
	eq(CompendiumBook.columns(table), table, "nor one with a table")
