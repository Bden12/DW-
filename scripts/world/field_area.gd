class_name FieldArea
extends Node3D
## An outdoor field area (GDD 09, step 15): a region's open country, reached from camp by the
## Realm Portal, between its portal home and the region's
## dungeons, in the homage's style — a winding valley between rock cliffs that opens into
## meadows, with a river to cross, packs of enemies roaming the grass, a drop-in ambush in a
## narrow pass, chests and gathering spots off the main track, and the dungeon's gate at the far
## end. Like a dungeon it's written as a text map (5 m cells, TileLayout's grid):
##   '#' rock (cliffs: low on the side facing the camera, tall behind, trees on top)
##   '.' meadow   ',' dirt track   's' shore (sand and reeds)   '~' deep water (blocked)
##   '=' bridge   'T' a grove of trees (blocked)   'v' a chasm (a deep ravine, blocked: cross it
##   on a bridge)
##   markers (on meadow unless the subclass says otherwise): r ruined column, p roaming pack,
##   a path ambush, z a trip zone (step on it and something comes out of the ground: the
##   subclass's trip_waves, with spawn styles, GDD 17 D), $ chest, g aether bloom, w waystone,
##   N someone to talk to, e an event spot
##   (random events: each trip out of camp rolls what, if anything, happens at each one),
##   C the portal home (where the camp's Realm Portal sets you down; the map's south edge is
##   closed), E the dungeon gate (the dungeon is elsewhere: rock closes the north edge and the
##   subclass puts a DungeonDoor in it)
## The subclass (one per field, e.g. SaltmereFlats) supplies MAP, the theme and what stands on
## the markers; this class builds the land, the map shapes and grid paths for the bot.

signal enemy_spawned(enemy: Enemy)
signal chest_opened(chest: Chest, player: PlayerController)
signal bloom_harvested(bloom: AetherBloom, player: PlayerController, shards: int)
signal npc_spoke(npc: Npc, text: String)
@warning_ignore("unused_signal")
signal waystone_attuned(stone: Waystone, player: PlayerController)
@warning_ignore("unused_signal")
signal waystone_travel(stone: Waystone, player: PlayerController)
## The portal home at C was used.
signal portal_home(player: PlayerController)
signal room_sealed(room: AmbushRoom)
signal room_cleared(room: AmbushRoom)
## A random event starts when a player first comes near its spot (see _roll_events).
signal field_event(kind: StringName, text: String, at: Vector3)
## Step 68: an event was finished (the HUD toasts "Event complete" and chimes), what an event pays
## out (shards, gold, where they drop), a minimap reveal around a point (the scout's chest), a
## choice to put to the player (the aether well: [{text, desc, action}]) and a trade offer.
signal event_completed(ev: Dictionary)
@warning_ignore("unused_signal")
signal event_reward(shards: int, gold: int, at: Vector3)
@warning_ignore("unused_signal")
signal reveal_requested(at: Vector3)
signal choice_requested(title: String, subtitle: String, options: Array)
@warning_ignore("unused_signal")
signal trade_requested(ev: Dictionary, player: PlayerController)

const BLOCKED := "#~Tv"
const CLASS_GRASS := 0
const CLASS_TRACK := 1
const CLASS_SHORE := 2
const CLASS_BRIDGE := 3
const MAP_KINDS := ["field", "track", "shore", "bridge"]
## Rock beyond the map's edges (sides, north and south) is built this many cells deep (the fog
## swallows the rest).
const RIM := 4
## Invisible collision walls stand this tall, so nothing hops a low lip.
const WALL_H := 6.0

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := Sim.dice()
## Which affinities its enemies roll, by weight (GDD 17 B; a region leans to its theme).
var affinity_weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere
var layout: TileLayout
var theme: Dictionary = {}
var zone_min := 1
var zone_max := 6
## The player's level when the place was built (TestArena sets it through Difficulty.entry_level): what Hard
## and up scale to, so a level-up mid-trip never moves the enemies. 1 on Normal, whose bands stay fixed.
var entry_level := 1
## The region's descriptor (set by TestArena); null when a field is built bare (tests, title).
var def: RegionDef
## Minimap shapes, in the same format as a dungeon's.
var map_rects: Array = []
var chests: Array[Chest] = []
var blooms: Array[AetherBloom] = []
var npcs: Array[Npc] = []
var triggers: Array[AmbushRoom] = []
var waystone: Waystone
## The doorway to the region's dungeon (the scene asks, then sends you in), and the Gate Siege that
## shuts it (null in a field whose siege is not built yet).
var gate_door: DungeonDoor
## Further waystones that only carry you home (Gloamfen's Stilthome stone), each with its own saved id.
var extra_waystones: Array[Waystone] = []
var siege: GateSiege
## The Realm Portal at C (you arrive beside it from camp; use it to go back).
var home_portal: RealmPortal
var home_chest: Chest
var gate_chest: GateChest   # step 722: lit by the events you win on the way (null where a region has none)
## Every enemy placed at build time (packs), for tests.
var pack_enemies: Array[Enemy] = []
## Random events (GDD 09, Field events): each {kind, cell, at, fired, text}. Rolled per build.
var events: Array[Dictionary] = []
## Set before build to choose the events instead of rolling (tests, the bot): one kind per
## event spot in reading order, "" for none.
var forced_events: Array = []
## Waysides (step 564, GDD 09): small moments code places in the quiet open ground each trip (Wayside.place).
var waysides: Array[Wayside] = []
## The region's signature ride (step 623), in the waysides' own contract but never counted, moved or rolled with them.
var rides: Array[Wayside] = []
## Set before build (tests, tools): the kinds to place, best spot first ([""] none); empty rolls 3 to 5.
var forced_waysides: Array = []
## Ground no wayside may stand on beyond what the map and the content already keep (keep_waysides_out).
var wayside_keep_out: Array[Rect2] = []
## Chains (step 568, WaysideChain): a finished event sometimes wakes one more wayside. -1 rolls WAYSIDE_CHAIN_CHANCE, 0 never,
## 1 always (set before build).
var forced_chain := -1
## Places kept ready for them this trip: [{kind, layout}].
var wayside_spares: Array = []
## The light on its way to the last one woken.
var chain: WaysideChain
## Whether the map has uncovered a point (the scene sets it): chains only lead to ground it hasn't.
var explored := Callable()
## The hunt (GDD 09 Field events): -1 rolls HUNT_CHANCE each trip, 0 never, 1 always.
var forced_hunt := -1
## This trip's quarry (null if no hunt rolled, or once it's down).
var hunt: Enemy
## The heart-shard it leaves (a bloom), once it's down.
var hunt_shard: AetherBloom
## The Bounty Elite (step 72, scripts/world/bounty.gd): -1 offers the post on trips without a hunt,
## 0 never, 1 always (a hunt is cleared so the two never overlap).
var forced_bounty := -1
var bounty_post: EventProp
var bounty: Bounty
## What the events put in the field (apart from the regular content above).
var event_enemies: Array[Enemy] = []
var event_blooms: Array[AetherBloom] = []
var event_triggers: Array[AmbushRoom] = []
## The trip zones (z), in reading order.
var trip_zones: Array[AmbushRoom] = []
## How close a player comes before an event starts.
const EVENT_RANGE := 14.0
## How many spots get an event on a trip (the rest stay quiet).
const EVENTS_PER_TRIP := 7
## Ground and cliff tops a cell is drawn at (for props); filled by _build_cliffs.
var cliff_tops := {}
## Areas to keep tufts and trees out of (objectives).
var _keep: Array[Vector3] = []
## What E4's ambient life placed (gulls, dragonflies, fish shadows), for tests.
var ambient := {}
## Counts by piece, for tests and tuning.
var counts := {}
var _mm := {}
## Step 628: batches cut into squares of this many metres, so only the scenery near the screen is drawn (about 200 more draw
## calls, half the triangles, the same picture); 0 keeps one batch a piece for the whole field.
var batch_square := 35.0
## Off for a before picture (tools/saltmere_tour.gd, LOOK=): the fields with a richer look are built as before step 628.
static var rich_look := true
static var cut_batches := true     # false: whole batches everywhere, for tools/saltmere_tour.gd LOOK=check
## Where the drifts' plants stand, piece id -> transforms (for tests: headless, a batch forgets its positions).
var drifts := {}


## The richer ground (step 628, PLAN-environments): low grass in drifts, heather and gorse inside `theme.relief`.
## 0..1 at a world point, fading over 5 m outside it, like the ground's relief.
func rich_at(p: Vector3) -> float:
	var r: Rect2 = theme.get("relief", Rect2())
	if not r.has_area():
		return 0.0
	var far := Vector2(maxf(r.position.x - p.x, p.x - r.end.x), maxf(r.position.y - p.z, p.z - r.end.y)).max(Vector2.ZERO)
	return 1.0 - smoothstep(0.0, 5.0, far.length())


## A course or set piece keeps waysides off `area` (world x, z). Call it from _populate.
func keep_waysides_out(area: Rect2) -> void:
	wayside_keep_out.append(area)


## Its Ordeal (step 571): the landmark stands at `at`, facing south to the track, with `room` round it kept clear; the ring is far south
## of everything, where nothing of the field comes.
var ordeal: Ordeal
const ORDEAL_FAR := 270.0
var _ordeal_cells := {}      # the cells it stands on: whoever finds a way walks round them
func place_ordeal(o: Ordeal, at: Vector3, room: Vector2) -> void:
	ordeal = o
	o.name = "Ordeal"
	o.mode = mode
	o.level = entry_level
	o.position = at
	var b := layout.bounds()
	o.arena_at = Vector3(b.get_center().x, 0, b.end.y + ORDEAL_FAR)
	add_child(o)
	for dx in [-TileLayout.CELL, 0.0, TileLayout.CELL]:
		_ordeal_cells[layout.cell_of(at + Vector3(dx, 0, 0))] = true
	keep_waysides_out(Rect2(at.x - room.x * 0.5, at.z - room.y * 0.5, room.x, room.y))
	for dx in [-4.5, -1.5, 1.5, 4.5]:
		for dz in [-1.0, 2.0, 4.5]:
			_keep.append(at + Vector3(dx, 0, dz))
	for s in [-1.0, 1.0]:
		_solid_cylinder(at + Vector3(3.1 * s, 0, 0), 0.95, 5.0)
	for c in o.solids():
		_solid_cylinder(at + c[0], c[1], c[2])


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


## A world rectangle (x, z) that no rock may be built in (none by default).
func keep_out() -> Rect2:
	return Rect2()


func _ready() -> void:
	build()


## Builds the land and what stands on it (called from _ready; tests call it directly).
func build() -> void:
	layout = TileLayout.new(map_rows(), origin_col(), bottom_z(), "")
	layout.open_south = ""
	_build_ground()
	_build_water()
	_build_chasms()
	_build_bridges()
	_build_cliffs()
	_build_home_portal()
	_populate()
	_roll_events()
	_roll_hunt()
	_roll_rampager()
	_place_bounty_post()
	Wayside.place(self)   # step 564: before the groves and grass, so nothing grows through them
	for n in chests + blooms + npcs:
		_keep.append(n.position)
	if waystone:
		_keep.append(waystone.position)
	if home_portal:
		_keep.append(home_portal.position)
	_build_groves()
	_build_ruins()
	_build_cliff_faces()
	_build_cliff_trees()
	_build_cliff_grass()
	_build_grass()
	_build_drifts()
	_build_tall()
	_build_chasm_rims()
	_build_dressing()
	ambient = AmbientLife.field(self, hash(name) + 57)
	_flush()


