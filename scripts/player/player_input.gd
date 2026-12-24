class_name PlayerInput
## Per-player input actions ("p0_attack", "p1_attack", …). Player 0 gets keyboard + mouse + pad 0;
## player N > 0 gets pad N. Actions are registered at runtime so co-op needs no project edits.
##
## Every binding is a spec string kept in `bindings` (action → {"key": [...], "pad": [...]}):
## "k:<physical keycode>", "m:<mouse button>", "b:<pad button>", "a:<pad axis>:<±1>". The defaults
## below follow the PlayStation layout (Square attack, Cross jump, Circle guard, Triangle spell,
## L1 second spell, R1 use, R2 disk, right stick turns the camera); the player rebinds
## them on the Options > Controls pages, and the changes are kept in user://controls.cfg.
##
## Gamepad layouts: `PAD_PROFILES` holds a PlayStation and an Xbox profile (see `pad_layout`). Picking
## one on Options > Controls > Gamepad layout writes its buttons into `bindings`; every button can then
## still be rebound. A first run with no saved file picks the profile that matches the connected pad.

const ACTIONS := ["left", "right", "up", "down", "attack", "spell", "spell_swap", "disk", "interact",
	"cam_left", "cam_right", "camera_recenter", "relic_next", "menu", "disk_next", "disk1", "disk2", "disk3", "disk4", "map", "block", "jump", "aim", "weapon_swap", "tool", "tool_next"]

## The rebinding pages' rows, in order: [action, name].
const LABELS := [
	["attack", "Attack"], ["block", "Block / parry"], ["jump", "Jump"], ["aim", "Aim (guns, hold)"], ["spell", "Cast spell 1"], ["spell_swap", "Cast spell 2"], ["weapon_swap", "Swap weapon (favourites)"], ["tool", "Use tool"], ["tool_next", "Next tool"],
	["disk", "Use disk"], ["disk_next", "Next disk"], ["interact", "Talk / open / use"],
	["relic_next", "Next relic"], ["map", "Map"], ["menu", "Bag"],
	["cam_left", "Turn camera left"], ["cam_right", "Turn camera right"], ["camera_recenter", "Recenter camera (tap) / follow (hold)"],
	["disk1", "Disk slot 1"], ["disk2", "Disk slot 2"], ["disk3", "Disk slot 3"], ["disk4", "Disk slot 4"],
	["left", "Move left"], ["right", "Move right"], ["up", "Move up"], ["down", "Move down"]]
## Movement is the left stick on a pad and the camera the right stick: neither is rebound there.
const PAD_FIXED := ["left", "right", "up", "down"]
## The actions on each kind's second page.
## The button of each spell slot. "spell_swap" casts the second spell since step 516; the old name keeps the players' saved bindings working.
const SPELL_ACTIONS := ["spell", "spell_swap"]
const EXTRA_ACTIONS := ["cam_left", "cam_right", "camera_recenter", "disk1", "disk2", "disk3", "disk4", "left", "right", "up", "down"]
const KINDS := ["key", "pad"]
const PAD_PROFILES := ["playstation", "xbox"]
const PROFILE_NAMES := {"playstation": "PlayStation (DualSense)", "xbox": "Xbox"}
const STICK_DEADZONE := 0.25
const BUTTON_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Select", 5: "Guide", 6: "Start", 7: "L3", 8: "R3",
	9: "LB", 10: "RB", 11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right", 15: "Mute", 20: "Touchpad"}
const AXIS_NAMES := {"0:-1": "Left stick left", "0:1": "Left stick right", "1:-1": "Left stick up", "1:1": "Left stick down",
	"2:-1": "Right stick left", "2:1": "Right stick right", "3:-1": "Right stick up", "3:1": "Right stick down",
	"4:1": "LT", "5:1": "RT"}
