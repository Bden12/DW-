class_name Records
extends RefCounted
## Dungeon records on show (GDD 21 §7, G4): the best clear time as a rank, for the camp plaque
## and the gate's waystone. Ranks are by time on the best mode cleared; a harder mode earns
## slack (each mode step judges against times 25% longer).

## Dungeon id -> seconds to beat for S, A, B, C (slower is D).
const TIMES := {
	&"drowned_spire": [420.0, 600.0, 840.0, 1200.0],
	&"blightroot_hollow": [600.0, 840.0, 1140.0, 1560.0],   # step 157, provisional (row 139 tunes)
	&"crucible": [720.0, 1020.0, 1380.0, 1860.0],           # step 258, provisional (R3-19 tunes)
	&"orrery_citadel": [1500.0, 2040.0, 2700.0, 3600.0],    # step 340 (R4-24), provisional: a ~30 min dungeon (R4-27 tunes)
	&"wether_barrow": [660.0, 900.0, 1200.0, 1620.0],        # step 434, provisional, as the Belfry's
	&"strike_floor": [720.0, 960.0, 1260.0, 1680.0],         # step 438, provisional
	&"nadir": [720.0, 960.0, 1260.0, 1680.0],                # step 445, provisional
	&"sunken_belfry": [600.0, 840.0, 1140.0, 1560.0],        # step 427, provisional; Hard's slack is on top, and it is never played below Hard
}
const LETTERS := ["S", "A", "B", "C"]
const MODE_SLACK := 1.25


## --- The Compendium's "met" lists (step 107) -------------------------------------------------------

## True once `kind` has been seen or fought (or killed, for older saves).
static func met(p: PlayerProgress, kind: String) -> bool:
	return p != null and (p.met_kinds.has(kind) or int(p.kills.get(Goals.kill_key(kind), 0)) > 0)


## True once the player has killed `kind` (a boss's phases are spoiled only after this).
static func beaten(p: PlayerProgress, kind: String) -> bool:
	return p != null and int(p.kills.get(Goals.kill_key(kind), 0)) > 0


## Marks a kind met. Returns true when it is new.
static func mark_met(p: PlayerProgress, kind: String) -> bool:
	if p == null or p.met_kinds.has(kind):
		return false
	p.met_kinds[kind] = true
	return true


## The codex id of Region 3's lasers (one entry, beside the FloorHazard kinds).
const LASER_MET := 100


static func mark_hazard(p: PlayerProgress, hazard_kind: int) -> bool:
	if p == null or p.met_hazards.has(hazard_kind):
		return false
	p.met_hazards[hazard_kind] = true
	return true


## Marks every enemy and hazard within `radius` of `at` as met. Called a couple of times a second.
static func scan(p: PlayerProgress, tree: SceneTree, at: Vector3, radius: float = 14.0) -> void:
	for n in tree.get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead() and e.global_position.distance_to(at) <= radius:
			mark_met(p, e.kind)
	for n in tree.get_nodes_in_group("hazards"):
		var h := n as FloorHazard
		if h != null and h.global_position.distance_to(at) <= radius * 0.7:
			mark_hazard(p, int(h.kind))
		var l := n as LaserHazard
		if l != null and l.global_position.distance_to(at) <= radius * 0.7:
			mark_hazard(p, LASER_MET)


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
