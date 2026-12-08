class_name Projectile
extends Node3D
## Simple straight-line projectile. Hits members of `target_group` within `hit_radius`.

var direction: Vector3 = Vector3.FORWARD
var speed: float = 30.0
var max_distance: float = 14.0
var pierce: bool = false
var hit_radius: float = 0.7
var target_group: StringName = &"enemies"
## Called as on_hit.call(target: Combatant) for each target hit.
var on_hit: Callable
## Whose on_hit it is (0 for none): it may die while the shot is in flight.
var _owner_id: int = 0
var color: Color = Color(1, 0.9, 0.5)
var size: float = 0.18

var _travelled: float = 0.0
var _hit: Dictionary = {}


static func fire(parent: Node, from: Vector3, dir: Vector3, p_speed: float, p_range: float,
		p_on_hit: Callable, p_color: Color = Color(1, 0.9, 0.5), p_pierce: bool = false,
		p_size: float = 0.18) -> Projectile:
	var p := Projectile.new()
	p.direction = Vector3(dir.x, 0, dir.z).normalized()
	p.speed = p_speed
	p.max_distance = p_range
	p.on_hit = p_on_hit
	p._owner_id = p_on_hit.get_object_id()
	p.color = p_color
	p.pierce = p_pierce
	p.size = p_size
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _physics_process(delta: float) -> void:
	var step := speed * delta
	global_position += direction * step
	_travelled += step
	for n in get_tree().get_nodes_in_group(target_group):
		var c := n as Combatant
		if c == null or c.is_dead() or _hit.has(c.get_instance_id()):
			continue
		var to := c.global_position - global_position
		to.y = 0.0
		if to.length() <= hit_radius + c.hit_radius() - 0.05:
			_hit[c.get_instance_id()] = true
			# The shooter may have died while this was in flight (a lambda on a freed enemy).
			if on_hit.is_valid() and (_owner_id == 0 or is_instance_id_valid(_owner_id)):
				on_hit.call(c)
			if not pierce:
				queue_free()
				return
	if _travelled >= max_distance:
		queue_free()
