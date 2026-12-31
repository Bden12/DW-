extends TestCase
## Step 673 (PLAN-playtest-6 item C): the Orrery Citadel opens. Its gate shows every seal you win, in whatever order; the third opens it once
## before your eyes, a save that already held all three included; only then is it on the map and does the goal line send you in.

const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]


func _field(p: PlayerProgress) -> SkyreachField:
	var f := SkyreachField.new()
	tree.root.add_child(f)
	f.bind_progress(p)
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		if is_instance_valid(e):
			e.free()
	f.free()


func _with(seals: Array) -> PlayerProgress:
	var p := PlayerProgress.new()
	for i in seals:
		p.quests_done[CitadelGate.SEALS[i]] = true
	return p


func test_the_gate_fills_and_asks_to_open_in_every_order() -> void:
	var f := _field(PlayerProgress.new())
	var door: DungeonDoor = f.sanctum_doors["citadel"]
	var asked := [0]
	f.citadel_ready.connect(func(): asked[0] += 1)
	for order in ORDERS:
		asked[0] = 0
		var p := PlayerProgress.new()
		f.gate.set_open(false)
		f.bind_progress(p)
		eq(f.gate.seals, [false, false, false], "%s: three empty sockets" % [order])
		check(door.lock_text.contains("none yet"), "and the door says so")
		for n in 3:
			p.quests_done[CitadelGate.SEALS[order[n]]] = true
			f._refresh_doors()
			for i in 3:
				eq(f.gate.emblems[i].visible, i in order.slice(0, n + 1), "%s: socket %d after %d" % [order, i, n + 1])
			if n < 2:
				check(door.lock_text != "" and asked[0] == 0, "%s: %d seals do not open it" % [order, n + 1])
		check(door.lock_text == "" and asked[0] >= 1, "%s: the third asks for the opening" % [order])
		check(not f.gate.is_open, "%s: it waits for you to see it" % [order])
		f.open_citadel()
		var before: int = asked[0]
		f._refresh_doors()
		check(f.gate.is_open and asked[0] == before, "%s: open, and never asks again" % [order])
	_free(f)


func test_a_save_remembers_and_an_old_one_opens_it_once() -> void:
	var old := SaveService.from_dict(SaveService.to_dict(_with([0, 1, 2])))   # held the seals before this step
	old.record_clear(SkyreachField.CITADEL_ID, 1200.0, Enums.Mode.NORMAL)
	var f := SkyreachField.new()
	var asked := [0]
	f.citadel_ready.connect(func(): asked[0] += 1)
	tree.root.add_child(f)
	f.bind_progress(old)
	check(asked[0] == 1 and not f.gate.is_open, "an old save opens it on its next visit")
	f.open_citadel()
	_free(f)
	var again := SkyreachField.new()
	again.citadel_ready.connect(func(): asked[0] += 1)
	tree.root.add_child(again)
	again.bind_progress(SaveService.from_dict(SaveService.to_dict(old)))
	check(asked[0] == 1 and again.gate.is_open, "and finds it open from then on")
	_free(again)


func test_the_map_shows_it_only_once_it_has_opened() -> void:
	var f := _field(_with([0, 1, 2]))
	var m := Minimap.new()
	m.size = Vector2(248, 248)
	m.area = f.layout.bounds().grow(30.0)
	tree.root.add_child(m)
	var door: DungeonDoor = f.sanctum_doors["citadel"]
	var names := func() -> Array: return m.big_marks().map(func(q): return q.name)
	m.revealed[Minimap.cell_of(Vector2(door.global_position.x, door.global_position.z))] = true
	check(not names.call().has("The Orrery Citadel"), "not before, uncovered or not")
	m.revealed.clear()
	f.open_citadel()
	check(names.call().has("The Orrery Citadel"), "then at once, wherever you have been")
	check(not names.call().has("Dawn Sanctum"), "the sanctums still wait to be uncovered")
	m.free()
	_free(f)


func test_the_goal_line_goes_home_first_then_in() -> void:
	var p := PlayerProgress.new()
	for c in 3:
		for s in QuestLog.CHAPTERS[c].steps:
			p.quests_done[s[0]] = true
			if s[0] in [Goals.SPIRE, QuestLog.HOLLOW, QuestLog.CRUCIBLE]:
				p.record_clear(s[0], 700.0, Enums.Mode.NORMAL)
	for id in [QuestLog.AURELLE, QuestLog.HOOK, QuestLog.SUN, QuestLog.MOON, QuestLog.STAR]:
		p.quests_done[id] = true
	check(QuestLog.current(p)[1].contains("hub"), "back to the hub: %s" % QuestLog.current(p)[1])
	p.quests_done[SkyreachField.CITADEL_OPENED] = true
	eq(QuestLog.current(p)[1], "Enter the Orrery Citadel")
	check(QuestLog.current(p)[2].contains("map"), "and says where to look")


func test_it_plays_in_the_game_only() -> void:
	var a: Node = load("res://scripts/world/test_arena.gd").new()   # never in the tree: nothing of it runs
	check(not a.tool_films and not a._shows_tool_film(), "never in a tool, a bot or a test")
	a.tool_films = true
	a.progress.challenge = ChallengeRun.make(&"custom")
	check(not a._shows_tool_film(), "nor in a Challenge Run")
	a.free()


func _open() -> CitadelFilmPlayer:
	var s := CitadelFilmPlayer.new({"form": SliceContent.magmaul(), "coat": Color.WHITE, "weapon": SliceContent.weapon("Handcannon")})
	tree.root.add_child(s)
	s.set_process(false)
	return s


func test_the_film_plays_to_the_end_with_its_sound() -> void:
	var s := _open()
	var f := s.stage as CitadelFilm
	check(f.length >= 9.0 and f.length <= 12.0, "about ten seconds")
	for part in EvolutionSequence.FILM_BUSES:
		var path := "%s%s_%s.ogg" % [EvolutionSequence.SOUND_DIR, f.film_name(), part]
		check(ResourceLoader.exists(path), path)
		near((load(path) as AudioStream).get_length(), f.length, 0.1, "%s is as long as its film" % path)
	var done := []
	s.finished.connect(func(): done.append(true))
	for i in 300:
		if done.is_empty():
			s._process(0.05)
	eq(done.size(), 1, "it ends by itself")
	var o := f.gate.orrery
	check(o.align > 0.99 and o.wake == [1.0, 1.0, 1.0] and f.gate.emblems.all(func(e): return e.visible), "and leaves the gate as the field shows it")
	near(f.gate._steps[-1].position.y, CitadelGate.step_at(CitadelGate.STEPS - 1).y, 0.01, "the whole stair")
	s.free()
	check(not tree.root.disable_3d, "the world is drawn again")


func test_two_presses_skip_it() -> void:
	var s := _open()
	for i in 20:
		s._process(0.05)
	var e := InputEventKey.new()
	e.pressed = true
	s.press(e)
	check(s._left < 0.0, "one press only asks")
	s.press(e)
	check(s._left > 0.0, "the second leaves")
	s.free()


func test_you_can_walk_up_to_the_door() -> void:
	for s in CitadelGate.solids():
		check(absf(s[0].x) - s[1].x * 0.5 >= CitadelGate.DOOR_HALF - 0.01, "nothing stands in the doorway")
		check(s[0].z + s[1].z * 0.5 < 0.0, "nor before it")
