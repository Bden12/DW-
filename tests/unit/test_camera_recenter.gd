extends TestCase
## Camera recenter (playtest C1): the tap swings the view behind the facing by the short way,
## R3 / Tab are bound and free, and the Camera follow option is kept.

func test_recenter_matches_facing() -> void:
	var rig := CameraRig.new()
	var p := Node3D.new()
	rig.target = p
	for facing in [0.0, 1.0, -2.5, 3.0, 5.5]:
		p.rotation.y = facing
		rig.yaw = 0.3
		rig.recenter()
		near(absf(angle_difference(rig.yaw, facing)), 0.0, 0.001, "yaw behind facing %.1f" % facing)
	rig.yaw = 6.0   # already wound past a turn: it still takes the short way
	p.rotation.y = 0.2
	rig.recenter()
	check(absf(rig.yaw - 6.0) < PI, "short way round")
	p.free()
	rig.free()


func test_recenter_skips_a_stick_aim() -> void:
	var rig := CameraRig.new()
	var p := AimStub.new()
	rig.target = p
	p.rotation.y = 2.0
	rig.yaw = 0.5
	rig.recenter()
	eq(rig.yaw, 0.5, "the aim already steers the camera")
	p.free()
	rig.free()


func test_bindings_and_option() -> void:
	PlayerInput.path = "user://test_camera_recenter.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerInput.path))
	PlayerInput.reset()
	PlayerInput.ensure(0)
	eq(PlayerInput.describe("camera_recenter", "key"), OS.get_keycode_string(KEY_TAB), "Tab on keys")
	check(PlayerInput.describe("camera_recenter", "pad") in ["R3", "RS"], "R3 on pad (RS on Xbox labels)")
	for other in PlayerInput.ACTIONS:
		if other != "camera_recenter":
			check(not PlayerInput.button_spec(JOY_BUTTON_RIGHT_STICK) in PlayerInput.bindings[other]["pad"], "R3 free of " + other)
			check(not PlayerInput.key_spec(KEY_TAB) in PlayerInput.bindings[other]["key"], "Tab free of " + other)
	eq(GameSettings.DEFAULTS["cam_follow"], false, "Camera follow starts Free")


class AimStub extends Node3D:
	func aim_drives_camera() -> bool:
		return true
