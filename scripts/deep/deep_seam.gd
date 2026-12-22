class_name DeepSeam
extends Interactable
## A deepglass seam you can break the glass from (step 404, GDD 20). It pays once, and its light goes out with it: the
## glass is what glowed.

signal mined(seam: DeepSeam, amount: int)

var piece: StringName = &"seam_a"
var amount := 4
var rich := false      # out in a dark pocket
var glow: OmniLight3D
var _mesh: MeshInstance3D


func _ready() -> void:
	talk_range = 2.8
	_mesh = MeshInstance3D.new()
	_mesh.mesh = DeepKit.mesh(piece)
	add_child(_mesh)


func prompt() -> String:
	return "break out the deepglass"


func interact(p: PlayerController) -> void:
	if not enabled:
		return
	enabled = false
	Sfx.play("seam_break", global_position)
	_burst()
	for i in _mesh.mesh.get_surface_count():
		var m := _mesh.mesh.surface_get_material(i) as ShaderMaterial
		if m != null and m.shader.resource_path == DeepKit.GLASS_SHADER:
			var own := m.duplicate() as ShaderMaterial
			_mesh.set_surface_override_material(i, own)
			create_tween().tween_method(func(v: float) -> void: own.set_shader_parameter(&"energy", v), 2.2, 0.05, 0.7) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if is_instance_valid(glow):
		create_tween().tween_property(glow, "light_energy", 0.0, 0.7)
	mined.emit(self, amount)
	used.emit(p)


## Splinters thrown out from the rock toward you.
func _burst() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.8, 1)
	pm.spread = 38.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 5.5
	pm.gravity = Vector3(0, -11, 0)
	pm.angular_velocity_min = -400.0
	pm.angular_velocity_max = 400.0
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	var chip := PrismMesh.new()
	chip.size = Vector3(0.09, 0.2, 0.07)
	chip.material = DeepKit.material("glass")
	var g := GPUParticles3D.new()
	g.process_material = pm
	g.draw_pass_1 = chip
	g.amount = 22
	g.lifetime = 0.9
	g.one_shot = true
	g.explosiveness = 0.95
	g.position = Vector3(0, 0.9, 0.5)
	g.finished.connect(g.queue_free)
	add_child(g)
	g.emitting = true


func map_icon() -> String:
	return "lever" if enabled else ""
