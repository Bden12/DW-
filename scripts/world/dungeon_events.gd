class_name DungeonEvents
extends Node3D
## Step 134: the host of a dungeon's random events (GDD 09 "Dungeon events"), the dungeon twin of
## FieldArea's event half. A dungeon adds one as a child (in the tree first), sets `layout`, `rng`,
## `mode`, `backtrack_cells` and the zone levels, and calls `build()`. It finds the `e` cells,
## rolls DEVENT_PER_RUN of them (never a backtrack cell), has DungeonEventKit set each up, starts
## one when a player comes near, ticks its clocks and pays it once. Everything runs through
## `advance(delta)`, so tests and the gallery step it by hand. The kit never names a dungeon, so the
## Spire (or Blightroot Hollow) takes event spots by adding this node, nothing more.
##   hud.minimap.event_marks = events.events   # "!" until done, then a check mark (reads `at`, `done`)

signal event_started(kind: StringName, text: String, at: Vector3)
signal event_completed(ev: Dictionary)
@warning_ignore("unused_signal")
signal event_reward(shards: int, gold: int, at: Vector3)
## The Mycel hermit was used: the scene opens his shop (`ev.shop`) and calls `trade_buy`.
@warning_ignore("unused_signal")
signal shop_requested(ev: Dictionary, player: PlayerController)
## Step 514: something to choose (the wager flame, the bargain stone): [{text, desc, action}], as the field's.
@warning_ignore("unused_signal")
signal choice_requested(title: String, subtitle: String, options: Array)
signal enemy_spawned(enemy: Enemy)
signal chest_spawned(chest: Chest)
signal message(text: String)
## Step 264: a sealed room's wall fell (the dungeon un-hides its map cells and lifts its roof).
signal sealed_opened(room: Dictionary)

var layout: TileLayout
var rng := Sim.dice()
var mode: Enums.Mode = Enums.Mode.NORMAL
var zone_min := 1
var zone_max := 15
## The player's level when the place was built (TestArena sets it through Difficulty.entry_level): what Hard
## and up scale to, so a level-up mid-trip never moves the enemies. 1 on Normal, whose bands stay fixed.
var entry_level := 1
## The dungeon's event set: which kinds it rolls (DungeonEventKit.kinds_for) and who they let loose (WanderEvents.FOES).
var set_key := "gloamfen"
## The dungeon's chest mimic (DungeonBase.mimic_kind): what the mimic hoard's mimics unfold into (step 267).
var mimic_kind := "Tidepot"
## Set before build to choose the events instead of rolling (tests, the gallery, the bot): one kind
## per event spot in reading order, "" for none. Taken literally, backtrack spots included. Entries
## past the last `e` spot go to the sealed rooms (TileLayout.SEALED), again in reading order; a
## forced list that stops before them leaves every sealed room shut.
var forced_events: Array = []
## Event spots the route doubles back through: never rolled, so clear times stay comparable.
var backtrack_cells: Array[Vector2i] = []
var per_run := Tuning.DEVENT_PER_RUN
var events: Array[Dictionary] = []
var _building := {}   # the event being set up (not in `events` yet)
var event_enemies: Array[Enemy] = []
var chests: Array[Chest] = []
## Step 264 (GDD 09 Hidden-room events): every sealed room on the map, rolled or not:
## {"kind" (&"" unrolled), "cells", "mouth", "front", "dir", "at" (its middle), "rolled", "open",
## "wall": SealedWall}. Kept out of `events`, so the minimap's event marks never point at one.
var sealed: Array[Dictionary] = []
## The dungeon's walls across the sealed rooms' mouths (mouth cell -> SealedWall); a room without
## one gets a wall made here (tests, the gallery).
var sealed_walls := {}
## Hooks (tests, the gallery and dungeons with their own makers): (kind, variant, at) -> Enemy and
## (at, table) -> Chest. Left empty they build the plain ones here.
var make_enemy := Callable()
var make_chest := Callable()
## Tests: the bodies to check instead of the "players" group.
var who = null


## Rolls and sets up this run's events from the layout's `e` spots.
func build(p_layout: TileLayout = null) -> void:
	if p_layout:
		layout = p_layout
	events.clear()
	var spots := layout.find("e")
	for pick in DungeonEventKit.roll(spots, backtrack_cells, rng, forced_events, per_run, DungeonEventKit.kinds_for(set_key)):
		var ev := DungeonEventKit.new_event(pick.kind, pick.cell, layout.center_v(pick.cell))
		_building = ev
		DungeonEventKit.set_up(self, ev)
		_building = {}
		events.append(ev)
	if forced_events.is_empty():
		EventStage.met(events.map(func(e): return e.kind), "dungeon", Tuning.DEVENT_PER_RUN * 2)
	_roll_sealed(spots.size())


