extends TestCase
## Step 465: the run panel wraps a Distorted run's long line at every text size instead of growing off the right edge.


func test_a_long_run_line_stays_on_the_screen() -> void:
	var before: Dictionary = GameSettings.values.duplicate(true)
	var d := Distortion.new()
	d.mode = Enums.Mode.NIGHTMARE
	d.mods.assign(Distortion.MODS.keys().slice(0, Distortion.mod_count(d.mode)))
	d.curses.assign(Distortion.CURSES.keys().slice(0, Distortion.curse_count(d.mode)))
	var hud := Hud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	for size in GameSettings.TEXT_SCALES.size():
		GameSettings.set_value("text_size", size)
		hud.apply_text_size()
		hud._timer.text = "Blightroot Hollow (Nightmare)  \n12:34.5  ·  best 10:00.0\n" + d.short_line()
		var box: PanelContainer = hud._timer_box
		check(box.position.x + box.get_combined_minimum_size().x <= 1600.0, "text size %d: %s wide at %s" % [size, box.get_combined_minimum_size().x, box.position.x])
	hud.free()
	GameSettings.values = before