## One table for every pad button name. Logical tokens (the Xbox names) map to what each family
## prints. Nintendo and other pads fall back to the Xbox labels.
const PAD_LABELS := {
	"xbox": {"A": "A", "B": "B", "X": "X", "Y": "Y", "LB": "LB", "RB": "RB", "LT": "LT", "RT": "RT",
		"L3": "LS", "R3": "RS", "Select": "View", "Start": "Menu", "Guide": "Guide", "Mute": "Mute", "Touchpad": "Touchpad"},
	"playstation": {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2",
		"L3": "L3", "R3": "R3", "Select": "Create", "Start": "Options", "Guide": "PS", "Mute": "Mute", "Touchpad": "Touchpad"},
}
const _TOKEN_ALIASES := {"START": "Start", "SELECT": "Select", "VIEW": "Select", "MENU": "Start"}

## Where the bindings are kept (tests point this at a scratch file).
static var path := "user://controls.cfg"
static var bindings: Dictionary = {}
static var _loaded := false
## The gamepad layout last applied (kept in the cfg): "playstation" or "xbox".
static var profile := "playstation"


static func action(player_id: int, name: String) -> StringName:
	return StringName("p%d_%s" % [player_id, name])


static func ensure(player_id: int) -> void:
	_load_once()
	ensure_watch()
	if InputMap.has_action(action(player_id, "attack")):
		return
	for a in ACTIONS:
		InputMap.add_action(action(player_id, a), 0.2)
	_apply(player_id)


# --- Specs ------------------------------------------------------------------------------------

static func key_spec(code: int) -> String:
	return "k:%d" % code


static func mouse_spec(button: int) -> String:
	return "m:%d" % button


static func button_spec(button: int) -> String:
	return "b:%d" % button


static func axis_spec(axis: int, dir: int) -> String:
	return "a:%d:%d" % [axis, dir]


## The gamepad buttons of a profile (action -> specs). Movement is the left stick in both.
## Square/X attack, Cross/A jump, Circle/B guard, Triangle/Y spell; L1/LB second spell, R1/RB use, R2/RT disk.
## D-pad left swaps to the next favourite weapon (C2); the weapons page picks the favourites.
static func pad_layout(name: String) -> Dictionary:
	var b := button_spec
	var a := axis_spec
	var move := {"left": [a.call(JOY_AXIS_LEFT_X, -1)], "right": [a.call(JOY_AXIS_LEFT_X, 1)],
		"up": [a.call(JOY_AXIS_LEFT_Y, -1)], "down": [a.call(JOY_AXIS_LEFT_Y, 1)]}
	# Same buttons on both: the pads share a physical layout (only the labels differ), so the
	# profiles differ in extras only (the DualSense touchpad). The four face buttons are the player's
	# choice: attack Square/X, jump Cross/A, guard Circle/B, spell Triangle/Y.
	var out := {
		"attack": [b.call(JOY_BUTTON_X)],
		"block": [b.call(JOY_BUTTON_B)],
		"jump": [b.call(JOY_BUTTON_A)],
		# Aim is L2 (hold, guns only); guard is Circle/B.
		"aim": [a.call(JOY_AXIS_TRIGGER_LEFT, 1)],
		"spell": [b.call(JOY_BUTTON_Y)],
		"spell_swap": [b.call(JOY_BUTTON_LEFT_SHOULDER)],
		"tool": [b.call(JOY_BUTTON_LEFT_STICK)],
		"tool_next": [b.call(JOY_BUTTON_DPAD_RIGHT)],
		"disk": [a.call(JOY_AXIS_TRIGGER_RIGHT, 1)],
		"disk_next": [b.call(JOY_BUTTON_DPAD_DOWN)],
		"interact": [b.call(JOY_BUTTON_RIGHT_SHOULDER)],
		"relic_next": [b.call(JOY_BUTTON_DPAD_UP)],
		"weapon_swap": [b.call(JOY_BUTTON_DPAD_LEFT)],
		"map": [b.call(JOY_BUTTON_BACK)],
		"menu": [b.call(JOY_BUTTON_START)],
		# R3 (right stick click): swing the camera behind you. Menus use R3 for chips, play leaves it free.
		"camera_recenter": [b.call(JOY_BUTTON_RIGHT_STICK)],
	}
	if name == "playstation":
		out["map"].append(b.call(JOY_BUTTON_TOUCHPAD))
	for act in ["cam_left", "cam_right", "disk1", "disk2", "disk3", "disk4"]:
		out[act] = []
	out.merge(move)
	return out


