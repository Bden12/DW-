extends TestCase
## Step 546 (owner: every region should explain itself as region 4 does since step 532): regions 1-3 say what a puzzle
## wants, what solving it did, and what is left.


func _player(root: Node, said: Array) -> PlayerController:
	PlayerInput.ensure(0)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.axis_lock_linear_y = true
	root.add_child(pc)
	pc.notify.connect(func(t): said.append(t))
	return pc


func _words(n: Node) -> String:
	var out := ""
	for l in n.find_children("*", "Label3D", true, false):
		if (l as Label3D).visible:
			out += (l as Label3D).text + " "
	return out


func _in_tree(n: Node) -> Node:
	TestCase.tree.root.add_child(n)
	return own(n)


func test_puzzle_pieces_say_what_they_want() -> void:
	var bulb: RotBulb = _in_tree(RotBulb.new())
	check(_words(bulb).contains("Strike it"), "the bulb: %s" % _words(bulb))
	bulb.strike()
	check(not _words(bulb).contains("Strike it"), "not while it swells: the red ring speaks then")
	check(_words(_in_tree(VineWall.new())).contains("rot bulb"), "the vines name what withers them")
	var bp := BloomPlates.new()
	bp.plate_points = [Vector3.ZERO, Vector3(4, 0, 0)]
	_in_tree(bp)
	check(_words(bp).contains("all 2 plates within %d s" % int(bp.time_limit())), "the plates: %s" % _words(bp))
	bp.press(0)
	check(not _words(bp).contains("within"), "the clock takes over")
	bp.do_reset()
	check(_words(bp).contains("within"), "and it asks again after a miss")
	bp.press(0)
	bp.press(1)
	check(bp.is_solved and not _words(bp).contains("within"), "solved: nothing to ask")
	var gen := Valve.new()
	gen.valve_name = "generator 1"
	check(_words(_in_tree(gen)).contains("Generator 1"), "a generator is not called a valve")


func test_breakers_show_and_say_up_and_down() -> void:
	var bp := BreakerPanel.new()
	bp.states = [false, false, true]
	bp.rules = {&"t": {"on": [0, 1], "off": [2]}}
	bp.gate_tag = &"t"
	_in_tree(bp)
	check(_words(bp).contains("Breaker A\ndown") and _words(bp).contains("Breaker C\nup"), _words(bp))
	eq(bp._switches[0].prompt(), "flip breaker A up", "the prompt is what the button does")
	bp.flip(0)
	check(_words(bp).contains("Breaker A\nup"), "the sign follows")
	eq(bp._switches[0].prompt(), "flip breaker A down", "and so does the prompt")


func test_locked_doors_say_who_holds_the_key() -> void:
	var plain := KeyDoor.new()
	eq(plain.prompt(), "Locked: needs the Spire Key", "no hint, no trailing space")
	plain.free()
	for row in [[DrownedSpire.new(), "Sluiceguard"], [BlightrootHollow.new(), "Thornwarden"], [Crucible.new(), "Patient Nine"]]:
		var d: DungeonBase = _in_tree(row[0])
		check(d.key_door.prompt().contains(row[1]), "%s: %s" % [d.dungeon_name, d.key_door.prompt()])
	var spire: DrownedSpire = _in_tree(DrownedSpire.new())
	check(spire.floodgate.prompt().contains("east"), "the floodgate says where its lever is")
	check(spire.floodgate_lever.position.x > spire.floodgate.position.x, "and it is there")


func test_idols_are_named_for_where_they_stand() -> void:
	var f: GloamfenField = _in_tree(GloamfenField.new())
	var by := {}
	for i in f.idols:
		by[i.idol_name] = i.position
	check(by["Lily Idol"].z < by["Spore Idol"].z and by["Lily Idol"].z < by["Root Idol"].z, "the lilies are north")
	check(by["Spore Idol"].x > by["Lily Idol"].x and by["Root Idol"].x < by["Lily Idol"].x, "the spore flats are east, the Tanglewood west")
	var said: Array = []
	f.field_event.connect(func(k, t, _at): if k == &"idol": said.append(t))
	check(_words(f).contains("lit: 0 of 3"), "the causeway's foot says why there is no way over")
	f.idols[0].light()
	check(said[0].contains("1 of 3") and said[0].contains("Tanglewood") and said[0].contains("spore flats"), said[0])
	check(not said[0].contains("lilies"), "the lit one is not still dark")
	f.idols[1].light()
	f.idols[2].light()
	check(said[2].contains("causeway rises"), said[2])
	check(f.causeway_up and not f._causeway_sign.visible, "the way is open and the sign is gone")


