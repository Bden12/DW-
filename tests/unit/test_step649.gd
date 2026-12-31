extends TestCase
## Step 649 (PLAN-playtest-6 item M): the big map marks (dungeon doors, the Glimmerwick, the Wardheart's offer), the
## breach alert that groups leaks, and the one card that explains offers.


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]
	f.mode = Enums.Mode.NORMAL
	f.rng.seed = 7
	f.build()
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func _map(area := Rect2()) -> Minimap:
	var m := Minimap.new()
	m.size = Vector2(248, 248)
	m.area = area
	tree.root.add_child(m)
	return m


func _kinds(m: Minimap) -> Array:
	return m.big_marks().map(func(q): return q.kind)


func _see(m: Minimap, p: Vector3) -> void:
	m.revealed[Minimap.cell_of(Vector2(p.x, p.z))] = true


func test_a_dungeon_door_is_marked_only_once_uncovered_and_only_where_you_are() -> void:
	var f := _field()
	tree.root.add_child(f)
	var at := f.gate_door.global_position
	var m := _map(f.layout.bounds().grow(30.0))
	check(Minimap.is_dungeon_door(f.gate_door), "the Spire's gate is a dungeon door")
	eq(_kinds(m).count("dungeon"), 0, "not before it is uncovered")
	_see(m, at)
	eq(_kinds(m).count("dungeon"), 1, "once seen")
	eq(m.big_marks()[0].name, "Drowned Spire", "named")
	m.area = Rect2(at.x + 500.0, at.z, 40, 40)
	eq(_kinds(m).count("dungeon"), 0, "not from another place")
	var way_out := DungeonDoor.new()
	way_out.build_frame = false
	f.add_child(way_out)
	check(not Minimap.is_dungeon_door(way_out), "any other door stays small")
	m.free()
	_free(f)


func test_the_glimmerwick_always_shows() -> void:
	var w := Glimmerwick.new()
	tree.root.add_child(w)
	var m := _map()
	var marks := m.big_marks()
	eq(_kinds(m), ["wick"], "with nothing uncovered")
	check(marks[0].radius > 0.0, "with its light's circle")
	w.dim = 0.0
	check(is_zero_approx(m.big_marks()[0].radius), "a drunk lamp draws no circle")
	m.free()
	w.free()


func test_a_mark_off_the_map_is_held_at_its_edge() -> void:
	var size := Vector2(248, 248)
	check(not Minimap.pin_to_edge(Vector2(100, 130), size).off, "one on the map stays put")
	var pin := Minimap.pin_to_edge(Vector2(1000, 124), size)
	check(pin.off and is_equal_approx(pin.at.x, 248.0 - Minimap.PIN_INSET) and is_equal_approx(pin.at.y, 124.0), str(pin))
	for yaw in [0.0, PI * 0.5, -2.2]:
		var p := Minimap.to_map(Vector2(10, -40), Vector2(10, 0), yaw, Minimap.PX_PER_M, size * 0.5)
		var d := Minimap.compass_screen_dir(Vector2(0, -1), yaw)
		check(p.distance_to(size * 0.5 + d * 40.0 * Minimap.PX_PER_M) < 0.01, "turned like the map at yaw %.1f" % yaw)


func test_the_offer_is_marked_while_it_is_on_the_table() -> void:
	var f := _field()
	tree.root.add_child(f)
	var s := f.siege
	s.start()
	var m := _map()
	var offered := func() -> bool: return s.map_marks().any(func(q): return q.kind == "offer")
	check(not offered.call(), "none yet")
	s.offers.on_wave(2, 6)
	check(offered.call() and _kinds(m).has("offer"), "a pin, though the stone is not uncovered")
	check(m.big_marks().any(func(q): return q.name == "Offer: until wave 4"), "with its words")
	s.take_offer(s.offers.options[0])
	check(not offered.call(), "gone when taken")
	s.offers.on_wave(2, 8)
	s.offers.on_wave(4, 4)
	check(not offered.call(), "gone when it closes")
	s.offers.on_wave(2, 6)
	s._lose()
	check(not offered.call(), "gone with a lost siege")
	m.free()
	_free(f)


func test_leaks_close_together_make_one_alert() -> void:
	var a := Hud.BreachAlert.new()
	var maws := [Vector3.ZERO, Vector3.ONE, Vector3.ONE * 2.0]
	check(a.leak(1, 0.9, maws), "the first flashes")
	eq(a.title(), "BREAKING THROUGH: LANE 2", "one lane")
	a.tick(1.0)
	check(not a.leak(0, 0.8, maws) and not a.leak(1, 0.7, maws), "the rest only update it")
	eq(a.title(), "BREAKING THROUGH: LANES 1 + 2", "both lanes")
	eq(a.detail(), "Wardheart 70% left", "what is left")
	check(a.leak(0, 0.25, maws) and a.low, "falling under 30% flashes once more, stronger")
	check(not a.leak(0, 0.2, maws), "and only once")
	eq(a.flashes, 2, "two flashes in all")
	a.tick(Hud.BreachAlert.HOLD + 0.1)
	check(not a.visible, "it goes")
	check(a.leak(-1, 0.2, maws), "and comes again")
	eq(a.title(), "THE WARDHEART IS STRUCK", "a root names no lane")
	a.free()


func test_the_siege_says_which_lane_got_through() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.state = GateSiege.State.HEART
	s.strike_wardheart(3.0)
	eq(s.last_leak_lane, -1, "the heart's root is no lane")
	s.resolve_tide(2.0)
	check(s.last_leak_lane >= 0, "an unheld lane's tide is")
	_free(f)


func test_one_card_explains_the_first_offer() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	var hud := Hud.new()
	tree.root.add_child(hud)
	hud.siege = s
	var player := PlayerController.new()
	player.progress = PlayerProgress.new()
	tree.root.add_child(player)
	var cards := LaterCards.new()
	cards.setup(player, hud)
	tree.root.add_child(cards)
	check(not cards.due("offer"), "not without an offer")
	s.offers.on_wave(2, 6)
	cards._process(0.1)
	eq(cards.now, "offer", "at once, calm or not")
	s.take_offer(s.offers.options[0])
	cards._process(0.1)
	eq(cards.now, "", "done once taken")
	s.offers.on_wave(2, 8)
	cards._process(0.1)
	eq(cards.now, "", "never twice")
	cards.free()
	player.free()
	hud.free()
	_free(f)
