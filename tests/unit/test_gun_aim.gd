extends TestCase
## Gun aim mode (hold Aim, guns only): the rebindable action, strafe speed, melee untouched,
## the stick moving a lobbed round's landing point, the reticle's target.

const FILE := "user://test_gun_aim.cfg"


func _player(family: String) -> PlayerController:
	PlayerInput.path = FILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	PlayerInput.reset()
	PlayerInput.ensure(0)
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.weapon = SliceContent.weapon(family)
	return p


func _hold(p: PlayerController, down: bool) -> void:
	var act := PlayerInput.action(0, "aim")
	if down:
		Input.action_press(act)
	else:
		Input.action_release(act)
	p._update_aim(1.0 / 60.0)


func test_aim_action_exists_and_rebinds() -> void:
	_player("Rifle").queue_free()
	check("aim" in PlayerInput.ACTIONS, "aim is an action")
	check(InputMap.has_action(PlayerInput.action(0, "aim")), "and is registered")
	check(PlayerInput.describe("aim", "key").contains("Right click"), "right mouse aims by default")
	eq(PlayerInput.short_name("aim", "pad"), "LT", "the pad aims with the left trigger (L2 on PlayStation)")
	check(not PlayerInput.describe("block", "pad").contains("LT"), "and the left trigger no longer guards")
	var listed := false
	for r in PlayerInput.LABELS:
		listed = listed or r[0] == "aim"
	check(listed, "it is on the controls page")
	PlayerInput.rebind("aim", "key", PlayerInput.key_spec(KEY_R))
	eq(PlayerInput.describe("aim", "key"), OS.get_keycode_string(KEY_R), "aim rebinds to R")
	PlayerInput.reset()


func test_aim_mode_is_for_guns_only() -> void:
	for fam in ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]:
		var g := _player(fam)
		_hold(g, true)
		check(g.is_aiming(), "%s aims" % fam)
		near(g.move_mult(), Tuning.AIM_STRAFE_SPEED, 0.001, "%s strafes at the aim speed" % fam)
		_hold(g, false)
		check(not g.is_aiming(), "%s stops aiming on release" % fam)
		near(g.move_mult(), 1.0, 0.001, "and runs again")
		g.queue_free()
	for fam in ["Longblade", "Warhammer"]:
		var m := _player(fam)
		_hold(m, true)
		check(not m.is_aiming(), "%s ignores the aim button" % fam)
		_hold(m, false)
		m.queue_free()


func test_melee_keeps_the_old_slowdowns() -> void:
	var m := _player("Longblade")
	near(m.move_mult(), 1.0, 0.001, "free running")
	m._swing_cd = 0.2
	near(m.move_mult(), Tuning.SWING_MOVE_MULT, 0.001, "mid combo")
	m._swing_cd = 0.0
	m._cast_lock = 0.3
	near(m.move_mult(), Tuning.SWING_MOVE_MULT, 0.001, "casting")
	m._cast_lock = 0.0
	m._hold = 0.5
	near(m.move_mult(), Tuning.WINDUP_MOVE_MULT, 0.001, "holding a charge")
	near(Tuning.SWING_MOVE_MULT, 0.6, 0.001, "swing share restored")
	near(Tuning.WINDUP_MOVE_MULT, 0.75, 0.001, "wind-up share restored")
	m.queue_free()


func test_lobber_landing_follows_aim_and_clamps() -> void:
	var p := _player("Lobber")
	p.global_position = Vector3.ZERO
	_hold(p, true)
	p.aim_yaw = 0.0
	p.aim_dist = 7.0
	_hold(p, true)
	var t := p.aim_target()
	check(t.ring, "a lobbed round shows a ground ring")
	near(float(t.radius), p.weapon.blast_radius, 0.001, "sized to the blast radius")
	near(Vector2(t.ground.x, t.ground.z).length(), 7.0, 0.05, "it lands where the aim is")
	check(t.ground.z < 0.0, "ahead of a body facing -Z")
	p.aim_dist = 99.0
	_hold(p, true)
	near(p.aim_dist, p.weapon.reach, 0.001, "clamped to the weapon's range")
	near(p._aim_distance(p._aim_vector()), p.weapon.reach, 0.001, "the shot flies that far")
	p.aim_dist = 0.5
	_hold(p, true)
	near(p.aim_dist, 3.0, 0.001, "and not nearer than the minimum")
	_hold(p, false)
	p.queue_free()


func test_straight_gun_reticle_marks_the_first_body() -> void:
	var p := _player("Rifle")
	p.global_position = Vector3.ZERO
	_hold(p, true)
	p.aim_yaw = 0.0
	var t := p.aim_target()
	check(not t.ring and t.enemy == null, "a crosshair on empty ground, nothing locked")
	near(Vector2(t.point.x, t.point.z).length(), p.weapon.reach, 0.05, "at full range")
	_hold(p, false)
	p.queue_free()
