class_name Projectile
extends Node3D
## Simple straight-line projectile. Hits members of `target_group` within `hit_radius` of their
## body (Combatant.hit_radius), and stops at walls and props (any static body not marked
## SHOTS_PASS, such as the field's invisible walls over water and chasms).
## A Blast round (`on_burst` set) bursts where it hits, at a wall or at the end of its range
## instead: on_burst.call(where). A lobbed one (`lob`) arcs over everything and only bursts where it lands.

var direction: Vector3 = Vector3.FORWARD
var speed: float = 30.0
var max_distance: float = 14.0
var pierce: bool = false
## How far from the shot's centre it hits a body: its drawn size plus a grace (step 32; it was a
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
## Blast rounds: called as on_burst.call(where: Vector3) once, where the round bursts.
var on_burst: Callable
## Player blast rounds break urns within this radius of the burst (set by the shooter).
var burst_radius: float = 2.0
var lob: bool = false
var _marker: AttackTelegraph   # the landing circle of a lobbed round
## Optional: called as impact_fx.call(where) where the shot lands a hit or meets a wall (a weapon
## effect's own impact, ShotFx).
var impact_fx: Callable
## Height of a lobbed shell's arc at the top (m).
var lob_height: float = 2.5
var _base_y: float = 0.0

var _travelled: float = 0.0
## The slack tides up when it was fired (JobGround, step 580): it crosses them slower, whatever becomes of them.
var _tides: Array = []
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
	DrawnFrame.of(p).snap()   # its look is placed on it next, before the first frame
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
	DrawnFrame.of(p).snap()   # its look is placed on it next, before the first frame
	p._base_y = from.y
	return p


## A lobbed round shows where it will land (step 74): a friendly blue circle (never the red of a
## danger) the size of its real blast, on the ground at the landing spot, filling as the round
## flies and gone when it lands. For the player's own lobbed shot; `radius` is its blast radius.
func show_landing(radius: float) -> void:
	if not lob or not is_inside_tree() or speed <= 0.0:
		return
	var spot := global_position + direction * max_distance
	var flight := maxf(max_distance / speed, 0.05)
	_marker = AttackTelegraph.circle(get_parent(), spot, radius, flight, AttackTelegraph.BUFF)
	_marker.global_position.y = _base_y - 0.9 + 0.03
	_marker.set_process(false)   # the flight drives its fill (see _physics_process), never the clock
	tree_exiting.connect(func():
		if is_instance_valid(_marker):
			_marker.queue_free())


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # moved in physics ticks (the world's default is off)
	if not JobGround.live.is_empty():
		_tides = JobGround.tides()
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
	DrawnFrame.of(self).add_child(m)


