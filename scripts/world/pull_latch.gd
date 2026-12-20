class_name PullLatch
extends Node3D
## The Starhook trial's third lesson (step 321, plan row R4-13): a star latch hanging over the cloud gap, a light
## object (group `hook_light`) the pull takes. `ready` (a Callable returning bool) says whether the courtyard's
## guards are down; until then the latch holds fast. Pulling it sets `pulled` and opens the trial gate.
signal pulled_by(player: PlayerController)

var pulled := false
var ready_check := Callable()
var _mesh: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	add_to_group(ShellPlate.GROUP)
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.4
	s.height = 0.8
	_mesh.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.92, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.8, 1.0)
	m.emission_energy_multiplier = 1.4
	_mesh.material_override = m
	add_child(_mesh)
	Interactable.label(self, "Star latch", Color(0.75, 0.92, 1.0), 1.2, 40)


func _process(delta: float) -> void:
	_t += delta
	if _mesh and not pulled:
		_mesh.position.y = 0.12 * sin(_t * 2.0)
		_mesh.rotation.y += delta * 1.5


func can_hook_pull() -> bool:
	return not pulled and (not ready_check.is_valid() or bool(ready_check.call()))


func hook_pulled(p: Node3D) -> bool:
	if not can_hook_pull():
		return false
	pulled = true
	remove_from_group(ShellPlate.GROUP)
	if _mesh:
		_mesh.visible = false
	for c in get_children():
		if c is Label3D:
			c.queue_free()
	pulled_by.emit(p as PlayerController)
	return true
