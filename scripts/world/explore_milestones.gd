class_name ExploreMilestones
extends RefCounted
## Exploration milestones (step 68): the share of the field's map cells revealed this trip.
## At each threshold you get a small shard + gold reward and a toast; the last also places a
## chest at the portal home. The map is never revealed early: the share only reads what
## `Minimap.reveal_around` has uncovered.

const THRESHOLDS := [0.25, 0.5, 0.75, 1.0]
const SHARDS := [10, 15, 20, 30]
const GOLD := [12, 20, 30, 50]
## Cells count as revealed a hair under the line, so float noise never costs a milestone.
const EPSILON := 0.0005

var reached: Array[bool] = [false, false, false, false]


## Returns the indices newly crossed at this share (each only once per trip).
func update(share: float) -> Array[int]:
	var out: Array[int] = []
	for i in THRESHOLDS.size():
		if not reached[i] and share >= THRESHOLDS[i] - EPSILON:
			reached[i] = true
			out.append(i)
	return out


func reset() -> void:
	reached = [false, false, false, false]


static func percent(i: int) -> int:
	return roundi(THRESHOLDS[i] * 100.0)


static func toast(i: int, shards: int = -1) -> String:
	var s := "Explored %d%% of the field: +%d shards, +%d gold." % [percent(i), shards if shards >= 0 else SHARDS[i], GOLD[i]]
	if i == THRESHOLDS.size() - 1:
		s += " A chest waits at the portal home."
	return s
