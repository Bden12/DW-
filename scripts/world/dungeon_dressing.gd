class_name DungeonDressing
extends Node3D
## Set dressing for a text-map dungeon (GDD 09, docs/art 6): everything that makes it a place
## rather than grey boxes, worked out from its TileLayout and painted with a theme.
##   walls   - capstones along every wall run; pilasters along room walls; taller door posts with
##             a glowing rune either side of each room doorway (they lead you on)
##   rooms   - a prop cluster in each corner (aether crystals, coral, rubble, a broken column),
##             puddles along the walls, a soft light overhead
##   paths   - weed hanging over the walls, crystal sconces (some lit), loose rubble
##   outside - ruin stubs and rocks standing in the water around the spire
##   themes  - (GDD 21 E3) each room theme (theme.room_themes: flooded hall, chest room, shrine)
##             gets two or three signature props from the Blender wall kit (SpireKit), picked by
##             theme.signatures; they use their own random stream so the rest stays as it was
## It's purely visual: no collision anywhere, so it can't change pathing, spawns or fights. Props
## keep clear of `avoid` points (hazards, chests, shrines, levers, gates) so nothing important is
## hidden. Repeated pieces are batched into MultiMeshes. Seeded, so a dungeon always looks the same.

## Batch keys -> {"mesh": Mesh, "mat": Material, "xf": Array[Transform3D]}
var _batches := {}
var layout: TileLayout
var theme: Dictionary
var rng := RandomNumberGenerator.new()
var avoid: Array[Vector3] = []
## How many of each piece were placed (tests, and a quick sense of density).
var counts := {}
var lights: Array[OmniLight3D] = []
## Every prop's position, for the "nothing hides an objective" test.
var prop_points: Array[Vector3] = []
var _posts := {}
## Where the puddles lie (the drips fall on them).
var puddle_points: Array[Vector3] = []

const AVOID_RADIUS := 2.2


## Builds the dressing for `p_layout` under `parent`. Theme keys: see DrownedSpire.DRESSING.
static func build(parent: Node3D, p_layout: TileLayout, p_theme: Dictionary, p_avoid: Array[Vector3],
		seed_value: int) -> DungeonDressing:
	var d := DungeonDressing.new()
	d.name = "Dressing"
	d.layout = p_layout
	d.theme = p_theme
	d.avoid = p_avoid
	d.rng.seed = seed_value
	parent.add_child(d)
	d._dress()
	return d


func _dress() -> void:
	_caps()
	_room_walls()
	_room_props()
	_corridors()
	_outside()
	_signatures()
	_ambient()
	_flush()


# --- Helpers -------------------------------------------------------------------------------------

func _wall_mat() -> Material:
	return EnvMaterials.stone_wall(theme.wall, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT, 0.04,
		theme.get("wall_style", 0))


func _trim_mat() -> Material:
	return EnvMaterials.stone_wall(theme.trim, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT + 0.6, 0.0,
		theme.get("wall_style", 0))


func _add(key: String, mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	var b: Dictionary = _batches.get_or_add(key, {"mesh": mesh, "mat": mat, "xf": []})
	b.xf.append(xf)


func _count(kind: String, n: int = 1) -> void:
	counts[kind] = counts.get(kind, 0) + n


## A unit box/cylinder/sphere scaled, turned and placed; batched by `key`.
func _box(key: String, mat: Material, at: Vector3, size: Vector3, yaw: float = 0.0, tilt: Vector3 = Vector3.ZERO) -> void:
	var b := Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)) * Basis.from_scale(size)
	_add(key, _unit_box(), mat, Transform3D(b, at))


func _shape(key: String, mesh: Mesh, mat: Material, at: Vector3, size: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	_add(key, mesh, mat, Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), at))


static var _meshes := {}


static func _unit_box() -> Mesh:
	if not _meshes.has("box"):
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		_meshes["box"] = m
	return _meshes["box"]


static func _unit_cylinder(sides: int = 10, top: float = 0.5) -> Mesh:
	var key := "cyl%d_%f" % [sides, top]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = 0.5
		m.height = 1.0
		m.radial_segments = sides
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func _unit_sphere() -> Mesh:
	if not _meshes.has("sphere"):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 10
		m.rings = 6
		_meshes["sphere"] = m
	return _meshes["sphere"]


func _clear(p: Vector3, radius: float = AVOID_RADIUS) -> bool:
	for a in avoid:
		if Vector2(a.x - p.x, a.z - p.z).length() < radius:
			return false
	return true