## 1-2 of the sealed rooms open this run (Tuning.SEALED_PER_RUN), from their own rng so the `e`
## roll and every later draw stay as they were; forced_events' entries past the `e` spots decide
## instead when given. Unrolled rooms keep their walls for good.
func _roll_sealed(e_spots: int) -> void:
	sealed.clear()
	var rooms := layout.sealed_rooms()
	if rooms.is_empty():
		return
	var mouths: Array = rooms.map(func(r): return r.mouth)
	var forced: Array = []
	if not forced_events.is_empty():
		forced = forced_events.slice(e_spots)
		while forced.size() < rooms.size():
			forced.append("")
	var srng := RandomNumberGenerator.new()
	srng.seed = rng.seed ^ 0x5EA1ED
	var n := srng.randi_range(int(Tuning.SEALED_PER_RUN[0]), int(Tuning.SEALED_PER_RUN[1]))
	var picks := DungeonEventKit.roll(mouths, backtrack_cells, srng, forced, n,
		DungeonEventKit.sealed_kinds_for(set_key), "sealed")
	if forced.is_empty():   # step 534: the rooms you didn't get last time come first (3 of the 5 kinds back)
		EventStage.met(picks.map(func(p): return p.kind), "sealed", Tuning.SEALED_MEMORY)
	for room in rooms:
		var w: SealedWall = sealed_walls.get(room.mouth)
		if w == null:
			w = SealedWall.new()
			w.position = layout.center_v(room.mouth) + Vector3(room.dir.x, 0, room.dir.y) * TileLayout.CELL * 0.5
			add_child(w)
			sealed_walls[room.mouth] = w
		w.set_process(false)   # its tell runs on this clock
		var mid := Vector3.ZERO
		for c in room.cells:
			mid += layout.center_v(c)
		room.at = mid / room.cells.size()
		room.kind = &""
		for pick in picks:
			if pick.cell == room.mouth:
				room.kind = pick.kind
		room.rolled = room.kind != &""
		room.open = false
		room.wall = w
		sealed.append(room)


## Whether the sealed room holding `cell` is open (false for a cell of no sealed room).
func sealed_open_at(cell: Vector2i) -> bool:
	for room in sealed:
		if room.cells.has(cell):
			return room.open
	return false


## Starts a rolled room's tell when a player stands in front of its wall; the wall falls after it.
## An open room ticks its event (step 266: the cave-in vault's collapse).
func _advance_sealed(delta: float) -> void:
	for room in sealed:
		if room.open:
			DungeonEventKit.tick_sealed(self, room, delta)
			continue
		if not room.rolled:
			continue
		var w: SealedWall = room.wall
		if w.state == &"sealed":
			for p in players():
				if layout.cell_of((p as Node3D).global_position) == room.front:
					w.begin_open()
					say("The wall shudders...")
					break
		elif w.state == &"opening":
			w.advance(delta)
			if w.is_open():
				open_sealed(room)


## The wall is down: the room's event sets up (the cave-in vault's chests; HR-0's `cache`, one chest) and the map may show it.
func open_sealed(room: Dictionary) -> void:
	if room.open:
		return
	room.open = true
	DungeonEventKit.open_sealed(self, room)
	sealed_opened.emit(room)


## Adds one event by hand at `at` (the gallery, tests): same set_up as a rolled one.
func add_event(kind: StringName, at: Vector3, cell := Vector2i.ZERO) -> Dictionary:
	var ev := DungeonEventKit.new_event(kind, cell, at)
	DungeonEventKit.set_up(self, ev)
	events.append(ev)
	return ev


func _process(delta: float) -> void:
	advance(delta)


## The clock: starts events a player has come near, ticks the started ones, finishes done ones.
func advance(delta: float) -> void:
	_advance_sealed(delta)
	for ev in events:
		if ev.done:
			continue
		if not ev.fired:
			if not players_near(ev.at, Tuning.DEVENT_RANGE).is_empty():
				fire_event(ev)
			continue
		DungeonEventKit.tick(self, ev, delta)
		if not ev.done and DungeonEventKit.is_done(self, ev):
			finish_event(ev, nearest_player(ev.at))


