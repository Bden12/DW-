class_name Sluiceguard
extends Enemy
## Mini-boss of the Drowned Spire (GDD 08/09): an armored gate-keeper. Walks you down and
## swings like a melee enemy, and rotates through three telegraphed specials:
##   Shield Charge — a long line toward you, then it barrels down it (a real run, it collides)
##   Floodgate     — a wide circle around itself (get out of melee range)
##   Sluice Jets   — four jets in a cross (or an X) from its body
## It drops the Spire Key.

const MOVES := ["charge", "floodgate", "jets"]

var _move_index: int = 0
var _jets_diagonal: bool = false


func _special_range() -> float:
	return 14.0


func _start_special() -> void:
	_state = State.SPECIAL
	_special_cd = rng.randf_range(4.0, 6.0) * windup_mult
	var move: String = MOVES[_move_index % MOVES.size()]
	_move_index += 1
	match move:
		"charge":
			# Shield up (the tell), then it barrels down the line: anyone in its way is hit once.
			var dir := target.global_position - global_position
			dir.y = 0.0
			dir = dir.normalized()
			var length := minf(global_position.distance_to(target.global_position) + 5.0, 16.0)
			var tell := 1.0 * windup_mult
			AttackTelegraph.line(get_parent(), global_position, dir, length, 2.6, tell)
			animate("sg_shield", tell)
			face(dir, 1.0, 1000.0)
			_timer = tell
			_queued = func():
				_begin_travel(dir, length - 1.0, float(profile.charge_speed), "sg_charge", 1.6,
					func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8,
						pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND)), false),
					State.RECOVER, 0.5 * windup_mult)
		"floodgate":
			animate("special", 1.3 * windup_mult / CreatureModel.CONTACT["special"])
			_timer = 1.6 * windup_mult
			var t := AttackTelegraph.circle(get_parent(), global_position, 5.5, 1.3 * windup_mult)
			t.landed.connect(_floodgate_landed)
		"jets":
			animate("sg_brace", 1.1 * windup_mult)
			_timer = 1.3 * windup_mult
			var base := PI / 4.0 if _jets_diagonal else 0.0
			_jets_diagonal = not _jets_diagonal
			for i in 4:
				var a := base + i * PI / 2.0
				var dir := Vector3(sin(a), 0, cos(a))
				var start := global_position
				var t := AttackTelegraph.line(get_parent(), start, dir, 15.0, 2.2, 1.1 * windup_mult)
				t.landed.connect(func(_c, l): _jet_landed(start, dir, l))


func _floodgate_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 2.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)


func _jet_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, 2.2, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(30.0, stats.strength * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)
