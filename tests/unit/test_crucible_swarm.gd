extends TestCase
## Step 678 (playtest 6 row T): the Trial of the Swarm. A glowing tank takes its line with it, dull ones are wasted, too much waste
## boils over, a fast try wakes the brood-mother, and pay, retry and clearing up work.

const DT := 1.0 / 60.0


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


## A trial whose enemies are real ones that stand still.
func _trial(m: Enums.Mode = Enums.Mode.NORMAL) -> SwarmTrial:
	var s := SwarmTrial.new()
	s.mode = m
	TestCase.tree.root.add_child(s)
	s.set_physics_process(false)
	s.make = func(kind: String, at: Vector3) -> Enemy: return _enemy(s, kind, Enums.Variant.NORMAL, at)
	s.make_mother = func(at: Vector3) -> Enemy: return _enemy(s, SwarmTrial.MOTHER_KIND, Enums.Variant.ELITE, at)
	return s


func _enemy(s: Node3D, kind: String, v: Enums.Variant, at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 30, v, 5, Enums.Mode.NORMAL)
	s.add_child(e)
	e.position = at
	e.set_physics_process(false)
	return e


func _to_round(s: SwarmTrial, pc: PlayerController, r: int) -> void:
	pc.position = s.plate_at
	s.start(pc)
	s.round_i = r
	s._t = 0.0
	s.advance(DT, [pc])


func _kill_brood(s: SwarmTrial) -> void:
	for sp in TestCase.tree.get_nodes_in_group("emerging"):
		if sp.room == SwarmTrial.BROOD:
			sp.remove_from_group("emerging")
			sp.queue_free()
	for e in s._brood:
		if is_instance_valid(e):
			e.hp = 0.0
			e.queue_free()
	s._brood.clear()


func test_a_glowing_tank_takes_its_whole_line_along() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 0)
	eq(s.tanks_left(), 4, "round 1 has one line of four")
	var k: SwarmTrial.TrialTank = s.row(0)[2]
	var t := 0.0
	while not k.hot and t < 10.0:
		s.advance(DT, [pc])
		t += DT
	check(k.hot, "the surge reaches the third tank")
	check(k.strike(), "struck while it glows, it bursts")
	for i in 30:
		s.advance(DT, [pc])
	eq(s.tanks_left(), 0, "and the whole line with it")
	eq(s.wasted, 0, "nothing wasted")
	pc.free()
	s.free()


func test_a_dull_tank_cracks_first_then_is_wasted_and_cuts_the_pipe() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 0)
	var row := s.row(0)
	var k: SwarmTrial.TrialTank = row[1]
	while not row[3].hot:
		s.advance(DT, [pc])
	for i in 3:   # one swing's several hits
		k.strike()
		s.advance(DT, [pc])
	check(k.is_live() and k.crack >= 0.0, "one swing only cracks it")
	for i in 20:
		s.advance(DT, [pc])
	k.strike()
	s.advance(DT, [pc])
	check(not k.is_live() and s.wasted == 1, "the next breaks it, wasted")
	check(row[3].strike(), "the fourth still glows")
	for i in 30:
		s.advance(DT, [pc])
	check(not row[2].is_live() and row[0].is_live(), "the burst stops where the pipe is cut")
	pc.free()
	s.free()


func test_a_blow_that_hits_the_glowing_one_too_wastes_nothing() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 0)
	var row := s.row(0)
	while not row[1].hot:
		s.advance(DT, [pc])
	row[0].crack = 1.0
	row[0].strike()
	row[1].strike()
	for i in 30:
		s.advance(DT, [pc])
	eq(s.wasted, 0, "the line goes as one")
	eq(s.tanks_left(), 0)
	pc.free()
	s.free()


func test_smashing_everything_boils_over_and_the_plate_waits() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 2)
	eq(s.tanks_left(), 12, "round 3 has three lines")
	for i in 1200:
		for k in s.tanks:
			if not s.glows(k):
				k.strike()
		s.advance(DT, [pc])
		if s.state != CrucibleTrial.State.RUNNING:
			break
	eq(s.losses, 1, "six wasted tanks boil over")
	eq(s.brood_left(), 0, "the brood is gone, and what was coming out")
	check(pc.position.distance_to(s.back_at) < 0.2 and s.chest.sealed, "you stand by the plate, the chest sealed")
	check(s.tanks.all(func(k): return k.is_live() and not k.is_in_group("breakables")), "the tanks stand whole and out of play")
	pc.free()
	s.free()


func test_a_line_left_alone_hatches() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 0)
	for i in int((s.fill_time() + SwarmTrial.HATCH_GAP * 4.0) / DT):
		s.advance(DT, [pc])
	eq(s.wasted, 4, "all four wasted")
	eq(s.tanks_left(), 0)
	pc.free()
	s.free()


