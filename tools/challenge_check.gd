extends SceneTree
## Step 545 (GDD 24): plays the parts of a Challenge Run that need the real game scene, headless, on scratch files:
##   $GODOT --headless --path . --script res://tools/challenge_check.gd
## With a view and a file it takes a picture instead (tools/sh/render.sh challenge_check <hud|pause|won|lost> out.png).
## Prints PASS/FAIL per check.

const RUN := "user://challenge_check_run.json"
const BOOK := "user://challenge_check_records.json"

var arena: Node
var view := ""
var out_path := ""
var step := 0
var frames := 0
var checks := {}
var notes := {}


func _initialize() -> void:
	GameSettings.ensure_loaded()
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		view = args[0]
		out_path = args[1]
	_clean()
	ChallengeRecords.file = BOOK
	ChallengeRecords.forget()
	var before := ChallengeRun.make(&"ember")   # a best to race against
	before.splits = [{"id": &"spire_gate", "time": 601.4}, {"id": &"sluiceguard", "time": 1011.0}, {"id": &"spire_leviathan", "time": 1504.8}]
	before.time = 1504.8
	before.real = 1600.0
	var custom := before.again()
	custom.rules = {&"one_life": 1, &"ember": 1, &"fickle": 1}
	custom.splits = before.splits
	custom.time = before.time
	custom.real = before.real
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	ChallengeRecords.finish(custom, p)
	for i in 3:
		custom.splits = before.splits.slice(0, i + 1)
		ChallengeRecords.gold(custom)
	_enter({&"one_life": 1, &"ember": 1, &"fickle": 1} if view != "won" else {&"ember": 1, &"one_life": 1, &"fickle": 1})


func _clean() -> void:
	SaveService.erase(RUN)
	SaveService._remove(BOOK)


func _enter(rules: Variant) -> void:
	if is_instance_valid(arena):
		root.remove_child(arena)
		arena.free()
	if rules != null:
		ChallengeRun.launch = ChallengeRun.make(ChallengeRules.CUSTOM, &"spire", rules)
	ChallengeRun.entering = true
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = RUN
	root.add_child(arena)
	current_scene = arena


func _is(what: String, ok: bool) -> void:
	checks[what] = ok


func _next(wait: int, what: Callable) -> void:
	if frames >= wait:
		frames = 0
		step += 1
		what.call()


func _shoot() -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("saved ", out_path)


