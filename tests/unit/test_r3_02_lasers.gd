extends TestCase
## Plan row R3-02 (step 216): the lab laser set (GDD 14): gate, sweepers, security sweeps, tripwire,
## coolant vent, conveyor, shock-floor reskin, the low-beam sizing rule and the minimap shapes.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


## Seconds a held jump keeps the feet above `h` (the real arc: apex hang, heavier fall).
func _air_time_above(h: float, vy0: float) -> float:
	var y := 0.0
	var vy := vy0
	var dt := 1.0 / 480.0
	var above := 0.0
	var t := 0.0
	while t < 3.0:
		vy -= MoveFeel.gravity(PlayerController.GRAVITY, vy, true) * dt
		y += vy * dt
		t += dt
		if y > h:
			above += dt
		if vy < 0.0 and y <= 0.0:
			break
	return above


func test_low_beam_sizing_from_the_jump_arc() -> void:
	var held := _air_time_above(LaserHazard.LOW_H, Tuning.JUMP_SPEED)
	var tap := _air_time_above(LaserHazard.LOW_H, Tuning.JUMP_SPEED * Tuning.JUMP_CUT)
	var body := LaserHazard.overlap_seconds(LaserHazard.SWEEP_SPEED)
	near(body, 0.19, 0.005, "a 0.15 m beam at 5 m/s overlaps the 0.8 m body for 0.19 s")
	check(held >= 0.6, "a held jump keeps the feet above 0.5 m for >= 0.6 s (got %s)" % held)
	check(held - body >= 0.4, "so the window is at least 0.4 s (got %s)" % (held - body))
	check(tap < body + 0.01, "a tap-hop (jump cut) clears a beam for too short a time (%s)" % tap)
	# Low beams cross the route at >= 4 m/s: the sweeper's arm keeps it past min_route_radius.
	var s := LaserHazard.sweeper(Vector3.ZERO, true)
	near(s.crossing_speed(s.min_route_radius()), LaserHazard.MIN_CROSS_SPEED, 0.01)
	check(s.min_route_radius() <= s.arm, "the route can sit inside the arm's reach")
	s.free()


func test_gate_cycles_dead_warn_live_and_hurts_once() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0)
	var pc := _player()
	pc.position = Vector3(3, 0, 0)
	eq(g.look(), &"idle")
	g.advance(LaserHazard.GATE_DEAD - 0.05, [pc])
	eq(pc.hp, pc.max_hp, "dead: no damage")
	g.advance(0.1, [pc])
	eq(g.look(), &"warn", "warns 0.7 s before it is live")
	g.advance(LaserHazard.GATE_WARN - 0.1, [pc])
	eq(pc.hp, pc.max_hp, "no damage during the warning")
	g.advance(0.2, [pc])
	eq(g.look(), &"live")
	var lost := pc.max_hp - pc.hp
	near(lost, FloorHazard.damage_for(pc, LaserHazard.GATE_SHARE, Enums.Element.FIRE), 0.5, "12% of max HP cut by Fire resistance")
	check(pc.statuses.has(Enums.Status.BURN), "and Burn")
	g.advance(0.3, [pc])
	near(pc.max_hp - pc.hp, lost, 0.01, "once per live window")
	g.free()
	pc.free()


func test_tall_beam_hits_in_the_air_low_beam_does_not() -> void:
	var tall := LaserHazard.sweeper(Vector3.ZERO, false)
	var low := LaserHazard.sweeper(Vector3.ZERO, true)
	var beam := {"a": Vector2(-3, 0), "b": Vector2(3, 0)}
	check(tall.beam_hits(beam, Vector3(0, 1.0, 0)), "tall beams stop a jumper")
	check(not low.beam_hits(beam, Vector3(0, 0.6, 0)), "feet above 0.5 m clear a low beam")
	check(low.beam_hits(beam, Vector3(0, 0.3, 0)), "feet below it are hit")
	check(low.beam_hits(beam, Vector3(0, 0, 0.45)), "the body's half width counts")
	check(not low.beam_hits(beam, Vector3(0, 0, 0.6)), "beyond the body width is a miss")
	tall.free()
	low.free()