## The guide's way through every round with the brood swept up behind it: the lines alone, at two speeds in every mode.
func test_every_round_can_be_played_with_nothing_wasted() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		for speed in [6.0, 5.1]:
			var s := _trial(m)
			s.make = Callable()
			var pc := _player()
			pc.position = s.plate_at
			s.start(pc)
			var worst := 0.0
			while s.state == CrucibleTrial.State.RUNNING and s.phase in [&"rest", &"round"] and s.elapsed < 120.0:
				var k := s.next_tank(pc.position, speed)
				if k != null:
					if CrucibleTrial.flat(k.position - pc.position) > 1.5:
						pc.position = pc.position.move_toward(k.position, speed * DT)
					elif k.hot:
						k.strike()
				for l in s.lines:
					if s.row(l.no).any(func(q): return q.is_live()):
						worst = maxf(worst, l.t / s.fill_time())
				s.advance(DT, [pc])
			check(s.wasted == 0 and s.bursts == 6 and s.phase == &"tell", "mode %d at %.1f m/s: %d bursts, %d wasted" % [m, speed, s.bursts, s.wasted])
			check(worst < 0.8, "mode %d at %.1f m/s: with time to spare for the brood (%.2f of the fill)" % [m, speed, worst])
			check(s.elapsed < s.par() * 0.55, "mode %d: half the time is for fighting (%.0f of %.0f s)" % [m, s.elapsed, s.par()])
			pc.free()
			s.free()


func test_the_mother_the_grades_and_what_pays() -> void:
	var s := _trial()
	var pc := _player()
	for n in 2:
		pc.position = s.plate_at
		s.start(pc)
		s.round_i = 2
		s.phase = &"round"
		s.wasted = n
		s.advance(DT, [pc])
		eq(s.phase, &"tell", "in time: the great tank cracks")
		for i in int(SwarmTrial.MOTHER_TELL / DT) + 2:
			s.advance(DT, [pc])
		check(s.mother != null and s.mother.display_name().begins_with("Brood-mother"), "she is out")
		check((s.mother.reward_mult > 0.0) == (n == 0), "she pays once a trip")
		s.mother.hp = s.mother.max_hp * 0.5
		s.advance(DT, [pc])
		eq(s._clutches.size(), 1, "a third down she drops a clutch")
		s.mother.hp = 0.0
		s.advance(DT, [pc])
		eq(s.last_grade, 3 - n, "Gold with nothing wasted, Silver with some")
		eq(s.take_pay(), CrucibleTrial.PAY[3] if n == 0 else 0)
	check(s.chest.loot_table == "hidden_chest" and not s.chest.sealed, "the best grade makes the chest")
	s.start(pc)
	s.round_i = 2
	s.phase = &"round"
	s.elapsed = s.par() + 1.0
	s.advance(DT, [pc])
	eq(s.last_grade, 1, "too slow: Bronze, and she sleeps on")
	pc.free()
	s.free()


func test_waves_pay_the_first_time_and_tanks_never() -> void:
	var s := _trial()
	var pc := _player()
	pc.position = s.plate_at
	s.start(pc)
	s._t = 0.0
	s.advance(DT, [pc])
	eq(s.paid_rounds, 1)
	var a: Enemy = s._maker("Splicerling", true).call(Vector3.ZERO)
	var b: Enemy = s._maker("Splicerling", false).call(Vector3.ZERO)
	check(a.reward_mult > 0.0 and b.reward_mult == 0.0, "a paying one and one that doesn't")
	check(s.brood_left() >= 2, "both count")
	check(not a.can_leash and not b.can_leash, "and neither gives up the chase in a hall longer than a leash")
	pc.position = Vector3(0, 0, -20)
	s.advance(DT, [pc])
	check(s.state == CrucibleTrial.State.READY and s.brood_left() == 0, "walking out clears the hall")
	pc.free()
	s.free()


## Step 678: a leech thrown over the wall held a round open for ever (the bot stalled on it).
func test_a_stray_never_holds_the_round() -> void:
	var s := _trial()
	var pc := _player()
	_to_round(s, pc, 0)
	_kill_brood(s)
	for k in s.row(0):
		k.smash()
	var far: Enemy = s._maker("Splicerling", true).call(Vector3(34, 200, 5))
	var near: Enemy = s._maker("Splicerling", true).call(Vector3(3, 0, 3))
	for i in 70:
		s.advance(DT, [pc])
	check(not far in s._brood and near in s._brood, "the stray sinks away, the one in the hall stays")
	near.hp = 0.0
	s.advance(DT, [pc])
	eq(s.round_i, 1, "and the round ends")
	s.phase = &"tell"
	s._t = 0.0
	s.advance(DT, [pc])
	s.mother.position = Vector3(40, 90, 0)
	for i in 70:
		s.advance(DT, [pc])
	check(s.mother.position.distance_to(SwarmTrial.MOTHER_AT) < 4.0 and s.state == CrucibleTrial.State.RUNNING, "the mother is put back by her tank")
	pc.free()
	s.free()
