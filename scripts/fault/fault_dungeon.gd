class_name FaultDungeon
extends DungeonBase
## An Aether Fault (GDD 11, step 401): rooms from dungeons you have cleared, chained north to a Warden's hall. The rules
## are FaultRun's, the layout FaultMap's, what each dungeon lends FaultRooms'. It is a DungeonBase on Nightmare with its
## tier as the Overload level, so enemies, hazards and loot scale as in any Overload run. The scene hosts it straight
## from camp, with no field (TestArena.enter_fault).

## The meter moved; `full` when that opened the Warden's gate.
signal meter_changed(full: bool)
## The Warden fell: `fault.gained` holds the key's tiers.
signal closed(tiers: int)
## The clock has something to say (a minute left, none left).
signal said(text: String)

const NAME := "Aether Fault"
const FIRST_Z := 10.0

var fault: FaultRun
var plan := {}
var sources: Array[StringName] = [DrownedSpire.ID]
var warden_room: AmbushRoom
var gate: LeverGate
var star_map: StarMap   # the Astrarch's floor, when it is the Warden
var court: SunCourt     # and the Solarch's
var _source_of := {}      # room id -> source
var _tally := {}          # room id -> [Elites, Super Elites] down since its gates last shut
var _checkpoint := Vector3.INF


## Before it enters the tree: `tier`, the seed everything is rolled from, and the dungeons it may borrow from.
## `wardens`: who may end it (empty = any those dungeons bring). `week`: the weekly Fault it is, if it is one.
func prepare(tier: int, seed_value: int, p_sources: Array[StringName], wardens: Array[StringName] = [],
		week: int = FaultWeekly.NONE) -> void:
	mode = OverloadLadder.BASE_MODE
	overload = tier
	sources = p_sources
	rng.seed = seed_value
	plan = FaultMap.make(seed_value, sources, Tuning.FAULT_ROOMS, wardens)
	fault = FaultRun.new(tier, plan.rooms.size())
	fault.warden = warden().title
	fault.week = week
	boss_title = "Fault Warden\n%s" % warden().title
	theme = FaultRooms.theme(plan.look)
	theme.room_lights[FaultMap.WARDEN] = warden().light


## Its Warden's row (FaultWardens.DATA).
func warden() -> Dictionary:
	return FaultWardens.row(plan.warden)


func _init() -> void:
	extra_place = &"fault"
	dungeon_id = &"fault"
	dungeon_name = NAME


func _build() -> void:
	layout = TileLayout.new(plan.rows, plan.origin, FIRST_Z, FaultMap.room_chars())
	layout.open_south = ""
	# The clock waits while you stand in the mouth, and runs from the first room's passage on.
	entrance_z = entrance_point().z - TileLayout.CELL * (FaultMap.ENTRY - 0.5)
	_build_geometry()
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave the Fault"
	exit_door.title = "Way out"
	exit_door.frame_color = theme.trim
	exit_door.glow_color = Color(0.5, 0.85, 1.0)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	for i in plan.rooms.size():
		var spec: Dictionary = plan.rooms[i]
		affinity = FaultRooms.affinity(spec.source)
		var r := _ambush(spec.ch, StringName("fault_%d" % i), spec.waves)
		r.affinity_weights = affinity
		if fault.week != FaultWeekly.NONE:
			r.fight_seed = hash([FaultWeekly.seed_of(fault.week), i]) | 1
		_source_of[r.room_id] = spec.source
		r.sealed.connect(func(x): _tally[x.room_id] = [0, 0])
		r.enemy_spawned.connect(_count.bind(r.room_id))
		r.cleared.connect(_on_cleared)
		rooms.append(r)
		var lent: Array = FaultRooms.DATA[spec.source].room
		var half := r.size.x * 0.5
		for k in 2:   # level with the middle, by the side walls: clear of both doors and of the middle, where a fall puts you
			var side := 1.0 if k == 0 else -1.0
			lay(lent[k], r.position + Vector3(side * (half - 4.0), 0, side * 3.0), k * 1.6)
	var cells := layout.find(FaultMap.HAZARD)
	cells.reverse()   # find reads from the north; the rooms run from the south
	for i in cells.size():
		lay(FaultRooms.DATA[plan.rooms[i + 1].source].path, layout.center_v(cells[i]), i * 1.3)
	gate = _gate(FaultMap.GATE, "Warden's gate")
	gate.hint = "Sealed until the meter is full."
	_build_warden()
	var bb := layout.bounds().grow(30.0)
	_water(Vector3(bb.get_center().x, 0, bb.get_center().y), bb.size)
	if plan.look == Crucible.ID:   # the lab dresses with furniture (LabDressing) instead of ruins
		dressing = LabDressing.build_lab(self, layout, theme, _keep_clear(), rng.randi())
	else:
		dressing = DungeonDressing.build(self, layout, theme, _keep_clear(), rng.randi())


