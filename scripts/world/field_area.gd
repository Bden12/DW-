class_name FieldArea
extends Node3D
## An outdoor field area (GDD 09, step 15): the open country between camp and a region's
## dungeons, in the homage's style — a winding valley between rock cliffs that opens into
## meadows, with a river to cross, packs of enemies roaming the grass, a drop-in ambush in a
## narrow pass, chests and gathering spots off the main track, and the dungeon's gate at the far
## end. Like a dungeon it's written as a text map (5 m cells, TileLayout's grid):
##   '#' rock (cliffs: low on the side facing the camera, tall behind, trees on top)
##   '.' meadow   ',' dirt track   's' shore (sand and reeds)   '~' deep water (blocked)
##   '=' bridge   'T' a grove of trees (blocked)
##   markers (on meadow unless the subclass says otherwise): r ruined column, p roaming pack,
##   a path ambush, $ chest, g aether bloom, w waystone, N someone to talk to,
##   C the way out to camp (south edge open), E the dungeon gate (north edge open)
## The subclass (one per field, e.g. SaltmereFlats) supplies MAP, the theme and what stands on
## the markers; this class builds the land, the map shapes and grid paths for the bot.

signal enemy_spawned(enemy: Enemy)
signal chest_opened(chest: Chest, player: PlayerController)
signal bloom_harvested(bloom: AetherBloom, player: PlayerController, shards: int)
signal npc_spoke(npc: Npc, text: String)
signal waystone_attuned(stone: Waystone, player: PlayerController)
signal waystone_travel(stone: Waystone, player: PlayerController)
signal room_sealed(room: AmbushRoom)
signal room_cleared(room: AmbushRoom)

const BLOCKED := "#~T"
const CLASS_GRASS := 0
const CLASS_TRACK := 1
const CLASS_SHORE := 2
const CLASS_BRIDGE := 3
const MAP_KINDS := ["field", "track", "shore", "bridge"]
## Rock beyond the map's edges is built this many cells deep (the fog swallows the rest).
const RIM := 4
## Invisible collision walls stand this tall, so nothing hops a low lip.
const WALL_H := 6.0

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var layout: TileLayout
var theme: Dictionary = {}
var zone_min := 1
var zone_max := 6
## Minimap shapes, in the same format as a dungeon's.
var map_rects: Array = []
var chests: Array[Chest] = []
var blooms: Array[AetherBloom] = []
var npcs: Array[Npc] = []
var triggers: Array[AmbushRoom] = []
var waystone: Waystone
## Every enemy placed at build time (packs), for tests.
var pack_enemies: Array[Enemy] = []
## Ground and cliff tops a cell is drawn at (for props); filled by _build_cliffs.
var cliff_tops := {}
## Areas to keep tufts and trees out of (objectives).
var _keep: Array[Vector3] = []
## Counts by piece, for tests and tuning.
var counts := {}
var _mm := {}


## Subclasses: the map rows, and where its column 0 / last row sit (TileLayout's convention).
func map_rows() -> Array:
	return []


func origin_col() -> int:
	return 0


func bottom_z() -> float:
	return 0.0


## Subclasses: places packs, chests and the rest on the markers. Called after the land exists.
func _populate() -> void:
	pass


## A world rectangle (x, z) that no rock may be built in (e.g. the camp, south of the map).
func keep_out() -> Rect2:
	return Rect2()


func _ready() -> void:
	build()


## Builds the land and what stands on it (called from _ready; tests call it directly).
func build() -> void:
	layout = TileLayout.new(map_rows(), origin_col(), bottom_z(), "")
	layout.open_south = "C"
	_build_ground()
	_build_water()
	_build_bridges()
	_build_cliffs()
	_populate()
	for n in chests + blooms + npcs:
		_keep.append(n.position)
	if waystone:
		_keep.append(waystone.position)
	_build_groves()
	_build_ruins()
	_build_cliff_trees()
	_build_cliff_grass()
	_build_grass()
	_flush()


# --- Cells -----------------------------------------------------------------------------------

func is_blocked_char(ch: String) -> bool:
	return BLOCKED.contains(ch)


