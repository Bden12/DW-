extends TestCase
## Step 388 (GDD 18 "Hard's extra attack"): from Hard up every boss works one more telegraphed attack into its rotation and waits less
## between moves, both growing with the mode; Normal is untouched and no warning ever shortens.

const N := Enums.Mode.NORMAL
const MODES := [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _boss(kind: String, mode: int, pc: Node3D) -> Enemy:
	var e: Enemy = SliceContent.make_enemy(kind)
	e.setup(kind, 40, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3.ZERO
	e.target = pc
	return e


## Run a strike by hand: `where` is called each step with the move and moves the player.
func _run(shape: int, strikes: int, pc: PlayerController, where: Callable) -> HardStrike:
	var e := _boss("Astrarch", Enums.Mode.HARD, pc)
	var h := HardMove.new(e)
	e.hard = h
	e.add_child(h)
	h.set_physics_process(false)
	var m := HardStrike.new(shape, strikes, 18.0)
	h.move = m
	m.start(h, pc)
	var dt := 1.0 / 60.0
	for i in 1200:
		if not m.is_running():
			break
		where.call(m)
		m.tick(dt)
	check(m.is_done(), "the move ends")
	e.free()
	return m


func test_every_boss_has_one_and_normal_has_none() -> void:
	var bosses := SliceContent.BOSSES.keys().filter(func(k): return SliceContent.BOSSES[k].get("boss", "") != "")
	check(bosses.size() >= 11, "the bosses are found")
	var pc := _player(Vector3(0, 0, 6))
	for k in bosses:
		check(HardMove.DATA.has(k), "%s has an extra attack" % k)
		var e := _boss(k, N, pc)
		for i in 12:
			eq(e.hard_move_time(), 0.0, "%s: never on Normal" % k)
		check(e.hard == null, "nothing is even made")
		e.free()
		var tell := -1.0
		for m in MODES:
			e = _boss(k, m, pc)
			eq(e.hard_move_time(), 0.0, "%s opens with a move of its own" % k)
			check(e.hard_move_time() > 0.0, "%s: its second move is the extra one" % k)
			var h := e.hard
			h.set_physics_process(false)
			check(tell < 0.0 or is_equal_approx(tell, h.move.tell_time), "%s: the warning is the same length on every mode" % k)
			tell = h.move.tell_time
			for c in 2:
				if h.data.clips[c] != "":
					check(h.data.clips[c].begins_with({"Sluiceguard": "sg", "Spire Leviathan": "lev", "Thornwarden": "tw", "Gloam Matriarch": "gm",
						"Patient Nine": "pn", "Custodian": "cu", "Specimen Zero": "sz", "Solarch": "so", "Lunarch": "td", "Astrarch": "as",
						"Zenith Sovereign": "zv", "Tolmarrow": "tm", "Bellwether": "be", "Lode Warden": "lw", "Wickgulper": "wg", "Klaxon": "kx", "Vesper": "vs"}[k]), "its own clip")
			e.free()
	pc.free()


func test_it_scales_with_the_mode() -> void:
	for t in [Tuning.BOSS_GAP, Tuning.HARD_MOVE_EVERY, Tuning.HARD_MOVE_STRIKES]:
		eq(t.size(), Enums.Mode.size())
	eq(SpireLeviathan.gap_mult(N), 1.0)
	eq(HardMove.strikes(N), 0)
	for m in MODES:
		check(SpireLeviathan.gap_mult(m) < SpireLeviathan.gap_mult(m - 1), "shorter gaps")
		check(HardMove.strikes(m) > HardMove.strikes(m - 1), "more strikes")
		check(m == Enums.Mode.HARD or HardMove.every(m) < HardMove.every(m - 1), "more often")
	eq(SpireLeviathan.mode_gap(0.5, Enums.Mode.NIGHTMARE), Tuning.BOSS_GAP_MIN, "never under the floor")
	eq(SpireLeviathan.mode_gap(0.3, N), 0.3, "Normal is untouched")
	eq(SpireLeviathan.mode_gap(0.3, Enums.Mode.NIGHTMARE), 0.3, "a gap already under it is left alone")
	var pc := _player(Vector3(0, 0, 6))
	for k in ["Sluiceguard", "Thornwarden", "Patient Nine", "Custodian"]:
		var a := _boss(k, N, pc)
		var b := _boss(k, Enums.Mode.HARD, pc)
		near(b.cd_rate, a.cd_rate / Tuning.BOSS_GAP[1], 0.001, "%s's cooldowns run down faster on Hard" % k)
		eq(b.windup_mult, a.windup_mult, "its warnings don't")
		a.free()
		b.free()
	pc.free()


func test_how_often() -> void:
	var pc := _player(Vector3(0, 0, 6))
	var share := []
	for m in MODES:
		var e := _boss("Astrarch", m, pc)
		var n := 0
		for i in 60:
			if e.hard_move_time() > 0.0:
				n += 1
		share.append(n)
		e.free()
	check(share[0] < share[1] and share[1] < share[2], "more of them each mode: %s" % [share])
	pc.free()


func test_standing_still_is_hit_once_a_strike() -> void:
	var pc := _player(Vector3(0, 0, 6))
	for s in HardStrike.Shape.values():
		for n in [1, 3]:
			pc.global_position = Vector3(0, 0, 6)
			var m := _run(s, n, pc, func(_m): pass)
			# A wedge strike's safe side swings about you; every other shape hits a player who does nothing every time.
			eq(m.hit_count, n + (Tuning.HARD_CHASE_MORE if s == HardStrike.Shape.CHASE else 0), "shape %d x%d" % [s, n])
	pc.free()


func test_each_shape_has_an_answer_at_walking_pace() -> void:
	var pc := _player(Vector3(0, 0, 6))
	var step := 5.5 / 60.0   # under the slowest run (BASE_MOVE_SPEED 6)
	var to := func(p: Vector3):
		var d := p - pc.global_position
		d.y = 0.0
		pc.global_position += d.limit_length(step)
	for dist in [2.5, 6.0, 12.0]:
		pc.global_position = Vector3(0, 0, dist)
		var m := _run(HardStrike.Shape.WEDGE, 3, pc, func(mv):
			for s in mv.list:
				if s.state == 1:
					to.call(mv.centre + s.dir * Vector2(pc.global_position.x, pc.global_position.z).length()))
		eq(m.hit_count, 0, "stand in the blue slice, from %.1f m" % dist)
		pc.global_position = Vector3(0, 0, dist)
		m = _run(HardStrike.Shape.LANES, 3, pc, func(mv):
			for s in mv.list:
				if s.state == 1:
					to.call(s.at + Vector3(-s.dir.z, 0, s.dir.x) * Tuning.HARD_LANES_APART * 0.5)
					break)
		eq(m.hit_count, 0, "step between the lanes, from %.1f m" % dist)
		pc.global_position = Vector3(0, 0, dist)
		m = _run(HardStrike.Shape.CHASE, 3, pc, func(_mv): to.call(pc.global_position + Vector3(5, 0, 0)))
		eq(m.hit_count, 0, "keep moving, from %.1f m" % dist)
		# A jump as each wave comes: over RK_TIDE_HEIGHT while it is near.
		pc.global_position = Vector3(0, 0, dist)
		m = _run(HardStrike.Shape.RINGS, 3, pc, func(mv):
			var near_wave: bool = mv.list.any(func(s): return s.state == 2 and absf(float(s.r) - dist) < 1.2)
			pc.global_position.y = 1.0 if near_wave else 0.0)
		eq(m.hit_count, 0, "jump the waves, from %.1f m" % dist)
	pc.free()


func test_it_stops_when_the_boss_does() -> void:
	var pc := _player(Vector3(0, 0, 6))
	for how in ["topple", "die"]:
		var e := _boss("Astrarch", Enums.Mode.NIGHTMARE, pc) as Astrarch
		e.hard_move_time()
		check(e.hard_move_time() > 0.0, "it begins")
		e.hard.set_physics_process(false)
		e.hard.tick(0.1)
		check(e.hard.running(), "it runs")
		if how == "topple":
			e.stage = Astrarch.Stage.TOPPLED
		else:
			e.hp = 0.0
		e.hard.tick(0.1)
		check(not e.hard.running(), "gone on %s" % how)
		e.free()
	pc.free()


func test_the_star_strikes_wait_for_it() -> void:
	var pc := _player(Vector3(0, 0, 6))
	var e := _boss("Astrarch", Enums.Mode.NIGHTMARE, pc) as Astrarch
	e.hard_move_time()
	e.hard_move_time()
	e.hard.set_physics_process(false)
	e.pressure._add_t = 1000.0
	for i in 100:
		e.pressure.tick(0.1, false)
	eq(e.pressure.strikes, 0, "no circle lands on top of it")
	e.hard.cancel()
	for i in 100:
		e.pressure.tick(0.1, false)
	check(e.pressure.strikes > 0, "and they come back after")
	e.pressure.clear()
	e.free()
	pc.free()
