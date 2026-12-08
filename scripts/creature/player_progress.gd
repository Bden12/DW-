class_name PlayerProgress
extends RefCounted
## Everything one player has earned. Keyed by player_id so co-op can hold several.

var player_id: int = 0
var form_id: StringName = &""
var level: int = 1
var xp: int = 0
var tech := TechProgress.new()
var bought_stats: StatBlock = StatBlock.new()     # Shardkeeper purchases (+1s)
var stat_buys: Dictionary = {}                   # Enums.Stat -> times bought
var shards_carried: int = 0
var shards_banked: int = 0
var gold: int = 0
var quests_done: Dictionary = {}                 # quest id -> true
var kills: Dictionary = {}                       # counter id -> int
var items_held: Dictionary = {}                  # item id -> count
var inventory := Inventory.new()
var equipment := Equipment.new()
## dungeon id -> {"best_time": float seconds, "best_mode": int}
var dungeon_records: Dictionary = {}
## Forms permanently closed because a sibling branch was chosen.
var locked_forms: Dictionary = {}


func record_clear(dungeon_id: StringName, seconds: float, mode: Enums.Mode) -> void:
	var rec: Dictionary = dungeon_records.get(dungeon_id, {"best_time": INF, "best_mode": -1})
	rec.best_time = minf(rec.best_time, seconds)
	rec.best_mode = maxi(rec.best_mode, mode)
	dungeon_records[dungeon_id] = rec


func add_kill(counter: StringName, n: int = 1) -> void:
	kills[counter] = kills.get(counter, 0) + n
