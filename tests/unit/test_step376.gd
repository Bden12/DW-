extends TestCase
## Step 376 (UI polish U4): Options in the pause menu, built from the same list as the title screen's.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _done(m: MenuScreen) -> void:
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func _key(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.physical_keycode = code as Key
	ev.pressed = true
	return ev


## Settings and bindings go to scratch files; returns a callable that puts everything back.
func _scratch() -> Callable:
	var settings := GameSettings.path
	var controls := PlayerInput.path
	var before := GameSettings.values.duplicate()
	GameSettings.path = "user://test376_settings.cfg"
	PlayerInput.path = "user://test376_controls.cfg"
	return func():
		PlayerInput.reset()
		DirAccess.remove_absolute(GameSettings.path)
		DirAccess.remove_absolute(PlayerInput.path)
		GameSettings.values = before
		GameSettings.apply()
		GameSettings.path = settings
		PlayerInput.path = controls


func _row(m: MenuScreen, text: String) -> int:
	for i in m._entries.size():
		if m._entries[i].text == text:
			return i
	return -1


func test_both_pages_list_the_same_options() -> void:
	var title := TitleUI.new()
	var m := _menu()
	var t: Array = title._options_page().map(func(e): return e.text)
	var g: Array = GameMenus.options_page(m).map(func(e): return e.text)
	eq(t, g.slice(0, g.size() - 1), "the same options; the pause list adds Controls")
	eq(g.size(), 24, "23 options and Controls")
	for tab in OptionsView.TAB_CONTROLS:
		eq(title._options_page(tab).map(func(e): return e.text), GameMenus.options_page(m, tab).map(func(e): return e.text), "tab %d" % tab)
	var tc: Array = title._controls_page().map(func(e): return e.text)
	var gc: Array = GameMenus.controls_page(m).map(func(e): return e.text)
	eq(tc, gc)
	title.free()
	_done(m)


func test_left_right_and_select_change_apply_and_save() -> void:
	var back := _scratch()
	GameSettings.set_value("colorblind", 0)
	GameSettings.set_value("master", 0.5)
	var m := _menu()
	m.open("Menu", func(): return [{"text": "x"}])
	m.push("Options", func(): return GameMenus.options_page(m))
	var i := _row(m, "Master volume")
	eq(m._entries[i].tag, "50%")
	m._entries[i].on_step.call(1)
	m.refresh()
	eq(m._entries[i].tag, "60%")
	var i_blind := _row(m, "Colorblind")
	m._pending_focus = i_blind
	m._input(_key(KEY_RIGHT))
	eq(int(GameSettings.get_value("colorblind")), 1, "right steps the focused row")
	eq(m._focused_index(), i_blind, "the cursor stays")
	m._input(_key(KEY_LEFT))
	eq(int(GameSettings.get_value("colorblind")), 0)
	m._entries[i_blind].action.call()
	eq(int(GameSettings.get_value("colorblind")), 1, "Select steps it")
	var cfg := ConfigFile.new()
	eq(cfg.load(GameSettings.path), OK, "saved at once")
	eq(int(cfg.get_value("options", "colorblind", -1)), 1)
	_done(m)
	back.call()


func test_rebinding_in_the_menu_takes_the_input() -> void:
	var back := _scratch()
	PlayerInput.reset()
	var m := _menu()
	m.open("Menu", func(): return [{"text": "x"}])
	m.push("Keyboard", func(): return GameMenus.binds_page(m, "key", false))
	var depth := m._stack.size()
	var i := _row(m, "Jump")
	check(i >= 0, "a Jump row")
	m._entries[i].action.call()
	m.refresh()
	check(m.is_capturing(), "waiting")
	eq(m._entries[i].tag, "press a key...")
	m._input(_key(KEY_ESCAPE))
	check(not m.is_capturing(), "Esc cancels")
	eq(m._stack.size(), depth, "and does not go back a page")
	m._entries[i].action.call()
	m._input(_key(KEY_I))   # the menu button itself: it binds, it does not close the menu
	check(not m.is_capturing(), "bound")
	check(m.visible, "the menu stays open")
	eq(PlayerInput.bindings.jump.key, [PlayerInput.key_spec(KEY_I)])
	eq(m._entries[i].tag, PlayerInput.describe("jump", "key"))
	_done(m)
	back.call()
