class_name AetherBloom
extends Interactable
## A gathering spot in a field area (GDD 09, step 15): a cluster of aether crystals growing out
## of the ground. Harvest it once per visit for a handful of shards; it grows back by the next
## trip out of camp (the field is rebuilt).

signal harvested(bloom: AetherBloom, player: PlayerController, shards: int)

var shards: int = 18
## How big the crystal stands for what is in it (step 721): `n` is the shards before the field's level is counted, so a rich one
## looks rich in every region. 18 is the plain bloom's size; a Bloom surge's 70 stands nearly twice as tall.
static func size_for(n: int) -> float:
	return clampf(sqrt(n / 18.0), 0.9, 2.1)


var harvested_already := false
var _crystals: Node3D


func _ready() -> void:
	_crystals = Node3D.new()
	add_child(_crystals)
	var mat := EnvMaterials.flat(Color(0.45, 0.8, 1.0), Color(0.3, 0.7, 1.0), 1.4, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in 6:
		var m := MeshInstance3D.new()
		var prism := PrismMesh.new()
		var h := rng.randf_range(0.6, 1.5)
		prism.size = Vector3(0.35, h, 0.35)
		m.mesh = prism
		m.material_override = mat
		var a := TAU * i / 6.0 + rng.randf() * 0.5
		m.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.5) + Vector3(0, h * 0.45, 0)
		m.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))
		_crystals.add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.8, 1.0)
	light.light_energy = 1.2
	light.omni_range = 4.5
	light.position.y = 1.0
	_crystals.add_child(light)


func prompt() -> String:
	return "harvest the aether bloom"


func interact(p: PlayerController) -> void:
	if harvested_already:
		return
	harvested_already = true
	enabled = false
	p.popup_text("+%d shards" % shards, Color(0.5, 0.9, 1.0))
	if is_inside_tree():
		RewardFx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(0.5, 0.9, 1.0), 24, 3.5, 0.8)
		@warning_ignore("integer_division")
		RewardFx.motes_to(get_parent(), global_position, p, Color(0.5, 0.9, 1.0), clampi(shards / 3, 4, 10))
	if is_inside_tree():
		var t := create_tween()
		t.tween_property(_crystals, "scale", Vector3(1.0, 0.25, 1.0), 0.35)
		t.tween_callback(func(): _crystals.get_child(_crystals.get_child_count() - 1).light_energy = 0.2)
	harvested.emit(self, p, shards)
	used.emit(p)
