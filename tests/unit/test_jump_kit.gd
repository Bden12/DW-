extends TestCase
## The jump kit (step 124; GDD 09 Jump courses): the sizing rules hold against the real jump arc,
## the validator catches bad courses, the platform clocks, the fall's cost and return, the vent's
## launch.


## The slowest run speed any form has at level 1 with a heavy weapon (no archetype bonus).
func _slowest_speed() -> float:
	var slow := INF
	for f in [SliceContent.cindrel(), SliceContent.pyrefang(), SliceContent.magmaul()]:
		var st: StatBlock = f.stats_at(1)
		slow = minf(slow, PlayerController.BASE_MOVE_SPEED * (1.0 + st.speed / 1000.0))
	return slow


func test_reach_and_rise_rules_fit_the_jump() -> void:
	var slow := _slowest_speed()
	var arc := MoveFeel.jump_arc(slow)
	# Route gaps are about 55% of the slowest reach, so a late press still makes it.
	check(arc.reach * 0.55 >= Tuning.JUMP_GAP_MAX - 0.1, "slowest reach %.2f m covers the 3.5 m rule" % arc.reach)
	var chill: float = Tuning.STATUSES[Enums.Status.CHILL].move
	var chilled := MoveFeel.jump_arc(slow * chill)
	check(chilled.reach >= Tuning.JUMP_GAP_MAX + 0.5, "Chilled reach %.2f m still clears a route gap" % chilled.reach)
	var mired := MoveFeel.jump_arc(slow * FloorHazard.MIRE_SLOW)
	check(mired.reach < Tuning.JUMP_GAP_MAX, "mire (%.2f m) would fail a gap: never on a takeoff" % mired.reach)
	check(arc.apex >= Tuning.JUMP_RISE_MAX + 0.4, "apex %.2f m clears the 1.1 m rise with margin" % arc.apex)
	var up := MoveFeel.jump_arc(slow, 1.5, Tuning.JUMP_RISE_MAX)
	check(up.ok and up.reach >= Tuning.JUMP_GAP_MAX, "a full rise still reaches %.2f m" % up.reach)
	check(arc.time > 0.6 and arc.time < 0.95, "airborne %.2f s" % arc.time)


func test_vent_launch_reaches_its_lift() -> void:
	var vy := MoveFeel.launch_speed_for(Tuning.VENT_LIFT)
	check(absf(MoveFeel.apex_of(vy) - Tuning.VENT_LIFT) < 0.02, "vent apex %.2f" % MoveFeel.apex_of(vy))
	check(vy < sqrt(2.0 * PlayerController.GRAVITY * Tuning.VENT_LIFT), "the apex hang needs less than sqrt(2gh)")


func test_launch_survives_the_floor_and_the_jump_cut() -> void:
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.launch(9.0)
	check(p.pending_launch() == 9.0, "launch is queued")
	p._update_jump(1.0 / 60.0)
	check(absf(p.velocity.y - 9.0) < 0.001, "applied after gravity: %.2f" % p.velocity.y)
	check(p._jump_cut_done and p._airborne, "letting go of jump does not halve a lift")
	check(p.pending_launch() == 0.0, "used up")
	p.queue_free()


func test_teaching_course_passes_validator() -> void:
	var c := JumpCourse.teaching()
	var errs := c.validate()
	check(errs.is_empty(), "teaching course: %s" % [errs])
	check(c.links.size() == 7, "seven links")
	check(c.bot_waypoints().size() == 7, "a waypoint per link")
	var kinds := {}
	for p in c.platforms:
		kinds[p.kind] = true
	check(kinds.size() == 5, "the region 2 kinds are taught")
	var k2 := JumpCourse.kit2()
	for p in k2.platforms:
		kinds[p.kind] = true
	check(kinds.size() == JumpPlatform.Kind.size(), "with the kit 2 course, every platform kind is taught")
	k2.free()
	c.free()



