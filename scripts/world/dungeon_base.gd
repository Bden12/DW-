class_name DungeonBase
extends Node3D
## What every dungeon shares (step 144): the signals and members the scene (TestArena) and the bot
## read, the dungeon's settings (level band, secrets, look, mimic, affinities) and the building
## helpers (rooms, path ambushes, chests, shrines, gates, hazards, secrets, urns, map shapes, paths).
## A dungeon (DrownedSpire, BlightrootHollow) sets the settings in `_init`, builds itself in
## `_build` and answers the per-dungeon questions: `is_blocked`, `route`, `checkpoint_position`,
## `open_portal`. Nothing here names a dungeon.

signal room_sealed(room: AmbushRoom)
signal room_cleared(room: AmbushRoom)
signal enemy_spawned(enemy: Enemy)
signal chest_opened(chest: Chest, player: PlayerController)
signal shrine_used(player: PlayerController)
signal evolve_requested(player: PlayerController)
@warning_ignore("unused_signal")
signal door_opened
signal lever_pulled(lever: Lever)
signal run_started
## Step 346 (R4-25 placement): a star mural was read (SkyMurals); the scene applies it (LabTerminal.apply).
@warning_ignore("unused_signal")
signal mural_read(entry: Dictionary)
## The player stepped into the way out (the scene asks whether to leave).
@warning_ignore("unused_signal")
signal exit_requested(player: PlayerController)
@warning_ignore("unused_signal")
signal portal_used(player: PlayerController)
signal wall_broken
## Step 404: the player wants to go down the shaft to the Lantern Deep.
@warning_ignore("unused_signal")
signal shaft_used(player: PlayerController)
## A secret wall fell: which one, and how many of the dungeon's secrets are found now.
signal secret_found(mark: String, found: int, total: int)
@warning_ignore("unused_signal")
signal trial_finished(won: bool)
signal hazard_hit(hazard: FloorHazard, player: PlayerController, amount: float)
signal laser_hit(laser: LaserHazard, player: PlayerController, amount: float)
signal moon_hit(hazard: MoonHazard, player: PlayerController, amount: float)
signal star_hit(hazard: StarHazard, player: PlayerController, amount: float)
signal sun_hit(hazard: SunHazard, player: PlayerController, amount: float)
## Loot to roll at a spot (the scene rolls `table`): a smashed urn ("urn"), or a Tidepot that died
## in place of a chest ("chest").
signal treasure_dropped(at: Vector3, table: String)
## A key fell where `at` is (a mini-boss's): the scene drops the pickup (the run keeps it by `item`).
@warning_ignore("unused_signal")
signal key_dropped(at: Vector3, item: StringName, key_name: String)
## A stair (or any way within the dungeon) moves a player: the scene places them at `at`.
@warning_ignore("unused_signal")
signal travel_requested(player: PlayerController, at: Vector3, question: String)

# --- Settings (each dungeon sets them in _init) ----------------------------------------------------
var dungeon_id: StringName = &""
var dungeon_name := ""
var zone_min := 1
var zone_max := 15
## The player's level when the place was built (TestArena sets it through Difficulty.entry_level): what Hard
## and up scale to, so a level-up mid-trip never moves the enemies. 1 on Normal, whose bands stay fixed.
var entry_level := 1
## Being north of this z (you arrive just inside) starts the run timer.
var entrance_z := 13.0
## Secret passage letter -> the room it hides; the passage letters (kept off the plain floor).
var secrets := {}
var secret_marks := ""
## Map letters with no floor under them (region 4's moonlight bridges and chasms, step 323): the hazard is the surface.
var gap_marks := ""
var secret_hint := "The stone here sounds hollow..."
## The look (DungeonDressing theme keys, see DrownedSpire.DRESSING).
var theme := {}
var affinity: Array = []
## What Hard adds to a wave, in turn (Encounter.fill).
var hard_extras: Array = []
## Which of Tuning.EXTRA_BODIES its waves bring (step 570).
var extra_place: StringName = &"dungeon"
## Urn clusters by room (offsets from its centre), the mimic among them, rooms whose mimic springs
## the treasure trap, and that trap's recipe.
var urn_spots := {}
var mimic_spots := {}
var trap_rooms: Array = []
var mimic_kind := "Tidepot"
var trap_recipe := "treasure_trap"
## What the scene says when the key door opens, and the boss's banner.
## Said when a trial is lost (step 546: a swarm trial's chest comes only once the brood is beaten).
var trial_lost_line := "Too slow. A plain chest is all the tide leaves."
var key_line := ""
var boss_title := ""
## How far ambush and boss rooms pull the camera back: room size x this (`CameraRig.frame_room`).
var room_frame: float = Tuning.CAMERA_ROOM_FRAME

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := Sim.dice()
## A Distorted run (GDD 22, plan row B13), set before the dungeon enters the tree; null on a normal run.
var distortion: Distortion
## The run's Overload level (OverloadLadder, step 400), 0 without one. Set before it enters the tree.
var overload := 0
var run: DungeonRun
var layout: TileLayout
## The sealing rooms: A, B, mini-boss, C, boss, side room (and the hidden room on Hard).
var rooms: Array[AmbushRoom] = []
## Path ambushes on corridors.
var triggers: Array[AmbushRoom] = []
var chests: Array[Chest] = []
## Step 40: the urns, and the Tidepots waiting among them (SpawnStyle, "unfold" as an urn; each
## frees itself once its Tidepot is out, so check is_instance_valid).
var urns: Array[Urn] = []
var mimics: Array[SpawnStyle] = []
## Diggers the treasure trap has sent up.
var trap_sprung := 0
## The hub shrine (first checkpoint); shrine2 waits before the boss.
var shrine: Shrine
var shrine2: Shrine
var key_door: KeyDoor
## Secrets (step 14): passage letter -> its wall; the trial; the rooms behind secret walls that
## seal (the trial), the Sparks prize chest, and how many secrets have been found.
var secret_walls := {}
var secret_rooms: Array[AmbushRoom] = []
var trial: Trial
var secrets_found := 0
var _secret_rects := {}
var _roofs := {}
## Step 264: each sealed room's wall (mouth cell -> SealedWall), its roof and its map shapes.
var sealed_walls := {}
var _sealed_roofs := {}
var _sealed_rects := {}
var _sealed_cells := {}   # cell -> its room's mouth
var portal: ReturnPortal
var dressing: DungeonDressing
## Random events (DungeonEvents) when `event_set` names an Encounter set; `event_backtrack` are the
## `e` cells the route doubles back through (never rolled); `forced_events` for tests and the bot.
var event_set := ""
var event_backtrack: Array[Vector2i] = []
var forced_events: Array = []
var events: DungeonEvents
## Floor hazards (step 12): shock panels, geyser vents and mire, on corridors and in rooms.
var hazards: Array[FloorHazard] = []
## Region 3's lasers (LaserHazard), listed beside `hazards`.
var lasers: Array[LaserHazard] = []
var moons: Array[MoonHazard] = []
## Region 4's Star set (StarHazard), listed beside `moons`.
var stars: Array[StarHazard] = []
var suns: Array[SunHazard] = []
## Minimap shapes: {"rect": Rect2 (x, z, width, depth), "kind": String, "seen": bool}
var map_rects: Array = []
## The door in the walled-up mouth: the way back out to the field.
var exit_door: DungeonDoor
var _extra_index := 0
## Creeping floor (B13b): the hazards that may grow a copy, the copies left, and the clock.
var borrowed: Array[FloorHazard] = []   # what Borrowed floor laid
var _spread_sources: Array = []
var _spread_left := 0
var _spread_t := 0.0