func walkable(c: int, r: int) -> bool:
	return not is_blocked_char(layout.at(c, r))


func cell_class(ch: String) -> int:
	match ch:
		",", "C", "E": return CLASS_TRACK
		"s": return CLASS_SHORE
		"=": return CLASS_BRIDGE
	return CLASS_GRASS


## Not rock: water and groves count as open country (cliffs step down to them, not up).
func _open(c: int, r: int) -> bool:
	if r >= 0 and r < layout.height and (c < 0 or c >= layout.width):
		# Past the side edges, a river row keeps flowing.
		return _river_row(r)
	return layout.at(c, r) != "#"


func _river_row(r: int) -> bool:
	return layout.at(0, r) == "~" or layout.at(layout.width - 1, r) == "~"


## Chebyshev distance (in cells, up to 6) from a rock cell to the nearest open cell.
func _depth(c: int, r: int) -> int:
	for d in range(1, 7):
		for dr in range(-d, d + 1):
			for dc in range(-d, d + 1):
				if maxi(absi(dr), absi(dc)) == d and _open(c + dc, r + dr):
					return d
	return 7


# --- Ground ----------------------------------------------------------------------------------

## The ground's paint (one material for all open ground): R = the track, G = closeness to deep
## water (sand), at 1 px per metre over the map. The track is drawn as lines between neighbouring
## track cells, so it bends smoothly through diagonal steps. Cached per map.
static var _masks := {}


func _ground_mat() -> Material:
	var b := layout.bounds()
	var key := hash(layout.rows)
	if not _masks.has(key):
		_masks[key] = _paint_mask(b)
	return EnvMaterials.ground(theme.grass, theme.dry, theme.earth, theme.sand, _masks[key], b)


func _paint_mask(b: Rect2) -> ImageTexture:
	var w := int(b.size.x)
	var h := int(b.size.y)
	var segs: Array = []
	var water: Array[Vector2] = []
	for r in layout.height:
		for c in layout.width:
			var ch := layout.at(c, r)
			var p := layout.center(c, r)
			if ch == "~":
				water.append(Vector2(p.x, p.z))
			if cell_class(ch) != CLASS_TRACK and ch != "=":
				continue
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var n: Vector2i = Vector2i(c, r) + d
				var nch := layout.at(n.x, n.y)
				if cell_class(nch) == CLASS_TRACK or nch == "=":
					# A diagonal step only where the two cells don't already join round a corner.
					if d.x != 0 and d.y != 0 and (cell_class(layout.at(c + d.x, r)) == CLASS_TRACK
							or cell_class(layout.at(c, r + d.y)) == CLASS_TRACK):
						continue
					var q := layout.center(n.x, n.y)
					segs.append([Vector2(p.x, p.z), Vector2(q.x, q.z)])
	var img := Image.create(w, h, false, Image.FORMAT_RG8)
	for y in h:
		for x in w:
			var pt := Vector2(b.position.x + x + 0.5, b.position.y + y + 0.5)
			var dt := 99.0
			for s in segs:
				dt = minf(dt, Geometry2D.get_closest_point_to_segment(pt, s[0], s[1]).distance_to(pt))
			var dw := 99.0
			for wc in water:
				var dd := maxf(absf(pt.x - wc.x), absf(pt.y - wc.y)) - TileLayout.CELL * 0.5
				dw = minf(dw, dd)
			img.set_pixel(x, y, Color(clampf(1.0 - (dt - 1.2) / 1.6, 0.0, 1.0), clampf(1.0 - dw / 3.5, 0.0, 1.0), 0.0))
	return ImageTexture.create_from_image(img)


## Cells that get ground: everything but rock, water and bridges (groves stand on meadow).
func _grounded(c: int, r: int) -> bool:
	var ch := layout.at(c, r)
	return ch != "#" and ch != "~" and ch != "="