## The Realm Portal home on the C cell, by the map's (closed) south edge.
func _build_home_portal() -> void:
	var cs := layout.find("C")
	if cs.is_empty():
		return
	home_portal = RealmPortal.new()
	home_portal.home = true
	home_portal.title = "Portal to the Frontier Camp"
	home_portal.position = layout.center_v(cs[0]) + Vector3(0, 0, 1.4)
	add_child(home_portal)
	home_portal.used.connect(func(p): portal_home.emit(p))


## Where a traveller from camp appears: just north of the portal home, facing up the track.
func arrival_point() -> Vector3:
	var cs := layout.find("C")
	return (layout.center_v(cs[0]) if not cs.is_empty() else layout.center_v(Vector2i(0, 0))) + Vector3(0, 0.1, -1.8)


# --- Cells -----------------------------------------------------------------------------------

func is_blocked_char(ch: String) -> bool:
	return BLOCKED.contains(ch)


func walkable(c: int, r: int) -> bool:
	return not is_blocked_char(layout.at(c, r))


## What the ground is at a point, for footsteps (step 19): "dirt" on the track, "wood" on a
## bridge, "sand" on the shore, "water" in it, "grass" everywhere else.
func surface_at(p: Vector3) -> String:
	if layout == null:
		return "grass"
	var c := layout.cell_of(p)
	var ch := layout.at(c.x, c.y)
	if ch == "=":
		return "wood"
	if ch == "~":
		return "water"
	if ch == "s":
		return "sand"
	if _on_track(c.x, c.y):
		return "dirt"
	return "grass"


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
## water (sand), B = the water itself, rounded (the ground is cut away where it's over 0.5, so
## lakes and banks curve instead of following the cells), at 1 px per metre over the map. The track is drawn as lines between neighbouring
## track cells, so it bends smoothly through diagonal steps. Cached per map.
static var _masks := {}


func _ground_mat() -> Material:
	var b := layout.bounds()
	var key := _mask_key()
	if not _masks.has(key):
		_masks[key] = _paint_mask(b)
	return EnvMaterials.ground(theme.grass, theme.dry, theme.earth, theme.sand, _masks[key], b, 0.0, theme.get("wet", 0.0), theme.get("relief", Rect2()), theme.get("stone_tone", 1.0), theme.get("flags", 0.0))


func _mask_key() -> int:
	return hash([layout.rows, theme.has("relief")])


func _paint_mask(b: Rect2) -> ImageTexture:
	var w := int(b.size.x)
	var h := int(b.size.y)
	var segs: Array = []
	var water: Array[Vector2] = []
	for r in layout.height:
		for c in layout.width:
			var ch := layout.at(c, r)
			var p := layout.center(c, r)
			if ch == "~" or ch == "k":
				water.append(Vector2(p.x, p.z))
			if not _track_painted(c, r):
				continue
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var n: Vector2i = Vector2i(c, r) + d
				if _track_painted(n.x, n.y):
					# A diagonal step only where the two cells don't already join round a corner.
					if d.x != 0 and d.y != 0 and (_track_painted(c + d.x, r) or _track_painted(c, r + d.y)):
						continue
					var q := layout.center(n.x, n.y)
					segs.append([Vector2(p.x, p.z), Vector2(q.x, q.z)])
	# Water: cell coverage, blurred so the shore curves (B: the ground is cut away above 0.5 and
	# the water shows through), and a wider blur for the sandy bank (G).
	var cover := PackedFloat32Array()
	cover.resize(w * h)
	for wc in water:
		for y in range(maxi(0, int(wc.y - b.position.y - 2.5)), mini(h, int(wc.y - b.position.y + 2.5))):
			for x in range(maxi(0, int(wc.x - b.position.x - 2.5)), mini(w, int(wc.x - b.position.x + 2.5))):
				cover[y * w + x] = 1.0
	var shore := _blur(_blur(cover, w, h, 2), w, h, 2)
	var bank := _blur(_blur(cover, w, h, 5), w, h, 5)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var pt := Vector2(b.position.x + x + 0.5, b.position.y + y + 0.5)
			var dt := 99.0
			for sg in segs:
				dt = minf(dt, Geometry2D.get_closest_point_to_segment(pt, sg[0], sg[1]).distance_to(pt))
			var i := y * w + x
			img.set_pixel(x, y, Color(clampf(1.0 - (dt - 1.2) / 1.6, 0.0, 1.0), clampf(bank[i] * 2.4, 0.0, 1.0), shore[i],
				minf(dt / 4.0, 1.0)))   # A: metres from the track's middle, 4 m = 1 (its ruts, step 628)
	return ImageTexture.create_from_image(img)


## Where the track is painted; a field may join it over a marker (paint only: `_on_track` and walking don't change).
func _track_painted(c: int, r: int) -> bool:
	return _on_track(c, r)


## The track runs through this cell: a track cell, a bridge, or a marker standing on the track
## (a pack, an ambush, an event spot) with track on two sides.
func _on_track(c: int, r: int) -> bool:
	var ch := layout.at(c, r)
	if cell_class(ch) == CLASS_TRACK or ch == "=":
		return true
	if not "paez".contains(ch) or ch == "":
		return false
	var n := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nch := layout.at(c + d.x, r + d.y)
		if cell_class(nch) == CLASS_TRACK or nch == "=":
			n += 1
	return n >= 2


## Cells that get ground: everything but rock, water and bridges (groves stand on meadow).
func _grounded(c: int, r: int) -> bool:
	var ch := layout.at(c, r)
	return ch != "#" and ch != "~" and ch != "=" and ch != "v" and ch != "k"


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
	var ground := _ground_mat()
	for r in layout.height:
		var c := 0
		while c < layout.width:
			var kind := layout.at(c, r)
			if kind != "~" and kind != "k":
				c += 1
				continue
			var start := c
			while c < layout.width and layout.at(c, r) == kind:
				c += 1
			var a := layout.center(start, r)
			var b := layout.center(c - 1, r)
			var ext_w := (RIM + 2) * TileLayout.CELL if start == 0 else 0.0
			var ext_e := (RIM + 2) * TileLayout.CELL if c == layout.width else 0.0
			var x0 := a.x - TileLayout.CELL * 0.5 - ext_w
			var x1 := b.x + TileLayout.CELL * 0.5 + ext_e
			var mid := Vector3((x0 + x1) * 0.5, 0, a.z)
			# The surface reaches 2.5 m under the banks (the ground above is cut away along the
			# rounded shore), and ground with no collision covers the cells' square corners.
			var plane := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(x1 - x0 + 5.0, TileLayout.CELL + 5.0)
			plane.mesh = pm
			plane.material_override = water
			plane.position = mid + Vector3(0, -0.45, 0)
			add_child(plane)
			var cover := MeshInstance3D.new()
			var cm := PlaneMesh.new()
			cm.size = Vector2((c - start) * TileLayout.CELL, TileLayout.CELL)
			cover.mesh = cm
			cover.material_override = ground
			cover.position = Vector3((a.x + b.x) * 0.5, 0, a.z)
			add_child(cover)
			var bedm := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(x1 - x0 + 5.0, 0.4, TileLayout.CELL + 5.0)
			bedm.mesh = bb
			bedm.material_override = bed
			bedm.position = mid + Vector3(0, -1.6, 0)
			add_child(bedm)
			if kind == "~":   # a causeway cell (k) is water with no wall: the subclass walls it until it rises
				_wall(mid + Vector3(0, WALL_H * 0.5 - 1.0, 0), Vector3(x1 - x0, WALL_H, TileLayout.CELL))
			_map_rect(Vector3((a.x + b.x) * 0.5, 0, a.z), Vector2((c - start) * TileLayout.CELL, TileLayout.CELL), "water")
			_count("water")


## Chasms: the ravine itself is part of the terrain (it falls away inside the 'v' cells); here
## each run of chasm cells gets collision to stop you walking off, and its map shape.
func _build_chasms() -> void:
	for r in layout.height:
		var c := 0
		while c < layout.width:
			if layout.at(c, r) != "v":
				c += 1
				continue
			var start := c
			while c < layout.width and layout.at(c, r) == "v":
				c += 1
			var a := layout.center(start, r)
			var b := layout.center(c - 1, r)
			var mid := (a + b) * 0.5
			_wall(mid + Vector3(0, WALL_H * 0.5 - 1.0, 0), Vector3((c - start) * TileLayout.CELL, WALL_H, TileLayout.CELL))
			_map_rect(mid, Vector2((c - start) * TileLayout.CELL, TileLayout.CELL), "chasm")
			_count("chasm", c - start)


## A plank bridge on each '=' cell, running across the water it spans, with posts and rails.
func _build_bridges() -> void:
	var wood := EnvMaterials.flat(theme.wood)
	var dark := EnvMaterials.flat(theme.wood.darkened(0.3))
	for cell in layout.find("="):
		var p := layout.center_v(cell)
		# A bridge runs across whatever it spans (water or a chasm on its two sides).
		var along_z := "~v".contains(layout.at(cell.x - 1, cell.y)) or "~v".contains(layout.at(cell.x + 1, cell.y))
		var over_chasm := "v".contains(layout.at(cell.x - 1, cell.y)) or "v".contains(layout.at(cell.x + 1, cell.y)) \
			or "v".contains(layout.at(cell.x, cell.y - 1)) or "v".contains(layout.at(cell.x, cell.y + 1))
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
			if over_chasm:
				# Trestle legs down into the ravine, and a cross-brace under the deck.
				for t in [-1.6, 1.6]:
					_mesh_box("post", dark, edge + axis * t + Vector3(0, -6.0, 0), Vector3(0.3, 12.0, 0.3))
		if over_chasm:
			_mesh_box("plank", dark, p + Vector3(0, -0.9, 0), (side * deck_w + axis * 0.3).abs() + Vector3(0, 0.3, 0))
		for s in [-1.0, 1.0]:
			var edge: Vector3 = p + side * (deck_w * 0.5 - 0.1) * s
			_mesh_box("rail", wood, edge + Vector3(0, 0.95, 0), (axis * TileLayout.CELL).abs() + Vector3(0.14, 0.14, 0.14))
			_wall(edge + Vector3(0, 0.6, 0), (axis * TileLayout.CELL).abs() + Vector3(0.3, 1.2, 0.3))
		_map_rect(p, Vector2(TileLayout.CELL, TileLayout.CELL), "bridge")
		_count("bridge")


# --- Cliffs ----------------------------------------------------------------------------------

