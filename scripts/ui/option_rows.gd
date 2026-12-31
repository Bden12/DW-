class_name OptionRows
## Step 376 (UI polish U4): the player's options and key bindings, listed once. The title screen's Options pages
## and the pause menu's (GameMenus.options_page) are both built from these, so a new option shows in both.
## A row is {"text", "desc", "kind": "volume"|"choice", "key" or "get"/"step"}; a row without "kind" is a button.
## The pages add their own Back row and saving.

## The Options screen's tabs (step 691). Each option names its own in "tab"; the last tab is `controls`.
const TABS := ["Sound & Display", "Gameplay", "Accessibility", "Controls"]
enum Tab { SOUND, GAMEPLAY, ACCESS }


static func options() -> Array:
	return [
		{"text": "Master volume", "tab": Tab.SOUND, "kind": "volume", "key": "master", "desc": "Everything you hear."},
		{"text": "Music", "tab": Tab.SOUND, "kind": "volume", "key": "music", "desc": "The title theme."},
		{"text": "Effects", "tab": Tab.SOUND, "kind": "volume", "key": "effects", "desc": "Hits, footsteps, spells and menu sounds."},
		{"text": "Ambience", "tab": Tab.SOUND, "kind": "volume", "key": "ambience", "desc": "Wind, machinery hum, drips and water in each area."},
		{"text": "Display", "tab": Tab.SOUND, "kind": "choice", "desc": "Play in a window or fill the screen.",
			"get": func(): return "Fullscreen" if GameSettings.get_value("fullscreen") else "Windowed",
			"step": func(_d): GameSettings.set_value("fullscreen", not GameSettings.get_value("fullscreen"))},
		{"text": "V-Sync", "tab": Tab.SOUND, "kind": "choice", "desc": "Match the screen's refresh: no tearing, a touch more latency.",
			"get": func(): return "On" if GameSettings.get_value("vsync") else "Off",
			"step": func(_d): GameSettings.set_value("vsync", not GameSettings.get_value("vsync"))},
		{"text": "Graphics quality", "tab": Tab.SOUND, "kind": "choice", "desc": "High is the full look. Medium draws lighter shadows and edges. Low also drops the soft shading where things touch, for older PCs and handhelds.",
			"get": func(): return GraphicsQuality.NAMES[int(GameSettings.get_value("quality"))],
			"step": func(d): GameSettings.step_choice("quality", d)},
		{"text": "Render scale", "tab": Tab.SOUND, "kind": "choice", "desc": "How finely the world is drawn. Lower is faster and softer. Menus and text stay sharp.",
			"get": func(): return "%d%%" % roundi(GameSettings.RENDER_SCALES[int(GameSettings.get_value("render_scale"))] * 100.0),
			"step": func(d): GameSettings.step_choice("render_scale", d)},
		{"text": "Frame limit", "tab": Tab.SOUND, "kind": "choice", "desc": "The most frames drawn each second. A limit keeps the PC cooler and a handheld's battery going longer. V-Sync still applies.",
			"get": func():
				var cap: int = GameSettings.FRAME_CAPS[int(GameSettings.get_value("frame_cap"))]
				return "%d fps" % cap if cap > 0 else "Off",
			"step": func(d): GameSettings.step_choice("frame_cap", d)},
		{"text": "Pause when away", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "Stops the game when its window loses focus or your gamepad disconnects, until you press a button.",
			"get": func(): return "On" if GameSettings.get_value("away_pause") else "Off",
			"step": func(_d): GameSettings.set_value("away_pause", not GameSettings.get_value("away_pause"))},
		{"text": "Screen shake", "tab": Tab.ACCESS, "kind": "choice", "desc": "How hard the camera shakes when big blows land.",
			"get": func(): return GameSettings.SHAKE_NAMES[GameSettings.shake_index()],
			"step": func(d): GameSettings.step_shake(d)},
		{"text": "Damage numbers", "tab": Tab.ACCESS, "kind": "choice", "desc": "Show every number, only crits and big hits, or none.",
			"get": func(): return GameSettings.NUMBERS_NAMES[int(GameSettings.get_value("numbers"))],
			"step": func(d): GameSettings.step_choice("numbers", d)},
		{"text": "Text size", "tab": Tab.ACCESS, "kind": "choice", "desc": "Bigger writing on the screen and in every menu. Names over creatures and damage numbers stay as they are.",
			"get": func(): return GameSettings.TEXT_NAMES[int(GameSettings.get_value("text_size"))],
			"step": func(d): GameSettings.step_choice("text_size", d)},
		{"text": "Camera distance", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "Near for drama (11 m), Far to see more of a fight (17 m).",
			"get": func(): return GameSettings.CAMERA_NAMES[int(GameSettings.get_value("camera"))],
			"step": func(d): GameSettings.step_choice("camera", d)},
		{"text": "Camera follow", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "Free keeps the view where you put it; Auto-behind swings it behind the way you run. The right stick always wins. Tap or hold the Recenter button for either.",
			"get": func(): return "Auto-behind" if GameSettings.get_value("cam_follow") else "Free",
			"step": func(_d): GameSettings.set_value("cam_follow", not GameSettings.get_value("cam_follow"))},
		{"text": "Overhead HP", "tab": Tab.ACCESS, "kind": "choice", "desc": "A small HP and MP bar over your creature. Auto shows it when hurt or below half; Always keeps it up; Off hides it.",
			"get": func(): return GameSettings.OVERHEAD_NAMES[int(GameSettings.get_value("overhead_hp"))],
			"step": func(d): GameSettings.step_choice("overhead_hp", d)},
		{"text": "Goal line", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "One goal from the Ledger, under your gold and shards. Pin the one you want in the Ledger of goals.",
			"get": func(): return "On" if GameSettings.get_value("goal_line") else "Off",
			"step": func(_d): GameSettings.set_value("goal_line", not GameSettings.get_value("goal_line"))},
		{"text": "Boss finishers", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "A short film of your creature ending a boss, when you fell one: every time, only the first time for each boss, or never. Press any button twice to skip one.",
			"get": func(): return GameSettings.FINISHER_NAMES[int(GameSettings.get_value("finishers"))],
			"step": func(d): GameSettings.step_choice("finishers", d)},
		{"text": "Tips", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "A short card the first time something new comes up, like your first better gear or a chip that fits. Each shows once. The lessons of a new game's opening always play.",
			"get": func(): return "On" if GameSettings.get_value("tips") else "Off",
			"step": func(_d): GameSettings.set_value("tips", not GameSettings.get_value("tips"))},
		{"text": "Aim speed", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "How fast the right stick moves your aim while you hold Aim with a gun.",
			"get": func(): return GameSettings.AIM_SPEED_NAMES[int(GameSettings.get_value("aim_speed"))],
			"step": func(d): GameSettings.step_choice("aim_speed", d)},
		{"text": "Colorblind", "tab": Tab.ACCESS, "kind": "choice", "desc": "Swaps the danger and safe colours for ones you can tell apart: Protanopia and Deuteranopia use orange against blue, Tritanopia red against cyan. Warnings also get stripes.",
			"get": func(): return SignalPalette.MODE_NAMES[int(GameSettings.get_value("colorblind"))],
			"step": func(d): GameSettings.step_colorblind(d)},
		{"text": "Auto-dismantle rarity", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "Loot filter: gear drops of this rarity or below are dismantled the moment you pick them up, for their gold, shards and parts. Any: every rarity, limited by the grade below. Never relics, Primes, chips, keys or quest items. Rules by weapon type, core or board, and drop colours, are in the pause menu under Equipment > Loot filter.",
			"get": func(): return LootFilter.choice_name("loot_rarity"),
			"step": func(d): LootFilter.step("loot_rarity", d)},
		{"text": "Auto-dismantle grade", "tab": Tab.GAMEPLAY, "kind": "choice", "desc": "Loot filter: gear drops of this grade (Alpha to Zeta) or below are dismantled on pickup. Any: every grade, limited by the rarity above; gear must fit both. Your own rules under Equipment > Loot filter come first.",
			"get": func(): return LootFilter.choice_name("loot_tier"),
			"step": func(d): LootFilter.step("loot_tier", d)},
	]