## The profile that suits the pad plugged in (PlayStation when none is).
static func detect_profile() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty() or is_playstation(pads[0]):
		return "playstation"
	return "xbox"


## The default bindings for a gamepad profile (a fresh copy each call).
static func defaults(pad_profile: String = "playstation") -> Dictionary:
	var k := key_spec
	var keys := {
		"left": [k.call(KEY_A), k.call(KEY_LEFT)], "right": [k.call(KEY_D), k.call(KEY_RIGHT)],
		"up": [k.call(KEY_W), k.call(KEY_UP)], "down": [k.call(KEY_S), k.call(KEY_DOWN)],
		"attack": [k.call(KEY_J), mouse_spec(MOUSE_BUTTON_LEFT)],
		"block": [k.call(KEY_SHIFT), mouse_spec(MOUSE_BUTTON_RIGHT)],
		"jump": [k.call(KEY_SPACE)], "aim": [mouse_spec(MOUSE_BUTTON_RIGHT), k.call(KEY_CTRL)], "spell": [k.call(KEY_K)], "spell_swap": [k.call(KEY_U)], "weapon_swap": [k.call(KEY_Z)], "tool": [k.call(KEY_V)], "tool_next": [k.call(KEY_T)],
		"disk": [k.call(KEY_L)], "disk_next": [], "interact": [k.call(KEY_F)],
		"relic_next": [k.call(KEY_G)], "map": [k.call(KEY_M)],
		"menu": [k.call(KEY_I)], "cam_left": [k.call(KEY_Q)], "cam_right": [k.call(KEY_E)], "camera_recenter": [k.call(KEY_TAB)],
		"disk1": [k.call(KEY_1)], "disk2": [k.call(KEY_2)], "disk3": [k.call(KEY_3)], "disk4": [k.call(KEY_4)],
	}
	var pads := pad_layout(pad_profile)
	var out := {}
	for act in ACTIONS:
		out[act] = {"key": keys[act], "pad": pads[act]}
	return out


## Writes a profile's gamepad buttons over the current ones (keyboard bindings are untouched).
static func apply_profile(name: String) -> void:
	_load_once()
	if not name in PAD_PROFILES:
		return
	profile = name
	var pads := pad_layout(name)
	for act in ACTIONS:
		bindings[act]["pad"] = pads[act]
	rebuild()


## The input event a spec stands for, or null if it isn't one.
static func make_event(spec: String, device: int) -> InputEvent:
	var p := spec.split(":")
	if p.size() < 2 or not p[1].is_valid_int():
		return null
	var n := int(p[1])
	match p[0]:
		"k":
			var ev := InputEventKey.new()
			ev.physical_keycode = n as Key
			return ev
		"m":
			var ev := InputEventMouseButton.new()
			ev.button_index = n as MouseButton
			return ev
		"b":
			var ev := InputEventJoypadButton.new()
			ev.device = device
			ev.button_index = n as JoyButton
			return ev
		"a":
			if p.size() < 3 or not p[2].is_valid_int():
				return null
			var ev := InputEventJoypadMotion.new()
			ev.device = device
			ev.axis = n as JoyAxis
			ev.axis_value = 1.0 if int(p[2]) >= 0 else -1.0
			return ev
	return null


## What a spec is called on screen ("J", "Right click", "Square", "L2").
static func spec_name(spec: String, device: int = -1) -> String:
	var p := spec.split(":")
	if p.size() < 2:
		return "?"
	var n := int(p[1])
	match p[0]:
		"k":
			return OS.get_keycode_string(n as Key)
		"m":
			return {1: "Left click", 2: "Right click", 3: "Middle click"}.get(n, "Mouse %d" % n)
		"b":
			return pad_name(BUTTON_NAMES.get(n, "Button %d" % n), device)
		"a":
			var key := "%d:%d" % [n, 1 if p.size() < 3 or int(p[2]) >= 0 else -1]
			return pad_name(AXIS_NAMES.get(key, "Axis %s" % key), device)
	return "?"


