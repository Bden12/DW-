class_name LeviathanWarmup
extends BossWarmup
## The Spire Leviathan's effects drawn once while her dungeon is new (step 645): her entrance, her first volley, her first tornado and her
## first Spout Pup each built shaders in the middle of the fight. The drawing and keeping is BossWarmup's.

const KINDS := ["Spire Leviathan", "Spout Pup"]


func _fill() -> void:
	for k in KINDS:
		steps.append(_model.bind(k))
	steps.append_array([_serpent, _telegraphs, _beam, _tornado, _puddle,
		func(): WaterSplash.splash(self, global_position, 0.01),
		func(): WaterSplash.blob(self, global_position, global_position, 0.3, WaterSplash.WATER, 0.01),
		func(): ImpactFx.burst(self, global_position, Vector3.UP, Color(0.55, 0.85, 1.0), 1),
		_parry_cue])


## A piece that stands still while it is drawn, then hidden: a telegraph never lands, a tornado never pulls.
func _flash(n: Node) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	for g in n.get_groups():   # nothing that reads the group (fighting bots, footsteps) takes it for a real one
		n.remove_from_group(g)
	_shown.append([n, SHOWN])


## Her neck: the body's own shader on a rough stand-in, and one of the sail fins along it.
func _serpent() -> void:
	var m := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.height = 1.0
	m.mesh = tube
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SerpentBody.SHADER
	mat.shader = sh
	m.material_override = mat
	_show(m)
	_show(ModelLibrary.coil_segment(1.0, Color(0.2, 0.45, 0.6), Enums.Element.WATER, true))


## A red circle, lane and wedge, and the blue lane of the storm's safe tiles.
func _telegraphs() -> void:
	var at := global_position
	for t in [AttackTelegraph.circle(self, at, 0.01, 1.0), AttackTelegraph.line(self, at, Vector3.FORWARD, 0.02, 0.01, 1.0),
			AttackTelegraph.line(self, at, Vector3.FORWARD, 0.02, 0.01, 1.0, AttackTelegraph.BUFF),
			AttackTelegraph.cone(self, at, Vector3.FORWARD, 0.01, 90.0, 1.0)]:
		_flash(t)


func _beam() -> void:
	_flash(WaterBeam.spawn(self, global_position, Vector3.FORWARD, 0.02, 0.01))


func _tornado() -> void:
	var t := WaterTornado.new()
	add_child(t)
	_flash(t)


## The mire her volley leaves.
func _puddle() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.MIRE, Vector3.ZERO, Vector2(0.3, 0.3))
	add_child(h)
	_flash(h)
