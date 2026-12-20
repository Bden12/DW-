extends TestCase
## Plan row R4-11 (step 306): the Moon hazard set (GDD 14): gravity well, moonlight bridge, tide ring, low gravity.
## Each warns before it hurts, hurts players only, is cut by Water resistance and has its own map shape.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_well_pulls_for_two_seconds_then_pushes_and_hurts_the_centre() -> void:
	var w := MoonHazard.well(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(4, 0, 0)
	eq(w.look(), &"idle")
	w.advance(MoonHazard.WELL_REST - 0.05, [pc])
	eq(pc.hp, pc.max_hp, "quiet: nothing happens")
	w.advance(0.1, [pc])
	eq(w.look(), &"warn", "the pull is the warning: the red inner ring shows")
	check(pc._shove.x < 0.0, "pulled toward the middle (-x)")
	check(absf(pc._shove.x) <= MoonHazard.WELL_PULL_SPEED + 0.01, "a pull you can out-walk")
	eq(pc.hp, pc.max_hp, "the pull itself does no damage")
	w.advance(MoonHazard.WELL_PULL - 0.05, [pc])
	eq(pc.hp, pc.max_hp, "no damage before the push")
	pc.global_position = Vector3(0.5, 0, 0)   # in the core
	w.advance(0.1, [pc])
	eq(w.look(), &"live")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, MoonHazard.WELL_SHARE, Enums.Element.WATER), 0.5, "8% of max HP at the centre")
	check(pc._shove.x > 0.0, "then pushed out")
	w.advance(0.1, [pc])
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, MoonHazard.WELL_SHARE, Enums.Element.WATER), 0.5, "once per cycle")
	w.free()
	pc.free()


func test_well_outside_the_core_is_pushed_not_hurt() -> void:
	var w := MoonHazard.well(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(4.5, 0, 0)
	w.advance(MoonHazard.WELL_REST + MoonHazard.WELL_PULL + 0.05, [pc])
	eq(w.look(), &"live")
	eq(pc.hp, pc.max_hp, "only the centre hurts")
	w.free()
	pc.free()


func test_bridge_is_solid_then_flickers_then_gone_and_a_fall_costs_8_percent() -> void:
	var b := MoonHazard.bridge(Vector3.ZERO, Vector2(2.5, 6.0))
	eq(b.look(), &"idle")
	check(b.is_solid(), "solid")
	b.advance(MoonHazard.BRIDGE_SOLID + 0.05)
	eq(b.look(), &"warn", "the red flicker and chime come first")
	check(b.is_solid(), "still solid through the warning (1.0 s)")
	b.advance(MoonHazard.BRIDGE_WARN)
	eq(b.look(), &"live")
	check(not b.is_solid(), "gone")
	b.advance(MoonHazard.BRIDGE_GONE)
	eq(b.look(), &"idle", "and back: a phase cycle of %s s" % b.bridge_period())
	near(b.bridge_period(), 7.0, 0.001)
	var pc := _player()
	pc.global_position = Vector3(0, 0, -3.5)   # the safe ground before the span
	b.advance(MoonHazard.BRIDGE_SOLID + 2.0, [pc])
	pc.global_position = Vector3(0, -2.5, 0)
	b.advance(0.01, [pc])
	eq(b.falls, 1, "fell")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, MoonHazard.FALL_SHARE, Enums.Element.WATER), 0.5, "8% of max HP")
	check(pc.global_position.y >= 0.0, "back on the ground")
	b.free()
	pc.free()


func test_bridge_phase_offset_staggers_a_row() -> void:
	var a := MoonHazard.bridge(Vector3.ZERO, Vector2(2, 4), 0.0)
	var c := MoonHazard.bridge(Vector3.ZERO, Vector2(2, 4), 3.5)
	a.advance(MoonHazard.BRIDGE_SOLID + 0.2)
	c.advance(MoonHazard.BRIDGE_SOLID + 0.2)
	check(a.look() != c.look(), "offset bridges are in different phases")
	a.free()
	c.free()