## The rock is one sculpted terrain mesh, not blocks (step 15b). From the open ground (meadow,
## track, shore, water, groves, the camp) a distance field is worked out at 1 m; the rock rises
## from it in a steep, noisy face (its foot pushed back up to TERRAIN_WARP m into the rock, so the
## cliff line wanders instead of following the 5 m grid), then keeps climbing slowly to tall,
## rounded heights further back. Where the nearest open ground lies north of the rock (so the rock
## stands between it and the camera) the face is capped to a low lip that slopes gently up and
## away, so it never hides you. Grass grows where the slope is gentle (the cliff shader).
## Collision stays simple: an invisible wall on each rock cell touching open ground.
const TERRAIN_STEP := 1.0
const TERRAIN_WARP := 1.4
const TERRAIN_CHUNK := 48
const TERRAIN_FLOOR := -1.3
const TERRAIN_ROUND := 2
const CHASM_FLOOR := -12.0


## Whether a chasm has rock walls and a floor (true); false leaves it open sky (the Skyreach Isles).
func _chasm_floor() -> bool:
	return true
static var _terrains := {}
var _t: Dictionary = {}


func _build_cliffs() -> void:
	var rock := EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass, theme.get("cliff_style", 0), theme.get("relief", Rect2()))
	var ground := _ground_mat()
	var key := hash([layout.rows, keep_out()])
	if not _terrains.has(key):
		_terrains[key] = _make_terrain(rock)
	_t = _terrains[key]
	for m in _t.meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = rock
		add_child(mi)
	var ko := keep_out()
	for r in range(-RIM, layout.height + RIM):
		for c in range(-RIM, layout.width + RIM):
			if _open(c, r) or (r >= layout.height and _river_row(r)):
				continue
			var p := layout.center(c, r)
			if ko.size != Vector2.ZERO and ko.grow(2.4).has_point(Vector2(p.x, p.z)):
				continue
			var d := _depth(c, r)
			var lip := d == 1 and _open(c, r - 1)
			cliff_tops[Vector2i(c, r)] = {"h": height_at(p.x, p.z), "depth": d, "lip": lip}
			if d == 1:
				# Ground (no collision) under the edge, for where the rounded face stands back.
				if not (theme.has("relief") and (layout.at(c, r + 1) == "v" or layout.at(c, r - 1) == "v")):     # it hung over the drop as a green shelf
					_add("ground_under", _ground_tile(), ground, Transform3D(Basis(), Vector3(p.x, 0, p.z)))
				_wall(p + Vector3(0, WALL_H * 0.5 - 1.0, 0), Vector3(TileLayout.CELL, WALL_H, TileLayout.CELL), true)
				_boulders(c, r, rock)
			_count("cliff")


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(height_at(p.x, p.z), 0.0) + 0.05, p.z)


## Terrain height at a world point (bilinear over the 1 m grid; 0 outside it).
func height_at(x: float, z: float) -> float:
	if _t.is_empty():
		return 0.0
	var fx: float = (x - _t.x0) / TERRAIN_STEP
	var fz: float = (z - _t.z0) / TERRAIN_STEP
	var nx: int = _t.nx
	var nz: int = _t.nz
	if fx < 0.0 or fz < 0.0 or fx > nx - 1 or fz > nz - 1:
		return 0.0
	var ix := mini(int(fx), nx - 2)
	var iz := mini(int(fz), nz - 2)
	var tx := fx - ix
	var tz := fz - iz
	var h: PackedFloat32Array = _t.h
	var a := lerpf(h[iz * nx + ix], h[iz * nx + ix + 1], tx)
	var b := lerpf(h[(iz + 1) * nx + ix], h[(iz + 1) * nx + ix + 1], tx)
	return lerpf(a, b, tz)


## How steep the terrain is at a point (0 flat .. 1 vertical-ish).
func slope_at(x: float, z: float) -> float:
	var dx := height_at(x + 0.7, z) - height_at(x - 0.7, z)
	var dz := height_at(x, z + 0.7) - height_at(x, z - 0.7)
	return clampf(Vector2(dx, dz).length() / 1.4 * 0.5, 0.0, 1.0)


func _sample_open(x: float, z: float, ko: Rect2) -> bool:
	if ko.size != Vector2.ZERO and ko.grow(0.5).has_point(Vector2(x, z)):
		return true
	var k := layout.cell_of(Vector3(x, 0, z))
	return _open(k.x, k.y) or (k.y >= layout.height and _river_row(k.y))


func _make_terrain(_rock: Material) -> Dictionary:
	var b := layout.bounds()
	var ko := keep_out()
	var x0 := b.position.x - RIM * TileLayout.CELL
	var z0 := b.position.y - RIM * TileLayout.CELL
	var nx := int((b.size.x + 2 * RIM * TileLayout.CELL) / TERRAIN_STEP) + 1
	var nz := int((b.size.y + 2 * RIM * TileLayout.CELL) / TERRAIN_STEP) + 1
	var n := nx * nz
	# Nearest open sample for every sample (a two-pass vector distance transform).
	var near_x := PackedFloat32Array()
	var near_z := PackedFloat32Array()
	near_x.resize(n)
	near_z.resize(n)
	var open := PackedByteArray()
	open.resize(n)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var gorge := PackedFloat32Array()
	gorge.resize(n)
	for iz in nz:
		for ix in nx:
			var x := x0 + ix * TERRAIN_STEP
			var z := z0 + iz * TERRAIN_STEP
			raw[iz * nx + ix] = 1.0 if _sample_open(x, z, ko) else 0.0
			var k := layout.cell_of(Vector3(x, 0, z))
			gorge[iz * nx + ix] = 1.0 if _chasm_cell(k) else 0.0
	# Chasms: the same soft outline, falling away inside the chasm cells only.
	var deep := _blur(_blur(gorge, nx, nz, TERRAIN_ROUND), nx, nz, TERRAIN_ROUND)
	# Round the 5 m grid off the outline: blur the open/rock mask (two box passes each way, a
	# soft tent about 2.5 m across) and cut it at half, so a staircase of cells becomes a
	# slanting cliff line and corners become curves. The camp stays open whatever happens.
	var soft := _blur(_blur(raw, nx, nz, TERRAIN_ROUND), nx, nz, TERRAIN_ROUND)
	var cut := PackedFloat32Array()
	cut.resize(n)
	for iz in nz:
		for ix in nx:
			var i := iz * nx + ix
			var x := x0 + ix * TERRAIN_STEP
			var z := z0 + iz * TERRAIN_STEP
			var in_camp := ko.size != Vector2.ZERO and ko.grow(0.5).has_point(Vector2(x, z))
			if soft[i] >= 0.5 or in_camp:
				open[i] = 1
				cut[i] = 1.0 if deep[i] < 0.5 else 0.0
				near_x[i] = x
				near_z[i] = z
			else:
				near_x[i] = 1.0e9
				near_z[i] = 1.0e9
	var fwd := [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
	var bwd := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1)]
	for pass_i in 2:
		var offs: Array = fwd if pass_i == 0 else bwd
		for k in n:
			var i := k if pass_i == 0 else n - 1 - k
			if open[i] == 1:
				continue
			var ix := i % nx
			@warning_ignore("integer_division")
			var iz := i / nx
			var x := x0 + ix * TERRAIN_STEP
			var z := z0 + iz * TERRAIN_STEP
			var best := Vector2(near_x[i] - x, near_z[i] - z).length_squared()
			for o in offs:
				var jx: int = ix + o.x
				var jz: int = iz + o.y
				if jx < 0 or jz < 0 or jx >= nx or jz >= nz:
					continue
				var j := jz * nx + jx
				var dd := Vector2(near_x[j] - x, near_z[j] - z).length_squared()
				if dd < best:
					best = dd
					near_x[i] = near_x[j]
					near_z[i] = near_z[j]
	# Heights.
	var noise := FastNoiseLite.new()
	noise.seed = hash(layout.rows) % 100000
	noise.frequency = 0.08
	noise.fractal_octaves = 3
	var big := FastNoiseLite.new()
	big.seed = noise.seed + 7
	big.frequency = 0.025
	var h := PackedFloat32Array()
	h.resize(n)
	for i in n:
		var x := x0 + (i % nx) * TERRAIN_STEP
		@warning_ignore("integer_division")
		var z := z0 + (i / nx) * TERRAIN_STEP
		if open[i] == 1:
			h[i] = TERRAIN_FLOOR   # tucked under the ground
			if deep[i] > 0.5:
				# Into the chasm: sheer walls, a rough floor far below.
				var fall := smoothstep(0.52, 0.92, deep[i])
				h[i] = lerpf(TERRAIN_FLOOR, CHASM_FLOOR, fall) + noise.get_noise_2d(x * 1.3, z * 1.3) * 1.2 * fall

			continue
		var v := Vector2(x - near_x[i], z - near_z[i])
		var d := v.length()
		var warp := (noise.get_noise_2d(x * 0.6, z * 0.6) * 0.5 + 0.5) * TERRAIN_WARP
		var dd := d - 0.5 - warp
		if dd <= 0.0:
			h[i] = TERRAIN_FLOOR * 0.5   # ground where the face stands back
			continue
		var rise := clampf(dd / 1.8, 0.0, 1.0)
		rise = 1.0 - (1.0 - rise) * (1.0 - rise)
		var top := 4.4 + 0.22 * minf(d, 24.0) + (big.get_noise_2d(x, z) * 0.5 + 0.5) * 2.2
		# Rock in front of open ground (the camera side): a low lip sloping up and away.
		var south := clampf(v.y / maxf(d, 0.001), 0.0, 1.0)
		var lipness := south * south
		var lip_top := 0.9 + 0.75 * d
		top = lerpf(top, minf(top, lip_top), lipness)
		# From just under the ground (so the foot doesn't flicker against it) up to the top.
		h[i] = lerpf(-0.4, top, rise) + noise.get_noise_2d(x * 1.7, z * 1.7) * 0.35 * rise
	# Meshes, in chunks (so the camera can cull what's off screen).
	var meshes: Array = []
	var cz := 0
	while cz < nz - 1:
		var ez := mini(cz + TERRAIN_CHUNK, nz - 1)
		var cx := 0
		while cx < nx - 1:
			var ex := mini(cx + TERRAIN_CHUNK, nx - 1)
			meshes.append(_terrain_chunk(h, nx, nz, x0, z0, cx, cz, ex, ez, cut))
			cx = ex
		cz = ez
	return {"meshes": meshes.filter(func(m): return m != null), "h": h, "nx": nx, "nz": nz, "x0": x0, "z0": z0}


## A chasm cell, or a bridge over one (the ravine runs on beneath it).
func _chasm_cell(k: Vector2i) -> bool:
	var ch := layout.at(k.x, k.y)
	if ch == "v":
		return true
	if ch != "=":
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if layout.at(k.x + d.x, k.y + d.y) == "v":
			return true
	return false


