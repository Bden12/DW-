extends TestCase
## Step 365 (playtest 4, S2): the Solarch hits x1.8 as hard with gaps x0.65 and no shorter tell, and the sun-court runs the
## Dawn Sanctum's own flares and sun-eyes by phase, always with a full warning and never over a Glare's shade.


func _sanctum() -> DawnSanctum:
	var d := DawnSanctum.new()
	d.mode = Enums.Mode.NORMAL
	(Engine.get_main_loop() as SceneTree).root.add_child(d)
	return d


func _awake(list: Array) -> int:
	return list.filter(func(h): return h.active).size()


func test_harder_blows_shorter_gaps_same_tells() -> void:
	check(is_equal_approx(Tuning.SOL_DMG_MULT, 1.7 * 1.8), "blows x1.8 (%.2f)" % Tuning.SOL_DMG_MULT)
	var was := [1.2, 1.2, 1.1, 0.9]
	for i in 4:
		check(is_equal_approx(Tuning.SOL_GAP[i], was[i] * 0.65), "gap %d x0.65" % i)
	eq([Tuning.RK_CORONA_TELL, Tuning.RK_POUNCE_TELL, Tuning.RK_GLARE_TELL, Tuning.SOL_FALL_TELL], [0.9, 0.8, 2.5, 1.4],
		"every tell is as long as before")


func test_the_court_wakes_more_each_phase_and_rests() -> void:
	var d := _sanctum()
	eq([d.court_flares.size(), d.court_eyes.size()], [6, 2], "six flares and two sun-eyes")
	eq(_awake(d.court_flares) + _awake(d.court_eyes), 0, "asleep before the fight")
	for phase in [1, 2, 3]:
		d.wake_court(phase)
		eq([_awake(d.court_flares), _awake(d.court_eyes)], [[2, 0], [4, 1], [6, 2]][phase - 1], "phase %d" % phase)
	d.wake_court(3, false)
	eq([_awake(d.court_flares), _awake(d.court_eyes)], [6, 0], "a Glare rests the sun-eyes alone")
	d.wake_court(0)
	eq(_awake(d.court_flares) + _awake(d.court_eyes), 0, "and 0 rests them all")
	d.free()


func test_no_flare_or_first_beam_leg_reaches_the_shade() -> void:
	var d := _sanctum()
	for f in d.court_flares:
		for r in d.court_shades:
			var p := Vector2(f.global_position.x, f.global_position.z)
			var near := p.clamp(r.position, r.end)
			check(p.distance_to(near) > SunHazard.FLARE_RADIUS, "flare at %s clears the shade" % (f.global_position - d.court_center()))
	for i in d.court_eyes.size():
		var a: Vector3 = DawnSanctum.COURT_EYES[i].at + d.court_center()
		var b: Vector3 = DawnSanctum.COURT_EYES[i].to + d.court_center()
		for k in 41:
			var q := a.lerp(b, k / 40.0)
			for r in d.court_shades:
				check(not r.has_point(Vector2(q.x, q.z)), "sun-eye %d's first leg clears the shade" % i)
		# traced without the physics world: colliders sit at the origin until the first physics frame
		var eye := d.court_eyes[i]
		var h := eye.heading
		var res := SunLens.trace(null, eye.global_position + Vector3(0, 1, 0), Vector3(-sin(h), 0, -cos(h)), eye.mirrors_override, [], [], eye.range_m)
		check(res.points.size() >= 3, "sun-eye %d's light bounces off its mirror" % i)
		check(res.points[1].distance_to(res.points[2]) > 20.0, "and runs back across the court")
	d.free()


func test_a_woken_hazard_always_warns_first() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		for h in [SunHazard.flare(Vector3.ZERO, 0.0, m), SunHazard.beam(Vector3.ZERO, 0.0, 0.0, m)]:
			h.set_active(false)
			h.wake(0.0)
			while h.look() != &"live":
				h.advance(0.02, [])
			h.set_active(false)   # put to sleep in mid-burst...
			h.wake(0.95)
			eq(h.look(), &"idle", "...it wakes in its quiet part")
			var warned := 0.0
			while h.look() != &"live":
				if h.look() == &"warn":
					warned += 0.02
				h.advance(0.02, [])
			var full: float = SunHazard.FLARE_WARN if h.kind == SunHazard.Kind.FLARE else SunHazard.BEAM_WARN
			check(warned > full - 0.05, "and warns in full (%.2f s)" % warned)
			h.free()
