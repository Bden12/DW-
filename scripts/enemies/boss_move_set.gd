class_name BossMoveSet
extends RefCounted
## What a boss keeps its running `BossMove`s in (step 299, R4-04). Refuses a second body-moving move while one runs
## (two charges would fight over the boss's position); a stationary move may run alongside it (phase-2 combinations).

var running: Array[BossMove] = []


func can_start(m: BossMove) -> bool:
	if not m.moves_body:
		return true
	return not running.any(func(r: BossMove): return r.moves_body)


## Start `m` on `host`; false (and nothing started) if the set refuses it.
func start(m: BossMove, host: Object, target: Node3D, speed: float = 1.0, own_opening: bool = true) -> bool:
	if not can_start(m):
		return false
	m.start(host, target, speed, own_opening)
	running.append(m)
	return true


func tick(delta: float) -> void:
	for m in running.duplicate():
		m.tick(delta)
	running = running.filter(func(m: BossMove): return not m.is_done())


func committed() -> bool:
	return running.any(func(m: BossMove): return m.committed())


func is_open() -> bool:
	return running.any(func(m: BossMove): return m.is_open())


func cancel_all() -> void:
	for m in running:
		m.cancel()
	running.clear()