## The Fault Warden (GDD 18, as in its own hall) with the run's twist and its share of HP. Set as each one spawns, so a
## Warden met again after a fall has them too.
func _build_warden() -> void:
	warden_room = _ambush(FaultMap.WARDEN, &"boss", [
		[{"kind": warden().kind, "count": 1, "at": warden().start, "variant": Enums.Variant.NORMAL}]], "boss")
	warden_room.level_bonus = 3
	warden_room.enemy_spawned.connect(func(e):
		FaultWardens.ready_for_fault(e, plan.warden, plan.twist)
		if e is Solarch:
			e.arena = court
		if e is Knellborn:
			e.set_arena(warden_room.position, warden_room.size * 0.5))
	match warden().kind:   # the others bring their own floor
		"Spire Leviathan": CrownChamber.build(self, warden_room.position, theme)
		"Astrarch": star_map = StarMap.build(self, warden_room.position)
		"Solarch": court = SunCourt.build(self, warden_room.position)
		"Vesper": NadirDressing.circles(self, warden_room.position)   # its comets run on them
		"Gloam Matriarch": BlightrootHollow.build_mere(self, warden_room.position)
	rooms.append(warden_room)


## One borrowed hazard, by FaultRooms id. The dungeons' own classes: the warnings are theirs (GDD 14).
func lay(id: String, at: Vector3, offset: float) -> Node3D:
	var cell := Vector2.ONE * TileLayout.CELL
	match id:
		"shock": return _hazard(FloorHazard.Kind.SHOCK, at, cell, offset)
		"geyser": return _hazard(FloorHazard.Kind.GEYSER, at, Vector2.ZERO, offset)
		"spore": return _hazard(FloorHazard.Kind.POISON, at, cell, offset)
		"toxic": return _hazard(FloorHazard.Kind.TOXIC, at, cell, offset)
		"roots": return _hazard(FloorHazard.Kind.ROOTS, at, cell, offset)
		"coolant": return _hazard(FloorHazard.Kind.COOLANT, at, cell, offset)
		"flare": return _sun(SunHazard.flare(at, offset, mode))
		"star": return _star(StarHazard.star(at, offset, mode))
	push_error("FaultDungeon: no hazard '%s'" % id)
	return null


func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = [exit_door.position, gate.position, warden_room.position]
	for h in hazards:
		out.append(h.position)
	for h in suns:
		out.append(h.position)
	for h in stars:
		out.append(h.position)
	for r in rooms:
		out.append(r.position)
	return out


func _physics_process(delta: float) -> void:
	if run.state == DungeonRun.State.RUNNING:
		fault.start()
		var was := fault.left()
		fault.tick(delta)
		var now := fault.left()
		if was > Tuning.FAULT_WARN and now <= Tuning.FAULT_WARN and now > 0.0:
			said.emit("One minute left on the clock!")
		elif was > 0.0 and now <= 0.0:
			said.emit("Out of time. The key keeps its tier, but the Warden still pays.")


# --- The meter --------------------------------------------------------------------------------------

func _count(e: Enemy, id: StringName) -> void:
	if e.variant < Enums.Variant.ELITE:
		return
	e.died.connect(func(who):
		if _tally.has(id):
			_tally[id][1 if (who as Enemy).variant == Enums.Variant.SUPER_ELITE else 0] += 1)


func _on_cleared(r: AmbushRoom) -> void:
	_checkpoint = r.global_position + Vector3(0, 0.1, 0)
	var t: Array = _tally.get(r.room_id, [0, 0])
	var full := fault.clear_room(t[0], t[1])
	if full:
		for x in rooms:   # a meter filled early lets the last rooms sleep: straight on to the Warden
			if x != warden_room and not x.is_cleared():
				x.set_physics_process(false)
		gate.open()
	meter_changed.emit(full)


## The Astrarch turns its stars (TestArena passes it on).
func set_arena_angle(turn: float) -> void:
	if star_map != null:
		star_map.set_angle(turn)


# --- Per dungeon ------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	return layout.at(cell.x, cell.y) == FaultMap.GATE and not gate.is_open


## A fall resets the hall with the rooms: the Solarch's pillars stand again.
func reset_unfinished_rooms() -> void:
	super.reset_unfinished_rooms()
	if court != null and not warden_room.is_cleared():
		court.mend()


func checkpoint_position() -> Vector3:
	return arrival_point() if _checkpoint == Vector3.INF else _checkpoint


## The Warden's death opens it (as in its own hall): the run is settled here, once.
func open_portal() -> ReturnPortal:
	if portal != null:
		return portal
	portal = ReturnPortal.new()
	portal.position = warden_room.position + Vector3(0, 0, 9)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	closed.emit(fault.finish())
	return portal
