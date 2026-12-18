class_name SentryLine
extends Node3D
## Step 221 (plan row R3-05, GDD 14): the Sentry's laser sight line. A thin red beam with a white core
## from the turret toward you. While it tracks it turns at most `turn_rate` degrees a second (so moving
## round it breaks the line), then `freeze()` locks it and the Sentry's red lane fills; `flash()` is the
## shot. Walls shorten it. It frees itself the moment the Sentry stops specialising (stunned, dead).

var enemy: Enemy
var reach := 18.0
var turn_rate := 150.0
var dir := Vector3.FORWARD
var length := 0.0
var locked := false
var _beam: MeshInstance3D
var _core: MeshInstance3D
var _flash_t := -1.0


static func make(e: Enemy, p_reach: float, p_turn: float) -> SentryLine:
	var l := SentryLine.new()
	l.enemy = e
	l.reach = p_reach
	l.turn_rate = p_turn
	l.dir = e.forward()
	l.dir.y = 0.0
	l.dir = l.dir.normalized()
	e.get_parent().add_child(l)
	l.name = "SentryLine"
	l._build()
	l._place()
	return l


func _build() -> void:
	_beam = _bar(0.07, Color(1.0, 0.1, 0.06, 0.7))
	_core = _bar(0.025, Color(1.0, 0.95, 0.9, 1.0))


func _bar(w: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, w, 1.0)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.is_dead() or enemy._state != Enemy.State.SPECIAL:
		queue_free()
		return
	if _flash_t >= 0.0:
		_flash_t -= delta
		if _flash_t < 0.0:
			queue_free()
		return
	if not locked and is_instance_valid(enemy.target):
		var want := enemy.target.global_position - enemy.global_position
		want.y = 0.0
		if want.length() > 0.05:
			dir = _turned(dir, want.normalized(), deg_to_rad(turn_rate) * delta)
			enemy.face(dir, delta, 14.0)
	_place()


## `from` turned toward `to` by at most `step` radians (flat).
static func _turned(from: Vector3, to: Vector3, step: float) -> Vector3:
	var ang := from.signed_angle_to(to, Vector3.UP)
	return from.rotated(Vector3.UP, clampf(ang, -step, step)).normalized()


func _place() -> void:
	var origin := enemy.global_position + Vector3(0, muzzle_height(), 0)
	length = reach
	var wall := enemy._wall_ahead(enemy.global_position, dir, reach)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		length = maxf(Vector2(w.x - origin.x, w.z - origin.z).length(), 0.5)
	global_position = origin
	rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	for b in [_beam, _core]:
		b.scale = Vector3(1, 1, length)
		b.position = Vector3(0, 0, -length * 0.5)


func muzzle_height() -> float:
	return 1.3 * enemy.scale.y


## The line stops turning: the shot goes where it points now.
func freeze() -> Vector3:
	locked = true
	return dir


## The shot: the beam flares for a moment.
func flash() -> void:
	_flash_t = 0.14
	for b in [_beam, _core]:
		b.scale.x = 4.0
		b.scale.y = 4.0
