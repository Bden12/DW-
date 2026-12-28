extends TestCase
## Step 558: winning the Starhook and the Sunlens each plays a film of what the tool does. What it shows is what the game allows, your own
## creature plays it, the button on the glass is your own, and the world stands still behind it and comes back.

const TOOLS := [ToolItem.STARHOOK, ToolItem.SUNLENS]


func _who(form: CreatureFormDef = null, family := "Longblade") -> Dictionary:
	return {"form": form if form != null else SliceContent.pyrefang(), "coat": Color(0.4, 0.6, 1.0), "weapon": SliceContent.weapon(family)}


func _open(tool: StringName, who := {}) -> ToolFilmPlayer:
	var s := ToolFilmPlayer.new(tool, who if not who.is_empty() else _who())
	tree.root.add_child(s)
	s.set_process(false)   # the test turns the crank
	return s


func _crank(s: ToolFilmPlayer, secs: float, done: Array) -> bool:
	var t := 0.0
	while t < secs and done.is_empty():
		s._process(0.05)
		t += 0.05
	return not done.is_empty()


func _key() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	return e


func test_films_play_to_the_end_with_their_sound() -> void:
	for tool: StringName in TOOLS:
		var s := _open(tool)
		var end := s.stage.length
		for part in EvolutionSequence.FILM_BUSES:
			var path := "%s%s_%s.ogg" % [EvolutionSequence.SOUND_DIR, s.stage.film_name(), part]
			check(ResourceLoader.exists(path), "sound track %s" % path)
			if ResourceLoader.exists(path):
				near((load(path) as AudioStream).get_length(), end, 0.1, "%s is as long as its film" % path)
		var done := []
		s.finished.connect(func(): done.append(true))
		check(_crank(s, end * 1.3, done), "%s: it ends by itself" % tool)
		s.free()
		check(not tree.root.disable_3d, "%s: the world is drawn again" % tool)


## Each form and kind of weapon can play it (two blades, a gun, a staff).
func test_every_form_can_star_in_it() -> void:
	for w in [[SliceContent.cindrel(), "Twinblades"], [SliceContent.magmaul(), "Longblade"], [SliceContent.flarelock(), "Handcannon"], [SliceContent.ashveil(), "Staff"]]:
		for tool: StringName in TOOLS:
			var s := _open(tool, _who(w[0], w[1]))
			var f := s.stage as ToolFilm
			near(f.tall, w[0].body_height, 0.001, "%s: your own form" % w[0].id)
			var done := []
			s.finished.connect(func(): done.append(true))
			check(_crank(s, f.length * 1.3, done), "%s plays %s" % [w[0].id, tool])
			s.free()


## Nothing in the picture is a thing you could not do: throws within reach, no chain too long, presses before each flight.
func test_the_hook_flies_as_in_play() -> void:
	var hop: Array = ToolFilmHook.STARS.slice(1)
	eq(Starhook.validate(hop), [] as Array[String], "the chain is one the game would allow")
	check(ToolFilmHook.BRINK.distance_to(ToolFilmHook.STARS[0]) <= Tuning.HOOK_RANGE, "the first star is in reach")
	check(ToolFilmHook.BRINK_B.distance_to(ToolFilmHook.STARS[1]) <= Tuning.HOOK_RANGE, "and the second")
	check(ToolFilmHook.LANDING.distance_to(ToolFilmHook.FOE_AT) <= Tuning.HOOK_PULL_RANGE, "and the shell")
	for i in 2:
		check(ToolFilmHook.THROWS[i + 1] - ToolFilmHook.GRABS[i] <= Tuning.HOOK_HANG, "the next press comes while you hang")


func test_sunlight_does_its_own_work() -> void:
	var s := _open(ToolItem.SUNLENS)
	var f := s.stage as ToolFilmLens
	var dials := f.find_children("*", "SunDial", true, false)
	var glass := f.find_children("*", "Thornglass", true, false)[0] as Thornglass
	var stars := f.find_children("*", "StarAnchor", true, false)
	eq(dials.size(), 2, "a dial, and one round the corner")
	check(not dials[0].is_lit and not glass.is_burned and not stars[0].active, "nothing is done before you do it")
	for h: Dictionary in f._shine:
		check(h.range <= Tuning.LENS_RANGE, "the light reaches no farther than yours")
	var beats := {}
	while f.t < f.length - 1.0:
		s._process(0.05)
		for thing in [["dial", dials[0].is_lit], ["glass", glass.is_burned], ["corner", dials[1].is_lit], ["star", stars[0].active]]:
			if thing[1] and not beats.has(thing[0]):
				beats[thing[0]] = f.t
	near(beats.get("dial", 0.0), ToolFilmLens.LIT, 0.2, "the dial wakes on its beat")
	near(beats.get("glass", 0.0), ToolFilmLens.BURNT, 0.25, "the glass goes on its beat")
	near(beats.get("corner", 0.0), ToolFilmLens.LIT3, 0.2, "the far dial wakes on its beat")
	near(beats.get("star", 0.0), ToolFilmLens.SHOWN, 0.2, "the star comes out on its beat")
	s.free()


