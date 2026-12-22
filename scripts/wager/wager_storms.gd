class_name WagerStorms
extends WagerEffect
## Storm chaser (GDD 23, the owner's): every few seconds a tornado rises at the rim (harmless while it
## grows) and hunts you, slower than you run. Two that touch tear each other apart.

var storms: Array[WaterTornado] = []
var collapsed := 0
var _t := 0.0


func speed() -> float:
	return minf(Tuning.WAGER_STORM_SPEED + Tuning.WAGER_STORM_RANK * (rank - 1), Tuning.WAGER_STORM_SPEED_MAX)


func _begin() -> void:
	_t = Tuning.WAGER_STORM_EVERY


func _tick(delta: float) -> void:
	_sweep()
	_t -= delta
	if _t <= 0.0:
		_t = Tuning.WAGER_STORM_EVERY
		if storms.size() < Tuning.WAGER_STORM_MAX:
			_form()
	_collide()


## Forgets the ones that have blown out.
func _sweep() -> void:
	for i in range(storms.size() - 1, -1, -1):
		if not is_instance_valid(storms[i]) or storms[i].is_queued_for_deletion() or storms[i].is_dismissed():
			storms.remove_at(i)


func _form() -> void:
	var s := WaterTornado.new()
	s.life = Tuning.WAGER_STORM_LIFE
	s.speed = speed()
	s.size = Tuning.WAGER_STORM_SIZE
	s.haze = 0.2   # three at once, one often near the camera: you must see the floor through them
	s.arena_center = arena.global_position
	s.arena_half = WagerArena.HALF
	s.hit = func(inside: Array):
		for p in inside:
			if on and p is PlayerController:
				arena.hurt(p, Tuning.WAGER_STORM_SHARE, Enums.Element.WATER, true)
	add_child(s)
	s.global_position = _birthplace()
	storms.append(s)
	Sfx.play("vent_rattle", s.global_position, 0.0, 0.8)


## The rim, away from you and from the storms already loose, so it never collapses as it is born.
func _birthplace() -> Vector3:
	var best := arena.rim_spot(0.0, 2.0)
	var best_v := -INF
	for _i in 10:
		var spot := arena.rim_spot(arena.rng.randf() * TAU, 2.0)
		var near := spot.distance_to(player().global_position) if player() != null else INF
		for s in storms:
			near = minf(near, spot.distance_to(s.global_position))
		if near > best_v:
			best_v = near
			best = spot
	return best


func _collide() -> void:
	for i in storms.size():
		for j in range(i + 1, storms.size()):
			var a := storms[i]
			var b := storms[j]
			if a.is_up() and b.is_up() and a.global_position.distance_to(b.global_position) < a.reach() + b.reach():
				_collapse(a, b)
				return


func _collapse(a: WaterTornado, b: WaterTornado) -> void:
	var mid := (a.global_position + b.global_position) * 0.5
	a.dismiss()
	b.dismiss()
	collapsed += 1
	WaveRing.pulse(arena, mid, 0.5, 5.0, 0.5, UiStyle.AQUA, 0.6)
	ImpactFx.burst(arena, mid + Vector3(0, 1.2, 0), Vector3.UP, Color(0.7, 0.92, 1.0), 16)
	Sfx.play("lev_crash", mid, -4.0, 1.2)
	if player() != null:
		player().popup_text("Storms collapse!", UiStyle.AQUA)


func _end() -> void:
	for s in storms:
		if is_instance_valid(s):
			s.dismiss()
	storms.clear()


func status() -> String:
	return "%d loose" % storms.size() if on else ""
