extends TestCase
## Step 604: the Spire Leviathan after the combat review (GDD 18). The crown is dark until the Storm, no phase ends before it has
## lunged, no move starts before the last one's first blow has landed, the sweep can be walked out of, the pups' warning never shortens.

const FAR := Vector3(-1250, 0, -1250)
const S := SpireLeviathan.Stage
const DT := 0.05


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _boss(target: Combatant, mode: Enums.Mode = Enums.Mode.NORMAL) -> SpireLeviathan:
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21, mode)
	_root().add_child(e)
	e.global_position = FAR
	e.target = target
	e._physics_process(DT)
	return e


func _free(list: Array) -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is SerpentBody or n is SerpentBody.Splash or n is SpoutPup or n is WaterTornado \
				or n is WaterBeam:
			list.append(n)
	for n in list:
		if is_instance_valid(n):
			n.free()


func _hit(e: Combatant, amount: float) -> void:
	e.receive({"damage": amount, "crit": false, "blocked": false})


func _crown_dark(e: SpireLeviathan) -> bool:
	for n in e.model.find_children("*crown*", "MeshInstance3D", true, false):
		return (n as MeshInstance3D).material_override != null
	return not e.crown_lit   # no imported art: nothing to look at


func test_the_crown_waits_for_the_storm() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._come_out()
	e.break_max = 1e9
	check(not e.crown_lit and _crown_dark(e), "dark in the Tide")
	e._enter(S.STRANDED, 3.0)
	_hit(e, e.crown_max)
	eq(e.crown_hp, e.crown_max, "a Tide opening doesn't touch it")
	# The phase turns in the middle of an opening: still dark until it comes up and roars.
	e.hp = e.max_hp * 0.6
	e._check_phase()
	eq(e.phase, 2)
	_hit(e, e.crown_max)
	check(not e.crown_broken and _crown_dark(e), "the rest of that opening doesn't either")
	e._come_out()
	eq(e.stage, S.ROAR)
	check(e.crown_lit and not _crown_dark(e), "the Storm's roar lights it")
	e.hp = e.max_hp * 0.6   # clear of the hold at the Storm's end
	e._enter(S.STRANDED, 3.0)
	_hit(e, e.crown_max * 1.01)
	check(e.crown_broken, "and now an opening breaks it")
	_free([e, pc])


func test_a_roused_boss_starts_with_it_lit() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	e.twist = &"phase2"
	_root().add_child(e)
	e.global_position = FAR
	e.target = pc
	e._physics_process(DT)
	check(e.phase == 2 and e.crown_lit, "lit from the start")
	_free([e, pc])


## A build that could kill it in one blow, hitting every tick: every phase is still seen and holds a whole lunge.
func test_no_build_skips_a_phase_or_the_lunge() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		var pc := _player(FAR + Vector3(0, 0.1, 9))
		var e := _boss(pc, mode)
		var strands := {1: 0, 2: 0, 3: 0}
		var was: int = e.stage
		var t := 0.0
		while not e.is_dead() and t < 240.0:
			_hit(e, e.max_hp)
			if e.is_dead():
				break
			e._physics_process(DT)
			t += DT
			if e.stage == S.STRANDED and was != S.STRANDED and e._lunges_left <= 0:
				strands[e.phase] += 1
			was = e.stage
		check(e.is_dead(), "it still dies (mode %d, %.0f s)" % [mode, t])
		check(t < 90.0, "and the hold is no wall (%.0f s)" % t)
		for p in strands:
			check(strands[p] >= 1, "mode %d: it lunged in phase %d (%s)" % [mode, p, strands])
		_free([e, pc])


func test_no_chained_topples_and_a_held_topple_is_short() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._come_out()
	_hit(e, e.break_max)
	eq(e.stage, S.TOPPLED)
	_hit(e, e.max_hp)
	check(e.pressure.holding(), "it holds at the end of the Tide")
	var hp := e.hp
	_hit(e, 100.0)
	eq(e.hp, hp, "and takes nothing")
	e._physics_process(DT)
	check(e._stage_t <= SpireLeviathan.HELD_RISE, "so it gets up instead of lying there")
	e._come_out()
	e.stun(1.0)
	eq(e.break_gauge, 0.0, "the gauge stays empty until it has moved twice")
	e._count_move(false)
	e._count_move(true)
	e.stun(1.0)
	check(e.break_gauge > 0.0, "then it fills again")
	_free([e, pc])


func test_no_move_starts_before_the_last_one_lands() -> void:
	for mode in Enums.Mode.values():
		for phase in [1, 2, 3]:
			for dist in [2.0, 5.0, 12.0]:
				var pc := _player(FAR + Vector3(0, 0.1, 9))
				var e := _boss(pc, mode)
				e.phase = phase
				e._come_out()
				e.hard_move_time()   # builds the extra move, so it takes its turns below
				e._lightning_cd = 999.0
				pc.global_position = e.global_position + Vector3(0, 0.1, dist)
				for i in 8:
					e._string_left = 3
					e._blow_t = 0.0
					e._tail_t = 0.0
					var k: int = e._move_index
					e._next_move()
					if e._move_index == k:
						continue   # the extra attack: its own length already
					check(e._attack_timer >= e._blow_t + SpireLeviathan.BLOW_SETTLE - 0.001,
						"mode %d phase %d: next at %.2f, lands at %.2f" % [mode, phase, e._attack_timer, e._blow_t])
				_free([e, pc])


func test_the_extra_attack_waits_for_the_last_piece() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc, Enums.Mode.NIGHTMARE)
	e._come_out()
	e.hard_move_time()   # the first turn is an ordinary one, so the next is due
	check(e.hard_move_due(), "due")
	e._string_left = 3
	e._tail_t = 1.0
	e._next_move()
	eq(e.hard.uses, 0, "not while a move is still landing")
	near(e._attack_timer, 1.0 + SpireLeviathan.BLOW_SETTLE, 0.001)
	e._tail_t = 0.0
	e._next_move()
	eq(e.hard.uses, 1, "then it comes")
	_free([e, pc])


## The sweep from right at its mouth: out to the side at a plain run, 0.3 s to notice.
func test_the_sweep_can_be_walked_out_of() -> void:
	var from := SpireLeviathan.HEAD_OUT + 2.0
	var half := deg_to_rad(SpireLeviathan.SWEEP_ANGLE * 0.5)
	var out := minf(from * sin(half), SpireLeviathan.SWEEP_RADIUS - from) + 0.3
	check(out / PlayerController.BASE_MOVE_SPEED + 0.3 <= SpireLeviathan.SWEEP_TELL - 0.1, "%.2f m to go" % out)


func test_pups_warn_as_long_on_every_mode() -> void:
	eq(SpireLeviathan.PUP_REST.size(), Enums.Mode.size())
	for mode in Enums.Mode.values():
		var pc := _player(FAR + Vector3(0, 0.1, 9))
		var e := _boss(pc, mode)
		e.hp = e.max_hp * 0.79
		e._check_pups()
		eq(e.pups.size(), 1)
		var pup: SpoutPup = e.pups[0]
		eq(pup.windup_mult, 1.0, "mode %d: the warning is whole" % mode)
		eq(pup.rest_mult, SpireLeviathan.PUP_REST[mode], "its rest shrinks")
		var volley := SpoutPup.BURST_GAP + SpoutPup.BLAST_TELL
		check(SpoutPup.GAP[1] * pup.rest_mult > volley, "a volley ends before the next")
		_free([e, pc])
