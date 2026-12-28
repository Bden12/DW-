class_name WagerTide
extends WagerEffect
## Rolling tide (GDD 23): every so often a wave rolls out from the middle. It hurts only feet below its
## crest within its band, so you jump it (the Lunarch's TideRing rule). Its tell is a circle of its own
## colour filling at the middle; the wave's red foot is the edge that hurts.

const COL := Color(0.45, 0.85, 0.95)

var radius := -1.0         # the wave's radius, -1 when none is out
var _t := 0.0
var _tell := false
var _wave: WaveRing
var _hit := false


func period() -> float:
	return maxf(Tuning.WAGER_TIDE_EVERY - Tuning.WAGER_TIDE_RANK * (rank - 1), Tuning.WAGER_TIDE_MIN)


func _begin() -> void:
	_t = period() * 0.5
	_tell = false


func _tick(delta: float) -> void:
	_t -= delta
	if not _tell and _t <= Tuning.WAGER_TIDE_TELL:
		_tell = true
		AttackTelegraph.circle(arena, arena.global_position, 3.0, maxf(_t, 0.1), COL).parry_cue = false   # a hazard: no parry answers it
		Sfx.play("moon_chime", arena.global_position, 0.0, 0.8)
	if _t <= 0.0:
		_t = period()
		_tell = false
		_roll()
	if radius >= 0.0:
		radius += Tuning.WAGER_TIDE_SPEED * delta
		if radius > WagerArena.HALF * 1.42:
			_clear_wave()
		else:
			_wave.pose(radius, 1.0)
			_try_hit()


func _roll() -> void:
	_clear_wave()
	radius = 0.5
	_hit = false
	_wave = WaveRing.make(COL, GroundFx.DANGER, Tuning.WAGER_TIDE_WIDTH * 0.5, Tuning.WAGER_TIDE_HEIGHT)
	_wave.custom_aabb = AABB(Vector3(-24, -1, -24), Vector3(48, 6, 48))
	add_child(_wave)
	_wave.position.y = 0.04
	Sfx.play("moon_tide", arena.global_position, 3.0, 0.9)


func _try_hit() -> void:
	var p := player()
	if _hit or p == null or p.is_jolted() or p.statuses.rooted():   # they cannot jump: it skips them
		return
	if touches(p.global_position - arena.global_position):
		_hit = true
		arena.hurt(p, Tuning.WAGER_TIDE_SHARE, Enums.Element.WATER)


## Is a body with its feet at `rel` (from the middle) in the wave now?
func touches(rel: Vector3) -> bool:
	return radius >= 0.0 and rel.y < Tuning.WAGER_TIDE_HEIGHT \
		and absf(Vector2(rel.x, rel.z).length() - radius) <= Tuning.WAGER_TIDE_WIDTH * 0.5


func _clear_wave() -> void:
	radius = -1.0
	if is_instance_valid(_wave):
		_wave.queue_free()
	_wave = null


func _end() -> void:
	_clear_wave()


func status() -> String:
	return "%d s" % ceili(maxf(_t, 0.0)) if on else ""
