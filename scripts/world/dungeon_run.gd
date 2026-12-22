class_name DungeonRun
extends RefCounted
## One trip through a dungeon (GDD 09): the run timer, keys found, the checkpoint, and the
## record written on a clear. The timer starts at the entrance and stops while menus pause
## the game (the scene simply doesn't tick it then).

enum State { WAITING, RUNNING, CLEARED, ABANDONED }

var dungeon_id: StringName
var mode: Enums.Mode = Enums.Mode.NORMAL
## The run's Distortion (GDD 22), or null on a normal run.
var distortion: Distortion
## The run's Overload level (step 400), 0 without one.
var overload := 0
var state: State = State.WAITING
var elapsed: float = 0.0
var keys: Dictionary = {}
## Where a knock-out sends you: &"camp" until a shrine is touched.
var checkpoint: StringName = &"camp"


func _init(id: StringName = &"", p_mode: Enums.Mode = Enums.Mode.NORMAL) -> void:
	dungeon_id = id
	mode = p_mode


func start() -> bool:
	if state != State.WAITING:
		return false
	state = State.RUNNING
	return true


func tick(delta: float) -> void:
	if state == State.RUNNING:
		elapsed += delta


func add_key(id: StringName) -> void:
	keys[id] = true


func has_key(id: StringName) -> bool:
	return keys.has(id)


func set_checkpoint(id: StringName) -> void:
	if state == State.RUNNING:
		checkpoint = id


## Where a knock-out sends you, as a checkpoint id, or &"camp". Dying in the boss arena before
## touching the shrine beside it still sends you to the last shrine before the boss door.
func ko_checkpoint(in_boss_arena: bool) -> StringName:
	if state != State.RUNNING:
		return &"camp"
	if checkpoint == &"camp" and in_boss_arena:
		return &"shrine2"
	return checkpoint


## Finishes the run and writes the record. Returns
## {"time": float, "first_clear": bool, "new_best": bool, "previous_best": float}
func finish(progress: PlayerProgress) -> Dictionary:
	if state != State.RUNNING:
		return {}
	state = State.CLEARED
	var had: bool = progress.dungeon_records.has(dungeon_id)
	var prev: float = progress.dungeon_records[dungeon_id].best_time if had else INF
	progress.record_clear(dungeon_id, elapsed, mode)
	return {"time": elapsed, "first_clear": not had, "new_best": elapsed < prev, "previous_best": prev}


func abandon() -> void:
	if state == State.RUNNING:
		state = State.ABANDONED


static func is_first_clear(progress: PlayerProgress, id: StringName) -> bool:
	return not progress.dungeon_records.has(id)


static func format_time(seconds: float) -> String:
	if seconds == INF:
		return "--:--.-"
	var m := floori(seconds / 60.0)
	var s := fmod(seconds, 60.0)
	return "%02d:%04.1f" % [m, s]
