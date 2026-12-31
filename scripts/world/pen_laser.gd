class_name PenLaser
extends LaserHazard
## One line of Patient Nine's pen (step 664; PenLasers): a tall gate beam that fires once when told, between two emitters that slide along the wall rails
## to where it will be. The look, the hit, the damage and the sounds are LaserHazard's.

const SLIDE := 0.35              # s the emitters take to get there, inside the warning
const HEAD := Vector3(0.45, 0.4, 0.45)

var down := true                 # runs north to south, placed along x; else west to east, placed along z
var at := 0.0                    # where on its rail, from the room's middle
var _mid := Vector3.ZERO
var _half := Vector2.ONE
var _from := 0.0
var _firing := false


func setup(p_down: bool, mid: Vector3, p_half: Vector2, park: float) -> void:
	kind = Kind.GATE
	down = p_down
	_mid = mid
	_half = p_half
	heading = PI * 0.5 if down else 0.0
	length = (p_half.y if down else p_half.x) * 2.0
	at = park * (p_half.x if down else p_half.y)
	_from = at
	_place()


func _place() -> void:
	position = _mid + (Vector3(at, 0, -_half.y) if down else Vector3(-_half.x, 0, at))


func fire(to: float) -> void:
	_from = at
	at = to
	_t = 0.0
	_firing = true
	_hit_cd.clear()
	_place()


func rest() -> void:
	_firing = false
	_beams.clear()


func run(delta: float) -> void:
	if _firing:
		advance(delta)
		if look() == &"idle":
			rest()


func _physics_process(_delta: float) -> void:
	pass   # PenLasers runs it, at the room's pace


func look() -> StringName:
	if not _firing:
		return &"idle"
	if _t < Tuning.PN_LINE_WARN:
		return &"warn"
	return &"live" if _t < Tuning.PN_LINE_WARN + Tuning.PN_LINE_LIVE else &"idle"


func tell() -> Dictionary:
	if look() != &"warn":
		return {"fill": 1.0, "left": 0.0}
	return {"fill": _t / Tuning.PN_LINE_WARN, "left": Tuning.PN_LINE_WARN - _t}


func pose_at(t: float) -> Dictionary:
	var o := _origin()
	return {"beams": [{"a": o, "b": o + Vector2.from_angle(heading) * length}],
		"live": _firing and t >= Tuning.PN_LINE_WARN and t < Tuning.PN_LINE_WARN + Tuning.PN_LINE_LIVE}


## Two heads up on the rails instead of posts on the floor, so a line can stop level with a doorway.
func _build_posts() -> void:
	for k in 2:
		_post(Vector3(0, PenLasers.RAIL_Y - 0.2, 0), HEAD)


func _animate(delta: float) -> void:
	super(delta)
	var back := (_from - at) * (1.0 - smoothstep(0.0, SLIDE, _t if _firing else SLIDE))
	for k in _rails.size():
		var along := 0.2 if k == 0 else length - 0.2
		var y: float = _rails[k].position.y
		_rails[k].position = Vector3(back, y, along) if down else Vector3(along, y, back)
