extends TestCase
## Step 532 (owner: "it felt tough to figure out"): region 4's puzzles say what they want. The tool in hand on the HUD, the
## hidden anchor's ghost, sunlight hints, the murals before the crossings, and a kinder constellation board.


func _player() -> PlayerController:
	PlayerInput.ensure(0)
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	return pc


func _words(row: Node) -> String:
	var out := ""
	for l in row.find_children("*", "Label", true, false):
		out += (l as Label).text + " "
	return out


func test_hud_shows_the_tool_in_hand() -> void:
	PlayerInput.reset_device()
	var pc := _player()
	var hud := Hud.new()
	TestCase.tree.root.add_child(hud)
	hud.player = pc
	hud._update_loadout()
	check(not hud._tool_row.visible, "no tool, no line")
	var bare := hud._favs.position.y
	pc.progress.grant_tool(ToolItem.STARHOOK)
	hud._update_loadout()
	check(hud._tool_row.visible and _words(hud._tool_row).contains("Starhook"), "the Starhook: %s" % _words(hud._tool_row))
	check(not _words(hud._tool_row).contains("swap"), "one tool: nothing to swap to")
	check(hud._favs.position.y > bare, "the favourites move down for it")
	pc.progress.grant_tool(ToolItem.SUNLENS)
	pc.progress.tool_selected = ToolItem.SUNLENS
	hud._update_loadout()
	var said := _words(hud._tool_row)
	check(said.contains("Sunlens") and said.contains("hold") and said.contains("swap"), "the Sunlens is held, and can be swapped: %s" % said)
	check(said.contains(PlayerInput.short_name("tool", "key")) and said.contains(PlayerInput.short_name("tool_next", "key")), "both buttons are named: %s" % said)
	var n := hud._tool_row.get_child_count()
	hud._update_loadout()
	eq(hud._tool_row.get_child_count(), n, "the row is not built twice")
	hud.free()
	pc.free()


func test_a_hidden_anchor_shows_a_ghost_until_the_lens_wakes_it() -> void:
	var a := StarAnchor.new()
	a.hidden_until_lens = true
	TestCase.tree.root.add_child(a)
	check(a._glint != null and not a.active and not a._mesh.visible, "a ghost, not an anchor")
	eq(Starhook.pick(null, a.global_position + Vector3(0, -3, 5), Vector3(0, 0, -1), [a]), null, "the hook does not take it")
	var low := 9.0
	for i in 200:
		a._process(0.05)
		low = minf(low, a._glint_mat.albedo_color.a)
	check(low >= StarAnchor.GLINT_LOW - 0.01, "never quite gone (%.2f)" % low)
	a.sun_hit(Tuning.LENS_REVEAL_TIME + 0.01)
	a._process(0.05)
	check(a.active and a._glint == null, "sunlight wakes it and the ghost goes")
	a.free()
	var plain := StarAnchor.new()
	TestCase.tree.root.add_child(plain)
	eq(plain._glint, null, "an ordinary anchor has none")
	plain.free()


func test_a_thread_leads_to_the_star_each_chasm_needs() -> void:
	var moon := MoonwellSanctum.new()
	TestCase.tree.root.add_child(moon)
	var cit := OrreryCitadel.new()
	TestCase.tree.root.add_child(cit)
	for row in [moon.chasm_anchors, cit.veil_anchors]:
		var star: StarAnchor = row[1]
		check(star._thread.size() >= 5, "%d beads" % star._thread.size())
		var near_ledge: Vector3 = star.position + star._thread[0].position
		var near_star: Vector3 = star.position + star._thread[-1].position
		check(near_ledge.distance_to(row[0].position) < 2.0 and near_star.distance_to(star.position) < 2.0, "from the ledge's anchor to the star")
		star.sun_hit(Tuning.LENS_REVEAL_TIME + 0.01)
		star._process(0.02)
		check(star._thread.is_empty(), "gone once the star is awake")
	moon.free()
	cit.free()


func test_what_sunlight_opens_says_so() -> void:
	for n in [Thornglass.new(), ShadowVeil.new()]:
		TestCase.tree.root.add_child(n)
		var said := ""
		for c in n.get_children():
			if c is Label3D:
				said += c.text
		check(said.contains("Sunlight"), "%s: %s" % [n.get_class(), said])
		n.free()


func test_murals_stand_before_the_crossings_they_explain() -> void:
	var moon := MoonwellSanctum.make_layout(Enums.Mode.NORMAL)
	var star := StarfallSanctum.make_layout(Enums.Mode.NORMAL)
	var layouts := {&"moonwell_sanctum": moon, &"starfall_sanctum": star}
	for id in layouts:
		var l: TileLayout = layouts[id]
		eq(SkyMurals.hints(id).size(), 1, "%s has its hint" % id)
		for row in SkyMurals.hints(id):
			var c := l.cell_of(l.center_v(row[0]) + (row[1] as Vector3))
			check(l.is_floor(c.x, c.y) and l.at(c.x, c.y) == ".", "%s: on the path's floor" % id)
			eq(LabTerminal.apply(PlayerProgress.new(), row[2]), row[2].text, "it teaches and studies nothing")
	var south := 0
	for v in moon.find("v"):
		south = maxi(south, v.y)
	var at: Vector2i = SkyMurals.hints(&"moonwell_sanctum")[0][0]
	check(at.y > south and at.y - south <= 2, "the Moonwell's stands on the ledge before the chasm")
	var here: Vector2i = SkyMurals.hints(&"starfall_sanctum")[0][0]
	check(here.x >= StarfallSanctum.ISLET_COLS[0].x and here.x <= StarfallSanctum.ISLET_COLS[0].y, "the Starfall's on the first islet")
	var plate_room := ""
	for row in SkyMurals.MOONWELL:
		if row[2].target == "Starshell Sentinel":
			plate_room = row[0]
	eq(plate_room, "p", "the plate's mural is in the plate's room")


func test_a_wrong_star_costs_one_step() -> void:
	var d := StarfallSanctum.new()
	TestCase.tree.root.add_child(d)
	var b: ConstellationBoard = d.board
	var o: Array = StarfallSanctum.BOARD_ORDER
	for i in 3:
		b.hook(o[i])
	eq(b.progress, 3)
	b.hook(o[4])
	eq(b.progress, 2, "one star goes dark, not three")
	check(b.lit(o[1]) and not b.lit(o[2]), "the last one lit is the one lost")
	for i in range(2, 5):
		b.hook(o[i])
	check(b.is_solved and d.board_gate.is_open, "and it goes on from there")
	check(d._solved_rooms.has("K"), "solving it plays the room's solved beat")
	d.free()


func test_a_restored_board_keeps_its_light_and_stays_quiet() -> void:
	for d in [StarfallSanctum.new(), OrreryCitadel.new()]:
		TestCase.tree.root.add_child(d)
		check(not d._solved_rooms.has("K"), "unsolved at first")
		d.run.add_key(StringName(d.board.save_key))
		d.restore_run()
		check(d.board.is_solved and d._solved_rooms.has("K"), "%s: solved, and lit so" % d.dungeon_name)
		d.free()
