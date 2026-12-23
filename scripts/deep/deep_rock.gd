class_name DeepRock
extends RefCounted
## Turns a TileLayout into a cave (step 402, GDD 20): one continuous skin of rock over every solid cell near the
## floor, instead of a box per wall. The text map stays the truth for walking (flat floor, box colliders on the cell
## edges); the skin rises at those edges, with rounded corners, ledges and an uneven top, so what you see and what
## stops you agree to within about EDGE_WOBBLE. Also bakes the floor shader's mask. Same layout + seed, same cave.

const STEP := 0.4            # mesh grid (m)
const REACH := 7.0           # how far back from the floor the skin goes; past it is the dark
const EDGE_WOBBLE := 0.4     # the face wanders this far round the cell edge at most
const FILLET := 1.7          # inner corners are filled to this radius
const TALL := 3.5            # the face's height on the far side of a room
const LOW := 1.5             # and on the camera's side, so it never hides the floor behind it
const MASK_RES := 0.5        # metres per mask pixel
const FAR := 99.0
const PIPE := 0.62           # the Basalt Organ (step 446): the skin is six-sided columns this wide (corner to middle), on the floor shader's grid
const CHAMFER := 0.06

var pipes := false           # set before `build`: columns instead of one skin

var layout: TileLayout
var _skin := PackedFloat32Array()             # the built skin's heights, STEP apart
var _near: Array[PackedVector2Array] = []   # per cell: the floor cells within two of it (their centres)


func _init(p_layout: TileLayout) -> void:
	layout = p_layout
	for r in layout.height:
		for c in layout.width:
			var l := PackedVector2Array()
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					if layout.is_floor(c + dc, r + dr):
						var o := layout.center(c + dc, r + dr)
						l.append(Vector2(o.x, o.z))
			_near.append(l)


## Signed distance (m) from (x, z) to the rock's edge: + inside the rock, - out on the floor.
func edge_distance(x: float, z: float) -> float:
	var c := layout.cell_of(Vector3(x, 0, z))
	if c.x < 0 or c.y < 0 or c.x >= layout.width or c.y >= layout.height:
		return FAR
	if _near[c.y * layout.width + c.x].is_empty():
		return FAR
	var h := TileLayout.CELL * 0.5
	if layout.is_floor(c.x, c.y):
		var mid := layout.center_v(c)
		var l := Vector2(x - mid.x, z - mid.z)
		var sx := FAR
		var sz := FAR
		if not layout.is_floor(c.x + 1, c.y):
			sx = h - l.x
		if not layout.is_floor(c.x - 1, c.y):
			sx = minf(sx, h + l.x)
		if not layout.is_floor(c.x, c.y + 1):
			sz = h - l.y
		if not layout.is_floor(c.x, c.y - 1):
			sz = minf(sz, h + l.y)
		if sx < FILLET and sz < FILLET:
			return Vector2(FILLET - sx, FILLET - sz).length() - FILLET
		var d := minf(sx, sz)
		for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:   # corners met diagonally
			if not layout.is_floor(c.x + int(q.x), c.y + int(q.y)):
				d = minf(d, (q * h - l).length())
		return -minf(d, h)
	var best := FAR
	for o in _near[c.y * layout.width + c.x]:
		best = minf(best, Vector2(maxf(absf(x - o.x) - h, 0.0), maxf(absf(z - o.y) - h, 0.0)).length())
	return best


## The skin, as strips of `band` map rows from the north (each its own mesh, so the far ones are not drawn).
## `seed_value` moves the noise.
func build(seed_value: int, band: int) -> Array[ArrayMesh]:
	var b := layout.bounds()
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.11
	n.fractal_octaves = 3
	var cut := FastNoiseLite.new()      # hard-edged blocks for the faces
	cut.seed = seed_value + 7
	cut.noise_type = FastNoiseLite.TYPE_CELLULAR
	cut.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	cut.frequency = 0.38
	var nx := int(b.size.x / STEP) + 1
	var nz := int(b.size.y / STEP) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	hs.fill(-0.4)
	var ds := PackedFloat32Array()
	ds.resize(nx * nz)
	for j in nz:
		for i in nx:
			ds[j * nx + i] = edge_distance(b.position.x + i * STEP, b.position.y + j * STEP)
	for j in nz:
		for i in nx:
			var x := b.position.x + i * STEP
			var z := b.position.y + j * STEP
			var d := ds[j * nx + i]
			if d < -1.0 or d > REACH + 1.0:
				continue
			var big := n.get_noise_2d(x, z)
			var block := cut.get_noise_2d(x, z)
			d += big * EDGE_WOBBLE * 0.9 + block * EDGE_WOBBLE * 0.35 - 0.05
			if d <= -0.15:
				continue
			# On the camera's side of the floor (the floor lies north of this rock) the face stays low.
			var near_side := smoothstep(-0.3, 1.2, ds[mini(j + 4, nz - 1) * nx + i] - ds[maxi(j - 4, 0) * nx + i])   # 1.6 m either way
			var tall := lerpf(TALL, LOW, near_side) * (1.0 + 0.28 * big + 0.14 * block)
			var u := clampf((d + 0.15) / 1.15, 0.0, 1.0)
			var h := tall * pow(u, 0.62)
			var shelf := 0.8 + 0.25 * block     # the face climbs in uneven ledges
			h = lerpf(h, (floorf(h / shelf) + smoothstep(0.45, 1.0, fposmod(h / shelf, 1.0))) * shelf, 0.6)
			h += maxf(d - 1.0, 0.0) * lerpf(0.42, 0.1, near_side) * (1.0 + big)   # the roof's shoulder
			h += n.get_noise_2d(x * 3.7 + 90.0, z * 3.7) * 0.28 * u
			hs[j * nx + i] = h
	_skin = hs
	if pipes:
		return _build_pipes(b, nx, nz, ds, band, seed_value)
	var out: Array[ArrayMesh] = []
	var step := int(band * TileLayout.CELL / STEP)
	var from := 0
	while from < nz - 1:
		var m := _strip(b, nx, nz, hs, ds, from, mini(from + step, nz - 1))
		if m != null:
			out.append(m)
		from += step
	return out


