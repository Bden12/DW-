class_name LabDressing
extends DungeonDressing
## The Crucible's dressing (step 274): a run-down lab, not a ruin. Same rules as DungeonDressing (no collision,
## clear of `avoid`, batched, seeded), other pieces: bulkhead posts at the doorways, steel ribs on the walls, lab
## furniture along them by room theme (theme.furniture: LabKit ids), pipes, cable trays, vents, lamps and vines in
## the corridors, and paper, glass and cables on the floor. Nothing here is stone, coral or crystal.

## Pieces low enough for the camera-side (south) wall.
const LOW: Array[String] = ["bench_tipped", "server_fallen", "drums", "debris"]
## Corridor pieces (shallow: they hug the wall), each with its share of wall cells.
const CORRIDOR := [["lamp", 0.17], ["pipes", 0.15], ["cables", 0.12], ["vines", 0.13], ["vent", 0.05]]
## Pieces nearer than this to one already placed are skipped (m).
const SPACING := 3.4

## Where the furniture stands (spacing only).
var _stood: Array[Vector3] = []


static func build_lab(parent: Node3D, p_layout: TileLayout, p_theme: Dictionary, p_avoid: Array[Vector3],
		seed_value: int) -> LabDressing:
	var d := LabDressing.new()
	d.name = "Dressing"
	d.layout = p_layout
	d.theme = p_theme
	d.avoid = p_avoid
	d.rng.seed = seed_value
	parent.add_child(d)
	d._dress()
	return d


func _trim_mat() -> Material:
	return LabKit.material("steel")


func _piece(id: String, at: Vector3, yaw: float, k: float = 1.0) -> void:
	var m := LabKit.mesh(StringName(id))
	if m == null:
		return
	_add("lab_" + id, m, null, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(k, k, k)), at))
	_count("lab_" + id)


# --- Walls ---------------------------------------------------------------------------------------

func _room_walls() -> void:
	var h := LevelGeometry.WALL_HEIGHT
	for r in layout.height:
		for c in layout.width:
			if not layout.is_room(c, r):
				continue
			for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				var n: Vector2i = Vector2i(c, r) + d
				if not layout.is_floor(n.x, n.y) or layout.at(n.x, n.y) == layout.at(c, r):
					continue
				var mid := layout.center(c, r) + _v(d) * TileLayout.CELL * 0.5
				var perp := Vector3(-d.y, 0, d.x)
				for s in [-1.0, 1.0]:
					var p: Vector3 = mid + perp * s * TileLayout.CELL * 0.5
					var key := _key(p)
					if _posts.has(key):
						continue
					_posts[key] = "door"
					# The post's x faces (door slot, lamp) look across the gap.
					_piece("post", Vector3(p.x, 0, p.z), atan2(-perp.z, perp.x))
					_count("door_post")
	for e in _edges(true):
		var d: Vector2i = e[1]
		var mid := layout.center_v(e[0]) + _v(d) * TileLayout.CELL * 0.5
		var perp := Vector3(-d.y, 0, d.x)
		for s in [-1.0, 1.0]:
			var p: Vector3 = mid + perp * s * TileLayout.CELL * 0.5
			var key := _key(p)
			if _posts.has(key):
				continue
			_posts[key] = "pilaster"
			var at := p - _v(d) * 0.08
			var along := absf(perp.x) > 0.5
			_box("ribs", _trim_mat(), Vector3(at.x, h * 0.5, at.z), Vector3(0.22, h, 0.3) if along else Vector3(0.3, h, 0.22))
			_count("pilaster")


# --- Rooms ---------------------------------------------------------------------------------------

## A corner's piece stands against one of its two walls: the far wall at the back, a side wall at the front.
func _corner_prop(at: Vector3, out: Vector3) -> void:
	var kinds: Array = theme.corner_props
	var kind: String = kinds[rng.randi() % kinds.size()]
	var d := Vector3(0, 0, -1) if out.z < 0.0 else Vector3(signf(out.x), 0, 0)
	if out.z > 0.0 and not LOW.has(kind):
		kind = LOW[rng.randi() % LOW.size()]
	_stand(kind, at + d * 0.95, d)
	_count("corner_" + kind)


## Furniture piece `kind` with its back to the wall at `foot` (d: toward the wall).
func _stand(kind: String, foot: Vector3, d: Vector3) -> void:
	_piece(kind, foot, atan2(-d.x, -d.z))
	var front := foot - d * 1.0
	prop_points.append(front)
	_stood.append(front)
	if kind == "tank":   # the only light of its own: sick violet-white aether
		if lights.all(func(l): return l.position.distance_to(front) > 9.0):
			_light(front + Vector3(0, 1.2, 0), LabKit.FLUID, 0.8, 6.0)


## The room's furniture (theme.furniture by room theme), most of its free wall cells used.
func _signatures() -> void:
	var frng := RandomNumberGenerator.new()
	frng.seed = rng.seed + 7919
	var themes: Dictionary = theme.get("room_themes", {})
	for ch in themes:
		var kinds: Array = theme.furniture.get(themes[ch], [])
		if kinds.is_empty():
			continue
		var i := frng.randi() % kinds.size()
		for e in _edges(true):
			if layout.at(e[0].x, e[0].y) != ch or frng.randf() > theme.furniture_share:
				continue
			var d := _v(e[1])
			var kind: String = kinds[i % kinds.size()]
			if e[1] == Vector2i(0, 1):
				if frng.randf() < 0.5:
					continue
				kind = LOW[frng.randi() % LOW.size()]
			var foot: Vector3 = layout.center_v(e[0]) + d * TileLayout.CELL * 0.5
			var front := foot - d * 1.0
			if not _clear(front, 3.2) or not _stood.all(func(q): return q.distance_to(front) > SPACING):
				continue
			_stand(kind, foot, d)
			_count("furniture")
			i += 1
	_floor_litter(frng)


## Flat things out on the floor: paper and glass, a cable run. Never on a pad, plate, vent or spawn.
func _floor_litter(frng: RandomNumberGenerator) -> void:
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or theme.bare_rooms.contains(layout.at(c, r)):
				continue
			var roll := frng.randf()
			if roll > 0.2:
				continue
			var at := layout.center(c, r) + Vector3(frng.randf_range(-1.0, 1.0), 0, frng.randf_range(-1.0, 1.0))
			if not _clear(at, 3.2):
				continue
			_piece("litter" if roll < 0.12 else "floor_cable", at, frng.randf() * TAU)
			prop_points.append(at)


# --- Corridors -----------------------------------------------------------------------------------

func _corridors() -> void:
	for e in _edges(false):
		var d := _v(e[1])
		var mid := layout.center_v(e[0]) + d * TileLayout.CELL * 0.5
		var roll := rng.randf()
		if not _clear(mid - d, 2.0) or not _clear(mid - d * 0.4, AVOID_RADIUS + 0.15):
			continue
		for row in CORRIDOR:
			roll -= row[1]
			if roll < 0.0:
				_piece(row[0], mid, atan2(-d.x, -d.z))
				prop_points.append(mid - d * 0.4)
				if row[0] == "lamp" and lights.all(func(l): return l.position.distance_to(mid) > 11.0):
					_light(mid - d * 0.9 + Vector3(0, 2.0, 0), LabKit.LAMP, 0.9, 7.5)
				break


# --- Outside the walls -----------------------------------------------------------------------------

## The station is sealed: nothing stands in the dark round it.
func _outside() -> void:
	pass
