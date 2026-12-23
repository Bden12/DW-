class_name BarrowKit
extends RefCounted
## Fieldstone, wattle, bone and ghost-light for the Wether Barrow (step 434): what a shepherds' burial mound is made of. Meshes and materials are
## shared; BellKit places the parts.

const GHOST := Color(0.62, 0.86, 1.0)      # the lost flock's light: safe, so blue
const SAP := Color(0.62, 1.0, 0.35)        # clean sap
const ROT := Color(0.42, 0.34, 0.16)       # what clots in the galls
const CHALK := Color(0.62, 0.6, 0.53)

static var _ball: SphereMesh
static var _slab: Array[ArrayMesh] = []
static var _ghost: StandardMaterial3D
static var _wraith: StandardMaterial3D


static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 0.5
		_ball.height = 1.0
		_ball.radial_segments = 12
		_ball.rings = 7
	return _ball


static func stone(shade := 1.0) -> Material:
	return EnvMaterials.stone_wall(CHALK * shade, Color(0.3, 0.38, 0.2), GHOST, 9.0, 0.0, 4)


## Kerbstones let into the floor: worn bare, no turf on top.
static func kerb(shade := 1.0) -> Material:
	return EnvMaterials.flat(CHALK * shade)


## The dead that Bellwether drives at you: red, because they hurt (the pale ones are friends).
static func wraith() -> StandardMaterial3D:
	if _wraith == null:
		_wraith = ghost().duplicate()
		_wraith.albedo_color = Color(0.42, 0.04, 0.07, 0.85)
		_wraith.emission = Color(1.0, 0.16, 0.14)
		_wraith.emission_energy_multiplier = 0.45
	return _wraith


## A puzzle's words: read from the pulled-back puzzle camera too, where an ordinary label has faded out.
static func sign_text(parent: Node3D, text: String, color: Color, height: float, size := 48) -> Label3D:
	var l := Interactable.label(parent, text, color, height, size)
	l.visibility_range_end = 0.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return l


static func turf() -> Material:
	return EnvMaterials.flat(Color(0.24, 0.31, 0.14))


static func bone() -> Material:
	return EnvMaterials.flat(Color(0.78, 0.74, 0.62))


static func wool() -> Material:
	return EnvMaterials.flat(Color(0.66, 0.63, 0.55))


static func root() -> Material:
	return EnvMaterials.bark(Color(0.27, 0.2, 0.13))


## Light with a body: what the flock is made of now.
static func ghost() -> StandardMaterial3D:
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.albedo_color = Color(GHOST.r * 0.35, GHOST.g * 0.4, GHOST.b * 0.5, 0.7)
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.emission_enabled = true
		_ghost.emission = GHOST
		_ghost.emission_energy_multiplier = 0.38
		_ghost.rim_enabled = true
		_ghost.rim = 0.8
		_ghost.cull_mode = BaseMaterial3D.CULL_BACK
	return _ghost


## A rough upright stone: a box whose corners are pushed about, wider at the foot. `k` picks one of six.
static func menhir(k: int) -> ArrayMesh:
	while _slab.size() < 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = 90 + _slab.size() * 17
		var rows := [[0.0, 1.0], [0.35, 1.04], [0.72, 0.9], [0.93, 0.66], [1.0, 0.36]]
		var pts := []
		var lean := rng.randf_range(-0.07, 0.07)
		for r in rows:
			var ring := []
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				var sq := 1.0 / maxf(absf(cos(a)), absf(sin(a)))
				var w: float = 0.5 * r[1] * lerpf(1.0, sq, 0.72) * rng.randf_range(0.9, 1.06)
				ring.append(Vector3(cos(a) * w + lean * r[0], r[0] + (rng.randf_range(-0.03, 0.03) if r[0] > 0.0 else 0.0), sin(a) * w * 0.55))
			pts.append(ring)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for r in pts.size() - 1:
			for i in 8:
				var j := (i + 1) % 8
				for v in [pts[r][i], pts[r + 1][j], pts[r][j], pts[r][i], pts[r + 1][i], pts[r + 1][j]]:
					st.add_vertex(v)
		var top: Array = pts[-1]
		var mid := Vector3(lean, 1.02, 0)
		for i in 8:
			for v in [top[i], mid, top[(i + 1) % 8]]:
				st.add_vertex(v)
		st.generate_normals()
		_slab.append(st.commit())
	return _slab[k % 6]


static func upright(parent: Node3D, at: Vector3, size: Vector3, k: int, yaw := 0.0, tilt := 0.0, mat: Material = null) -> MeshInstance3D:
	return BellKit.part(parent, menhir(k), mat if mat != null else stone(), at, size, Vector3(tilt, yaw, 0))


