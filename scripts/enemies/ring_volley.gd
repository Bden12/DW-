class_name RingVolley
extends BossMove
## Low rings of sound running out over the floor (step 427, PLAN-knellborn): `count` of them, `gap` s apart. Feet higher than
## Tuning.RK_TIDE_HEIGHT are clear, so each is one jump. The Knell's tolls send them, a bell roll's wall strikes, and a wrong
## bell in the Belfry's Peal. Each ring hurts a player once. No opening of its own.

const WAVE_COL := Color(0.95, 0.8, 0.45)

var count := 1
var gap := Tuning.KB_RING_GAP
var reach := Tuning.KB_RING_REACH
var run_speed := Tuning.KB_RING_SPEED
var col := WAVE_COL
## Where they start; the host's own spot if never set.
var centre := Vector3.INF
var sound := "bell_toll"
var strokes := 0      # WaveRing.set_strokes: a struck hall bell's (step 668)
var _waves: Array = []
var _struck: Array[Dictionary] = []


func _init(p_count: int = 1, p_element: Enums.Element = Enums.Element.NEUTRAL, p_tell: float = Tuning.KB_RING_TELL) -> void:
	id = "ring_volley"
	count = p_count
	element = p_element
	tell_time = p_tell
	blow = Tuning.KB_RING_BLOW


func _aim() -> void:
	if centre == Vector3.INF:
		centre = host.move_origin()
	centre.y = 0.0
	active_time = reach / run_speed + gap * (count - 1)
	_struck.clear()
	for i in count:
		_struck.append({})


func _active_len() -> float:
	return active_time


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.KB_RING_MARK, tell_time))


func _contact() -> void:
	if not _in_tree():
		return
	Sfx.play(sound, centre + Vector3(0, 1.5, 0), 2.0)
	for i in count:
		var w := WaveRing.make(col, GroundFx.DANGER, Tuning.RK_TIDE_WIDTH * 0.5, Tuning.RK_TIDE_HEIGHT)
		w.set_strokes(strokes)
		host.move_parent().add_child(w)
		w.global_position = Vector3(centre.x, 0.04, centre.z)
		_waves.append(w)
		_decal(w)


## Ring `i`'s radius now (-1 before it has left).
func radius_of(i: int) -> float:
	return (_t - gap * i) * run_speed if beat == Beat.ACTIVE and _t >= gap * i else -1.0


func _tick_active(_k: float) -> void:
	for i in _waves.size():
		if is_instance_valid(_waves[i]):
			var r := radius_of(i)
			_waves[i].pose(maxf(r, 0.0), 1.0 if r > 0.0 and r < reach else 0.0)


func _ring_hits(i: int, point: Vector3, margin: float) -> bool:
	var r := radius_of(i)
	if r <= 0.0 or r > reach or point.y - centre.y >= Tuning.RK_TIDE_HEIGHT:
		return false
	return absf(Vector2(point.x - centre.x, point.z - centre.z).length() - r) <= Tuning.RK_TIDE_WIDTH * 0.5 + margin


func hits(point: Vector3, margin: float = 0.0) -> bool:
	for i in count:
		if _ring_hits(i, point, margin):
			return true
	return false


func _hit_pass() -> void:
	for i in count:
		for p in host.move_players():
			var key: int = p.get_instance_id()
			if _struck[i].has(key) or not _ring_hits(i, p.global_position, minf(p.telegraph_margin(), 0.2)):
				continue
			_struck[i][key] = true
			hit_any = true
			hit_count += 1
			host.move_deal(p, blow, element, false)