func _v(d: Vector2i) -> Vector3:
	return Vector3(d.x, 0, d.y)


## Wall edges: [cell, outward dir] for every floor cell side that faces rock.
func _edges(rooms: bool) -> Array:
	var out := []
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or layout.is_room(c, r) != rooms:
				continue
			for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				if layout._edge(c, r, d.x, d.y):
					out.append([Vector2i(c, r), d])
	return out


func _flush() -> void:
	for key in _batches:
		var b: Dictionary = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b.mesh
		mm.instance_count = b.xf.size()
		for i in b.xf.size():
			mm.set_instance_transform(i, b.xf[i])
		var inst := MultiMeshInstance3D.new()
		inst.name = key
		inst.multimesh = mm
		if b.mat != null:   # kit pieces carry their own materials, surface by surface
			inst.material_override = b.mat
		add_child(inst)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.position = at
	add_child(l)
	lights.append(l)


# --- Walls ---------------------------------------------------------------------------------------

## A capstone along the top of every wall run, a little wider than the wall.
func _caps() -> void:
	var h := LevelGeometry.WALL_HEIGHT
	for w in layout.wall_runs(h, LevelGeometry.WALL_THICK) + layout.pillars(h, LevelGeometry.WALL_THICK):
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		var size := Vector3(s.x + 0.24, 0.2, s.z + 0.24)
		_box("caps", _trim_mat(), Vector3(c.x, h + 0.1, c.z), size)
		_count("cap")


## Door posts either side of every room doorway (with a rune facing the way through), and
## pilasters at every other cell boundary along room walls.
func _room_walls() -> void:
	var h := LevelGeometry.WALL_HEIGHT
	var rune := EnvMaterials.flat(theme.vein.darkened(0.4), theme.vein, 2.2, 0.4)
	# Doorways: a room cell whose neighbour is floor but not the same room.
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
					var yaw := atan2(d.x, d.y)
					_box("door_posts", _trim_mat(), Vector3(p.x, (h + 0.7) * 0.5, p.z), Vector3(1.4, h + 0.7, 1.4), yaw)
					_box("door_caps", _trim_mat(), Vector3(p.x, h + 0.8, p.z), Vector3(1.7, 0.22, 1.7), yaw)
					# The rune: a glowing strip on the post's face toward the room's inside of the gap.
					var face: Vector3 = p - perp * s * 0.71
					_box("runes", rune, Vector3(face.x, 1.6, face.z), Vector3(0.18, 0.9, 0.18) , yaw)
					_count("door_post")
	# Pilasters along room walls at cell boundaries (not where a door post already stands).
	for e in _edges(true):
		var cell: Vector2i = e[0]
		var d: Vector2i = e[1]
		var mid := layout.center_v(cell) + _v(d) * TileLayout.CELL * 0.5
		var perp := Vector3(-d.y, 0, d.x)
		for s in [-1.0, 1.0]:
			var p: Vector3 = mid + perp * s * TileLayout.CELL * 0.5
			var key := _key(p)
			if _posts.has(key):
				continue
			_posts[key] = "pilaster"
			var inward := -_v(d)
			var at := p + inward * 0.12
			var along := absf(perp.x) > 0.5
			var size := Vector3(0.8, h + 0.2, 0.5) if along else Vector3(0.5, h + 0.2, 0.8)
			_box("pilasters", _wall_mat(), Vector3(at.x, size.y * 0.5, at.z), size)
			_box("pilaster_caps", _trim_mat(), Vector3(at.x, h + 0.25, at.z), Vector3(size.x + 0.25, 0.25, size.z + 0.25))
			_box("pilaster_bases", _trim_mat(), Vector3(at.x, 0.15, at.z), Vector3(size.x + 0.2, 0.3, size.z + 0.2))
			_count("pilaster")


func _key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))


# --- Rooms ---------------------------------------------------------------------------------------

