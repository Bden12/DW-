class_name ContainmentLine
extends LaserHazard
## Specimen Zero's room (step 665; GDD 18 "The boss arena standard"): the reactor's containment beam. One low line, wall to wall, that swings to and
## fro over wherever it stands, so you hit it from one side, hop the line as it comes through, and hit from the other. The boss drives it (`advance`,
## at the room's pace), so it slows in a topple and never runs on its own. Lit anew it warns SWEEP_WARN s beside him, then travels toward him.

## 0: the line runs north-south and travels east-west. 1: the other way round.
var axis := 0
var span := Vector2(17.5, 15.0)   # the arena's half-size (x, z)
var over := Vector3.ZERO          # what it swings over (world)
var swing := 8.0
var line_speed := 4.0
var at := 0.0                     # where it is along its travel (world x, or z)
var way := 1.0
var lights := 0

const WALL := 0.6                 # it turns back this far from a wall


static func make_line(p_center: Vector3, p_span: Vector2, p_mode: Enums.Mode, p_overload: int = 0) -> ContainmentLine:
	var h := ContainmentLine.new()
	h.kind = Kind.SCAN
	h.mode = p_mode
	h.overload = p_overload
	h.position = Vector3(p_center.x, 0, p_center.z)
	h.span = p_span
	h.size = p_span * 2.0
	h.active = false
	h.tag = &"sz_line"
	h.ready.connect(h.set_physics_process.bind(false))
	return h


func _along_travel(p: Vector3) -> float:
	return p.x if axis == 0 else p.z


func _bounds() -> Vector2:
	var mid := _along_travel(position)
	var reach := (span.x if axis == 0 else span.y) - WALL
	var c := _along_travel(over)
	return Vector2(maxf(c - swing, mid - reach), minf(c + swing, mid + reach))


## Lights it (again) `from` m to one side of `p`: the side away from `you`, unless a wall is in the way.
func light(p: Vector3, you: Vector3, from: float, p_axis: int) -> void:
	axis = p_axis
	over = p
	var b := _bounds()
	var c := _along_travel(p)
	var side := -1.0 if _along_travel(you) >= c else 1.0
	if c + side * from < b.x or c + side * from > b.y:
		side = -side
	at = c + side * from
	way = -side
	lights += 1
	set_active(false)
	set_active(true)


## Its place and heading `dt` s of travel from now.
func _walk(dt: float) -> Vector2:
	var b := _bounds()
	var w := way
	if at < b.x:
		w = 1.0
	elif at > b.y:
		w = -1.0
	var x := at + w * line_speed * dt
	if w > 0.0 and x > b.y:
		return Vector2(maxf(2.0 * b.y - x, b.x), -1.0)
	if w < 0.0 and x < b.x:
		return Vector2(minf(2.0 * b.x - x, b.y), 1.0)
	return Vector2(x, w)


func look() -> StringName:
	if not active:
		return &"off"
	return &"warn" if _t < SWEEP_WARN else &"live"


func tell() -> Dictionary:
	if look() == &"warn":
		return {"fill": _t / SWEEP_WARN, "left": SWEEP_WARN - _t}
	return {"fill": 1.0 if active else 0.0, "left": 0.0 if active else 99.0}


func pose_at(t: float) -> Dictionary:
	var x := _walk(maxf(maxf(t, SWEEP_WARN) - maxf(_t, SWEEP_WARN), 0.0)).x
	var o := position
	var beam := {"a": Vector2(x, o.z - span.y), "b": Vector2(x, o.z + span.y)} if axis == 0 \
		else {"a": Vector2(o.x - span.x, x), "b": Vector2(o.x + span.x, x)}
	return {"beams": [beam], "live": active and t >= SWEEP_WARN}


func advance(delta: float, players = null) -> void:
	if not active:
		return
	var step := _walk(maxf(_t + delta, SWEEP_WARN) - maxf(_t, SWEEP_WARN))
	at = step.x
	way = step.y
	super.advance(delta, players)


# --- Look: LaserHazard's, with two emitters that ride the walls at the line's ends ---------------------------

func _build_posts() -> void:
	for i in 2:
		_post(Vector3.ZERO, Vector3(0.5, 0.75, 0.5))


func _animate(delta: float) -> void:
	super._animate(delta)
	if _rails.size() < 2:
		return
	var ends: Array = pose_at(_t)["beams"][0].values()
	for i in 2:
		_rails[i].visible = active
		_rails[i].position = Vector3(ends[i].x - position.x, 0.375, ends[i].y - position.z)
