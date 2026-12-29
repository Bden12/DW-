extends TestCase
## Step 586: felling a boss plays your creature's own finisher film. Every form has its own, any boss can stand in it, the world waits
## behind it, and a player still mashing Attack does not skip it by accident.

const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


func _bosses() -> Array:
	return SliceContent.BOSSES.keys().filter(func(k): return SliceContent.BOSSES[k].get("boss", "") == "boss")


func _open(form: StringName, boss := "Spire Leviathan", family := "Longblade") -> BossFinishPlayer:
	var s := BossFinishPlayer.new({"form": SliceContent.form(form), "coat": Color(0.4, 0.6, 1.0), "weapon": SliceContent.weapon(family), "boss": boss})
	tree.root.add_child(s)
	s.set_process(false)   # the test turns the crank
	return s


func _crank(s: EvolutionSequence, secs: float, done: Array, step := 0.05) -> bool:
	var t := 0.0
	while t < secs and done.is_empty():
		s._process(step)
		t += step
	return not done.is_empty()


func _key() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	return e


func test_every_form_has_its_own_film_with_its_sound() -> void:
	var names := {}
	for form: StringName in FORMS:
		var s := _open(form)
		var f := s.stage as BossFinish
		names[f.film_name()] = f.title
		for part in EvolutionSequence.FILM_BUSES:
			var path := "%s%s_%s.ogg" % [EvolutionSequence.SOUND_DIR, f.film_name(), part]
			check(ResourceLoader.exists(path), "sound track %s" % path)
			if ResourceLoader.exists(path):
				near((load(path) as AudioStream).get_length(), f.length, 0.1, "%s is as long as its film" % path)
		var words := s._words()
		eq(words[0], "SPIRE LEVIATHAN FELLED")
		eq(words[2], SliceContent.form(form).display_name.to_upper())
		check(f.length - f.name_at >= 2.4, "%s: the name stays up" % form)
		var done := []
		s.finished.connect(func(): done.append(true))
		check(_crank(s, f.length * 1.4, done), "%s: it ends by itself" % form)
		s.free()
		check(not tree.root.disable_3d, "%s: the world is drawn again" % form)
	eq(names.size(), 5, "five films")
	eq(names.values().size(), 5)


func test_every_boss_can_stand_in_every_film() -> void:
	var bosses := _bosses()
	check(bosses.size() >= 12, "all of them: %d" % bosses.size())
	for boss: String in bosses:
		check(BossFinish.MOVES.has(boss), "%s has its moves named" % boss)
		for form: StringName in FORMS:
			var s := _open(form, boss)
			var f := s.stage as BossFinish
			eq(f.boss_kind, boss)
			check(f.foe_tall > 0.8 and f.foe_tall <= 4.6, "%s fits the picture: %.1f m" % [boss, f.foe_tall])
			var done := []
			s.finished.connect(func(): done.append(true))
			var gone := false
			while done.is_empty() and s.stage.t < f.length - 0.4:
				s._process(0.1)
			gone = not f.foe.visible
			check(gone, "%s against %s: the boss is gone at the end" % [form, boss])
			s.free()


## The moves named for a boss are moves it has: a wrong name would leave it standing still.
func test_the_bosses_know_their_moves() -> void:
	for boss: String in BossFinish.MOVES:
		for move: String in BossFinish.MOVES[boss]:
			check(EnemyMoves.KEYS.has(move), "%s: %s" % [boss, move])
	for pose in ["fin_sheath", "fin_catch", "fin_snuff"]:
		check(EvolutionMoves.KEYS.has(pose), pose)
		check(pose in CreatureModel.GRIP_RELEASE, "%s: the off hand is free of a two-handed weapon" % pose)


## Your own weapon if it suits the film, else the form's classic one.
func test_the_weapon_in_the_film() -> void:
	for form: StringName in FORMS:
		for family in ["Longblade", "Handcannon", "Staff", "Breakers"]:
			var s := _open(form, "Klaxon", family)
			check((s.stage as BossFinish).me.get_meta(&"weapon", null) != null, "%s with a %s holds something" % [form, family])
			s.free()


func test_the_option() -> void:
	var was: Variant = GameSettings.get_value("finishers")
	GameSettings.values["finishers"] = 0
	check(BossFinishPlayer.wanted(1) and BossFinishPlayer.wanted(40), "every time")
	GameSettings.values["finishers"] = 1
	check(BossFinishPlayer.wanted(1) and not BossFinishPlayer.wanted(2), "the first of each")
	GameSettings.values["finishers"] = 2
	check(not BossFinishPlayer.wanted(1), "never")
	GameSettings.values["finishers"] = was
	eq(GameSettings.FINISHER_NAMES.size(), BossFinishPlayer.When.size(), "a word for each")


func test_mashing_does_not_skip_it_but_two_presses_do() -> void:
	var was := tree.paused
	var film := BossFinishPlayer.new({"form": SliceContent.form(&"magmaul"), "coat": Color.WHITE, "weapon": null, "boss": "Vesper"})
	var screen := ToolFilmPlayer.Screen.new(film)
	var over := []
	screen.finished.connect(func(): over.append(true))
	tree.root.add_child(screen)
	check(tree.paused, "the world stands still")
	screen.set_process(false)
	screen._process(1.0)
	film.set_process(false)
	_crank(film, 0.8, [])
	for i in 6:
		film.press(_key())
	_crank(film, 0.4, over)
	check(over.is_empty() and film.stage.t > 0.8, "still pressing from the fight")
	_crank(film, 0.6, [])
	film.press(_key())
	film.press(_key())
	_crank(film, 1.2, over)
	check(not over.is_empty(), "two presses skip it")
	eq(tree.paused, was, "and the world goes on")
	screen.free()
	check(not tree.root.disable_3d, "drawn again")
