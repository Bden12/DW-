extends TestCase
## Step 360: the Royals against a strong build (RoyalPressure): HP can't pass a phase before the boss has made its moves, no
## blow skips a phase, topples don't chain, guards come in (unpaid, gone with the Royal), circles land where you stand, and
## late regular enemies hit harder.

const KINDS := ["Solarch", "Lunarch", "Astrarch"]


func _royal(kind: String) -> Enemy:
	var world := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	world.add_child(pc)
	pc.global_position = Vector3(1153, 0, -1150)
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 61, Enums.Variant.NORMAL, 7)
	world.add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3(1150, 0, -1150)
	e.target = pc
	return e


func _hit(e: Enemy, dmg: float) -> void:
	e.receive({"damage": dmg, "crit": false, "blocked": false}, e.target)


func test_a_huge_blow_never_passes_a_phase_and_it_can_still_die() -> void:
	for kind in KINDS:
		var e := _royal(kind)
		_hit(e, 1.0e6)
		near(e.hp, e.max_hp * 0.65, 2.0, "%s: held at the end of phase 1" % kind)
		check(e.pressure.holding(), "%s holds" % kind)
		_hit(e, 1.0e6)
		near(e.hp, e.max_hp * 0.65, 2.0, "%s: a held Royal takes nothing" % kind)
		for i in Tuning.RP_PHASE_MOVES:
			e.pressure.move_done()
		check(not e.pressure.holding(), "%s: its moves made, it can be hurt again" % kind)
		_hit(e, 1.0e6)
		check(e.hp > e.max_hp * 0.3, "%s: still one threshold at a time" % kind)
		e.phase = 3
		e.pressure.phase_began()
		_hit(e, 1.0e6)
		check(not e.is_dead(), "%s: the last phase is held too" % kind)
		for i in Tuning.RP_PHASE_MOVES:
			e.pressure.move_done()
		_hit(e, 1.0e6)
		check(e.is_dead(), "%s: then it falls" % kind)
		e.get_parent().free()


func test_topples_do_not_chain() -> void:
	for kind in KINDS:
		var e := _royal(kind)
		e._topple()
		e.stage = e.Stage.IDLE
		_hit(e, 1000.0)
		eq(e.break_gauge, 0.0, "%s: the gauge stays empty after a topple" % kind)
		for i in Tuning.RP_TOPPLE_MOVES:
			e.pressure.move_done()
		_hit(e, 1000.0)
		check(e.break_gauge > 0.0, "%s: until it has made its moves" % kind)
		e.get_parent().free()


func test_guards_come_in_unpaid_and_leave_with_it() -> void:
	for kind in KINDS:
		var e := _royal(kind)
		e.pressure.tick(Tuning.RP_ADD_FIRST + 0.1, true)
		eq(e.pressure.calls, 1, "%s calls its guards" % kind)
		eq(e.pressure.adds_alive(), int(Tuning.RP_ADD_COUNT[0]))
		var b: BossAdds = e.pressure.adds[0]
		var add: Enemy = b._maker(e.pressure.kinds[0], Enums.Variant.NORMAL, 5).call(e.global_position)
		eq(add.reward_mult, 0.0, "a guard pays nothing")
		for i in 6:
			e.pressure.tick(Tuning.RP_ADD_CD + 0.1, true)
		check(e.pressure.adds_alive() <= int(Tuning.RP_ADD_MAX[0]), "%s: never past the cap" % kind)
		e.pressure.clear()
		check(add.is_queued_for_deletion() and e.pressure.adds_alive() == 0, "%s: they go with it" % kind)
		e.get_parent().free()


func test_a_star_strike_lands_where_you_stood() -> void:
	for kind in KINDS:
		var e := _royal(kind)
		var pc: PlayerController = e.target
		e.pressure.tick(Tuning.RP_STRIKE_FIRST + 0.1, false)
		e.pressure.tick(0.05, false)
		eq(e.pressure.strikes, 1, "%s lays a circle" % kind)
		var c: AttackTelegraph = e.pressure._circles[0]
		near(c.global_position.distance_to(Vector3(pc.global_position.x, 0.03, pc.global_position.z)), 0.0, 0.05)
		var before := pc.hp
		pc.global_position += Vector3(6, 0, 0)
		e.pressure._land(c.global_position, c.radius)
		eq(pc.hp, before, "step out and it misses")
		pc.global_position -= Vector3(6, 0, 0)
		e.pressure._land(c.global_position, c.radius)
		check(pc.hp < before, "%s: stay and it hurts" % kind)
		e.get_parent().free()


func test_late_regulars_hit_harder_and_early_ones_do_not() -> void:
	near(Tuning.regular_dmg(10), Tuning.REGULAR_DMG, 0.0001)
	near(Tuning.regular_dmg(36), Tuning.REGULAR_DMG, 0.0001, "region 2 ends before the climb")
	near(Tuning.regular_dmg(38), Tuning.REGULAR_DMG * 1.9, 0.0001, "step 370: region 3's floor is on it")
	near(Tuning.regular_dmg(54), Tuning.REGULAR_DMG * 2.8, 0.0001, "region 4's floor, as step 360 left it")
	near(Tuning.regular_dmg(70), Tuning.REGULAR_DMG * 2.8, 0.0001, "and it holds")
	for lv in range(1, 80):
		check(Tuning.regular_dmg(lv + 1) >= Tuning.regular_dmg(lv), "never falls at Lv %d" % lv)