func test_sweeper_turns_and_half_turn_comes_back() -> void:
	var s := LaserHazard.sweeper(Vector3.ZERO, true, true, 0.0, 6.0)
	var w := s.tip_speed / s.arm
	near(s._sweeper_angle(0.0), 0.0)
	near(s._sweeper_angle(PI / w), PI, 0.001, "half circle out")
	near(s._sweeper_angle(2.0 * PI / w), 0.0, 0.001, "and back")
	var full := LaserHazard.sweeper(Vector3.ZERO, false, false)
	check(full._sweeper_angle(10.0 / w) > TAU, "a full sweeper keeps turning")
	s.free()
	full.free()


func test_security_sweep_idle_until_started_and_rhythm() -> void:
	var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3.ZERO, Vector2(14, 14))
	var pc := _player()
	pc.position = Vector3(0, 0, 0)
	s.advance(30.0, [pc])
	eq(pc.hp, pc.max_hp, "a sleeping room's beam never fires")
	s.set_active(true)
	eq(s.look(), &"warn", "doors slam: the rails light first")
	near(s.travel_time(), 14.0 / 5.0, 0.01)
	# Beam end to the next rails: at least 4 s between beams on Normal.
	var gap := s.sweep_period() - LaserHazard.SWEEP_WARN - s.travel_time() + LaserHazard.SWEEP_WARN
	check(gap >= LaserHazard.SWEEP_REST - 0.001, "at least 4 s between beams (got %s)" % gap)
	var hard := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3.ZERO, Vector2(14, 14), Enums.Mode.HARD)
	near(hard.sweep_rest(), 3.0)
	s.free()
	hard.free()
	pc.free()


func test_scan_bar_hurts_a_standing_player_not_a_jumper() -> void:
	var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3.ZERO, Vector2(14, 14))
	s.set_active(true)
	var stand := _player()
	var jump := _player()
	stand.position = Vector3(0, 0, 0)
	jump.position = Vector3(0, 0.9, 0)
	var t := 0.0
	while t < s.sweep_period():
		s.advance(0.02, [stand, jump])
		t += 0.02
	check(stand.hp < stand.max_hp, "the bar hits the one standing in its path")
	eq(jump.hp, jump.max_hp, "and misses the one whose feet are above it")
	eq(s.hits, 1, "one pass, one hit")
	s.free()
	stand.free()
	jump.free()


func test_jolted_or_bound_player_is_skipped() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0)
	var pc := _player()
	pc.position = Vector3(3, 0, 0)
	pc._jolt_t = 1.0
	g.advance(g.gate_dead() + LaserHazard.GATE_WARN + 0.2, [pc])
	eq(pc.hp, pc.max_hp, "a jolted player gets a grace")
	var g2 := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0)
	var pc2 := _player()
	pc2.position = Vector3(3, 0, 0)
	pc2.statuses.apply(Enums.Status.BIND, 0.0, 0.0, false)
	g2.advance(g2.gate_dead() + LaserHazard.GATE_WARN + 0.2, [pc2])
	eq(pc2.hp, pc2.max_hp, "a Bound player gets a grace")
	g.free()
	g2.free()
	pc.free()
	pc2.free()