func test_the_vat_counts_its_valves_in_any_order() -> void:
	var d: BlightrootHollow = _in_tree(BlightrootHollow.new())
	var said: Array = []
	_player(d, said)
	check(d._vat_signs[1].text.contains("0 of 3"), d._vat_signs[1].text)
	eq(d._vat_signs.size(), 4, "a sign on every side: one over the middle is off the top of the screen from the rim")
	var far: float = d._vat_signs[1].position.z
	d.valves[0].finish_turn()
	check(d._vat_signs[1].position.z < far - 4.0, "the sign moves in with the rim")
	check(said[-1].contains("1 of 3") and said[-1].contains("north") and not said[-1].contains("vines"), said[-1])
	check(d._pool_sign.is_queued_for_deletion(), "the pool is dry")
	check(d.find_child("Beacon*", false, false) != null, "a light goes up at the next way")
	d.valves[2].finish_turn()   # out of order
	check(said[-1].contains("2 of 3") and said[-1].contains("north") and not said[-1].contains("Shaft"), said[-1])
	d.valves[1].finish_turn()
	check(said[-1].contains("stair down"), said[-1])
	d.crossing_plates.press(0)
	d.crossing_plates.press(1)
	check(said[-1].contains("Root pads"), said[-1])


func test_a_restored_hollow_is_silent() -> void:
	var d: BlightrootHollow = _in_tree(BlightrootHollow.new())
	var said: Array = []
	_player(d, said)
	for p in [d.valves[0], d.crossing_plates, d.shaft_valve]:
		d.run.add_key(StringName(p.save_key))
	d.restore_run()
	check(d.drained[0] and d.crossing_plates.is_solved and d.shaft_open, "it all came back")
	eq(said, [], "and nobody announced it")
	check(d._vat_signs[1].text.contains("1 of 3"), "the sign counts it")


func test_generators_say_where_to_go_next() -> void:
	var d: Crucible = _in_tree(Crucible.new())
	var said: Array = []
	_player(d, said)
	for k in 3:
		d.generators[k].finish_turn()
	check(said[0].contains("north of the atrium"), said[0])
	check(said[1].contains("Reactor"), said[1])
	check(said[2].contains("service chute"), said[2])
	check(not d._lift_signs[1].visible and d._lift_signs[1].text.contains("3 of 3"), "the lift is live")


func test_relays_name_the_ones_left_and_then_the_way() -> void:
	var f: AetherworksField = _in_tree(AetherworksField.new())
	var said: Array = []
	f.field_event.connect(func(k, t, _at): if k == &"relay": said.append(t))
	for r in f.puzzles.relays:
		r.is_lit = true
		r.lit.emit(r)
	check(said[0].contains("Test Range") and said[0].contains("Reactor Yard") and said[0].contains("1 of 3"), said[0])
	check(said[2].contains("service lane"), said[2])


func test_a_lost_swarm_trial_does_not_promise_a_chest_that_is_not_there() -> void:
	var d := BlightrootHollow.new()   # the Crucible's says its own (step 678, CrucibleTrial.lose)
	check(d.trial_lost_line.contains("Beat the brood"), "%s: %s" % [d.dungeon_name, d.trial_lost_line])
	d.free()


func test_long_lines_stay_long_enough_to_read() -> void:
	eq(Hud.read_time("Short.", 5.0), 5.0, "a short line as before")
	check(Hud.read_time("x".repeat(150), 5.0) > 9.0, "a long one longer")
	check(Hud.read_time("x".repeat(900), 5.0) <= 11.0, "but never for ever")


func test_secret_rooms_keep_their_names_under_the_roof() -> void:
	for d in [DrownedSpire.new(), BlightrootHollow.new(), Crucible.new()]:
		_in_tree(d)
		for l in d.find_children("*", "Label3D", true, false):
			if (l as Label3D).text.begins_with("Trial of"):
				var top: float = (l as Label3D).global_position.y + (l as Label3D).get_aabb().end.y
				check(top <= LevelGeometry.WALL_HEIGHT, "%s: %s reaches %.2f m" % [d.dungeon_name, (l as Label3D).text.get_slice("\n", 0), top])