## Each use names the Tool button and stays up long enough to read; the closing card names it again.
func test_the_words_are_there_to_read() -> void:
	for tool: StringName in TOOLS:
		var s := _open(tool)
		var f := s.stage as ToolFilm
		check(f.card.to - f.card.from >= 2.4, "%s: its name stays up" % tool)
		for c: Dictionary in f.captions:
			check(c.act == "tool" and c.to - c.from >= 2.3, "%s %s: up long enough" % [tool, c.word])
			check(c.line.split(" ").size() <= 10, "%s %s: short" % [tool, c.word])
			for p: float in c.get("presses", []):
				check(p > c.from and p < c.to, "%s %s: the key goes down while it is shown" % [tool, c.word])
			for h: Array in c.get("held", []):
				check(h[0] > c.from and h[1] < c.to, "%s %s: the key is held while it is shown" % [tool, c.word])
		eq(f.last_card.lines[0][0], "tool", "%s: the last word is the button" % tool)
		s.free()


func test_the_world_waits_and_two_presses_skip() -> void:
	var was := tree.paused
	var film := ToolFilmPlayer.new(ToolItem.STARHOOK, _who())
	var screen := ToolFilmPlayer.Screen.new(film)
	var over := []
	screen.finished.connect(func(): over.append(true))
	tree.root.add_child(screen)
	check(tree.paused, "the world stands still")
	screen.set_process(false)
	screen._process(1.0)
	check(film.is_inside_tree(), "the film is on once it is dark")
	film.set_process(false)
	_crank(film, 1.0, [])
	film.press(_key())
	check(film._left < 0.0, "one press only asks")
	film.press(_key())
	_crank(film, 1.2, over)
	check(not over.is_empty(), "the second skips it")
	eq(tree.paused, was, "and the world goes on")
	screen.free()
	check(not tree.root.disable_3d, "drawn again")


## A torn shell is really off, and comes back as it was.
func test_a_torn_shell_is_off() -> void:
	var d := SliceContent.enemy_data("Starshell Sentinel")
	var m := own(ModelLibrary.build(ModelLibrary.id_for("Starshell Sentinel"), d.color, d.element)) as CreatureModel
	var hips := m.find_child("Hips__body", true, false) as MeshInstance3D
	var look := func() -> Array: return range(hips.mesh.get_surface_count()).map(func(i): return hips.get_surface_override_material(i))
	var before: Array = look.call()
	ShellPlate.bare(m, true)
	check(look.call() != before, "the star-glass is gone")
	ShellPlate.bare(m, false)
	eq(look.call(), before, "and back")


## A den whose Elite is gone from the world has none (asking a freed body what it is was an error, every frame).
func test_a_den_whose_elite_is_freed() -> void:
	var gone := Enemy.new()
	var room := {"den": {"elite": gone}}
	eq(BeastsDen.elite_of(room), gone, "while it lives")
	gone.free()
	eq(BeastsDen.elite_of(room), null, "and after")


## Every key of a tool's pose says how far the off elbow is bent (step 559): left unsaid, a raised or hanging arm would sag.
func test_the_poses_say_their_elbows() -> void:
	for action in EvolutionMoves.KEYS:
		if String(action).begins_with("tool_"):
			for key in EvolutionMoves.KEYS[action]:
				check(key[1].has("off_elbow"), "%s at %s" % [action, key[0]])
	for action in ["tool_raise", "tool_throw", "tool_fly", "tool_hang"]:
		var straightest := 9.0
		for key in EvolutionMoves.KEYS[action]:
			straightest = minf(straightest, key[1].off_elbow)
		check(straightest <= 0.0, "%s reaches right out" % action)
