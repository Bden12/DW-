extends TestCase
## Laser runs (plan row R3-22, step 295; GDD 14 "Laser runs"): the pace rule, the purge wall's catch (once, a hold,
## a throw forward onto a safe spot, never the killing blow), its grace for jolted or Bound players, the kill
## switch, grades and pay, the save fields, the adds by mode and the Test Range boost.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _running(r: LaserRun) -> void:
	r.start()
	check(r.state == LaserRun.State.RUNNING, "the run starts")


func test_gallery_corridor_keeps_the_pace_rule() -> void:
	var r := LaserRun.gallery()
	var issues := r.pace_issues()
	check(issues.is_empty(), "gallery pace: %s" % [issues])
	check(r.pace_lead() > 3.0, "the careful line reaches the console %.1f m ahead of the wall" % r.pace_lead())
	check(r.length >= 30.0 and r.length <= 40.0, "a 30-40 m corridor")
	var g := r.grade_times()
	check(g[0] > g[1] and g[1] > g[2], "Bronze > Silver > Gold: %s" % [g])
	near(g[2], snappedf(r.pace_time() * Tuning.LASER_RUN_GRADE_MULT[2], 0.5), 0.01, "Gold is a share over the clean line")
	r.free()


func test_pace_uses_the_real_gate_wait() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 4.0, 0.0)
	near(LaserRun.gate_wait(g, 0.5), 0.0, 0.001, "early in the dead window: go")
	near(LaserRun.gate_wait(g, g.gate_dead() - 0.1), g.gate_period() - g.gate_dead() + 0.1, 0.001, "too late in it: wait for the next")
	near(LaserRun.gate_wait(g, 2.8), g.gate_period() - 2.8, 0.001, "live: wait out the cycle")
	check(LaserRun.gate_wait(g, 3.0) <= g.gate_period(), "never more than one cycle")
	g.free()
	# The gallery's two gates are a green wave: a clean runner never waits.
	var r := LaserRun.gallery()
	near(r._pace(LaserRun.PACE_RUN).waits, 0.0, 0.001, "phased gates: no wait at run speed")
	r.free()


func test_badly_phased_gates_break_the_rule() -> void:
	# Two gates 2 m apart, each closing just as you arrive: two ~2 s waits let the wall through.
	var r := LaserRun.new()
	r.length = 34.0
	r.add_gate(10.0, 1.26 - 1.0 / 6.0)
	r.add_gate(12.0, 2.02)
	check(not r.pace_issues().is_empty(), "badly phased gates fail: %s" % [r.pace_issues()])
	var slow := LaserRun.new()
	slow.length = 34.0
	slow.add_obstacle(20.0, &"grates", 6.0)
	check(not slow.pace_issues().is_empty(), "an obstacle's cost counts too")
	r.free()
	slow.free()


func test_wall_catches_once_holds_and_throws_forward() -> void:
	var r := LaserRun.gallery()
	_running(r)
	var pc := _player()
	pc.position = Vector3(r.plate_x() + 1.0, 0, 0)
	var wall0 := r.wall_x
	r.advance(0.5, [pc])
	near(r.wall_x, wall0 + Tuning.LASER_RUN_WALL_SPEED * 0.5, 0.001, "the wall advances at its speed")
	eq(pc.hp, pc.max_hp, "ahead of the wall: untouched")
	pc.position.x = r.wall_x - 0.3
	r.advance(0.02, [pc])
	eq(r.catches, 1, "caught once")
	check(pc.hp < pc.max_hp, "the wall burns")
	check(pc.statuses.has(Enums.Status.BURN), "and sets Burn")
	check(pc._throw.x > 0.0 and pc._launch > 0.0, "thrown forward, up and ahead")
	var held := r.wall_x
	var hp := pc.hp
	r.advance(Tuning.LASER_RUN_HIT_AGAIN - 0.1, [pc])
	eq(r.catches, 1, "no second hit inside the hold")
	eq(pc.hp, hp, "no more damage")
	near(r.wall_x, held, 0.001, "the wall holds still after a catch")
	r.free()
	pc.free()