func _room_props() -> void:
	var seen := {}
	for r in layout.height:
		for c in layout.width:
			var ch := layout.at(c, r)
			if not layout.is_room(c, r) or seen.has(ch):
				continue
			seen[ch] = true
			var rect := layout.room_rect(ch)
			var center := layout.room_center(ch)
			var size := layout.room_size(ch)
			var light_color: Color = theme.room_lights.get(ch, theme.room_light)
			_light(center + Vector3(0, 6.5, 0), light_color, theme.room_light_energy, maxf(size.x, size.y) * 0.85)
			if theme.bare_rooms.contains(ch):
				continue
			# A prop cluster in each corner that isn't beside a doorway.
			for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var cell := Vector2i(rect.position.x + corner.x * (rect.size.x - 1), rect.position.y + corner.y * (rect.size.y - 1))
				var dir := Vector2i(corner.x * 2 - 1, corner.y * 2 - 1)
				if _doorway(cell, Vector2i(dir.x, 0)) or _doorway(cell, Vector2i(0, dir.y)):
					continue
				var at := layout.center_v(cell) + Vector3(dir.x, 0, dir.y) * 1.55
				if not _clear(at, 3.0):
					continue
				_corner_prop(at, Vector3(dir.x, 0, dir.y))
			# Puddles along the walls.
			var edges := _edges(true).filter(func(e): return layout.at(e[0].x, e[0].y) == ch)
			for i in mini(1 + int(rect.size.x * rect.size.y / 9.0), edges.size()):
				var e: Array = edges[rng.randi() % edges.size()]
				var d: Vector2i = e[1]
				var perp := Vector3(-d.y, 0, d.x)
				var at: Vector3 = layout.center_v(e[0]) + _v(d) * 1.0 + perp * rng.randf_range(-1.2, 1.2)
				if not _clear(at, 2.6):
					continue
				var long := rng.randf_range(2.2, 3.6)
				var sz := Vector3(long, 0.02, rng.randf_range(1.0, 1.6))
				_shape("puddles", _unit_cylinder(16), EnvMaterials.water(theme.puddle, theme.puddle.lightened(0.12)),
					Vector3(at.x, 0.012, at.z), sz, Vector3(0, atan2(perp.x, perp.z) + PI / 2, 0))
				prop_points.append(at)
				puddle_points.append(at)
				_count("puddle")
			# Step 188: grown props hugging the walls between the corners (themes with
			# `wall_prop_share`; none for the Spire, so its draws are unchanged).
			var share: float = theme.get("wall_prop_share", 0.0)
			if share > 0.0:
				for e in edges:
					if rng.randf() > share:
						continue
					var d: Vector2i = e[1]
					var at: Vector3 = layout.center_v(e[0]) + _v(d) * 1.4 \
						+ Vector3(-d.y, 0, d.x) * rng.randf_range(-1.4, 1.4)
					if not _clear(at, 2.6):
						continue
					prop_points.append(at)
					var low := d == Vector2i(0, 1)   # the camera-facing wall: keep it low
					if rng.randf() < 0.6:
						_fungi(at, 2 + rng.randi() % 3, 0.35 if low else 0.8)
					else:
						_root_clump(at, _v(d), low)
					_count("wall_prop")


func _doorway(cell: Vector2i, d: Vector2i) -> bool:
	var n: Vector2i = cell + d
	return layout.is_floor(n.x, n.y) and layout.at(n.x, n.y) != layout.at(cell.x, cell.y)


func _corner_prop(at: Vector3, out: Vector3) -> void:
	prop_points.append(at)
	var pick := rng.randf()
	var kinds: Array = theme.corner_props
	var kind: String = kinds[int(pick * kinds.size()) % kinds.size()]
	match kind:
		"crystals":
			_crystals(at, 3 + rng.randi() % 3, 1.0)
			_light(at + Vector3(0, 1.2, 0), theme.vein, 0.9, 6.0)
		"coral":
			_coral(at, 5 + rng.randi() % 4)
		"rubble":
			_rubble(at, 5 + rng.randi() % 4, 0.7)
		"column":
			_broken_column(at, out)
		"fungi":
			# Camera-side (south) props stay low, like cliffs between the path and the camera.
			_fungi(at, 4 + rng.randi() % 4, 0.35 if out.z > 0.5 else 1.0)
			_light(at + Vector3(0, 1.4, 0), theme.vein, 0.7, 6.5)
		"roots":
			_root_clump(at, out, out.z > 0.5)
		"stump":
			_stump(at)
	_count("corner_" + kind)


# --- Grown props (step 180-188, Blightroot Hollow): fungus, roots, stumps ------------------------

## The theme's look for grown props: bark in the theme's `root` colour, glowcap stems and caps.
func _bark_mat() -> Material:
	return EnvMaterials.bark(theme.get("root", theme.wall))


