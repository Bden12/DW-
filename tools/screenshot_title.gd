extends SceneTree
## Renders the title screen (GDD 15) and saves a PNG:
##   attract — the logo and "Press any button"
##   menu    — the main menu with a save (Continue focused, its card showing)
##   fresh   — the main menu with no save (New Game first)
##   options — the Options page (Effects focused)
##   binds   — the keyboard rebinding page
##   confirm — New Game over a save: the red warning
##   credits — the Credits page
##   broken  — a damaged save: Restore Backup
##   newer   — a save from a newer version
##   tools/sh/render.sh screenshot_title menu out.png

var title: TitleScreen
var view := "menu"
var out_path := "user://title.png"
var t := 0.0
var stage := 0
const SAVE := "user://title_shot_save.json"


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
	title = load("res://scenes/title.tscn").instantiate()
	title.save_path = SAVE
	title.live = false
	root.add_child(title)


func _process(delta: float) -> bool:
	t += delta
	var ui := title.ui
	if stage == 0 and t > 1.0:
		stage = 1
		if view != "attract":
			ui._enter_menu()
	elif stage == 1 and t > 3.2:
		stage = 2
		match view:
			"options":
				ui._set_focus(ui.main_ids(true).find("options"))
				ui._activate()
			"binds":
				ui._open_page({"id": "bind_key", "heading": "KEYBOARD AND MOUSE", "build": func(): return ui._bind_page("key"), "compact": true, "tight": true})
			"confirm":
				ui._set_focus(ui.main_ids(true).find("new"))
				ui._activate()
			"credits":
				ui._set_focus(ui.main_ids(true).find("credits"))
				ui._activate()
	elif stage == 2 and t > 3.6:
		stage = 3
		if view == "options":
			ui._set_focus(int(OS.get_environment("ROW")) if OS.get_environment("ROW") != "" else 2)   # ROW=6: another row
	elif stage == 3 and t > (6.0 if view == "attract" else 5.0):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		SaveService.erase(SAVE)
		return true
	return false
