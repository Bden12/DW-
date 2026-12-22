class_name WaterTornado
extends Node3D
## The Leviathan's water tornado (GDD 18, step 51): after its first topple it summons one that
## lasts LIFE seconds and drifts after the nearest player, slowly (about 40% of a walking pace).
## Standing in it hurts every TICK seconds and drags you toward its eye; the red ring on the
## floor is its reach. Keep moving and it never catches you; stand and fight it and it will.

const LIFE := 20.0
const SPEED := 2.5
const RADIUS := 2.6
const TICK := 0.8
const RISE := 1.2
const PULL := 3.5

var arena_center := Vector3.ZERO
var arena_half := 14.0
## The Long Wager's storms (step 397) are shorter-lived, smaller and a little quicker; the Leviathan's keeps the defaults.
var life := LIFE
var speed := SPEED
var size := 1.0
var haze := 0.38           # how solid its water looks
var hit: Callable = Callable()   # called with the players inside, every tick
var _t := 0.0
var _tick := 0.0
var _parts: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _gone := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	add_to_group("water_tornado")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.85, 1.0, haze)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.7, 1.0)
	mat.emission_energy_multiplier = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var k := float(i) / 6.0
		c.height = 1.1
		c.bottom_radius = 0.7 + k * 1.9
		c.top_radius = 0.7 + (k + 0.16) * 1.9
		c.radial_segments = 12
		m.mesh = c
		m.material_override = mat
		m.position.y = 0.55 + i * 0.95
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_parts.append(m)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RADIUS - 0.18
	t.outer_radius = RADIUS
	_ring.mesh = t
	var rm := StandardMaterial3D.new()
	rm.albedo_color = SignalPalette.map_signal(Color(1, 0.08, 0.05))   # red means danger
	rm.emission_enabled = true
	rm.emission = SignalPalette.signal_or(Color(1, 0.1, 0.05), "telegraph")
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = rm
	_ring.scale.y = 0.05
	_ring.position.y = 0.06
	add_child(_ring)


func dismiss() -> void:
	_gone = true


func is_dismissed() -> bool:
	return _gone


## Fully risen and still hunting.
func is_up() -> bool:
	return _t >= RISE and not _gone


## Its reach on the floor now.
func reach() -> float:
	return RADIUS * scale.x


func _process(delta: float) -> void:
	_t += delta
	var grow := clampf(_t / RISE, 0.0, 1.0)
	var fade := 1.0 if (_t < life - 1.5 and not _gone) else maxf(0.0, (life - _t) / 1.5)
	if _gone:
		fade = maxf(0.0, fade - delta)
		_t = maxf(_t, life - 1.5)
	scale = Vector3(1, 1, 1) * (size * grow * (0.4 + 0.6 * fade))
	for i in _parts.size():
		_parts[i].rotation.y += delta * (4.0 + i * 0.7) * (1.0 if i % 2 == 0 else -1.0)
	if _t >= life or (_gone and fade <= 0.0):
		queue_free()
		return
	if _t < RISE or _gone:   # dismissed: it only fades
		return
	var best: Node3D = null
	for p in get_tree().get_nodes_in_group("players"):
		if p is Combatant and not p.is_dead() and (best == null or
				p.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = p
	if best:
		var to := best.global_position - global_position
		to.y = 0.0
		if to.length() > 0.05:
			global_position += to.normalized() * minf(speed * delta, to.length())
		global_position.x = clampf(global_position.x, arena_center.x - arena_half + 1.0, arena_center.x + arena_half - 1.0)
		global_position.z = clampf(global_position.z, arena_center.z - arena_half + 1.0, arena_center.z + arena_half - 1.0)
	_tick -= delta
	var inside: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if p is Combatant and not p.is_dead() and AttackTelegraph.point_in_circle(
				p.global_position, global_position, RADIUS * scale.x, p.telegraph_margin()):
			inside.append(p)
			if p.has_method("shove"):
				var pull: Vector3 = global_position - p.global_position
				pull.y = 0.0
				p.shove(pull.normalized() * PULL * delta * 6.0)
	if _tick <= 0.0 and not inside.is_empty():
		_tick = TICK
		if hit.is_valid():
			hit.call(inside)