## An action's bindings of one kind ("key" or "pad"), named and joined: "J / Space / Left click".
static func describe(act: String, kind: String, device: int = -1) -> String:
	_load_once()
	var list: Array = bindings.get(act, {}).get(kind, [])
	if list.is_empty():
		return "-"
	return " / ".join(list.map(func(s): return spec_name(s, device)))


## The first binding's name on the device in use now.
static func prompt(act: String) -> String:
	return short_name(act, "pad" if using_pad() else "key")


## The first binding's name only (the prompt keycap): "F", "Cross".
static func short_name(act: String, kind: String, device: int = -1) -> String:
	_load_once()
	var list: Array = bindings.get(act, {}).get(kind, [])
	return spec_name(list[0], device) if not list.is_empty() else "-"


# --- Changing and keeping bindings --------------------------------------------------------------

## Binds `act` to just `spec` for that kind. A spec another action had moves to this one; if that
## leaves the other with nothing, it takes what this one had (a swap), so no action is orphaned.
static func rebind(act: String, kind: String, spec: String) -> void:
	_load_once()
	var old: Array = bindings[act][kind].duplicate()
	for other in ACTIONS:
		if other == act or (kind == "pad" and other in PAD_FIXED):
			continue
		var list: Array = bindings[other][kind]
		if spec in list:
			list.erase(spec)
			if list.is_empty():
				bindings[other][kind] = old.duplicate()
	bindings[act][kind] = [spec]
	rebuild()


## Whether any action uses this input (the HUD's own H key gives way to one that does).
static func in_use(kind: String, spec: String) -> bool:
	_load_once()
	return ACTIONS.any(func(act): return spec in bindings[act][kind])


static func reset() -> void:
	bindings = defaults(profile)
	_loaded = true
	rebuild()


## Re-registers every player's events from `bindings`.
static func rebuild() -> void:
	for pid in 4:
		if InputMap.has_action(action(pid, "attack")):
			_apply(pid)


static func load_from(file: String) -> void:
	ensure_ui_pad()
	_loaded = true
	profile = "playstation"
	bindings = defaults(profile)
	var cfg := ConfigFile.new()
	if cfg.load(file) != OK:
		# First run: start from the layout that matches the pad in hand.
		profile = detect_profile()
		bindings = defaults(profile)
		return
	var saved: Variant = cfg.get_value("meta", "pad_profile", "playstation")
	profile = saved if saved is String and saved in PAD_PROFILES else "playstation"
	bindings = defaults(profile)
	for act in ACTIONS:
		for kind in KINDS:
			if not cfg.has_section_key(kind, act):
				continue
			var v: Variant = cfg.get_value(kind, act)
			if v is Array:
				var ok: Array = []
				for s in v:
					if s is String and make_event(s, 0) != null:
						ok.append(s)
				bindings[act][kind] = ok
	for act in PAD_FIXED:
		bindings[act]["pad"] = defaults(profile)[act]["pad"]
	# Step 299: d-pad right moved from swapping spells (LB keeps it) to the next tool.
	if not cfg.has_section_key("pad", "tool_next"):
		bindings["spell_swap"]["pad"].erase(button_spec(JOY_BUTTON_DPAD_RIGHT))
		if bindings["spell_swap"]["pad"].is_empty():
			bindings["spell_swap"]["pad"] = defaults(profile)["spell_swap"]["pad"]
	# Step 386: the Tool sat on H, which also opens the Controls list, so each hook opened it. A file that still has that default moves.
	if bindings["tool"]["key"] == [key_spec(KEY_H)]:
		var v := key_spec(KEY_V)
		if not ACTIONS.any(func(act): return v in bindings[act]["key"]):
			bindings["tool"]["key"] = [v]
	# Older files kept L2 on guard; L2 now aims, so guard keeps its other buttons.
	if not cfg.has_section_key("pad", "aim"):
		var l2 := axis_spec(JOY_AXIS_TRIGGER_LEFT, 1)
		bindings["block"]["pad"].erase(l2)
		if bindings["block"]["pad"].is_empty():
			bindings["block"]["pad"] = defaults(profile)["block"]["pad"]


