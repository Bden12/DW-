extends TestCase
## Step 574 (GDD 19 "A fight you move in"): a siege's heart has one bare side that moves round it, a root that sweeps the
## ground while it is open, a red circle at you in every phase, a hold on every phase, and on Normal no way to lose there.

const KINDS := [[false, false], [true, false], [false, true]]   # [blight, core]


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _heart(root: Node3D, kind := [false, false], mode := Enums.Mode.NORMAL) -> RotHeart:
	var h := RotHeart.new()
	h.blight = kind[0]
	h.core = kind[1]
	h.setup(Vector3.ZERO, 3, mode, 5)
	root.add_child(h)
	h.stage = RotHeart.Stage.GUARDED
	h._gap = 1000.0
	h._runner_cd = 1000.0
	h._aim_t = 1000.0
	return h


func _player(root: Node3D, at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = at
	return pc


func _at(h: RotHeart, side: int, r: float, off := 0.0) -> Vector3:
	var a := h.side_angle(side) + deg_to_rad(off)
	return h.global_position + Vector3(cos(a), 0, sin(a)) * r


func _blow(h: RotHeart, from: Node, dmg := 20.0) -> float:
	var was := h.hp
	h.receive({"damage": dmg, "crit": false, "blocked": false}, from)
	return was - h.hp


func _live(mode := Enums.Mode.NORMAL) -> Array:
	var f := SaltmereFlats.new()
	f.mode = mode
	f.rng.seed = 7
	f.build()
	var s := f.siege
	s.start()
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	s.rot_heart.stage = RotHeart.Stage.GUARDED
	return [f, s]


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func test_the_bare_side_takes_it_all_and_the_shut_sides_clearly_less() -> void:
	for kind in KINDS:
		var root := _root()
		var h := _heart(root, kind)
		var pc := _player(root, _at(h, h.side, 3.6))
		near(_blow(h, pc), 20.0, 0.6, "the bare side: what it always did")
		for i in 3:
			if i == h.side:
				continue
			pc.global_position = _at(h, i, 3.6)
			near(_blow(h, pc), 20.0 * RotHeart.CLOSED_MULT, 0.6, "side %d is shut" % i)
		h.stage = RotHeart.Stage.OPEN
		near(_blow(h, pc), 20.0 * RotHeart.CLOSED_MULT, 0.6, "open or not")
		pc.global_position = _at(h, h.side, 3.6)
		near(_blow(h, pc), 20.0 * RotHeart.OPEN_MULT, 0.6, "and the bare side of an open heart takes more")
		root.free()


func test_wards_and_damage_over_time_ignore_the_sides() -> void:
	var root := _root()
	var h := _heart(root)
	var shut := (h.side + 1) % 3
	var w := Ward.new()
	w.id = &"sentinel"
	root.add_child(w)
	w.global_position = _at(h, shut, 4.0)
	near(_blow(h, w), 20.0, 0.6, "a ward's hit")
	near(_blow(h, null), 20.0, 0.6, "a hit with nobody behind it")
	var pc := _player(root, _at(h, shut, 4.0))
	var was := h.hp
	h.receive({"damage": 20.0, "crit": false, "blocked": false, "dot": true}, pc)
	near(was - h.hp, 20.0, 0.6, "your burn")
	root.free()


func test_every_weapon_type_can_reach_the_bare_side() -> void:
	# From where each family fights (its own reach, or a gun's and a spell's distance), standing before the bare side,
	# the heart is in reach and no sac stands between.
	var root := _root()
	var h := _heart(root)
	var seen := {}
	for name: String in SliceContent.FAMILIES:
		var wd: WeaponDef = SliceContent.weapon(name)
		if seen.has(wd.family):
			continue
		seen[wd.family] = true
		var r := (10.0 if wd.ranged else h.hit_radius() + minf(wd.reach, 1.3))
		for side in 3:
			h.side = side
			var from := _at(h, side, r)
			check(h.is_bare_to(from), "%s stands before side %d" % [wd.family, side])
			var gap := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(from.x, from.z), Vector2(from.x, from.z) * 0.6)
			check(gap.length() >= h.hit_radius() * 0.6, "%s: a straight way in" % wd.family)
			for sac in h.sacs:
				var s := Vector2(sac.position.x, sac.position.z)
				var near_pt := Geometry2D.get_closest_point_to_segment(s, Vector2.ZERO, Vector2(from.x, from.z))
				check(s.distance_to(near_pt) > sac.hit_radius() + 0.3, "%s: no sac in the way" % wd.family)
	check(seen.size() >= 6, "all the families (%d)" % seen.size())
	root.free()


