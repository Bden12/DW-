extends TestCase
## Step 48 (GDD 21 §1): damage-number hierarchy and merging, the number and camera settings,
## the telegraph flash.

const CFG := "user://test_step48.cfg"


func test_merge_one_swing() -> void:
	var st := {}
	check(not DamageNumbers.merge(st, 10, 1.0), "the first hit starts a number")
	check(DamageNumbers.merge(st, 7, 1.3), "a hit inside the window joins it")
	check(DamageNumbers.merge(st, 5, 1.7), "the window runs from the last hit")
	eq(st.total, 22, "one rising total")
	check(not DamageNumbers.merge(st, 4, 3.0), "a later hit starts a new number")
	eq(st.total, 4, "with its own total")


func test_filter() -> void:
	check(DamageNumbers.should_show(DamageNumbers.Mode.ALL, false, 1.0, 100.0), "All shows a small hit")
	check(not DamageNumbers.should_show(DamageNumbers.Mode.BIG, false, 5.0, 100.0), "Big hides a small hit")
	check(DamageNumbers.should_show(DamageNumbers.Mode.BIG, true, 1.0, 100.0), "but shows a crit")
	check(DamageNumbers.should_show(DamageNumbers.Mode.BIG, false, 13.0, 100.0), "and a big hit")
	check(not DamageNumbers.should_show(DamageNumbers.Mode.OFF, true, 99.0, 100.0), "Off shows nothing")


func test_kinds() -> void:
	eq(DamageNumbers.kind_of({"crit": true}, false), DamageNumbers.Kind.CRIT, "crit")
	eq(DamageNumbers.kind_of({"blocked": true, "crit": true}, false), DamageNumbers.Kind.BLOCK, "block wins")
	eq(DamageNumbers.kind_of({"dot": true}, true), DamageNumbers.Kind.DOT, "a dot")
	eq(DamageNumbers.kind_of({}, true), DamageNumbers.Kind.HURT, "damage to you")
	check(DamageNumbers.SIZE[DamageNumbers.Kind.NORMAL] < DamageNumbers.SIZE[DamageNumbers.Kind.HURT] and DamageNumbers.SIZE[DamageNumbers.Kind.HURT] < DamageNumbers.SIZE[DamageNumbers.Kind.CRIT], "hierarchy: normal < hurt < crit")
	check(DamageNumbers.SIZE[DamageNumbers.Kind.CRIT] > 56, "crits are big")


func test_settings() -> void:
	var keep := GameSettings.values.duplicate()
	GameSettings.load_from(CFG)
	eq(GameSettings.get_value("numbers"), 0, "numbers default to All")
	eq(GameSettings.camera_distance(), 14.0, "camera defaults to Normal")
	GameSettings.step_choice("numbers", 1)
	GameSettings.step_choice("numbers", 1)
	eq(GameSettings.NUMBERS_NAMES[GameSettings.get_value("numbers")], "Off", "All → Big → Off")
	GameSettings.step_choice("numbers", 1)
	eq(GameSettings.get_value("numbers"), 0, "wraps")
	GameSettings.set_value("camera", 0)
	eq(CameraRig.base_distance, 11.0, "Near is 11 m")
	GameSettings.set_value("camera", 2)
	eq(CameraRig.base_distance, 17.0, "Far is 17 m")
	GameSettings.set_value("camera", 9)
	eq(GameSettings.get_value("camera"), 2, "clamped")
	GameSettings.set_value("numbers", 1)
	check(GameSettings.save_to(CFG), "saves")
	GameSettings.load_from(CFG)
	eq(GameSettings.get_value("numbers"), 1, "numbers load")
	eq(GameSettings.get_value("camera"), 2, "camera loads")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	GameSettings.values = keep
	GameSettings.apply_key("camera")


func test_camera_framing_on_top() -> void:
	var rig := CameraRig.new()
	rig.distance = 11.0
	rig.frame_room(Vector3.ZERO, Vector2(10, 10))
	near(rig.frame_distance, 11.0, 0.0001, "a small room never pulls closer than Near")
	rig.frame_room(Vector3.ZERO, Vector2(30, 20))
	near(rig.frame_distance, 30.0 * Tuning.CAMERA_ROOM_FRAME, 0.0001, "a big room still pulls back")
	check(rig.frame_distance > 14.0, "a big room pulls back past Normal")
	rig.frame_room(Vector3.ZERO, Vector2(30, 20), Tuning.CAMERA_ROOM_FRAME_HOLLOW)
	near(rig.frame_distance, 30.0 * Tuning.CAMERA_ROOM_FRAME_HOLLOW, 0.0001, "the Hollow frames its big rooms closer")
	check(Tuning.CAMERA_ROOM_FRAME_HOLLOW < Tuning.CAMERA_ROOM_FRAME, "the Hollow pulls back less than the Spire")
	var hollow := BlightrootHollow.new()
	var spire := DrownedSpire.new()
	check(hollow.room_frame == Tuning.CAMERA_ROOM_FRAME_HOLLOW, "Blightroot Hollow uses its own framing")
	check(spire.room_frame == Tuning.CAMERA_ROOM_FRAME, "the Spire keeps the standard framing")
	hollow.free()
	spire.free()
	rig.free()


func test_telegraph_flash() -> void:
	eq(AttackTelegraph.flash_amount(1.0), 0.0, "no flash early")
	near(AttackTelegraph.flash_amount(0.125), 0.5, 0.0001, "half way into the last 0.25 s")
	eq(AttackTelegraph.flash_amount(0.0), 1.0, "full as it lands")