## Walkable ground: one box per horizontal run of one kind (meadow, track, shore), each with
## collision; bridges are built separately.
func _build_ground() -> void:
	var ground := _ground_mat()
	for r in layout.height:
		var c := 0
		while c < layout.width:
			if not _grounded(c, r):
				c += 1
				continue
			var cls := cell_class(layout.at(c, r))
			var start := c
			while c < layout.width and _grounded(c, r) and cell_class(layout.at(c, r)) == cls:
				c += 1
			var a := layout.center(start, r)
			var b := layout.center(c - 1, r)
			var mid := (a + b) * 0.5
			var size := Vector2((c - start) * TileLayout.CELL, TileLayout.CELL)
			LevelGeometry.floor_rect(self, mid, size, LevelGeometry.FLOOR_COLOR, ground)
			_map_rect(mid, size, MAP_KINDS[cls])


## Deep water: a riverbed, the water surface (running on past the map's edges) and an
## invisible wall so you can't wade in.
func _build_water() -> void:
	var water := EnvMaterials.water(theme.water_deep, theme.water_shallow)
	var bed := EnvMaterials.flat(theme.riverbed)
	for r in layout.height:
		var c := 0
		while c < layout.width:
			if layout.at(c, r) != "~":
				c += 1
				continue
			var start := c
			while c < layout.width and layout.at(c, r) == "~":
				c += 1
			var a := layout.center(start, r)
			var b := layout.center(c - 1, r)
			var ext_w := (RIM + 2) * TileLayout.CELL if start == 0 else 0.0
			var ext_e := (RIM + 2) * TileLayout.CELL if c == layout.width else 0.0
			var x0 := a.x - TileLayout.CELL * 0.5 - ext_w
			var x1 := b.x + TileLayout.CELL * 0.5 + ext_e
			var mid := Vector3((x0 + x1) * 0.5, 0, a.z)
			var plane := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(x1 - x0, TileLayout.CELL + 0.2)
			plane.mesh = pm
			plane.material_override = water
			plane.position = mid + Vector3(0, -0.45, 0)
			add_child(plane)
			var bedm := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(x1 - x0, 0.4, TileLayout.CELL + 0.2)
			bedm.mesh = bb
			bedm.material_override = bed
			bedm.position = mid + Vector3(0, -1.6, 0)
			add_child(bedm)
			_wall(mid + Vector3(0, WALL_H * 0.5 - 1.0, 0), Vector3(x1 - x0, WALL_H, TileLayout.CELL))
			_map_rect(Vector3((a.x + b.x) * 0.5, 0, a.z), Vector2((c - start) * TileLayout.CELL, TileLayout.CELL), "water")
			_count("water")


## A plank bridge on each '=' cell, running across the water it spans, with posts and rails.
func _build_bridges() -> void:
	var wood := EnvMaterials.flat(theme.wood)
	var dark := EnvMaterials.flat(theme.wood.darkened(0.3))
	for cell in layout.find("="):
		var p := layout.center_v(cell)
		var along_z := layout.at(cell.x - 1, cell.y) == "~" or layout.at(cell.x + 1, cell.y) == "~"
		var axis := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
		var side := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1)
		var deck_w := 4.4
		# The walking surface (collision) and the planks on it.
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = (side * deck_w + axis * TileLayout.CELL).abs() + Vector3(0, 0.4, 0)
		cs.shape = shape
		body.add_child(cs)
		body.position = p + Vector3(0, -0.2, 0)
		add_child(body)
		for i in 10:
			var t := -TileLayout.CELL * 0.5 + 0.25 + i * 0.5
			var jitter := rng.randf_range(-0.04, 0.04)
			_mesh_box("plank", wood if i % 3 else dark, p + axis * t + Vector3(0, 0.05 + jitter * 0.3, 0),
				(side * (deck_w + rng.randf_range(-0.2, 0.2)) + axis * 0.44).abs() + Vector3(0, 0.12, 0))
		for s in [-1.0, 1.0]:
			var edge: Vector3 = p + side * (deck_w * 0.5 - 0.1) * s
			for t in [-2.2, 0.0, 2.2]:
				_mesh_box("post", dark, edge + axis * t + Vector3(0, 0.1, 0), Vector3(0.22, 2.2, 0.22))
			_mesh_box("rail", wood, edge + Vector3(0, 0.95, 0), (axis * TileLayout.CELL).abs() + Vector3(0.14, 0.14, 0.14))
			_wall(edge + Vector3(0, 0.6, 0), (axis * TileLayout.CELL).abs() + Vector3(0.3, 1.2, 0.3))
		_map_rect(p, Vector2(TileLayout.CELL, TileLayout.CELL), "bridge")
		_count("bridge")