func test_patterns_beam_counts_and_ring_grows() -> void:
	var room := Vector2(14, 14)
	var want := {LaserHazard.Kind.SCAN: 1, LaserHazard.Kind.TWIN: 2, LaserHazard.Kind.CROSS: 2,
		LaserHazard.Kind.RING: 1, LaserHazard.Kind.ROTOR: 1, LaserHazard.Kind.ROTOR_BAR: 2}
	for k in want:
		var s := LaserHazard.security(k, Vector3.ZERO, room)
		eq(s._sweep_beams(0.5).size(), want[k], "beams of pattern %d" % k)
		s.free()
	var r := LaserHazard.security(LaserHazard.Kind.RING, Vector3.ZERO, room)
	check(r._sweep_beams(0.9)[0]["r"] > r._sweep_beams(0.2)[0]["r"], "the ring pulses outward")
	check(r.beam_hits({"c": Vector2.ZERO, "r": 4.0}, Vector3(4.2, 0, 0)), "standing on the ring is hit")
	check(not r.beam_hits({"c": Vector2.ZERO, "r": 4.0}, Vector3(4.2, 0.8, 0)), "jumping clears it")
	r.free()


func test_twin_bars_pass_in_the_middle() -> void:
	var s := LaserHazard.security(LaserHazard.Kind.TWIN, Vector3.ZERO, Vector2(14, 14))
	own(s)
	var b: Array = s._sweep_beams(0.5)
	near(b[0]["a"].y, b[1]["a"].y, 0.01, "they meet in the middle")


func test_tripwire_raises_the_alarm_and_a_jump_clears_it() -> void:
	var w := LaserHazard.tripwire(Vector3.ZERO, 0.0, 6.0)
	var pc := _player()
	var seen := []
	w.tripped.connect(func(p): seen.append(p))
	pc.position = Vector3(3, 0.8, 0)
	w.advance(0.1, [pc])
	eq(seen.size(), 0, "a jump clears the wire")
	pc.position = Vector3(3, 0, 0)
	w.advance(0.1, [pc])
	eq(seen.size(), 1, "walking through raises the alarm")
	eq(pc.hp, pc.max_hp, "and costs nothing")
	w.advance(0.1, [pc])
	eq(seen.size(), 1, "one pip per crossing")
	w.free()
	pc.free()


func test_laser_never_kills_from_above_fifteen_percent() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0, 0.0, Enums.Mode.NIGHTMARE, 3)
	var pc := _player()
	pc.position = Vector3(3, 0, 0)
	pc.hp = pc.max_hp * 0.16
	g.advance(g.gate_dead() + LaserHazard.GATE_WARN + 0.2, [pc])
	check(pc.hp >= 1.0, "left standing")
	g.free()
	pc.free()


func test_tag_groups_switch_lasers() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0)
	g.tag = &"grid_a"
	TestCase.tree.root.add_child(g)
	eq(LaserHazard.set_group_active(TestCase.tree, &"grid_a", false), 1)
	eq(g.look(), &"off")
	eq(FloorHazard.set_group_active(TestCase.tree, &"grid_a", true), 1, "FloorHazard's switch reaches lasers too")
	g.queue_free()


func test_coolant_vent_chills() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.COOLANT, Vector3.ZERO, Vector2(5, 5))
	var pc := _player()
	pc.position = Vector3(0.5, 0, 0)
	h.advance(FloorHazard.GEYSER_PERIOD - 0.01, [pc])
	eq(pc.hp, pc.max_hp, "warns first")
	h.advance(0.05, [pc])
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, FloorHazard.COOLANT_DAMAGE, Enums.Element.WATER), 0.5, "8% of max HP")
	check(pc.statuses.has(Enums.Status.CHILL), "and Chill")
	eq(h.map_kind(), "coolant")
	h.free()
	pc.free()


func test_conveyor_carries_and_hurts_nobody() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.CONVEYOR, Vector3.ZERO, Vector2(6, 3))
	var pc := _player()
	pc.position = Vector3(1, 0, 0)
	h.advance(0.1, [pc])
	near(pc._shove.x, FloorHazard.CONVEYOR_SPEED, 0.01, "carried along +x")
	eq(pc.hp, pc.max_hp)
	h.reverse_conveyor()
	h.advance(0.1, [pc])
	near(pc._shove.x, -FloorHazard.CONVEYOR_SPEED, 0.01, "a switch reverses it")
	h.free()
	pc.free()