## The Controls page's rows. `open_binds(id, heading, kind, extra)` opens one of the four binding pages.
static func controls(open_binds: Callable) -> Array:
	return [
		{"text": "Keyboard: actions", "desc": "Choose an action, then press the key or mouse button for it. Esc cancels.",
			"action": func(): open_binds.call("bind_key", "KEYBOARD AND MOUSE", "key", false)},
		{"text": "Keyboard: camera, disks, move", "desc": "Camera turns, disk slots 1-4 and the four movement keys.",
			"action": func(): open_binds.call("bind_key2", "KEYBOARD: MORE", "key", true)},
		{"text": "Gamepad layout", "kind": "choice",
			"desc": "PlayStation or Xbox button layout. Picking one replaces your gamepad buttons; rebind any of them afterwards.",
			"get": func(): return PlayerInput.PROFILE_NAMES[PlayerInput.profile],
			"step": func(d):
				var i := PlayerInput.PAD_PROFILES.find(PlayerInput.profile)
				PlayerInput.apply_profile(PlayerInput.PAD_PROFILES[posmod(i + (1 if d >= 0 else -1), PlayerInput.PAD_PROFILES.size())])
				PlayerInput.save_to()
				Sfx.ui("ui_confirm", -4.0)},
		{"text": "Gamepad: actions", "desc": "Choose an action, then press the button (or pull a trigger, or push the right stick) for it. PlayStation and Xbox pads both work. The left stick moves; the right stick turns the camera.",
			"action": func(): open_binds.call("bind_pad", "GAMEPAD", "pad", false)},
		{"text": "Gamepad: camera and disks", "desc": "Camera snap turns and disk slots 1-4 (free by default).",
			"action": func(): open_binds.call("bind_pad2", "GAMEPAD: MORE", "pad", true)},
		{"text": "Reset to defaults", "desc": "Puts every keyboard and gamepad binding back.", "danger": true,
			"action": func():
				PlayerInput.reset()
				PlayerInput.save_to()
				Sfx.ui("ui_confirm", -4.0)},
	]