func _physics_process(delta: float) -> void:
	if hit_radius < 0.0:
		hit_radius = size + (PLAYER_SHOT_GRACE if target_group == &"enemies" else ENEMY_SHOT_GRACE)
	var step := speed * delta * (1.0 if _tides.is_empty() else JobGround.tide_pace(_tides, global_position))
	var from := global_position
	global_position += direction * step
	_travelled += step
	if lob:
		# A parabola over the flat path: up and over, back down where it lands.
		var t := clampf(_travelled / maxf(max_distance, 0.01), 0.0, 1.0)
		global_position.y = _base_y + 4.0 * lob_height * t * (1.0 - t) - 0.8 * t
		if is_instance_valid(_marker):
			_marker._t = minf(t, 0.995) * _marker.duration
			_marker._process(0.0)
		if _travelled >= max_distance:
			_burst()
		return
	if target_group == &"enemies":
		# Step 196: secret walls and rot bulbs take a round's hit (walls stop every round; a bulb
		# all but a piercing one, which strikes it once and flies on).
		var brk := ShotBreak.first_on_path(get_tree(), from, global_position, size, _hit)
		if brk != null:
			ShotBreak.strike(brk)
			_impact(Vector3(from.x, from.y - 0.9, from.z))
			if brk is BreakableWall or not pierce:
				if not on_burst.is_null():
					global_position = from
					_burst()
				else:
					queue_free()
				return
			_hit[brk.get_instance_id()] = true
	if blocked(get_world_3d(), from, global_position) \
			or target_group == &"enemies" and not KindJob.covers.is_empty() and KindJob.cover_on_path(from, global_position):   # a braced shell, a planted shield
		_impact(Vector3(from.x, from.y - 0.9, from.z))
		if not on_burst.is_null():
			global_position = from
			_burst()
		else:
			queue_free()
		return
	if target_group == &"enemies":
		_smash_urns_on_path(from, global_position)
	for n in get_tree().get_nodes_in_group(target_group):
		var c := n as Combatant
		if c == null or c.is_dead() or _hit.has(c.get_instance_id()):
			continue
		var to := c.global_position - global_position
		to.y = 0.0
		if to.length() <= hit_radius + c.hit_radius() - 0.05:
			if not on_burst.is_null():
				_burst()
				return
			_hit[c.get_instance_id()] = true
			_impact(Vector3(c.global_position.x, global_position.y - 0.9, c.global_position.z))
			# The shooter may have died while this was in flight (a lambda on a freed enemy).
			if _owner_lives() and on_hit.is_valid():
				on_hit.call(c)
			if not pierce:
				queue_free()
				return
	if _travelled >= max_distance:
		if not on_burst.is_null():
			_burst()
			return
		queue_free()


func _impact(at: Vector3) -> void:
	if impact_fx.is_valid():
		impact_fx.call(at)


## A player round breaks every urn its path passes (an urn is a breakable that has `strike`).
func _smash_urns_on_path(from: Vector3, to: Vector3) -> void:
	var seg := Vector2(to.x - from.x, to.z - from.z)
	for n in get_tree().get_nodes_in_group("urns"):
		var u := n as Urn
		if u == null or u.is_broken:
			continue
		var rel := Vector2(u.global_position.x - from.x, u.global_position.z - from.z)
		var t := clampf(rel.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		if (rel - seg * t).length() <= Urn.RADIUS + size and absf(u.global_position.y + 0.5 - to.y) < 1.6:
			u.strike()
			_impact(Vector3(u.global_position.x, to.y - 0.9, u.global_position.z))
			if not on_burst.is_null():
				_burst()
				return
			if not pierce:
				queue_free()
				return


## Splash from a player blast breaks the urns in its radius.
func _smash_urns_near(where: Vector3) -> void:
	for n in get_tree().get_nodes_in_group("urns"):
		var u := n as Urn
		if u != null and not u.is_broken and u.surface_distance(where) <= burst_radius:
			u.strike()


## Ask this before anything else about on_hit or on_burst: a lambda keeps a bare pointer to the object it was made in, so
## even is_valid() on one whose shooter was freed reads freed memory (step 389: "slot >= slot_max", now and then).
func _owner_lives() -> bool:
	return _owner_id == 0 or is_instance_id_valid(_owner_id)


func _burst() -> void:
	if target_group == &"enemies" and is_inside_tree():
		_smash_urns_near(Vector3(global_position.x, _base_y - 0.9, global_position.z))
		if burst_radius > 0.0:
			ShotBreak.in_radius(get_tree(), Vector3(global_position.x, _base_y - 0.9, global_position.z), burst_radius)
	if _owner_lives() and on_burst.is_valid():
		on_burst.call(Vector3(global_position.x, _base_y - 0.9, global_position.z))
	on_burst = Callable()
	queue_free()


## Where the first wall or prop on the line `from` -> `to` stands, or Vector3.INF if none does.
static func first_wall(world: World3D, from: Vector3, to: Vector3) -> Vector3:
	if world == null:
		return Vector3.INF
	var space := world.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var skip: Array[RID] = []
	for i in 6:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return Vector3.INF
		var c: Object = hit.collider
		if c is StaticBody3D and not c.has_meta(SHOTS_PASS):
			return hit.position
		skip.append(hit.rid)
	return Vector3.INF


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
