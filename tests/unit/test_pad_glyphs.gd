extends TestCase
## One "last device" for every prompt, and PlayStation vs Xbox button names.


func _btn(i: int, dev: int = 0) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = i as JoyButton
	e.device = dev
	e.pressed = true
	return e


func _axis(v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = v
	return e


func _key() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_J
	e.pressed = true
	return e


func _click() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func _reset() -> void:
	PlayerInput.reset_device()


func test_the_device_follows_the_last_input() -> void:
	_reset()
	eq(PlayerInput.last_device(), "key")
	PlayerInput.note_event(_btn(0), "Xbox Series Controller")
	eq(PlayerInput.last_device(), "xbox")
	PlayerInput.note_event(_key())
	eq(PlayerInput.last_device(), "key")
	PlayerInput.note_event(_axis(0.8), "PS5 Controller")
	eq(PlayerInput.last_device(), "playstation", "a trigger past 0.5 switches")
	PlayerInput.note_event(_click())
	eq(PlayerInput.last_device(), "key", "a mouse click switches to keyboard")


func test_weak_stick_and_mouse_motion_do_not_switch() -> void:
	_reset()
	PlayerInput.note_event(_axis(0.3), "PS5 Controller")
	eq(PlayerInput.last_device(), "key", "a stick under 0.5 is drift")
	PlayerInput.note_event(_btn(0), "PS5 Controller")
	PlayerInput.note_event(InputEventMouseMotion.new())
	eq(PlayerInput.last_device(), "playstation", "mouse motion alone keeps the pad")


func test_families_from_joy_names() -> void:
	_reset()
	for n in ["PS5 Controller", "DualSense Wireless Controller", "PS4 Controller", "DualShock 4", "Sony Interactive", "Wireless Controller", "PlayStation 3"]:
		eq(PlayerInput.family_of(n), "playstation", n)
	for n in ["Xbox 360 Controller", "XInput Gamepad", "Nintendo Switch Pro Controller", "Logitech F310", ""]:
		eq(PlayerInput.family_of(n), "xbox", n)


func test_labels_in_both_families() -> void:
	_reset()
	var xb := {"A": "A", "B": "B", "X": "X", "Y": "Y", "LB": "LB", "RB": "RB", "LT": "LT", "RT": "RT",
		"L3": "LS", "R3": "RS", "Select": "View", "Start": "Menu"}
	var ps := {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2",
		"L3": "L3", "R3": "R3", "Select": "Create", "Start": "Options"}
	for k in xb:
		eq(PlayerInput.button_label(k, "xbox"), xb[k], "xbox " + k)
		eq(PlayerInput.button_label(k, "playstation"), ps[k], "ps " + k)
	eq(PlayerInput.button_label("START", "playstation"), "Options")


func test_hints_use_the_last_pad_family() -> void:
	_reset()
	PlayerInput.note_event(_btn(1), "DualSense Wireless Controller")
	eq(PlayerInput.pad_text("LB RB"), "L1 R1")
	eq(PlayerInput.prompt_text("ENTER", "A"), "Cross")
	PlayerInput.note_event(_key())
	eq(PlayerInput.prompt_text("ENTER", "A"), "ENTER")


func test_a_fresh_menu_opens_with_pad_hints() -> void:
	_reset()
	PlayerInput.note_event(_btn(0), "PS5 Controller")
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.open("Bag", func(): return [{"text": "row", "desc": "", "chips_off": func(): pass}])
	var words := _hint_words(m)
	check(words.has("Cross") and words.has("L1 R1") and words.has("Options"), "PlayStation words: " + str(words))
	PlayerInput.note_event(_btn(0), "Xbox One Controller")
	check(_hint_words(m).has("LB RB"), "switching family mid-menu refreshes")
	PlayerInput.note_event(_key())
	check(_hint_words(m).has("ENTER"), "keyboard hints return")
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func _hint_words(m: MenuScreen) -> Array:
	var out: Array = []
	for c in m._hints.get_children():
		if c is PanelContainer:
			out.append((c.get_child(0) as Label).text)
	return out


func test_sluiceguard_tip_follows_the_last_device() -> void:
	_reset()
	PlayerInput.note_event(_key())
	check(not Sluiceguard.tip_text().contains("Circle"), "keyboard tip")
	PlayerInput.note_event(_btn(1), "PS5 Controller")
	check(Sluiceguard.tip_text().contains("Circle"), "PlayStation tip names Circle: " + Sluiceguard.tip_text())