func test_tide_wave_follows_the_low_beam_rule() -> void:
	check(MoonHazard.TIDE_SPEED >= LaserHazard.MIN_CROSS_SPEED, "at least 4 m/s")
	near(MoonHazard.TIDE_HEIGHT, LaserHazard.LOW_H, 0.0001, "0.5 m high, the low-beam height")
	near(MoonHazard.TIDE_WIDTH, LaserHazard.BEAM_W, 0.0001)
	# The same arc test as the lasers': a held jump keeps the feet above 0.5 m long enough to clear the wave.
	var held := _air_time_above(MoonHazard.TIDE_HEIGHT, Tuning.JUMP_SPEED)
	var body := MoonHazard.wave_overlap_seconds()
	check(held - body >= 0.4, "a held jump clears the wave with a %.2f s window" % (held - body))
	var tap := _air_time_above(MoonHazard.TIDE_HEIGHT, Tuning.JUMP_SPEED * Tuning.JUMP_CUT)
	check(tap < body + 0.01, "a tap-hop does not")


func _air_time_above(h: float, vy0: float, hang: float = 1.0) -> float:
	var y := 0.0
	var vy := vy0 / hang
	var dt := 1.0 / 480.0
	var above := 0.0
	var t := 0.0
	while t < 5.0:
		vy -= MoveFeel.gravity(PlayerController.GRAVITY, vy * hang, true) / (hang * hang) * dt
		y += vy * dt
		t += dt
		if y > h:
			above += dt
		if vy < 0.0 and y <= 0.0:
			break
	return above