func test_minimap_shapes_and_codex() -> void:
	for k in ["laser", "tripwire", "coolant", "conveyor"]:
		check(Minimap.HAZARD_KINDS.has(k), "%s on the minimap" % k)
		check(Minimap.HAZARD_MARKS.has(k), "%s carries a shape, not only a colour" % k)
		check(Minimap.KIND_COLORS.has(k), "%s has a colour" % k)
	for k in FloorHazard.Kind.values():
		check(CompendiumText.HAZARD_TEXT.has(k), "codex text for hazard kind %d" % k)
		check(own(FloorHazard.make(k, Vector3.ZERO)).map_kind() != "", "map kind %d" % k)
	var l := LaserHazard.gate(Vector3.ZERO, 0.0, 6.0)
	eq(l.map_kind(), "laser")
	l.free()


## Step 279 (B5): the floor line is a countdown. It fills in over the warn, only then is the beam live.
func test_tell_fills_during_warn_then_fires() -> void:
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 5.0)
	g.advance(g.gate_dead() + 0.35)
	var t := g.tell()
	near(float(t["fill"]), 0.5, 0.02, "half way through the warn the line is half filled")
	near(float(t["left"]), LaserHazard.GATE_WARN * 0.5, 0.02)
	check(g.look() == &"warn", "still only a warning")
	g.advance(LaserHazard.GATE_WARN * 0.5 + 0.01)
	check(g.look() == &"live", "the beam fires when the fill completes")
	near(float(g.tell()["fill"]), 1.0, 0.001, "a live beam's tell is complete")
	var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3.ZERO, Vector2(10, 10))
	s.set_active(true)
	s.advance(LaserHazard.SWEEP_WARN * 0.25)
	near(float(s.tell()["fill"]), 0.25, 0.02, "a sweep's rails fill over SWEEP_WARN")
	g.free()
	s.free()


func test_laser_charge_is_a_baked_sound() -> void:
	check(SfxSynth.SOUNDS.has("laser_charge"), "laser_charge is a sound")


## Step 648: what you see is what hits. Every drawn bright line lies on a live beam at the beam's own height, one line a beam.
func test_drawn_beams_match_hit_beams() -> void:
	var made: Array = [LaserHazard.gate(Vector3.ZERO, 0.4, 5.0), LaserHazard.sweeper(Vector3.ZERO, false),
		LaserHazard.sweeper(Vector3.ZERO, true, true, 0.0, 6.0)]
	for k in [LaserHazard.Kind.SCAN, LaserHazard.Kind.TWIN, LaserHazard.Kind.CROSS, LaserHazard.Kind.RING,
			LaserHazard.Kind.ROTOR, LaserHazard.Kind.ROTOR_BAR, LaserHazard.Kind.PAIR, LaserHazard.Kind.BOX]:
		var h := LaserHazard.security(k, Vector3.ZERO, Vector2(12, 12))
		h.set_active(true)
		made.append(h)
	for h in made:
		var name: String = LaserHazard.Kind.keys()[h.kind]
		h._build()
		h.advance(h.gate_dead() + LaserHazard.GATE_WARN + 0.2 if h.kind == LaserHazard.Kind.GATE \
			else LaserHazard.SWEEP_WARN + h.travel_time() * 0.3)
		h._animate(0.0)
		var live: Array = h._beams
		eq(h.drawn_beams.size(), live.size(), "%s: one bright line a beam" % name)
		for i in live.size():
			var line: PackedVector3Array = h.drawn_beams[i]
			for j in 9:
				var at := LaserHazard._along(line, j / 8.0)
				near(at.y, h.beam_top(), 0.001, "%s: drawn at the height that hits" % name)
				# A ring's polyline cuts inside the circle by less than the hit band.
				check(h.beam_hits(live[i], Vector3(at.x, 0, at.z)), "%s: a body under the drawn beam is hit" % name)
				check(not h.beam_hits(live[i], at), "%s: feet at the drawn height are clear" % name)
		h.free()


