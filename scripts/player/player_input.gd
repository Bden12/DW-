class_name PlayerInput
## Per-player input actions ("p0_attack", "p1_attack", …). Player 0 gets keyboard + pad 0;
## player N > 0 gets pad N. Actions are registered at runtime so co-op needs no project edits.

const ACTIONS := ["left", "right", "up", "down", "attack", "spell", "spell_swap", "disk", "interact",
	"cam_left", "cam_right", "weapon_next", "relic_next", "menu", "disk_next", "disk1", "disk2", "disk3", "disk4", "map", "block"]


static func action(player_id: int, name: String) -> StringName:
	return StringName("p%d_%s" % [player_id, name])


static func ensure(player_id: int) -> void:
	if InputMap.has_action(action(player_id, "attack")):
		return
	for a in ACTIONS:
		InputMap.add_action(action(player_id, a), 0.2)
	var dev := player_id
	_axis(player_id, "left", JOY_AXIS_LEFT_X, -1.0, dev)
	_axis(player_id, "right", JOY_AXIS_LEFT_X, 1.0, dev)
	_axis(player_id, "up", JOY_AXIS_LEFT_Y, -1.0, dev)
	_axis(player_id, "down", JOY_AXIS_LEFT_Y, 1.0, dev)
	_button(player_id, "attack", JOY_BUTTON_X, dev)
	_button(player_id, "spell", JOY_BUTTON_Y, dev)
	_button(player_id, "disk", JOY_BUTTON_B, dev)
	_button(player_id, "interact", JOY_BUTTON_A, dev)
	_button(player_id, "cam_left", JOY_BUTTON_LEFT_SHOULDER, dev)
	_button(player_id, "cam_right", JOY_BUTTON_RIGHT_SHOULDER, dev)
	_button(player_id, "weapon_next", JOY_BUTTON_BACK, dev)
	_button(player_id, "relic_next", JOY_BUTTON_DPAD_UP, dev)
	_button(player_id, "spell_swap", JOY_BUTTON_DPAD_RIGHT, dev)
	_button(player_id, "disk_next", JOY_BUTTON_DPAD_DOWN, dev)
	_button(player_id, "menu", JOY_BUTTON_START, dev)
	_button(player_id, "map", JOY_BUTTON_DPAD_LEFT, dev)
	_axis(player_id, "block", JOY_AXIS_TRIGGER_LEFT, 1.0, dev)
	_axis(player_id, "block", JOY_AXIS_TRIGGER_RIGHT, 1.0, dev)
	if player_id == 0:
		_keys(0, "left", [KEY_A, KEY_LEFT])
		_keys(0, "right", [KEY_D, KEY_RIGHT])
		_keys(0, "up", [KEY_W, KEY_UP])
		_keys(0, "down", [KEY_S, KEY_DOWN])
		_keys(0, "attack", [KEY_J, KEY_SPACE])
		_keys(0, "spell", [KEY_K])
		_keys(0, "disk", [KEY_L])
		_keys(0, "interact", [KEY_F])
		_keys(0, "cam_left", [KEY_Q])
		_keys(0, "cam_right", [KEY_E])
		_keys(0, "weapon_next", [KEY_TAB])
		_keys(0, "relic_next", [KEY_G])
		_keys(0, "spell_swap", [KEY_U])
		_keys(0, "menu", [KEY_I])
		_keys(0, "disk1", [KEY_1])
		_keys(0, "disk2", [KEY_2])
		_keys(0, "disk3", [KEY_3])
		_keys(0, "disk4", [KEY_4])
		_keys(0, "map", [KEY_M])
		_keys(0, "block", [KEY_SHIFT])
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(action(0, "attack"), mb)
		var rb := InputEventMouseButton.new()
		rb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(action(0, "block"), rb)


## True when pad `device` is a PlayStation pad (DualSense, DualShock): Godot's SDL mapping already
## gives it the same button indices as an Xbox pad (Cross = A, Circle = B, Square = X, Triangle = Y,
## Create/Share = Back, Options = Start), so only the labels shown to the player differ.
static func is_playstation(device: int = 0) -> bool:
	var n := Input.get_joy_name(device).to_lower()
	return n.contains("ps5") or n.contains("ps4") or n.contains("ps3") or n.contains("dualsense") \
		or n.contains("dualshock") or n.contains("playstation") or n.contains("sony")


## Face-button and trigger names for the pad in use: {"A": "Cross", ...} on PlayStation pads.
static func pad_name(button: String, device: int = 0) -> String:
	if not is_playstation(device):
		return button
	return {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "Start": "Options",
		"Select": "Create", "LB": "L1", "RB": "R1", "R2": "R2"}.get(button, button)


static func move_vector(player_id: int) -> Vector2:
	return Input.get_vector(action(player_id, "left"), action(player_id, "right"),
		action(player_id, "up"), action(player_id, "down"))


static func pressed(player_id: int, name: String) -> bool:
	return Input.is_action_just_pressed(action(player_id, name))


static func _keys(pid: int, name: String, keys: Array) -> void:
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action(pid, name), ev)


static func _axis(pid: int, name: String, axis: JoyAxis, dir: float, device: int) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(action(pid, name), ev)


static func _button(pid: int, name: String, button: JoyButton, device: int) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button
	InputMap.action_add_event(action(pid, name), ev)
