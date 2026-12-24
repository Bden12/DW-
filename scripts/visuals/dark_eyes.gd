class_name DarkEyes
extends RefCounted
## The glints of an enemy the Hush hides (step 451, GDD 20): a soft point of light on each eye, big enough to read from the game camera.
## Sat on the model's own eyes (its "eye" surfaces), so they turn with the head and are hidden when it looks away. Drawn after the Hush.

const SHADER := "res://scripts/visuals/shaders/dark_eye.gdshader"
const SIZE := 0.26
const OUT := 0.05                 # metres in front of the eye, clear of the lid

static var _spots := {}           # mesh -> Array[Vector3]: worked out once a mesh


## Where the eyes are on `mesh`, one a side ([] if it has none).
static func spots(mesh: Mesh) -> Array:
	if _spots.has(mesh):
		return _spots[mesh]
	var sum := [Vector3.ZERO, Vector3.ZERO]
	var n := [0, 0]
	for s in mesh.get_surface_count():
		var src := mesh.surface_get_material(s)
		if src == null or not src.resource_name in ["eye", "fox_eyes"]:   # fox_eyes: the painted player forms (step 505)
			continue
		for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var side := 0 if v.x > 0.0 else 1
			sum[side] += v
			n[side] += 1
	var out: Array = []
	for side in 2:
		if n[side] > 0:
			var at: Vector3 = sum[side] / n[side]
			out.append(at + Vector3(at.x, 0.0, at.z).normalized() * OUT)
	_spots[mesh] = out
	return out


## A glint on every eye of `model`, in `color`, dark until `show`.
static func build(model: Node3D, color: Color) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for at: Vector3 in spots(mi.mesh):
			var g := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * SIZE
			g.mesh = q
			var m := ShaderMaterial.new()
			m.shader = load(SHADER)
			m.set_shader_parameter(&"color", color)
			m.set_shader_parameter(&"look", Vector3(at.x, 0.0, at.z).normalized())
			g.material_override = m
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.position = at
			g.visible = false
			mi.add_child(g)
			out.append(g)
	return out


static func show(glints: Array[MeshInstance3D], k: float) -> void:
	for g in glints:
		g.visible = k > 0.01
		(g.material_override as ShaderMaterial).set_shader_parameter(&"power", k)
