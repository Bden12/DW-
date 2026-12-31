extends TestCase
## Step 691: Options as tabs and wide rows.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.open("Menu", func(): return [{"text": "x"}])
	GameMenus.open_options(m)
	return m


func _done(m: MenuScreen) -> void:
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func _key(code: int, shift := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.physical_keycode = code as Key
	ev.shift_pressed = shift
	ev.pressed = true
	return ev


func test_every_option_sits_on_one_tab() -> void:
	var all: Array = []
	for tab in OptionsView.TAB_CONTROLS:
		var rows := OptionsView.tab_options(tab)
		check(not rows.is_empty(), "%s has rows" % OptionRows.TABS[tab])
		all.append_array(rows.map(func(e): return e.text))
	eq(all.size(), OptionRows.options().size())
	for e in OptionRows.options():
		check(all.has(e.text), "%s is on a tab" % e.text)


func test_the_pause_menu_tabs_and_binding_pages() -> void:
	var m := _menu()
	var view: OptionsView = m._view
	eq(view.tab, 0)
	eq(view.texts()[0], "Master volume")
	check(not m._card.visible, "the view has its own help panel")
	m._input(_key(KEY_TAB))
	eq(view.tab, 1)
	eq(view.texts()[0], "Pause when away")
	m._input(_key(KEY_TAB, true))
	m._input(_key(KEY_TAB, true))
	eq(view.tab, 3, "round the ends")
	eq(view.texts()[0], "Keyboard: actions")
	m._input(_key(KEY_ENTER))
	eq(m._stack[-1].title, "Keyboard and mouse".capitalize())
	eq((m._view as OptionsView).tab, 3, "a binding page keeps Controls lit")
	check((m._view as OptionsView).count() > 5, "the key rows")
	m._input(_key(KEY_ESCAPE))
	eq((m._view as OptionsView).texts()[0], "Keyboard: actions", "Back returns to the Controls tab")
	m._input(_key(KEY_ENTER))
	m._input(_key(KEY_TAB))
	view = m._view
	eq(m._stack[-1].title, "Options", "another tab leaves the binding page")
	eq([view.tab, view.strip.current, view.texts()[0]], [0, 0, "Master volume"])
	m._input(_key(KEY_ESCAPE))
	check(m._card.visible, "the card is back on the menu under it")
	_done(m)


func test_arrows_move_and_change_a_value() -> void:
	var path := GameSettings.path
	var before := GameSettings.values.duplicate()
	GameSettings.path = "user://test691_settings.cfg"
	GameSettings.set_value("master", 0.5)
	var m := _menu()
	var view: OptionsView = m._view
	m._input(_key(KEY_RIGHT))
	eq(view._entries[0].tag, "60%")
	m._input(_key(KEY_DOWN))
	eq(view.focus, 1)
	m._input(_key(KEY_END))
	eq(view.focus, view.count() - 1)
	m._input(_key(KEY_DOWN))
	eq(view.focus, 0, "wraps")
	_done(m)
	DirAccess.remove_absolute(GameSettings.path)
	GameSettings.values = before
	GameSettings.apply()
	GameSettings.path = path