## Two uprights and a capstone: how every way out of a chamber is made.
static func trilithon(parent: Node3D, at: Vector3, wide: float, high: float, yaw: float, k := 0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	for s in [-1.0, 1.0]:
		upright(n, Vector3(s * wide * 0.5, 0, 0), Vector3(1.0, high, 1.5), k + int(s) + 1)
	upright(n, Vector3(-wide * 0.5 - 0.75, high + 0.28, 0), Vector3(0.85, wide + 1.5, 1.7), k + 3).rotation = Vector3(0, 0, -PI * 0.5)
	return n


## A wattle hurdle from `a` to `b`: stakes with withies woven between.
static func hurdle(parent: Node3D, a: Vector3, b: Vector3, high := 1.05) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var d := b - a
	var len := d.length()
	var count := maxi(2, roundi(len / 0.8) + 1)
	var dir := d.normalized()
	var side := dir.cross(Vector3.UP)
	for i in count:
		var p := a + d * (float(i) / (count - 1))
		BellKit.rod(n, p, p + Vector3(0, high + 0.14 * ((i * 7) % 3), 0), 0.055, root())
	for row in 4:
		var y := 0.2 + (high - 0.3) * row / 3.0
		for i in count - 1:
			var s := 0.07 if (i + row) % 2 == 0 else -0.07
			var p0 := a + d * (float(i) / (count - 1)) + Vector3(0, y, 0) + side * s
			var p1 := a + d * (float(i + 1) / (count - 1)) + Vector3(0, y, 0) - side * s
			BellKit.rod(n, p0, p1, 0.045, EnvMaterials.flat(Color(0.42, 0.33, 0.2)))
	return n


## A sheep's skull with its curled horns, facing -z.
static func skull(parent: Node3D, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	parent.add_child(n)
	var b := bone()
	BellKit.part(n, ball(), b, Vector3(0, 0.16, 0.02), Vector3(0.3, 0.27, 0.36))
	BellKit.part(n, ball(), b, Vector3(0, 0.1, -0.24), Vector3(0.18, 0.17, 0.42), Vector3(-0.15, 0, 0))
	for s in [-1.0, 1.0]:
		BellKit.part(n, ball(), EnvMaterials.flat(Color(0.05, 0.05, 0.05)), Vector3(s * 0.12, 0.17, -0.1), Vector3(0.09, 0.09, 0.1))
		var prev := Vector3(s * 0.1, 0.28, 0.04)
		for i in 7:
			var a := 0.5 + i * 0.75
			var r := 0.24 - 0.02 * i
			var p := Vector3(s * (0.22 + 0.035 * i), 0.16 + cos(a) * r, 0.12 + sin(a) * r)
			BellKit.rod(n, prev, p, 0.075 - 0.008 * i, EnvMaterials.flat(Color(0.5, 0.43, 0.31)))
			prev = p
	return n


## A lamb of light, nose to -z, standing on the floor: fleece, head, ears, four legs. Returns [body node, the legs].
static func lamb(parent: Node3D, size := 1.0, mat: Material = null) -> Array:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	parent.add_child(n)
	var g: Material = mat if mat != null else ghost()
	for q in [[Vector3(0, 0.56, 0.08), Vector3(0.56, 0.5, 0.78)], [Vector3(0.12, 0.66, -0.12), Vector3(0.36, 0.34, 0.38)], [Vector3(-0.13, 0.66, 0.14), Vector3(0.38, 0.36, 0.4)],
			[Vector3(0.1, 0.68, 0.32), Vector3(0.36, 0.34, 0.34)], [Vector3(0, 0.62, 0.5), Vector3(0.2, 0.2, 0.22)], [Vector3(0, 0.8, -0.42), Vector3(0.27, 0.27, 0.36)],
			[Vector3(0, 0.92, -0.34), Vector3(0.24, 0.16, 0.22)]]:
		BellKit.part(n, ball(), g, q[0], q[1])
	for s in [-1.0, 1.0]:
		BellKit.part(n, ball(), g, Vector3(s * 0.2, 0.84, -0.33), Vector3(0.24, 0.07, 0.12), Vector3(0, 0, -s * 0.45))
		BellKit.part(n, ball(), EnvMaterials.flat(Color(0.05, 0.12, 0.2)), Vector3(s * 0.1, 0.84, -0.54), Vector3(0.05, 0.07, 0.05))
	var legs := []
	for z in [-0.18, 0.34]:
		for s in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(s * 0.16, 0.42, z)
			n.add_child(hip)
			BellKit.rod(hip, Vector3.ZERO, Vector3(0, -0.4, 0), 0.05, g)
			legs.append(hip)
	return [n, legs]
