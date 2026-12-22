class_name MoonCopy
extends Enemy
## One of the Lunarch's two moon copies (Mirror Phase, R4-18): a puppet of the boss. It hits (a red lane, then a
## dash, once) but takes no damage, pays nothing, and has no shadow on the floor: the real one casts it. The boss
## drives it every physics step (its own brain is off); it goes when Mirror Phase ends.

const TELL := 0.9
const DASH := 0.45
const LANE_W := 2.4
const LANE_MAX := 11.0

enum Beat { IDLE, TELL, DASH }

var boss: Node
var beat: Beat = Beat.IDLE
var strikes := 0
var sparks := 0
var _from := Vector3.ZERO
var _dir := Vector3.FORWARD
var _len := 0.0
var _t := 0.0
var _hit := false
var _look := Vector3.FORWARD
var _decal: Node
var hover := 3.0


func receive(_result: Dictionary, _from_node: Node = null) -> void:
	if is_dead():
		return
	sparks += 1
	if is_inside_tree():
		popup_text("Only a copy", Color(0.75, 0.85, 1.0))


func stun(_seconds: float, _say: String = "Stunned!") -> void:
	pass


func apply_status(_kind: Enums.Status, _hit_damage: float = 0.0, _add_stack: bool = true, _seconds: float = -1.0) -> String:
	return ""


## The lane starts: red on the floor toward `at`, then a dash down it.
func begin_strike(at: Vector3) -> void:
	_from = Vector3(global_position.x, 0.0, global_position.z)
	var d := Vector3(at.x, 0.0, at.z) - _from
	_dir = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	_len = clampf(d.length() + 2.0, 6.0, LANE_MAX)
	beat = Beat.TELL
	_t = 0.0
	_hit = false
	strikes += 1
	if is_inside_tree():
		_decal = AttackTelegraph.line(get_parent(), _from, _dir, _len, LANE_W, TELL + DASH)
		_look = _dir
		animate("td_pulse", TELL)
		Sfx.play("moth_hum", global_position + Vector3(0, 2, 0), 0.0, 1.2)


## Between strikes it watches you, as the real one does.
func look_to(at: Vector3, delta: float) -> void:
	var d := at - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, 1.6)


func is_striking() -> bool:
	return beat != Beat.IDLE


## Where the dash has reached (for the hit test and the tests).
func lane_end() -> Vector3:
	return _from + _dir * _len


func tick(delta: float) -> void:
	if body_mesh:
		body_mesh.position.y = hover
	match beat:
		Beat.TELL:
			_t += delta
			if is_inside_tree():
				face(_look, delta, 9.0)   # it swings round onto its lane while the lane fills
			if _t >= TELL:
				beat = Beat.DASH
				_t = 0.0
				animate("td_spit", DASH + 0.25)
				if is_inside_tree():
					Sfx.play("whoosh_heavy", global_position + Vector3(0, 1, 0), 1.0, 1.2)
		Beat.DASH:
			_t += delta
			var k := clampf(_t / DASH, 0.0, 1.0)
			var at: Vector3 = boss.clamp_to_isles(_from + _dir * _len * k) if boss and boss.has_method("clamp_to_isles") else _from + _dir * _len * k
			global_position = Vector3(at.x, global_position.y, at.z)
			if not _hit and boss and boss.has_method("copy_hit"):
				for p in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
					if p is Combatant and not p.is_dead() and AttackTelegraph.point_in_line(
							p.global_position, _from, _dir, _from.distance_to(Vector3(global_position.x, 0, global_position.z)),
							LANE_W, p.telegraph_margin()):
						_hit = true
						boss.copy_hit(p)
			if k >= 1.0:
				beat = Beat.IDLE
				if is_instance_valid(_decal):
					_decal.queue_free()


func vanish() -> void:
	if is_instance_valid(_decal):
		_decal.queue_free()
	if is_inside_tree() and get_parent() != null:   # it breaks up into moonlight
		ImpactFx.burst(get_parent(), global_position + Vector3(0, hover, 0), Vector3.UP, Color(0.8, 0.85, 1.0), 12)
		Sfx.play("moon_gone", global_position + Vector3(0, 2, 0), -6.0, 1.4)
	queue_free()


## Seen through the Sunlens' light: the copies show for what they are.
func ghost(on: bool) -> void:
	if model == null:
		return
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as GeometryInstance3D).transparency = 0.65 if on else 0.0