## A box blur of radius r samples, along x then along z.
func _blur(src: PackedFloat32Array, nx: int, nz: int, r: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(src.size())
	var out := PackedFloat32Array()
	out.resize(src.size())
	var span := float(2 * r + 1)
	for iz in nz:
		var row := iz * nx
		for ix in nx:
			var t := 0.0
			for k in range(-r, r + 1):
				t += src[row + clampi(ix + k, 0, nx - 1)]
			tmp[row + ix] = t / span
	for iz in nz:
		for ix in nx:
			var t := 0.0
			for k in range(-r, r + 1):
				t += tmp[clampi(iz + k, 0, nz - 1) * nx + ix]
			out[iz * nx + ix] = t / span
	return out


func _terrain_chunk(h: PackedFloat32Array, nx: int, nz: int, x0: float, z0: float, cx: int, cz: int,
		ex: int, ez: int, ground: PackedFloat32Array) -> ArrayMesh:
	var w := ex - cx + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var any_rock := false
	for iz in range(cz, ez + 1):
		for ix in range(cx, ex + 1):
			var i := iz * nx + ix
			any_rock = any_rock or ground[i] < 0.5
			verts.append(Vector3(x0 + ix * TERRAIN_STEP, h[i], z0 + iz * TERRAIN_STEP))
			var hl := h[iz * nx + maxi(ix - 1, 0)]
			var hr := h[iz * nx + mini(ix + 1, nx - 1)]
			var hu := h[maxi(iz - 1, 0) * nx + ix]
			var hd := h[mini(iz + 1, nz - 1) * nx + ix]
			norms.append(Vector3(hl - hr, 2.0 * TERRAIN_STEP, hu - hd).normalized())
	if not any_rock:
		return null
	for iz in range(0, ez - cz):
		for ix in range(0, ex - cx):
			var a := iz * w + ix
			var gi := (cz + iz) * nx + cx + ix
			# Skip quads that are all open (they'd sit under the ground anyway).
			if ground[gi] > 0.5 and ground[gi + 1] > 0.5 and ground[gi + nx] > 0.5 and ground[gi + nx + 1] > 0.5:
				continue
			# Open sky under a chasm (the Skyreach): no ravine walls or floor, only air down to the deep.
			if not _chasm_floor() and minf(minf(h[gi], h[gi + 1]), minf(h[gi + nx], h[gi + nx + 1])) < TERRAIN_FLOOR - 0.25:
				continue
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	if idx.is_empty():
		return null   # every quad was open: a surface with no triangles is an engine error
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


const FACE_WIDTH := 6.6


## One boulder from the field kit (GDD 21 §3 E2): size 0 small (about 0.8 m across), 1 medium
## (1.7 m), 2 large (3.4 m); random turn and a little size variation. The old squashed sphere
## stands in when the kit isn't built.
func _boulder(at: Vector3, size: int, rock: Material) -> void:
	var id: StringName = FieldKit.BOULDERS[size]
	var jitter := rng.randf_range(0.8, 1.25)
	var turned := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(jitter, jitter * rng.randf_range(0.85, 1.15), jitter))
	# Collision: a round collider a little inside the visible rock (about 0.8 / 1.7 / 3.4 m across).
	var across: float = [0.8, 1.7, 3.4][size] * jitter
	_solid_cylinder(at - Vector3(0, 0.2, 0), across * 0.42, across * 0.55 + 0.2)
	if FieldKit.has(id):
		_add(String(id), FieldKit.mesh(id, theme), FieldKit.material("rock", theme), Transform3D(turned, at))
	else:
		var s: float = [0.5, 1.0, 1.9][size] * jitter
		_add("boulder", _unit_sphere(), rock, Transform3D(turned * Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), at + Vector3(0, s * 0.2, 0)))
	_count("boulder")


## A world rectangle (x, z) where no cliff face is placed (the gate's front stands there).
func face_keep_out() -> Rect2:
	return Rect2()


## Sculpted cliff faces (GDD 21 §3 E2): along the rock the camera sees (the tall back lips and the
## sides, never the low lips toward the camera) a kit piece stands in front of the heightfield's
## steep, stepped face: columns, ledges and creases, a fallen block here and there. The heightfield
## stays the collision and the ground above; each piece's foot is found by walking into the rock
## until the terrain is 1.5 m up, its height follows the terrain behind it, and it fades into the
## slope at its sides and top.
func _build_cliff_faces() -> void:
	if not FieldKit.has(FieldKit.CLIFFS[0]):
		return
	var rock := FieldKit.material("rock", theme)
	var pieces: Array = theme.get("cliffs", FieldKit.CLIFFS)
	var skip := face_keep_out()
	var n_faces := 0
	for k in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.depth != 1:
			continue
		for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var nb: Vector2i = k + dir
			if not _open(nb.x, nb.y) or layout.at(nb.x, nb.y) in ["v", "="]:
				continue
			var out := Vector3(dir.x, 0, dir.y)
			var edge := layout.center(k.x, k.y) + out * (TileLayout.CELL * 0.5)
			if skip.size != Vector2.ZERO and skip.has_point(Vector2(edge.x, edge.z)):
				continue
			var along := Vector3(dir.y, 0, dir.x) * rng.randf_range(-0.6, 0.6)
			edge += along
			var t := -1.0
			while t < 4.0 and height_at(edge.x - out.x * t, edge.z - out.z * t) < 1.5:
				t += 0.25
			var foot := edge - out * t
			# The piece's back plane must lie inside the rock along its whole width: its height
			# follows the lowest terrain there (and behind it), so no corner or top shows.
			var tangent := Vector3(dir.y, 0, dir.x)
			var back := foot - out * 1.3
			var top := height_at(foot.x - out.x * 2.5, foot.z - out.z * 2.5)
			for side in [-0.8, -0.4, 0.4, 0.8]:
				var sp: Vector3 = back + tangent * (FACE_WIDTH * 0.5 * side)
				top = minf(top, height_at(sp.x, sp.z))
			if top < 3.0:
				continue
			var id: StringName = pieces[rng.randi() % pieces.size()]
			var sy := clampf(top * 0.85 / FieldKit.CLIFF_H, 0.35, 1.0)
			var turned := Basis(Vector3.UP, atan2(out.x, out.z)) * Basis.from_scale(
				Vector3(FACE_WIDTH / FieldKit.CLIFF_W * rng.randf_range(0.95, 1.1), sy, rng.randf_range(1.0, 1.3)))
			_face(id, rock, Transform3D(turned, foot - out * 0.5))
			# The piece juts out past the cell wall: stop the player at its front (its back plane is
			# z = 0 and it stands about 1.8 m deep; the box is kept a touch inside the visible rock).
			var face_h := clampf(top, 2.0, 5.0)
			_solid_box(foot - out * 0.5 + out * 0.8 + Vector3(0, face_h * 0.5, 0),
				Vector3(FACE_WIDTH * 0.85, face_h, 1.6), atan2(out.x, out.z))
			n_faces += 1
	_count("cliff_face", n_faces)


## One face piece in place (a region hook, step 274: the Grounds stand lab buildings here). `xf` fits a piece
## 10 m wide and 9 m tall to the cliff.
func _face(id: StringName, rock: Material, xf: Transform3D) -> void:
	_add(String(id), FieldKit.mesh(id, theme), rock, xf)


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
		# Boulders are solid now: none may stand where the gate's front is (the way to the door).
		var gate := face_keep_out()
		if gate.size != Vector2.ZERO and gate.grow(1.0).has_point(Vector2(at.x, at.z)):
			continue
		_boulder(at, [0, 0, 1, 1, 2][rng.randi() % 5], rock)


# --- Trees, grass, ruins -------------------------------------------------------------------------

## One tree (art/field/tree_*.glb, built in Blender): a bent trunk with root flare, branches and
## layered leaf lobes, in one of three shapes, turned at random. No collision unless `solid`; the
## collider is a cylinder the trunk's own width (0.28 m radius at scale 1: the trunk's foot).
func _tree(at: Vector3, s: float, solid: bool = false) -> void:
	if solid:
		# Stopped when you touch the bark, not a box away from it.
		_solid_cylinder(at, 0.28 * s, 3.0 * s)
	var kinds: Array = theme.get("trees", FieldKit.TREES)
	var id: StringName = kinds[rng.randi() % kinds.size()]
	var trunk := FieldKit.part(id, "bark")
	var crown := FieldKit.part(id, "leaf")
	var tint: Color = theme.leaves[rng.randi() % theme.leaves.size()]
	if trunk == null or crown == null:
		_tree_blobs(at, s, tint)
		return
	var bark := EnvMaterials.bark(theme.bark)
	var leaves := EnvMaterials.foliage(Color.WHITE, 0.03)
	var foliage := FieldKit.part(id, "leaves")     # crowns of real leaves: bent by one wind, so they turn only a little
	var yaw := rng.randf() * TAU
	if foliage != null and theme.get("windy", false):
		yaw = (yaw / TAU - 0.5) * 0.9
	var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s * rng.randf_range(0.92, 1.1), s)), at)
	_add("trunk", trunk, bark, xf)
	tint = tint.lightened(rng.randf_range(-0.1, 0.12))
	if foliage != null:
		_add("leaves", foliage, leaves, xf, tint)
	_add("canopy", crown, leaves, xf, tint)
	_count("tree")


## The old tree (a cylinder and three blobs), used only if the Blender pieces are missing.
func _tree_blobs(at: Vector3, s: float, tint: Color) -> void:
	var bark := EnvMaterials.flat(theme.bark)
	var leaves := EnvMaterials.foliage(Color.WHITE, 0.025)
	var h := 2.2 * s
	_add("trunk", _unit_cylinder(), bark, Transform3D(Basis.IDENTITY.scaled(Vector3(0.45 * s, h, 0.45 * s)), at + Vector3(0, h * 0.5, 0)))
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
		_tree(p + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)), rng.randf_range(1.15, 1.4), true)
		for i in rng.randi_range(1, 2):
			var a := rng.randf() * TAU
			_tree(p + Vector3(cos(a), 0, sin(a)) * 1.6, rng.randf_range(0.75, 0.95), true)
		_map_rect(p, Vector2(TileLayout.CELL, TileLayout.CELL), "grove")


## Trees on the cliff tops: on the tall rock behind and beside the ground, never on the low
## lips in front (they'd hide you).
func _build_cliff_trees() -> void:
	for k in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.lip or info.depth > 3 or rng.randf() > theme.get("cliff_tree_share", 0.3):
			continue
		var p := layout.center(k.x, k.y) + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8))
		if slope_at(p.x, p.z) > 0.35 or height_at(p.x, p.z) < 1.0:
			continue
		p.y = height_at(p.x, p.z) - 0.1
		_tree(p, rng.randf_range(0.8, 1.3))


## A region hook (step 180): false keeps a tuft off a spot (Gloamfen: out of its toxic pools).
func _grass_ok(_at: Vector3) -> bool:
	return true


## The same for the drifts and tall plants (step 640), which roll their own dice, so a field may keep more clear.
func _drift_ok(at: Vector3) -> bool:
	return _grass_ok(at)


## Tall plants only (step 656): what must stay in sight over them (the Skyreach's hook lines).
func _tall_ok(_at: Vector3) -> bool:
	return true


