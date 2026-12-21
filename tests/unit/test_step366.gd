extends TestCase
## Step 366 (owner's call): once in phase 1 the Zenith Sovereign calls two Elites and a Zenith Marshal; they pay nothing and go
## when the floor breaks or the fight is cleared.


func _sovereign() -> ZenithSovereign:
	var world := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	world.add_child(pc)
	pc.global_position = Vector3(1159, 0, -1150)
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 65, Enums.Variant.NORMAL, 7)
	e.add_to_group(&"room_t366")
	world.add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3(1150, 0, -1150)
	e.set_arena(e.global_position, 30.0)
	e.target = pc
	return e


## Brings the called ones out without waiting for SpawnStyle's drop.
func _land(e: ZenithSovereign) -> Array:
	var out: Array = []
	for b in e.pressure.adds:
		for s in b._spawners:
			out.append(s.make.call(s.global_position))
			s.free()
		b._spawners.clear()
	return out


func test_two_elites_and_a_marshal_come_once() -> void:
	var e := _sovereign()
	e._tick_warband(Tuning.ZS_WARBAND_AT - 0.1)
	eq(e.pressure.adds_alive(), 0, "not at once")
	e._tick_warband(0.2)
	eq(e.pressure.adds_alive(), 3, "three are on their way")
	var came := _land(e)
	eq(came.map(func(a): return a.kind), ["Dawn Lion", "Tidemoth", "Zenith Marshal"], "the guards and their commander")
	eq(came.map(func(a): return a.variant), [Enums.Variant.ELITE, Enums.Variant.ELITE, Enums.Variant.NORMAL], "two Elites, one leader")
	for a in came:
		eq(a.reward_mult, 0.0, a.kind + " pays nothing")
		check(a.is_in_group(&"room_t366"), a.kind + " belongs to the boss's room")
		check(a.global_position.distance_to(e.target.global_position) > 5.0, a.kind + " doesn't land on the player")
	came[2].squad.muster(e.get_tree())
	check(came[0].squad == came[2].squad and came[1].squad == came[2].squad, "the Marshal leads both")
	check(e.squad == null, "but never the Sovereign")
	e._tick_warband(100.0)
	eq(e.pressure.adds_alive(), 3, "called once only")
	e.get_parent().free()


func test_they_leave_when_the_floor_breaks_or_the_fight_ends() -> void:
	for how in ["phase 3", "cleared"]:
		var e := _sovereign()
		e._tick_warband(Tuning.ZS_WARBAND_AT + 0.1)
		var came := _land(e)
		if how == "phase 3":
			e._on_phase_start(2)
			eq(e.pressure.adds_alive(), 3, "phase 2 keeps them")
			e._on_phase_start(3)
		else:
			e.clear_arena()
		eq(e.pressure.adds_alive(), 0, how + ": none left")
		check(came.all(func(a): return a.is_queued_for_deletion()), how + ": they are gone")
		e.get_parent().free()


func test_none_come_after_phase_1() -> void:
	var e := _sovereign()
	e.phase = 2
	e._tick_warband(100.0)
	check(not e.warband_called and e.pressure.adds_alive() == 0, "phase 1 only")
	e.get_parent().free()
