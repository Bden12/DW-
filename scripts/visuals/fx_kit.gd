class_name FxKit
extends RefCounted
## Step 179 (docs/PLAN-vfx.md): the parts every build-system effect is made of. One shader
## (`fx_erode.gdshader`) in three modes, a few cached meshes (a crossed ribbon through points, a flat
## ring, a shard, a soft puff) and `life()`, which runs the three phases every effect has (build-up
## grows the shape on an ease-out curve, impact holds it at full contrast, dissipation erodes it
## away), so no effect just pops in or stops. Everything frees itself with its root.
## EVOSHARD_NO_BUILDFX turns the effects that use it off (before/after renders, benchmarks).

const RIBBON := 0
const SOLID := 1
const PUFF := 2

static var enabled := not OS.has_environment("EVOSHARD_NO_BUILDFX")
static var _mats := {}
static var _ring: ArrayMesh
static var _shard: ArrayMesh
static var _puff: QuadMesh
static var _shell: SphereMesh
static var _ice_block: ArrayMesh
static var _ice_chunk: ArrayMesh
static var _spike: ArrayMesh
static var _frost: ImageTexture


## Step 597: while its alpha is above 0, everything a combo builds takes this hue (a reaction wearing another's look).
## ComboFx sets it round its own steps; `tinted` is where each colour passes.
static var recolor := Color(0, 0, 0, 0)


## `c` in the hue of `recolor`: as light and as see-through as before, so near-white stays near-white.
static func tinted(c: Color) -> Color:
	if recolor.a <= 0.0:
		return c
	return Color.from_hsv(recolor.h, minf(c.s * (0.5 + recolor.s * 0.7), 1.0), c.v, c.a)


static func mat(mode: int) -> ShaderMaterial:
	if not _mats.has(mode):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/visuals/shaders/fx_erode.gdshader")
		m.set_shader_parameter(&"mode", mode)
		_mats[mode] = m
	return _mats[mode]