## Grass tufts and flowers on the meadow, reeds on the shore.
func _build_grass() -> void:
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.14, 0.85)
	var flower_mat := EnvMaterials.foliage(Color.WHITE, 0.05, 0.6)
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
				if not _clear(at, 1.4) or not _grass_ok(at):
					continue
				var thin := rich_at(at) > 0.5   # the drifts and reed beds stand here instead (_build_drifts, _build_tall)
				var tall := 2.6 if cls == CLASS_SHORE else 1.0
				var s := rng.randf_range(0.7, 1.2)
				var col: Color = theme.reeds if cls == CLASS_SHORE else theme.tuft
				var blades := _tuft_for(rng.randi())
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * tall, s)), at)
				col = col.lightened(rng.randf_range(-0.12, 0.15))
				if thin:
					continue   # every roll above is still made, so the rest of the field stays as it was
				_add("tuft", blades, foliage, xf, col)
				_count("tuft")
			if (cls == CLASS_GRASS or cls == CLASS_TRACK) and rng.randf() < 0.12 and FieldKit.has(&"boulder_s"):
				# Detail: a few small stones lying about (no collision; too small to trip on).
				var sc := p + Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0))
				if _clear(sc, 1.4):
					for i in rng.randi_range(1, 3):
						var at := sc + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
						var k := rng.randf_range(0.22, 0.5)
						_add("pebble", FieldKit.mesh(&"boulder_s", theme), FieldKit.material("rock", theme),
							Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(k, k * 0.8, k)), at))
						_count("pebble")
			if cls == CLASS_GRASS and rng.randf() < theme.get("flower_share", 0.3):
				# A little clump of one colour.
				var fc: Color = theme.flowers[rng.randi() % theme.flowers.size()]
				var clump := p + Vector3(rng.randf_range(-1.8, 1.8), 0.1, rng.randf_range(-1.8, 1.8))
				for i in rng.randi_range(3, 6):
					var at := clump + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
					if _clear(at, 1.4):
						_add("flower", _unit_sphere(), flower_mat, Transform3D(Basis.IDENTITY.scaled(Vector3(0.12, 0.08, 0.12)), at), fc)
						_count("flower")


## Within this of a pack, event spot, ambush, trip zone or chest nothing grows over DRIFT_LOW: fights and their warnings
## stay clear (PLAN-environments section 4).
const DRIFT_FIGHT := 9.0
const DRIFT_LOW := 0.35
const DRIFT_FIGHTS := "paze$MPSw1234"     # packs, ambushes, trips, events, chests, and the siege's yard and lanes
const SWARD_TALL := 0.27     # the sward pieces' own height

## Grass that grows in drifts (step 628): dense low patches with bare gaps between, thicker along the track's edge, and
## heather and gorse in their own drifts. Its own dice, so no event or pack moves when a plant does.
func _build_drifts() -> void:
	var area: Rect2 = theme.get("relief", Rect2())
	if not area.has_area() or not FieldKit.has(FieldKit.SWARDS[0]):
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name) + 628
	var where := FastNoiseLite.new()
	where.seed = 628
	where.frequency = 0.09
	var fights: Array[Vector3] = []
	for ch in theme.get("fights", DRIFT_FIGHTS):
		for cell in layout.find(ch):
			fights.append(layout.center_v(cell))
	var grass := EnvMaterials.foliage(Color.WHITE, 0.1, 0.85)
	var bloom := EnvMaterials.foliage(Color.WHITE, 0.08, 0.6)
	for r in layout.height:
		for c in layout.width:
			var cls := cell_class(layout.at(c, r))
			if not walkable(c, r) or (cls != CLASS_GRASS and cls != CLASS_TRACK):
				continue
			var mid := layout.center(c, r)
			if rich_at(mid) <= 0.0:
				continue
			var close := fights.filter(func(q: Vector3) -> bool: return Vector2(q.x - mid.x, q.z - mid.z).length() < DRIFT_FIGHT + 3.6)
			var siege := "MPSw1234".contains(layout.at(c, r))
			for i in int(theme.get("drift_tries", 50)):
				var at := mid + Vector3(dice.randf_range(-2.5, 2.5), 0, dice.randf_range(-2.5, 2.5))
				var roll := dice.randf()
				var turn := Basis(Vector3.UP, dice.randf() * TAU)
				var size := dice.randf_range(0.8, 1.25)
				var shade := dice.randf_range(-0.1, 0.1)
				var kind := dice.randi()
				var off_track := _from_track(at)
				if off_track < 2.1 or not _clear(at, 1.0) or not _drift_ok(at):
					continue
				var n := where.get_noise_2d(at.x, at.z)          # -1..1, drifts about 8 m across
				var moor := where.get_noise_2d(at.x + 300.0, at.z)
				var thick := clampf(0.36 + n * 2.2, 0.03, 1.0) * rich_at(at)
				if off_track < 3.0:
					thick = maxf(thick, 0.55 * rich_at(at))
				if siege:
					thick *= 0.4   # the calmest ground in the field
				if roll > thick:
					continue
				var low := close.any(func(f: Vector3) -> bool: return Vector2(f.x - at.x, f.z - at.z).length() < DRIFT_FIGHT)
				if moor > 0.18 and off_track > 3.0 and roll < thick * 0.3:
					var pair: Array = theme.moor.keys()      # a low plant, and one that may stand taller away from fights
					var id: StringName = pair[0] if low or kind % 4 != 0 else pair[1]
					var k := size * (0.8 if low else 1.0)
					var stand := Transform3D(turn * Basis.from_scale(Vector3(k, k, k)), at)
					_add("moor", FieldKit.part(id, "grass"), grass, stand, (theme.moor[id][0] as Color).lightened(shade))
					if FieldKit.part(id, "cap") != null:
						_add("moor", FieldKit.part(id, "cap"), bloom, stand, (theme.moor[id][1] as Color).lightened(shade))
					_count(String(id))
					drifts.get_or_add(id, []).append(stand)
					continue
				var tall := size if low else size * (1.0 + maxf(n, 0.0) * 1.6)
				var tone: Color = (theme.tuft as Color).lerp(theme.dry, clampf(0.35 - n, 0.0, 0.7))
				var sward := FieldKit.SWARDS[kind % FieldKit.SWARDS.size()]
				var lie := Transform3D(turn * Basis.from_scale(Vector3(size, tall, size)), at)
				drifts.get_or_add(sward, []).append(lie)
				_add("tuft", FieldKit.part(sward, "grass"), grass, lie, (tone.darkened(0.2).lerp(tone.lightened(0.02), clampf(n * 2.2, 0.0, 1.0))).lightened(shade))
				_count("sward")


## Tall plants (step 634): ferns at the foot of rock and round groves, dry grass in patches away from the track, reeds in
## beds along the water. None within DRIFT_FIGHT of a fight. Their own dice.
const TALL_OFF_TRACK := 3.6

func _build_tall() -> void:
	if not theme.has("tall") or not FieldKit.has(FieldKit.TALL[0]):
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name) + 634
	var where := FastNoiseLite.new()
	where.seed = 634
	where.frequency = 0.07
	var fights: Array[Vector3] = []
	for ch in theme.get("fights", DRIFT_FIGHTS):
		for cell in layout.find(ch):
			fights.append(layout.center_v(cell))
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in layout.height:
		for c in layout.width:
			var cls := cell_class(layout.at(c, r))
			if not walkable(c, r) or (cls != CLASS_GRASS and cls != CLASS_SHORE):
				continue
			var mid := layout.center(c, r)
			var close := fights.filter(func(q: Vector3) -> bool: return Vector2(q.x - mid.x, q.z - mid.z).length() < DRIFT_FIGHT + 3.6)
			for d: Vector2i in dirs:
				var next := layout.at(c + d.x, r + d.y)
				var side := Vector3(-d.y, 0, d.x)
				var out := Vector3(d.x, 0, d.y)
				if next == "#" or next == "T":
					for i in 3:
						_plant(&"fern", mid + out * dice.randf_range(1.2, 2.4) + side * dice.randf_range(-2.4, 2.4), dice, close, 0.4)
				elif next == "~":
					for i in 9:
						var at := mid + out * dice.randf_range(0.6, 2.2) + side * dice.randf_range(-2.5, 2.5)
						_plant(&"reed", at, dice, close, clampf(0.25 + where.get_noise_2d(at.x, at.z) * 3.2, 0.02, 1.0))
			if cls == CLASS_GRASS:
				for i in 20:
					var at := mid + Vector3(dice.randf_range(-2.5, 2.5), 0, dice.randf_range(-2.5, 2.5))
					_plant(&"drygrass", at, dice, close, clampf((where.get_noise_2d(at.x + 500.0, at.z) - 0.22) * 7.0, 0.0, 0.9))


## One tall plant, if its place is clear and the dice (`chance`) say so. Every roll is made either way.
func _plant(id: StringName, at: Vector3, dice: RandomNumberGenerator, close: Array[Vector3], chance: float) -> void:
	var roll := dice.randf()
	var turn := dice.randf_range(-0.5, 0.5) if id == &"drygrass" else dice.randf() * TAU     # the wind lays dry grass one way
	var k := dice.randf_range(0.8, 1.2)
	var shade := dice.randf_range(-0.12, 0.1)
	if not theme.tall.has(id) or roll > chance or _from_track(at) < TALL_OFF_TRACK or not _clear(at, 1.2) or not _drift_ok(at):
		return
	if close.any(func(f: Vector3) -> bool: return Vector2(f.x - at.x, f.z - at.z).length() < DRIFT_FIGHT) or not _tall_ok(at):
		return
	var xf := Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(k, k, k)), at)
	var tones: Array = theme.tall[id]
	for i in tones.size():
		var part := FieldKit.part(id, ["grass", "cap", "bark"][i])
		if part != null:
			_add("tall", part, EnvMaterials.foliage(Color.WHITE, 0.09, 0.7), xf, (tones[i] as Color).lightened(shade))
	drifts.get_or_add(id, []).append(xf)
	_count(String(id))


## A broken ledge along a chasm's straight edge (step 629), on the drop's side of the wall that stops you: it hides the ruler
## line and is never ground you could stand on, so it needs no collider.
func _build_chasm_rims() -> void:
	if not theme.has("relief") or not FieldKit.has(FieldKit.RIMS[0]):
		return
	var rock := FieldKit.material("rock", theme)
	for cell in layout.find("v"):
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not walkable(cell.x + d.x, cell.y + d.y) or layout.at(cell.x + d.x, cell.y + d.y) == "=":
				continue
			var id: StringName = FieldKit.RIMS[(cell.x + cell.y * 3 + d.x) % FieldKit.RIMS.size()]
			var edge := layout.center_v(cell) + Vector3(d.x, 0, d.y) * TileLayout.CELL * 0.5
			_add(String(id), FieldKit.mesh(id, theme), rock, Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y))
				* Basis.from_scale(Vector3(1, 1, theme.get("rim_out", 1.0))), edge))
			_count("rim")


## Metres from the middle of the track at a point (4 or more: well off it); read from the ground's own mask.
func _from_track(p: Vector3) -> float:
	var b := layout.bounds()
	var key := _mask_key()
	if not _mask_images.has(key):
		_ground_mat()
		_mask_images[key] = (_masks[key] as ImageTexture).get_image()
	var img: Image = _mask_images[key]
	return img.get_pixel(clampi(int(p.x - b.position.x), 0, img.get_width() - 1), clampi(int(p.z - b.position.y), 0, img.get_height() - 1)).a * 4.0


