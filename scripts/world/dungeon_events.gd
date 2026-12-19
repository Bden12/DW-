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
signal event_reward(shards: int, gold: int, at: Vector3)
## The Mycel hermit was used: the scene opens his shop (`ev.shop`) and calls `trade_buy`.
signal shop_requested(ev: Dictionary, player: PlayerController)
signal enemy_spawned(enemy: Enemy)
signal chest_spawned(chest: Chest)
signal message(text: String)

var layout: TileLayout
var rng := RandomNumberGenerator.new()
var mode: Enums.Mode = Enums.Mode.NORMAL
var zone_min := 1
var zone_max := 15
## Which Encounter.SETS entry the fight waves draw from.
var set_key := "gloamfen"
## Set before build to choose the events instead of rolling (tests, the gallery, the bot): one kind
## per event spot in reading order, "" for none. Taken literally, backtrack spots included.
var forced_events: Array = []
## Event spots the route doubles back through: never rolled, so clear times stay comparable.
var backtrack_cells: Array[Vector2i] = []
var per_run := Tuning.DEVENT_PER_RUN
var events: Array[Dictionary] = []
var event_enemies: Array[Enemy] = []
var chests: Array[Chest] = []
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
		DungeonEventKit.set_up(self, ev)
		events.append(ev)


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
	return Encounter.recipe_set(set_key).get("affinity", Tuning.AFFINITY_WEIGHTS.default)


## An enemy of the zone's level at `at` (added here, announced, counted as this event's).
func spawn_enemy(kind: String, variant: Enums.Variant, at: Vector3) -> Enemy:
	if make_enemy.is_valid():
		var made: Enemy = make_enemy.call(kind, variant, at)
		if made:
			event_enemies.append(made)
		return made
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, Difficulty.enemy_level(zone_min, zone_max, 1, mode), variant, rng.randi() | 1, mode,
		Affinity.roll(rng, variant, mode, affinity_weights()))
	add_child(e)
	e.position = at + Vector3(0, 0.1, 0)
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


func say(text: String) -> void:
	message.emit(text)
