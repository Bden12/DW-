class_name ShellPlate
extends Node3D
## Step 311 (PLAN-region4 R4-06): the Starshell Sentinel's shell, torn off by the Starhook's pull. A light object
## (group `hook_light`, the pull's other kind of target): it flies to the puller's feet in FLY_TIME s, rests,
## and fades after `life` s as the shell regrows. It is scenery: it never hurts and never blocks.

const GROUP := &"hook_light"
const FLY_TIME := 0.35

var _from := Vector3.ZERO
var _puller: Node3D
var _t := 0.0
var _life := 4.0
var landed := false


static func fly(parent: Node, from: Vector3, puller: Node3D, life: float) -> ShellPlate:
	var p := ShellPlate.new()
	p._from = from
	p._puller = puller
	p._life = life
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	add_to_group(GROUP)
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.7, 0.12, 0.5)
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.84, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.75, 1.0)
	mat.emission_energy_multiplier = 0.6
	m.material_override = mat
	add_child(m)


func _process(delta: float) -> void:
	_t += delta
	if _t < FLY_TIME and is_instance_valid(_puller):
		var rest := _puller.global_position + Vector3(0, 0.1, 0)
		global_position = _from.lerp(rest, smoothstep(0.0, 1.0, _t / FLY_TIME))
		rotation.y += delta * 14.0
	else:
		landed = true
	if _t >= _life:
		queue_free()
