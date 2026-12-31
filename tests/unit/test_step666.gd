extends TestCase
## Step 666 (playtest 6 row B3; GDD 18 "The boss arena standard"): the Astrarch's room. Stars along the walls fire lines across the floor on their own
## clock, through its openings; a lit one can be pulled down on it; hardly ever a third red shape on you.

const DT := 0.05
## The middle, off it, by each kind of wall and in a corner: as near a wall as a charge takes it (WALL_MARGIN).
const SPOTS := [Vector3.ZERO, Vector3(-9, 0, 5), Vector3(20.5, 0, 3), Vector3(-4, 0, -18), Vector3(20.5, 0, 18), Vector3(-20.5, 0, -18)]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = 1.0e7
	return pc


## Its arena's middle is the world's; `quiet`: it casts nothing and no guard or circle comes, so only the room acts.
func _boss(target: Combatant, mode := Enums.Mode.NORMAL, quiet := true) -> Astrarch:
	var e := Astrarch.new()
	e.setup("Astrarch", 66, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Astrarch.START
	e.target = target
	e._physics_process(0.0)
	e._retarget = 1.0e6
	if quiet:
		e._attack_timer = 1.0e6
		e.pressure.kinds = []
	return e


func _tick(e: Astrarch) -> void:
	e._physics_process(DT)
	if e.hard != null:
		e.hard.tick(DT)
	for n in _root().get_children():
		if n.is_queued_for_deletion():
			n.free()
		elif n is AttackTelegraph:
			n._process(DT)


func _free(list: Array) -> void:
	for n in list:
		if n is Astrarch:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is StarCrater or n is BossAdds or n is Enemy or n is GPUParticles3D or n is Label3D \
				or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _hold_at(e: Astrarch, p: Combatant, at: Vector3, seconds: float) -> void:
	e.moves.cancel_all()
	e._idle(1.0)
	e._attack_timer = 1.0e6
	p.global_position = at + Vector3(-3.4 if at.x > 0.0 else 3.4, 0, -1.5 if at.z > 0.0 else 1.5)
	for k in roundi(seconds / DT):
		e.global_position = at
		_tick(e)
	e.global_position = at


func test_the_stars_wake_by_themselves_with_full_warning_on_every_mode() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE]:
		var p := _player(Vector3(2, 0, 3))
		var e := _boss(p, mode)
		var t := ArenaStandard.wakes(e)
		check(t <= 10.0, "awake in %.1f s" % t)
		eq(e.starfalls + e.line_runs + e.comet_runs, 0, "and it cast nothing")
		eq(e.sky.strokes[0].tell_time, Tuning.AS_RIM_WARN)
		var warned := 0.0
		while e.sky.lines().all(func(l): return not l.live) and warned < 3.0:
			_tick(e)
			warned += DT
		check(absf(warned - Tuning.AS_RIM_WARN) < 0.11, "live after its whole warning (%.2f s)" % warned)
		_free([p, e])


## The real kneel (2 s) is shorter than the standard's 2.5 s, and still sees one.
func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	var p := _player(Vector3.ZERO)
	for mode in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		var e := _boss(p, mode)
		for ph in [1, 2, 3]:
			e.phase = ph
			e._trickle_t = 1.0e6
			for i in SPOTS.size():
				for down in [false, true]:
					var wait: float = [0.0, 0.7, 1.4, 2.1][(i + ph) % 4]
					_hold_at(e, p, SPOTS[i], 3.0 + wait)
					if down:
						e._topple()
					else:
						var m := StarfallMove.new()
						m.leaves_craters = false
						e.moves.start(m, e, p, 1.0, true)
						e._cur = m
						e._enter(Astrarch.Stage.MOVE, 0.0)
						for k in 60:
							if e.is_open():
								break
							_tick(e)
					var got := ArenaStandard.opening(e, Tuning.AS_TOPPLE if down else Tuning.RK_STARFALL_KNEEL)
					var where := "phase %d at %s, %s" % [ph, SPOTS[i], "toppled" if down else "kneeling"]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: a line reaches its side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
		_free([e])
	_free([p])


func test_a_topple_is_half_as_busy_and_never_silent() -> void:
	var p := _player(Vector3(3.4, 0, 0))
	var e := _boss(p)
	var n := []
	for pace in [false, true]:
		var before := e.sky.fired
		for k in 1200:
			if pace:
				e.stage = Astrarch.Stage.TOPPLED
				e._stage_t = 9.0
			_tick(e)
		n.append(e.sky.fired - before)
	check(n[1] > 0 and n[1] < n[0], "60 s: %d strokes, %d toppled" % n)
	_free([p, e])