## A cluster of glowcaps, the big ones in the middle; their caps glow under the bloom threshold.
func _fungi(at: Vector3, n: int, p_scale: float) -> void:
	var stem := FieldKit.part(&"glowcap", "grass")
	var top := FieldKit.part(&"glowcap", "cap")
	if top == null:
		return
	var stem_mat := EnvMaterials.flat(Color(0.62, 0.6, 0.48))
	var cap_mat := FieldKit.material("cap", {})
	for i in n:
		var off := Vector3(rng.randf_range(-1.1, 1.1), 0, rng.randf_range(-1.1, 1.1)) * p_scale
		var k := (rng.randf_range(3.2, 4.6) if i == 0 else rng.randf_range(1.4, 2.8)) * p_scale
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3(1, 0, 0), rng.randf_range(-0.15, 0.15))
			.scaled(Vector3(k, k, k)), at + off - Vector3(0, 0.03, 0))
		if stem:
			_add("fungus_stems", stem, stem_mat, xf)
		_add("fungus_caps", top, cap_mat, xf)
	_count("fungus", n)


## Roots arching out of the corner into the room and back down: tapered bark limbs, thick at the
## wall, with a low mound where they meet.
func _root_clump(at: Vector3, out: Vector3, low := false) -> void:
	var mat := _bark_mat()
	var into := -out.normalized()
	if low:   # a camera-side wall: only the mound and a root or two lying along the floor
		_shape("roots", _unit_sphere(), mat, at + out * 0.3 + Vector3(0, 0.1, 0), Vector3(1.6, 0.5, 1.6))
		for i in 2:
			var yaw := atan2(out.z, out.x) + PI / 2 + (PI if i == 1 else 0.0) + rng.randf_range(-0.3, 0.3)
			var dir := Vector3(cos(yaw), 0, sin(yaw))
			var b := Basis(Quaternion(Vector3.UP, dir)).scaled(Vector3(0.5, rng.randf_range(1.8, 2.8), 0.5))
			_add("roots", _unit_cylinder(7, 0.35), mat, Transform3D(b, at + dir * 1.0 + Vector3(0, 0.15, 0)))
		_count("root", 2)
		return
	for i in 3 + rng.randi() % 3:
		var yaw := atan2(into.x, into.z) + rng.randf_range(-0.9, 0.9)
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		var length := rng.randf_range(2.6, 4.2)
		var r := rng.randf_range(0.25, 0.45)
		var lean := rng.randf_range(0.9, 1.25)   # radians from upright: low arches over the floor
		var base := at + out * 0.2 + Vector3(0, rng.randf_range(1.0, 2.0), 0)
		var axis := (dir * sin(lean) - Vector3.UP * cos(lean)).normalized()
		var mid := base + axis * length * 0.5
		var b := Basis(Quaternion(Vector3.UP, axis)).scaled(Vector3(r * 2.0, length, r * 2.0))
		_add("roots", _unit_cylinder(7, 0.35), mat, Transform3D(b, mid))
		_count("root")
	_shape("roots", _unit_sphere(), mat, at + out * 0.3 + Vector3(0, 0.1, 0), Vector3(1.6, 0.5, 1.6))


## A rotted stump from the field kit (the Hollowstump's cousins), or a bark drum without it.
func _stump(at: Vector3) -> void:
	var k := rng.randf_range(1.0, 1.5)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), at)
	if FieldKit.has(&"stump"):
		var kit := {"bark": theme.get("root", theme.wall), "wood": theme.get("root", theme.wall).lightened(0.15),
			"cliff_grass": theme.moss, "rock": "hollow"}
		_add("stumps", FieldKit.mesh(&"stump", kit), null, xf)
	else:
		_shape("stumps", _unit_cylinder(9, 0.85), _bark_mat(), at + Vector3(0, 0.5 * k, 0), Vector3(1.1, 1.0, 1.1) * k)
	_fungi(at + Vector3(0.6, 0, 0.4), 2, 0.4)
	_count("stump")


func _crystals(at: Vector3, n: int, p_scale: float) -> void:
	var mat := EnvMaterials.flat(theme.vein.darkened(0.2), theme.vein, 1.8, 0.2)
	for i in n:
		var off := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) * p_scale
		var hgt := rng.randf_range(0.7, 1.8) * p_scale
		var w := rng.randf_range(0.18, 0.34) * p_scale
		_shape("crystals", _unit_cylinder(5, 0.0), mat, at + off + Vector3(0, hgt * 0.45, 0),
			Vector3(w, hgt, w), Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0, TAU), rng.randf_range(-0.35, 0.35)))
	_count("crystal", n)