## One row per action: its name and what it is bound to now. `extra` picks the second page (camera, disk slots,
## movement keys). `capture()` is the "action|kind" now waiting for input ("" for none); `begin(action, kind)`
## starts waiting.
static func binds(kind: String, extra: bool, capture: Callable, begin: Callable) -> Array:
	var out: Array = []
	for r in PlayerInput.LABELS:
		var act: String = r[0]
		if (kind == "pad" and act in PlayerInput.PAD_FIXED) or (act in PlayerInput.EXTRA_ACTIONS) != extra:
			continue
		out.append({"text": r[1], "kind": "choice", "bind": true,
			"desc": "Press Enter to rebind. A button already in use moves here.",
			"get": func():
				if capture.call() == act + "|" + kind:
					return "press a key..." if kind == "key" else "press a button..."
				return PlayerInput.describe(act, kind),
			"action": func(): begin.call(act, kind)})
	return out


enum Capture { IGNORED, SWALLOWED, CANCELLED, BOUND }


## What an input does to a row waiting for its new binding ("action|kind"): Esc cancels, a key or mouse button
## (or a pad button or axis) of the row's kind becomes the binding and is saved.
static func capture_input(waiting: String, event: InputEvent) -> int:
	var act := waiting.get_slice("|", 0)
	var kind := waiting.get_slice("|", 1)
	var spec := ""
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Sfx.ui("ui_back")
			return Capture.CANCELLED
		if kind == "key":
			spec = PlayerInput.key_spec(event.physical_keycode)
	elif event is InputEventMouseButton and event.pressed and kind == "key" and event.button_index <= MOUSE_BUTTON_MIDDLE:
		spec = PlayerInput.mouse_spec(event.button_index)
	elif event is InputEventJoypadButton and event.pressed and kind == "pad":
		spec = PlayerInput.button_spec(event.button_index)
	elif event is InputEventJoypadMotion and kind == "pad" and absf(event.axis_value) > 0.7 \
			and event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		spec = PlayerInput.axis_spec(event.axis, 1 if event.axis_value > 0 else -1)
	if spec == "":
		var button := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
		return Capture.SWALLOWED if button else Capture.IGNORED
	PlayerInput.rebind(act, kind, spec)
	PlayerInput.save_to()
	Sfx.ui("ui_confirm", -3.0)
	return Capture.BOUND
