class_name Sluiceguard
extends Enemy
## Mini-boss of the Drowned Spire (GDD 08/09): an armored gate-keeper. Walks you down and
## swings like a melee enemy, and rotates through three telegraphed specials:
##   Shield Charge — a long line toward you, then it barrels down it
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
	animate("special")
	_special_cd = rng.randf_range(4.0, 6.0) * windup_mult
	var move: String = MOVES[_move_index % MOVES.size()]
	_move_index += 1
	match move:
		"charge":
			var dir := target.global_position - global_position
			dir.y = 0.0
			var length := minf(dir.length() + 5.0, 16.0)
			var start := global_position
			_timer = 1.3 * windup_mult
			var t := AttackTelegraph.line(get_parent(), start, dir, length, 2.6, 1.0 * windup_mult)
			t.landed.connect(func(_c, l): _charge_landed(start, dir, l))
		"floodgate":
			_timer = 1.6 * windup_mult
			var t := AttackTelegraph.circle(get_parent(), global_position, 5.5, 1.3 * windup_mult)
			t.landed.connect(_floodgate_landed)
		"jets":
			_timer = 1.3 * windup_mult
			var base := PI / 4.0 if _jets_diagonal else 0.0
			_jets_diagonal = not _jets_diagonal
			for i in 4:
				var a := base + i * PI / 2.0
				var dir := Vector3(sin(a), 0, cos(a))
				var start := global_position
				var t := AttackTelegraph.line(get_parent(), start, dir, 15.0, 2.2, 1.1 * windup_mult)
				t.landed.connect(func(_c, l): _jet_landed(start, dir, l))


func _charge_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	var d := Vector3(dir.x, 0, dir.z).normalized()
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, d, length, 2.6, 0.3)):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.GROUND)), false)
	var end := start + d * (length - 1.0)
	global_position = Vector3(end.x, global_position.y, end.z)


func _floodgate_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, 0.3)):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 2.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)


func _jet_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, 2.2, 0.3)):
		_deal(pc, DamageCalc.spell(30.0, stats.strength * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)
