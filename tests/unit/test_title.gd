extends TestCase
## The title screen (GDD 15): its menu, the Continue card, options, the save summary, the theme.

const SAVE := "user://test_title_save.json"
const CFG := "user://test_title_settings.cfg"


func test_main_menu_order() -> void:
	eq(TitleUI.main_ids(true), ["continue", "new", "challenge", "options", "compendium", "credits", "quit"], "with a save, Continue comes first")
	eq(TitleUI.main_ids(false), ["new", "challenge", "options", "compendium", "credits", "quit"], "without one there's no Continue")


func test_save_summary() -> void:
	SaveService.erase(SAVE)
	eq(SaveService.summary(SAVE), {}, "no save, no summary")
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	p.level = 9
	p.mode = Enums.Mode.HARD
	p.gold = 321
	p.shards_banked = 40
	p.shards_carried = 2
	p.dungeon_records[&"drowned_spire"] = {"best_time": 612.5, "best_mode": 1}
	SaveService.save(p, SAVE)
	var s := SaveService.summary(SAVE)
	eq(s.form, &"pyrefang", "the form")
	eq(s.level, 9, "the level")
	eq(s.mode, Enums.Mode.HARD, "the mode")
	eq(s.gold, 321, "gold")
	eq(s.shards, 42, "banked and carried shards")
	near(s.best_time, 612.5, 0.001, "the best run")
	check(s.saved_at > 0, "when it was saved")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	eq(SaveService.summary(SAVE), {}, "a broken save gives no summary (no Continue)")
	SaveService.erase(SAVE)


func test_continue_card() -> void:
	var s := {"form": &"cindrel", "level": 7, "mode": 0, "gold": 1240, "shards": 86, "best_time": 754.3, "saved_at": 1000.0}
	var lines := TitleUI.card_lines(s, 1000.0 + 3 * 3600.0)
	eq(lines[0], "Cindrel", "the creature's name")
	check("Level 7" in lines[1] and "Normal" in lines[1], "level and mode")
	check("1240" in lines[2] and "86" in lines[2], "gold and shards")
	check(DungeonRun.format_time(754.3) in lines[3], "the best time")
	eq(lines[-1], "Saved 3 hours ago", "when")
	s.best_time = INF
	check("not yet cleared" in TitleUI.card_lines(s, 1000.0)[3], "no record yet")


func test_ago() -> void:
	eq(TitleUI.ago(100.0, 130.0), "just now")
	eq(TitleUI.ago(0.0, 60.0), "1 minute ago")
	eq(TitleUI.ago(0.0, 600.0), "10 minutes ago")
	eq(TitleUI.ago(0.0, 3600.0), "1 hour ago")
	eq(TitleUI.ago(0.0, 86400.0 * 1.5), "yesterday")
	eq(TitleUI.ago(0.0, 86400.0 * 4), "4 days ago")
	eq(TitleUI.ago(500.0, 100.0), "just now", "a clock that went backwards")


func test_settings() -> void:
	var keep := GameSettings.values.duplicate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	GameSettings.load_from(CFG)
	eq(GameSettings.values, GameSettings.DEFAULTS, "no file: the defaults")
	GameSettings.set_value("music", 3.0)
	eq(GameSettings.get_value("music"), 1.0, "volumes are clamped")
	GameSettings.set_value("music", 0.5)
	GameSettings.step_volume("music", -1)
	near(GameSettings.get_value("music"), 0.4, 0.0001, "a step is 10%")
	for i in 8:
		GameSettings.step_volume("music", -1)
	eq(GameSettings.get_value("music"), 0.0, "and stops at silence")
	GameSettings.set_value("shake", 1.0)
	GameSettings.step_shake(1)
	eq(GameSettings.SHAKE_NAMES[GameSettings.shake_index()], "Reduced", "Full → Reduced")
	near(CameraRig.shake_scale, 0.5, 0.0001, "the camera shakes half as hard")
	GameSettings.step_shake(1)
	GameSettings.step_shake(1)
	eq(GameSettings.SHAKE_NAMES[GameSettings.shake_index()], "Full", "Off wraps back to Full")
	GameSettings.set_value("fullscreen", true)
	check(GameSettings.save_to(CFG), "settings save")
	GameSettings.load_from(CFG)
	eq(GameSettings.get_value("fullscreen"), true, "and load")
	eq(GameSettings.get_value("music"), 0.0, "every value")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	GameSettings.values = keep
	GameSettings.apply_key("shake")