func _coral(at: Vector3, n: int) -> void:
	var colors: Array = theme.coral
	for i in n:
		var col: Color = colors[rng.randi() % colors.size()]
		var mat := EnvMaterials.flat(col, Color.BLACK, 0.0, 0.7)
		var off := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
		if rng.randf() < 0.5:
			var s := rng.randf_range(0.35, 0.7)
			_shape("coral_lumps%s" % col.to_html(), _unit_sphere(), mat, at + off + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.7, s))
		else:
			var hgt := rng.randf_range(0.5, 1.2)
			_shape("coral_fingers%s" % col.to_html(), _unit_cylinder(6, 0.25), mat, at + off + Vector3(0, hgt * 0.5, 0),
				Vector3(0.16, hgt, 0.16), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)))
	_count("coral", n)


func _rubble(at: Vector3, n: int, spread: float) -> void:
	for i in n:
		var s := rng.randf_range(0.25, 0.65)
		var off := Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
		_box("rubble", _wall_mat(), at + off + Vector3(0, s * 0.35, 0), Vector3(s, s * 0.7, s * rng.randf_range(0.7, 1.3)),
			rng.randf_range(0, TAU), Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
	_count("rubble", n)


## A snapped column: a standing stump and a drum lying beside it, pointing along the wall.
func _broken_column(at: Vector3, out: Vector3) -> void:
	var mat := _trim_mat()
	var stump := rng.randf_range(0.9, 1.6)
	_shape("columns", _unit_cylinder(10), mat, at + Vector3(0, stump * 0.5, 0), Vector3(0.9, stump, 0.9))
	_shape("columns", _unit_cylinder(10), mat, at + Vector3(0, 0.12, 0), Vector3(1.2, 0.24, 1.2))
	var lie := Vector3(-out.z, 0, out.x).normalized() if rng.randf() < 0.5 else Vector3(out.z, 0, -out.x).normalized()
	var drum_at := at - out + Vector3(0, 0.4, 0)   # a metre into the room
	_shape("columns", _unit_cylinder(10), mat, drum_at, Vector3(0.8, 1.3, 0.8), Vector3(PI / 2, atan2(lie.x, lie.z), 0))
	_rubble(at + Vector3(-out.x, 0, -out.z) * 0.4, 3, 0.6)
	_count("column")


# --- Corridors -----------------------------------------------------------------------------------

func _corridors() -> void:
	var h := LevelGeometry.WALL_HEIGHT
	var weed := EnvMaterials.flat(theme.weed, Color.BLACK, 0.0, 0.8)
	var bracket := _trim_mat()
	for e in _edges(false):
		var cell: Vector2i = e[0]
		var d: Vector2i = e[1]
		var mid := layout.center_v(cell) + _v(d) * TileLayout.CELL * 0.5
		var inward := -_v(d)
		var perp := Vector3(-d.y, 0, d.x)
		var roll := rng.randf()
		# The props below are recorded 0.25-0.5 m off the wall: that band must keep AVOID_RADIUS too.
		if not _clear(mid + inward, 2.0) or not _clear(mid + inward * 0.4, AVOID_RADIUS + 0.15):
			continue
		if roll < theme.weed_share and theme.get("weed_kind", "") == "roots":
			# Roots hanging down the wall's face from the earth above, thinning to a tip.
			var rmat := _bark_mat()
			for i in 2 + rng.randi() % 3:
				var length := rng.randf_range(1.0, 2.3)
				var at := mid + inward * 0.08 + perp * rng.randf_range(-2.0, 2.0)
				var w := rng.randf_range(0.08, 0.16)
				_shape("hanging_roots", _unit_cylinder(5, 0.2), rmat, Vector3(at.x, h - length * 0.5 + 0.1, at.z),
					Vector3(w * 2.0, length, w * 2.0), Vector3(PI, 0, rng.randf_range(-0.12, 0.12)))
				_count("weed")
			prop_points.append(mid + inward * 0.5)
		elif roll < theme.weed_share:
			# Weed draped over the wall top, hanging down its face.
			for i in 2 + rng.randi() % 3:
				var length := rng.randf_range(0.8, 1.9)
				var at := mid + inward * 0.05 + perp * rng.randf_range(-2.0, 2.0)
				_box("weed", weed, Vector3(at.x, h - length * 0.5 + 0.1, at.z), Vector3(0.14, length, 0.05),
					atan2(perp.x, perp.z), Vector3(0, 0, rng.randf_range(-0.15, 0.15)))
				_count("weed")
			prop_points.append(mid + inward * 0.5)
		elif roll < theme.weed_share + theme.sconce_share:
			# A crystal sconce on the wall; every so often it gets a real light.
			var at := mid + inward * 0.25
			if theme.get("sconce_kind", "") == "fungus":
				# A shelf fungus on the wall with glowcaps sprouting from it.
				_shape("shelf_fungus", _unit_cylinder(10), _bark_mat(), Vector3(at.x, 1.6, at.z), Vector3(1.1, 0.14, 1.1))
				_fungi(Vector3(at.x, 1.66, at.z), 3, 0.35)
			else:
				_box("sconces", bracket, Vector3(at.x, 1.7, at.z), Vector3(0.5, 0.18, 0.5))
				_crystals(Vector3(at.x, 1.78, at.z), 2, 0.35)
			if lights.all(func(l): return l.position.distance_to(at) > 11.0):
				_light(at + inward * 0.6 + Vector3(0, 0.4, 0), theme.vein, 0.8, 7.0)
			prop_points.append(at)
			_count("sconce")
		elif roll < theme.weed_share + theme.sconce_share + theme.rubble_share:
			var at := mid + inward * 0.6 + perp * rng.randf_range(-1.5, 1.5)
			if not _clear(at):
				continue
			_rubble(at, 2 + rng.randi() % 3, 0.4)
			prop_points.append(at)


# --- Outside the walls -----------------------------------------------------------------------------

## Ruin stubs and rocks standing in the water between the corridors and around the spire.
func _outside() -> void:
	var stone := _trim_mat()
	for r in range(-3, layout.height + 3):
		for c in range(-3, layout.width + 3):
			if layout.is_floor(c, r) or rng.randf() > theme.ruin_share:
				continue
			var at := layout.center(c, r) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
			if rng.randf() < 0.55:
				var hgt := rng.randf_range(0.6, 3.4)
				var rad := rng.randf_range(0.6, 0.95)
				_shape("ruins", _unit_cylinder(8), stone, at + Vector3(0, hgt * 0.5 - 0.6, 0), Vector3(rad, hgt, rad),
					Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)))
			else:
				var s := rng.randf_range(0.8, 1.7)
				_box("ruins_rocks", stone, at + Vector3(0, s * 0.2 - 0.5, 0), Vector3(s, s * 0.8, s * 1.1), rng.randf_range(0, TAU),
					Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
			_count("ruin")


# --- Room themes (GDD 21 E3) -----------------------------------------------------------------------

## Signature props per room theme, from the wall kit. Every piece hugs a wall (or stands a metre
## off it), keeps clear of objectives and hazards (`avoid`), and is batched like the rest.
## GDD 21 E4: drips falling onto the puddles (with the ripple each leaves) and aether motes
## floating in the rooms. Their own random stream, no collision, all motion in the shader.
func _ambient() -> void:
	var arng := RandomNumberGenerator.new()
	arng.seed = rng.seed + 104729
	var drips := []
	var rings := []
	for p in puddle_points:
		drips.append({"at": Vector3(p.x, LevelGeometry.WALL_HEIGHT * 1.1, p.z), "size": 0.07,
			"extent": LevelGeometry.WALL_HEIGHT * 1.1 - 0.03, "speed": 1.0})
		rings.append({"at": Vector3(p.x, 0.05, p.z), "size": 0.7, "extent": 1.0, "speed": 1.0})
	var motes := []
	var seen := {}
	for r in layout.height:
		for c in layout.width:
			var ch := layout.at(c, r)
			if not layout.is_room(c, r):
				continue
			if seen.has(ch):   # once per room
				continue
			seen[ch] = true
			var size := layout.room_size(ch)
			var n := clampi(int(size.x * size.y / 120.0) + 4, 4, 12)
			var center := layout.room_center(ch)
			for i in n:
				var q := center + Vector3(arng.randf_range(-0.4, 0.4) * size.x, 0, arng.randf_range(-0.4, 0.4) * size.y)
				motes.append({"at": Vector3(q.x, 1.4, q.z), "size": arng.randf_range(0.05, 0.09),
					"extent": arng.randf_range(0.8, 1.8), "speed": arng.randf_range(0.7, 1.3)})
	# Drips and ripples share a rng so each ripple lands as its drip does (same phase).
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = arng.seed
	r2.seed = arng.seed
	AmbientLife.batch(self, "Drips", AmbientLife.DRIP, drips, Color(0.6, 0.78, 0.85, 0.8), 3.0, 0.0, r1, 90.0)
	AmbientLife.batch(self, "Ripples", AmbientLife.RIPPLE, rings, Color(0.6, 0.78, 0.85, 0.55), 1.0, 0.0, r2, 90.0)
	AmbientLife.batch(self, "Motes", AmbientLife.MOTE, motes, Color(0.55, 0.78, 1.0, 0.8), 3.0, 1.2, arng, 60.0)
	_count("ambient_drip", drips.size())
	_count("ambient_mote", motes.size())


func _signatures() -> void:
	var themes: Dictionary = theme.get("room_themes", {})
	if themes.is_empty() or not SpireKit.has(&"wall_trim"):
		return
	var srng := RandomNumberGenerator.new()
	srng.seed = rng.seed + 7919
	for ch in themes:
		var edges := _edges(true).filter(func(e): return layout.at(e[0].x, e[0].y) == ch)
		if edges.is_empty():
			continue
		var order: Array = range(edges.size())
		for i in range(order.size() - 1, 0, -1):   # a seeded shuffle
			var j := srng.randi() % (i + 1)
			var t = order[i]
			order[i] = order[j]
			order[j] = t
		var used := {}
		for sig in theme.signatures.get(themes[ch], []):
			var want := int(sig[1])
			var placed := 0
			for oi in order:
				if placed >= want:
					break
				if used.has(oi):
					continue
				var e: Array = edges[oi]
				if _sig_piece(String(sig[0]), e[0], e[1], srng):
					used[oi] = true
					placed += 1


## One signature piece on wall edge (cell, d). Returns false if something important is in the way.
func _sig_piece(kind: String, cell: Vector2i, d: Vector2i, srng: RandomNumberGenerator) -> bool:
	var inward := -_v(d)
	var mid := layout.center_v(cell) + _v(d) * TileLayout.CELL * 0.5
	var perp := Vector3(-d.y, 0, d.x)
	var yaw := atan2(inward.x, inward.z)
	var reach := 0.3 if kind in ["wall_trim", "wall_broken", "arch", "kelp", "chain"] else 1.3
	if not _clear(mid + inward * reach, 3.2):
		return false
	var at := mid
	match kind:
		"wall_trim", "wall_broken", "arch":
			_kit(kind, at, yaw, Vector3(SpireKit.WALL_FIT, 1.0, 1.0))
		"pillar":
			for s in [-1.0, 1.0]:   # a pair flanking the cell, a metre and a half off the wall
				var pp: Vector3 = mid + inward * 1.5 + perp * s * 1.7
				if _clear(pp, 2.6):
					_kit("pillar", pp, yaw, Vector3.ONE)
					prop_points.append(pp)
		"kelp":
			for i in 3:   # a curtain along the wall top
				var kp: Vector3 = mid + inward * 0.12 + perp * (i - 1) * 1.45 + perp * srng.randf_range(-0.2, 0.2)
				_kit("kelp", kp, yaw + srng.randf_range(-0.2, 0.2), Vector3(1.0, srng.randf_range(0.85, 1.2), 1.0))
		"chain":
			for i in 2:
				var cp: Vector3 = mid + inward * 0.3 + perp * (i - 0.5) * 2.4
				_kit("chain", cp, yaw + PI * 0.5 * float(i), Vector3.ONE)
		"rubble":
			var rp: Vector3 = mid + inward * 1.0 + perp * srng.randf_range(-1.4, 1.4)
			_kit("rubble", rp, srng.randf_range(0, TAU), Vector3.ONE * srng.randf_range(0.9, 1.3))
	prop_points.append(mid + inward * reach)
	_count("sig_" + kind)
	return true


## A kit piece placed at `at` (the floor), turned about y and scaled.
func _kit(id: String, at: Vector3, yaw: float, p_scale: Vector3) -> void:
	var m := SpireKit.mesh(StringName(id), theme)
	if m == null:
		return
	_add("kit_" + id, m, null, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(p_scale), at))

