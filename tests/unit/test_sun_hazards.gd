extends TestCase
## Plan row R4-10 (step 313): the Sun hazard set (GDD 14): sunbeam off mirrors, glare zone, solar flare.
## Each warns before it hurts, hurts players only, is cut by Fire resistance and has its own map shape.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _mirror(at: Vector3, deg: float) -> SunMirror:
	var m := SunMirror.new()
	TestCase.tree.root.add_child(m)   # a mirror's global_position needs the tree
	m.global_position = at
	m.rotation.y = deg_to_rad(deg)
	return m


func test_beam_warns_0_7_s_then_fires_for_12_percent_and_burn() -> void:
	var b := SunHazard.beam(Vector3.ZERO, deg_to_rad(-90.0))   # along +X
	var pc := _player()
	pc.global_position = Vector3(5, 0, 0)
	eq(b.look(), &"idle")
	near(SunHazard.BEAM_WARN, 0.7, 0.0001)
	b.advance(SunHazard.BEAM_REST - 0.05, [pc])
	eq(pc.hp, pc.max_hp, "quiet")
	b.advance(0.1, [pc])
	eq(b.look(), &"warn", "the red dashed line shows first")
	eq(pc.hp, pc.max_hp, "the warning hurts nobody")
	b.advance(SunHazard.BEAM_WARN, [pc])
	eq(b.look(), &"live")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, SunHazard.BEAM_SHARE, Enums.Element.FIRE), 0.5, "12% of max HP")
	check(pc.statuses.active.has(Enums.Status.BURN), "and Burn")
	var hp := pc.hp
	b.advance(0.1, [pc])
	eq(pc.hp, hp, "once per cycle")
	b.free()
	pc.free()


func test_beam_misses_off_the_line_and_reflects_off_a_mirror() -> void:
	var m := _mirror(Vector3(6, 0, 0), 135.0)   # faces (-x, +z): a +X beam goes +Z
	var b := SunHazard.beam(Vector3.ZERO, deg_to_rad(-90.0))
	b.mirrors_override = [m]
	var path := b.beam_path()
	check(path.size() >= 3, "one bounce: %d points" % path.size())
	check(SunHazard.path_hits(path, Vector3(3, 0, 0)), "on the first leg")
	check(SunHazard.path_hits(path, Vector3(6, 0, 5)), "on the reflected leg")
	check(not SunHazard.path_hits(path, Vector3(3, 0, 3)), "off the line is safe")
	var pc := _player()
	pc.global_position = Vector3(6, 0, 5)
	b.advance(SunHazard.BEAM_REST + SunHazard.BEAM_WARN + 0.05, [pc])
	check(pc.hp < pc.max_hp, "hurt on the reflected leg")
	b.free()
	m.free()
	pc.free()


func test_turning_mirror_moves_the_beam_each_cycle() -> void:
	var m := _mirror(Vector3(6, 0, 0), 135.0)
	var b := SunHazard.beam(Vector3.ZERO, deg_to_rad(-90.0))
	b.mirrors_override = [m]
	b.turning = [m]
	b.advance(0.01)
	var p0 := b.beam_path()
	var before: Vector3 = p0[p0.size() - 1]
	b.advance(b.period())
	# Compare the beam's end, not a fixed index: after the step the beam may miss the mirror (a shorter path).
	var p1 := b.beam_path()
	check(p1[p1.size() - 1].distance_to(before) > 1.0, "the mirror stepped a notch, so the beam went elsewhere")
	b.free()
	m.free()


func test_fire_resistance_cuts_the_beam() -> void:
	var b := SunHazard.beam(Vector3.ZERO, deg_to_rad(-90.0))
	var pc := _player()
	pc.global_position = Vector3(5, 0, 0)
	var plain := FloorHazard.damage_for(pc, SunHazard.BEAM_SHARE, Enums.Element.FIRE)
	pc.stats.resistances[Enums.Element.FIRE] = 200.0
	var cut := FloorHazard.damage_for(pc, SunHazard.BEAM_SHARE, Enums.Element.FIRE)
	check(cut < plain, "damage goes through the element's resistance")
	b.free()
	pc.free()