func _process(_delta: float) -> bool:
	frames += 1
	if view != "":
		return _picture()
	var run: ChallengeRun = arena.progress.challenge
	var p: PlayerController = arena.player
	match step:
		0: _next(20, func():
			_is("a run starts in camp, not in the dell", arena._in_camp() and run != null and ChallengeRun.current == run)
			_is("in its own save", SaveService.load_progress(RUN) != null and SaveService.load_progress(RUN).challenge != null)
			_is("the clock waits for the first move", not run.started and run.time == 0.0)
			_is("the panel is up and the timer under it", arena.hud.run_panel != null and arena.hud._timer_box.position.y > arena.hud.run_panel.position.y + 60.0)
			_is("the try is counted", ChallengeRecords.row(run.key()).tries == 1)
			p.global_position += Vector3(1.0, 0, 0))
		1: _next(20, func():
			_is("and starts with it", run.started and run.time > 0.0)
			GameMenus.open_bag(arena.menu, p, arena)
			notes.t = run.time)
		2: _next(20, func():
			_is("a menu stops an ordinary run's clock", absf(run.time - notes.t) < 0.08 and run.real > run.time)
			var rows: Array = GameMenus._bag_root(arena.menu, p, arena).map(func(e): return e.text)
			_is("This run is in the menu, New game isn't", rows.has("This run") and not rows.has("New game..."))
			arena.menu.close()
			arena.travel_to_region(p, SaltmereFlats.ID))
		3: _next(60, func():
			_is("out in the field the ember burns", arena.zone == "field" and run.ember < ChallengeRun.EMBER_FULL)
			run.ember = 40.0
			notes.kind = arena.progress.equipment.weapon.weapon.family
			var e: Enemy = arena.spawn_test_enemy("Gristlehop", Enums.Variant.ELITE)
			e.receive({"damage": 99999, "crit": false, "blocked": false})
			run.fickle = 0.0)
		4: _next(10, func():
			_is("an Elite feeds it", run.ember > 50.0)
			_is("the weapon turns", arena.progress.equipment.weapon.weapon.family != notes.kind and p.weapon.family == arena.progress.equipment.weapon.weapon.family)
			_is("and there is still only one", arena.progress.inventory.weapons().size() == 1)
			arena.progress.quests_done[GateSiege.FLAG] = true)
		5: _next(5, func():
			_is("a split is marked and shown", run.splits.size() == 1 and "ahead" in ChallengeHud.split_line(arena.director)[0])
			arena.autosave()
			_enter(null))
		6: _next(20, func():
			_is("a saved run goes on where it was", arena._in_camp() and run.sittings == 2 and run.splits.size() == 1 and run.started)
			arena.travel_to_region(p, SaltmereFlats.ID))
		7: _next(30, func():
			run.ember = 0.01)
		8: _next(10, func():
			_is("when the ember goes out, so do you", p.is_dead() and run.knockouts == 1)
			_is("and with One Life the run is over, its save gone", run.state == ChallengeRun.State.OVER and not SaveService.exists(RUN)))
		9: _next(5, func():
			arena.director._end_t = 0.001)
		10: _next(10, func():
			_is("the result stands over a stopped world", is_instance_valid(arena.director.result) and paused)
			_is("it says how far you came", ChallengeResult.verdict(run, {}) == "You fell on the way to Sluiceguard.")
			paused = false
			_enter({&"glass": 1}))
		11: _next(20, func():
			run.started = true
			var p2: PlayerProgress = arena.progress
			p2.quests_done[GateSiege.FLAG] = true
			p2.kills[&"sluiceguard"] = 1
			p2.kills[&"spire_leviathan"] = 1)
		12: _next(5, func():
			_is("the boss down ends the run as won", run.state == ChallengeRun.State.DONE and is_finite(ChallengeRecords.best_time(run.key())))
			_is("the coat for it is yours", Coats.owns(arena.progress, &"cinder"))
			arena.director._end_t = 0.001)
		13: _next(10, func():
			_is("won: the result is up", is_instance_valid(arena.director.result))
			paused = false
			arena.free()
			_is("leaving the game leaves no run behind", ChallengeRun.current == null)
			_clean()
			for k in checks:
				print(("PASS " if checks[k] else "FAIL ") + k)
			quit(0 if checks.values().all(func(v): return v) else 1))
	return false


func _picture() -> bool:
	if step == 5:
		return true
	var run: ChallengeRun = arena.progress.challenge
	match step:
		0: _next(20, func():
			run.started = true
			run.time = 655.2
			run.real = 700.0
			if view in ["hud", "pause"]:
				arena.travel_to_region(arena.player, SaltmereFlats.ID))
		1: _next(90, func():
			run.ember = 17.0 if view == "hud" else 70.0
			run.fickle = 24.0
			arena.progress.quests_done[GateSiege.FLAG] = true
			run.time = 590.3
			if view in ["won", "lost"]:
				arena.progress.kills[&"sluiceguard"] = 1)
		2: _next(5, func():
			if view == "pause":
				GameMenus.open_bag(arena.menu, arena.player, arena)
				arena.menu.push(run.title(), func(): return ChallengePages.run_page(arena.menu, arena.progress, arena))
			elif view == "lost":
				run.time = 1100.0
				arena.director.lose()
			elif view == "won":
				run.time = 1477.1
				run.real = 1561.0
				arena.progress.level = 14
				arena.progress.kills[&"spire_leviathan"] = 1)
		3: _next(5, func():
			if view in ["won", "lost"]:
				arena.director._end_t = 0.001)
		4: _next(60, func():
			_shoot()
			paused = false
			arena.free()
			_clean())
	return false