## The middles of the six-sided cells inside `b`: two square lattices, one in the gaps of the other (deep_marks' `hex` finds the same).
static func pipe_cells(b: Rect2) -> PackedVector2Array:
	var s := Vector2(sqrt(3.0) * PIPE, 3.0 * PIPE)
	var out := PackedVector2Array()
	for half: float in [0.0, 0.5]:
		for j in range(floori(b.position.y / s.y), ceili(b.end.y / s.y) + 1):
			for i in range(floori(b.position.x / s.x), ceili(b.end.x / s.x) + 1):
				var c := Vector2((i + half) * s.x, (j + half) * s.y)
				if b.has_point(c):
					out.append(c)
	return out


## The same cave in columns: each stands as high as the skin would, in steps, its top chamfered where you come near it.
func _build_pipes(b: Rect2, nx: int, nz: int, ds: PackedFloat32Array, band: int, seed_value: int) -> Array[ArrayMesh]:
	var smooth := _skin.duplicate()
	var tall := {}                       # cell middle, rounded to cm -> height
	var key := func(c: Vector2) -> Vector2i: return Vector2i(roundi(c.x * 100.0), roundi(c.y * 100.0))
	var cells := pipe_cells(b)
	for c in cells:
		var k := clampi(roundi((c.y - b.position.y) / STEP), 0, nz - 1) * nx + clampi(roundi((c.x - b.position.x) / STEP), 0, nx - 1)
		if ds[k] < 0.22 or ds[k] > REACH:      # its near corners then reach about the cell's edge, where the wall is
			continue
		var luck := (absi(hash([seed_value, key.call(c)])) % 1000) / 999.0
		var h: float = maxf(smooth[k], 0.25)
		if ds[k] < 1.3 and luck < 0.34:      # a broken one here and there at the foot: a step, not a wall
			h *= 0.25 + luck
		h = maxf(roundf(h / 0.34) * 0.34, 0.34) + (luck - 0.5) * 0.24
		tall[key.call(c)] = h
	_skin.fill(-0.4)
	for j in nz:                         # what `height` answers with: the column over each point
		for i in nx:
			var p := Vector2(b.position.x + i * STEP, b.position.y + j * STEP)
			_skin[j * nx + i] = tall.get(key.call(pipe_at(p)), -0.4)
	var bands := {}
	for c in cells:
		var h: float = tall.get(key.call(c), -1.0)
		if h > 0.0:
			var row := int((c.y - b.position.y) / (band * TileLayout.CELL))
			if not bands.has(row):
				bands[row] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
			_pipe(bands[row], c, h, tall, key, (absi(hash([key.call(c), 3])) % 1000) / 999.0)
	var out: Array[ArrayMesh] = []
	for row in bands:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = bands[row].v
		arr[Mesh.ARRAY_NORMAL] = bands[row].n
		arr[Mesh.ARRAY_COLOR] = bands[row].c
		arr[Mesh.ARRAY_INDEX] = bands[row].i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.append(m)
	return out


## The middle of the cell `p` is in.
static func pipe_at(p: Vector2) -> Vector2:
	var s := Vector2(sqrt(3.0) * PIPE, 3.0 * PIPE)
	var a := (p / s).round() * s
	var c := ((p / s - Vector2.ONE * 0.5).round() + Vector2.ONE * 0.5) * s
	return a if p.distance_squared_to(a) < p.distance_squared_to(c) else c


