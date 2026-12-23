class_name BellKit
extends RefCounted
## Bells, ropes and bronze for the Knellborn's floors (step 427): one outline turned on a lathe (the same one Tolmarrow's shell is cut from,
## tools/blender/monsters_knell.py BELL), drawn in green bronze. Meshes and materials are shared.

const BRONZE_SHADER := "res://scripts/visuals/shaders/verdigris.gdshader"
const AETHER := Color(0.35, 0.8, 1.0)
## [radius, height], outside from the crown to the lip, then back up inside. Lip radius 1.
const OUTLINE := [[0.0, 1.5], [0.2, 1.49], [0.42, 1.4], [0.57, 1.22], [0.64, 0.98], [0.7, 0.68], [0.78, 0.4], [0.9, 0.16], [1.0, 0.02], [0.98, -0.03],
	[0.92, -0.02], [0.8, 0.12], [0.68, 0.4], [0.6, 0.68], [0.54, 0.96], [0.47, 1.16], [0.34, 1.3], [0.0, 1.38]]
const SIDES := 24

static var _bell: ArrayMesh


static func bell() -> ArrayMesh:
	if _bell != null:
		return _bell
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OUTLINE.size() - 1:
		var a: Array = OUTLINE[i]
		var b: Array = OUTLINE[i + 1]
		for k in SIDES:
			var q := [_turned(a, k), _turned(a, k + 1), _turned(b, k + 1), _turned(b, k)]
			for t in [[0, 1, 2], [0, 2, 3]]:
				if q[t[0]].is_equal_approx(q[t[1]]) or q[t[1]].is_equal_approx(q[t[2]]) or q[t[0]].is_equal_approx(q[t[2]]):
					continue
				for j in t:
					st.add_vertex(q[j])
	st.index()
	st.generate_normals()
	_bell = st.commit()
	return _bell


static func _turned(p: Array, k: int) -> Vector3:
	var a := TAU * float(k % SIDES) / SIDES
	return Vector3(cos(a) * p[0], p[1], sin(a) * p[0])


## Green bronze. `glow`: how strongly the ring of aether in it shines (bells that can ring).
static func bronze(glow := 0.0, shade := 1.0) -> ShaderMaterial:
	return EnvMaterials.shader_material(BRONZE_SHADER, {"glow": glow, "shade": shade})


## A bronze material of its own, for a bell that lights up by itself.
static func own_bronze() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(BRONZE_SHADER)
	m.set_shader_parameter(&"glow", 0.0)
	return m


static func part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.scale = scale
	m.rotation = rot
	parent.add_child(m)
	return m


static func box(parent: Node3D, size: Vector3, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return part(parent, b, mat, at, Vector3.ONE, rot)


static func rod(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 7
	c.rings = 1
	var m := part(parent, c, mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	m.quaternion = Quaternion(Vector3.UP, up) if absf(up.y) < 0.9999 else Quaternion.IDENTITY
	return m


static func ring(parent: Node3D, r: float, thick: float, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - thick
	t.outer_radius = r + thick
	t.rings = 28
	t.ring_segments = 7
	return part(parent, t, mat, at, Vector3.ONE, rot)


static func wood() -> Material:
	return EnvMaterials.bark(Color(0.19, 0.15, 0.12))


static func rope() -> Material:
	return EnvMaterials.flat(Color(0.36, 0.3, 0.2))
