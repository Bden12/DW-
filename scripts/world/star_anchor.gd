class_name StarAnchor
extends Node3D
## A fixed point the Starhook can grab (step 299, plan row R4-02; GDD 03 "Tools"): a blue-white glyph, blue
## because it is safe and friendly (art README). Anchors exist only where a region places them; normal fight
## rooms have none. `active` false hides it and makes it ungrabbable (the Sunlens, R4-03, reveals hidden ones).
## The node's position is the glyph's centre; the hook leaves you Tuning.HOOK_HANG_DROP m below it.

const GROUP := &"star_anchor"

var active := true:
	set(v):
		active = v
		if _mesh:
			_mesh.visible = v
var _mesh: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.56
	_mesh.mesh = s
	var m := StandardMaterial3D.new()
	var c := Color(0.75, 0.92, 1.0)
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	_mesh.material_override = m
	_mesh.visible = active
	add_child(_mesh)


func _process(delta: float) -> void:
	_t += delta
	if _mesh:
		_mesh.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 3.0))   # a slow pulse; the glyph never blinks red


## Where the player's feet go while hanging from this anchor.
func hang_point() -> Vector3:
	return global_position - Vector3(0, Tuning.HOOK_HANG_DROP, 0)
