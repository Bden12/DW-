extends TestCase
## Step 711: the Gloam Matriarch's venom weave (GDD 18): the slow shots (GloamShots), the gaps in each pattern, and when she uses them.

const DT := 1.0 / 60.0


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _shots(pillars: Array = []) -> GloamShots:
	var g := GloamShots.new()
	g.pillars = func(): return pillars
	_root().add_child(g)
	g.set_physics_process(false)
	return g


func _boss(target: Combatant, phase: int = 1, seed_: int = 7) -> GloamMatriarch:
	var e := GloamMatriarch.new()
	e.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, seed_)
	_root().add_child(e)
	e.target = target
	e._physics_process(0.0)
	e._retarget = 100.0
	e.phase = phase
	e.shots.set_physics_process(false)
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is GloamMatriarch:
				n.clear_arena()
			ModelLibrary.discard(n)
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is EmberBloom or n is GloamShots:
			n.free()


func _fly(g: GloamShots, seconds: float) -> void:
	for i in int(seconds / DT):
		g.tick(DT)


func test_a_shot_buds_then_flies_then_stops_at_wall_and_pillar() -> void:
	var g := _shots([Vector3(8, 0, 0)])
	g.volley([[Vector3.ZERO, Vector2(1, 0)], [Vector3.ZERO, Vector2(0, 1)]], 5.0, 0.6)
	_fly(g, 0.5)
	check(g.seen().all(func(s): return s.at.length() < 0.001 and s.wait > 0.0), "it stands still while it buds: the tell")
	_fly(g, 1.1)
	near(g.seen()[0].at.x, 5.0, 0.15)
	_fly(g, 1.0)
	eq(g.alive(), 1)   # the pillar ate the one that flew at it
	near(float(g._shots[0].end), g.half, 0.01)   # the other goes to the wall
	_fly(g, 3.0)
	eq(g.alive(), 0)
	_free([g])


func test_a_fallen_pillar_is_cover_gone() -> void:
	var up := [Vector3(8, 0, 0)]
	var g := _shots(up)
	g.volley([[Vector3.ZERO, Vector2(1, 0)]], 5.0, 0.6)
	near(float(g._shots[0].end), 8.0 - g.pillar_half, 0.01)
	up.clear()
	g.rewall()
	near(float(g._shots[0].end), g.half, 0.01)
	_free([g])


func test_hits_fade_within_a_cast_and_leave_a_grace() -> void:
	var g := _shots()
	var pc := _player(Vector3(3, 0, 0))
	var got := []
	g.on_hit = func(_p, mult, _v, _at): got.append(mult)
	var cast := g.begin_cast()
	for i in 4:
		g.volley([[Vector3.ZERO, Vector2(1, 0)]], 5.0, 0.1, 0.25 * i, cast)
	_fly(g, 2.0)
	eq(got.size(), 2)   # four shots a quarter second apart: the grace lets one in three through
	near(got[0], 1.0, 0.001)
	near(got[1], GloamShots.FADE, 0.001)
	g.volley([[Vector3.ZERO, Vector2(1, 0)]], 5.0, 0.1, 0.0, g.begin_cast())
	_fly(g, 1.0)
	near(got[2], 1.0, 0.001)   # a new cast starts afresh
	pc.global_position = Vector3(3, 1.0, 0)
	g.volley([[Vector3.ZERO, Vector2(1, 0)]], 5.0, 0.1, 0.0, g.begin_cast())
	_fly(g, 1.5)
	eq(got.size(), 3)   # jumped
	check(Tuning.JUMP_RISE_MAX > GloamShots.TOP, "a plain jump clears one")
	_free([g, pc])


func test_never_more_than_the_cap_and_hush_keeps_what_flies() -> void:
	var g := _shots()
	var many := range(GloamShots.CAP + 30).map(func(i): return [Vector3.ZERO, Vector2.from_angle(i * 0.1)])
	var cast := g.begin_cast()
	g.volley(many, 2.0, 0.1, 0.0, cast)
	eq(g.alive(), GloamShots.CAP)
	g.clear()
	g.volley([[Vector3.ZERO, Vector2(1, 0)]], 2.0, 0.1, 0.0, cast)
	g.volley([[Vector3.ZERO, Vector2(1, 0)]], 2.0, 0.1, 2.0, cast)
	_fly(g, 0.5)
	g.hush(cast)
	eq(g.alive(), 1)
	_free([g])


