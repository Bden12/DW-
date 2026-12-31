extends TestCase
## Step 674 (playtest 6 row A, GDD 16): the ascendancy as a picture that fills the screen, for every form.

const FORMS := [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]
const CARD_LEFT := 1236.0


func _player(form: StringName, points := 6) -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = form
	p.old_feat_points = points
	var player := PlayerController.new()
	own(player)
	player.progress = p
	player.form = SliceContent.form(form)
	return player


func _open(form: StringName, points := 6) -> Array:
	var menu := MenuScreen.new()
	var player := _player(form, points)
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(menu)
	root.add_child(player)
	menu.open("Shardkeeper", func(): return [{"text": "x", "desc": ""}])
	AscendancyPage.push_map(menu, player, form)
	return [menu, player]


func _shut(menu: MenuScreen, player: PlayerController) -> void:
	menu.close()
	for n in [menu, player]:
		n.get_parent().remove_child(n)
		n.free()


func _index(entries: Array, text: String) -> int:
	for i in entries.size():
		if entries[i].text == text:
			return i
	return -1


func test_every_form_has_its_own_look() -> void:
	var seen := {}
	for form in FORMS:
		check(AscendancyLook.DATA.has(form), "%s has a look" % form)
		var look := AscendancyLook.of(form)
		for part in ["back", "link", "shape", "accent", "pose"]:
			check(not seen.has("%s/%s" % [part, look[part]]), "%s: its own %s" % [form, part])
			seen["%s/%s" % [part, look[part]]] = true
		for file in [look.back, look.link, look.under]:
			check(AscendancyLook.shader(file) != null, "%s loads" % file)
		for cap in [false, true]:
			var s := AscendancyLook.sound(form, cap)
			check(SfxSynth.SOUNDS.has(s) and SfxSynth.is_baked(s), "%s is a baked sound" % s)
		for act in [look.pose, look.moment]:
			check(not CreatureModel.keys_of(act).is_empty(), "%s is a pose" % act)
		var tree := Ascendancy.tree_for(form)
		for id in tree.nodes:
			check(look.spots.has(id), "%s has a place" % id)
			if tree.nodes[id].kind == PassiveTree.NOTABLE:
				check(look.glyphs.get(id, "") in UiIcon.KINDS, "%s has a real icon" % id)


func test_nodes_fit_and_none_overlap() -> void:
	var menu := MenuScreen.new()
	for form in FORMS:
		var es := AscendancyPage.map_entries(menu, _player(form), form)
		var pts := AscendancyMap.spots(form, es)
		for i in es.size():
			if es[i].map_kind == TreeMap.BUTTON:
				check(Rect2(0, 0, 1600, 840).encloses(Rect2(pts[i] - AscendancyMap.FULL_BUTTON * 0.5, AscendancyMap.FULL_BUTTON)), "%s: %s is on the screen, over the hints" % [form, es[i].text])
				continue
			var r := AscendancyMap.radius_of(es[i])
			check(Rect2(0, 80, CARD_LEFT, 740).grow(-r).has_point(pts[i]), "%s: %s clear of the title, the card and the hints" % [form, es[i].text])
			for j in range(i + 1, es.size()):
				if es[j].map_kind != TreeMap.BUTTON:
					check(pts[i].distance_to(pts[j]) >= r + AscendancyMap.radius_of(es[j]) + 24.0, "%s: %s and %s have room" % [form, es[i].text, es[j].text])
	menu.free()


func test_four_directions_reach_everything() -> void:
	var menu := MenuScreen.new()
	for form in FORMS:
		var es := AscendancyPage.map_entries(menu, _player(form), form)
		eq(es.size(), 13, "start, ten nodes, two buttons")
		var pts := AscendancyMap.spots(form, es)
		for from in es.size():   # and back: no corner the cursor can't leave
			var seen := {from: true}
			var todo := [from]
			while not todo.is_empty():
				var at: int = todo.pop_back()
				for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var to := TreeMap.step(pts, at, d)
					if to >= 0 and not seen.has(to):
						seen[to] = true
						todo.append(to)
			eq(seen.size(), es.size(), "%s: everything in reach of the d-pad from %s" % [form, es[from].text])
	menu.free()