## One column: its top, a chamfer round it, and the sides that show. Colour: r its own number, g how high up its side (0 foot, 1 top).
func _pipe(o: Dictionary, c: Vector2, h: float, tall: Dictionary, key: Callable, tone: float) -> void:
	var quad := func(a: Vector3, e: Vector3, f: Vector3, d: Vector3, n: Vector3, low: float) -> void:
		var at: int = o.v.size()
		for p: Vector3 in [a, e, f, d]:
			o.v.append(p)
			o.n.append(n)
		o.c.append_array([Color(tone, 1, 0), Color(tone, 1, 0), Color(tone, low, 0), Color(tone, low, 0)])
		o.i.append_array([at, at + 2, at + 1, at, at + 3, at + 2])
	var r := PIPE * 0.975
	var rim := PackedVector2Array()
	for k in 6:
		rim.append(Vector2.from_angle(deg_to_rad(60.0 * k - 30.0)))      # corners either side of the side facing 60 k degrees
	var from: int = o.v.size()
	for k in 6:
		var q := c + rim[k] * (r - CHAMFER)
		o.v.append(Vector3(q.x, h, q.y))
		o.n.append(Vector3.UP)
		o.c.append(Color(tone, 1, 1))
	for k in range(1, 5):
		o.i.append_array([from, from + k, from + k + 1])
	for k in 6:
		var out := Vector2.from_angle(deg_to_rad(60.0 * k))
		var a := c + rim[k] * r
		var e := c + rim[(k + 1) % 6] * r
		var ia := c + rim[k] * (r - CHAMFER)
		var ie := c + rim[(k + 1) % 6] * (r - CHAMFER)
		var next: float = tall.get(key.call(pipe_at(c + out * PIPE * sqrt(3.0))), 0.0)
		if next >= h:
			continue
		var foot := maxf(next - 0.1, -0.2)
		quad.call(Vector3(ia.x, h, ia.y), Vector3(ie.x, h, ie.y), Vector3(e.x, h - CHAMFER, e.y), Vector3(a.x, h - CHAMFER, a.y), Vector3(out.x, 1.0, out.y).normalized(), 1.0)
		quad.call(Vector3(a.x, h - CHAMFER, a.y), Vector3(e.x, h - CHAMFER, e.y), Vector3(e.x, foot, e.y), Vector3(a.x, foot, a.y), Vector3(out.x, 0.0, out.y), 0.0)


## How high the rock stands at (x, z), once built (below 0 on open floor).
func height(x: float, z: float) -> float:
	var b := layout.bounds()
	var nx := int(b.size.x / STEP) + 1
	var i := roundi((x - b.position.x) / STEP)
	var k := roundi((z - b.position.y) / STEP) * nx + i
	return _skin[k] if i >= 0 and i < nx and k >= 0 and k < _skin.size() else -0.4


func _strip(b: Rect2, nx: int, nz: int, hs: PackedFloat32Array, ds: PackedFloat32Array, from: int, to: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var index := PackedInt32Array()
	var slot := PackedInt32Array()
	slot.resize(nx * nz)
	slot.fill(-1)
	for j in range(from, to):
		for i in nx - 1:
			var a := j * nx + i
			var top := maxf(maxf(hs[a], hs[a + 1]), maxf(hs[a + nx], hs[a + nx + 1]))
			if top <= -0.39 or minf(ds[a], ds[a + nx + 1]) > REACH:
				continue
			for k: int in [a, a + 1, a + nx, a + nx + 1]:
				if slot[k] < 0:
					slot[k] = verts.size()
					@warning_ignore("integer_division")
					var kj := k / nx
					var ki := k % nx
					verts.append(Vector3(b.position.x + ki * STEP, hs[k], b.position.y + kj * STEP))
					norms.append(Vector3(hs[kj * nx + maxi(ki - 1, 0)] - hs[kj * nx + mini(ki + 1, nx - 1)], 2.0 * STEP,
						hs[maxi(kj - 1, 0) * nx + ki] - hs[mini(kj + 1, nz - 1) * nx + ki]).normalized())
			# Split each square along its flatter diagonal, so ridges stay crisp.
			if absf(hs[a] - hs[a + nx + 1]) < absf(hs[a + 1] - hs[a + nx]):
				index.append_array([slot[a], slot[a + 1], slot[a + nx + 1], slot[a], slot[a + nx + 1], slot[a + nx]])
			else:
				index.append_array([slot[a], slot[a + 1], slot[a + nx], slot[a + 1], slot[a + nx + 1], slot[a + nx]])
	if index.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The floor shader's map: R nearness to the lampway, G water (pools: [Vector3 at, radius]), B nearness to a wall.
## Plain sums, no nodes: DeepSegment runs it on a worker thread while it grows the rock.
func mask(way: Curve3D, pools: Array) -> Image:
	var b := layout.bounds()
	var w := int(b.size.x / MASK_RES)
	var h := int(b.size.y / MASK_RES)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for j in h:
		for i in w:
			var p := Vector3(b.position.x + (i + 0.5) * MASK_RES, 0.0, b.position.y + (j + 0.5) * MASK_RES)
			var d := edge_distance(p.x, p.z)
			if d > 2.0:
				img.set_pixel(i, j, Color(0, 0, 1))
				continue
			var near := 0.0
			if way != null and way.point_count > 1:
				near = clampf(1.0 - way.get_closest_point(p).distance_to(p) / 4.0, 0.0, 1.0)
			var wet := 0.0
			for q in pools:
				wet = maxf(wet, clampf(1.15 - (q[0] as Vector3).distance_to(p) / (float(q[1]) * 1.6), 0.0, 1.0))
			img.set_pixel(i, j, Color(near, wet, clampf(1.0 + d / 1.7, 0.0, 1.0)))
	return img
