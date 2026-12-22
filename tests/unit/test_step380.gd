extends TestCase
## Step 380 (PLAN-ui-polish U3): the message log merges repeats and keeps important lines; the controls hint follows
## the device.

func _hud() -> Hud:
	var hud := Hud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	return hud


func test_a_repeat_is_counted_and_its_time_restarts() -> void:
	var hud := _hud()
	hud.message("Saved.", 5.0)
	hud._messages[0][1] = 1.0
	hud.message("Saved.", 5.0)
	hud.message("Saved.", 5.0)
	eq(hud._messages.size(), 1, "one line")
	eq(hud._messages[0][1], 5.0, "its time starts over")
	eq(Hud.log_line(hud._messages[0]), "Saved.  x3")
	hud.free()


func test_an_important_line_outlasts_a_flood() -> void:
	var hud := _hud()
	hud.message("Bag full!", 8.0, true)
	for i in 20:
		hud.message("Loot %d" % i)
	eq(hud._messages.size(), Hud.LOG_MAX, "the log stays at its size")
	eq(hud._messages[0][0], "Bag full!", "the important line is still there")
	check(Hud.log_line(hud._messages[0]).begins_with("!"), "and is marked without colour")
	eq(hud._messages[1][0], "Loot 15", "the oldest ordinary lines went")
	for i in 10:
		hud.message("Alarm %d" % i, 8.0, true)
	eq(hud._messages.size(), Hud.LOG_MAX, "all important: the oldest still goes")
	check(hud._messages.all(func(m): return m[4]), "and no ordinary line holds a place over one")
	hud.free()


func test_the_controls_hint_follows_the_device() -> void:
	PlayerInput.reset_device()
	var hud := _hud()
	eq(hud.help_hint(), ["H", "Controls"], "keyboard")
	var press := InputEventJoypadButton.new()
	press.pressed = true
	PlayerInput.note_event(press, "Xbox Controller")
	var hint := hud.help_hint()
	eq(hint, [PlayerInput.short_name("menu", "pad"), "Bag: Controls"], "a pad is pointed to the bag")
	hud.toggle_controls()
	eq(hud._controls_close.text, "%s to close" % hint[0], "the close line names the pad button")
	PlayerInput.reset_device()
	hud._refresh_help()
	eq(hud._controls_close.text, "H to close", "and H again on a keyboard")
	hud.free()
