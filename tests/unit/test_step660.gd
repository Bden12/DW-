extends TestCase
## Step 660 (owner: "slow heavy hitters only"): a small parry sign before a brute's plain blow.

const AT := Vector3(4200, 0, 4200)
const HEAVY := ["Brinecrab Sentinel", "Bulwark", "Comet Toad", "Gloomtoad", "Rustcarapace", "Starshell Sentinel", "Voltoad"]


func _enemy(kind: String) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 41, Enums.Variant.NORMAL, 7, Enums.Mode.NORMAL)
	own(e)
	return e


func _player() -> PlayerController:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	own(pc)
	pc.setup(p, SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	return pc


func test_which_kinds_are_slow_and_heavy() -> void:
	var got := []
	for k in SliceContent.ENEMIES:
		if _enemy(k).is_heavy_hitter():
			got.append(k)
	got.sort()
	eq(got, HEAVY)
	check(not _enemy("Sluiceguard").is_heavy_hitter() and not _enemy("Custodian").is_heavy_hitter(), "never a boss")


func test_the_sign_comes_late_in_the_wind_up_and_goes_with_it() -> void:
	var pc := _player()
	pc.global_position = AT
	var e := _enemy("Bulwark")
	TestCase.tree.root.add_child(e)
	e.global_position = AT + Vector3(0, 0, 1.6)
	e.target = pc
	var lead := Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD
	e._begin_windup()
	e._timer = lead + 0.1
	e._say_heavy(1.6)
	check(e._parry_call == null, "not yet, however long the blow is held")
	e._timer = lead
	e._say_heavy(30.0)
	check(e._parry_call == null, "nor for a blow that can't reach you")
	e._say_heavy(1.6)
	check(e._parry_call != null and e._parry_call.visible, "now")
	eq(e._parry_call.text, "◆", "the small one")
	e._state = Enemy.State.RECOVER
	e._timer = 5.0
	e._physics_process(0.01)
	check(not e._parry_call.visible, "gone with the blow")
	e._begin_windup()
	check(not e._heavy_said, "the next blow has its own")
	var quick := _enemy("Gristlehop")
	quick.target = pc
	quick._timer = 0.1
	quick._say_heavy(1.0)
	check(quick._parry_call == null, "a quick biter shows nothing")


func test_an_ordeals_guardian_keeps_its_own_sign() -> void:
	var g := OrdealGuardian.make("Gloomtoad", 20, Enums.Mode.NORMAL, [&"shatter"], {}, 5)
	own(g)
	check(not g.is_heavy_hitter(), "one sign a blow")
