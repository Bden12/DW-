extends TestCase
## Step 354 (playtest 4 M1): the pause menu's first page leads to an Equipment page. Back from a page puts the
## cursor on the row you came from, and the trees seen from the pause menu only read (buying is at camp).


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


func test_back_returns_to_the_row_you_came_from() -> void:
	var m := _menu()
	m.open("Menu", func(): return _rows(6))
	m._focus_later(m._list.get_child(4))   # the cursor on row 4, then into its page
	m.push("Equipment", func(): return _rows(9))
	m._focus_later(m._list.get_child(1))   # row 1 there: the old code took this index back up
	m.back()
	eq(m._stack.size(), 1)
	eq(m._card_title.text, "row 4", "the card (and cursor) is on the entry you came from")
	_done(m)


func test_trees_from_the_pause_menu_only_read() -> void:
	var p := PlayerProgress.new()
	p.shards_banked = 5000
	var menu := MenuScreen.new()
	var player := PlayerController.new()
	player.progress = p
	var tree: PassiveTree = PassiveTrees.for_form(&"cindrel")
	var full := GameMenus._tree_map_entries(menu, player, tree)
	var view := GameMenus._view_only(full)
	eq(view.size(), tree.nodes.size(), "every node, no Respec / List view buttons")
	check(view.all(func(r): return r.disabled and not r.has("action") and not r.has("buy")), "nothing buys, refunds or swaps")
	check(view.all(func(r): return String(r.desc).ends_with(GameMenus.TREES_AT_CAMP)), "each card says where to buy")
	check(view.any(func(r): return r.tag != "LOCKED" and r.tag != ""), "prices still read, so you can plan")
	var el := GameMenus._view_only(ElementTreesPage.tree_page(menu, player, ElementTrees.tree(ElementTrees.ORDER[0])))
	check(not el.is_empty() and el.all(func(r): return not r.has("action")), "element trees read too")
	check(not el.any(func(r): return String(r.text).begins_with("Respec")), "no respec row")
	player.free()
	menu.free()
