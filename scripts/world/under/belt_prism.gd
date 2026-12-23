class_name BeltPrism
extends Interactable
## A prism of the Proving Belts (step 438), standing on a moving belt. A blow or a hand turns it a quarter; the belt's brake stops it.

var hall: ProvingBelts
var index := 0
var _top: Node3D
var _tw: Tween
var _goal := 0.0


func _ready() -> void:
	talk_range = 1.7
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	BellKit.part(self, StrikeKit.drum(0.72, 0.62, 0.34, 8), StrikeKit.iron(), Vector3(0, 0.2, 0))
	BellKit.ring(self, 0.6, 0.05, StrikeKit.brass(), Vector3(0, 0.38, 0))
	_top = Node3D.new()
	_goal = -hall.facing[index] * PI * 0.5
	_top.rotation.y = _goal
	add_child(_top)
	var glass := EnvMaterials.flat(Color(0.5, 0.75, 0.85), Color(0.5, 0.85, 1.0), 0.55, 0.12)
	BellKit.part(_top, StrikeKit.drum(0.46, 0.46, 0.9, 3), glass, Vector3(0, 0.84, 0))
	for y in [0.4, 1.3]:
		BellKit.part(_top, StrikeKit.drum(0.52, 0.52, 0.07, 3), StrikeKit.brass(), Vector3(0, y, 0))
	# The way it throws the light, as an arrow on top.
	BellKit.box(_top, Vector3(0.14, 0.09, 0.9), StrikeKit.live(), Vector3(0, 1.4, -0.35))
	for s in [-1.0, 1.0]:
		BellKit.box(_top, Vector3(0.14, 0.09, 0.5), StrikeKit.live(), Vector3(s * 0.15, 1.4, -0.68), Vector3(0, s * 0.75, 0))


func prompt() -> String:
	return "turn the prism"


func interact(p: PlayerController) -> void:
	turn()
	used.emit(p)


func turn() -> void:
	if not enabled:
		return
	hall.turn(index)
	_goal -= PI * 0.5
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if is_inside_tree():
		_tw = _top.create_tween()
		_tw.tween_property(_top, "rotation:y", _goal, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("valve_turn", global_position, -5.0, 1.3)


# --- Struck by anything (ShotBreak, PlayerController._hit_breakables) ----------------------------------------------------

func surface_distance(p: Vector3) -> float:
	return maxf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - 0.6, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var c := global_position
	var q := Geometry3D.get_closest_point_to_segment(Vector3(c.x, from.y, c.z), from, to)
	return Vector2(q.x - c.x, q.z - c.z).length() <= 0.6 + pad and q.y < 2.0


func break_note() -> String:
	return "turned"


func strike() -> bool:
	turn()
	return enabled