## Every pattern leaves room for a body to walk through, at the places you fight her from.
func test_the_gaps_are_wide_enough_to_walk() -> void:
	var pc := _player(Vector3.ZERO)
	var g := _shots()
	var body := g.reach_to(pc) * 2.0
	for gap in GloamMatriarch.RING_GAP.slice(1):
		for r in [5.0, 9.0]:
			var angles := GloamMatriarch.ring_angles(0.0, gap)
			var widest := 0.0
			for i in angles.size():
				var next: float = angles[i + 1] if i + 1 < angles.size() else angles[0] + TAU
				widest = maxf(widest, next - angles[i])
			check(2.0 * r * sin(widest * 0.5) > body + 1.5, "a ring's gap at %.0f m: %.1f m for a body of %.1f" % [r, 2.0 * r * sin(widest * 0.5), body])
	check(2.0 * 6.0 * sin(GloamMatriarch.FAN_STEP * 0.5) > body, "you fit between two of a fan's shots from 6 m")
	# The rain: RAIN_LANES lanes in every row, and the next row's is a walk away.
	var n := int(GloamMatriarch.ARENA_HALF * 2.0 / GloamMatriarch.RAIN_SLOT)
	for first in n:
		var full := GloamMatriarch.rain_slots(n, first)
		var open := range(n).filter(func(i): return not i in full)
		check(open.size() >= GloamMatriarch.RAIN_LANE * GloamMatriarch.RAIN_LANES, "three lanes (%d)" % open.size())
	check((GloamMatriarch.RAIN_LANE + 1) * GloamMatriarch.RAIN_SLOT > body + 2.5, "a lane is a street, not a slit")
	var walk := GloamMatriarch.RAIN_SHIFT * GloamMatriarch.RAIN_SLOT
	check(walk < GloamMatriarch.RAIN_ROW_BEAT * PlayerController.BASE_MOVE_SPEED * 0.6, "the next lane is %.1f m off: a walk in the time between rows" % walk)
	# The spiral: you can walk round with it, well inside your speed, at the range you hit her from.
	check(GloamMatriarch.SPIRAL_TURN * 6.0 < PlayerController.BASE_MOVE_SPEED * 0.7, "walk with the arms")
	for v in [GloamMatriarch.FAN_SPEED, GloamMatriarch.RING_SPEED, GloamMatriarch.SPIRAL_SPEED, GloamMatriarch.RAIN_SPEED]:
		check(v < PlayerController.BASE_MOVE_SPEED, "every shot is slower than you run")
	_free([g, pc])


func test_patterns_grow_by_phase_and_tells_do_not_shrink() -> void:
	for a in [GloamMatriarch.FANS, GloamMatriarch.RINGS, GloamMatriarch.SPIRAL_ARMS, GloamMatriarch.RAIN_ROWS]:
		check(a[1] <= a[2] and a[2] <= a[3] and a[1] < a[3], "more of it later: %s" % [a])
	check(not "spiral" in GloamMatriarch.ROTATION[1] and "spiral" in GloamMatriarch.ROTATION[2], "the spiral comes with the Bloom")
	check("fans" in GloamMatriarch.ROTATION[1] and "rings" in GloamMatriarch.ROTATION[1], "the Lily teaches fans and rings")
	# The bud is one number, whatever the mode: only how soon the next one comes is the mode's.
	var pc := _player(Vector3(0, 0, 8))
	for mode in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		var e := _boss(pc)
		e.mode = mode
		e._spew_fans()
		e._tick_weave(0.01)
		near(float(e.shots._shots[0].bud), GloamMatriarch.FAN_BUD, 0.001)
		_free([e])
	_free([pc])


func test_a_pattern_ends_winded_and_a_topple_hushes_it() -> void:
	var pc := _player(Vector3(0, 0, 12))
	var e := _boss(pc, 2)
	e._spew_spiral()
	eq(e.stage, GloamMatriarch.Stage.SPEW)
	check(not e.is_open(), "pouring it out is no opening")
	check(e.shots.alive() > 20, "the whole spiral is laid (%d)" % e.shots.alive())
	for i in 400:
		if e.stage != GloamMatriarch.Stage.SPEW:
			break
		e._physics_process(DT)
	eq(e.stage, GloamMatriarch.Stage.LODGED)
	check(e.is_open(), "winded: the opening it makes")
	e.shots.clear()
	e._enter(GloamMatriarch.Stage.IDLE, 0.0)
	e._spew_rings()
	check(e.shots.alive() > 0, "rings on the way")
	e._topple()
	eq(e.shots.alive(), 0)
	_free([e, pc])


func test_rain_rows_come_from_the_far_wall() -> void:
	var pc := _player(Vector3(0, 0, 10))
	var e := _boss(pc, 2)
	e._rain()
	eq(e.stage, GloamMatriarch.Stage.RAIN)
	check(e.shots._shots.all(func(s): return s.d == Vector2(0, 1) and s.o.y < -GloamMatriarch.ARENA_HALF + 1.0), "from behind her, toward you")
	var rows := {}
	for s in e.shots._shots:
		rows[snappedf(fposmod(s.o.x / GloamMatriarch.RAIN_SLOT, 1.0), 0.01)] = true
	eq(rows.size(), 2)   # staggered: no line between two shots is safe from every row
	# Nothing else of hers is threaded through it, and the spiral waits for it to pass.
	var n := e.shots.alive()
	e.stage = GloamMatriarch.Stage.IDLE
	e._weave_t = 0.0
	e._tick_weave(0.1)
	eq(e.shots.alive(), n)
	e._move_index = GloamMatriarch.ROTATION[2].find("spiral")
	e._next_move()
	check(e.stage != GloamMatriarch.Stage.SPEW, "no spiral inside the rain")
	_free([e, pc])


func test_openings_leak_and_the_arena_clears_on_a_retry() -> void:
	var pc := _player(Vector3(0, 0, 10))
	var e := _boss(pc)
	e._enter(GloamMatriarch.Stage.SUNK, 9.0)
	e._leak_t = 0.1
	e._tick_weave(0.2)
	eq(e.leaks, 1)
	check(e.shots.alive() > 0, "a ring leaks while she is down")
	var g := e.shots
	e.clear_arena()
	check(e.shots == null and g.alive() == 0, "a retry starts with clean air")
	_free([e, pc])


func test_the_same_seed_gives_the_same_shots() -> void:
	var pc := _player(Vector3(3, 0, 8))
	var laid := []
	for i in 2:
		var e := _boss(pc, 3, 42)
		e._spew_rings()
		e._rain()
		laid.append(e.shots._shots.map(func(s): return [s.o, s.d]))
		_free([e])
	eq(laid[0], laid[1])
	_free([pc])