static var _mask_images := {}


## A region's own dressing after the shared pass (Gloamfen's swamp kit); none by default.
func _build_dressing() -> void:
	pass


## Tufts and the odd stone on the cliff tops nearest the ground (the low lips especially, which
## fill the bottom of the screen), so they read as overgrown rock, not flat slabs.
func _build_cliff_grass() -> void:
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.14, 0.85)
	var rock := EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass, theme.get("cliff_style", 0), theme.get("relief", Rect2()))
	for k in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.depth > 2:
			continue
		var p := layout.center(k.x, k.y)
		for i in (12 if info.lip else 6):
			var at := p + Vector3(rng.randf_range(-2.4, 2.4), 0, rng.randf_range(-2.4, 2.4))
			if slope_at(at.x, at.z) > 0.3:
				continue
			at.y = height_at(at.x, at.z) - 0.03
			var s := rng.randf_range(0.8, 1.4)
			var blades := rng.randi()
			var piece := _tuft_for(blades)
			if theme.has("relief"):
				piece = FieldKit.part(FieldKit.SWARDS[blades % FieldKit.SWARDS.size()], "grass")
				s *= 1.25
			_add("tuft", piece, foliage, Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
				* Basis.from_scale(Vector3(s, s, s)), at), (theme.tuft as Color).lightened(rng.randf_range(-0.15, 0.1)))
		if rng.randf() < 0.5:
			_boulder(_on_ground(p + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8))), rng.randi() % 2, rock)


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


## Step 45 (C): bigger packs stand in a wider ring, so their members keep about a body apart.
static func _ring_grow(n: int) -> float:
	return 0.25 * maxi(0, n - 4)


## A pack: a few dormant enemies that amble about until you come near, then fight together.
## A pack of sentries round `at`. `commander`: "roll" (a Warcaller leads it COMMANDER_CHANCE of the
## time, GDD 17 C), "always" (a warband) or "never". The commander stands a few metres off its
## squad and musters it when it first looks round (Squad.muster).
## `affinity` forces one colour on the whole pack (a colour pack); `variants` pins a member's
## variant (-1 rolls it). `lead_kind`: the commander that leads it (step 128: region 2's recipes
## name the Bogmarshal).
func _pack(at: Vector3, kinds: Array, commander: String = "roll", affinity: int = -1,
		variants: Array = [], underling: String = "", lead_kind: String = "Warcaller") -> Array[Enemy]:
	var lead := commander == "always" or (commander == "roll" and rng.randf() < Tuning.COMMANDER_CHANCE)
	var all: Array = kinds.duplicate()
	if lead:
		all.append(lead_kind)
		all.append(underling if underling != "" else Encounter.underling(rng, lead_kind))   # step 67; step 225: the commander's own odds
	var made: Array[Enemy] = []
	for i in all.size():
		var e := Enemy.new()
		var v: int = variants[i] if i < variants.size() and variants[i] >= 0 else VariantRoller.roll(rng, mode)
		var is_cmd := EnemyProfiles.is_commander(all[i])
		var under: bool = not is_cmd and Encounter.role(all[i]) == "underling"
		if is_cmd or under:
			v = Enums.Variant.NORMAL
		e.setup(all[i], Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + (1 if v == Enums.Variant.ELITE else 0),
			v, 0, mode, affinity if affinity >= 0 else Affinity.roll(rng, v, mode, affinity_weights))
		e.make_sentry(3.0 if not is_cmd and not under else 1.2)
		if is_cmd:
			var a := rng.randf() * TAU
			e.position = settle(at + Vector3(cos(a), 0, sin(a)) * 3.6 + Vector3(0, 0.1, 0), at)
		elif under:   # beside its commander, a little behind it
			var cp: Vector3 = made[made.size() - 1].position
			var out := Vector3(cp.x - at.x, 0, cp.z - at.z).normalized()
			e.position = settle(cp + out * 1.4 + out.cross(Vector3.UP) * 1.0, cp)
		else:
			var a := TAU * i / kinds.size()
			var out := Vector3(cos(a), 0, sin(a))
			if e.profile.get("rooted", false):
				# A rooted plant stands further out, facing away from the pack: together they
				# cover every side, so you pick which one to go round.
				e.position = settle(at + out * (2.6 + _ring_grow(kinds.size())) + Vector3(0, 0.1, 0), at)
				e.rotation.y = atan2(-out.x, -out.z)
			else:
				e.position = settle(at + out * (1.6 + _ring_grow(kinds.size())) + Vector3(0, 0.1, 0), at)
		add_child(e)
		pack_enemies.append(e)
		made.append(e)
		enemy_spawned.emit.call_deferred(e)
	if lead and made.size() >= 2:
		Enemy.bind_underling(made[made.size() - 2], made[made.size() - 1])
	return made


## A pack from an encounter recipe (Encounter.pack, GDD 17 G): its line-up, its commander (rolled
## or always) and its forced colour. Returns the pack's enemies.
## `place`: which of Tuning.EXTRA_BODIES it brings (step 570; &"" for none).
func _pack_recipe(at: Vector3, recipe: String, place: StringName = &"field_pack") -> Array[Enemy]:
	var p := Encounter.pack(recipe, rng, mode, affinity_weights, place)
	if place == &"field_pack" and p.commander:
		_bring_elite(p.variants)
	return _pack(at, p.kinds, "always" if p.commander else "never", p.affinity, p.variants, p.underling,
		p.commander_kind)


## Step 651 (owner's playtest 6): in regions 2 to 4 one led pack in five has an Elite in its ranks for certain, in place of one of its own.
func _bring_elite(variants: Array) -> void:
	if self is SaltmereFlats or Enums.Variant.ELITE in variants or rng.randf() >= Tuning.LED_PACK_ELITE:
		return
	var free := range(variants.size()).filter(func(i): return variants[i] < 0)
	if not free.is_empty():
		variants[free[rng.randi() % free.size()]] = Enums.Variant.ELITE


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
	r.entry_level = entry_level
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.center_v(cell)
	add_child(r)
	r.sealed.connect(func(x): room_sealed.emit(x))
	r.cleared.connect(func(x): room_cleared.emit(x))
	r.enemy_spawned.connect(func(e): enemy_spawned.emit(e))
	triggers.append(r)
	return r


## A trip zone (z): one cell of track that springs an emergence when you step on it.
func _trip(id: StringName, cell: Vector2i, waves: Array) -> AmbushRoom:
	var r := _trigger(id, cell, waves)
	r.size = Vector2(8, 8)
	triggers.erase(r)
	trip_zones.append(r)
	return r


## A spawn spot kept on ground and clear of props (step 192: packs and event rings used to put
## enemies in pools, water, rock and the middle of a cage or a well beside the pack's cell). `p` if a
## body standing there is on open ground (`margin` m all round) and touches no static collider, else
## the same ring turned round `center` in 30 degree steps, then drawn in to 70% of its radius.
func settle(p: Vector3, center: Vector3, margin: float = 1.4) -> Vector3:
	var off := Vector3(p.x - center.x, 0, p.z - center.z)
	for k in [1.0, 0.85, 0.7]:
		for turn in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
			var q: Vector3 = center + off.rotated(Vector3.UP, turn * PI / 6.0) * k
			q.y = p.y
			if _stands_ok(q, margin):
				return q
	return p


func _stands_ok(q: Vector3, margin: float) -> bool:
	for o in [Vector3.ZERO, Vector3(margin, 0, 0), Vector3(-margin, 0, 0), Vector3(0, 0, margin), Vector3(0, 0, -margin)]:
		if not open_at(q + o):
			return false
	if not is_inside_tree() or get_world_3d() == null:
		return true
	var pq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.7
	pq.shape = sp
	pq.transform = Transform3D(Basis.IDENTITY, global_transform * q + Vector3(0, 1.0, 0))
	for h in get_world_3d().direct_space_state.intersect_shape(pq, 8):
		if h.collider is StaticBody3D and not h.collider.has_meta(Projectile.SHOTS_PASS):
			return false
	return true


## Whether a point is ground something can stand on (not rock, water or a grove).
func open_at(p: Vector3) -> bool:
	if layout == null:
		return true
	var c := layout.cell_of(p)
	return walkable(c.x, c.y) and layout.at(c.x, c.y) != "~"


## What `n` shards come to here (EventPay, at the level this field's enemies stand at).
func worth(n: int) -> int:
	return EventPay.shards(n, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode))


func _bloom(at: Vector3, shards: int) -> AetherBloom:
	var b := AetherBloom.new()
	b.position = at
	b.shards = worth(shards)
	b.scale = Vector3.ONE * AetherBloom.size_for(shards)
	add_child(b)
	b.harvested.connect(func(x, p, n): bloom_harvested.emit(x, p, n))
	blooms.append(b)
	return b


func _npc(at: Vector3, who: String, color: Color, lines: Array[String], model_id: StringName = &"") -> Npc:
	var n := Npc.new()
	n.model_id = model_id
	n.display_name = who
	n.color = color
	n.lines = lines
	n.position = at
	add_child(n)
	n.spoke.connect(func(x, t): npc_spoke.emit(x, t))
	npcs.append(n)
	return n


# --- The hunt ---------------------------------------------------------------------------------
## Now and then (HUNT_CHANCE a trip) a named Rare roams the whole field along its paths, never
## waiting at one spot. It leaves a trail on the map wherever you've already explored; run it down
## before you leave for a heart-shard (a rich aether bloom where it falls) and its double rewards.
const HUNT_CHANCE := 0.25
const HUNT_KINDS := ["Gristlehop", "Rustcarapace", "Brinecrab Sentinel"]


## The kinds this field's quarry can be (a region overrides: Gloamfen's are Gloomtoad, Bogmarshal, Brinecrab).
func hunt_kinds() -> Array:
	return HUNT_KINDS



const HUNT_NAMES := ["Scarback", "Old Mossjaw", "Grimtooth", "Saltfang", "Gray Widow", "Tidebreaker",
	"Rimeclaw", "Hollowhorn"]
const HUNT_LEVELS := 2
const HUNT_REWARD := 2.0
const HUNT_SHARDS := Vector2i(50, 70)
## It starts and roams only at spots this far from the portal home (not on top of new arrivals).
const HUNT_FROM_HOME := 50.0


## The spots the quarry roams between: event spots, pack meadows, blooms and chests far from home.
func hunt_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var home := arrival_point()
	for ch in ["e", "p", "g", "$"]:
		for c in layout.find(ch):
			var v := layout.center_v(c)
			if Vector2(v.x - home.x, v.z - home.z).length() >= HUNT_FROM_HOME:
				out.append(v)
	return out


## The Rampager (GDD 08): now and then an Elite brute stands by one of the packs and tears into
## whatever enemies are near it once you come close. A message announces it and a second small pack
## gathers by it as prey (RAMPAGER_EXTRA_PREY). -1 rolls RAMPAGER_CHANCE, 0 never, 1 always.
const RAMPAGER_CHANCE := 0.2
## When one spawns, this many more enemies gather by its pack, so it has prey to feed on.
const RAMPAGER_EXTRA_PREY := 3
var forced_rampager := -1
var rampager: Enemy
var rampager_prey: Array[Enemy] = []


