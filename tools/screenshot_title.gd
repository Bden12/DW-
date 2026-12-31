extends SceneTree
## Renders the title screen (GDD 15) and saves a PNG:
##   attract — the logo and "Press any button"
##   menu    — the main menu with a save (Continue focused, its card showing)
##   fresh   — the main menu with no save (New Game first)
##   options — the Options page (Effects focused)
##   binds   — the keyboard rebinding page
##   confirm — New Game over a save: the red warning
##   credits — the Credits page
##   runs / run_setup / run_custom / run_records / run_confirm — step 545: the Challenge Runs pages (a run in progress, some records)
##   broken  — a damaged save: Restore Backup
##   newer   — a save from a newer version
##   tools/sh/render.sh screenshot_title menu out.png

var title: TitleScreen
var view := "menu"
var out_path := "user://title.png"
var t := 0.0
var stage := 0
const SAVE := "user://title_shot_save.json"
const RUN := "user://title_shot_run.json"
const BOOK := "user://title_shot_records.json"


func _initialize() -> void:
	GameSettings.ensure_loaded()   # step 387: TEXT_SIZE=0|1|2 renders that Text size (never saved)
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	SaveService.erase(SAVE)
	if view != "fresh":
		var p := PlayerProgress.new()
		p.form_id = &"cindrel"
		SliceContent.starter_kit(p)
		p.level = 7
		p.gold = 1240
		p.shards_banked = 86
		p.dungeon_records[&"drowned_spire"] = {"best_time": 754.3, "best_mode": 0}
		SaveService.save(p, SAVE)
		if view == "broken":
			SaveService.save(p, SAVE)
		if view in ["broken", "newer"]:
			var f := FileAccess.open(SAVE, FileAccess.WRITE)
			f.store_string("{" if view == "broken" else JSON.stringify({"version": SaveService.VERSION + 1}))
			f.close()
	if view.begins_with("run"):
		_runs()
	title = load("res://scenes/title.tscn").instantiate()
	title.save_path = SAVE
	title.run_path = RUN
	title.live = false
	root.add_child(title)


## Step 545: a run half-way and a record book with a few rows.
func _runs() -> void:
	ChallengeRecords.file = BOOK
	ChallengeRecords.forget()
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	SliceContent.starter_kit(p)
	p.level = 15
	for row in [[&"speedrun", &"spire", 1312.6], [&"ember", &"spire", 1504.8], [&"humble", &"spire", 1710.2], [&"speedrun", &"hollow", 4127.3], [&"nothing", &"spire", 0.0]]:
		var r := ChallengeRun.make(row[0], row[1])
		ChallengeRecords.begin(r)
		var all := ChallengeRules.splits(r.finish)
		for i in all.size() if row[2] > 0.0 else 1:
			r.time = maxf(row[2], 900.0) * (i + 1.0) / all.size()
			r.splits.append({"id": all[i].id, "time": r.time})
			ChallengeRecords.gold(r)
		if row[2] > 0.0:
			ChallengeRecords.finish(r, p)
		else:
			ChallengeRecords.fall(r)
	var run := ChallengeRun.make(&"nothing")
	run.time = 512.4
	run.started = true
	run.splits = [{"id": &"spire_gate", "time": 498.0}]
	run.outfit(p)
	SaveService.save(p, RUN)


func _run_page() -> void:
	var ui := title.ui
	ui._set_focus(TitleUI.main_ids(true).find("challenge"))
	ui._activate()
	var at := func(text: String): return ui._rows.find_custom(func(r): return r.entry.text == text)
	match view:
		"runs":
			ui._set_focus(at.call("Last Ember"))
		"run_setup":
			ui._set_focus(at.call("Humble Arms"))
			ui._activate()
		"run_custom":
			ui._set_focus(at.call("Custom Run"))
			ui._activate()
			ui.challenges.draft.rules = ChallengeRules.clean({&"one_life": 1, &"sworn": 5, &"ember": 1})
		"run_records":
			ui._set_focus(at.call("Records"))
			ui._activate()
		"run_confirm":
			ui._set_focus(at.call("Speedrun"))
			ui._activate()
			ui._activate()


func _process(delta: float) -> bool:
	t += delta
	var ui := title.ui
	if stage == 0 and t > 1.0:
		stage = 1
		if view != "attract":
			ui._enter_menu()
	elif stage == 1 and t > 3.2:
		stage = 2
		if view.begins_with("run"):
			_run_page()
		match view:
			"options":
				ui._set_focus(ui.main_ids(true).find("options"))
				ui._activate()
			"binds":
				ui._set_focus(ui.main_ids(true).find("options"))
				ui._activate()
				ui._to_tab(OptionsView.TAB_CONTROLS)
				ui._view._entries[0].action.call()
			"confirm":
				ui._set_focus(ui.main_ids(true).find("new"))
				ui._activate()
			"credits":
				ui._set_focus(ui.main_ids(true).find("credits"))
				ui._activate()
	elif stage == 2 and t > 3.6:
		stage = 3
		if view == "options":
			if OS.get_environment("TAB") != "":   # TAB=0..3: another tab
				ui._to_tab(int(OS.get_environment("TAB")))
			ui._view.move_to(int(OS.get_environment("ROW")) if OS.get_environment("ROW") != "" else 2)   # ROW=6: another row
	elif stage == 3 and t > (6.0 if view == "attract" else 5.0):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		SaveService.erase(SAVE)
		SaveService.erase(RUN)
		SaveService._remove(BOOK)
		return true
	return false
