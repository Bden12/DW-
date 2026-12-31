class_name RoomClock
extends RefCounted
## When a boss's room does its next thing by itself (step 679; GDD 18 "The boss arena standard"). An opening brings it forward, so it lands inside it;
## `pace` stretches only the rest (Tuning.BOSS_TOPPLE_PACE in a topple), never a warning. After each one the boss sets `left` to the next rest.

const MOST_RED := 2

var left := 0.0
var _was_open := false


func _init(first := 0.0) -> void:
	left = first


## True when it is time. `held`: not now; it comes as soon as it may.
func due(delta: float, open: bool, pace := 1.0, held := false) -> bool:
	if open and not _was_open:
		left = 0.0
	_was_open = open
	left = maxf(left - delta * pace, 0.0)
	return left <= 0.0 and not held


func restart(first: float) -> void:
	left = first
	_was_open = false


## The red marks over `p` now, or within `reach` m of it.
static func reds_on(boss: Enemy, p: Node3D, reach := 0.4) -> int:
	if boss.get_parent() == null or not is_instance_valid(p):
		return 0
	return boss.get_parent().get_children().filter(func(c): return c is AttackTelegraph and not c.is_queued_for_deletion() and c.is_danger() \
		and AttackTelegraph.inside(c.outline(), p.global_position, reach)).size()


## Room for one more red mark on every player.
static func has_room(boss: Enemy, most := MOST_RED) -> bool:
	return boss.is_inside_tree() and boss.get_tree().get_nodes_in_group("players").all(func(p): return reds_on(boss, p) < most)