func test_each_phase_draws_another_figure() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p)
	var most := []
	for ph in [1, 2, 3]:
		e.phase = ph
		e._trickle_t = 1.0e6
		var m := 0
		var tall := false
		for k in 400:
			_tick(e)
			m = maxi(m, e.sky.lines().size())
			tall = tall or e.sky.strokes.any(func(s): return not s.first_low)
		most.append(m)
		eq(tall, ph > 1, "phase %d: tall lines only from the second" % ph)
	eq(most, [1, 2, 2], "lines at once")
	check(AstrarchSky.FIGURES[2] != AstrarchSky.FIGURES[3], "and the third is another figure")
	_free([p, e])


func test_it_waits_for_the_stags_own_lines_and_the_roar() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p)
	e._start_move("lines")
	while e._cur != null:
		eq(e.sky.fired, 0, "its own lines have the floor to themselves")
		_tick(e)
	var before := e.sky.fired
	e._enter(Astrarch.Stage.ROAR, 4.0)
	for k in 70:
		_tick(e)
	eq(e.sky.fired, before, "nor over a roar")
	_free([p, e])


func test_a_lit_star_is_pulled_down_on_it() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p)
	check(e.sky.stars.all(func(s): return not s.can_hook_pull()), "at rest a press still hooks a crater")
	while e.sky.lines().is_empty():
		_tick(e)
	var lit := e.sky.stars.filter(func(s): return s.can_hook_pull())
	eq(lit.size(), 2, "both ends of the line are lit")
	check(lit.all(func(s): return s.is_in_group(ShellPlate.GROUP)), "and the pull sees them")
	check(lit[0].hook_pulled(p), "pulled")
	eq(e.sky.lines(), [], "its line is out before it fired")
	eq(e.rim_pulled, 1)
	check(not lit[0].hook_pulled(p), "once")
	var hp := e.hp
	var crown := e.crown_hp
	e.rim_star_hit()
	near(hp - e.hp, e.max_hp * Astrarch.RIM_STAR_HP, 2.0)
	near(crown - e.crown_hp, e.crown_max * Tuning.AS_RIM_STAR_CROWN, 1.0)
	near(e.break_gauge, e.break_max * Tuning.AS_RIM_STAR_GAUGE, 1.0)
	var i: int = lit[0].index
	for k in roundi((Tuning.AS_RIM_DARK - 0.5) / DT):
		_tick(e)
		check(e.sky.strokes.all(func(m): return m.pairs.all(func(pr): return not i in pr)), "a star that is out fires nothing")
	for k in 20:
		_tick(e)
	check(lit[0].dark <= 0.0 and lit[0].visible, "and comes back")
	_free([p, e])


## The whole fight, guards and circles too, with you standing still at its side or running round it (a third can touch you for a moment).
func test_hardly_ever_a_third_red_shape_on_you() -> void:
	for ph in [1, 3]:
		for runs in [false, true]:
			var p := _player(Vector3(3, 0, 3))
			var e := _boss(p, Enums.Mode.HARD, false)
			e.phase = ph
			e.pressure._add_t = 1.0e6   # guards are not physics-ticked here
			var most := 0
			var third := 0
			seed(666 + ph)
			for k in roundi(60.0 * seeds(1, 4) / DT):
				p.hp = p.max_hp
				if runs:
					var a := k * DT * 1.2
					p.global_position = e.move_clamp(e.global_position + Vector3(cos(a), 0, sin(a)) * 4.5)
				_tick(e)
				most = maxi(most, e.sky.reds_on(p))
				third += int(e.sky.reds_on(p) > 2)
			var share := third * DT / (60.0 * seeds(1, 4))
			check(most <= 3 and share <= (0.01 if runs else 0.001), "phase %d, %s: %d red shapes on you at most, a third for %.1f%% of the time" % [
				ph, "running" if runs else "standing", most, share * 100.0])
			check(e.starfalls > 0 and e.sky.fired > 5 and e.pressure.strikes > 5, "all of it went on")
			_free([p, e])


func test_it_all_goes_when_the_fight_does() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p)
	while e.sky.lines().is_empty():
		_tick(e)
	e.clear_arena()
	eq(e.sky.lines(), [])
	check(e.sky.stars.is_empty(), "no star is left on the wall")
	_free([p, e])


func test_the_third_phase_draws_a_true_cross() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p)
	e.phase = 3
	for at in SPOTS:
		e.global_position = at
		p.global_position = e.move_clamp(at + Vector3(-3, 0, 1) if at.x > 0.0 else at + Vector3(3, 0, 1))
		var pts := range(Tuning.AS_RIM_STARS).map(e.sky.star_at)
		var pairs: Array = e.sky._figure("cross")
		eq(pairs.size(), 2)
		var a: Vector3 = (pts[pairs[0][1]] - pts[pairs[0][0]]).normalized()
		var b: Vector3 = (pts[pairs[1][1]] - pts[pairs[1][0]]).normalized()
		check(absf(a.dot(b)) < 0.77, "at %s the lines meet at %d degrees" % [at, rad_to_deg(acos(absf(a.dot(b))))])
	_free([p, e])
