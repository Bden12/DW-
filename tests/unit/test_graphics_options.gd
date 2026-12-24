extends TestCase
## Step 485: graphics quality, render scale, frame limit, and the pause when the window or the pad goes away.


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## Puts the options back as they were.
func _keep() -> Callable:
	var before := GameSettings.values.duplicate()
	return func():
		GameSettings.values = before
		for k in ["quality", "render_scale", "frame_cap"]:
			GameSettings.apply_key(k)


func test_the_default_is_the_approved_look() -> void:
	eq(GameSettings.DEFAULTS.quality, GraphicsQuality.HIGH)
	eq(GameSettings.RENDER_SCALES[GameSettings.DEFAULTS.render_scale], 1.0)
	eq(GameSettings.FRAME_CAPS[GameSettings.DEFAULTS.frame_cap], 0)
	var back := _keep()
	GameSettings.set_value("quality", 0)
	GameSettings.set_value("quality", 2)
	var host := Node3D.new()
	_root().add_child(host)
	var look := WorldLook.build(host)
	var env: Environment = look.env
	var sun: DirectionalLight3D = look.sun
	check(env.ssao_enabled and env.glow_enabled and not env.volumetric_fog_enabled, "contact shading and glow, no damp air")
	eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	eq(sun.directional_shadow_max_distance, 90.0)
	check(sun.directional_shadow_blend_splits, "shadow steps blend")
	eq(int(_root().msaa_3d), int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")), "the project's own MSAA")
	eq(int(_root().screen_space_aa), Viewport.SCREEN_SPACE_AA_DISABLED)
	host.free()
	back.call()


func test_a_level_changes_the_world_already_built_and_keeps_its_light() -> void:
	var back := _keep()
	var host := Node3D.new()
	_root().add_child(host)
	var look := WorldLook.build(host)
	var env: Environment = look.env
	var sun: DirectionalLight3D = look.sun
	WorldLook.apply(env, sun, 1.0)
	var light := [sun.light_color, sun.light_energy, env.ambient_light_energy, env.fog_density, env.adjustment_contrast]
	GameSettings.set_value("quality", 0)
	check(not env.ssao_enabled, "no contact shading on Low")
	eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	eq(int(_root().msaa_3d), Viewport.MSAA_DISABLED)
	check(sun.shadow_enabled and env.glow_enabled, "shadows and the aether's glow stay on every level")
	eq([sun.light_color, sun.light_energy, env.ambient_light_energy, env.fog_density, env.adjustment_contrast], light)
	GameSettings.set_value("quality", 1)
	check(env.ssao_enabled, "back on Medium")
	host.free()
	back.call()


func test_the_deeps_damp_air_follows_the_level() -> void:
	var back := _keep()
	GameSettings.set_value("quality", 0)
	var host := Node3D.new()
	_root().add_child(host)
	var look := WorldLook.build(host)
	var env: Environment = look.env
	WorldLook.apply_deep(env, look.sun)
	check(not env.volumetric_fog_enabled, "none on Low")
	GameSettings.set_value("quality", 2)
	check(env.volumetric_fog_enabled, "back at once on High")
	WorldLook.leave_deep(env, look.sun)
	check(not env.volumetric_fog_enabled, "left behind")
	GameSettings.set_value("quality", 1)
	check(not env.volumetric_fog_enabled, "a change outside the Deep brings none")
	host.free()
	back.call()


func test_scale_and_frame_limit_apply_step_and_clamp() -> void:
	var back := _keep()
	GameSettings.set_value("render_scale", 0)
	near(_root().scaling_3d_scale, 0.5)
	eq(int(_root().scaling_3d_mode), Viewport.SCALING_3D_MODE_FSR)
	GameSettings.step_choice("render_scale", -1)
	near(_root().scaling_3d_scale, 1.0)
	eq(int(_root().scaling_3d_mode), Viewport.SCALING_3D_MODE_BILINEAR)
	GameSettings.set_value("frame_cap", 3)
	eq(Engine.max_fps, 60)
	GameSettings.set_value("frame_cap", 99)
	eq(Engine.max_fps, 144, "clamped to the last")
	GameSettings.step_choice("frame_cap", 1)
	eq(Engine.max_fps, 0, "wraps to no limit")
	GameSettings.set_value("quality", 9)
	eq(GraphicsQuality.level, GraphicsQuality.HIGH)
	eq(GameSettings.CHOICE_COUNTS.render_scale, GameSettings.RENDER_SCALES.size())
	eq(GameSettings.CHOICE_COUNTS.frame_cap, GameSettings.FRAME_CAPS.size())
	back.call()


func _key(down: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = down
	return ev


func _away() -> AwayPause:
	var a := AwayPause.new()
	_root().add_child(a)
	a.live = true
	return a


func test_losing_the_window_pauses_until_a_button_is_let_go() -> void:
	var back := _keep()
	GameSettings.set_value("away_pause", true)
	var tree := _root().get_tree()
	var a := _away()
	a.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(tree.paused and a.is_paused(), "stopped")
	a._process(1.0)
	a._input(_key(true))
	a._input(_key(false))
	check(tree.paused, "nothing counts while the window is behind")
	a.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(tree.paused, "coming back doesn't resume by itself")
	a._input(_key(true))
	a._input(_key(false))
	check(tree.paused, "nor does the press that brought it back")
	a._process(1.0)
	a._input(_key(true))
	check(tree.paused, "not on the press")
	a._input(_key(false))
	check(not tree.paused and not a.is_paused(), "on the release")
	a.free()
	back.call()


func test_it_leaves_other_pauses_alone() -> void:
	var back := _keep()
	var tree := _root().get_tree()
	var a := _away()
	tree.paused = true
	check(not a.away("focus"), "a menu has stopped the game already")
	tree.paused = false
	GameSettings.set_value("away_pause", false)
	check(not a.away("focus") and not tree.paused, "switched off")
	GameSettings.set_value("away_pause", true)
	a.held = func(): return true
	check(a.away("focus"), "stopped")
	a.resume()
	check(tree.paused, "a menu that opened underneath keeps it stopped")
	tree.paused = false
	a.held = Callable()
	a.away("focus")
	a.free()
	check(not tree.paused, "leaving the scene never leaves the next one stopped")
	back.call()


func test_only_the_pad_in_use_pauses_when_it_goes() -> void:
	var back := _keep()
	GameSettings.set_value("away_pause", true)
	var tree := _root().get_tree()
	var a := _away()
	PlayerInput.note_event(_key(true))
	a._on_joy(0, false)
	check(not tree.paused, "playing on the keyboard")
	var b := InputEventJoypadButton.new()
	b.pressed = true
	PlayerInput.note_event(b, "Xbox Controller")
	a._on_joy(0, true)
	check(not tree.paused, "one plugged in")
	a._on_joy(0, false)
	check(tree.paused, "the one in use is gone")
	eq(a._title.text, "Gamepad disconnected")
	a.free()
	PlayerInput.note_event(_key(true))
	back.call()
