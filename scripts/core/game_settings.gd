class_name GameSettings
## Player options (the Options page, on the title screen and in the pause menu): volumes, display and screen shake, kept in
## user://settings.cfg apart from the save, so starting over never resets them.
## Values live in `values`; set() clamps, stores and applies one at a time.

const PATH := "user://settings.cfg"
const SECTION := "options"
const DEFAULTS := {
	"master": 0.8,       # 0..1, the Master bus
	"music": 0.7,        # 0..1, the Music bus (the title theme)
	"effects": 1.0,      # 0..1, the SFX bus (hits, steps, menu sounds)
	"ambience": 0.8,     # 0..1, the Ambience bus (area beds: wind, hum, drips)
	"fullscreen": false,
	"vsync": true,
	"quality": 2,        # step 485, graphics quality: 0 low, 1 medium, 2 high = the approved look (GraphicsQuality.LEVELS)
	"render_scale": 5,   # the 3D world's resolution: an index into RENDER_SCALES (5 = 100%)
	"frame_cap": 0,      # most frames a second: an index into FRAME_CAPS (0 = no limit)
	"away_pause": true,  # stop the game when its window loses focus or the pad disconnects (AwayPause)
	"shake": 1.0,        # camera shake: 1 full, 0.5 reduced, 0 off
	"numbers": 0,        # damage numbers: 0 all, 1 crits and big hits, 2 off (DamageNumbers.Mode)
	"camera": 1,         # camera distance: 0 near, 1 normal, 2 far (CAMERA_METERS)
	"bag_sort": 0,       # bag and sell page order: 0 rarity, 1 type, 2 newest (BagSort.Mode)
	"cam_follow": false, # camera follow: false Free, true Auto-behind (trails behind your movement)
	"overhead_hp": 0,    # the bar over your creature: 0 Auto, 1 Always, 2 Off (PlayerPlate.Mode)
	"goal_line": true,   # the goal line under the money row on the HUD (step 383)
	"finishers": 0,      # step 586: the film of a felled boss: 0 every time, 1 the first kill of each, 2 off (BossFinishPlayer.When)
	"tips": true,        # step 481: one card the first time something new comes up (LaterCards)
	"aim_speed": 1,      # gun aim mode, stick sensitivity: 0 slow, 1 normal, 2 fast (AIM_SPEED_MULT)
	"colorblind": 0,     # signal colours: 0 off, 1 protanopia, 2 deuteranopia, 3 tritanopia (SignalPalette)
	"text_size": 0,      # step 387: HUD, menu and title text: 0 Normal, 1 Large, 2 Larger (TEXT_SCALES)
	"loot_rarity": 0,    # loot filter: 0 off, n = auto-dismantle drops of rarity <= n-1 (LootFilter.RARITY_NAMES)
	"opening_seen": false, # not an option: this computer has reached camp once, so a new game offers to skip the opening
	"loot_tier": 0,      # loot filter: 0 off, n = auto-dismantle drops of grade <= n-1 (LootFilter.TIER_NAMES)
	"loot_rules": [],    # step 588: the loot filter's own rules, read from the top before the two above (LootRules)
}
const SHAKE_STEPS := [1.0, 0.5, 0.0]
const SHAKE_NAMES := ["Full", "Reduced", "Off"]
const NUMBERS_NAMES := ["All", "Crits and big hits", "Off"]
const CAMERA_METERS := [11.0, 14.0, 17.0]
const CAMERA_NAMES := ["Near", "Normal", "Far"]
const OVERHEAD_NAMES := ["Auto", "Always", "Off"]
const FINISHER_NAMES := ["Every time", "First kill only", "Off"]
const AIM_SPEED_MULT := [0.6, 1.0, 1.5]
const AIM_SPEED_NAMES := ["Slow", "Normal", "Fast"]
const TEXT_SCALES := [1.0, 1.15, 1.3]
const TEXT_NAMES := ["Normal", "Large", "Larger"]
## Nodes in this group have `apply_text_size()`, called when the Text size option changes.
const TEXT_GROUP := &"text_sized"
const VOLUME_STEP := 0.1
const RENDER_SCALES := [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const FRAME_CAPS := [0, 30, 40, 60, 90, 120, 144]
## Choices with their own number of values (every other whole-number choice has three).
const CHOICE_COUNTS := {"render_scale": 6, "frame_cap": 7}

## Where they're kept (tests point this at a scratch file).
static var path := PATH
static var values: Dictionary = DEFAULTS.duplicate()
static var _loaded := false


## Reads the settings file once (missing or broken: the defaults).
static func ensure_loaded() -> void:
	if not _loaded:
		load_from(path)


static func load_from(file: String) -> void:
	_loaded = true
	values = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(file) != OK:
		return
	for k in DEFAULTS:
		values[k] = _clean(k, cfg.get_value(SECTION, k, DEFAULTS[k]))


static func save_to(file: String = "") -> bool:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value(SECTION, k, values[k])
	return cfg.save(file if file != "" else path) == OK


static func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


## Stores one setting (clamped to what it can be) and applies it at once.
static func set_value(key: String, v: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	values[key] = _clean(key, v)
	apply_key(key)


## Moves a volume by one step (dir = ±1).
static func step_volume(key: String, dir: int) -> void:
	set_value(key, snappedf(float(get_value(key)) + VOLUME_STEP * dir, VOLUME_STEP))


## Cycles screen shake Full → Reduced → Off (dir = ±1).
static func step_shake(dir: int) -> void:
	var i := shake_index()
	set_value("shake", SHAKE_STEPS[posmod(i + dir, SHAKE_STEPS.size())])


static func shake_index() -> int:
	var best := 0
	for i in SHAKE_STEPS.size():
		if absf(SHAKE_STEPS[i] - float(get_value("shake"))) < absf(SHAKE_STEPS[best] - float(get_value("shake"))):
			best = i
	return best


## Cycles a choice by one step (dir = ±1), wrapping: three values unless CHOICE_COUNTS says otherwise.
static func step_choice(key: String, dir: int) -> void:
	set_value(key, posmod(int(get_value(key)) + dir, CHOICE_COUNTS.get(key, 3)))


## Cycles the colourblind mode through all four (dir = ±1), wrapping.
static func step_colorblind(dir: int) -> void:
	set_value("colorblind", posmod(int(get_value("colorblind")) + dir, SignalPalette.MODE_NAMES.size()))


## How much the right stick's aim turn and landing-point speed is scaled (the Aim speed option).
static func aim_speed_mult() -> float:
	return AIM_SPEED_MULT[int(get_value("aim_speed"))]


static func camera_distance() -> float:
	return CAMERA_METERS[int(get_value("camera"))]


static func _clean(key: String, v: Variant) -> Variant:
	if DEFAULTS[key] is bool:
		return bool(v)
	if key == "loot_rules":
		return LootRules.clean(v)
	if key == "colorblind":
		return clampi(int(v), 0, SignalPalette.MODE_NAMES.size() - 1)
	if key == "loot_rarity":
		return clampi(int(v), 0, LootFilter.RARITY_NAMES.size() - 1)
	if key == "loot_tier":
		return clampi(int(v), 0, LootFilter.TIER_NAMES.size() - 1)
	if DEFAULTS[key] is int:
		return clampi(int(v), 0, CHOICE_COUNTS.get(key, 3) - 1)
	return clampf(float(v), 0.0, 1.0)


# --- Applying ------------------------------------------------------------------------------

static func apply() -> void:
	for k in values:
		apply_key(k)


static func apply_key(key: String) -> void:
	match key:
		"master":
			_set_bus(&"Master", values.master)
		"music":
			_set_bus(&"Music", values.music)
		"effects":
			_set_bus(Sfx.BUS, values.effects)
		"ambience":
			_set_bus(&"Ambience", values.ambience)
		"shake":
			CameraRig.shake_scale = values.shake
		"camera":
			CameraRig.base_distance = camera_distance()
			var tree := Engine.get_main_loop() as SceneTree
			if tree:   # step 376: changed from the pause menu, a camera already in the world moves too
				tree.call_group("camera_rig", "use_base_distance")
		"text_size":
			var t := Engine.get_main_loop() as SceneTree
			if t:
				t.call_group(TEXT_GROUP, "apply_text_size")
		"loot_rules":
			var world := Engine.get_main_loop() as SceneTree
			if world:   # what already lies on the ground changes colour too
				world.call_group(&"pickups", "apply_filter")
		"quality":
			GraphicsQuality.use(values.quality)
		"render_scale":
			GraphicsQuality.use_scale(RENDER_SCALES[values.render_scale])
		"frame_cap":
			Engine.max_fps = FRAME_CAPS[values.frame_cap]
		"fullscreen", "vsync":
			if DisplayServer.get_name() == "headless":
				return
			if key == "fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen
					else DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync
					else DisplayServer.VSYNC_DISABLED)


## The index of a bus, made (sending to Master) if it doesn't exist yet.
static func bus(name: StringName) -> int:
	var i := AudioServer.get_bus_index(name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, &"Master")
	return i


static func _set_bus(name: StringName, v: float) -> void:
	var i := AudioServer.get_bus_index(name)
	if i == -1:
		return   # made later (Sfx, the title theme), which apply their volume then
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


## Applies a bus's volume right after it is made.
static func apply_bus(name: StringName) -> void:
	ensure_loaded()
	match name:
		&"Music":
			apply_key("music")
		Sfx.BUS:
			apply_key("effects")
		&"Ambience":
			apply_key("ambience")
