extends TestCase
## A yes / no question asked from an open page returns to that page; it no longer closes the menu.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _done(m: MenuScreen) -> void:
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func _rows(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"text": "row %d" % i, "desc": ""})
	return out


func test_yes_runs_and_returns_to_the_page() -> void:
	var m := _menu()
	m.open("Bag", func(): return _rows(3))
	m.push("Item", func(): return _rows(2))
	var ran := [false]
	m.ask("Remove all chips?", "", "Yes", "No", func(): ran[0] = true)
	check(m.is_asking(), "the question is showing")
	m._entries[0].action.call()
	check(ran[0], "yes ran")
	check(m.visible, "menu still open after yes")
	check(not m.is_asking(), "back to the full page")
	eq(m._stack.size(), 2, "the bag and the item page are still there")
	eq(m._stack[-1].title, "Item")
	_done(m)


func test_no_returns_to_the_page() -> void:
	var m := _menu()
	m.open("Bag", func(): return _rows(3))
	var ran := [false]
	m.ask("Sell it?", "", "Yes", "No", func(): ran[0] = true)
	m._entries[1].action.call()
	check(not ran[0], "no doesn't run yes")
	check(m.visible, "menu still open after no")
	eq(m._stack.size(), 1)
	eq(m._stack[-1].title, "Bag")
	_done(m)


func test_back_out_of_the_question_returns_to_the_page() -> void:
	var m := _menu()
	m.open("Bag", func(): return _rows(3))
	m.ask("Sell it?", "", "Yes", "No", func(): pass)
	m.back()
	check(m.visible and not m.is_asking(), "Esc / B leaves the question, not the menu")
	eq(m._stack.size(), 1)
	_done(m)


func test_a_second_question_from_yes_still_returns() -> void:
	var m := _menu()
	m.open("Bag", func(): return _rows(3))
	m.push("Item", func(): return _rows(2))
	var final := [false]
	m.ask("Dismantle?", "", "Yes", "No", func():
		m.ask("Really?", "", "Yes", "No", func():
			final[0] = true
			m.back()))
	m._entries[0].action.call()
	check(m.is_asking(), "the second question shows")
	m._entries[0].action.call()
	check(final[0], "second yes ran")
	check(m.visible and not m.is_asking(), "menu open on a full page")
	eq(m._stack.size(), 1, "the item page was left, the bag list stays")
	_done(m)


func test_asked_with_no_menu_open_still_closes() -> void:
	var m := _menu()
	var ran := [false]
	m.ask("Enter the Drowned Spire?", "", "Yes", "No", func(): ran[0] = true)
	m._entries[0].action.call()
	check(ran[0], "yes ran")
	check(not m.visible, "a world question closes the menu as before")
	_done(m)
