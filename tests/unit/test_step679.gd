extends TestCase
## Step 679 (playtest 6 row B7; GDD 18 "The boss arena standard"): the rooms of the Sluiceguard, the Wickgulper, the Lunarch and the Zenith Sovereign wake
## by themselves in phase 1 and reach the boss's side in every opening, leaving a place to hit from. Bellwether's is test_arena_standard.gd's.

const DT := 0.05
const MODES := [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = 1.0e7
	return pc


func _boss(kind: String, target: Combatant, mode: int, at := Vector3.ZERO) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 60, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.target = target
	if e is Lunarch:
		e.set_arena([Rect2(-12.5, -12.5, 25, 25), Rect2(30, -7.5, 15, 15)], [])
	if e is ZenithSovereign:
		e.set_arena(Vector3.ZERO, ZenithSovereign.ARENA_RADIUS)
		e.warband_called = true
	if e is Wickgulper:
		var l := GulperLair.new()
		_root().add_child(l)
		l.set_physics_process(false)
		e.set_lair(l)
	e._physics_process(0.0)
	_quiet(e)
	return e


func _quiet(e: Enemy) -> void:
	e._retarget = 1.0e6
	if "_attack_timer" in e:
		e._attack_timer = 1.0e6
	if "pressure" in e:
		e.pressure.kinds = []


func _tick(e: Enemy) -> void:
	e._physics_process(DT)
	for n in _root().get_children():
		if n.is_queued_for_deletion():
			n.free()
		elif n is AttackTelegraph:
			n._process(DT)


func _free(list: Array) -> void:
	for n in list:
		if n.has_method("clear_arena"):
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is MoonHazard or n is GulperLair or n is GPUParticles3D or n is Label3D \
				or n is MeshInstance3D or n.name == "orrery" or n.get_class() == "Node3D":
			n.free()


func _stand(e: Enemy, p: Combatant, at: Vector3, seconds: float) -> void:
	p.global_position = at + Vector3(-1.0 if at.x > 0.0 else 1.0, 0, -1.0 if at.z > 0.0 else 1.0).normalized() * (e.hit_radius() + 0.5)
	for k in roundi(seconds / DT):
		e.global_position = at
		p.hp = p.max_hp
		_tick(e)
	e.global_position = at


func _judge(e: Enemy, seconds: float, where: String) -> void:
	var got := ArenaStandard.opening(e, seconds)
	check(got.events >= 1, "%s: something reaches its side" % where)
	check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
	if not e is Sluiceguard:
		check(got.was_open, "%s: open throughout" % where)


## Open for `seconds`, as the end of one of its own moves leaves it.
func _open(e: Enemy, seconds: float) -> void:
	var m := PatternMove.new("test")
	m.opening = seconds
	e.moves.start(m, e, e.target, 1.0, true)
	e._cur = m
	e._enter(Wickgulper.Stage.MOVE, 0.0)
	for i in 40:
		if e.is_open():
			return
		e._physics_process(DT)


# --- All four -----------------------------------------------------------------------------------------------

func test_each_room_wakes_by_itself_in_phase_one() -> void:
	for kind in ["Sluiceguard", "Wickgulper", "Lunarch", "Zenith Sovereign"]:
		for mode in MODES:
			var p := _player(Vector3(0, 0, 9))
			var e := _boss(kind, p, mode)
			if e is Sluiceguard:
				e._special_cd = 1.0e6
			var t := ArenaStandard.wakes(e)
			check(t <= 10.0, "%s: awake in %.1f s" % [kind, t])
			_free([p, e])


# --- The Sluiceguard ------------------------------------------------------------------------------------------

func test_a_parried_guard_is_met_by_the_water() -> void:
	for mode in MODES:
		for at in [Vector3.ZERO, Vector3(-6, 0, -5), Vector3(10, 0, 10)]:
			var p := _player(at + Vector3(2, 0, 0))
			var e := _boss("Sluiceguard", p, mode) as Sluiceguard
			e._special_cd = 1.0e6
			_stand(e, p, at, 0.5)
			e.on_parried()
			_judge(e, Tuning.SLUICEGUARD_OPEN, "Sluiceguard at %s" % at)
			_free([p, e])


func test_the_water_marches_in_from_the_rooms_own_vents_with_its_whole_warning() -> void:
	var p := _player(Vector3(2, 0, 0))
	var vent := FloorHazard.make(FloorHazard.Kind.GEYSER, Vector3(-9.5, 0, -9.5))
	_root().add_child(vent)
	vent.set_physics_process(false)
	var e := _boss("Sluiceguard", p, Enums.Mode.NORMAL) as Sluiceguard
	var other := _boss("Sluiceguard", p, Enums.Mode.NORMAL, Vector3(5, 0, 0)) as Sluiceguard
	for g in [e, other]:
		g._special_cd = 1.0e6
	eq(e.surge.edge_vents(), [Vector3(-9.5, 0, -9.5)])
	var seen := {}
	var last := Vector3.ZERO
	for k in roundi(12.0 / DT):
		p.hp = p.max_hp
		_tick(e)
		other._physics_process(DT)
		for h in e.surge.bursts:
			if not seen.has(h.get_instance_id()):
				seen[h.get_instance_id()] = true
				last = h.position
				eq(h.look(), "warn")
				near(h.geyser_period() - h._clock(), FloorHazard.GEYSER_WARN, 0.06, "its whole warning")
		if e.surge.marches == 1 and seen.size() == 3:
			break
	eq(seen.size(), Tuning.SLUICE_SURGE_BURSTS)
	check(last.distance_to(p.global_position) < FloorHazard.GEYSER_RADIUS + 1.0, "the last one where you stand (%s)" % last)
	eq(other.surge.marches, 0, "two guards, one march")
	e._on_died()
	eq(e.surge.bursts.size(), 0, "gone with it")
	_free([p, e, other])


# --- The Lunarch ------------------------------------------------------------------------------------------------

func test_the_sea_comes_over_the_isle_in_every_opening() -> void:
	for mode in MODES:
		var p := _player(Vector3.ZERO)
		var e := _boss("Lunarch", p, mode) as Lunarch
		for ph in [1, 2, 3]:
			e.phase = ph
			for at in [Vector3.ZERO, Vector3(37.5, 0, 0), Vector3(6, 0, -6)]:
				for down in [false, true]:
					e._to_idle()
					_quiet(e)
					_stand(e, p, at, 3.0 + ph * 0.7)
					for _wait in 600:   # its own ring always runs first, so none is out when it folds
						if not (is_instance_valid(e.tide)):
							break
						_tick(e)
					if down:
						e._topple()
					else:
						e._open(Tuning.RK_TIDE_OPEN)
					_judge(e, Lunarch.TOPPLE_TIME if down else Tuning.RK_TIDE_OPEN, "Lunarch phase %d at %s, down %s" % [ph, at, down])
		_free([p, e])


func test_the_sea_waits_for_its_own_ring_and_rises_on_the_isle() -> void:
	var p := _player(Vector3(4, 0, 0))
	var e := _boss("Lunarch", p, Enums.Mode.NORMAL) as Lunarch
	e._sea.left = 0.0
	e._cast_ring()
	for _wait in 600:
		if not (e.stage == Lunarch.Stage.CAST):
			break
		_tick(e)
		eq(e.tides, 0, "not over its own ring")
	for _wait in 600:
		if not (not is_instance_valid(e.tide)):
			break
		_tick(e)
	eq(e.isle_at(e.tide.position), 0)
	near(e.tide.position.length(), Tuning.LU_SEA_FROM, 0.05)
	eq(e.tide.look(), &"warn")
	p.global_position.y = 1.0
	var hp := p.hp
	for _wait in 600:
		if not (is_instance_valid(e.tide) and not e.tide.is_queued_for_deletion()):
			break
		_tick(e)
	eq(p.hp, hp, "jumped")
	_free([p, e])


# --- The Wickgulper ---------------------------------------------------------------------------------------------

func test_the_cave_strikes_beside_it_in_every_kind_of_cave() -> void:
	for biome in DeepHazards.PAIR:
		check(GulperLair.STRIKES[biome] in DeepHazards.PAIR[biome], "the cave's own")
		for ph in [1, 2]:
			var p := _player(Vector3.ZERO)
			var e := _boss("Wickgulper", p, MODES[ph - 1]) as Wickgulper
			e.lair.calm()
			e.lair.biome = biome
			e.phase = ph
			for at in [Vector3.ZERO, Vector3(12.6, 0, 9.0), Vector3(-12.6, 0, 0)]:
				for down in [false, true]:
					e._idle(1.0)
					_quiet(e)
					_stand(e, p, at, 2.0)
					if down:
						e._topple()
					else:
						_open(e, Tuning.WG_STUCK)
					_judge(e, Tuning.WG_TOPPLE if down else Tuning.WG_STUCK, "Wickgulper, biome %s phase %d at %s, down %s" % [biome, ph, at, down])
			_free([p, e])


func test_two_of_the_caves_hazards_are_awake_and_then_all_four() -> void:
	var p := _player(Vector3(4, 0, 0))
	var e := _boss("Wickgulper", p, Enums.Mode.NORMAL) as Wickgulper
	_tick(e)
	eq(e.lair._stirred, 2)
	var n := e.lair.hazards.size()
	e._advance_phase()
	_tick(e)
	eq(e.lair._stirred, 4)
	check(e.lair.hazards.size() > n, "more of them in Dark Water")
	var before := e.struck
	_open(e, 0.8)
	for i in 20:
		_tick(e)
	eq(e.struck, before, "a shake of the head is too short for a strike")
	_free([p, e])


# --- The Zenith Sovereign ---------------------------------------------------------------------------------------

func test_her_rings_sweep_the_floor_through_every_lock_and_topple() -> void:
	for ph in [1, 2, 3]:
		var p := _player(Vector3(3, 0, 0))
		var e := _boss("Zenith Sovereign", p, MODES[ph % 2]) as ZenithSovereign
		e.phase = ph
		e.shattered = ph == 3
		for dark in [0, 3]:
			for i in 3:
				e.gem_dark[i] = i < dark
			for at in [Vector3.ZERO] + ([] if ph == 3 else [Vector3(18, 0, 12)]):
				for down in [false, true]:
					e._drop_hands()
					e._idle(1.0)
					_quiet(e)
					_stand(e, p, at, 2.0 + ph)
					e._drop_hands()
					if down:
						e._topple()
					else:
						e.chosen = 0 if dark == 0 else -1
						e.joined = -1
						e._enter_lock()
					_judge(e, Tuning.ZS_TOPPLE if down else Tuning.ZS_LOCK, "Sovereign phase %d at %s, %d gems broken, down %s" % [ph, at, dark, down])
		_free([p, e])


func test_a_hand_sweeps_over_you_unless_you_jump_and_holds_nothing_up() -> void:
	for jump in [false, true]:
		for ring in 3:
			var p := _player(Vector3(3, 0, 0))
			var e := _boss("Zenith Sovereign", p, Enums.Mode.NORMAL) as ZenithSovereign
			_tick(e)
			e._send_hand(ring)
			var m := e.hands[0]
			var warned := 0.0
			for _wait in 600:
				if not (m.beat == BossMove.Beat.TELL):
					break
				_tick(e)
				warned += DT
			near(warned, Tuning.ZS_HAND_TELL, 0.06)
			check(not e.moves.committed() and not m.hits(p.global_position), "it starts beside you")
			p.global_position.y = 1.0 if jump else 0.0
			for _wait in 600:
				if not (not m.is_done()):
					break
				_tick(e)
			eq(m.hit_any, not jump, "%s ring, jumped %s" % [ZenithSovereign.RING_NAMES[ring], jump])
			_free([p, e])


## Step 687: the test above hangs in the air; this one jumps. Pressed 0.12 s before the bar comes, let go early (0.35 s), 2.4 m from her: where you stand to hit her.
func test_a_short_real_jump_beside_her_clears_a_hand() -> void:
	const STEP := 1.0 / 60.0
	for ring in 3:
		var p := _player(Vector3(2.4, 0, 0))
		var e := _boss("Zenith Sovereign", p, Enums.Mode.NORMAL) as ZenithSovereign
		_tick(e)
		e._send_hand(ring)
		var m := e.hands[0]
		var s: Dictionary = m.shots[0]
		var half := asin((s.w * 0.5 + p.telegraph_margin()) / 2.4)
		var comes: float = s.tell + (Tuning.ZS_HAND_LEAD - half) / absf(s.rate)
		var v := 0.0
		var y := 0.0
		var up := -1.0
		for _wait in 900:
			if m.is_done():
				break
			if up < 0.0 and m._clock >= comes - 0.12:
				up = 0.0
				v = Tuning.JUMP_SPEED
			if up >= 0.0:
				up += STEP
				if up >= 0.35 and up - STEP < 0.35 and v > 0.0:
					v *= Tuning.JUMP_CUT
				v -= PlayerController.GRAVITY * STEP * (Tuning.APEX_GRAVITY_MULT if absf(v) < Tuning.APEX_SPEED else (Tuning.FALL_GRAVITY_MULT if v < 0.0 else 1.0))
				y = maxf(y + v * STEP, 0.0)
			p.global_position.y = y
			e._physics_process(STEP)
		check(up > 0.0 and not m.hit_any, "%s ring: a jump clears it" % ZenithSovereign.RING_NAMES[ring])
		_free([p, e])


# --- Bellwether ---------------------------------------------------------------------------------------------------

func test_the_rot_crawls_after_the_ram_and_a_walk_outpaces_it() -> void:
	var p := _player(Vector3(0, 0, 6))
	var e := _boss("Bellwether", p, Enums.Mode.HARD) as Bellwether
	e.set_arena(Vector3.ZERO, Vector2(15, 15))
	for _wait in 600:
		if not (e.creeps.is_empty() or e.creeps[0].mark > 0.0):
			break
		_tick(e)
	eq(e.creeps.size(), 1, "one in phase 1")
	var c := e.creeps[0]
	for k in 60:
		var was: Vector3 = c.at
		e.global_position = Vector3(8, 0, 0)
		_tick(e)
		check(c.at.distance_to(was) <= 4.0 * DT, "at a walk's pace")
	check(c.at.distance_to(Vector3(8, 0, 0)) < 6.0, "after the ram (%s)" % c.at)
	e._enter(Knellborn.Stage.ROAR, 1.0)
	_tick(e)
	eq(e.creeps.size(), 0, "away while it roars")
	_free([p, e])
