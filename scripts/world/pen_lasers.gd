class_name PenLasers
extends Node3D
## Patient Nine's pen (step 664, playtest 6 row B1; GDD 18 "The boss arena standard"): emitters ride a rail along the top of the four walls, stop level
## with you and fire a line wall to wall, on the room's own clock. The Crucible builds the rig (`PatientNine.build_room`); the boss runs it with `run()`,
## at the room's pace, and calls single lines with `call_line()`. Each volley has one line through where you stood; the others keep APART from it, so
## one step always clears. `stage` (0-3) says how many: VOLLEYS. The numbers are Tuning.PN_LINE_*.

signal hurt(line: PenLaser, player: PlayerController, amount: float)

const TAG := &"pn_lasers"
const PER_AXIS := 3
const RAIL_Y := 2.2
const EDGE := 0.9                # a line keeps this far off the walls it runs along
## Lines a volley: [the way of the one through you, the way across it].
const VOLLEYS := [[1, 0], [2, 0], [1, 1], [2, 1]]

var center := Vector3.ZERO
var half := Vector2(15, 12.5)
var mode: Enums.Mode = Enums.Mode.NORMAL
var lines: Array[PenLaser] = []  # the first PER_AXIS run north to south (they move along x), the rest west to east
var volleys := 0                 # tests and the bot
var _next := Tuning.PN_LINE_FIRST
var _down := true                # the next volley's own line runs north to south


static func build(parent: Node, at: Vector3, p_half: Vector2, p_mode: Enums.Mode) -> PenLasers:
	var r := PenLasers.new()
	r.center = Vector3(at.x, 0, at.z)
	r.half = p_half
	r.mode = p_mode
	r.add_to_group(TAG)
	parent.add_child(r)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.26, 0.3, 0.32)
	steel.metallic = 0.6
	steel.roughness = 0.5
	for s in [-1.0, 1.0]:
		r._rail(Vector3(s * (p_half.x - 0.12), RAIL_Y, 0), Vector3(0.16, 0.12, p_half.y * 2.0), steel)
		r._rail(Vector3(0, RAIL_Y, s * (p_half.y - 0.12)), Vector3(p_half.x * 2.0, 0.12, 0.16), steel)
	for i in PER_AXIS * 2:
		var l := PenLaser.new()
		l.mode = p_mode
		l.setup(i < PER_AXIS, r.center, p_half, (float(i % PER_AXIS) - 1.0) * 0.5)
		r.add_child(l)
		r.lines.append(l)
		l.hurt.connect(func(p, amount): r.hurt.emit(l, p, amount))
	return r


func _rail(at: Vector3, box: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = box
	m.mesh = b
	m.material_override = mat
	m.position = center + at
	add_child(m)


## One step of the room: `aim` is where you stand, `busy` holds the next volley back (never one already warned).
func run(delta: float, stage: int, aim: Vector3, busy := false) -> void:
	for l in lines:
		l.run(delta)
	_next -= delta
	if _next <= 0.0 and not busy:
		_volley(clampi(stage, 0, VOLLEYS.size() - 1), aim)


func _volley(stage: int, aim: Vector3) -> void:
	volleys += 1
	var n: Array = VOLLEYS[stage]
	for k in n[0]:
		_fire(_down, _beside(aim, _down, k))
	for k in n[1]:
		_fire(not _down, _beside(aim, not _down, k + 1))
	_down = not _down
	_next = Tuning.PN_LINE_WARN + Tuning.PN_LINE_LIVE + float(Tuning.PN_LINE_REST[stage]) * float(Tuning.PN_LINE_REST_MODE[mode])


## `k` = 0 the line through `aim`, 1 the one beside it, toward the room's middle.
func _beside(aim: Vector3, down: bool, k: int) -> float:
	var at := aim.x - center.x if down else aim.z - center.z
	return at - (signf(at) if at != 0.0 else 1.0) * Tuning.PN_LINE_APART * k


func _fire(down: bool, at: float) -> void:
	var lim := (half.x if down else half.y) - EDGE
	for l in lines:
		if l.down == down and l.look() == &"idle":
			l.fire(clampf(at, -lim, lim))
			return


## One line through `through`, run so that it passes nearest `aim`; whatever was still only a warning gives way to it, so no two lines cross him.
func call_line(through: Vector3, aim: Vector3) -> void:
	var off := aim - through
	call_way(through, absf(off.x) <= absf(off.z))


func call_way(through: Vector3, down: bool) -> void:
	for l in lines:
		if l.look() == &"warn":
			l.rest()
	_fire(down, through.x - center.x if down else through.z - center.z)
	_next = Tuning.PN_LINE_WARN + Tuning.PN_LINE_LIVE + float(Tuning.PN_LINE_REST[0]) * 0.5


## Is a live line crossing the circle `r` round `at`?
func crosses(at: Vector3, r: float) -> bool:
	return lines.any(func(l: PenLaser) -> bool:
		return l.look() == &"live" and absf((at.x - center.x if l.down else at.z - center.z) - l.at) <= r)


## Dark, and its clock back at the start: the fight is over, or a new try begins.
func rest() -> void:
	for l in lines:
		l.rest()
	_next = Tuning.PN_LINE_FIRST
	_down = true