## GDD 09 "Course shape": the model course passes both checks, and the shape check catches a
## straight line, a run with no rest pad, a flat course and even gaps.
func test_shaped_course_passes_both_checks() -> void:
	var c := JumpCourse.shaped()
	check(c.validate().is_empty(), "sizing: %s" % [c.validate()])
	check(c.shape_issues().is_empty(), "shape: %s" % [c.shape_issues()])
	check(c.bot_waypoints().size() == c.links.size(), "a waypoint per link")
	c.free()


func test_shape_check_catches_a_straight_line() -> void:
	var t := JumpCourse.teaching()
	var issues := " ".join(t.shape_issues())
	check("in a straight line" in issues, "the teaching line is flagged: " + issues)
	t.free()
	var c := JumpCourse.new()
	var prev := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, 1, 0)))
	for i in 5:
		var kind := JumpPlatform.Kind.SINKING if i < 4 else JumpPlatform.Kind.STATIC
		var n := c.add(JumpPlatform.make(kind, Vector3(5.4 * (i + 1), 1, 0)))
		c.link(prev, n)
		prev = n
	var all := " ".join(c.shape_issues())
	check("5 jumps in a straight line" in all, "straight: " + all)
	check("no rest pad" in all, "rest: " + all)
	check("turns 0 times" in all, "turns: " + all)
	check("never climbs" in all, "height: " + all)
	check("vary them" in all, "gaps: " + all)
	c.free()

func test_validator_catches_bad_courses() -> void:
	var c := JumpCourse.new()
	var a := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, 1, 0)))
	var far := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(2.4 + 4.0, 1, 0)))
	var tall := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, 2.4, 4.0)))
	var thin := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(-4.0, 1, 0), Vector2(1.5, 2.4)))
	var vent := c.add(JumpPlatform.make(JumpPlatform.Kind.VENT, Vector3(0, 1, -5.0)))
	var sky := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, 4.5, -8.0)))
	c.link(a, far)
	c.link(a, tall)
	c.link(a, thin)
	c.link(vent, sky, "lift")
	c.link(a, sky, "lift")
	var errs := " ".join(c.validate([Rect2(-0.5, -0.5, 1.0, 1.0)]))
	check("gap 4.00" in errs, "gap: " + errs)
	check("rise 1.40" in errs, "rise")
	check("landing 1.50 m deep" in errs, "depth")
	check("ledge 3.50 m above" in errs, "lift too high")
	check("must start on a vent" in errs, "lift from a plain pad")
	check("hazard touches platform 0" in errs, "hazard on a takeoff")
	# An optional gap may be longer.
	var o := JumpCourse.new()
	var b0 := o.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, 1, 0)))
	var b1 := o.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(2.4 + 4.2, 1, 0)))
	o.link(b0, b1, "jump", true)
	check(o.validate().is_empty(), "a 4.2 m optional gap passes")
	c.free()
	o.free()


func _stand(pl: JumpPlatform) -> Node3D:
	var n := Node3D.new()
	n.position = pl.position + Vector3(0, 0.05, 0)
	pl._who = [n]
	return n


func test_sinking_pad_clock() -> void:
	var pl := JumpPlatform.make(JumpPlatform.Kind.SINKING, Vector3(0, 1, 0))
	var n := _stand(pl)
	pl.advance(0.02)
	check(pl.state == "wobble", "landing starts the wobble")
	for i in 60:
		pl.advance(JumpPlatform.SINK_DELAY / 60.0)
	pl._who = []
	for i in 120:
		pl.advance(0.02)
	check(pl.state == "under" and not pl.solid(), "under the pool: %s y %.2f" % [pl.state, pl.position.y])
	check(pl.position.y < 1.0 - JumpPlatform.SINK_DEPTH + 0.01, "sunk below the fall line")
	for i in 260:
		pl.advance(0.02)
	check(pl.state == "idle" and absf(pl.position.y - 1.0) < 0.01, "back up: %s" % pl.state)
	n.free()
	pl.free()