func test_glare_heats_for_1_5_s_then_burns_and_shade_is_safe() -> void:
	var shades: Array[Rect2] = [Rect2(Vector2(5, -2), Vector2(3, 4))]
	var g := SunHazard.glare(Vector3.ZERO, Vector2(8, 8), shades)
	var pc := _player()
	pc.global_position = Vector3(-2, 0, 0)
	g.advance(SunHazard.GLARE_HEAT - 0.1, [pc])
	eq(pc.hp, pc.max_hp, "heating, not burning yet")
	check(g.heat_of(pc) > 1.0, "the shimmer is rising")
	g.advance(0.2, [pc])
	check(pc.hp < pc.max_hp, "after 1.5 s it burns")
	check(pc.statuses.active.has(Enums.Status.BURN), "Burn")
	var pc2 := _player()
	pc2.global_position = Vector3(2.0, 0, 0)   # inside the zone ...
	var g2 := SunHazard.glare(Vector3.ZERO, Vector2(8, 8), [Rect2(Vector2(1, -2), Vector2(3, 4))] as Array[Rect2])
	g2.advance(5.0, [pc2])   # ... but in shade
	eq(pc2.hp, pc2.max_hp, "shade is safe")
	g.free()
	g2.free()
	pc.free()
	pc2.free()


func test_glare_cools_when_you_leave() -> void:
	var g := SunHazard.glare(Vector3.ZERO, Vector2(8, 8))
	var pc := _player()
	pc.global_position = Vector3(0, 0, 0)
	g.advance(1.0, [pc])
	pc.global_position = Vector3(20, 0, 0)
	g.advance(1.0, [pc])
	near(g.heat_of(pc), 0.0, 0.01, "out of the sun, the heat drains")
	g.free()
	pc.free()


func test_flare_warns_1_s_then_erupts_for_10_percent_and_burn() -> void:
	var f := SunHazard.flare(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(1, 0, 0)
	near(SunHazard.FLARE_WARN, 1.0, 0.0001)
	f.advance(SunHazard.FLARE_REST + 0.1, [pc])
	eq(f.look(), &"warn")
	eq(pc.hp, pc.max_hp, "the warning hurts nobody")
	f.advance(SunHazard.FLARE_WARN, [pc])
	eq(f.look(), &"live")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, SunHazard.FLARE_SHARE, Enums.Element.FIRE), 0.5, "10% of max HP")
	check(pc.statuses.active.has(Enums.Status.BURN), "Burn")
	f.free()
	pc.free()


func test_flare_outside_the_radius_is_safe() -> void:
	var f := SunHazard.flare(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(SunHazard.FLARE_RADIUS + 1.0, 0, 0)
	f.advance(SunHazard.FLARE_REST + SunHazard.FLARE_WARN + 0.1, [pc])
	eq(pc.hp, pc.max_hp)
	f.free()
	pc.free()


func test_hard_mode_shortens_only_the_quiet_part() -> void:
	var n := SunHazard.flare(Vector3.ZERO)
	var h := SunHazard.flare(Vector3.ZERO, 0.0, Enums.Mode.HARD)
	check(h.period() < n.period(), "less rest")
	near(SunHazard.FLARE_WARN, 1.0, 0.0001, "the warning never shortens")
	n.free()
	h.free()


func test_each_has_its_own_map_shape_and_a_mark() -> void:
	var kinds := {}
	for h in [SunHazard.beam(Vector3.ZERO, 0.0), SunHazard.glare(Vector3.ZERO, Vector2(4, 4)), SunHazard.flare(Vector3.ZERO)]:
		var k: String = h.map_kind()
		kinds[k] = true
		check(Minimap.KIND_COLORS.has(k), "%s has a colour" % k)
		check(Minimap.HAZARD_KINDS.has(k), "%s is a hazard kind" % k)
		check(Minimap.HAZARD_MARKS.has(k), "%s has a mark besides its colour" % k)
		h.free()
	eq(kinds.size(), 3)


func test_sounds_exist() -> void:
	for s in ["sun_beam", "sun_flare_warn", "sun_flare"]:
		check(SfxSynth.SOUNDS.has(s), s)