## A piece of an effect under `root`: its mesh, mode and two colours (a near-white core, an edge).
static func part(root: Node3D, mesh: Mesh, mode: int, core: Color, edge: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(mode)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter(&"core_color", tinted(core))
	mi.set_instance_shader_parameter(&"edge_color", tinted(edge))
	mi.set_instance_shader_parameter(&"seed", randf() * 10.0)
	mi.set_instance_shader_parameter(&"reveal", 1.0)
	mi.set_instance_shader_parameter(&"erode", 0.0)
	root.add_child(mi)
	mi.position = pos
	return mi


## Runs the three phases on a part. build: seconds to grow (scale from `from` x its size on an
## ease-out curve, and a ribbon's `reveal` 0 -> 1); hold: seconds at full strength; fade: seconds
## to erode away (a ribbon also eats from its tail when `tail_out`; `sweep` false shows a ribbon whole
## from the start, for rings that should grow rather than wipe round). `move` drifts it by that much
## over its whole life (ease-out), `spin` turns it (radians about its own Y).
static func life(mi: Node3D, build: float, hold: float, fade: float, from := 1.0, move := Vector3.ZERO,
		spin := 0.0, tail_out := false, sweep := true) -> void:
	var size := mi.scale
	var start := mi.position
	var rot := mi.rotation.y
	var total := build + hold + fade
	var mi_ref: WeakRef = weakref(mi)
	var step := func(t: float) -> void:
		var m = mi_ref.get_ref()
		if m == null:
			return
		var b := clampf(t / maxf(build, 0.001), 0.0, 1.0)
		var grow := 1.0 - pow(1.0 - b, 3.0)                 # fast, then slow: the eye reads the final size
		var f := clampf((t - build - hold) / maxf(fade, 0.001), 0.0, 1.0)
		var all := clampf(t / maxf(total, 0.001), 0.0, 1.0)
		m.scale = size * lerpf(from, 1.0, grow)
		m.position = start + move * (1.0 - pow(1.0 - all, 2.0))
		if spin != 0.0:
			m.rotation.y = rot + spin * (1.0 - pow(1.0 - all, 2.0))
		var g := m as GeometryInstance3D
		g.set_instance_shader_parameter(&"reveal", grow * 1.06 if sweep else 1.1)
		g.set_instance_shader_parameter(&"erode", f * f * 0.95 + (0.05 if f > 0.0 else 0.0))
		if tail_out:
			g.set_instance_shader_parameter(&"tail", f)
	step.call(0.0)
	mi.create_tween().tween_method(step, 0.0, total, total)


## A root that frees itself after `secs`.
static func root_at(parent: Node, at: Vector3, secs: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	root.get_tree().create_timer(secs, false).timeout.connect(root.queue_free)
	return root


## A ribbon through `pts` (local space), `width` wide, drawn as two strips crossed at right angles so
## it reads from any camera. UV.x runs along it (0 at the first point), UV.y across. `taper` > 0
## thins both ends like a crescent (a slash); 0 keeps it even (a bolt).
static func ribbon(pts: Array, width: float, taper := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var lens := [0.0]
	for i in range(1, n):
		lens.append(lens[i - 1] + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var total := maxf(lens[n - 1], 0.001)
	for strip in 2:
		var prev_side := Vector3.ZERO
		for i in n - 1:
			var quad := []
			for j in [i, i + 1]:
				var p: Vector3 = pts[j]
				var along: Vector3 = (pts[mini(j + 1, n - 1)] - pts[maxi(j - 1, 0)]).normalized()
				var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
				if strip == 1:
					side = side.cross(along).normalized()
				if prev_side != Vector3.ZERO and side.dot(prev_side) < 0.0:
					side = -side
				prev_side = side
				var u: float = lens[j] / total
				var w := width * (pow(sin(PI * clampf(u, 0.0, 1.0)), 0.6) * taper + (1.0 - taper)) * 0.5
				quad.append([p - side * w, p + side * w, u])
			var a: Array = quad[0]
			var b: Array = quad[1]
			for v in [[a[0], Vector2(a[2], 0)], [a[1], Vector2(a[2], 1)], [b[1], Vector2(b[2], 1)],
					[a[0], Vector2(a[2], 0)], [b[1], Vector2(b[2], 1)], [b[0], Vector2(b[2], 0)]]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
	return st.commit()


## Points of a jagged bolt from a to b (`kinks` bends, each pushed up to `jit` sideways).
static func bolt_points(a: Vector3, b: Vector3, kinks := 5, jit := 0.3) -> Array:
	var pts := [a]
	for i in range(1, kinks):
		var t := float(i) / kinks
		pts.append(a.lerp(b, t) + Vector3(randf_range(-jit, jit), randf_range(-jit, jit) * 0.6, randf_range(-jit, jit)))
	pts.append(b)
	return pts


## Points of an arc from a to b that bows `lift` upward (and `side` sideways) in the middle.
static func arc_points(a: Vector3, b: Vector3, lift: float, side := Vector3.ZERO, segs := 10) -> Array:
	var pts := []
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(a.lerp(b, t) + (Vector3.UP * lift + side) * sin(PI * t))
	return pts


## A flat ring of radius 1 on the ground (UV.x around, UV.y from the inner to the outer edge).
static func ring() -> ArrayMesh:
	if _ring == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 40
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var u0 := float(i) / segs
			var u1 := float(i + 1) / segs
			var p := func(a: float, r: float) -> Vector3: return Vector3(cos(a) * r, 0, sin(a) * r)
			for v in [[p.call(a0, 0.72), Vector2(u0, 0)], [p.call(a0, 1.0), Vector2(u0, 1)], [p.call(a1, 1.0), Vector2(u1, 1)],
					[p.call(a0, 0.72), Vector2(u0, 0)], [p.call(a1, 1.0), Vector2(u1, 1)], [p.call(a1, 0.72), Vector2(u1, 0)]]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
		_ring = st.commit()
	return _ring


## A four-sided crystal shard, 1 m long along +Z from the origin.
static func shard() -> ArrayMesh:
	if _shard == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var back := Vector3(0, 0, 0)
		var tip := Vector3(0, 0, 1)
		var ring_pts := [Vector3(0.13, 0, 0.3), Vector3(0, 0.1, 0.3), Vector3(-0.13, 0, 0.3), Vector3(0, -0.1, 0.3)]
		for i in 4:
			var a: Vector3 = ring_pts[i]
			var b: Vector3 = ring_pts[(i + 1) % 4]
			for v in [tip, b, a, back, a, b]:
				st.add_vertex(v)
		st.generate_normals()
		_shard = st.commit()
	return _shard


static func puff() -> QuadMesh:
	if _puff == null:
		_puff = QuadMesh.new()
		_puff.size = Vector2(1, 1)
	return _puff


## A low sphere for a shell over a body (radius 1).
static func shell() -> SphereMesh:
	if _shell == null:
		_shell = SphereMesh.new()
		_shell.radius = 1.0
		_shell.height = 2.0
		_shell.radial_segments = 16
		_shell.rings = 8
	return _shell


## Step 565: a rough crystal of ice round a body (radius about 1): flat facets, an uneven skin.
static func ice_block() -> ArrayMesh:
	if _ice_block == null:
		_ice_block = _facets(1, 0.2, 7)
	return _ice_block


## A broken lump of it: twenty flat faces, no two the same.
static func ice_chunk() -> ArrayMesh:
	if _ice_chunk == null:
		_ice_chunk = _facets(0, 0.45, 3)
	return _ice_chunk


## A ball of triangles (an icosahedron, split `splits` times), each corner pushed in or out by up to `rough`,
## with flat faces. The same every run (`salt`).
static func _facets(splits: int, rough: float, salt: int) -> ArrayMesh:
	var p := (1.0 + sqrt(5.0)) / 2.0
	var corners: Array[Vector3] = []
	for v in [[-1, p, 0], [1, p, 0], [-1, -p, 0], [1, -p, 0], [0, -1, p], [0, 1, p], [0, -1, -p], [0, 1, -p],
			[p, 0, -1], [p, 0, 1], [-p, 0, -1], [-p, 0, 1]]:
		corners.append(Vector3(v[0], v[1], v[2]).normalized())
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for n in splits:
		var next := []
		for f in faces:
			var m := []
			for i in 3:
				m.append(corners.size())
				corners.append((corners[f[i]] + corners[f[(i + 1) % 3]]).normalized())
			next.append_array([[f[0], m[0], m[2]], [f[1], m[1], m[0]], [f[2], m[2], m[1]], [m[0], m[1], m[2]]])
		faces = next
	# Corners at the same place get the same push, so the skin stays closed.
	var pushed: Array[Vector3] = []
	for c in corners:
		var key := Vector3i((c * 1000.0).round())
		var r := float(hash([key, salt]) % 1000) / 1000.0
		pushed.append(c * (1.0 + (r - 0.5) * 2.0 * rough))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f in faces:
		for i in [0, 2, 1]:   # clockwise seen from outside: Godot's front face
			st.add_vertex(pushed[f[i]])
	st.generate_normals()
	return st.commit()


## A five-sided ice spike standing on the origin, 1 m tall along +Y.
static func spike() -> ArrayMesh:
	if _spike == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var tip := Vector3(0.02, 1.0, -0.015)
		var foot: Array[Vector3] = []
		for i in 5:
			var a := TAU * i / 5.0
			var r := 0.11 if i % 2 else 0.15
			foot.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		for i in 5:
			for v in [tip, foot[i], foot[(i + 1) % 5]]:
				st.add_vertex(v)
		st.generate_normals()
		_spike = st.commit()
	return _spike


## A sheet of frost seen from above: a thin ragged film, ferns of crystal growing out from the middle and
## grains of rime. Drawn once, in code.
static func frost_texture() -> ImageTexture:
	if _frost != null:
		return _frost
	const SIZE := 192
	const MID := SIZE / 2.0
	var noise := FastNoiseLite.new()
	noise.seed = 565
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var r := Vector2(x - MID, y - MID).length() / MID
			var n := noise.get_noise_2d(x, y)
			var rim := 1.0 - smoothstep(0.55, 0.92, r + n * 0.42)
			var a := rim * clampf(0.34 + noise.get_noise_2d(x * 3.1, y * 3.1) * 0.5, 0.08, 0.7)
			img.set_pixel(x, y, Color(0.9, 0.96, 1.0, a))
	var rng := RandomNumberGenerator.new()
	rng.seed = 565
	for i in 15:
		var ang := TAU * (i + rng.randf_range(-0.3, 0.3)) / 15.0
		_fern(img, rng, Vector2(MID, MID), ang, MID * rng.randf_range(0.6, 0.92), 1)
	for i in 260:
		var at := Vector2(MID, MID) + Vector2.from_angle(rng.randf() * TAU) * MID * sqrt(rng.randf()) * 0.82
		_dot(img, at, rng.randf_range(0.35, 0.95))
	img.generate_mipmaps()
	_frost = ImageTexture.create_from_image(img)
	return _frost


static func _fern(img: Image, rng: RandomNumberGenerator, from: Vector2, ang: float, length: float, depth: int) -> void:
	var at := from
	var i := 0
	while i < int(length):
		var share := float(i) / length
		at += Vector2.from_angle(ang)
		_dot(img, at, lerpf(0.95, 0.25, share))
		if depth > 0 and i % 9 == 8:
			for side in [-1.0, 1.0]:
				_fern(img, rng, at, ang + side * 1.05, length * (1.0 - share) * 0.42, depth - 1)
		ang += rng.randf_range(-0.05, 0.05)
		i += 1


static func _dot(img: Image, at: Vector2, alpha: float) -> void:
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
		var p: Vector2i = Vector2i(at) + d
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			var k := alpha if d == Vector2i.ZERO else alpha * 0.5
			var c := img.get_pixelv(p)
			img.set_pixelv(p, Color(1.0, 1.0, 1.0, maxf(c.a, k)))


## How tall and wide a target is (body height, hit radius), with sane defaults for plain nodes.
static func body_of(n: Node) -> Vector2:
	if n is Combatant:
		return Vector2(maxf(float(n.get("_body_height")), 0.8), maxf((n as Combatant).hit_radius(), 0.35))
	return Vector2(1.4, 0.5)
