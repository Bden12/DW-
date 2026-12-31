extends TestCase
## Step 663 (GDD 18 "The boss arena standard"; tests/arena_standard.gd): a boss's room is awake from phase 1 and stays awake while the boss is open.

const HALF := Vector2(15, 15)
## The middle, off it, by a wall, in a corner: as near a wall as a Knellborn stands.
const SPOTS := [Vector3.ZERO, Vector3(-6, 0, 0), Vector3(5, 0, -4), Vector3(0, 0, 12.6), Vector3(-6, 0, -12.6), Vector3(12.6, 0, 12.6)]
const MODES := [Enums.Mode.HARD, Enums.Mode.NIGHTMARE]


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


func _boss(kind: String, target: Combatant, mode: int) -> Knellborn:
	var e: Knellborn = SliceContent.make_enemy(kind)
	e.setup(kind, 80, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3.ZERO
	e.set_arena(Vector3.ZERO, HALF)
	e.target = target
	e._retarget = 1.0e6
	e._attack_timer = 1.0e6
	return e


func _free(list: Array) -> void:
	for n in list:
		if n is Knellborn:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is GPUParticles3D or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


## The rebuilt ones this file can drive. A boss with a brain of its own is measured in its step's test (the Astrarch: test_step666.gd; the Lode Warden: test_step667.gd).
## (Specimen Zero is no Knellborn: test_zero_room.gd asks it the same.)
func _knellborn() -> Array:
	return ArenaStandard.REBUILT.filter(func(k): return own(SliceContent.make_enemy(k)) is Knellborn)


## Leaves it open for `seconds`, as the end of one of its own moves does.
func _open(e: Knellborn, seconds: float) -> void:
	var m := PatternMove.new("test")
	m.opening = seconds
	e.moves.start(m, e, e.target, 1.0, true)
	e._cur = m
	e._enter(Knellborn.Stage.MOVE, 0.0)
	for i in 40:
		if e.is_open():
			return
		e._physics_process(0.05)


func test_every_boss_is_on_one_list() -> void:
	for kind in SliceContent.BOSSES:
		var n := int(ArenaStandard.NOT_YET.has(kind)) + int(kind in ArenaStandard.BY_REVIEW) + int(kind in ArenaStandard.REBUILT)
		check(n == 1 or not SliceContent.BOSSES[kind].get("boss", "") in ["boss", "mini"], "%s is on %d lists of the arena standard" % [kind, n])
	for kind in ArenaStandard.NOT_YET.keys() + ArenaStandard.BY_REVIEW + ArenaStandard.REBUILT:
		check(SliceContent.BOSSES.has(kind), "%s is a boss" % kind)


func test_the_room_is_awake_from_phase_one_without_a_cast() -> void:
	for kind in _knellborn():
		for mode in MODES:
			var p := _player(Vector3(0, 0, 5))
			var e := _boss(kind, p, mode)
			var t := ArenaStandard.wakes(e)
			check(t <= 10.0, "%s: its room does something within 10 s (%.1f)" % [kind, t])
			eq(e.uses.size(), 0, "%s: and it cast nothing" % kind)
			_free([p, e])


## An ordinary run takes one moment of the room's cycle for each spot, the wide run (TEST_SWEEP=1) all three.
func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	for kind in _knellborn():
		for ph in [1, 2, 3]:
			var p := _player(Vector3.ZERO)
			var e := _boss(kind, p, MODES[ph % 2])
			e._physics_process(0.05)
			e.phase = ph
			e._phase_began()
			for i in SPOTS.size():
				for w in seeds(1, 3):
					for down in [false, true]:
						var wait: float = [0.0, 1.1, 2.3][(i + w) % 3]
						_stand(e, p, SPOTS[i], 4.0 + wait)
						if down:
							e._topple()
						else:
							_open(e, 2.6)
						var got := ArenaStandard.opening(e, Tuning.KB_TOPPLE if down else 2.6)
						var where := "%s phase %d at %s after %.1f s, %s" % [kind, ph, SPOTS[i], wait, "toppled" if down else "open"]
						check(got.was_open, "%s: open throughout" % where)
						check(got.events >= 1, "%s: something reaches its side" % where)
						check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
			_free([p, e])


## Nothing going on for `seconds`, it at `at` and you beside it.
func _stand(e: Knellborn, p: Combatant, at: Vector3, seconds: float) -> void:
	e.moves.cancel_all()
	e._idle(1.0)
	e._attack_timer = 1.0e6
	p.hp = p.max_hp   # a live plate takes a share of it, and without a target the boss stands still
	p.global_position = at + Vector3(0, 0, -3.4 if at.z > 0.0 else 3.4)
	for k in roundi(seconds / 0.05):
		e.global_position = at
		e._physics_process(0.05)
	e.global_position = at