func _ready() -> void:
	run = DungeonRun.new(dungeon_id, mode)
	run.overload = overload
	_build()
	_seal_rooms()
	if distortion:
		run.distortion = distortion
		_apply_distortion()
	if event_set != "":
		_build_events()


## The dungeon's random events (step 134 kit, wired step 145): a DungeonEvents child over the map's
## `e` spots. Its fights and chests report through the dungeon's own signals; the scene wires the
## rest (rewards, the hermit's shop, messages, the minimap's marks).
func _build_events() -> void:
	events = DungeonEvents.new()
	events.name = "Events"
	add_child(events)
	events.layout = layout
	events.rng.seed = rng.randi()
	events.mode = mode
	events.zone_min = zone_min
	events.zone_max = zone_max
	events.entry_level = entry_level
	events.set_key = event_set
	events.mimic_kind = mimic_kind
	events.backtrack_cells = event_backtrack
	events.forced_events = forced_events
	events.sealed_walls = sealed_walls
	events.sealed_opened.connect(_unseal_room)
	if distortion and distortion.has(&"event_every_spot"):
		# Restless halls: every spot, the ones the route doubles back through too (a Distorted clear
		# isn't compared with normal times).
		events.per_run = 999
		events.backtrack_cells = []
	events.enemy_spawned.connect(func(e):
		if distortion:
			distortion.empower(e)
		enemy_spawned.emit(e))
	events.chest_spawned.connect(func(c: Chest):
		chests.append(c)
		c.used.connect(func(p): chest_opened.emit(c, p)))
	events.build()


func _process(delta: float) -> void:
	run.tick(delta)
	if _spread_left > 0:
		_tick_spread(delta)
	if run.state == DungeonRun.State.WAITING:
		for p in get_tree().get_nodes_in_group("players"):
			if p.global_position.z < entrance_z:
				run.start()
				run_started.emit()
				break


# --- Per dungeon ----------------------------------------------------------------------------------

func _build() -> void:
	pass


## Cells a walker can't pass right now (shut doors and gates, unbroken secret walls).
func is_blocked(cell: Vector2i) -> bool:
	return sealed_blocked(cell)


## Where the bot (and a curious player) should go, in order.
func route() -> Array:
	return []


## Where a knock-out sends you.
func checkpoint_position() -> Vector3:
	return arrival_point()


func open_portal() -> ReturnPortal:
	return null


## After a Gate Disk's saved run is laid back on a rebuilt dungeon (GateReturn.apply_run): bring back
## whatever the run had changed that its keys record.
func restore_run() -> void:
	pass


# --- Building helpers -----------------------------------------------------------------------------

func _hazard(kind: FloorHazard.Kind, at: Vector3, sz: Vector2, offset: float = 0.0) -> FloorHazard:
	return _floor_hazard(FloorHazard.make(kind, at, sz, offset, mode))


