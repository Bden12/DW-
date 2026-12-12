extends TestCase
## Controls: PlayStation-style default layout, rebinding with swaps, saving, the camera stick.

const FILE := "user://test_controls.cfg"


func _fresh() -> void:
	PlayerInput.path = FILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	PlayerInput.reset()
	PlayerInput.ensure(0)


func test_defaults_follow_the_playstation_layout() -> void:
	_fresh()
	eq(PlayerInput.short_name("attack", "pad"), "X", "attack is the left face button (Square on a PS pad)")
	eq(PlayerInput.short_name("interact", "pad"), "A", "interact is the bottom face button (Cross)")
	check(PlayerInput.describe("block", "pad").contains("RB") and PlayerInput.describe("block", "pad").contains("R2"), "block is R1/R2")
	eq(PlayerInput.describe("cam_left", "pad"), "-", "camera snaps are free on the pad (the stick turns it)")
	check(InputMap.action_get_events(PlayerInput.action(0, "attack")).size() >= 3, "attack has key, click and pad events")


func test_rebind_replaces_and_swaps() -> void:
	_fresh()
	PlayerInput.rebind("spell", "key", PlayerInput.key_spec(KEY_R))
	eq(PlayerInput.describe("spell", "key"), OS.get_keycode_string(KEY_R), "spell is now R")
	var evs := InputMap.action_get_events(PlayerInput.action(0, "spell"))
	var keys := evs.filter(func(e): return e is InputEventKey)
	eq(keys.size(), 1, "one key event, rebuilt in the InputMap")
	# Taking a key another action had: that one is left empty and takes spell's old key (a swap).
	PlayerInput.rebind("attack", "key", PlayerInput.key_spec(KEY_R))
	check(PlayerInput.describe("spell", "key") != "-", "no action is orphaned")
	# Pad: Square <-> Cross swap
	PlayerInput.rebind("attack", "pad", PlayerInput.button_spec(JOY_BUTTON_A))
	eq(PlayerInput.short_name("interact", "pad"), "X", "interact took attack's old button")


func test_saved_bindings_load_back() -> void:
	_fresh()
	PlayerInput.rebind("disk", "key", PlayerInput.key_spec(KEY_V))
	check(PlayerInput.save_to(), "saved")
	PlayerInput.load_from(FILE)
	eq(PlayerInput.describe("disk", "key"), OS.get_keycode_string(KEY_V), "disk is still V after loading")
	PlayerInput.reset()
	eq(PlayerInput.describe("disk", "key"), "L", "reset brings L back")


func test_bad_entries_and_fixed_movement() -> void:
	_fresh()
	var cfg := ConfigFile.new()
	cfg.set_value("key", "attack", ["nonsense", "k:74"])
	cfg.set_value("pad", "left", ["b:1"])
	cfg.save(FILE)
	PlayerInput.load_from(FILE)
	eq(PlayerInput.describe("attack", "key"), "J", "junk specs dropped")
	eq(PlayerInput.describe("left", "pad"), "Left stick left", "pad movement stays the stick")
	PlayerInput.reset()


func test_camera_stick_has_a_dead_zone() -> void:
	eq(PlayerInput.look_axis(0), 0.0, "no pad, no turn")


func test_xbox_and_playstation_profiles() -> void:
	_fresh()
	PlayerInput.apply_profile("xbox")
	eq(PlayerInput.profile, "xbox", "xbox profile applied")
	check(PlayerInput.describe("block", "pad").contains("LB") and PlayerInput.describe("block", "pad").contains("L2"), "xbox guards with LB/LT")
	check(PlayerInput.describe("attack", "pad").contains("R2"), "xbox strikes with RT too")
	eq(PlayerInput.describe("left", "pad"), "Left stick left", "movement stays the stick")
	# A custom change survives a save and load, and so does the profile.
	PlayerInput.rebind("disk", "pad", PlayerInput.button_spec(JOY_BUTTON_RIGHT_SHOULDER))
	check(PlayerInput.save_to(), "saved")
	PlayerInput.load_from(FILE)
	eq(PlayerInput.profile, "xbox", "profile kept")
	eq(PlayerInput.short_name("disk", "pad"), "RB", "custom button kept")
	PlayerInput.reset()
	eq(PlayerInput.short_name("disk", "pad"), "B", "reset returns the xbox default")
	PlayerInput.apply_profile("playstation")
	check(PlayerInput.describe("block", "pad").contains("RB"), "playstation guards with R1/R2")
	check(PlayerInput.describe("map", "pad").contains("Touchpad"), "touchpad opens the map on PlayStation")
	PlayerInput.apply_profile("playstation")
	PlayerInput.save_to()