## Step 648: the warning is arrows for a moving beam and a dashed line for a still one, and it shows as early as before.
func test_warning_is_arrows_or_a_countdown() -> void:
	var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3.ZERO, Vector2(10, 10))
	s.set_active(true)
	s._build()
	s.advance(0.1)
	s._animate(0.0)
	eq(s.drawn_beams.size(), 0, "no bright line before the pass")
	eq(s.drawn_warn.size(), 1, "a dashed line where it will fire")
	eq(s.drawn_arrows.size(), 0, "nothing moves yet")
	s.advance(LaserHazard.SWEEP_WARN - LaserHazard.AHEAD * 0.5 - 0.1)
	s._animate(0.0)
	check(s.drawn_arrows.size() > 0, "arrows once the beam will move within AHEAD")
	s.advance(LaserHazard.AHEAD)
	s._animate(0.0)
	eq(s.drawn_warn.size(), 0, "no second line while the beam is live")
	check(s.drawn_arrows.size() > 0, "arrows lead a live beam")
	var g := LaserHazard.gate(Vector3.ZERO, 0.0, 5.0)
	g._build()
	g.advance(g.gate_dead() + 0.2)
	g._animate(0.0)
	eq(g.drawn_warn.size(), 1, "a gate's countdown")
	eq(g.drawn_arrows.size(), 0, "a gate doesn't move")
	s.free()
	g.free()


## Step 648: every moving kind, at every moment of its warn and pass: wherever the beam will be somewhere else
## in AHEAD seconds, an arrow stands there (as early as the old floor line).
func test_arrows_stand_where_every_moving_beam_will_be() -> void:
	var made: Array = [LaserHazard.sweeper(Vector3.ZERO, false), LaserHazard.sweeper(Vector3.ZERO, true, true, 0.0, 6.0)]
	for k in [LaserHazard.Kind.SCAN, LaserHazard.Kind.TWIN, LaserHazard.Kind.CROSS, LaserHazard.Kind.RING,
			LaserHazard.Kind.ROTOR, LaserHazard.Kind.ROTOR_BAR, LaserHazard.Kind.PAIR, LaserHazard.Kind.BOX]:
		var h := LaserHazard.security(k, Vector3.ZERO, Vector2(12, 12))
		h.set_active(true)
		made.append(h)
	for h in made:
		var name: String = LaserHazard.Kind.keys()[h.kind]
		h._build()
		var missing := 0
		var period: float = h.sweep_period() * 2.0 if h.is_sweep() else 8.0
		while h._t < period:
			h.advance(0.047)
			h._animate(0.0)
			if h.look() == &"idle":
				continue
			var soon: Dictionary = h.pose_at(h._t + LaserHazard.AHEAD)
			if not soon["live"]:
				continue
			var now: Array = h.pose_at(h._t)["beams"]
			for i in now.size():
				var a: PackedVector3Array = h._line(now[i])
				var b: PackedVector3Array = h._line(soon["beams"][i])
				# A point 0.8 along the beam (the middle of a rotor never moves).
				var far := LaserHazard._along(b, 0.8)
				if far.distance_to(LaserHazard._along(a, 0.8)) < 0.4:
					continue
				var seen := false
				for tip in h.drawn_arrows:
					var on := Vector2(tip.x, tip.z)
					var d: float = absf(on.length() - float(soon["beams"][i]["r"])) if soon["beams"][i].has("r") \
						else LaserHazard._seg_dist(on, soon["beams"][i]["a"], soon["beams"][i]["b"])
					if d < 0.5:
						seen = true
						break
				if not seen:
					missing += 1
		eq(missing, 0, "%s: an arrow where the beam will be, every step" % name)
		h.free()
