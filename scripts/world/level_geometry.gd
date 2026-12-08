class_name LevelGeometry
## Gray-box level building blocks, shared by test maps and dungeons.

const WALL_HEIGHT := 2.5
const WALL_THICK := 1.0
const FLOOR_COLOR := Color(0.27, 0.33, 0.25)
const WALL_COLOR := Color(0.35, 0.33, 0.3)


static func box(parent: Node, pos: Vector3, size: Vector3, color: Color, mat: Material = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	if mat == null:
		var flat := StandardMaterial3D.new()
		flat.albedo_color = color
		mat = flat
	mesh.material_override = mat
	body.add_child(mesh)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	body.position = pos
	return body


static func floor_rect(parent: Node, center: Vector3, size: Vector2, color: Color = FLOOR_COLOR,
		mat: Material = null) -> StaticBody3D:
	return box(parent, Vector3(center.x, -0.5, center.z), Vector3(size.x, 1.0, size.y), color, mat)


## Walls around a rectangle. openings: {"n": [x_offset, ...], "s": [...], "e": [z_offset, ...], "w": [...]}
## Each opening is `door_width` wide, centered on its offset from the room's center.
static func room_walls(parent: Node, center: Vector3, size: Vector2, openings: Dictionary = {},
		door_width: float = 4.0, color: Color = WALL_COLOR) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	# north/south walls run along X; east/west along Z
	_wall_line(parent, center + Vector3(0, 0, -hz - WALL_THICK * 0.5), true, size.x + WALL_THICK * 2,
		openings.get("n", []), door_width, color)
	_wall_line(parent, center + Vector3(0, 0, hz + WALL_THICK * 0.5), true, size.x + WALL_THICK * 2,
		openings.get("s", []), door_width, color)
	_wall_line(parent, center + Vector3(hx + WALL_THICK * 0.5, 0, 0), false, size.y,
		openings.get("e", []), door_width, color)
	_wall_line(parent, center + Vector3(-hx - WALL_THICK * 0.5, 0, 0), false, size.y,
		openings.get("w", []), door_width, color)


## Two parallel walls for a straight corridor between `a` and `b` (axis-aligned).
static func corridor(parent: Node, a: Vector3, b: Vector3, width: float = 4.0, color: Color = WALL_COLOR) -> void:
	var mid := (a + b) * 0.5
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var length := absf(b.x - a.x) if along_x else absf(b.z - a.z)
	floor_rect(parent, mid, Vector2(length, width) if along_x else Vector2(width, length))
	var off := width * 0.5 + WALL_THICK * 0.5
	for s in [-1.0, 1.0]:
		var p := mid + (Vector3(0, 0, s * off) if along_x else Vector3(s * off, 0, 0))
		var size := Vector3(length, WALL_HEIGHT, WALL_THICK) if along_x else Vector3(WALL_THICK, WALL_HEIGHT, length)
		box(parent, p + Vector3(0, WALL_HEIGHT * 0.5, 0), size, color)


static func _wall_line(parent: Node, mid: Vector3, along_x: bool, length: float, doors: Array,
		door_width: float, color: Color) -> void:
	var segments := wall_segments(length, doors, door_width)
	for seg in segments:
		var seg_len: float = seg[1] - seg[0]
		var seg_mid: float = (seg[0] + seg[1]) * 0.5
		var p := mid + (Vector3(seg_mid, WALL_HEIGHT * 0.5, 0) if along_x else Vector3(0, WALL_HEIGHT * 0.5, seg_mid))
		var size := Vector3(seg_len, WALL_HEIGHT, WALL_THICK) if along_x else Vector3(WALL_THICK, WALL_HEIGHT, seg_len)
		box(parent, p, size, color)


## Wall segments for one side, as [start, end] offsets — exposed for tests.
static func wall_segments(length: float, doors: Array, door_width: float) -> Array:
	var cuts: Array = []
	for d in doors:
		cuts.append([d - door_width * 0.5, d + door_width * 0.5])
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	var start := -length * 0.5
	var out: Array = []
	for c in cuts:
		if c[0] > start:
			out.append([start, c[0]])
		start = maxf(start, c[1])
	if start < length * 0.5:
		out.append([start, length * 0.5])
	return out