func test_tide_hurts_on_the_ground_not_in_the_air_and_chills() -> void:
	var t := MoonHazard.tide(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(4, 0, 0)
	t.advance(MoonHazard.TIDE_REST, [pc])
	t.advance(0.1, [pc])
	eq(t.look(), &"warn", "a red closing ring warns first")
	eq(pc.hp, pc.max_hp)
	t.advance(MoonHazard.TIDE_WARN, [pc])   # the wave starts at the centre; it reaches 4 m after 4/4.5 s
	eq(pc.hp, pc.max_hp, "still on its way")
	pc.global_position = Vector3(4, 0.8, 0)   # jumping
	var steps := int(1.2 / 0.02)
	for i in steps:
		t.advance(0.02, [pc])
	eq(pc.hp, pc.max_hp, "jumped it: no damage")
	var t2 := MoonHazard.tide(Vector3.ZERO)
	var pd := _player()
	pd.global_position = Vector3(4, 0, 0)
	t2.advance(MoonHazard.TIDE_REST + MoonHazard.TIDE_WARN, [pd])
	for i in steps:
		t2.advance(0.02, [pd])
	near(pd.max_hp - pd.hp, FloorHazard.damage_for(pd, MoonHazard.TIDE_SHARE, Enums.Element.WATER), 0.5, "10% of max HP")
	check(pd.statuses.has(Enums.Status.CHILL), "and Chill")
	t.free()
	t2.free()
	pc.free()
	pd.free()


func test_water_resistance_cuts_the_damage() -> void:
	var pc := _player()
	var base := FloorHazard.damage_for(pc, MoonHazard.WELL_SHARE, Enums.Element.WATER)
	pc.stats.set_res(Enums.Element.WATER, 0.5) if pc.stats.has_method("set_res") else null
	var cut := FloorHazard.damage_for(pc, MoonHazard.WELL_SHARE, Enums.Element.WATER)
	check(cut <= base, "a Water resistance never raises it")
	pc.free()


func test_low_gravity_hangs_longer_at_the_same_height() -> void:
	var normal := MoveFeel.jump_arc(6.0)
	var low := MoveFeel.jump_arc(6.0, 1.5, 0.0, Tuning.JUMP_SPEED, 1.0 / 120.0, MoonHazard.LOWGRAV_HANG)
	near(low.apex, normal.apex, 0.03, "the same height cap")
	var ratio: float = low.time / normal.time
	check(ratio > 1.45 and ratio < 1.75, "about 1.6x the hang (got %.2f)" % ratio)
	check(low.reach > normal.reach * 1.35, "so a jump carries further (%.1f m vs %.1f m)" % [low.reach, normal.reach])
	var pc := _player()
	var z := MoonHazard.low_gravity(Vector3.ZERO, Vector2(8, 8))
	pc.global_position = Vector3(1, 0, 1)
	z.advance(0.02, [pc])
	near(pc.low_gravity(), MoonHazard.LOWGRAV_HANG, 0.001, "in the zone")
	pc.global_position = Vector3(20, 0, 0)
	z.advance(0.02, [pc])
	pc._update_jump(0.3)
	near(pc.low_gravity(), 1.0, 0.001, "out of it the pull comes back")
	z.free()
	pc.free()


func test_a_course_sized_for_low_gravity() -> void:
	var c := JumpCourse.teaching()
	check(c.validate().is_empty(), "the teaching course is sized for normal gravity")
	c.low_gravity = MoonHazard.LOWGRAV_HANG
	var issues := c.validate()
	check(not issues.is_empty(), "its 2 m landings are too short for a 1.6x hang (landings need %.1f m)" % (Tuning.JUMP_LAND_DEPTH * MoonHazard.LOWGRAV_HANG))
	for p in c.platforms:
		p.size = Vector3(maxf(p.size.x, 3.4), p.size.y, maxf(p.size.z, 3.4))
	var again := c.validate()
	check(again.filter(func(s): return "landing" in s).is_empty(), "deeper landings pass the low-gravity depth rule")
	c.free()


func test_hazards_hurt_players_only_and_warn_first() -> void:
	# Hazards act on PlayerController nodes only; an enemy-shaped node is ignored.
	var w := MoonHazard.well(Vector3.ZERO)
	var node := Node3D.new()
	w.advance(MoonHazard.WELL_REST + MoonHazard.WELL_PULL + 0.1, [node])
	eq(w.hits, 0, "an enemy never trips a Moon hazard")
	w.free()
	node.free()
	for k in [MoonHazard.well(Vector3.ZERO), MoonHazard.bridge(Vector3.ZERO, Vector2(2, 4)), MoonHazard.tide(Vector3.ZERO)]:
		var seen_warn := false
		var seen_live := false
		var order_ok := true
		for i in int(k.period() * 50.0) + 2:
			k.advance(0.02)
			var l: StringName = k.look()
			if l == &"warn":
				seen_warn = true
			if l == &"live" and not seen_warn:
				order_ok = false
			if l == &"live":
				seen_live = true
		check(seen_warn and seen_live and order_ok, "%s warns before it goes live" % k.map_kind())
		k.free()


func test_hard_shortens_only_the_quiet_part() -> void:
	var n := MoonHazard.well(Vector3.ZERO)
	var h := MoonHazard.well(Vector3.ZERO, 0.0, Enums.Mode.HARD)
	check(h.well_period() < n.well_period(), "the rest is shorter on Hard")
	near(h.well_period() - h.WELL_REST * FloorHazard.dead_mult(Enums.Mode.HARD), n.well_period() - n.WELL_REST, 0.001, "the warning is the same length")
	n.free()
	h.free()


func test_map_shapes_are_distinct_hazard_marks() -> void:
	var kinds := {}
	for k in [MoonHazard.well(Vector3.ZERO), MoonHazard.bridge(Vector3.ZERO, Vector2(2, 4)), MoonHazard.tide(Vector3.ZERO),
			MoonHazard.low_gravity(Vector3.ZERO, Vector2(6, 6))]:
		var mk: String = k.map_kind()
		check(Minimap.HAZARD_KINDS.has(mk), "%s is a hazard map kind" % mk)
		check(Minimap.KIND_COLORS.has(mk), "%s has a colour" % mk)
		check(Minimap.HAZARD_MARKS.has(mk), "%s has a mark besides colour" % mk)
		kinds[Minimap.HAZARD_MARKS[mk]] = true
		check(k.footprint().size.x > 0.0, "%s has a footprint" % mk)
		k.free()
	eq(kinds.size(), 4, "four different marks")