func test_you_can_stand_before_every_side_in_every_siege() -> void:
	# Saltmere's largest maw stands against a wall and the Aetherworks' in a corner: a heart on the maw itself had sides
	# nobody could reach.
	for f: FieldArea in [SaltmereFlats.new(), GloamfenField.new(), AetherworksField.new()]:
		f.rng.seed = 7
		f.build()
		var s := f.siege
		var at := s.heart_spot()
		for k in 24:
			var a := TAU * k / 24.0
			for r: float in [3.6, 5.0, 6.0]:
				var c := s.layout.cell_of(at + Vector3(cos(a), 0, sin(a)) * r)
				check(s.layout.is_floor(c.x, c.y), "%s: open ground %d degrees round, %.1f m off" % [s.heart_name(), k * 15, r])
		_free(f)


func test_the_bare_side_moves_a_third_of_the_way_round_with_a_tell() -> void:
	for kind in KINDS:
		var root := _root()
		var h := _heart(root, kind)
		var first := h.side
		var said := h.side_next
		check(said != first, "it knows where it goes")
		h._tick_side(RotHeart.SIDE_TIME - RotHeart.SIDE_TELL + 0.05)
		eq(h.side, first, "still there while it tells")
		check(h._side_t <= RotHeart.SIDE_TELL and h._side_t > 1.0, "a second and more of warning")
		h._animate_look(0.016)
		check(h._mark._next.visible, "a mark blinks where it is going")
		h._tick_side(RotHeart.SIDE_TELL)
		eq(h.side, said, "it goes where it said")
		near(absf(wrapf(h.side_angle(said) - h.side_angle(first), -PI, PI)), TAU / 3.0, 0.001, "a third of the way round")
		root.free()


func test_a_share_of_its_health_moves_it_sooner_and_the_tell_still_comes() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, _at(h, h.side, 3.6))
	_blow(h, pc, h.max_hp * (RotHeart.SIDE_SHARE + 0.01))
	near(h._side_t, RotHeart.SIDE_TELL, 0.01, "the whole tell, no less")
	root.free()


func test_the_first_blow_on_a_new_side_pays() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, _at(h, h.side, 3.6))
	_blow(h, pc, 1.0)
	eq(h.sides_struck, 0, "the side it rose with is no reward")
	h._turn_side()
	var g := h.break_gauge
	_blow(h, pc, 1.0)
	eq(h.sides_struck, 0, "nor is a shut one")
	pc.global_position = _at(h, h.side, 3.6)
	_blow(h, pc, 1.0)
	eq(h.sides_struck, 1, "torn open")
	check(h.break_gauge - g >= h.break_max * RotHeart.SIDE_FILL, "the gauge jumps")
	g = h.break_gauge
	_blow(h, pc, 1.0)
	near(h.break_gauge - g, 1.0, 0.1, "once a side")
	root.free()


func test_one_root_sweeps_while_it_is_open() -> void:
	for kind in KINDS:
		var root := _root()
		var h := _heart(root, kind)
		h._open()
		check(is_instance_valid(h._sweeper), "a root comes up")
		h._root(3.0, "again")
		eq(h.sweeps, 1, "one at a time")
		var s := h._sweeper
		check(not s.moving(), "it shows itself first")
		check(not s.touches(_at(h, 0, 4.0)), "and touches nobody yet")
		for i in 70:
			s.tick(1.0 / 60.0)
		check(s.moving(), "then it goes round")
		# Its pace leaves a walker time: over any second, slower than you walk where a blade stands.
		for t in 40:
			var d := absf(s.turned(t * 0.1 + 1.0) - s.turned(t * 0.1))
			check(deg_to_rad(d) * 3.8 < PlayerController.BASE_MOVE_SPEED, "you can walk ahead of it (%.0f degrees a second)" % d)
		h._timer = 0.0
		h._physics_process(0.01)
		check(s._sink >= 0.0, "it goes when the heart shuts")
		root.free()


