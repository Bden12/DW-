class_name ReturnPortal
extends Interactable
## Appears when the boss falls (GDD 09). Step in (or press interact) to finish the run and
## go back to camp. It only arms once nobody is standing on it, so it never yanks you away
## mid-loot just because it opened under your feet.

var _armed := false
## Look and wording; set before it enters the tree. The Gate Disk's camp portal is aether blue.
var title := "Return to camp"
var prompt_text := "return to camp"
var tint := Color(0.5, 1.0, 0.9)


func _ready() -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.1
	t.outer_radius = 1.4
	ring.mesh = t
	ring.rotation.x = PI / 2.0
	ring.position.y = 1.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 1.5
	ring.material_override = mat
	add_child(ring)
	ring.create_tween().set_loops().tween_property(ring, "rotation:y", TAU, 3.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.position.y = 1.5
	add_child(light)
	Interactable.label(self, title, tint.lightened(0.2), 3.3, 40)
	talk_range = 1.6


func prompt() -> String:
	return prompt_text


func _physics_process(_delta: float) -> void:
	var inside: PlayerController = null
	for p in get_tree().get_nodes_in_group("players"):
		if in_range(p) and not p.is_dead():
			inside = p
	if not _armed:
		_armed = inside == null
	elif inside:
		interact(inside)


func interact(p: PlayerController) -> void:
	if not enabled:
		return
	enabled = false
	used.emit(p)


func map_icon() -> String:
	return "portal"
