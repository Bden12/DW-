extends SceneTree
## The Orrery Citadel's opening in the running game (step 673): a save with all three seals travels to the Skyreach, the film plays by itself,
## the world comes back, the gate is open and saved, and a second trip plays nothing. Prints PASS or FAIL lines; writes only a scratch save.
##   tools/sh/render.sh citadel_visit [still.png]          (a film needs a screen: headless it checks everything but the film)

var arena: Node
var shown := 0
var playing: Node
var step := 0
var wait := 0.0
var bad := 0
var scratch := "user://citadel_visit_%d.json" % OS.get_process_id()
var still := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	still = args[0] if args.size() > 0 else ""
	var p := SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture())
	for s in CitadelGate.SEALS:
		p.quests_done[s] = true
	SaveService.save(p, scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	arena.tool_films = true
	arena.child_entered_tree.connect(func(n):
		if n is ToolFilmPlayer.Screen and n.film is CitadelFilmPlayer:
			shown += 1
			playing = n)
	root.add_child(arena)


func _say(ok: bool, what: String) -> void:
	bad += int(not ok)
	print("%s %s" % ["PASS" if ok else "FAIL", what])


func _process(delta: float) -> bool:
	wait += delta
	if wait > 300.0:   # a film on a software renderer is slow
		_say(false, "it hangs at step %d" % step)
		return _end()
	var screen := DisplayServer.get_name() != "headless"
	match step:
		0:
			if wait > 0.5:
				_say(not arena.progress.quests_done.has(SkyreachField.CITADEL_OPENED), "not opened in camp")
				arena.travel_to_region(arena.player, SkyreachField.ID)
				_next()
		1:
			if arena.progress.quests_done.has(SkyreachField.CITADEL_OPENED):
				_say(shown == int(screen), "the film starts by itself")
				_say(paused == screen, "and the world waits")
				_next()
		2:
			if screen and is_instance_valid(playing):
				var stage: EvolutionStage = playing.film.stage
				if stage != null and still != "" and stage.t > CitadelFilm.OPEN + 0.8:
					root.get_texture().get_image().save_png(still)
					still = ""
				return false
			_say(not paused and not root.disable_3d, "the world goes on")
			_say(arena.field.gate.is_open and arena.field.sanctum_doors["citadel"].lock_text == "", "the gate stands open")
			_say(arena.hud.minimap.big_marks().any(func(q): return q.name == "The Orrery Citadel"), "it is on the map")
			_say(SaveService.load_progress(scratch).quests_done.has(SkyreachField.CITADEL_OPENED), "and in the save")
			arena.go_to_hub(arena.player)
			arena.travel_to_region(arena.player, SkyreachField.ID)
			_next()
		3:
			if wait > 2.0:
				_say(shown == int(screen) and arena.field.gate.is_open, "a second trip plays nothing")
				return _end()
	return false


func _next() -> void:
	step += 1
	wait = 0.0


func _end() -> bool:
	print("citadel visit: %d failed" % bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	quit(int(bad > 0))
	return true
