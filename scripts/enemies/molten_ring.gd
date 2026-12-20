class_name MoltenRing
extends Node3D
## What Sunfall Pounce leaves behind (step 329, R4-16): a ring of molten stone for Tuning.RK_POUNCE_RING_LIFE s that burns
## whoever stands in it every half second. Its own small node, so it outlives the move and dies with the boss's arena.

const TICK := 0.5

var radius := Tuning.RK_POUNCE_RADIUS
var inner := 1.4
var life := Tuning.RK_POUNCE_RING_LIFE
var deal: Callable = Callable()
var _t := 0.0
var _tick := 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = radius
	mi.mesh = tm
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.45, 0.1)
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.4, 0.1)
	_mat.emission_energy_multiplier = 1.6
	mi.material_override = _mat
	mi.scale = Vector3(1, 0.04, 1)
	mi.position.y = 0.06
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func covers(p: Vector3) -> bool:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d <= radius and d >= inner


func _physics_process(delta: float) -> void:
	_t += delta
	if _mat:
		_mat.emission_energy_multiplier = 1.6 * clampf((life - _t) / 1.0, 0.2, 1.0)
	_tick -= delta
	if _tick <= 0.0 and deal.is_valid():
		_tick = TICK
		for p in get_tree().get_nodes_in_group("players"):
			if p is Combatant and not p.is_dead() and covers(p.global_position):
				deal.call(p, Tuning.RK_POUNCE_RING_BLOW)
	if _t >= life:
		queue_free()
