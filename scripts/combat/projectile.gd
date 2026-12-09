class_name Projectile
extends Node3D
## Simple straight-line projectile. Hits members of `target_group` within `hit_radius`.
## A Blast round (`on_burst` set) bursts where it hits or at the end of its range instead:
## on_burst.call(where). A lobbed one (`lob`) arcs over everything and only bursts where it lands.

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
## Blast rounds: called as on_burst.call(where: Vector3) once, where the round bursts.
var on_burst: Callable
var lob: bool = false
## Height of a lobbed shell's arc at the top (m).
var lob_height: float = 2.5
var _base_y: float = 0.0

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
	p._base_y = from.y
	return p


## A Blast round: bursts on contact (or, lobbed, where it lands) via on_burst(where).
static func fire_blast(parent: Node, from: Vector3, dir: Vector3, p_speed: float, p_range: float,
		p_on_burst: Callable, p_color: Color, p_lob: bool = false, p_size: float = 0.22) -> Projectile:
	var p := Projectile.new()
	p.direction = Vector3(dir.x, 0, dir.z).normalized()
	p.speed = p_speed
	p.max_distance = p_range
	p.on_burst = p_on_burst
	p._owner_id = p_on_burst.get_object_id()
	p.color = p_color
	p.lob = p_lob
	p.lob_height = clampf(p_range * 0.25, 1.5, 3.5)
	p.size = p_size
	parent.add_child(p)
	p.global_position = from
	p._base_y = from.y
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
	if lob:
		# A parabola over the flat path: up and over, back down where it lands.
		var t := clampf(_travelled / maxf(max_distance, 0.01), 0.0, 1.0)
		global_position.y = _base_y + 4.0 * lob_height * t * (1.0 - t) - 0.8 * t
		if _travelled >= max_distance:
			_burst()
		return
	for n in get_tree().get_nodes_in_group(target_group):
		var c := n as Combatant
		if c == null or c.is_dead() or _hit.has(c.get_instance_id()):
			continue
		var to := c.global_position - global_position
		to.y = 0.0
		if to.length() <= hit_radius + c.hit_radius() - 0.05:
			if on_burst.is_valid():
				_burst()
				return
			_hit[c.get_instance_id()] = true
			# The shooter may have died while this was in flight (a lambda on a freed enemy).
			if on_hit.is_valid() and (_owner_id == 0 or is_instance_id_valid(_owner_id)):
				on_hit.call(c)
			if not pierce:
				queue_free()
				return
	if _travelled >= max_distance:
		if on_burst.is_valid():
			_burst()
			return
		queue_free()


func _burst() -> void:
	if on_burst.is_valid() and (_owner_id == 0 or is_instance_id_valid(_owner_id)):
		on_burst.call(Vector3(global_position.x, _base_y - 0.9, global_position.z))
	on_burst = Callable()
	queue_free()