# --- Cliffs ----------------------------------------------------------------------------------

## Rock on every '#' cell near the open ground (and RIM cells past the map's sides and south):
## jittered blocks so the grid doesn't show. A block on the near side of open ground (open
## ground just north of it, so between it and the camera) is a low lip; everything else is
## tall, and taller the further it is from the open ground.
func _build_cliffs() -> void:
	var rock := EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass)
	var ko := keep_out()
	for r in range(0, layout.height + RIM):
		for c in range(-RIM, layout.width + RIM):
			if _open(c, r) or (r >= layout.height and _river_row(r)):
				continue
			var p := layout.center(c, r)
			if ko.size != Vector2.ZERO and ko.grow(2.4).has_point(Vector2(p.x, p.z)):
				continue
			var d := _depth(c, r)
			var lip := d == 1 and _open(c, r - 1)
			var h: float
			if lip:
				h = rng.randf_range(1.6, 2.4)
			elif d == 1:
				h = rng.randf_range(3.8, 5.2)
			elif d == 2:
				h = rng.randf_range(5.6, 6.8)
			else:
				h = rng.randf_range(7.0, 8.2)
			var size := Vector3(TileLayout.CELL + rng.randf_range(0.2, 1.0), h + 1.0, TileLayout.CELL + rng.randf_range(0.2, 1.0))
			var at := p + Vector3(rng.randf_range(-0.35, 0.35), h * 0.5 - 0.5, rng.randf_range(-0.35, 0.35))
			_add("rock", _unit_box(), rock, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis.from_scale(size), at))
			cliff_tops[Vector2i(c, r)] = {"h": h, "depth": d, "lip": lip}
			if d == 1:
				_wall(p + Vector3(0, WALL_H * 0.5 - 1.0, 0), Vector3(TileLayout.CELL, WALL_H, TileLayout.CELL))
				_boulders(c, r, rock)
			_count("cliff")


## A few rounded boulders at a cliff's foot, on the open side.
func _boulders(c: int, r: int, rock: Material) -> void:
	for dir in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var n: Vector2i = Vector2i(c, r) + dir
		if not _open(n.x, n.y) or layout.at(n.x, n.y) == "~" or rng.randf() > 0.45:
			continue
		var edge := (layout.center(c, r) + layout.center(n.x, n.y)) * 0.5
		var along := Vector3(dir.y, 0, dir.x)
		var at := edge + along * rng.randf_range(-1.8, 1.8) - Vector3(dir.x, 0, dir.y) * 0.3
		if not _clear(at, 2.5):
			continue
		var s := rng.randf_range(0.7, 1.4)
		_add("boulder", _unit_sphere(), rock, Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
			* Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), at + Vector3(0, s * 0.2, 0)))
		_count("boulder")


# --- Trees, grass, ruins -------------------------------------------------------------------------

## One tree: a trunk and a few leafy blobs (no collision; groves add their own).
func _tree(at: Vector3, s: float) -> void:
	var bark := EnvMaterials.flat(theme.bark)
	var leaves := EnvMaterials.foliage(Color.WHITE, 0.025)
	var h := 2.2 * s
	_add("trunk", _unit_cylinder(), bark, Transform3D(Basis.IDENTITY.scaled(Vector3(0.45 * s, h, 0.45 * s)), at + Vector3(0, h * 0.5, 0)))
	var tint: Color = theme.leaves[rng.randi() % theme.leaves.size()]
	for i in 3:
		var off := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)) * s
		var rs := rng.randf_range(1.1, 1.6) * s
		_add("canopy", _unit_sphere(), leaves, Transform3D(Basis.IDENTITY.scaled(Vector3(rs * 2.0, rs * 1.6, rs * 2.0)),
			at + off + Vector3(0, h + rs * 0.5 + i * 0.35 * s, 0)), tint.lightened(rng.randf_range(-0.1, 0.12)))
	_count("tree")