func _floor_hazard(h: FloorHazard) -> FloorHazard:
	add_child(h)
	h.hurt.connect(func(p, amount): hazard_hit.emit(h, p, amount))
	hazards.append(h)
	var foot := h.size if not h.kind in [FloorHazard.Kind.GEYSER, FloorHazard.Kind.COOLANT] else Vector2.ONE * FloorHazard.GEYSER_RADIUS * 2.0
	_map_rect(h.position, foot, h.map_kind())
	return h


## A laser (GDD 14 lab set) added as a child with its map footprint; `laser_hit` reports its hits.
func _laser(h: LaserHazard) -> LaserHazard:
	add_child(h)
	h.hurt.connect(func(p, amount): laser_hit.emit(h, p, amount))
	lasers.append(h)
	var f := h.footprint()
	_map_rect(Vector3(f.get_center().x, 0, f.get_center().y), f.size, h.map_kind())
	return h


## A Moon-set hazard (GDD 14, region 4) added as a child with its map footprint; `moon_hit` reports its hits.
func _moon(h: MoonHazard) -> MoonHazard:
	add_child(h)
	h.hurt.connect(func(p, amount): moon_hit.emit(h, p, amount))
	moons.append(h)
	var f := h.footprint()
	_map_rect(Vector3(f.get_center().x, 0, f.get_center().y), f.size, h.map_kind())
	return h


## A Star-set hazard (GDD 14, region 4) added as a child with its map footprint; `star_hit` reports its hits.
func _star(h: StarHazard) -> StarHazard:
	add_child(h)
	h.hurt.connect(func(p, amount): star_hit.emit(h, p, amount))
	stars.append(h)
	var f := h.footprint()
	_map_rect(Vector3(f.get_center().x, 0, f.get_center().y), f.size, h.map_kind())
	return h


## A Sun-set hazard (GDD 14, region 4; step 313) added as a child with its map footprint; `sun_hit` reports its hits.
func _sun(h: SunHazard) -> SunHazard:
	add_child(h)
	h.hurt.connect(func(p, amount): sun_hit.emit(h, p, amount))
	suns.append(h)
	var f := h.footprint()
	_map_rect(Vector3(f.get_center().x, 0, f.get_center().y), f.size, h.map_kind())
	return h


## A room that doesn't seal (chests, shrine, lever): only its map rectangle. Returns its center.
func _plain(ch: String) -> Vector3:
	var c := layout.room_center(ch)
	_map_rect(c, layout.room_size(ch), "room")
	return c


func _chest(at: Vector3, table: String) -> Chest:
	var c := Chest.new()
	c.loot_table = table
	c.position = at
	c.rotation.y = -PI / 2
	add_child(c)
	c.used.connect(func(p): chest_opened.emit(c, p))
	chests.append(c)
	return c


func _shrine(at: Vector3, id: StringName) -> Shrine:
	var s := Shrine.new()
	s.position = at
	add_child(s)
	s.evolve_requested.connect(func(p): evolve_requested.emit(p))
	s.used.connect(func(p):
		run.set_checkpoint(id)
		shrine_used.emit(p))
	return s


## A door across the corridor at `cell` (turned to fit a north–south or east–west corridor).
func _place_across(n: Node3D, cell: Vector2i) -> void:
	n.position = layout.center_v(cell)
	if not layout.is_floor(cell.x, cell.y - 1) and not layout.is_floor(cell.x, cell.y + 1):
		n.rotation.y = PI / 2


func _gate(ch: String, gate_name: String) -> LeverGate:
	var g := LeverGate.new()
	g.width = 5.2
	g.key_name = gate_name
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _lever(at: Vector3, lever_name: String, gate: LeverGate) -> Lever:
	var l := Lever.new()
	l.lever_name = lever_name
	l.position = at
	add_child(l)
	l.pulled.connect(func(x):
		gate.open()
		lever_pulled.emit(x))
	return l


## A secret wall in every passage on the map, a roof over each secret room (so you can't spot
## it from the camera), and the room kept off the map until its wall falls.
func _seal_secrets() -> void:
	for mark in secrets:
		var found := layout.find(mark)
		if found.is_empty():
			continue
		var cell: Vector2i = found[0]
		var room_ch: String = secrets[mark]
		var d := _secret_dir(mark)
		var w := BreakableWall.new()
		w.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
		w.wall_material = EnvMaterials.stone_wall(theme.wall, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT, 0.04,
			theme.get("wall_style", 0))
		w.hint = secret_hint
		w.crack_color = theme.vein
		w.crack_glow = 0.5
		w.position = layout.center_v(cell) + Vector3(d.x, 0, d.y) * (TileLayout.CELL - LevelGeometry.WALL_THICK) * 0.5
		w.rotation.y = PI / 2 if d.x != 0 else 0.0
		add_child(w)
		secret_walls[mark] = w
		var room_area := _area(layout.room_rect(room_ch))
		var pass_area := _area(Rect2i(cell, Vector2i.ONE))
		var hidden := []
		for r in map_rects:
			if room_area.grow(0.1).encloses(r.rect) or pass_area.grow(0.1).encloses(r.rect):
				r.hidden = true
				hidden.append(r)
		_secret_rects[mark] = hidden
		var roof := Node3D.new()
		var t := LevelGeometry.WALL_THICK
		var mat := EnvMaterials.stone_wall(theme.trim, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT + 0.4, 0.0,
			theme.get("wall_style", 0))
		_slab(roof, room_area.grow(t), mat)
		_slab(roof, pass_area.grow_individual(t * absf(d.y), t * absf(d.x), t * absf(d.y), t * absf(d.x)), mat)
		add_child(roof)
		_roofs[mark] = roof
		w.broken.connect(func(_w): _reveal_secret(mark))