func test_throw_lands_ahead_of_the_wall_clear_of_beams() -> void:
	var r := LaserRun.gallery()
	_running(r)
	r.wall_x = 17.0
	var to := r.throw_target(16.5)
	check(to >= r.wall_x + Tuning.LASER_RUN_THROW, "at least %.0f m past the wall (%.1f)" % [Tuning.LASER_RUN_THROW, to])
	check(r.safe_at(to), "no run laser covers the landing")
	# The gate at 21 m (phase 1.8) is live 2.3-3.3 s into its cycle: a throw then never lands on its line.
	r.lasers[1]._t = 2.5 - 1.8
	r.wall_x = 14.5
	var to2 := r.throw_target(14.0)
	check(absf(to2 - 21.0) > LaserRun.SAFE_PAD, "a throw skips a live gate's line (%.1f)" % to2)
	r.add_obstacle(23.0, &"pool", 0.0, Vector2(21.0, 27.0))
	var to3 := r.throw_target(15.0)
	check(to3 > 27.0, "and never lands in a no-land span (%.1f)" % to3)
	r.free()


func test_a_thrown_player_is_not_hit_crossing_a_live_gate() -> void:
	var r := LaserRun.gallery()
	_running(r)
	var gate: LaserHazard = r.lasers[1]
	var pc := _player()
	r.wall_x = 18.0
	pc.position = Vector3(17.8, 0, 0)
	r.advance(0.01, [pc])
	eq(r.catches, 1, "caught")
	var hp := pc.hp
	# Mid-flight over the gate's line while it is live (2.3-3.3 s into its cycle).
	gate._t = 2.5 - gate.phase_offset
	pc.position = Vector3(21.0, 0.6, 0)
	gate.advance(0.05, [pc])
	eq(pc.hp, hp, "the throw carries you over the run's own live gate unhurt")
	gate.advance(LaserRun.THROW_TIME + 0.2, [pc])
	gate._t = 2.5 - gate.phase_offset
	gate.advance(0.01, [pc])
	check(pc.hp < hp, "standing in it after the throw still hurts")
	r.free()
	pc.free()


func test_wall_never_kills_and_spares_burn_when_low() -> void:
	var r := LaserRun.gallery()
	_running(r)
	var pc := _player()
	pc.hp = 2.0
	pc.position = Vector3(r.wall_x - 1.0, 0, 0)
	r.advance(0.02, [pc])
	check(pc.hp >= 1.0 and not pc.is_dead(), "never the killing blow (hp %.1f)" % pc.hp)
	check(not pc.statuses.has(Enums.Status.BURN), "no Burn below the safe share")
	r.free()
	pc.free()


func test_wall_waits_for_jolted_or_bound_players() -> void:
	var r := LaserRun.gallery()
	_running(r)
	var pc := _player()
	pc.position = Vector3(r.wall_x - 0.5, 0, 0)
	pc._jolt_t = 1.0
	var w := r.wall_x
	r.advance(0.5, [pc])
	near(r.wall_x, w, 0.001, "jolted: the wall pauses")
	eq(r.catches, 0, "and does not hit")
	pc._jolt_t = 0.0
	pc.statuses.apply(Enums.Status.BIND, 0.0, 0.0, false)
	r.advance(0.5, [pc])
	near(r.wall_x, w, 0.001, "Bound: the wall pauses")
	r.free()
	pc.free()


func test_only_players_are_caught() -> void:
	var r := LaserRun.gallery()
	_running(r)
	var other := Node3D.new()
	other.position = Vector3(r.wall_x - 1.0, 0, 0)
	r.advance(0.2, [other])
	eq(r.catches, 0, "lasers never hurt enemies (D3): the wall checks players only")
	r.free()
	other.free()