func test_the_sweep_is_a_small_hit_and_a_nudge_and_you_can_jump_it() -> void:
	var root := _root()
	var h := _heart(root)
	h._open()
	var s := h._sweeper
	for i in 70:
		s.tick(1.0 / 60.0)
	var a := deg_to_rad(s.angle_deg() + s.dir * 4.0)
	var pc := _player(root, Vector3(cos(a), 0, sin(a)) * 4.0 + Vector3(0, 0.9, 0))
	for i in 12:
		s.tick(1.0 / 60.0)
	eq(s.caught, 0, "over it: nothing")
	pc.global_position.y = 0.0
	var a2 := deg_to_rad(s.angle_deg() + s.dir * 2.0)
	pc.global_position = Vector3(cos(a2), 0, sin(a2)) * 4.0
	var hp := pc.hp
	for i in 30:
		s.tick(1.0 / 60.0)
	eq(s.caught, 1, "caught once, not every frame")
	var small := hp - pc.hp
	check(small > 0.0, "it hurts")
	check(pc._shove.length() > 1.0 and pc._shove.length() <= HeartSweep.NUDGE + 0.01, "and nudges")
	check(not pc.statuses.rooted(), "never a Bind")
	check(HeartSweep.BLOW <= RotHeart.ROOT_BLOW * 0.4, "well under its other blows")
	eq(int(h.player_hits.get("root", 0)), 1, "counted")
	root.free()


func test_a_red_circle_comes_at_you_in_every_phase_sacs_or_not() -> void:
	for kind in KINDS:
		var root := _root()
		var h := _heart(root, kind)
		_player(root, Vector3(6, 0, 0))
		for sac in h.sacs:
			sac.hp = 0.0
		for p in [1, 2, 3]:
			if p > 1:
				h._enter_phase(p)
			else:
				h._aim_t = 0.0
			for sac in h.sacs:
				sac.hp = 0.0
			h.stage = RotHeart.Stage.OPEN if p == 2 else RotHeart.Stage.GUARDED
			var was := int(h.moves_thrown.get("burst", 0))
			for i in 70:
				h._tick_aim(1.0 / 60.0)
			eq(int(h.moves_thrown.get("burst", 0)), was + 1, "phase %d: one circle" % p)
		for c in root.get_children():
			if c is AttackTelegraph:
				near(c.duration, RotHeart.BURST_TELL, 0.001, "with the tell it always had")
		root.free()


func test_no_heart_can_be_burst_past_a_phase() -> void:
	var fs := _live()
	var s: GateSiege = fs[1]
	var root := _root()   # the field is outside the tree: a heart of its own inside it, bound to that siege
	var h := _heart(root)
	h.siege = s
	s.sap = 100
	s.build_ward(0, &"frost")
	eq([h.own_move(1), h.own_move(2), h.own_move(3)], ["taproot", "seed", "tide"], "the Rotbloom's three")
	h.blight = true
	eq(h.own_move(2), "tether", "the Blightheart's second")
	h.blight = false
	for p in [1, 2, 3]:
		_blow(h, null, h.max_hp * 5.0)
		eq(h.phase, p, "held in phase %d" % p)
		check(not h.is_dead(), "alive")
		check(h._locked, "it clenches")
		h._attack()
		eq(int(h.moves_thrown.get(["taproot", "seed", "tide"][p - 1], 0)), 1, "and its own move comes at once")
		h._tick_lock()
	_blow(h, null, h.max_hp * 5.0)
	check(h.is_dead(), "then it can be finished")
	root.free()
	_free(fs[0])
	var bare := _live()
	eq((bare[1] as GateSiege).rot_heart.own_move(2), "taproot", "with no ward to sow, phase 2 owes a Taproot")
	_free(bare[0])


func test_on_normal_the_last_stage_cannot_lose_the_siege() -> void:
	var fs := _live()
	var s: GateSiege = fs[1]
	s.strike_wardheart(500.0)
	eq(s.heart_hp, GateSiege.LAST_STAGE_FLOOR, "it stops at the floor")
	eq(s.state, GateSiege.State.HEART, "and the fight goes on")
	s.heart_hp = 4.0
	s.resolve_tide(RotHeart.TIDE_COST)
	eq(s.heart_hp, 4.0, "one that came in lower keeps what it had")
	s.state = GateSiege.State.WAVE
	s._damage_heart(500.0)
	eq(s.state, GateSiege.State.LOST, "the waves can still lose it")
	_free(fs[0])
	var hard := _live(Enums.Mode.HARD)
	(hard[1] as GateSiege).strike_wardheart(500.0)
	eq((hard[1] as GateSiege).state, GateSiege.State.LOST, "and so can Hard's last stage")
	_free(hard[0])


func test_it_bursts_at_the_end() -> void:
	var root := _root()
	var h := _heart(root)
	h._open()
	_blow(h, null, h.max_hp * 5.0)
	check(h.is_dead() and not h._mark.visible, "the mark goes with it")
	h._dying(1.0)
	check(h._petal_o.all(func(o): return o > 0.9), "every petal falls open")
	h._burst_apart()
	check(h._petals.all(func(p): return not p.visible), "and is flung off")
	root.free()