func test_crumble_cap_clock_and_regrow() -> void:
	var pl := JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, Vector3(0, 1, 0))
	var n := _stand(pl)
	pl.advance(0.02)
	check(pl.state == "cracking", "cracks on landing")
	pl.advance(JumpPlatform.CRUMBLE_DELAY)
	check(pl.state == "broken" and not pl.solid(), "gives way after 0.8 s")
	n.position.y = 0.2      # fell, but still where the cap grows
	pl.advance(JumpPlatform.CRUMBLE_REGROW + 0.5)
	check(pl.state == "broken", "never grows back into someone")
	n.position = Vector3(10, 0, 0)
	pl.advance(0.02)
	check(pl.state == "idle" and pl.solid(), "regrows once clear")
	n.free()
	pl.free()


func test_vent_launches_after_warning() -> void:
	var pl := JumpPlatform.make(JumpPlatform.Kind.VENT, Vector3(0, 1, 0))
	var n := _stand(pl)
	pl.advance(0.02)
	check(pl.state == "hiss", "hisses first")
	pl.advance(JumpPlatform.VENT_WARN * 0.5)
	check(pl.lifts == 0, "no lift during the warning")
	pl.advance(JumpPlatform.VENT_WARN)
	check(pl.state == "puff" and pl.lifts == 1, "then puffs")
	n.free()
	pl.free()


func test_log_drifts_and_rests() -> void:
	var pl := JumpPlatform.make_log(Vector3(0, 0.7, -2), Vector3(0, 0.7, 2))
	var rested_far := false
	for i in 600:
		pl.advance(1.0 / 60.0)
		if pl.resting_at(1, 0.0):
			rested_far = true
			check(absf(pl.position.z - 2.0) < 0.01, "rests at the far end")
	check(rested_far, "reached the far end and paused")
	pl.free()


func test_fall_costs_and_returns() -> void:
	var c := JumpCourse.teaching()
	c.position = Vector3(500, 0, 500)    # out of the way of other tests' bodies
	TestCase.tree.root.add_child(c)
	var o := c.position
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.max_hp = 100.0
	p.hp = 100.0
	c._who = [p]
	c.safe[p.get_instance_id()] = 1
	p.global_position = o + Vector3(8.0, 0.0, 0.0)     # in the pool between pads 1 and 2
	p.velocity = Vector3(3, -9, 0)
	check(c.over_pool(p.global_position), "in the pool")
	c.advance(0.02)
	c.advance(JumpCourse.FALL_FADE)
	check(c.falls == 1, "one fall")
	check(p.global_position.distance_to(c.mark(1) + Vector3(0, 0.1, 0)) < 0.01, "back on the last safe pad")
	check(p.velocity == Vector3.ZERO and p._walk_vel == Vector3.ZERO, "no speed carried over")
	check(absf(p.hp - 94.0) < 0.01, "6%% of max HP: %.1f" % p.hp)
	check(p.statuses.stacks(Enums.Status.POISON) == 1, "one Poison stack")
	# Low on HP: the fall never kills, and no stack that could.
	p.statuses.clear_debuffs(true)
	p.hp = 3.0
	c.return_player(p)
	check(p.hp == 1.0, "never below 1 HP: %.1f" % p.hp)
	check(not p.statuses.has(Enums.Status.POISON), "no Poison stack at low HP")
	p.hp = 0.6
	c.return_player(p)
	check(p.hp == 0.6, "does not raise HP either")
	check(not JumpCourse.is_fall_point(TestCase.tree, c.mark(1)), "a pad top is not a fall point")
	check(JumpCourse.is_fall_point(TestCase.tree, o + Vector3(8, 0, 0)), "the pool is")
	p.free()
	c.free()


# --- Movement kit 2 (step 217, plan row R3-03) --------------------------------------------------

class Probe extends Node3D:
	var thrown := []
	func launch_arc(vy: float, flat: Vector3, seconds: float) -> void:
		thrown.append([vy, flat, seconds])