func test_states_say_what_can_be_done() -> void:
	var menu := MenuScreen.new()
	var player := _player(&"magmaul", 1)
	var es := AscendancyPage.map_entries(menu, player, &"magmaul")
	eq(es[0].map_state, TreeMap.START)
	eq(es[1].map_state, TreeMap.BUY)
	eq(es[2].map_state, TreeMap.LOCKED)
	check(es[2].disabled and not es[1].disabled, "only what can be taken can be chosen")
	Ascendancy.buy(player.progress, &"magmaul", &"ma1")
	es = AscendancyPage.map_entries(menu, player, &"magmaul")
	eq(es[1].map_state, TreeMap.OWNED)
	eq(es[2].map_state, TreeMap.POOR, "next to yours, no point to spend")
	eq(es[3].map_state, TreeMap.LOCKED)
	menu.free()


func test_buying_on_the_page_keeps_the_picture_and_plays_its_moment() -> void:
	for form in FORMS:
		var o := _open(form)
		var menu: MenuScreen = o[0]
		var p: PlayerProgress = o[1].progress
		var map := menu._view as AscendancyMap
		check(map != null and not menu._scroll.visible and not menu._money.visible, "the picture is showing")
		check(map.get_index() < menu._panel.get_index(), "under the title and the card")
		var ids: Array = Ascendancy.tree_for(form).nodes.keys()
		for i in [1, 2, 3, 10]:
			var sound := AscendancyLook.sound(form, i == 10)
			var played: int = Sfx.played.get(sound, 0)
			map.move_to(i)
			map.chosen.emit(i)
			check(Ascendancy.is_owned(p, form, ids[i]), "%s taken" % ids[i])
			check(menu._view == map, "the same picture goes on")
			eq(map.focus, i, "the cursor stays")
			check(map._moment.get("i", -1) == i and not map._moment.links.is_empty(), "its power runs down a link")
			eq(map._moment.cap, i == 10)
			if Sfx.enabled and Sfx.instance() != null and Sfx.instance().is_inside_tree():
				eq(Sfx.played.get(sound, 0), played + 1, "%s sounds once" % sound)
			for _f in 90:
				map._process(0.05)
			check(map._moment.is_empty(), "and ends")
		eq(map.points_left, 2, "the sockets follow")
		near(map._target().power, 4.0 / 6.0, 0.001)
		eq(map._target().cap, 1.0)
		map.move_to(3)
		map.chosen.emit(3)
		eq(Ascendancy.spent(p, form), 4, "an owned node isn't taken twice")
		_shut(menu, o[1])


func test_respec_asks_over_the_picture_and_the_list_opens() -> void:
	var o := _open(&"ashveil")
	var menu: MenuScreen = o[0]
	var p: PlayerProgress = o[1].progress
	Ascendancy.buy(p, &"ashveil", &"oa1")
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	menu.refresh()
	var map := menu._view as AscendancyMap
	var r := _index(map.entries, "Respec")
	map.move_to(r)
	map.chosen.emit(r)
	check(menu.is_asking() and is_instance_valid(map) and map.is_inside_tree(), "the question lies over the picture")
	check(menu._view == null, "which hears nothing meanwhile")
	menu._entries[1].action.call()
	check(menu._view == map and map.focus == r, "No: back on the same picture and row")
	eq(Ascendancy.spent(p, &"ashveil"), 1)
	map.chosen.emit(r)
	menu._entries[0].action.call()
	check(menu._view == map, "Yes: the same picture")
	eq(Ascendancy.spent(p, &"ashveil"), 0, "the point is back")
	check(not map._is_on(1), "and its arm is dark")
	var l := _index(map.entries, "List view")
	map.move_to(l)
	map.chosen.emit(l)
	check(menu._view == null and menu._scroll.visible and menu._full_view == null, "the list is a plain page")
	eq(menu._panel.position, menu._panel_rect().position)
	eq(menu._entries.size(), 11, "ten nodes and the respec")
	menu.back()
	check(menu._view is AscendancyMap and menu._view.focus == l, "Back: the picture, on List view")
	menu.back()
	check(menu._view == null and menu._full_view == null and menu._money.visible, "Back again: a plain page")
	_shut(menu, o[1])


func test_closing_gives_the_world_its_picture_back() -> void:
	var o := _open(&"flarelock")
	var menu: MenuScreen = o[0]
	var vp := menu.get_viewport()
	menu._view._process(0.1)
	check(vp.disable_3d, "covered: the world isn't drawn")
	menu.close()
	check(not vp.disable_3d, "closed: it is again")
	check(menu._full_view == null and menu._view == null, "nothing left behind")
	_shut(menu, o[1])
