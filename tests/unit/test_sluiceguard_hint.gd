extends TestCase
## Step 84: the Sluiceguard parry hint - a once-per-save tip with the real block button, and a cue
## on its strike during the parry window.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = Vector3(-1150, 0, 1150)
	return pc


func _guard(pc: PlayerController) -> Sluiceguard:
	var e := Sluiceguard.new()
	e.setup("Sluiceguard", 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = pc.global_position + Vector3(0, 0, 3)
	e.target = pc
	return e


func test_the_tip_names_the_real_block_button_and_shows_once() -> void:
	PlayerInput.reset_device()
	var pc := _player()
	var e := _guard(pc)
	var said: Array = []
	pc.notify.connect(func(t): said.append(t))
	check(e._meet_tip(), "first meeting gives the tip")
	check(pc.progress.quests_done.has(Sluiceguard.TIP_FLAG), "the flag is saved state")
	check(not e._meet_tip(), "not again")
	eq(said.size(), 1, "one message")
	var kind := "pad" if PlayerInput.using_pad() else "key"
	check(said[0].contains("(%s)" % PlayerInput.short_name("block", kind)), "it names the bound button")
	check(said[0].contains("Parry"), "it says parry")
	var d := SaveService.to_dict(pc.progress)
	check(d.quests_done.has(String(Sluiceguard.TIP_FLAG)) or d.quests_done.has(Sluiceguard.TIP_FLAG), "the flag is written to the save")
	e.free()
	pc.free()


func test_the_cue_appears_only_in_the_parry_window() -> void:
	var pc := _player()
	var e := _guard(pc)
	e._begin_windup()
	check(not e.parry_cue_active(), "no cue at the start of the wind-up")
	e._timer = Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD + 0.3
	e._physics_process(0.0)
	check(not e.parry_cue_active(), "none before the window")
	e._timer = Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD - 0.01
	e._physics_process(0.0)
	check(e.parry_cue_active(), "cue is up in the window")
	check(e._parry_call != null and e._parry_call.visible, "with a visible icon")
	e._state = Enemy.State.RECOVER
	e._physics_process(0.0)
	check(not e._parry_call.visible, "gone after the blow")
	e.free()
	pc.free()
