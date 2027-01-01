extends TestCase
## Step 709: once a heavy blow (a finisher, a heavy weapon's swing, a charged blow) has landed, the guard can cut in. What is left
## of the swing still holds back the next blow.

const FAR := Vector3(940, 0, 900)   # clear of anything another test leaves in the tree


## `bare` takes the model off: a blow then lands the moment it starts.
func _player(family: String, bare: bool = true) -> PlayerController:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.weapon = SliceContent.weapon(family)
	pc.weapon_item.weapon = pc.weapon
	if bare:
		pc.model = null
	pc.global_position = FAR
	pc.set_physics_process(false)
	return pc


func test_no_guard_before_the_blow_lands() -> void:
	var pc := _player("Warhammer", false)
	check(pc.can_guard(), "free to guard at rest")
	pc._combo_index = 2
	pc.swing()
	check(pc._swing_cd > 0.5, "a slow finisher")
	check(not pc.can_guard(), "you commit to the blow")
	pc._land_heavy(pc._swing_no)
	check(pc.can_guard(), "and are free once it has landed")


func test_heavy_blows_free_the_guard() -> void:
	for family in ["Warhammer", "Double-Head Axe", "Greatblade", "Lance"]:
		var pc := _player(family)
		pc._combo_index = 0
		pc.swing()
		check(pc._swing_cd > Tuning.GUARD_CUT and pc.can_guard(), "%s: any blow" % family)
	for family in ["Longblade", "Flail", "Rapier"]:
		var pc := _player(family)
		pc._combo_index = 0
		pc.swing()
		check(not pc.can_guard(), "%s: a plain swing keeps the old rule" % family)
		pc._combo_index = pc.weapon.combo.size() - 1
		pc.swing()
		check(pc.can_guard(), "%s: its finisher" % family)
		pc.charge_attack()
		check(pc._swing_cd > Tuning.GUARD_CUT and pc.can_guard(), "%s: a charged blow" % family)


func test_a_shot_and_a_draw_do_not() -> void:
	var pc := _player("Launcher")
	pc._heavy_landed = true
	pc.shoot(Tuning.CHARGE_MULT)
	check(not pc.can_guard(), "guns keep the old rule, charged or not")


func test_guard_is_no_faster_way_to_attack() -> void:
	var pc := _player("Warhammer")
	pc._combo_index = 2
	pc.swing()
	var left := pc._swing_cd
	pc._press_age = 0.0
	pc.guard_up()
	check(pc.guarding and pc.parry_open(), "a fresh press parries too")
	near(pc._swing_cd, left, 0.0001, "the rest of the swing still counts")
	pc.guard_down()
	check(pc._swing_cd > 0.0, "so the next blow waits as long as it did")
	pc._swing_cd = Tuning.GUARD_CUT
	pc.guard_up()
	near(pc._swing_cd, 0.0, 0.0001, "the last 0.12 s is cut, as before")


func test_a_late_blow_never_frees_the_next_swing() -> void:
	var pc := _player("Warhammer", false)
	var old := pc._start_swing(0.9)
	pc._start_swing(0.9)
	pc._land_heavy(old)
	check(not pc.can_guard(), "the swing it belonged to is over")


func test_a_cast_still_blocks_it() -> void:
	var pc := _player("Warhammer")
	pc.swing()
	pc._cast_lock = 0.3
	check(not pc.can_guard(), "no guard in a cast")
