class_name GateReturn
extends RefCounted
## The Gate Disk's return point (D1): where you used the disk, and the run you left there.
## In a session the field and dungeon nodes are parked out of the tree and come back as they
## were. A save keeps only this record (region, spot, run clock, keys, checkpoint), so after
## a quit the region is rebuilt fresh and the run state is laid back on it.
## The record lives on PlayerProgress.gate_return; an empty dictionary means no return point.


static func make(p_region: StringName, at: Vector3, run: DungeonRun) -> Dictionary:
	var d := {"region": String(p_region), "pos": [at.x, at.y, at.z]}
	if run != null:
		d["run"] = {
			"state": int(run.state),
			"elapsed": run.elapsed,
			"keys": run.keys.keys().map(func(k): return String(k)),
			"checkpoint": String(run.checkpoint),
			"overload": run.overload,   # step 400: a rebuilt run comes back on its level
			"dungeon": String(run.dungeon_id),
		}
	return d


static func valid(d: Dictionary) -> bool:
	var pos = d.get("pos", [])
	return d.has("region") and pos is Array and pos.size() == 3


static func position(d: Dictionary) -> Vector3:
	var p: Array = d.get("pos", [0, 0, 0])
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


static func region(d: Dictionary) -> StringName:
	return StringName(d.get("region", ""))


## Lays a saved run back on a freshly built dungeon.
static func apply_run(d: Dictionary, run: DungeonRun) -> void:
	var r: Dictionary = d.get("run", {})
	if r.is_empty() or run == null:
		return
	if int(r.get("state", 0)) == DungeonRun.State.RUNNING:
		run.state = DungeonRun.State.RUNNING
		run.elapsed = float(r.get("elapsed", 0.0))
	for k in r.get("keys", []):
		run.add_key(StringName(k))
	run.checkpoint = StringName(r.get("checkpoint", "camp"))


## Cleans a record read from a save: anything malformed counts as none.
static func sanitize(d) -> Dictionary:
	if typeof(d) != TYPE_DICTIONARY or not valid(d):
		return {}
	return d