## Step 264 (GDD 09 Hidden-room events): every sealed room on the map gets a plain wall across its
## mouth, a roof, and its cells kept off the map. Only its event opens it (DungeonEvents rolls 1-2 a
## run); unrolled, it stays rock to the eye, the camera and the minimap.
func _seal_rooms() -> void:
	if layout == null:
		return
	var mat := EnvMaterials.stone_wall(theme.wall, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT, 0.04,
		theme.get("wall_style", 0)) if not theme.is_empty() else null
	var roof_mat := EnvMaterials.stone_wall(theme.trim, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT + 0.4, 0.0,
		theme.get("wall_style", 0)) if not theme.is_empty() else null
	for room in layout.sealed_rooms():
		var d: Vector2i = room.dir
		var w := SealedWall.new()
		w.wall_material = mat
		if theme.has("vein"):
			w.light_color = (theme.vein as Color).lightened(0.4)
		w.position = layout.center_v(room.mouth) + Vector3(d.x, 0, d.y) * (TileLayout.CELL - LevelGeometry.WALL_THICK) * 0.5
		w.rotation.y = PI / 2 if d.x != 0 else 0.0
		add_child(w)
		sealed_walls[room.mouth] = w
		for c in room.cells:
			_sealed_cells[c] = room.mouth
		var hidden := []
		for r in map_rects:
			var c := layout.cell_of(Vector3(r.rect.get_center().x, 0, r.rect.get_center().y))
			if layout.at(c.x, c.y) == TileLayout.SEALED and room.cells.has(c):
				r.hidden = true
				hidden.append(r)
		_sealed_rects[room.mouth] = hidden
		var roof := Node3D.new()
		for c in room.cells:
			_slab(roof, _area(Rect2i(c, Vector2i.ONE)).grow(LevelGeometry.WALL_THICK), roof_mat)
		add_child(roof)
		_sealed_roofs[room.mouth] = roof


