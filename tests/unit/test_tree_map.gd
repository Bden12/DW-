extends TestCase
## Step 255 (plan row T4, GDD 16): the passive tree's radial map page. Runs on every tree PassiveTrees
## builds, so a new layout (T3's web) is checked the day it lands.

const VIEW := Vector2(640, 600)   ## about the map's room on the 1600x900 menu (wide page, no hero column)


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = 1000
	return p


func _player(p: PlayerProgress) -> PlayerController:
	var player := PlayerController.new()
	own(player)
	player.progress = p
	player.form = SliceContent.form(&"cindrel")
	return player


func _trees() -> Array:
	return [PassiveTrees.for_form(&"cindrel"), PassiveTrees.for_form(&"pyrefang"), PassiveTrees.for_form(&"magmaul")]


func test_every_node_fits_the_map_and_none_overlap() -> void:
	var menu := MenuScreen.new()
	var player := _player(_p())
	for tree in _trees():
		var es := GameMenus._tree_map_entries(menu, player, tree)
		var pts := TreeMap.layout(es, VIEW)
		for i in es.size():
			var r: float = TreeMap.node_radius(es[i]) if es[i].map_kind != TreeMap.BUTTON else 0.0
			check(Rect2(Vector2.ZERO, VIEW).grow(-r).has_point(pts[i]), "%s: %s inside the view" % [tree.display_name, es[i].text])
		for i in es.size():
			for j in range(i + 1, es.size()):
				if es[i].map_kind == TreeMap.BUTTON or es[j].map_kind == TreeMap.BUTTON:
					continue
				var gap: float = pts[i].distance_to(pts[j]) - TreeMap.node_radius(es[i]) - TreeMap.node_radius(es[j])
				check(gap >= 2.0, "%s: %s and %s don't overlap (gap %.1f)" % [tree.display_name, es[i].map_name, es[j].map_name, gap])
	player.free()
	menu.free()


func test_four_directions_reach_every_node_and_button() -> void:
	var menu := MenuScreen.new()
	var player := _player(_p())
	for tree in _trees():
		var es := GameMenus._tree_map_entries(menu, player, tree)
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