func test_title_theme_loops() -> void:
	var b := TitleTheme.render(0.6)
	eq(b.size(), int(0.6 * TitleTheme.CHORDS.size() * TitleTheme.RATE), "four chords long")
	var peak := 0.0
	var energy := 0.0
	for x in b:
		peak = maxf(peak, absf(x))
		energy += x * x
	check(peak <= 0.56 and peak > 0.4, "levelled, no clipping (%.2f)" % peak)
	check(energy / b.size() > 0.002, "not silent")
	check(absf(b[0] - b[b.size() - 1]) < 0.06, "the loop point doesn't click (%.3f)" % absf(b[0] - b[b.size() - 1]))


func test_world_look_shared() -> void:
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	WorldLook.apply(env, sun, 1.0)
	eq(env.background_color, WorldLook.OUTDOOR_LOOK[0], "outdoors: the outdoor background")
	near(sun.light_energy, WorldLook.OUTDOOR_LOOK[6], 0.0001, "and the warm sun")
	WorldLook.apply(env, sun, 0.0)
	near(env.fog_density, WorldLook.DUNGEON_LOOK[4], 0.0001, "the Spire's fog")
	sun.free()


## Step 497: with live = false the title is ready at once, with every sound loaded.
func test_ready_at_once_with_every_sound() -> void:
	var sounds: Dictionary = SfxSynth._cache.duplicate()
	var masks: Dictionary = FieldArea._masks.duplicate()
	var terrains: Dictionary = FieldArea._terrains.duplicate()
	SfxSynth._cache.clear()
	FieldArea._masks.clear()
	FieldArea._terrains.clear()
	var title: TitleScreen = load("res://scenes/title.tscn").instantiate()
	title.save_path = SAVE
	title.live = false
	tree.root.add_child(own(title))
	check(not title.loading and title.ui != null and title.field != null and title.camera != null, "ready as soon as it is added")
	var missing := SfxSynth.prewarm_list().filter(func(s): return not SfxSynth._cache.has("%s#%d#%s" % [s[0], s[1], SfxSynth.use_baked]))
	eq(missing, [], "every variant of every sound is loaded")
	# The warming steps fill the very entries the valley then uses (a second one would mean the warm-up missed).
	eq(FieldArea._masks.size(), 1, "one ground mask")
	eq(FieldArea._terrains.size(), 1, "one terrain")
	SfxSynth._cache.merge(sounds)
	FieldArea._masks.merge(masks)
	FieldArea._terrains.merge(terrains)


func test_sound_slices_cover_the_list() -> void:
	var list := SfxSynth.prewarm_list().slice(0, 7)
	var at := 0
	var slices := 0
	while at < list.size():
		var next := SfxSynth.prewarm_some(list, at, 0.0)
		check(next > at, "a slice always moves on")
		at = next
		slices += 1
	eq(slices, 7, "no budget: one sound a slice")
	eq(SfxSynth.prewarm_some(list, 0, INF), 7, "no limit: all at once")


## The first frames: nothing the boot scene touches may pull the game's scripts in before the screen is drawn.
func test_loading_screen_stays_light() -> void:
	eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/boot.tscn", "the game starts at the boot scene")
	for path in ["res://scripts/ui/boot.gd", "res://scripts/ui/loading_screen.gd"]:
		var code := ""
		for line in FileAccess.get_file_as_string(path).split("\n"):
			code += line.get_slice("#", 0) + "\n"
		for c in ProjectSettings.get_global_class_list():
			var word := RegEx.create_from_string("\\b%s\\b" % c["class"])
			check(word.search(code) == null, "%s must not name %s" % [path.get_file(), c["class"]])
	var screen := load("res://scripts/ui/loading_screen.gd") as GDScript
	var k := screen.get_script_constant_map()
	for pair in [["INK", UiStyle.INK], ["AQUA", UiStyle.AQUA], ["DEEP", UiStyle.DEEP], ["TEXT", UiStyle.TEXT], ["DIM", UiStyle.DIM]]:
		eq(k[pair[0]], pair[1], "the loading screen's %s is UiStyle's" % pair[0])
