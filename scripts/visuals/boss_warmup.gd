class_name BossWarmup
extends Node3D
## A boss's effects drawn once while the dungeon is new (the Gloam Matriarch's since step 577, the Leviathan's since step 645), so none
## of them is built, compiled or loaded for the first time in the middle of the fight.
## One piece a frame, far under a pixel wide, at the feet of whoever the camera follows (a piece out of view is never drawn, so never
## compiled). What was drawn is then kept, hidden: a material nobody holds is thrown away, and built again on the next use.
## A boss fills `steps` in `_fill`; measure first (tools/matriarch_lab.gd's `frames`, tools/leviathan_lab.gd).

const TINY := 0.002
const SHOWN := 3                # frames each piece stays in view

var steps: Array = []
var done := 0
var _keep: Array = []           # materials and meshes of pieces that free themselves
var _shown: Array = []          # [node, frames left]


## The boss's pieces, one Callable each.
func _fill() -> void:
	pass


func _ready() -> void:
	scale = Vector3.ONE * TINY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_fill()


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


## The "parry now" ring (step 563): any red circle may show it.
func _parry_cue() -> void:
	var t := AttackTelegraph.new()
	var cue := t._make_cue()
	t.remove_child(cue)
	cue.top_level = false
	t.free()
	_show(cue)


## A one-shot particle burst, left to run long enough to be drawn.
func _burst(f: GPUParticles3D) -> void:
	add_child(f)
	f.emitting = true
	_shown.append([f, 30])
