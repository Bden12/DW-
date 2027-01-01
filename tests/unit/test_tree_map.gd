extends TestCase
## Step 255 (plan row T4, GDD 16): the passive tree's radial map page. Runs on every tree PassiveTrees
## builds, so a new layout (T3's web) is checked the day it lands.

const VIEW := TreeMap.VIEW


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = 2000
	return p


func _player(p: PlayerProgress) -> PlayerController:
	var player := PlayerController.new()
	own(player)
	player.progress = p
	player.form = SliceContent.form(&"cindrel")
	return player


func _trees() -> Array:
	return TreeLook.DATA.keys().map(func(id): return PassiveTrees.for_form(id))


func _entries_of(menu: MenuScreen, player: PlayerController, tree: PassiveTree) -> Array:
	return ElementTreesPage.map_entries(menu, player, tree) if tree is ElementTree else GameMenus._tree_map_entries(menu, player, tree)


func test_every_node_fits_the_map_and_none_overlap() -> void:
	var menu := MenuScreen.new()
	var player := _player(_p())
	for tree in _trees():
		var es := _entries_of(menu, player, tree)
		var pts := TreeMap.layout(es, VIEW)
		for i in es.size():
			var r: float = TreeMap.node_radius(es[i]) if es[i].map_kind != TreeMap.BUTTON else 0.0
			check(Rect2(Vector2.ZERO, VIEW).grow(-r).has_point(pts[i]), "%s: %s inside the view" % [tree.display_name, es[i].text])
		for i in es.size():
			for j in range(i + 1, es.size()):
				if es[i].map_kind == TreeMap.BUTTON or es[j].map_kind == TreeMap.BUTTON:
					continue
				var gap: float = pts[i].distance_to(pts[j]) - TreeMap.node_radius(es[i]) - TreeMap.node_radius(es[j])
				check(gap >= 8.0, "%s: %s and %s don't overlap (gap %.1f)" % [tree.display_name, es[i].map_name, es[j].map_name, gap])
	player.free()
	menu.free()


func test_four_directions_reach_every_node_and_button() -> void:
	var menu := MenuScreen.new()
	var player := _player(_p())
	for tree in _trees():
		var es := _entries_of(menu, player, tree)
		var pts := TreeMap.layout(es, VIEW)
		var seen := {0: true}
		var todo := [0]
		while not todo.is_empty():
			var at: int = todo.pop_back()
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var to := TreeMap.step(pts, at, d)
				if to >= 0 and not seen.has(to):
					seen[to] = true
					todo.append(to)
		eq(seen.size(), es.size(), "%s: every entry reachable with the d-pad" % tree.display_name)
		eq(es[0].map_kind, PassiveTree.START, "the map opens on the start")
	player.free()
	menu.free()


func test_map_states_match_the_list() -> void:
	var p := _p()
	var menu := MenuScreen.new()
	var player := _player(p)
	var tree: PassiveTree = PassiveTrees.for_form(&"cindrel")
	var es := GameMenus._tree_map_entries(menu, player, tree)
	check(es.any(func(e): return e.get("map_state", "") == TreeMap.BUY), "nodes next to the start can be bought")
	check(es.any(func(e): return e.get("map_state", "") == TreeMap.LOCKED), "far nodes are shut")
	check(es.any(func(e): return e.text == "Respec"), "Respec under the map")
	check(es.any(func(e): return e.text == "List view"), "the list view stays reachable")
	var buy: Dictionary = es.filter(func(e): return e.get("map_state", "") == TreeMap.BUY)[0]
	check(not buy.disabled, "a buyable node can be selected")
	p.shards_banked = 0
	var poor := GameMenus._tree_map_entries(menu, player, tree)
	check(poor.any(func(e): return e.get("map_state", "") == TreeMap.POOR), "short of shards is its own state")
	player.free()
	menu.free()


