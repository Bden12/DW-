class_name GloamWarmup
extends BossWarmup
## The Gloam Matriarch's effects drawn once while her dungeon is new (step 577): her first tongue lash used to stop the game for a tenth
## of a second, her entrance for longer. The drawing and keeping is BossWarmup's.

const KINDS := ["Gloam Matriarch", "Brood Frog", "Leechling"]


func _fill() -> void:
	for k in KINDS:
		steps.append(_model.bind(k))
	steps.append_array([_tongue, _sheet, _flames, _ember,
		func(): WaterSplash.splash(self, global_position, 1.0, WaterSplash.MUD),
		func(): WaterSplash.blob(self, global_position, global_position, 0.3, WaterSplash.VENOM, 1.0),
		func(): WaveRing.pulse(self, global_position, 0.01, 0.02, 0.2, Color(0.5, 0.46, 0.26), 0.01),
		func(): ImpactFx.burst(self, global_position, Vector3.UP, Color(0.55, 0.47, 0.34), 1),
		_wake, _parry_cue])


func _tongue() -> void:
	var t := ToadTongue.new()
	_show(t)
	t.pose(global_position, global_position + Vector3(0, 0, 0.32), 0.0, 0.001)


func _sheet() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = GloomPool.SHADER
	mat.set_shader_parameter(&"pool_count", 1)
	m.material_override = mat
	_show(m)


func _flames() -> void:
	_burst(FinisherFx.flames(1.0, 4))


func _ember() -> void:
	var b := EmberBloom.plant(Vector3.ZERO, null)
	b.live = false
	_show(b)
	b._coal.visible = true


func _wake() -> void:
	_burst(GroundFx.bubbles(1.0, 4))
