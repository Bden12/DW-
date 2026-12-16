class_name PuzzleSave
extends RefCounted
## Solved puzzle pieces stay solved (step 132). A piece with a `save_id` writes "<dungeon>/<id>"
## into `PlayerProgress.puzzles_solved`; the dungeon hands the piece that dictionary as `store` and
## calls `apply_solved()` once everything is built. An empty id never persists (the boss arena's
## valves reset with the fight; rot bulbs regrow, only their wall stays rotted).

static func key(dungeon: StringName, id: StringName) -> String:
	return "%s/%s" % [dungeon, id]


static func is_solved(store: Dictionary, k: String) -> bool:
	return k != "" and store.has(k)


static func mark(store: Dictionary, k: String) -> void:
	if k != "":
		store[k] = true