func test_kit2_course_passes_both_checks() -> void:
	var c := JumpCourse.kit2()
	check(c.validate().is_empty(), "sizing: %s" % [c.validate()])
	check(c.shape_issues().is_empty(), "shape: %s" % [c.shape_issues()])
	check(c.bot_waypoints().size() == c.links.size(), "a waypoint per link")
	var launches := 0
	for wp in c.bot_waypoints():
		if wp.get("kind", "") == "launch":
			launches += 1
			check(wp.action == "jump", "a launch waypoint rides the jump dispatch")
	check(launches == 1, "one launch waypoint")
	check(c.fall_kind == "coolant", "a coolant pool")
	c.free()


func test_validator_catches_bad_launches() -> void:
	var c := JumpCourse.new()
	var P := JumpPlatform.Kind
	var pad := c.add(JumpPlatform.make(P.LAUNCH, Vector3(0, 1, 0)))
	var far := c.add(JumpPlatform.make(P.STATIC, Vector3(0, 1, -14.0)))
	var high := c.add(JumpPlatform.make(P.STATIC, Vector3(7.0, 4.6, 0.0)))
	var plain := c.add(JumpPlatform.make(P.STATIC, Vector3(0, 1, 5.0)))
	c.link(pad, far, "launch")
	c.link(pad, high, "launch")
	c.link(plain, far, "launch")
	var errs := " ".join(c.validate())
	check("launch gap" in errs, "too far: " + errs)
	check("launch rise" in errs, "too high")
	check("must start on a launch pad" in errs, "plain pad")
	c.free()


## The arc is simulated with the player's real gravity: it lands on the mark at every legal gap and rise.
func test_launch_arc_lands_on_the_mark() -> void:
	for d in [Vector3(0, 0, -5), Vector3(3, 2.2, -7), Vector3(0, 3.0, -9.0), Vector3(-6, -1.0, 4)]:
		var pl := JumpPlatform.make(JumpPlatform.Kind.LAUNCH, Vector3(0, 1, 0))
		pl.target = Vector3(0, 1, 0) + d
		var a := pl.arc()
		var y := 0.0
		var vy: float = a.vy
		var t := 0.0
		var dt := 1.0 / 60.0
		while t < a.time:
			vy -= MoveFeel.gravity(PlayerController.GRAVITY, vy, true) * dt
			y += vy * dt
			t += dt
		check(absf(y - d.y) < 0.5, "%s: lands %.2f m off the height" % [d, y - d.y])
		var run: Vector3 = a.flat * a.time
		check(absf(run.x - d.x) < 0.01 and absf(run.z - d.z) < 0.01, "%s: flat run %s" % [d, run])
		check(a.flat.length() < 12.0, "%s: throw speed %.1f stays readable" % [d, a.flat.length()])
		pl.free()


func test_launch_pad_warns_then_throws() -> void:
	var pl := JumpPlatform.make(JumpPlatform.Kind.LAUNCH, Vector3(0, 1, 0))
	pl.target = Vector3(0, 3, -8)
	var n := Probe.new()
	n.position = pl.position + Vector3(0, 0.05, 0)
	pl._who = [n]
	pl.advance(0.02)
	check(pl.state == "pulse", "the pulse starts on landing")
	pl.advance(Tuning.LAUNCH_WARN * 0.5)
	check(n.thrown.is_empty(), "nothing thrown during the warning")
	pl.advance(Tuning.LAUNCH_WARN)
	check(n.thrown.size() == 1 and pl.state == "fire", "then the throw")
	pl.advance(JumpPlatform.LAUNCH_REARM + 0.1)
	pl.hold_fire = true
	pl.advance(0.02)
	check(pl.state == "idle", "a held pad stays quiet")
	n.free()
	pl.free()