func test_kill_switch_powers_down_grades_and_pays_once() -> void:
	var r := LaserRun.gallery()
	_running(r)
	for l in r.lasers:
		check(l.active, "the run's lasers wake at the plate")
	for f in r.floors:
		check(f.active, "and its conveyors")
	r.advance(r.grade_times()[2] - 1.0, [])
	r.kill_switch()
	eq(r.state, LaserRun.State.DONE, "the console ends the run")
	for l in r.lasers:
		check(not l.active, "every run laser powers down")
	for f in r.floors:
		check(not f.active, "and every conveyor stops")
	eq(r.last_grade, LaserRun.Grade.GOLD, "under the Gold time")
	check(r.banner_text().contains("GOLD"), "the banner names the grade: %s" % r.banner_text())
	var pay := r.take_pay()
	eq(pay.shards, Tuning.LASER_RUN_SHARDS[LaserRun.Grade.GOLD], "Gold pays its shards")
	check(r.take_pay().is_empty(), "pay is once per trip")
	check(not r.can_start(), "no second run before the relay is lit")
	r.lit = true
	check(r.can_start(), "a lit relay offers a re-run for a grade")
	r.free()


func test_grade_thresholds() -> void:
	var g := [30.0, 20.0, 12.0]
	eq(LaserRun.grade_for(11.0, g), LaserRun.Grade.GOLD)
	eq(LaserRun.grade_for(12.0, g), LaserRun.Grade.GOLD)
	eq(LaserRun.grade_for(15.0, g), LaserRun.Grade.SILVER)
	eq(LaserRun.grade_for(25.0, g), LaserRun.Grade.BRONZE)
	eq(LaserRun.grade_for(31.0, g), LaserRun.Grade.NONE)
	eq(Tuning.LASER_RUN_SHARDS.size(), 4, "pay by grade: none, Bronze, Silver, Gold")
	eq(Tuning.LASER_RUN_GOLD.size(), 4)


func test_best_time_and_first_gold_save_with_defaults() -> void:
	var p := PlayerProgress.new()
	var a := LaserRun.record(p, &"gardens", LaserRun.Grade.SILVER, 20.0)
	check(a.record and not a.first_gold, "a first time is a record")
	var b := LaserRun.record(p, &"gardens", LaserRun.Grade.GOLD, 14.0)
	check(b.record and b.first_gold, "the first Gold pays its roll")
	var c := LaserRun.record(p, &"gardens", LaserRun.Grade.GOLD, 15.0)
	check(not c.record and not c.first_gold, "a slower Gold is neither")
	check(not LaserRun.record(p, &"range", LaserRun.Grade.NONE, 60.0).record, "no grade, no record")
	var back := SaveService.from_dict(SaveService.to_dict(p))
	near(float(back.laser_run_best.get("gardens", 0.0)), 14.0, 0.001, "the best survives a save")
	check(back.laser_run_gold.has("gardens"), "and so does the first Gold")
	var old := SaveService.to_dict(PlayerProgress.new())
	old.erase("laser_run_best")
	old.erase("laser_run_gold")
	var older := SaveService.from_dict(old)
	check(older.laser_run_best.is_empty() and older.laser_run_gold.is_empty(), "an older save has none")


func test_adds_by_mode() -> void:
	eq(Tuning.LASER_RUN_ADDS.size(), Enums.Mode.size(), "one adds list per Enums.Mode")
	check(LaserRun.adds_for(Enums.Mode.NORMAL).is_empty(), "no enemies on Normal")
	var asked: Array = []
	var r := LaserRun.gallery(Enums.Mode.VERY_HARD)
	r.spawner = func(kinds: Array, spots: Array) -> Array:
		asked.append_array(kinds)
		check(spots.size() == kinds.size(), "a spot per add")
		return []
	var n := r.lasers.size()
	_running(r)
	check(asked.has("Splicerling"), "Very Hard brings Splicerlings: %s" % [asked])
	eq(r.lasers.size(), n + 1, "and a low drone sweep")
	check(r.lasers[-1].low and r.lasers[-1].active, "the sweep is low and live")
	r.free()


func test_tripwire_boost_speeds_the_wall() -> void:
	var r := LaserRun.gallery()
	_running(r)
	near(r.wall_speed(), Tuning.LASER_RUN_WALL_SPEED, 0.001)
	r.boost()
	near(r.wall_speed(), Tuning.LASER_RUN_WALL_SPEED * Tuning.LASER_RUN_BOOST, 0.001, "a tripwire speeds it up")
	r.advance(Tuning.LASER_RUN_BOOST_TIME + 0.1, [])
	near(r.wall_speed(), Tuning.LASER_RUN_WALL_SPEED, 0.001, "for a while")
	r.free()
