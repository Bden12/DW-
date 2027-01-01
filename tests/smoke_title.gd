extends SceneTree
## Bot run of the title screen (GDD 15) with real key presses, on a scratch save and settings
## file (the player's own are never touched):
##   godot --headless --path . --script res://tests/smoke_title.gd
## Prints PASS/FAIL per check; tools/sh/check.sh --smoke runs it after the arena bot.

# One file per run: sessions on one PC share user://, and two title runs at once erased each other's save (step 417).
var SAVE := "user://smoke_title_save_%d.json" % OS.get_process_id()
var RUN := "user://smoke_title_run_%d.json" % OS.get_process_id()
var CFG := "user://smoke_title_settings_%d.cfg" % OS.get_process_id()

var title: TitleScreen
var t := 0.0
var step := 0
var checks := {}
var new_chosen := false
var cont_chosen := false
var run_chosen: ChallengeRun
var master_before := 0.0


var _audit: InterpAudit   # INTERP_AUDIT=1: lists nodes moved in the wrong kind of frame


func _finalize() -> void:
	if _audit != null:
		_audit.report()


func _initialize() -> void:
	if OS.get_environment("INTERP_AUDIT") == "1":
		_audit = InterpAudit.new(self)
	SaveService.erase(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	GameSettings.path = CFG
	GameSettings.load_from(CFG)
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	SliceContent.starter_kit(p)
	p.level = 6
	SaveService.save(p, SAVE)
	_boot()


func _boot() -> void:
	if is_instance_valid(title):
		title.queue_free()
	title = load("res://scenes/title.tscn").instantiate()
	title.save_path = SAVE
	title.run_path = RUN
	title.live = false
	title.ready.connect(func():
		title.ui.continue_chosen.connect(func(): cont_chosen = true)
		title.ui.new_game_chosen.connect(func(): new_chosen = true))
	root.add_child(title)


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	var up: InputEventKey = e.duplicate()
	up.pressed = false
	Input.parse_input_event(up)


func _texts() -> Array:
	return title.ui._rows.map(func(r): return r.entry.text)


func _focused() -> String:
	var ui := title.ui
	return ui._rows[ui._focus].entry.text if not ui._rows.is_empty() else ""


## Runs `what` once `t` passes `at`, then moves on.
func _at(at: float, what: Callable) -> void:
	if t >= at:
		what.call()
		step += 1
		t = 0.0


func _process(delta: float) -> bool:
	t += delta
	var ui := title.ui
	match step:
		0: _at(1.0, func():
			checks["boots on the attract screen"] = ui.state == TitleUI.State.ATTRACT and ui._rows.is_empty()
			checks["the hero is the save's creature"] = title.hero != null and title.hero.id == &"pyrefang"
			_key(KEY_SPACE))
		1: _at(1.5, func():
			checks["any key opens the menu"] = ui.state == TitleUI.State.MENU
			checks["Continue first and focused"] = _texts() == ["Continue", "New Game", "Challenge Runs", "Options", "Compendium", "Credits", "Quit"] \
				and _focused() == "Continue"
			checks["the card shows the save"] = ui._card_box.get_children().any(
				func(c): return c is Label and c.text == "Pyrefang")
			_key(KEY_DOWN)
			_key(KEY_DOWN)
			_key(KEY_DOWN)
			_key(KEY_ENTER))
		2: _at(0.6, func():
			checks["Options opens"] = ui._heading.text == "OPTIONS" and ui._view != null and ui._view.count() == 9
			_key(KEY_TAB)
			Input.flush_buffered_events()   # read at once, not next frame
			checks["Tab goes to the next tab"] = ui._view.tab == 1 and ui._view.count() == 9
			_key(KEY_TAB)
			_key(KEY_TAB)
			Input.flush_buffered_events()
			checks["the Controls tab is last"] = ui._view.tab == 3 and ui._view.texts().has("Gamepad layout")
			_key(KEY_TAB)
			Input.flush_buffered_events()
			master_before = GameSettings.get_value("master")
			_key(KEY_RIGHT))
		3: _at(0.3, func():
			checks["right turns a volume up a step"] = absf(GameSettings.get_value("master") - minf(master_before + 0.1, 1.0)) < 0.001
			_key(KEY_LEFT)
			_key(KEY_LEFT)
			_key(KEY_ESCAPE))
		4: _at(0.6, func():
			var cfg := ConfigFile.new()
			checks["leaving Options saves them"] = cfg.load(CFG) == OK \
				and absf(float(cfg.get_value("options", "master", -1.0)) - (master_before - 0.1)) < 0.001
			checks["back on the main menu, on Options"] = _texts().size() == 7 and _focused() == "Options"
			_key(KEY_UP)
			_key(KEY_UP)
			_key(KEY_ENTER))
		5: _at(0.6, func():
			checks["New game over a save warns first"] = ui._heading.text == "START A NEW GAME?" \
				and _focused() == "Keep my save" and not new_chosen
			_key(KEY_ENTER))
		6: _at(0.6, func():
			checks["Keep my save goes back and keeps it"] = _texts().size() == 7 and SaveService.exists(SAVE)
			_key(KEY_ENTER)
			_key(KEY_DOWN))
		7: _at(0.5, func():
			checks["the erase choice is red (danger)"] = _focused() == "Erase and start over" \
				and ui._rows[ui._focus].entry.get("danger", false)
			_key(KEY_ENTER))
		8: _at(1.4, func():
			checks["erasing starts a new game"] = new_chosen and not SaveService.exists(SAVE)
			checks["and fades out"] = ui._fade.color.a > 0.95
			_boot())
		9: _at(1.0, func():
			_key(KEY_ENTER))
		10: _at(1.5, func():
			checks["without a save New Game comes first"] = _texts() == ["New Game", "Challenge Runs", "Options", "Compendium", "Credits", "Quit"]
			_key(KEY_ESCAPE))
		11: _at(1.2, func():
			checks["Esc on the main menu goes back to the attract screen"] = ui.state == TitleUI.State.ATTRACT
			checks["menu sounds played"] = Sfx.played.get("ui_move", 0) > 0 and Sfx.played.get("ui_confirm", 0) > 0 \
				and Sfx.played.get("ui_back", 0) > 0 and Sfx.played.get("ui_start", 0) > 0
			# Step 486: a damaged save, with its backup.
			var p := PlayerProgress.new()
			p.form_id = &"pyrefang"
			SliceContent.starter_kit(p)
			for lv in [6, 7]:
				p.level = lv
				SaveService.save(p, SAVE)
			var f := FileAccess.open(SAVE, FileAccess.WRITE)
			f.store_string("{ cut off")
			f.close()
			cont_chosen = false
			_boot())
		12: _at(1.0, func():
			_key(KEY_ENTER))
		13: _at(1.5, func():
			checks["a damaged save offers its backup first"] = _focused() == "Restore Backup" and title.hero.id == &"pyrefang"
			_key(KEY_ENTER))
		14: _at(0.6, func():
			var back := SaveService.load_progress(SAVE)
			checks["and goes on from it"] = cont_chosen and back != null and back.level == 6
			_boot())
		15: _at(1.0, func():
			_key(KEY_ENTER))
		16: _at(1.5, func():   # step 545: the Challenge Runs pages
			title.ui.run_chosen.connect(func(r): run_chosen = r)
			_key(KEY_DOWN)
			_key(KEY_DOWN)
			_key(KEY_ENTER))
		17: _at(0.6, func():
			checks["Challenge Runs opens on Speedrun, every challenge listed"] = ui._heading.text == "CHALLENGE RUNS" \
				and _focused() == "Speedrun" and _texts().size() == ChallengeRules.PRESETS.size() + 3
			_key(KEY_DOWN)
			_key(KEY_DOWN)
			_key(KEY_ENTER))
		18: _at(0.6, func():
			checks["Humble Arms has a setup page"] = ui._heading.text == "HUMBLE ARMS" and _texts() == ["Start run", "Finish line", "Weapon tier", "Back"]
			_key(KEY_DOWN)
			_key(KEY_RIGHT)
			_key(KEY_DOWN)
			_key(KEY_LEFT))
		19: _at(0.4, func():
			checks["left and right set the finish line and the tier"] = ui.challenges.draft.finish == &"hollow" and ui.challenges.draft.rules == {&"tier": 2}
			_key(KEY_UP)
			_key(KEY_UP)
			_key(KEY_ENTER))
		20: _at(0.4, func():
			checks["Start run leaves with that run, the story save untouched"] = run_chosen != null and run_chosen.key() == "hollow/tier2" \
				and ChallengeRun.entering and ChallengeRun.launch == run_chosen and SaveService.exists(SAVE)
			ChallengeRun.entering = false
			ChallengeRun.launch = null
			for k in checks:
				print(("PASS " if checks[k] else "FAIL ") + k)
			SaveService.erase(SAVE)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + SaveService.BROKEN))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
			quit(0 if checks.values().all(func(v): return v) else 1))
	return false
