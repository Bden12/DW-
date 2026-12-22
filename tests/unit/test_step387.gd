extends TestCase
## Step 387 (UI polish U8): the Text size option. Normal is untouched; bigger sizes apply at once and stay in their boxes.


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## Sets the size for a test; the returned callable puts the player's own back.
func _size(i: int) -> Callable:
	var before := int(GameSettings.get_value("text_size"))
	GameSettings.set_value("text_size", i)
	return func(): GameSettings.set_value("text_size", before)


func test_setting_clamps_cycles_and_saves() -> void:
	var back := _size(9)
	eq(int(GameSettings.get_value("text_size")), 2, "clamped")
	GameSettings.step_choice("text_size", 1)
	eq(int(GameSettings.get_value("text_size")), 0, "Larger wraps to Normal")
	GameSettings.set_value("text_size", 1)
	var file := "user://test387_settings.cfg"
	GameSettings.save_to(file)
	var cfg := ConfigFile.new()
	eq(cfg.load(file), OK)
	eq(int(cfg.get_value(GameSettings.SECTION, "text_size")), 1)
	DirAccess.remove_absolute(file)
	check(OptionRows.options().any(func(r): return r.text == "Text size"), "listed in Options")
	back.call()


func test_normal_sizes_are_unchanged_and_others_scale() -> void:
	var back := _size(0)
	for n in [11, 13, 16, 19, 32, 128]:
		eq(UiStyle.px(n), n)
	var box := Control.new()
	var l := UiStyle.label(box, "x", 16)
	eq(l.get_theme_font_size("font_size"), 16)
	for step in [[1, 18], [2, 21], [0, 16]]:
		GameSettings.set_value("text_size", step[0])
		UiStyle.rescale(box)
		eq(l.get_theme_font_size("font_size"), step[1], "text already on screen follows")
	box.free()
	back.call()


func test_hud_is_as_built_at_normal_and_stays_on_screen_at_larger() -> void:
	var back := _size(0)
	var hud := Hud.new()
	_root().add_child(hud)
	eq(hud._weapon.position.y, Hud.LOADOUT_Y - 2.0)
	eq((hud._slots[0][0] as Control).position, Vector2(444, 828))
	eq((hud._slots[0][0] as Control).custom_minimum_size, Vector2(172, 54))
	eq(hud._timer_box.position.y, 304.0)
	eq(hud._name.position.y, 14.0)
	GameSettings.set_value("text_size", 2)   # applied to a HUD already up
	var first: Control = hud._slots[0][0]
	var last: Control = hud._slots[3][0]
	check(first.position.x >= 0.0 and last.position.x + last.custom_minimum_size.x <= 1600.0, "slots across")
	check(first.position.y < 828.0, "slots move up to stay on screen")   # headless text heights are not real
	eq(hud._name.get_theme_font_size("font_size"), UiStyle.px(22))
	hud._siege_box.visible = true
	hud._siege_title.text = "WAVE 3 OF 5   ·   WARDHEART 80%   ·   SAP 12"
	hud._boss_box.visible = true
	hud._stack_top()
	check(hud._boss_box.position.y >= hud._siege_box.position.y + hud._siege_box.get_combined_minimum_size().y,
		"boss box under the siege box")
	check(hud._alarm_label.position.y >= hud._boss_box.position.y + hud._boss_box.get_combined_minimum_size().y,
		"alarm under both")
	GameSettings.set_value("text_size", 0)
	eq(first.position, Vector2(444, 828), "back to Normal, back in place")
	_root().remove_child(hud)
	hud.free()
	back.call()


func test_menu_pages_stay_inside_the_panel_at_larger() -> void:
	var back := _size(2)
	var m := MenuScreen.new()
	_root().add_child(m)
	m.pauses_tree = false
	m.open("Menu", func(): return [{"text": "x"}])
	for page in [["Options", func(): return GameMenus.options_page(m)], ["Controls", func(): return GameMenus.controls_page(m)]]:
		m.push(page[0], page[1])
		check(m._panel.get_combined_minimum_size().x <= MenuScreen.PANEL_RECT.size.x, "%s fits across" % page[0])
	eq(m._detail.get_theme_font_size("normal_font_size"), UiStyle.px(18))
	m.close()
	_root().remove_child(m)
	m.free()
	back.call()


func test_controls_list_takes_two_columns() -> void:
	check(GameMenus.controls_text().begins_with("[table=3]"), "one column")
	check(GameMenus.controls_text(2).begins_with("[table=6]"), "two columns")
