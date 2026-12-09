class_name Projectile
extends Node3D
## Simple straight-line projectile. Hits members of `target_group` within `hit_radius` of their
## body (Combatant.hit_radius), and stops at walls and props (any static body not marked
## SHOTS_PASS, such as the field's invisible walls over water and chasms).

var direction: Vector3 = Vector3.FORWARD
var speed: float = 30.0
var max_distance: float = 14.0
var pierce: bool = false
## How far from the shot's centre it hits a body: its drawn size plus a grace (step 28; it was a
## flat 0.7). Player shots get a little aim help, enemy shots hit where they're drawn.
var hit_radius: float = -1.0
const PLAYER_SHOT_GRACE := 0.35
const ENEMY_SHOT_GRACE := 0.1
## Meta on a static body that shots fly through (invisible walls over water, chasms, rails).
const SHOTS_PASS := &"shots_pass"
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
	if hit_radius < 0.0:
		hit_radius = size + (PLAYER_SHOT_GRACE if target_group == &"enemies" else ENEMY_SHOT_GRACE)
	var step := speed * delta
	var from := global_position
	global_position += direction * step
	_travelled += step
	if blocked(get_world_3d(), from, global_position):
		queue_free()
		return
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


## True if a wall or prop stands between `from` and `to` (bodies, combatants and SHOTS_PASS
## walls don't count).
static func blocked(world: World3D, from: Vector3, to: Vector3) -> bool:
	if world == null:
		return false
	var space := world.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var skip: Array[RID] = []
	for i in 6:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return false
		var c: Object = hit.collider
		if c is StaticBody3D and not c.has_meta(SHOTS_PASS):
			return true
		skip.append(hit.rid)
	return false
