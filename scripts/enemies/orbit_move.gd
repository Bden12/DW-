class_name OrbitMove
extends BossMove
## The Zenith Sovereign's Orbit (step 334, R4-22; its own move): Tuning.ZS_ORBIT_COUNT low spheres circle it, the radius sweeping
## outward from ZS_ORBIT_R0 to ZS_ORBIT_R1 over ZS_ORBIT_TIME s. Stand in a gap between two spheres as they pass, or jump a
## sphere (feet above ZS_ORBIT_HEIGHT are clear). The spheres hang dim through the tell, so the pattern is read before it moves.
## Each player is hit at most once per move. No opening of its own.

const COL := Color(1.0, 0.45, 0.35)

var centre := Vector3.ZERO
var radius := Tuning.ZS_ORBIT_R0
var phase0 := 0.0
var spin_dir := 1.0
var _balls: Array = []
var _mat: StandardMaterial3D


func _init() -> void:
	id = "orbit"
	element = Enums.Element.NEUTRAL
	tell_time = Tuning.ZS_ORBIT_TELL
	active_time = Tuning.ZS_ORBIT_TIME
	blow = Tuning.ZS_ORBIT_BLOW


func _aim() -> void:
	centre = Vector3(host.move_origin().x, 0.0, host.move_origin().z)
	radius = Tuning.ZS_ORBIT_R0
	phase0 = float(host.move_origin().x * 7.3 + host.move_origin().z * 3.1)   # no randf: the same start, the same read
	spin_dir = 1.0


func ball_point(i: int) -> Vector3:
	var a := phase0 + spin_dir * Tuning.ZS_ORBIT_SPIN * _t * (0.0 if beat == Beat.TELL else 1.0) + TAU * i / float(Tuning.ZS_ORBIT_COUNT)
	return centre + Vector3(cos(a), 0.0, sin(a)) * radius + Vector3(0.0, 0.5, 0.0)


func _draw_tell() -> void:
	if not _in_tree():
		return
	_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.ZS_ORBIT_R0 + Tuning.ZS_ORBIT_RADIUS, tell_time + 0.2))
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COL
	_mat.emission_enabled = true
	_mat.emission = COL
	_mat.emission_energy_multiplier = 0.6
	for i in Tuning.ZS_ORBIT_COUNT:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = Tuning.ZS_ORBIT_RADIUS
		s.height = Tuning.ZS_ORBIT_RADIUS * 2.0
		m.mesh = s
		m.material_override = _mat
		host.move_parent().add_child(m)
		m.global_position = ball_point(i)
		_balls.append(m)
		_decal(m)


func tick(delta: float) -> void:
	super.tick(delta)
	for i in _balls.size():
		if is_instance_valid(_balls[i]):
			(_balls[i] as Node3D).global_position = ball_point(i)


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("moon_chime", centre + Vector3(0, 2, 0), 0.0, 0.6)


func _contact() -> void:
	if _mat != null:
		_mat.emission_energy_multiplier = 3.0
	if _in_tree():
		Sfx.play("whoosh", centre, 2.0, 0.6)


func _tick_active(k: float) -> void:
	radius = lerpf(Tuning.ZS_ORBIT_R0, Tuning.ZS_ORBIT_R1, k)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE or point.y - centre.y >= Tuning.ZS_ORBIT_HEIGHT:
		return false
	for i in Tuning.ZS_ORBIT_COUNT:
		var b := ball_point(i)
		if Vector2(point.x - b.x, point.z - b.z).length() <= Tuning.ZS_ORBIT_RADIUS + margin:
			return true
	return false
