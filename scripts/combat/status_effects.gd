class_name StatusEffects
extends RefCounted
## Damage-over-time statuses on one combatant (GDD 03). Ticks once per second.

var active: Dictionary = {}   # Enums.Status -> {"dps": float, "time_left": float}
var _tick: float = 0.0


## Applies a DoT based on the hit that caused it. Re-applying refreshes the
## duration and keeps the stronger damage.
func apply_from_hit(kind: Enums.Status, hit_damage: float) -> void:
	if not Tuning.STATUS_DOT.has(kind):
		return
	var cfg: Dictionary = Tuning.STATUS_DOT[kind]
	var dps: float = hit_damage * cfg.share
	var cur: Dictionary = active.get(kind, {"dps": 0.0, "time_left": 0.0})
	active[kind] = {"dps": maxf(cur.dps, dps), "time_left": cfg.duration}


func has(kind: Enums.Status) -> bool:
	return active.has(kind)


## Advances time. Returns damage to deal this frame (non-zero once per second).
func tick(delta: float) -> float:
	if active.is_empty():
		_tick = 0.0
		return 0.0
	_tick += delta
	if _tick < 1.0:
		return 0.0
	_tick -= 1.0
	var dmg := 0.0
	for k in active.keys():
		var e: Dictionary = active[k]
		dmg += e.dps
		e.time_left -= 1.0
		if e.time_left <= 0.001:
			active.erase(k)
	return dmg
