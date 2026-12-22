class_name Tether
extends Node3D
## A Hexlantern's tether (GDD 17 E, step 37): a beam linking two of its allies. While it holds,
## each passes `share` of the damage it takes to the other (Enemy.modify_incoming). It breaks
## when one dies, when something solid comes between them (line of sight), when they're more
## than BREAK_RANGE apart, or after `time`. Gold like every enemy buff (red is for danger).

const BREAK_RANGE := 14.0
const COLOR := Color(1.0, 0.82, 0.35)

var a: Enemy
var b: Enemy
var share := 0.5
var time := 10.0
var _beam: MeshInstance3D
var _mat: StandardMaterial3D
var _t := 0.0
var _los_t := 0.0
## A Warden's link (step 67): it never breaks on line of sight, range or time, only when one dies.
var ward := false


## Links two enemies (replacing any tether either had). Added under `parent`.
static func link(parent: Node, p_a: Enemy, p_b: Enemy, p_share: float, p_time: float) -> Tether:
	for e in [p_a, p_b]:
		if e.tether and is_instance_valid(e.tether):
			e.tether.snap()
	var t := Tether.new()
	t.a = p_a
	t.b = p_b
	t.share = p_share
	t.time = p_time
	p_a.tether = t
	p_b.tether = t
	parent.add_child(t)
	t._update_beam()
	return t


## A Warden's link to its commander (replaces nobody's tether; shares no damage).
static func link_ward(parent: Node, warden: Enemy, commander: Enemy) -> Tether:
	var t := Tether.new()
	t.a = warden
	t.b = commander
	t.share = 0.0
	t.ward = true
	parent.add_child(t)
	t._update_beam()
	return t


func other(e: Enemy) -> Enemy:
	if not holds():   # one end may be freed: never put it in a typed variable
		return null
	return b if e == a else a


func holds() -> bool:
	return not is_queued_for_deletion() and is_instance_valid(a) and is_instance_valid(b) \
		and not a.is_dead() and not b.is_dead()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.05
	cyl.height = 1.0
	cyl.radial_segments = 6
	_beam.mesh = cyl
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(COLOR, 0.8)
	_beam.material_override = _mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	if is_inside_tree():
		Sfx.play("buff_on", global_position, -4.0, 1.3)


func _process(delta: float) -> void:
	tick(delta)


## Advances it (tests call this directly). Returns false once it has broken.
func tick(delta: float) -> bool:
	_t += delta
	if ward:
		if not holds():
			snap()
			return false
		_update_beam()
		_mat.albedo_color.a = 0.55 + 0.3 * sin(_t * 9.0)
		return true
	if not holds() or _t >= time:
		snap()
		return false
	if a.global_position.distance_to(b.global_position) > BREAK_RANGE:
		snap()
		return false
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = 0.2
		if not _clear_between():
			snap()
			return false
	_update_beam()
	_mat.albedo_color.a = 0.55 + 0.3 * sin(_t * 9.0)
	return true


## Breaks the link (both go back to taking their own damage).
func snap() -> void:
	for e in [a, b]:
		if is_instance_valid(e) and e.tether == self:
			e.tether = null
		if is_instance_valid(e) and e.ward_link == self:
			e.ward_link = null
	if not is_queued_for_deletion():
		if not ward and is_inside_tree() and is_instance_valid(a):
			Sfx.play("cleanse", a.global_position, -8.0, 1.4)
		queue_free()


func _update_beam() -> void:
	if _beam == null or not is_instance_valid(a) or not is_instance_valid(b):
		return
	var pa := a.global_position + Vector3(0, a.body_top * 0.6, 0)
	var pb := b.global_position + Vector3(0, b.body_top * 0.6, 0)
	var d := pb - pa
	var length := maxf(d.length(), 0.01)
	_beam.global_position = (pa + pb) * 0.5
	_beam.scale = Vector3(1, length, 1)
	var up := d / length
	var axis := Vector3.UP.cross(up)
	if axis.length() < 0.001:
		_beam.global_basis = Basis().scaled(Vector3(1, length, 1))
	else:
		_beam.global_basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)).scaled(Vector3(1, length, 1))


## No wall between them (enemies and players don't block it).
func _clear_between() -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	var from := a.global_position + Vector3(0, 0.8, 0)
	var to := b.global_position + Vector3(0, 0.8, 0)
	var exclude: Array[RID] = [a.get_rid(), b.get_rid()]
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		if hit.collider is StaticBody3D:
			return false
		exclude.append(hit.rid)
	return true