## Starts an event: once only.
func fire_event(ev: Dictionary) -> void:
	if ev.fired:
		return
	ev.fired = true
	DungeonEventKit.fire(self, ev)
	event_started.emit(ev.kind, ev.text, ev.at)


## Marks an event complete and pays it: once only.
func finish_event(ev: Dictionary, p: PlayerController = null) -> void:
	if ev.done:
		return
	ev.done = true
	DungeonEventKit.pay(self, ev, p)
	event_completed.emit(ev)


## Buys from the hermit's stock. "" on success (the first purchase completes the event), else why not.
func trade_buy(ev: Dictionary, p: PlayerController, entry: Dictionary) -> String:
	var why := Shop.buy(p.progress, entry)
	if why == "":
		finish_event(ev, p)
	return why


# --- What the kit uses -------------------------------------------------------------------------

func players() -> Array:
	var pool: Array = who if who != null else (get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var out := []
	for p in pool:
		if p is PlayerController and is_instance_valid(p) and not p.is_dead():
			out.append(p)
	return out


func players_near(at: Vector3, radius: float) -> Array:
	var out := []
	for p in players():
		var q: Vector3 = (p as Node3D).global_position
		if Vector2(q.x - at.x, q.z - at.z).length() <= radius:
			out.append(p)
	return out


func nearest_player(at: Vector3) -> PlayerController:
	var best: PlayerController = null
	var best_d := INF
	for p in players():
		var d: float = (p as Node3D).global_position.distance_to(at)
		if d < best_d:
			best = p
			best_d = d
	return best


func affinity_weights() -> Array:
	return Encounter.SETS.get(set_key, {}).get("affinity", Tuning.AFFINITY_WEIGHTS.default)


## Whether `p` is floor with room for a body round it (always, with no map: tests, the gallery).
func open_at(p: Vector3) -> bool:
	if layout == null:
		return true
	for off: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var c := layout.cell_of(p + off)
		if not layout.is_floor(c.x, c.y) or layout.at(c.x, c.y) == TileLayout.SEALED and not sealed_open_at(c):
			return false
	return true


## `p`, drawn in toward the nearest event's middle until it is open floor (an alcove is 15 m across; a wave's
## ring may not be).
func settle(p: Vector3) -> Vector3:
	if open_at(p):
		return p
	var mid := p
	var best := INF
	for room in sealed:   # step 534: what an open sealed room calls up stays in that room
		if room.open and EventStage.flat(room.at, p) < 12.0:
			mid = room.at
			best = 0.0
	for ev in events + ([_building] if not _building.is_empty() else []):
		if EventStage.flat(ev.at, p) < best:
			best = EventStage.flat(ev.at, p)
			mid = ev.at
	if best > 16.0:
		return p
	for k in range(1, 10):
		var q := p.lerp(Vector3(mid.x, p.y, mid.z), k * 0.1)
		if open_at(q):
			return q
	return p


## An enemy of the zone's level at `at` (added here, announced, counted as this event's).
func spawn_enemy(kind: String, variant: Enums.Variant, at: Vector3) -> Enemy:
	if make_enemy.is_valid():
		var made: Enemy = make_enemy.call(kind, variant, at)
		if made:
			event_enemies.append(made)
		return made
	var e := SliceContent.make_enemy(kind)
	e.overload = OverloadLadder.of(self)
	e.setup(kind, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode), variant, rng.randi() | 1, mode,
		Affinity.roll(rng, variant, mode, affinity_weights()))
	add_child(e)
	e.position = settle(at) + Vector3(0, 0.1, 0)
	event_enemies.append(e)
	enemy_spawned.emit(e)
	return e


func spawn_chest(at: Vector3, table: String = "chest") -> Chest:
	var c: Chest
	if make_chest.is_valid():
		c = make_chest.call(at, table)
	else:
		c = Chest.new()
		c.loot_table = table
		c.position = at
		add_child(c)
	chests.append(c)
	chest_spawned.emit(c)
	return c


## A reward number scaled for the mode (DEVENT_REWARD_MULT has one entry per Enums.Mode).
func scaled(n: int) -> int:
	var m: Array = Tuning.DEVENT_REWARD_MULT
	return roundi(n * float(m[clampi(mode, 0, m.size() - 1)]))


## Shards for an event here: by the level of this place's enemies (step 720), and never under the mode's old share.
func shards(n: int) -> int:
	return maxi(scaled(n), EventPay.shards(n, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)))


func say(text: String) -> void:
	message.emit(text)