func test_grate_and_grav_reuse_the_old_clocks() -> void:
	var g := JumpPlatform.make(JumpPlatform.Kind.GRATE, Vector3(0, 1, 0))
	var n := _stand(g)
	g.advance(0.02)
	check(g.state == "cracking", "a grate cracks on landing")
	g.advance(JumpPlatform.CRUMBLE_DELAY)
	check(g.state == "broken" and not g.solid(), "gives way after 0.8 s")
	n.position = Vector3(10, 0, 0)
	g.advance(JumpPlatform.CRUMBLE_REGROW + 0.1)
	check(g.state == "idle" and g.solid(), "back in 4 s")
	n.free()
	g.free()
	var v := JumpPlatform.make(JumpPlatform.Kind.GRAV, Vector3(0, 1, 0))
	var m := _stand(v)
	v.advance(0.02)
	check(v.state == "hiss", "a grav lift warns first")
	v.advance(JumpPlatform.VENT_WARN + 0.1)
	check(v.state == "puff" and v.lifts == 1, "then lifts")
	m.free()
	v.free()


func test_rail_runs_only_while_powered() -> void:
	var r := JumpPlatform.make_rail(Vector3(0, 1, 0), Vector3(0, 1, 6), Vector2(2.2, 2.4), true, "g")
	for i in 120:
		r.advance(1.0 / 60.0)
	check(r.position.z == 0.0 and r.resting_at(0, 5.0), "an unpowered rail waits at its first stop")
	check(not r.resting_at(1, 0.0) and r.time_to_rest(1) >= 99.0, "and is not about to arrive")
	r.set_powered(true)
	var moved := false
	for i in 400:
		r.advance(1.0 / 60.0)
		moved = moved or r.position.z > 1.0
	check(moved, "powered, it runs")
	r.set_powered(false)
	var at := r.position.z
	for i in 60:
		r.advance(1.0 / 60.0)
	check(r.position.z == at, "unpowered again, it stops where it is")
	var free_rail := JumpPlatform.make_rail(Vector3(0, 1, 0), Vector3(0, 1, 6))
	for i in 200:
		free_rail.advance(1.0 / 60.0)
	check(free_rail.position.z > 0.5, "an unpowered-by-design rail always runs")
	r.free()
	free_rail.free()


func test_switch_pad_powers_the_gantry() -> void:
	var c := JumpCourse.kit2()
	var sw: JumpPlatform = c.platforms[6]
	var g: JumpPlatform = c.platforms[7]
	c.position = Vector3(600, 0, 600)
	TestCase.tree.root.add_child(c)
	check(g.state == "in" and not g.solid(), "the gantry starts tucked away")
	var n := Node3D.new()
	n.position = sw.position + c.position + Vector3(0, 0.05, 0)
	sw._who = [n]
	sw.advance(0.02)
	check(g.powered, "landing on the switch powers its group")
	for i in 200:
		g.advance(1.0 / 60.0)
	check(g.state == "out" and g.solid(), "it slides out and takes weight")
	check(g.position.distance_to(g._home) < 0.01, "to its marked place: %s vs %s" % [g.position, g._home])
	n.free()
	c.free()


func test_coolant_fall_chills_instead_of_poisoning() -> void:
	var c := JumpCourse.kit2()
	c.position = Vector3(700, 0, 700)
	TestCase.tree.root.add_child(c)
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.max_hp = 100.0
	p.hp = 100.0
	c.return_player(p)
	check(absf(p.hp - 94.0) < 0.01, "6%% of max HP: %.1f" % p.hp)
	check(p.statuses.stacks(Enums.Status.CHILL) == 1, "one Chill stack")
	check(not p.statuses.has(Enums.Status.POISON), "no Poison")
	c.fall_kind = "pit"
	p.statuses.clear_debuffs(true)
	p.hp = 100.0
	c.return_player(p)
	check(absf(p.hp - 94.0) < 0.01 and not p.statuses.has(Enums.Status.CHILL), "a cargo pit costs HP only")
	p.hp = 3.0
	c.fall_kind = "coolant"
	c.return_player(p)
	check(p.hp == 1.0 and not p.statuses.has(Enums.Status.CHILL), "never kills, no stack at low HP")
	p.free()
	c.free()