func _roll_rampager() -> void:
	if forced_rampager == 0 or (forced_rampager < 0 and rng.randf() >= RAMPAGER_CHANCE) or pack_enemies.is_empty():
		return
	var kinds: Array = pack_enemies.filter(func(x): return Rampage.can_rampage(x.kind)).map(func(x): return x.kind)
	if kinds.is_empty():
		return
	var near: Enemy = pack_enemies[rng.randi_range(0, pack_enemies.size() - 1)]
	var e := Rampage.make(kinds[rng.randi_range(0, kinds.size() - 1)], Difficulty.enemy_level(zone_min, zone_max, entry_level, mode), mode)
	var a := rng.randf() * TAU
	e.position = settle(near.position + Vector3(cos(a), 0, sin(a)) * 4.0 + Vector3(0, 0.1, 0), near.position)
	add_child(e)
	rampager = e
	enemy_spawned.emit.call_deferred(e)
	# More prey: a second pack of the field's own kinds gathers on the far side of the one it stands by.
	var extra: Array = []
	for i in RAMPAGER_EXTRA_PREY:
		extra.append(kinds[rng.randi_range(0, kinds.size() - 1)])
	var away := Vector3(near.position.x - e.position.x, 0, near.position.z - e.position.z).normalized()
	rampager_prey = _pack(settle(near.position + away * 4.0 + Vector3(0, 0.1, 0), near.position), extra, "never")
	field_event.emit.call_deferred(&"rampager", Rampage.ANNOUNCE % e.kind, e.position)


func _roll_hunt() -> void:
	if forced_hunt == 0 or (forced_hunt < 0 and rng.randf() >= HUNT_CHANCE):
		return
	var spots := hunt_spots()
	if spots.size() < 2:
		return
	var e := spawn_quarry(Enums.Variant.RARE, HUNT_REWARD, spots)
	hunt = e
	e.died.connect(func(_w): _hunt_down(e))
	field_event.emit.call_deferred(&"hunt",
		"A hunt! %s roams these parts. Follow its trail on your map and run it down before you leave." % e.display_name(),
		e.position)


## The bounty post (step 72): an opt-in contract by the portal home, on trips with no hunt.
func _place_bounty_post() -> void:
	if forced_bounty == 0 or hunt_spots().size() < 2:
		return
	if hunt:
		if forced_bounty < 1:
			return
		hunt.queue_free()   # a forced bounty replaces the hunt: the two never overlap
		hunt = null
	bounty_post = EventProp.new()
	bounty_post.style = "post"
	bounty_post.text = "read the bounty post"
	bounty_post.position = arrival_point() + Vector3(Bounty.POST_FROM, 0, 0)
	add_child(bounty_post)
	bounty_post.used.connect(func(_p): _offer_bounty())


func _offer_bounty() -> void:
	if bounty or not bounty_post.enabled:
		return
	var opts: Array = []
	for t in Bounty.TIERS:
		opts.append({"text": t.text, "desc": t.desc, "action": func(): take_bounty(t.id)})
	choice_requested.emit("Bounty post",
		"A named Elite roams the field. The more traits it has, the more it pays, and it grows over time.", opts)


func take_bounty(id: String) -> Enemy:
	if bounty:
		return null
	var b := Bounty.new()
	if b.accept(self, id) == null:
		return null
	bounty = b
	bounty_post.enabled = false
	return b.target


## A named roamer (the hunt's Rare, the bounty's Elite): HUNT_LEVELS above the zone, never at rest,
## along the field's paths between `spots`. Null if the field has too few spots to roam.
func spawn_quarry(variant: Enums.Variant, reward: float, spots: Array[Vector3] = []) -> Enemy:
	if spots.is_empty():
		spots = hunt_spots()
	if spots.size() < 2:
		return null
	var kinds := hunt_kinds()
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	var e := Enemy.new()
	e.title = HUNT_NAMES[rng.randi_range(0, HUNT_NAMES.size() - 1)]
	e.setup(kind, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + HUNT_LEVELS, variant, 0, mode,
		Affinity.roll(rng, variant, mode, affinity_weights))
	e.reward_mult *= reward
	e.make_sentry(0.0, 1.0)
	var start := spots[rng.randi_range(0, spots.size() - 1)]
	e.position = start + Vector3(0, 0.1, 0)
	e.roam_next = func() -> Array[Vector3]:
		var to := spots[rng.randi_range(0, spots.size() - 1)]
		return nav_path(e.global_position if e.is_inside_tree() else e.position, to)
	add_child(e)
	enemy_spawned.emit.call_deferred(e)
	return e


## The quarry is down: its heart-shard grows where it fell.
func _hunt_down(e: Enemy) -> void:
	var at := e.global_position if e.is_inside_tree() else e.position
	at.y = 0.0
	var b := _bloom(at, rng.randi_range(HUNT_SHARDS.x, HUNT_SHARDS.y))
	blooms.erase(b)
	hunt_shard = b
	hunt = null
	FieldEventKit._reward_chest(self, {"at": at}, settle(at + Vector3(1.8, 0, 0.8), at), "event_rich")
	field_event.emit(&"hunt_done", "You ran down %s! Its heart-shard lies where it fell." % e.title, at)


# --- Random events ---------------------------------------------------------------------------

## Subclasses: the event kinds this field can roll, and the details of each (see _set_up_event).
func event_kinds() -> Array:
	return [&"meteor", &"traveler", &"elite", &"rockslide", &"burrow", &"colour"] + FieldEventKit.KINDS


## Picks this trip's events: EVENTS_PER_TRIP of the 'e' spots, each a different kind.
func _roll_events() -> void:
	var spots := layout.find("e")
	var kinds: Array = []
	if not forced_events.is_empty():
		kinds = forced_events.duplicate()
	else:
		var pool := event_kinds().duplicate()
		_shuffle(pool)
		var place := "field:%s" % (def.key if def != null else "")
		pool = EventStage.fresh_first(pool, place)   # step 514: what you didn't meet last time comes first
		# Step 69: a colour pack is a bit more common (resistances and elements matter).
		var ci := pool.find(&"colour")
		if ci >= EVENTS_PER_TRIP and rng.randf() < Tuning.COLOUR_PACK_BOOST:
			pool[ci] = pool[0]
			pool[0] = &"colour"
		var order: Array = range(spots.size())
		_shuffle(order)
		kinds.resize(spots.size())
		kinds.fill(&"")
		for i in mini(EVENTS_PER_TRIP, mini(pool.size(), spots.size())):
			kinds[order[i]] = pool[i]
		EventStage.met(pool.slice(0, mini(EVENTS_PER_TRIP, spots.size())), place, EVENTS_PER_TRIP)
	for i in spots.size():
		var kind: StringName = StringName(kinds[i]) if i < kinds.size() else &""
		if kind == &"":
			continue
		var ev := {"kind": kind, "cell": spots[i], "at": layout.center_v(spots[i]), "fired": false, "done": false, "text": ""}
		_set_up_event(ev)
		events.append(ev)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## What stands at an event's spot from the start (the traveller, the Elite's pack, the
## rockslide's trigger), and the line shown when it starts.
func _set_up_event(ev: Dictionary) -> void:
	var at: Vector3 = ev.at
	match ev.kind:
		&"meteor":
			ev.text = "The sky is falling! Keep off the red circles until the heart of the meteor comes down."
		&"traveler":
			var lines: Array[String] = ["You came from the camp? Thank the tides. Take this for your trouble.",
				"I'll wait here for the next patrol. Mind the chasms."]
			var n := _npc(at, "Lost Traveller", Color(0.55, 0.5, 0.62), lines, &"traveler")
			npcs.erase(n)
			ev["node"] = n
			ev["gifted"] = false
			n.used.connect(func(p): _gift(ev, p))
			FieldEventKit.beset(self, ev)
			ev.text = "Someone is calling for help! A traveller is cornered. Drive the pack off them."
		&"elite":
			var p := Encounter.pack(event_recipe(&"elite"), rng, mode, affinity_weights, &"field_event")
			var kinds: Array = p.kinds
			FieldFights.banner(self, ev)
			ev["enemies"] = []
			for i in kinds.size():
				var e := Enemy.new()
				var v := Enums.Variant.ELITE if i == 0 else VariantRoller.roll(rng, mode)
				e.setup(kinds[i], Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + (1 if i == 0 else 0), v, 0, mode,
					Affinity.roll(rng, v, mode, affinity_weights))
				e.make_sentry(2.5, 1.15)
				ev["enemies"].append(e)
				var a := TAU * i / kinds.size()
				e.position = settle(at + Vector3(cos(a), 0, sin(a)) * (1.8 + _ring_grow(kinds.size())) + Vector3(0, 0.1, 0), at)
				add_child(e)
				event_enemies.append(e)
				enemy_spawned.emit.call_deferred(e)
			ev.text = "An Elite %s has raised its war banner. While it stands the pack is tougher and faster: break it." % kinds[0]
		&"colour":
			# A colour pack (GDD 17 G): every one of them steeped in the same affinity, so one
			# resistance answers the lot (and one weakness is shared).
			FieldFights.altar(self, ev)
			var made := _pack_recipe(at, event_recipe(&"colour"), &"field_event")
			for e in made:
				pack_enemies.erase(e)
				e.make_sentry(2.5, 1.15)
				event_enemies.append(e)
			ev["enemies"] = made
			var k: int = made[0].affinity if not made.is_empty() else 0
			ev["affinity"] = k
			FieldFights.light_altar(ev)
			ev.text = "A pack steeped in %s guards an altar here. Every one that falls feeds the crystal." % Affinity.name_of(k)
		&"rockslide":
			var r := _trigger(StringName("event_%d_%d" % [ev.cell.x, ev.cell.y]), ev.cell,
				Encounter.waves(event_recipe(&"rockslide"), rng, mode, affinity_weights, &"field_event"))
			triggers.erase(r)
			event_triggers.append(r)
			ev["node"] = r
			r.wave_started.connect(func(_r, _i, _n): FieldFights.slide(ev))
			ev.text = "Rocks clatter down the slope... it's an ambush!"
		&"burrow":
			# A burrow ambush (GDD 17 D): step onto the spot and diggers come up under you.
			var r := _trigger(StringName("event_%d_%d" % [ev.cell.x, ev.cell.y]), ev.cell,
				Encounter.waves(event_recipe(&"burrow"), rng, mode, affinity_weights, &"field_event"))
			triggers.erase(r)
			event_triggers.append(r)
			ev["node"] = r
			ev.text = "The ground trembles under the track... something is digging."
		_:
			FieldEventKit.set_up(self, ev)


## Subclasses: the encounter recipe (Encounter.RECIPES) each fighting event uses.
func event_recipe(kind: StringName) -> String:
	if def != null:
		return def.event_recipe(kind)
	return {&"elite": "elite", &"rockslide": "rockslide", &"burrow": "burrow_ambush",
		&"colour": "colour_pack"}[kind]