static func save_to(file: String = "") -> bool:
	_load_once()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "pad_profile", profile)
	for act in ACTIONS:
		for kind in KINDS:
			cfg.set_value(kind, act, bindings[act][kind])
	return cfg.save(file if file != "" else path) == OK


## Menus (focus, title screen) listen to the ui_* actions, which ship without gamepad buttons for
## accept and back: Cross/A selects, Circle/B goes back, the d-pad and left stick already move.
static func ensure_ui_pad() -> void:
	ensure_watch()
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var has := false
		for e in InputMap.action_get_events(pair[0]):
			if e is InputEventJoypadButton and e.button_index == pair[1]:
				has = true
		if not has:
			var ev := InputEventJoypadButton.new()
			ev.device = -1   # any pad
			ev.button_index = pair[1] as JoyButton
			InputMap.action_add_event(pair[0], ev)
	for pair in [["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT]]:
		var has := false
		for e in InputMap.action_get_events(pair[0]):
			if e is InputEventJoypadButton and e.button_index == pair[1]:
				has = true
		if not has:
			var ev := InputEventJoypadButton.new()
			ev.device = -1
			ev.button_index = pair[1] as JoyButton
			InputMap.action_add_event(pair[0], ev)


static func _load_once() -> void:
	if not _loaded:
		load_from(path)


static func _apply(pid: int) -> void:
	for act in ACTIONS:
		var name := action(pid, act)
		InputMap.action_erase_events(name)
		var b: Dictionary = bindings[act]
		if pid == 0:
			for s in b.key:
				var ev := make_event(s, 0)
				if ev:
					InputMap.action_add_event(name, ev)
		for s in b.pad:
			var ev := make_event(s, pid)
			if ev:
				InputMap.action_add_event(name, ev)


## The right stick as an aim push (x right, y down; each axis -1..1 past the dead zone).
static func aim_stick(player_id: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(player_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(player_id, JOY_AXIS_RIGHT_Y))
	if v.length() < STICK_DEADZONE:
		return Vector2.ZERO
	return v.normalized() * ((v.length() - STICK_DEADZONE) / (1.0 - STICK_DEADZONE))


## True while the Recenter button is held (the camera then trails behind your movement).
static func recenter_held(player_id: int) -> bool:
	return Input.is_action_pressed(action(player_id, "camera_recenter"))


## True when the Aim button is held.
static func aim_held(player_id: int) -> bool:
	return Input.is_action_pressed(action(player_id, "aim"))


## The right stick's sideways push for the camera, -1..1 with a dead zone (0 with no pad).
static func look_axis(player_id: int) -> float:
	var v := Input.get_joy_axis(player_id, JOY_AXIS_RIGHT_X)
	if absf(v) < STICK_DEADZONE:
		return 0.0
	return signf(v) * (absf(v) - STICK_DEADZONE) / (1.0 - STICK_DEADZONE)


## The pad family a joystick name belongs to: "playstation" or "xbox". Godot's SDL mapping gives every
## pad the Xbox button indices (Cross = A, Circle = B, Square = X, Triangle = Y), so only the labels
## differ. Nintendo and unknown pads show the Xbox labels.
static func family_of(joy_name: String) -> String:
	var n := joy_name.to_lower()
	for w in ["ps5", "ps4", "ps3", "dualsense", "dualshock", "playstation", "sony", "wireless controller"]:
		if n.contains(w):
			return "playstation"
	return "xbox"


# --- The device in use (one source of truth for every on-screen prompt) -----------------------

static var _using_pad := false
static var _pad_family := ""
## Bumped whenever the device (key / xbox / playstation) changes.
static var device_version := 0
static var _listeners: Array = []


## "key", "xbox" or "playstation": the device the last real input came from.
static func last_device() -> String:
	return pad_family() if _using_pad else "key"


static func using_pad() -> bool:
	return _using_pad


## The family of the pad last used, else the first pad plugged in, else "xbox".
static func pad_family() -> String:
	if _pad_family != "":
		return _pad_family
	var pads := Input.get_connected_joypads()
	return family_of(Input.get_joy_name(pads[0])) if not pads.is_empty() else "xbox"


## Feed every input event here. A pad button, or a stick / trigger past 0.5, switches to the pad;
## a key or mouse click switches to the keyboard. Mouse motion alone changes nothing.
## `joy_name` is for tests; "" asks the engine.
static func note_event(event: InputEvent, joy_name: String = "") -> void:
	var pad := false
	var key := false
	if event is InputEventJoypadButton and event.pressed:
		pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		pad = true
	elif event is InputEventKey and event.pressed:
		key = true
	elif event is InputEventMouseButton and event.pressed:
		key = true
	if not pad and not key:
		return
	var before := last_device()
	_using_pad = pad
	if pad:
		_pad_family = family_of(joy_name if joy_name != "" else Input.get_joy_name(event.device))
	if last_device() != before:
		device_version += 1
		_notify_listeners()


static func reset_device() -> void:
	_using_pad = false
	_pad_family = ""
	device_version += 1


## Calls `cb` whenever the device changes (a freed owner drops out by itself).
static func watch_device(cb: Callable) -> void:
	if not _listeners.has(cb):
		_listeners.append(cb)


static func _notify_listeners() -> void:
	_listeners = _listeners.filter(func(c): return c.is_valid())
	for c in _listeners.duplicate():
		c.call()


## Puts an always-running node in the tree that feeds note_event, so the device is tracked in play,
## in menus, on the title screen and while paused.
static func ensure_watch() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or tree.root.get_node_or_null("InputWatch") != null:
		return
	var w := InputWatch.new()
	w.name = "InputWatch"
	tree.root.add_child.call_deferred(w)


## The label of one logical button ("A", "LB", "Start") in a family (default: the last pad's).
static func button_label(token: String, family: String = "") -> String:
	var fam := family if family != "" else pad_family()
	var t: String = _TOKEN_ALIASES.get(token.to_upper(), token) if token.length() > 2 else token
	return PAD_LABELS.get(fam, PAD_LABELS["xbox"]).get(t, token)


## A hint's pad words in the pad's labels: "LB RB" becomes "L1 R1" on PlayStation.
static func pad_text(tokens: String) -> String:
	return " ".join(Array(tokens.split(" ")).map(func(t): return button_label(t)))


## One prompt: the keyboard text, or the pad words when a pad was used last.
static func prompt_text(key_text: String, pad_tokens: String) -> String:
	return pad_text(pad_tokens) if _using_pad else key_text


## True when pad `device` is a PlayStation pad. (-1: the pad in use.)
static func is_playstation(device: int = -1) -> bool:
	if device < 0:
		return pad_family() == "playstation"
	return family_of(Input.get_joy_name(device)) == "playstation"


## Face-button and trigger names for a pad: "A" becomes "Cross" on PlayStation pads.
static func pad_name(button: String, device: int = -1) -> String:
	return button_label(button, "playstation" if is_playstation(device) else "xbox")


static func move_vector(player_id: int) -> Vector2:
	# deadzone 0.0: the pad's own radial deadzone and response curve are MoveFeel.stick.
	return MoveFeel.stick(Input.get_vector(action(player_id, "left"), action(player_id, "right"),
		action(player_id, "up"), action(player_id, "down"), 0.0))


static func pressed(player_id: int, name: String) -> bool:
	return Input.is_action_just_pressed(action(player_id, name))