## 'T' cells: a grove of two or three trees, a blocking trunk cluster and a few bushes.
func _build_groves() -> void:
	for cell in layout.find("T"):
		var p := layout.center_v(cell)
		_tree(p + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)), rng.randf_range(1.15, 1.4))
		for i in rng.randi_range(1, 2):
			var a := rng.randf() * TAU
			_tree(p + Vector3(cos(a), 0, sin(a)) * 1.6, rng.randf_range(0.75, 0.95))
		_wall(p + Vector3(0, 1.5, 0), Vector3(3.6, 3.0, 3.6))
		_map_rect(p, Vector2(TileLayout.CELL, TileLayout.CELL), "grove")


## Trees on the cliff tops: on the tall rock behind and beside the ground, never on the low
## lips in front (they'd hide you).
func _build_cliff_trees() -> void:
	for k in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.lip or info.depth > 3 or rng.randf() > theme.get("cliff_tree_share", 0.3):
			continue
		var p := layout.center(k.x, k.y) + Vector3(rng.randf_range(-1.5, 1.5), info.h, rng.randf_range(-1.5, 1.5))
		_tree(p, rng.randf_range(0.8, 1.3))


## Grass tufts and flowers on the meadow, reeds on the shore.
func _build_grass() -> void:
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.14)
	var flower_mat := EnvMaterials.foliage(Color.WHITE, 0.05)
	for r in layout.height:
		for c in layout.width:
			var ch := layout.at(c, r)
			var cls := cell_class(ch)
			if not walkable(c, r) or cls == CLASS_BRIDGE:
				continue
			var p := layout.center(c, r)
			var tufts := 10 if cls == CLASS_GRASS else (3 if cls == CLASS_TRACK else 7)
			for i in tufts:
				var at := p + Vector3(rng.randf_range(-2.4, 2.4), 0, rng.randf_range(-2.4, 2.4))
				if cls == CLASS_TRACK and absf(at.x - p.x) < 1.6 and absf(at.z - p.z) < 1.6:
					continue   # keep the middle of the track bare
				if not _clear(at, 1.4):
					continue
				var tall := 2.6 if cls == CLASS_SHORE else 1.0
				var s := rng.randf_range(0.7, 1.2)
				var col: Color = theme.reeds if cls == CLASS_SHORE else theme.tuft
				_add("tuft", _tuft_mesh(), foliage, Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
					* Basis.from_scale(Vector3(s, s * tall, s)), at), col.lightened(rng.randf_range(-0.12, 0.15)))
				_count("tuft")
			if cls == CLASS_GRASS and rng.randf() < 0.3:
				# A little clump of one colour.
				var fc: Color = theme.flowers[rng.randi() % theme.flowers.size()]
				var clump := p + Vector3(rng.randf_range(-1.8, 1.8), 0.1, rng.randf_range(-1.8, 1.8))
				for i in rng.randi_range(3, 6):
					var at := clump + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
					if _clear(at, 1.4):
						_add("flower", _unit_sphere(), flower_mat, Transform3D(Basis.IDENTITY.scaled(Vector3(0.12, 0.08, 0.12)), at), fc)
						_count("flower")


## Tufts and the odd stone on the cliff tops nearest the ground (the low lips especially, which
## fill the bottom of the screen), so they read as overgrown rock, not flat slabs.
func _build_cliff_grass() -> void:
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.14)
	var rock := EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass)
	for k in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.depth > 2:
			continue
		var p := layout.center(k.x, k.y) + Vector3(0, info.h, 0)
		for i in (12 if info.lip else 6):
			var at := p + Vector3(rng.randf_range(-2.4, 2.4), 0, rng.randf_range(-2.4, 2.4))
			var s := rng.randf_range(0.8, 1.4)
			_add("tuft", _tuft_mesh(), foliage, Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
				* Basis.from_scale(Vector3(s, s, s)), at), (theme.tuft as Color).lightened(rng.randf_range(-0.15, 0.1)))
		if rng.randf() < 0.5:
			var st := rng.randf_range(0.4, 0.9)
			_add("boulder", _unit_sphere(), rock, Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
				* Basis.from_scale(Vector3(st * 1.4, st * 0.7, st)), p + Vector3(rng.randf_range(-1.8, 1.8), 0.05, rng.randf_range(-1.8, 1.8))))


