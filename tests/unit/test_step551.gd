extends TestCase
## Step 551: the title screen left alone plays short films; a press ends one, and they leave the title as they found it.


func _open(id: StringName) -> TitleFilmPlayer:
	var s := TitleFilmPlayer.new(id)
	tree.root.add_child(s)
	s.set_process(false)   # the test turns the crank
	return s


func _crank(s: TitleFilmPlayer, secs: float, done: Array) -> bool:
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


func _ui() -> TitleUI:
	var ui := TitleUI.new()
	tree.root.add_child(ui)
	ui.set_process(false)
	return ui


func test_films_play_to_the_end_in_white() -> void:
	for id in TitleFilmPlayer.FILMS:
		var s := _open(id)
		var end := s.stage.length
		for part in EvolutionSequence.FILM_BUSES:
			var path := "%s%s_%s.ogg" % [EvolutionSequence.SOUND_DIR, s.stage.film_name(), part]
			check(ResourceLoader.exists(path), "sound track %s" % path)
			if ResourceLoader.exists(path):
				near((load(path) as AudioStream).get_length(), end, 0.1, "%s is as long as its film" % path)
		var done := []
		var white := [0.0]
		s.finished.connect(func(): done.append(true))
		s.leaving.connect(func(): white[0] = s.stage.white)
		check(_crank(s, end * 1.3, done), "%s: it ends by itself" % id)
		check(white[0] > 0.85, "%s: white when the logo comes back" % id)
		near(s._sheet.color.a, 1.0, 0.01, "%s: all of the glass" % id)
		s.free()
		check(not tree.root.disable_3d, "%s: the world is drawn again" % id)


func test_one_press_ends_a_film() -> void:
	var bus := GameSettings.bus(&"Music")
	GameSettings.apply_bus(&"Music")
	var before := AudioServer.get_bus_volume_db(bus)
	var s := _open(&"duel")
	var done := []
	s.finished.connect(func(): done.append(true))
	_crank(s, 2.0, done)
	check(AudioServer.get_bus_volume_db(bus) < before - 20.0, "the title's music sinks away")
	s.press(_click())
	check(_crank(s, 1.0, done), "one press is enough")
	near(s._sheet.color.a, 0.0, 0.01, "and there is no white")
	s.free()
	near(AudioServer.get_bus_volume_db(bus), before, 0.01, "the music is back")


func test_the_logo_gives_way_to_a_film_and_comes_back() -> void:
	var ui := _ui()
	ui.begin(false)
	ui.wait(TitleUI.FILM_AFTER - 1.0)
	var nudge := InputEventMouseMotion.new()
	nudge.relative = Vector2(20, 0)
	check(not ui._touch(nudge), "a moving mouse is not swallowed")
	ui.wait(TitleUI.FILM_AFTER - 1.0)
	check(ui._film_fade == null, "but it starts the wait again")
	ui.wait(2.0)
	check(ui._film_fade != null and ui._film_fade.is_valid(), "the picture goes dark")
	check(not ui._touch(_click()), "a press now is an ordinary press")
	check(ui._film_fade == null, "and calls the film off")
	var first := TitleUI._next_film
	ui.play_film()
	ui._film.set_process(false)
	eq(TitleUI._next_film, first + 1, "the next one is another film")
	_crank(ui._film, 1.0, [])
	check(ui._touch(nudge) and not ui._film.closing(), "a moving mouse doesn't end a film")
	check(ui._touch(_click()) and ui._film.closing(), "a press does, and does nothing else")
	eq(ui.state, TitleUI.State.ATTRACT, "it opened no menu")
	near(ui._fade.color.a, 0.0, 0.01, "the title shows under the closing film")
	_crank(ui._film, 1.0, [])
	check(ui._film == null, "the film is gone")
	ui.free()


func test_the_menu_gives_way_only_on_its_first_page() -> void:
	var ui := _ui()
	ui.begin(true)
	ui.wait(TitleUI.MENU_IDLE + 1.0)
	eq(ui.state, TitleUI.State.ATTRACT, "left on the main page, the logo comes back")
	ui.wait(TitleUI.AFTER_MENU + 0.1)
	check(ui._film_fade != null, "and a film follows")
	ui._film_fade.kill()
	ui._film_fade = null
	ui._enter_menu(true)
	ui._open_page({"id": "credits", "heading": "", "build": ui._credits_page})
	ui.wait(TitleUI.MENU_IDLE * 3.0)
	eq(ui.state, TitleUI.State.MENU, "another page is never taken away")
	ui.free()


func test_films_are_off_in_tests_and_tools() -> void:
	var ui := _ui()
	check(not ui.films, "only the live title turns them on")
	ui.free()
