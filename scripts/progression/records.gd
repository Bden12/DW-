class_name Records
extends RefCounted
## Dungeon records on show (GDD 21 §7, G4): the best clear time as a rank, for the camp plaque
## and the gate's waystone. Ranks are by time on the best mode cleared; a harder mode earns
## slack (each mode step judges against times 25% longer).

## Dungeon id -> seconds to beat for S, A, B, C (slower is D).
const TIMES := {
	&"drowned_spire": [420.0, 600.0, 840.0, 1200.0],
}
const LETTERS := ["S", "A", "B", "C"]
const MODE_SLACK := 1.25


static func rank(dungeon_id: StringName, seconds: float, mode: int = 0) -> String:
	if not is_finite(seconds) or not TIMES.has(dungeon_id):
		return "-"
	var slack := 1.0 if mode <= 0 else pow(MODE_SLACK, mode)
	var t: Array = TIMES[dungeon_id]
	for i in t.size():
		if seconds <= float(t[i]) * slack:
			return LETTERS[i]
	return "D"


## "Best 08:12.3  ·  Rank A  ·  Hard", or "Not cleared yet".
static func line(p: PlayerProgress, dungeon_id: StringName) -> String:
	if p == null or not p.dungeon_records.has(dungeon_id):
		return "Not cleared yet"
	var r: Dictionary = p.dungeon_records[dungeon_id]
	var t: float = r.best_time
	var out := "Best %s  ·  Rank %s" % [DungeonRun.format_time(t), rank(dungeon_id, t, int(r.best_mode))]
	if int(r.best_mode) > 0:
		out += "  ·  " + Enums.MODE_NAMES[int(r.best_mode)]
	return out