## The traveller's thanks, once: one of three things (the disks where nothing can ask).
func _gift(ev: Dictionary, p: PlayerController) -> void:
	if ev.gifted or p == null:
		return
	if choice_requested.get_connections().is_empty():
		FieldEventKit.thank(self, ev, p, "disks")
		return
	var opts: Array = []
	for c in FieldEventKit.THANKS:
		opts.append({"text": c.text, "desc": c.desc, "action": func(): FieldEventKit.thank(self, ev, p, c.id)})
	choice_requested.emit("Lost Traveller", "I owe you my life. Choose something, please.", opts)


func _process(delta: float) -> void:
	tick_well(delta)
	if bounty:
		bounty.tick(delta)
	if not waysides.is_empty() and is_inside_tree():
		var riders := EventStage.players_in(get_tree())
		for w in waysides:
			w.tick(delta, riders)
		if chain:
			chain.tick(delta, riders)
	if events.is_empty():
		return
	for ev in events:
		if ev.fired:
			if not ev.done:
				FieldEventKit.tick(self, ev, delta)
				if event_done(ev):
					finish_event(ev, nearest_player(ev.at))
			continue
		for pl in get_tree().get_nodes_in_group("players"):
			var q: Vector3 = (pl as Node3D).global_position
			if Vector2(q.x - ev.at.x, q.z - ev.at.z).length() < EVENT_RANGE:
				fire_event(ev)
				break


## Starts an event (when a player comes near; tests call it directly).
func fire_event(ev: Dictionary) -> void:
	if ev.fired:
		return
	ev.fired = true
	FieldEventKit.fire(self, ev)
	field_event.emit(ev.kind, ev.text + FieldEventKit.prize_line(ev.kind), ev.at)


## This trip's events as [won, all of them] (step 721): one that got away is not won.
func events_won() -> Array[int]:
	return [events.filter(func(ev): return ev.done and not ev.get("failed", false)).size(), events.size()]


## Whether an event's own goal is met (fights: its pack is down; the meteor: harvested; the
## traveller: gifted; the new kinds finish themselves through finish_event).
func event_done(ev: Dictionary) -> bool:
	match ev.kind:
		&"meteor":
			return ev.has("node") and ev.node is AetherBloom and ev.node.harvested_already
		&"traveler":
			return ev.get("gifted", false)
		&"elite", &"colour":
			for e in ev.get("enemies", []):
				if is_instance_valid(e) and not e.is_dead():
					return false
			return true
		&"rockslide", &"burrow":
			return ev.has("node") and ev.node.is_cleared()
	return ev.done


## Marks an event complete: once only. Pays its reward (new kinds) and tells the HUD.
func finish_event(ev: Dictionary, p: PlayerController = null) -> void:
	if ev.done:
		return
	ev.done = true
	FieldEventKit.pay(self, ev, p)
	event_completed.emit(ev)
	WaysideChain.offer(self, ev)


## An event that got away (the hoard, a wisp gone out): over for this trip, paid nothing, and never called complete (step 719).
func lose_event(ev: Dictionary) -> void:
	if ev.done:
		return
	ev.done = true
	ev["failed"] = true
	event_completed.emit(ev)


## Step 722: the gate's chest and its five lamps, near the dungeon's door (Saltmere only for now).
func _build_gate_chest(at: Vector3) -> void:
	gate_chest = GateChest.new()
	gate_chest.field = self
	gate_chest.position = at
	add_child(gate_chest)
	_keep.append(at)


## The milestone chest at the portal home (the field's 100% map reward). Once per trip.
func place_home_chest() -> Chest:
	if home_chest:
		return home_chest
	var at: Vector3 = home_portal.position if home_portal else arrival_point()
	home_chest = _chest(at + Vector3(3.0, 0.1, -1.0), "event_rich")
	return home_chest


func nearest_player(at: Vector3) -> PlayerController:
	var best: PlayerController = null
	var best_d := INF
	for pl in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		var d := (pl as Node3D).global_position.distance_to(at)
		if pl is PlayerController and d < best_d:
			best = pl
			best_d = d
	return best


## Whether a point is on the dirt track or a bridge (the new events keep their props off it).
func on_track(p: Vector3) -> bool:
	var c := layout.cell_of(p)
	return layout.at(c.x, c.y) in [",", "="]


## The aether well's gift: a status kept up for FieldEventKit.WELL_SECONDS (one per trip).
var well_left := 0.0
var well_status: Enums.Status = Enums.Status.HASTENED
var _well_refresh := 0.0


func take_well(ev: Dictionary, p: PlayerController, id: String) -> void:
	if ev.done:
		return
	if id == "wish":   # step 513
		if FieldEventKit.wish(self, ev, p):
			ev["choice"] = id
			(ev.node as EventProp).enabled = false
			finish_event(ev, p)
		return
	for i in FieldEventKit.WELL_CHOICES.size():
		var c: Dictionary = FieldEventKit.WELL_CHOICES[i]
		if c.id == id:
			start_boon(c.status)
			EventStage.payoff(self, ev.at, FieldEventKit.WELL_COLORS[i], 1)
			ev["choice"] = id
			(ev.node as EventProp).enabled = false
			finish_event(ev, p)
			return


## Keeps `status` up for three minutes (the well's gift, a traveller's blessing); the newest one counts.
func start_boon(status: Enums.Status) -> void:
	well_status = status
	well_left = FieldEventKit.WELL_SECONDS
	_well_refresh = 0.0


func tick_well(delta: float) -> void:
	if well_left <= 0.0:
		return
	well_left = maxf(well_left - delta, 0.0)
	_well_refresh -= delta
	if _well_refresh > 0.0:
		return
	_well_refresh = FieldEventKit.WELL_REFRESH
	if not is_inside_tree():
		return
	for pl in get_tree().get_nodes_in_group("players"):
		if pl is PlayerController:
			pl.statuses.apply(well_status, 0.0, 0.0, false)


## The trader's sale (the scene's yes/no calls this). "" on success, else why not.
func trade_buy(ev: Dictionary, p: PlayerController) -> String:
	if ev.done:
		return "The trader has packed up."
	var why := Shop.buy(p.progress, ev.offer)
	if why == "":
		(ev.node as EventProp).enabled = false
		finish_event(ev, p)
	return why


# --- Navigation ------------------------------------------------------------------------------

func bounds() -> Rect2:
	return layout.bounds()


func contains(p: Vector3) -> bool:
	return layout.bounds().has_point(Vector2(p.x, p.z))


func _nav_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	return not walkable(cell.x, cell.y) or ch == "r" or _ordeal_cells.has(cell)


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


## An invisible wall (collision only). Shots fly through it unless it stands for something you
## can see (a cliff, a grove).
func _wall(at: Vector3, size: Vector3, blocks_shots: bool = false) -> void:
	var body := StaticBody3D.new()
	if not blocks_shots:
		body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	add_child(body)


## An invisible round collider standing on `foot` (a trunk, a boulder): it hugs what you see, so
## you touch the object, not an empty box around it. Shots stop at it like at the thing itself.
func _solid_cylinder(foot: Vector3, radius: float, height: float, blocks_shots: bool = true) -> void:
	var body := StaticBody3D.new()
	if not blocks_shots:
		body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.add_child(cs)
	body.position = foot + Vector3(0, height * 0.5, 0)
	add_child(body)


## An invisible box turned by `yaw` (a cliff face piece standing out from the rock).
func _solid_box(center: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = center
	body.rotation.y = yaw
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
	var k := "%s|%d" % [key, mat.get_instance_id() if mat != null else mesh.get_instance_id()]
	if theme.has("relief"):
		# Step 634: without this, pieces that share a key and a material are all drawn as the first one's shape. The other fields
		# still are (one tree shape each): fixing it changes how they look, which is the owner's call.
		k += "|%d" % mesh.get_instance_id()
	if not _mm.has(k):
		_mm[k] = {"mesh": mesh, "mat": mat, "xf": [], "col": []}
	_mm[k].xf.append(xf)
	_mm[k].col.append(color)


func _flush() -> void:
	for k in _mm:
		for e: Dictionary in _squares(_mm[k]):
			_flush_batch(str(k).get_slice("|", 0), e)
	_mm.clear()


## One batch as it is, or cut into squares of `batch_square` metres.
func _squares(e: Dictionary) -> Array:
	if batch_square <= 0.0 or not cut_batches:
		return [e]
	var by := {}
	for i in e.xf.size():
		var o: Vector3 = (e.xf[i] as Transform3D).origin
		var cell := Vector2i(floori(o.x / batch_square), floori(o.z / batch_square))
		if not by.has(cell):
			by[cell] = {"mesh": e.mesh, "mat": e.mat, "xf": [], "col": []}
		by[cell].xf.append(e.xf[i])
		by[cell].col.append(e.col[i])
	return by.values()


func _flush_batch(kind: String, e: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = e.mesh
	mm.instance_count = e.xf.size()
	for i in e.xf.size():
		mm.set_instance_transform(i, e.xf[i])
		# Tints are theme colours (sRGB); the shader lights in linear.
		mm.set_instance_color(i, (e.col[i] as Color).srgb_to_linear())
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.lod_bias = 32.0     # the full model at any distance, as a whole-map batch always drew: the engine's coarse copies shade badly
	inst.set_meta(&"batch", kind)     # not the birds' and fishes' own MultiMeshes
	inst.material_override = e.mat
	# Small stuff (grass, flowers, the ground under cliff edges) casts no shadow: it would
	# only speckle the ground and cost shadow-map time.
	if kind in ["tuft", "flower", "moor", "leaves", "tall", "ground_under", "mist"] or kind.begins_with("face_"):   # lab faces: the wall behind casts
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


static var _meshes := {}


static func _unit_box() -> Mesh:
	if not _meshes.has("box"):
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_meshes["box"] = b
	return _meshes["box"]


static func _ground_tile() -> Mesh:
	if not _meshes.has("ground_tile"):
		var m := PlaneMesh.new()
		m.size = Vector2(TileLayout.CELL, TileLayout.CELL)
		_meshes["ground_tile"] = m
	return _meshes["ground_tile"]


## The primitive as an ArrayMesh with white vertex colours, so MultiMesh instance colours
## (leaf and flower tints) reach COLOR in the shader on every renderer.
static func _white(p: PrimitiveMesh) -> ArrayMesh:
	var arrays := p.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func _unit_sphere() -> Mesh:
	if not _meshes.has("sphere"):
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 6
		_meshes["sphere"] = _white(s)
	return _meshes["sphere"]


static func _unit_cylinder() -> Mesh:
	if not _meshes.has("cyl"):
		var c := CylinderMesh.new()
		c.top_radius = 0.4
		c.bottom_radius = 0.5
		c.height = 1.0
		c.radial_segments = 8
		_meshes["cyl"] = _white(c)
	return _meshes["cyl"]


## One of the Blender grass tufts (three shapes), or the plain five-blade one if they are missing.
static func _tuft_for(n: int) -> Mesh:
	var m := FieldKit.part(FieldKit.TUFTS[n % FieldKit.TUFTS.size()], "grass")
	return m if m != null else _tuft_mesh()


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