func test_page_opens_buys_and_ask_returns_to_the_map() -> void:
	var p := _p()
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var player := _player(p)
	(Engine.get_main_loop() as SceneTree).root.add_child(player)
	var tree: PassiveTree = PassiveTrees.for_form(&"cindrel")
	menu.open("Shardkeeper", func(): return [{"text": "x", "desc": ""}])
	GameMenus.push_tree_map(menu, player, tree)
	check(menu._view is TreeMap, "the map is showing")
	check(not menu._scroll.visible, "in place of the list")
	var map: TreeMap = menu._view
	var i := -1
	for k in map.entries.size():
		if map.entries[k].get("map_state", "") == TreeMap.BUY:
			i = k
			break
	map.move_to(i)
	var id: StringName = map.entries[i].map_id
	map.chosen.emit(i)
	check(tree.is_owned(p, id), "choosing a buyable node buys it")
	check(menu._view is TreeMap and menu._view.focus == i, "the map is rebuilt with the cursor kept")
	# Respec asks first; No returns to the map on the same entry.
	var r := -1
	for k in menu._view.entries.size():
		if menu._view.entries[k].text == "Respec":
			r = k
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	menu.refresh()
	menu._view.move_to(r)
	var e: Dictionary = menu._view.entries[r]
	check(not e.disabled, "a stone in hand and nodes owned: respec is open")
	if not e.disabled:
		menu._view.chosen.emit(r)
		check(menu.is_asking(), "respec asks first")
		menu._entries[1].action.call()
		check(menu._view is TreeMap, "No goes back to the map")
		eq(menu._view.focus, r, "on the row it came from")
	# The list view still opens from the map, and Back returns to the map.
	var lv := -1
	for k in menu._view.entries.size():
		if menu._view.entries[k].text == "List view":
			lv = k
	menu._view.move_to(lv)
	menu._view.chosen.emit(lv)
	check(menu._view == null and menu._scroll.visible, "the list view is a plain list")
	menu.back()
	check(menu._view is TreeMap, "Back returns to the map")
	eq(menu._view.focus, lv, "with the cursor on List view")
	menu.close()
	menu.get_parent().remove_child(menu)
	menu.free()
	player.get_parent().remove_child(player)
	player.free()


func test_shut_either_or_partner_offers_a_swap() -> void:
	var p := _p()
	var menu := MenuScreen.new()
	var player := _player(p)
	for tree in _trees():
		if tree is ElementTree:
			continue
		for id in tree.nodes:
			if tree.hub_partners(id).is_empty():
				continue
			p.shards_banked = 5000
			if not tree.buy(p, id):
				continue
			var other: StringName = tree.hub_partners(id)[0]
			var e := GameMenus._node_entry(menu, player, tree, other)
			eq(e.map_state, TreeMap.SWAP, "%s: the partner shows the swap mark" % tree.display_name)
			check(String(e.tag).ends_with("gold"), "and its price in gold, in words")
			player.free()
			menu.free()
			return
	player.free()
	menu.free()


## M1 (playtest 3): every node you can buy or are short of shards for shows its price on the map and on
## the card; short of shards says so in words (and the map draws a padlock).
func test_cost_shown_on_buyable_nodes() -> void:
	var menu := MenuScreen.new()
	own(menu)
	var p := _p()
	var tree: PassiveTree = _trees()[0]
	var rich := GameMenus._tree_map_entries(menu, _player(p), tree)
	var seen_buy := false
	for e in rich:
		if e.get("map_state", "") == TreeMap.BUY:
			seen_buy = true
			check(e.map_cost != "" and e.has("buy") and e.buy.ok, "buyable node shows its cost")
			check(MenuScreen.buy_block_bb(e.buy).contains(e.buy.cost), "card names the cost")
	check(seen_buy, "the fresh tree has a node to buy")
	p.shards_banked = 0
	var seen_poor := false
	for e in GameMenus._tree_map_entries(menu, _player(p), tree):
		if e.get("map_state", "") == TreeMap.POOR:
			seen_poor = true
			check(e.map_cost != "" and not e.buy.ok, "short node keeps its cost")
			check(MenuScreen.buy_block_bb(e.buy).contains("LOCKED"), "card says locked in words")
	check(seen_poor, "an empty purse leaves nodes short of shards")


## Step 701: every tree the game has is dressed: a plate of its own, a link cut of its own, and an icon that UiIcon knows on every medal.
func test_every_tree_has_its_own_look() -> void:
	var plates := {}
	var cuts := {}
	for id in PassiveTrees.lineage(&"pyrefang") + [&"magmaul", &"flarelock", &"ashveil"] + ElementTrees.ORDER.map(func(el): return ElementTree.form_of(el)):
		check(TreeLook.DATA.has(id), "%s has a look" % id)
		plates[TreeLook.of(id).plate] = true
		cuts[TreeLook.of(id).link] = true
		var tree := PassiveTrees.for_form(id)
		for n in tree.nodes.values():
			if n.kind != PassiveTree.START:
				var g := TreeLook.glyph(n)
				check(g in UiIcon.KINDS or g.begins_with("tree_el_"), "%s: %s's icon %s is drawn" % [id, n.name, g])
	eq(plates.size(), TreeLook.DATA.size(), "no two plates alike")
	eq(cuts.size(), TreeLook.DATA.size(), "nor two ways to cut a link")