## 'r' cells: a broken column of the old drowned kingdom (collision), and a fallen drum.
func _build_ruins() -> void:
	var stone := EnvMaterials.stone_wall(theme.ruin, theme.cliff_grass, theme.vein, 3.5, 0.12)
	for cell in layout.find("r"):
		var p := layout.center_v(cell) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
		var h := rng.randf_range(1.8, 3.6)
		var col := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.65
		cm.height = h
		cm.radial_segments = 10
		mi.mesh = cm
		mi.material_override = stone
		col.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.65
		shape.height = h
		cs.shape = shape
		col.add_child(cs)
		col.position = p + Vector3(0, h * 0.5, 0)
		col.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * TAU, rng.randf_range(-0.06, 0.06))
		add_child(col)
		_mesh_box("plinth", stone, p + Vector3(0, 0.15, 0), Vector3(1.8, 0.3, 1.8))
		var a := rng.randf() * TAU
		var drum := Transform3D(Basis.from_euler(Vector3(PI / 2, a, 0)) * Basis.from_scale(Vector3(1.2, 1.4, 1.2)),
			p + Vector3(cos(a), 0, sin(a)) * 1.6 + Vector3(0, 0.5, 0))
		_add("drum", _unit_cylinder(), stone, drum)
		_count("ruin")


# --- Content helpers (for subclasses) ------------------------------------------------------------

func _chest(at: Vector3, table: String) -> Chest:
	var c := Chest.new()
	c.loot_table = table
	c.position = at
	add_child(c)
	c.used.connect(func(p): chest_opened.emit(c, p))
	chests.append(c)
	return c


## A pack: a few dormant enemies that amble about until you come near, then fight together.
func _pack(at: Vector3, kinds: Array) -> void:
	for i in kinds.size():
		var e := Enemy.new()
		e.setup(kinds[i], Difficulty.enemy_level(zone_min, zone_max, 1, mode), VariantRoller.roll(rng, mode))
		e.aggro_range = 7.5
		e.wander_radius = 3.0
		var a := TAU * i / kinds.size()
		e.position = at + Vector3(cos(a), 0, sin(a)) * 1.6 + Vector3(0, 0.1, 0)
		add_child(e)
		pack_enemies.append(e)
		enemy_spawned.emit.call_deferred(e)


## A drop-in ambush on the track (no walls): enemies leap down from the cliffs around you.
func _trigger(id: StringName, cell: Vector2i, waves: Array) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	r.size = Vector2(10, 12)
	r.waves = waves
	r.seals = false
	r.build_geometry = false
	r.zone_min = zone_min
	r.zone_max = zone_max
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.center_v(cell)
	add_child(r)
	r.sealed.connect(func(x): room_sealed.emit(x))
	r.cleared.connect(func(x): room_cleared.emit(x))
	r.enemy_spawned.connect(func(e): enemy_spawned.emit(e))
	triggers.append(r)
	return r


func _bloom(at: Vector3, shards: int) -> AetherBloom:
	var b := AetherBloom.new()
	b.position = at
	b.shards = shards
	add_child(b)
	b.harvested.connect(func(x, p, n): bloom_harvested.emit(x, p, n))
	blooms.append(b)
	return b


func _npc(at: Vector3, who: String, color: Color, lines: Array[String]) -> Npc:
	var n := Npc.new()
	n.display_name = who
	n.color = color
	n.lines = lines
	n.position = at
	add_child(n)
	n.spoke.connect(func(x, t): npc_spoke.emit(x, t))
	npcs.append(n)
	return n


# --- Navigation ------------------------------------------------------------------------------

func bounds() -> Rect2:
	return layout.bounds()


