extends TestCase
## Step 502: the evolution films play to their end, can be skipped, and leave the game as they found it.


func _forms() -> Array:
	return [SliceContent.pyrefang(), SliceContent.magmaul(), SliceContent.flarelock(), SliceContent.ashveil()]


func _open(to: CreatureFormDef) -> EvolutionSequence:
	var s := EvolutionSequence.new(SliceContent.cindrel(), to)
	tree.root.add_child(s)
	s.set_process(false)   # the test turns the crank
	return s


## Runs a film for `secs` (cranked faster than its sound plays, it holds back a little: allow for that); returns true when it said it was finished.
func _play(s: EvolutionSequence, secs: float, done: Array) -> bool:
	var t := 0.0
	while t < secs and done.is_empty():
		s._process(0.05)
		t += 0.05
	return not done.is_empty()


func _click() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func test_every_evolution_has_its_own_film() -> void:
	var names := {}
	for form: CreatureFormDef in _forms():
		var film := EvolutionSequence.film_of(form.id)
		names[film.film_name()] = true
		for part in EvolutionSequence.FILM_BUSES:
			var path := "%s%s_%s.ogg" % [EvolutionSequence.SOUND_DIR, film.film_name(), part]
			check(ResourceLoader.exists(path), "sound track %s" % path)
			if ResourceLoader.exists(path):
				near((load(path) as AudioStream).get_length(), EvolutionSequence.seconds(form.id), 0.1, "%s is as long as its film" % path)
		film.free()
	eq(names.size(), 4, "four films")


func test_films_play_to_the_end_and_swap_the_body() -> void:
	for form: CreatureFormDef in _forms():
		var s := _open(form)
		var done := []
		s.finished.connect(func(): done.append(true))
		_play(s, 1.0, done)
		check(s.stage.from_actor.visible and not s.stage.to_actor.visible, "%s: it starts as the old form" % form.id)
		check(_play(s, EvolutionSequence.seconds(form.id) * 1.3, done), "%s: the film ends by itself" % form.id)
		check(s.stage.to_actor.visible and not s.stage.from_actor.visible, "%s: it ends as the new form" % form.id)
		eq(s.stage.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "%s: the engine doesn't smooth what the film already moves" % form.id)
		check(s.stage.name_at < s.stage.length - 2.0, "%s: the name stays long enough to read" % form.id)
		s.free()
		check(not tree.root.disable_3d, "%s: the world is drawn again" % form.id)


func test_one_press_asks_and_the_second_skips() -> void:
	var s := _open(SliceContent.pyrefang())
	var done := []
	s.finished.connect(func(): done.append(true))
	_play(s, 0.3, done)
	s.press(_click())
	check(s._asked < 0.0, "the click that chose Evolve doesn't count")
	_play(s, 1.0, done)
	s.press(_click())
	check(not _play(s, 1.0, done), "one press only asks")
	s.press(_click())
	check(_play(s, 1.0, done), "the second skips")
	s.free()


func test_thrown_away_midway_gives_sound_and_picture_back() -> void:
	var bus := GameSettings.bus(&"SFX")
	GameSettings.apply_bus(&"SFX")
	var before := AudioServer.get_bus_volume_db(bus)
	var s := _open(SliceContent.magmaul())
	_play(s, 3.0, [])
	check(tree.root.disable_3d, "the game behind isn't drawn")
	check(AudioServer.get_bus_volume_db(bus) < before - 20.0, "and is quiet")
	s.free()
	check(not tree.root.disable_3d, "picture back")
	near(AudioServer.get_bus_volume_db(bus), before, 0.01, "sound back")


func test_film_actions_have_keys() -> void:
	for action in ["evo_wake", "evo_brace", "evo_leap", "evo_land", "evo_howl", "evo_stalk", "evo_rise", "evo_slam", "evo_loom",
			"evo_look_up", "evo_bow", "evo_aim", "evo_fire", "evo_captain",
			"evo_write", "evo_candle", "evo_uncurl", "evo_gather", "evo_lift", "evo_strike", "evo_oracle"]:
		check(EvolutionMoves.KEYS.has(action), action)