## The map outlives a buy, so the node is seen to fill; the figures in its column follow.
func test_a_buy_fills_on_the_same_map() -> void:
	var p := _p()
	p.shards_banked = 20000
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var player := _player(p)
	(Engine.get_main_loop() as SceneTree).root.add_child(player)
	menu.open("Shardkeeper", func(): return [{"text": "x", "desc": ""}])
	for tree in [PassiveTrees.for_form(&"cindrel"), ElementTrees.tree(Enums.Element.FIRE)]:
		GameMenus.push_tree_map(menu, player, tree)
		var map := menu._view as TreeMap
		map.size = VIEW
		check(map._fill.is_empty() and map._fact.count.begins_with("0 of"), "nothing owned, nothing filling")
		var i := -1
		for k in map.entries.size():
			if i < 0 and map.entries[k].get("map_state", "") == TreeMap.BUY:
				i = k
		map.move_to(i)
		map.chosen.emit(i)
		check(menu._view == map, "%s: the same map goes on" % tree.display_name)
		eq(map._fill.get("i", -1), i, "the node just bought fills")
		check(map._fact.count.begins_with("1 of"), "the column counts it")
		map._process(1.0)
		check(map._fill.is_empty(), "and then it is simply owned")
		eq(map.accept_text, "Give up", "the footer says what select would do now")
		map.chosen.emit(i)   # the same button again
		check(menu.is_asking(), "%s: giving up asks first" % tree.display_name)
		eq(menu._focused_index(), 1, "on the safe answer, so a double press keeps it")
		menu._entries[1].action.call()
		check(tree.is_owned(p, menu._view.entries[i].map_id), "No: still yours")
		menu.back()
	check(menu._view == null, "Back: the page before")
	menu.close()
	menu.get_parent().remove_child(menu)
	menu.free()
	player.get_parent().remove_child(player)
	player.free()


func test_the_column_says_what_a_keystone_waits_for() -> void:
	var p := _p()
	var tree: PassiveTree = PassiveTrees.for_form(&"cindrel")
	var f := GameMenus.tree_facts(p, tree)
	eq(f.gate.size(), 2, "shards here and an Ordeal")
	eq(f.have[0][1], "2,000")
	eq(f.next.map(func(n): return n[0]), [PassiveTree.SMALL, PassiveTree.NOTABLE, PassiveTree.KEY])
	p.keystones_kept = true
	p.tree_nodes[&"cindrel"] = {&"ember_a": tree.ring_spend}
	check(GameMenus.tree_facts(p, tree).gate.is_empty(), "met: it is gone")
	check(GameMenus.tree_facts(p, tree, true).have.is_empty() and GameMenus.tree_facts(p, tree, true).note != "", "the pause menu's look says where to buy")
	p.tree_nodes[&"cindrel"][&"key_0"] = 3000
	check(not GameMenus.tree_facts(p, tree).next.any(func(n): return n[0] == PassiveTree.KEY), "one keystone: no price for a second")
	p.tree_nodes[&"el_fire"] = {}
	for id in ElementTrees.tree(Enums.Element.FIRE).nodes:
		p.tree_nodes[&"el_fire"][id] = 600
	check(GameMenus.tree_facts(p, ElementTrees.tree(Enums.Element.FIRE)).complete, "all of it owned: nothing left to buy")
	eq(GameMenus.tree_facts(p, ElementTrees.tree(Enums.Element.WATER)).next.size(), 2, "a second tree prices its first tier only")
	check(GameMenus.tree_facts(p, ElementTrees.tree(Enums.Element.WATER)).second, "a second element tree knows it is one")


## With Largest text the column's parts still stand clear of each other, and the tree of the column.
func test_bigger_text_keeps_the_column_clear() -> void:
	GameSettings.ensure_loaded()
	var was: int = GameSettings.values["text_size"]
	GameSettings.values["text_size"] = GameSettings.TEXT_SCALES.size() - 1
	var menu := MenuScreen.new()
	var player := _player(_p())
	for tree in _trees():
		var map := TreeMap.new(_entries_of(menu, player, tree), 0, tree.form_id)
		map.size = VIEW
		map._layout()
		for i in map.entries.size():
			if map.entries[i].map_kind != TreeMap.BUTTON:
				check(map._points[i].x - TreeMap.node_radius(map.entries[i]) > TreeMap.rail_width(), "%s: %s clear of the column" % [tree.display_name, map.entries[i].text])
		check(map.legend_top() > 330.0, "%s: the legend leaves room for the figures (%.0f)" % [tree.display_name, map.legend_top()])
		map.free()
	GameSettings.values["text_size"] = was
	player.free()
	menu.free()
