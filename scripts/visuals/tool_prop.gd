class_name ToolProp
extends RefCounted
## The two tools as things you can hold (step 558): the Starhook on its altar and both of them in their films (ToolFilm).
## Built in code, about 0.5 m across at size 1, the middle at the origin, +Y up. Silver and star-blue for the hook, gilt and sunlight
## for the lens, as on the HUD (UiIcon "hook" and "lens").

const LAYER := 2                # its render layer: a lamp hung in it leaves it out of its cull mask, or it burns white
const SILVER := Color(0.72, 0.77, 0.86)
const STAR := Color(0.6, 0.86, 1.0)
const GILT := Color(0.92, 0.68, 0.28)
const SUN := Color(1.0, 0.84, 0.45)


static func of(id: StringName, size := 1.0) -> Node3D:
	return lens(size) if id == ToolItem.SUNLENS else hook(size)


## A grapple: three barbed claws round a star of light, a collar and an eye for the line.
static func hook(size := 1.0) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	var silver := _metal(SILVER)
	var claw := _claw()
	for i in 3:
		_part(n, claw, silver).rotation.y = TAU * i / 3.0
	var band := TorusMesh.new()
	band.inner_radius = 0.055
	band.outer_radius = 0.095
	band.rings = 20
	band.ring_segments = 8
	_part(n, band, _metal(GILT)).position.y = -0.12
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.045
	shaft.bottom_radius = 0.03
	shaft.height = 0.24
	shaft.radial_segments = 10
	_part(n, shaft, silver).position.y = -0.2
	var eye := _part(n, band, silver)
	eye.scale = Vector3.ONE * 0.75
	eye.rotation.x = PI * 0.5
	eye.position.y = -0.37
	var core := _part(n, _star(0.13, 0.05), EnvMaterials.flat(STAR, STAR, 1.5, 0.2))
	core.name = "Core"
	core.position.y = 0.09
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## A glass in a gilt ring with eight rays, on a short grip.
static func lens(size := 1.0) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	var gilt := _metal(GILT)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.185
	ring.outer_radius = 0.235
	ring.rings = 36
	ring.ring_segments = 8
	_part(n, ring, gilt).rotation.x = PI * 0.5
	for i in 8:
		var ray := CylinderMesh.new()
		ray.top_radius = 0.0
		ray.bottom_radius = 0.034
		ray.height = 0.14 if i % 2 == 0 else 0.085
		ray.radial_segments = 4
		var a := TAU * i / 8.0
		var m := _part(n, ray, gilt)
		m.position = Vector3(sin(a), cos(a), 0.0) * (0.225 + ray.height * 0.5)
		m.rotation.z = -a
	var disc := SphereMesh.new()
	disc.radius = 0.19
	disc.height = 0.38
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(SUN, 0.62)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.emission_enabled = true
	glass.emission = SUN
	glass.emission_energy_multiplier = 1.5
	var g := _part(n, disc, glass)
	g.name = "Core"
	g.scale.z = 0.24
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grip := CylinderMesh.new()
	grip.top_radius = 0.032
	grip.bottom_radius = 0.026
	grip.height = 0.24
	grip.radial_segments = 8
	_part(n, grip, _metal(Color(0.32, 0.22, 0.16))).position.y = -0.42
	return n


static func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.35      # there is little to mirror at night: more would only turn it black
	m.roughness = 0.32
	m.rim_enabled = true
	m.rim = 0.5
	return m


static func _part(on: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = LAYER
	m.material_override = mat
	on.add_child(m)
	return m


## One claw, in the XY plane: out from the collar, up and round, its point turned in and back down like a hook's barb.
static func _claw() -> ArrayMesh:
	var line := PackedVector2Array([Vector2(0.03, -0.12), Vector2(0.13, -0.08), Vector2(0.23, 0.02), Vector2(0.28, 0.15), Vector2(0.26, 0.27),
		Vector2(0.18, 0.34), Vector2(0.12, 0.3)])
	var thick := [0.03, 0.036, 0.038, 0.036, 0.03, 0.02, 0.002]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var last := PackedVector3Array()
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var out := Vector3(-d.y, d.x, 0.0)
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.append(Vector3(line[i].x, line[i].y, 0.0) + (out * cos(a) + Vector3.BACK * sin(a) * 0.75) * float(thick[i]))
		if i > 0:
			for s in sides:
				var j := (s + 1) % sides
				for p in [last[s], ring[s], last[j], last[j], ring[s], ring[j]]:
					st.add_vertex(p)
		last = ring
	st.index()
	st.generate_normals()
	return st.commit()


## An eight-pointed solid: six long points of light.
static func _star(r: float, waist: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var mid := Vector3(x, y, z) * waist * 0.6
				var tips := [Vector3(x * r, 0, 0), Vector3(0, y * r, 0), Vector3(0, 0, z * r)]
				for i in 3:
					var a: Vector3 = tips[i]
					var b: Vector3 = tips[(i + 1) % 3]
					var tri := [mid, b, a] if x * y * z > 0.0 else [mid, a, b]
					for v in tri:
						st.add_vertex(v)
	st.generate_normals()
	return st.commit()