func contains(p: Vector3) -> bool:
	return layout.bounds().has_point(Vector2(p.x, p.z))


func _nav_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	return is_blocked_char(ch) or ch == "r"


func _nearest_walk(p: Vector3) -> Vector2i:
	var best := layout.cell_of(p)
	var best_d := INF
	var k := layout.cell_of(p)
	for dr in range(-2, 3):
		for dc in range(-2, 3):
			var v := k + Vector2i(dc, dr)
			if v.x < 0 or v.y < 0 or v.x >= layout.width or v.y >= layout.height or _nav_blocked(v):
				continue
			var dd := layout.center_v(v).distance_to(Vector3(p.x, 0, p.z))
			if dd < best_d:
				best_d = dd
				best = v
	return best


## Waypoints along open ground from `from` to `to` (cell centres, then `to`).
func nav_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := _nearest_walk(from)
	var b := _nearest_walk(to)
	if a == b:
		out.append(to)
		return out
	var cells := layout.path(a, b, _nav_blocked)
	for i in cells.size() - 1:
		out.append(layout.center_v(cells[i]))
	out.append(to)
	return out


# --- Building blocks -------------------------------------------------------------------------

func _map_rect(center: Vector3, size: Vector2, kind: String) -> void:
	map_rects.append({"rect": Rect2(center.x - size.x * 0.5, center.z - size.y * 0.5, size.x, size.y),
		"kind": kind, "seen": false})


## An invisible wall (collision only).
func _wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	add_child(body)


func _mesh_box(key: String, mat: Material, at: Vector3, size: Vector3) -> void:
	_add(key, _unit_box(), mat, Transform3D(Basis.IDENTITY.scaled(size), at))


func _count(kind: String, n: int = 1) -> void:
	counts[kind] = counts.get(kind, 0) + n


func _clear(p: Vector3, radius: float) -> bool:
	for k in _keep:
		if Vector2(k.x - p.x, k.z - p.z).length() < radius + 1.0:
			return false
	return true


## Batches instances per (key, material) into one MultiMesh each (see _flush).
func _add(key: String, mesh: Mesh, mat: Material, xf: Transform3D, color: Color = Color.WHITE) -> void:
	var k := "%s|%d" % [key, mat.get_instance_id()]
	if not _mm.has(k):
		_mm[k] = {"mesh": mesh, "mat": mat, "xf": [], "col": []}
	_mm[k].xf.append(xf)
	_mm[k].col.append(color)


func _flush() -> void:
	for k in _mm:
		var e: Dictionary = _mm[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = e.mesh
		mm.instance_count = e.xf.size()
		for i in e.xf.size():
			mm.set_instance_transform(i, e.xf[i])
			mm.set_instance_color(i, e.col[i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = e.mat
		add_child(inst)
	_mm.clear()


static var _meshes := {}


static func _unit_box() -> Mesh:
	if not _meshes.has("box"):
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_meshes["box"] = b
	return _meshes["box"]


static func _unit_sphere() -> Mesh:
	if not _meshes.has("sphere"):
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 6
		_meshes["sphere"] = s
	return _meshes["sphere"]


static func _unit_cylinder() -> Mesh:
	if not _meshes.has("cyl"):
		var c := CylinderMesh.new()
		c.top_radius = 0.4
		c.bottom_radius = 0.5
		c.height = 1.0
		c.radial_segments = 8
		_meshes["cyl"] = c
	return _meshes["cyl"]


## A grass tuft: five thin blades fanning out from the root, dark at the root and light at the tip.
static func _tuft_mesh() -> Mesh:
	if _meshes.has("tuft"):
		return _meshes["tuft"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * 0.06
		var tip := dir * 0.22 + Vector3(0, 0.45 + 0.08 * (i % 2), 0)
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.45, 0.45, 0.45))
		st.add_vertex(-side)
		st.set_color(Color(0.45, 0.45, 0.45))
		st.add_vertex(side)
		st.set_color(Color(1, 1, 1))
		st.add_vertex(tip)
	var m := st.commit()
	_meshes["tuft"] = m
	return m
