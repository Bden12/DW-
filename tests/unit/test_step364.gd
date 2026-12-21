extends TestCase
## Step 364: the Zenith Sovereign shares the Royals' hold (RoyalPressure): no phase is burst past, topples don't chain, its gems
## can still be broken while it is held, and it calls no guards and lays no circles.


func _sovereign() -> ZenithSovereign:
	var world := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	world.add_child(pc)
	pc.global_position = Vector3(1153, 0, -1150)
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 65, Enums.Variant.NORMAL, 7)
	world.add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3(1150, 0, -1150)
	e.target = pc
	return e


func _hit(e: Enemy, dmg: float) -> void:
	e.receive({"damage": dmg, "crit": false, "blocked": false}, e.target)


func test_it_holds_until_its_cycles_are_done() -> void:
	var e := _sovereign()
	_hit(e, 1.0e7)
	near(e.hp, e.max_hp * 0.65, 2.0, "held at the end of phase 1")
	for i in Tuning.RP_PHASE_MOVES:
		e._end_lock()
	check(not e.pressure.holding(), "two whole cycles free it")
	_hit(e, 1.0e7)
	check(e.hp < e.max_hp * 0.65 and e.hp > e.max_hp * 0.3, "one threshold at a time")
	e.get_parent().free()


func test_a_held_sovereigns_open_gem_still_breaks() -> void:
	var e := _sovereign()
	_hit(e, 1.0e7)
	e.stage = ZenithSovereign.Stage.LOCK
	e.locked_ring = 0
	var hp := e.hp
	_hit(e, e.gem_max * 2.0)
	eq(e.hp, hp, "its HP stands")
	eq(e.gems_broken(), 1, "the open ring's gem broke")
	e.get_parent().free()


func test_topples_do_not_chain_and_no_guards_come() -> void:
	var e := _sovereign()
	e._topple()
	e.stage = ZenithSovereign.Stage.IDLE
	_hit(e, 1000.0)
	eq(e.break_gauge, 0.0, "the gauge stays empty after a topple")
	for i in Tuning.RP_TOPPLE_MOVES:
		e.pressure.move_done()
	_hit(e, 1000.0)
	check(e.break_gauge > 0.0, "until its cycles are done")
	e.pressure.tick(60.0, false)
	eq(e.pressure.calls + e.pressure.strikes, 0, "no guards, no circles")
	e.get_parent().free()
