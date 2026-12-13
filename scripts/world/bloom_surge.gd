class_name BloomSurge
extends Node3D
## Bloom surge (step 68): an aether bloom overgrows and small waves boil out of the ground.
## Stand inside the ring for SECONDS (the clock only runs while you are in it) and the bloom
## settles into a big shard bloom. `tick` takes the delta and whether a player is inside, so
## tests can drive it without a scene.

signal completed
signal wave_due

const SECONDS := 25.0
const RADIUS := 6.0
const WAVE_EVERY := 7.0
const WAVE_SIZE := 2
const SHARDS := 70

var active := false
var done := false
var held := 0.0
var _since_wave := 0.0
var _ring: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_ring = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = RADIUS
	cm.bottom_radius = RADIUS
	cm.height = 0.04
	_ring.mesh = cm
	_ring.position.y = 0.06
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.8, 1.0, 0.18)
	m.emission_enabled = true
	m.emission = Color(0.3, 0.7, 1.0)
	m.emission_energy_multiplier = 0.6
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring.material_override = m
	add_child(_ring)
	_label = Interactable.label(self, "", Color(0.7, 0.92, 1.0), 3.2, 44)
	_label.visible = false


func start() -> void:
	if done:
		return
	active = true
	_since_wave = WAVE_EVERY - 1.5
	_label.visible = true
	_update_label()


func inside(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= RADIUS


func _process(delta: float) -> void:
	if not active or done or not is_inside_tree():
		return
	var in_ring := false
	for pl in get_tree().get_nodes_in_group("players"):
		if inside((pl as Node3D).global_position):
			in_ring = true
			break
	tick(delta, in_ring)


func tick(delta: float, in_ring: bool) -> void:
	if not active or done:
		return
	_since_wave += delta
	if _since_wave >= WAVE_EVERY:
		_since_wave = 0.0
		wave_due.emit()
	if in_ring:
		held += delta
	_update_label()
	if held >= SECONDS:
		done = true
		active = false
		_label.visible = false
		completed.emit()


func _update_label() -> void:
	_label.text = "Hold the ring  %d s" % ceili(maxf(SECONDS - held, 0.0))
