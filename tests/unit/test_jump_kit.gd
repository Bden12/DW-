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
	check(kinds.size() == JumpPlatform.Kind.size(), "every platform kind is taught")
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
