class_name GloamWarmup
extends Node3D
## The Gloam Matriarch's effects drawn once while her dungeon is new (step 577), so none of them is built, compiled or loaded for the first
## time in the middle of her fight: her first tongue lash used to stop the game for a tenth of a second, her entrance for longer.
## One piece a frame, far under a pixel wide, at the feet of whoever the camera follows (a piece out of view is never drawn, so never
## compiled). What was drawn is then kept, hidden: a material nobody holds is thrown away, and built again on the next use.
## Any boss with first-use hitches can have the same: measure with tools/matriarch_lab.gd's `frames` first.

const TINY := 0.002
const SHOWN := 3                # frames each piece stays in view
const KINDS := ["Gloam Matriarch", "Brood Frog", "Leechling"]

var steps: Array = []
var done := 0
var _keep: Array = []           # materials and meshes of pieces that free themselves
var _shown: Array = []          # [node, frames left]


func _ready() -> void:
	scale = Vector3.ONE * TINY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for k in KINDS:
		steps.append(_model.bind(k))
	steps.append_array([_tongue, _sheet, _flames, _ember,
		func(): WaterSplash.splash(self, global_position, 1.0, WaterSplash.MUD),
		func(): WaterSplash.blob(self, global_position, global_position, 0.3, WaterSplash.VENOM, 1.0),
		func(): WaveRing.pulse(self, global_position, 0.01, 0.02, 0.2, Color(0.5, 0.46, 0.26), 0.01),
		func(): ImpactFx.burst(self, global_position, Vector3.UP, Color(0.55, 0.47, 0.34), 1),
		_wake, _parry_cue])


func _process(_delta: float) -> void:
	for s in _shown.duplicate():
		s[1] -= 1
		if s[1] <= 0:
			_shown.erase(s)
			if is_instance_valid(s[0]):
				s[0].visible = false
	if done >= steps.size():
		if _shown.is_empty():
			set_process(false)
		return
	var cam := get_viewport().get_camera_3d()
	var who := get_tree().get_first_node_in_group("players") as Node3D
	if cam == null or who == null or not cam.is_position_in_frustum(who.global_position):
		return
	global_position = who.global_position + Vector3(0, 0.1, 0)
	var before := get_child_count()
	(steps[done] as Callable).call()
	done += 1
	for i in range(before, get_child_count()):
		_hold(get_child(i))


## Keeps what `n` is drawn with, whatever becomes of it.
func _hold(n: Node) -> void:
	for x in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if x is MeshInstance3D:
			_keep.append((x as MeshInstance3D).mesh)
		if x is GPUParticles3D:
			_keep.append_array([(x as GPUParticles3D).process_material, (x as GPUParticles3D).draw_pass_1])
		if x is GeometryInstance3D:
			_keep.append((x as GeometryInstance3D).material_override)


func _show(n: Node3D) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(n)
	_shown.append([n, SHOWN])


func _model(kind: String) -> void:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 20, Enums.Variant.NORMAL, 1)
	if e.model:
		var m: Node3D = e.model
		m.get_parent().remove_child(m)
		_show(m)
	e.free()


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
	var f := FinisherFx.flames(1.0, 4)
	add_child(f)
	f.emitting = true
	_shown.append([f, 30])


func _ember() -> void:
	var b := EmberBloom.plant(Vector3.ZERO, null)
	b.live = false
	_show(b)
	b._coal.visible = true


## The "parry now" ring (step 563): any red circle may show it, and hers show it first.
func _parry_cue() -> void:
	var t := AttackTelegraph.new()
	var cue := t._make_cue()
	t.remove_child(cue)
	cue.top_level = false
	t.free()
	_show(cue)


func _wake() -> void:
	var b := GroundFx.bubbles(1.0, 4)
	add_child(b)
	b.emitting = true
	_shown.append([b, 30])