## A sealed room's wall fell: its cells go back on the map (they uncover as you walk in, through
## Minimap.reveal_around, never before) and the roof lifts away.
func _unseal_room(room: Dictionary) -> void:
	for r in _sealed_rects.get(room.mouth, []):
		r.hidden = false
	var roof: Node3D = _sealed_roofs.get(room.mouth)
	if roof:
		_sealed_roofs.erase(room.mouth)
		if roof.is_inside_tree():
			var tw := roof.create_tween()
			tw.tween_property(roof, "position:y", 6.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(roof.queue_free)
		else:
			roof.free()


## Whether a sealed room's cell is shut (its wall still stands): the bot's grid paths go round it.
func sealed_blocked(cell: Vector2i) -> bool:
	if not _sealed_cells.has(cell):
		return false
	var w: SealedWall = sealed_walls.get(_sealed_cells[cell])
	return w == null or not w.is_open()


## The direction from a secret passage to the corridor (or room) it opens off.
func _secret_dir(mark: String) -> Vector2i:
	var cell: Vector2i = layout.find(mark)[0]
	for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var n: Vector2i = cell + d
		if layout.is_floor(n.x, n.y) and layout.at(n.x, n.y) != secrets[mark]:
			return d
	return Vector2i.DOWN


## What the floor is at a point, for footsteps (step 19): stone, peat in the mire, iron on a
## shock grating.
func surface_at(p: Vector3) -> String:
	for h in hazards:
		if is_instance_valid(h) and h.kind in [FloorHazard.Kind.MIRE, FloorHazard.Kind.SHOCK] and h.covers(p):
			return "mire" if h.kind == FloorHazard.Kind.MIRE else "metal"
	return "stone"


## Where you stand to strike a secret wall (the corridor side, 1.3 m off its face).
func secret_front(mark: String) -> Vector3:
	var d := _secret_dir(mark)
	return layout.center_v(layout.find(mark)[0]) + Vector3(d.x, 0, d.y) * (TileLayout.CELL * 0.5 + 1.3)


func secrets_total() -> int:
	return secret_walls.size()


## Cells → a world rectangle (x, z).
func _area(cells: Rect2i) -> Rect2:
	var a := layout.center(cells.position.x, cells.position.y) - Vector3(TileLayout.CELL, 0, TileLayout.CELL) * 0.5
	return Rect2(a.x, a.z, cells.size.x * TileLayout.CELL, cells.size.y * TileLayout.CELL)


func _slab(parent: Node3D, area: Rect2, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(area.size.x, 0.4, area.size.y)
	m.mesh = b
	m.material_override = mat
	m.position = Vector3(area.get_center().x, LevelGeometry.WALL_HEIGHT + 0.2, area.get_center().y)
	parent.add_child(m)


func _reveal_secret(mark: String) -> void:
	for r in _secret_rects.get(mark, []):
		r.hidden = false
	var roof: Node3D = _roofs.get(mark)
	if roof:
		_roofs.erase(mark)
		if roof.is_inside_tree():
			var tw := roof.create_tween()
			tw.tween_property(roof, "position:y", 6.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(roof.queue_free)
		else:
			roof.free()
	secrets_found += 1
	secret_found.emit(mark, secrets_found, secrets_total())
	wall_broken.emit()


## What a wave gets on top of the map's own list: Hard's mix, then the one more enemy (once: Encounter.add_extra).
func _hard_mix(waves: Array) -> Array:
	if mode < Enums.Mode.HARD:
		return Encounter.add_extra(waves, extra_place)
	var extras: Array = []
	for i in hard_extras.size():   # each room starts further round the list
		extras.append(hard_extras[(i + _extra_index) % hard_extras.size()])
	_extra_index += 1
	return Encounter.add_extra(Encounter.fill(waves, mode, extras), extra_place)


## A sealing ambush room on the map's room letter `ch` (its walls come from the map).
func _ambush(ch: String, id: StringName, waves: Array, map_kind: String = "room",
		reinforcements: Array = []) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.reinforcements = reinforcements
	r.room_id = id
	r.size = layout.room_size(ch)
	r.doors = layout.room_doors(ch)
	r.door_width = TileLayout.CELL
	r.build_geometry = false
	r.waves = Encounter.add_extra(waves, extra_place) if id == &"hidden" else _hard_mix(waves)
	r.zone_min = zone_min
	r.zone_max = zone_max
	r.entry_level = entry_level
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.room_center(ch)
	add_child(r)
	_wire(r)
	_map_rect(r.position, r.size, map_kind)
	return r


## An invisible drop-in ambush on a corridor: no walls, no gates. Covers the corridor's full
## width and a cell either way along it. `grows` false: no bigger on Very Hard and up than on Normal.
func _trigger(id: StringName, cell: Vector2i, waves: Array, grows := true) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	var along_z := layout.is_floor(cell.x, cell.y - 1) or layout.is_floor(cell.x, cell.y + 1)
	r.size = Vector2(8, 13) if along_z else Vector2(13, 8)
	r.waves = _hard_mix(waves) if grows or mode == Enums.Mode.HARD else Encounter.add_extra(waves, extra_place)
	r.seals = false
	r.build_geometry = false
	r.zone_min = zone_min
	r.zone_max = zone_max
	r.entry_level = entry_level
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.center_v(cell)
	add_child(r)
	_wire(r)
	return r


func _wire(r: AmbushRoom) -> void:
	r.sealed.connect(func(x): room_sealed.emit(x))
	r.cleared.connect(func(x): room_cleared.emit(x))
	r.enemy_spawned.connect(func(e): enemy_spawned.emit(e))


## A room's urns (urn_spots) and the Tidepot among them (mimic_spots). A smashed urn spills a little;
## the Tidepot drops what a chest would.
func _urns(room: String) -> void:
	var center := layout.room_center(room)
	var offs: Array = urn_spots[room]
	for i in offs.size():
		var u := Urn.new()
		u.look_seed = hash(room) + i * 31
		u.position = center + offs[i]
		add_child(u)
		u.smashed.connect(func(x: Urn): treasure_dropped.emit(x.global_position, "urn"))
		urns.append(u)
	if mimic_spots.has(room):
		var m := SpawnStyle.lurk(self, "unfold", center + mimic_spots[room], _kind_maker(mimic_kind), 1, &"", "urn")
		m.loot = func(at: Vector3): treasure_dropped.emit(at, "chest")
		mimics.append(m)
		if room in trap_rooms:
			# The Treasure trap recipe (GDD 17 G): when the Tidepot unfolds, what the recipe adds
			# (a Siltmaw) comes up under whoever woke it.
			m.emerged.connect(func(_e): _spring_trap(room), CONNECT_ONE_SHOT)


## The treasure trap's diggers: the recipe's waves, burrowing up round the nearest player.
func _spring_trap(room: String) -> void:
	var at := layout.room_center(room)
	var best := INF
	for p in get_tree().get_nodes_in_group("players"):
		if not p.is_dead() and p.global_position.distance_to(at) < best:
			best = p.global_position.distance_to(at)
			at = p.global_position
	for entry in Encounter.waves(trap_recipe, rng, mode, Tuning.AFFINITY_WEIGHTS.saltmere, extra_place)[0]:
		for i in int(entry.get("count", 1)):
			var off := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 3.0
			SpawnStyle.start(self, entry.get("style", "burrow"), Vector3(at.x, 0, at.z) + off,
				_kind_maker(entry.kind), 1, &"")
			trap_sprung += 1


func _kind_maker(kind: String) -> Callable:
	return func(at: Vector3) -> Enemy:
		var e := Enemy.new()
		var v := VariantRoller.roll(rng, mode, overload, _variant_boost())
		e.overload = overload
		e.setup(kind, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode), v, 0, mode,
			Affinity.roll(rng, v, mode, affinity))
		add_child(e)
		WorldPos.place(e, at)
		if distortion:
			distortion.empower(e)
		enemy_spawned.emit(e)
		return e


func _patrol(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.overload = overload
	var v := VariantRoller.roll(rng, mode, overload, _variant_boost())
	e.setup(kind, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode), v, 0, mode,
		Affinity.roll(rng, v, mode, affinity))
	e.make_sentry(0.0, 0.9)
	add_child(e)
	WorldPos.place(e, at)
	if distortion:
		distortion.empower(e)
	enemy_spawned.emit.call_deferred(e)
	return e


## Dark water under the whole spire, so the level reads as standing in a flooded ruin.
func _water(center: Vector3, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	m.mesh = plane
	m.material_override = EnvMaterials.water(theme.water_deep, theme.water_shallow)
	m.position = center + Vector3(0, -0.6, 0)
	add_child(m)


func _map_rect(center: Vector3, size: Vector2, kind: String) -> void:
	map_rects.append({"rect": Rect2(center.x - size.x * 0.5, center.z - size.y * 0.5, size.x, size.y),
		"kind": kind, "seen": false})


func _variant_boost() -> float:
	return distortion.variant_boost() if distortion else 1.0


## A Distorted run (GDD 22, plan row B13), after the build: every room rolls with it, the hazards
## rest less with Restless floor, and the boss room gets its guard (Honour guard: two Elites;
## Champion's court: a Super Elite) of a kind the dungeon's own rooms use. Generic: no boss code.
func _apply_distortion() -> void:
	var kinds: Array[String] = []
	for r in rooms:
		r.distortion = distortion
		if r.room_id == &"boss":
			continue
		for wave in r.waves:
			for entry in wave:
				var k: String = entry.get("kind", "")
				if k != "" and not kinds.has(k) and SliceContent.enemy_data(k).get("boss", "") == "":
					kinds.append(k)
	for h in hazards:
		h.rest_mult = distortion.hazard_rest_mult()
	if distortion.has(&"reshuffle"):
		_reshuffle_waves()
	if distortion.has(&"hazard_mix"):
		_mix_hazards()
	if distortion.has(&"hazard_spread"):
		_spread_sources = hazards.filter(func(h): return _can_spread(h))
		_spread_left = Tuning.DISTORT_SPREAD_MAX
	if distortion.has(&"roaming_rampager"):
		_place_rampager(kinds)
	var guard: Array = []
	if not kinds.is_empty():
		var k: String = kinds[rng.randi() % kinds.size()]
		if distortion.has(&"boss_super"):
			guard.append({"kind": k, "count": 1, "variant": Enums.Variant.SUPER_ELITE})
		elif distortion.has(&"boss_guard"):
			guard.append({"kind": k, "count": 2, "variant": Enums.Variant.ELITE})
	if guard.is_empty():
		return
	for r in rooms:
		if r.room_id == &"boss" and not r.waves.is_empty():
			var first: Array = (r.waves[0] as Array).duplicate()
			first.append_array(guard)
			r.waves[0] = first


## Shuffled halls (B13b): the plain waves (no fixed spots, no boss) are dealt between the rooms again.
## Each room keeps its wave count, so the budget per wave still holds; the boss, mini-boss, hidden and
## trial rooms keep their own.
func _reshuffle_waves() -> void:
	var slots: Array = []
	var pool: Array = []
	for r in rooms:
		if r.room_id in [&"boss", &"hidden", &"trial"]:
			continue
		for i in r.waves.size():
			var wave: Array = r.waves[i]
			var fixed := wave.any(func(en): return en.has("at") \
				or SliceContent.enemy_data(en.get("kind", "")).get("boss", "") != "")
			if not fixed:
				slots.append([r, i])
				pool.append(wave)
	if pool.size() < 2:
		return
	Distortion._shuffle(pool, rng)
	for k in slots.size():
		slots[k][0].waves[slots[k][1]] = pool[k]


## Plain corridor cells (the map's `.`) at least `gap` metres from every point in `avoid`.
func _corridor_cells(avoid: Array[Vector3], gap: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in layout.height:
		for c in layout.rows[r].length():
			if layout.at(c, r) != ".":
				continue
			var p := layout.center(c, r)
			var ok := true
			for dc in [-1, 0, 1]:
				for dr in [-1, 0, 1]:
					if layout.is_room(c + dc, r + dr):
						ok = false   # never at a room's door
			for a in avoid:
				if ok and Vector2(p.x - a.x, p.z - a.z).length() < gap:
					ok = false
			if ok:
				out.append(Vector2i(c, r))
	return out


## Cells for Borrowed floor when the passages are full (a second floor's hub, step 452).
func _mix_ground(_avoid: Array[Vector3]) -> Array[Vector2i]:
	return []


## Borrowed floor (B13b): a few of the other dungeon's hazards on plain corridor cells, far from the
## mouth, the doors and everything else on the floor. They warn like any hazard (GDD 14).
func _mix_hazards() -> void:
	var kinds: Array = distortion.mix_kinds()
	var avoid: Array[Vector3] = [entrance_point()]
	if has_method("_keep_clear"):
		avoid.append_array(call("_keep_clear"))
	if dressing:
		avoid.append_array(dressing.prop_points)
	var cells := _corridor_cells(avoid, 9.0)
	Distortion._shuffle(cells, rng)
	var more := _mix_ground(avoid)
	Distortion._shuffle(more, rng)
	cells.append_array(more)
	var placed: Array[Vector3] = []
	for gap in [12.0, 8.0]:   # closer together only when the ground runs out (a second floor)
		for cell in cells:
			if placed.size() >= Tuning.DISTORT_MIX_COUNT[mode] or kinds.is_empty():
				return
			var at := layout.center_v(cell)
			if placed.any(func(q): return Vector2(q.x - at.x, q.z - at.z).length() < gap):
				continue
			var kind: int = kinds[rng.randi() % kinds.size()]
			var sz := Vector2.ZERO if kind == FloorHazard.Kind.GEYSER else Vector2.ONE * TileLayout.CELL
			var h := _hazard(kind, at, sz, rng.randf() * 3.0)
			h.rest_mult = distortion.hazard_rest_mult()
			borrowed.append(h)
			placed.append(at)


## A Rampager roams (B13b): an Elite brute of one of the dungeon's own kinds stands on a far corridor
## cell. It wakes when a player nears and tears into every other enemy it meets (GDD 08).
func _place_rampager(kinds: Array[String]) -> void:
	var pool := kinds.filter(func(k): return Rampage.can_rampage(k))
	if pool.is_empty():
		return
	var cells := _corridor_cells([entrance_point()], 30.0)
	if cells.is_empty():
		return
	var e := Rampage.make(pool[rng.randi() % pool.size()], Difficulty.enemy_level(zone_min, zone_max, entry_level, mode), mode,
		rng.randi() | 1, overload)
	add_child(e)
	e.global_position = layout.center_v(cells[rng.randi() % cells.size()])
	distortion.empower(e)
	enemy_spawned.emit.call_deferred(e)


## Creeping floor (B13b): a corridor hazard (on a marked corridor cell), not a geyser, a valve's or a room's.
func _can_spread(h: FloorHazard) -> bool:
	if h.kind in [FloorHazard.Kind.GEYSER, FloorHazard.Kind.COOLANT, FloorHazard.Kind.CONVEYOR] or h.tag != &"" or h.one_shot:
		return false
	var cell := layout.cell_of(h.position)
	return layout.is_floor(cell.x, cell.y) and not layout.is_room(cell.x, cell.y)


## Every DISTORT_SPREAD_PERIOD one hazard grows a copy in a neighbouring plain corridor cell that no
## player is near (a new one starts at rest, so it warns before it ever hurts).
func _tick_spread(delta: float) -> void:
	_spread_t += delta
	if _spread_left <= 0 or _spread_t < Tuning.DISTORT_SPREAD_PERIOD or _spread_sources.is_empty():
		return
	_spread_t = 0.0
	var src: FloorHazard = _spread_sources[rng.randi() % _spread_sources.size()]
	if not is_instance_valid(src):
		return
	var cell := layout.cell_of(src.position)
	var options: Array[Vector2i] = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = cell + d
		var at := layout.center_v(n)
		if layout.at(n.x, n.y) != "." or layout.is_room(n.x, n.y):
			continue
		if hazards.any(func(other): return Vector2(other.position.x - at.x, other.position.z - at.z).length() < 2.5):
			continue
		if get_tree().get_nodes_in_group("players").any(func(p): return p.global_position.distance_to(at) < 10.0):
			continue
		options.append(n)
	if options.is_empty():
		return
	var to: Vector2i = options[rng.randi() % options.size()]
	var h := _hazard(src.kind, layout.center_v(to), src.size, src.phase_offset + 1.1)
	h.rest_mult = src.rest_mult
	_spread_left -= 1
	_spread_sources.append(h)


## Whether a point is inside the boss arena (the Leviathan's room).
func in_boss_arena(p: Vector3) -> bool:
	for r in rooms:
		if r.room_id == &"boss":
			return r.contains(p)
	return false


## After a knock-out: rooms you were fighting in reset; cleared ones stay cleared.
func reset_unfinished_rooms() -> void:
	for r in rooms + triggers + secret_rooms:
		r.reset()


## The middle of the entrance cell (the mouth of the Spire, against its south wall).
func entrance_point() -> Vector3:
	return layout.center_v(layout.find("E")[0])


## Where you stand on arriving through the field's gate: a step inside, clear of the way out.
func arrival_point() -> Vector3:
	return entrance_point() + Vector3(0, 0.1, -4.5)


## Waypoints for walking from `from` to `to` along corridors (cell centers, then `to`).
## Empty if the way is shut.
func nav_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := layout.nearest_floor(from)
	var b := layout.nearest_floor(to)
	if a == b:
		out.append(to)
		return out
	var cells := layout.path(a, b, is_blocked)
	if cells.is_empty():
		return out
	for i in cells.size() - 1:
		out.append(layout.center_v(cells[i]))
	out.append(to)
	return out


## Floors, merged walls and corner pillars from the text map. (Its mouth is walled: the way in
## and out is a door, see exit_door.)
func _build_geometry() -> void:
	var room_floor := EnvMaterials.flagstone(theme.room_floor, theme.moss, 0.35)
	var path_floor := EnvMaterials.flagstone(theme.floor, theme.moss, 0.6)
	if theme.get("floor_style", "") == "roots":   # step 180: the Hollow is dug and grown, not built
		room_floor = EnvMaterials.root_floor(theme.room_floor, theme.moss, theme.get("root", theme.wall), 0.35)
		path_floor = EnvMaterials.root_floor(theme.floor, theme.moss, theme.get("root", theme.wall), 0.6)
	elif theme.get("floor_style", "") == "lab":   # step 274: the Crucible is a lab, not a ruin
		room_floor = EnvMaterials.lab_floor(theme.room_floor, theme.moss, 0.35, 0)
		path_floor = EnvMaterials.lab_floor(theme.floor, theme.moss, 0.5, 1)
	elif theme.get("floor_style", "") == "belfry":   # step 427: drowned slate and bronze
		room_floor = EnvMaterials.belfry_floor(theme.room_floor, theme.moss, 1)
		path_floor = EnvMaterials.belfry_floor(theme.floor, theme.moss, 0)
	elif theme.get("floor_style", "") == "barrow":   # step 434: turf, chalk and fieldstone
		room_floor = EnvMaterials.barrow_floor(theme.room_floor, theme.moss, 1)
		path_floor = EnvMaterials.barrow_floor(theme.floor, theme.moss, 0)
	elif theme.get("floor_style", "") == "strike":   # step 438: riveted iron and checkerplate
		room_floor = EnvMaterials.strike_floor(theme.room_floor, theme.moss, 1)
		path_floor = EnvMaterials.strike_floor(theme.floor, theme.moss, 0)
	elif theme.get("floor_style", "") == "nadir":   # step 445: night stone and silver, a sky chart in the rooms
		room_floor = EnvMaterials.nadir_floor(theme.room_floor, theme.moss, 1)
		path_floor = EnvMaterials.nadir_floor(theme.floor, theme.moss, 0)
	var wall := EnvMaterials.stone_wall(theme.wall, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT, 0.04,
		theme.get("wall_style", 0))
	for f in layout.floor_runs(true):
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, room_floor)
	for f in layout.floor_runs(false, secret_marks + TileLayout.SEALED + gap_marks):
		if gap_marks != "":
			var gc := layout.cell_of(f[0] - Vector3((f[1].x - TileLayout.CELL) * 0.5, 0.0, (f[1].y - TileLayout.CELL) * 0.5))
			if gap_marks.contains(layout.at(gc.x, gc.y)):
				continue
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, path_floor)
		_map_rect(f[0], f[1], "path")
	for w in layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK) \
			+ layout.pillars(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		LevelGeometry.box(self, w[0], w[1], LevelGeometry.WALL_COLOR, wall)


# --- Solved beats (step 355; the Citadel shares it since step 386) ---------------------------------------------

## A sun-eye's pulse (SunHazard.BEAM_LIVE) warms a dial this much faster than a held beam, so one pulse that lands locks it:
## at the plain rate a right answer needed a second pulse, three seconds later, and looked wrong meanwhile.
const PULSE_WARMS := 1.5

## Step 355 (playtest 4, S1): a dial room's one clear "solved" beat. Blue-white light floods the room (and stays a little,
## so a solved room reads as solved), a pillar of light rises at the gate it opened (gate g is out of sight of the dial,
## so the pillar shows over the walls where to go), and a short HUD line says so. `quiet` (a restored run) skips the flare,
## the pillar and the line. Once per room.
var _solved_rooms: Dictionary = {}


func solved_beat(room: String, gate: Node3D, line: String, quiet: bool = false) -> void:
	if _solved_rooms.has(room):
		return
	var flood := OmniLight3D.new()
	flood.light_color = SunDial.LOCK_GLOW
	flood.omni_range = 20.0
	flood.shadow_enabled = false
	flood.position = layout.room_center(room) + Vector3(0, 6.0, 0)
	add_child(flood)
	_solved_rooms[room] = flood
	flood.light_energy = 0.8
	if quiet or not is_inside_tree():
		return
	flood.light_energy = 0.0
	var tw := flood.create_tween()
	tw.tween_property(flood, "light_energy", 8.0, 0.35)
	tw.tween_property(flood, "light_energy", 0.8, 2.5)
	beacon(gate.position)
	Sfx.play("plate_solved", gate.global_position, -2.0)
	tell(line)


## Step 546: one sign on each side of a pit you can't cross, at its rim. The camera shows a few metres ahead, so a sign over the
## middle of a wide pit is never on screen from its edge.
func rim_signs(area: Rect2, color: Color) -> Array[Label3D]:
	var out: Array[Label3D] = []
	for i in 4:
		out.append(Interactable.label(self, "", color, 1.2, 44))
	place_rim_signs(out, area)
	return out


## Moves them to the rim of `area`: a pit that fills a stage at a time takes its signs in with it.
func place_rim_signs(signs: Array[Label3D], area: Rect2) -> void:
	var c := area.get_center()
	var at := [Vector3(c.x, 1.2, area.position.y), Vector3(c.x, 1.2, area.end.y), Vector3(area.position.x, 1.2, c.y), Vector3(area.end.x, 1.2, c.y)]
	for i in signs.size():
		signs[i].position = at[i]


## Step 546: a line on the HUD from the dungeon itself (a valve turned, a trial begun). Nothing before it is in the tree.
func tell(line: String) -> void:
	if line == "" or not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("players") as PlayerController
	if p != null:
		p.notify.emit(line)


## Step 546: a pillar of light at `at` for a few seconds: over the walls, where to go next (solved_beat's own, shared).
func beacon(at: Vector3) -> void:
	if not is_inside_tree():
		return
	var pillar := MeshInstance3D.new()
	pillar.name = "Beacon"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.4
	cm.height = 14.0
	pillar.mesh = cm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_color = Color(SunDial.LOCK_GLOW, 0.45)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = pm
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.position = at + Vector3(0, 7.0, 0)
	add_child(pillar)
	var pt := pillar.create_tween()
	pt.tween_interval(6.0)
	pt.tween_property(pm, "albedo_color:a", 0.0, 2.0)
	pt.tween_callback(pillar.queue_free)
