class_name TideRing
extends BossMove
## The Lunarch's Tide Ring (R4-18, kit move): a ring that fills across the floor from the boss for Tuning.RK_TIDE_TELL,
## then a low wave runs out along it. It hurts only feet below Tuning.RK_TIDE_HEIGHT within the band, so you jump it
## (and in low gravity a jump floats clear longer). The move proposes the Lunarch's opening (wings folded, sunk);
## Water, and Water when the Sovereign borrows it. Two can run at once (phase 3).

const WAVE_COL := Color(0.45, 0.85, 0.95)

var centre := Vector3.ZERO
var radius := 0.0
var _wave: WaveRing        # the wave itself, exactly the band and the height that hit (step 386: it was never drawn)


func _init() -> void:
	id = "tide_ring"
	element = Enums.Element.WATER
	tell_time = Tuning.RK_TIDE_TELL
	active_time = Tuning.RK_TIDE_REACH / Tuning.RK_TIDE_SPEED
	blow = Tuning.RK_TIDE_BLOW


func _aim() -> void:
	centre = host.move_origin()
	radius = 0.0


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.RK_TIDE_REACH, tell_time, WAVE_COL))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("moon_chime", centre, 0.0, 0.8)


func _contact() -> void:
	if _in_tree():
		Sfx.play("moon_tide", centre, 3.0, 0.9)
		_wave = WaveRing.make(WAVE_COL, GroundFx.DANGER, Tuning.RK_TIDE_WIDTH * 0.5, Tuning.RK_TIDE_HEIGHT)
		host.move_parent().add_child(_wave)
		_wave.global_position = Vector3(centre.x, 0.04, centre.z)
		_decal(_wave)


func _tick_active(k: float) -> void:
	radius = Tuning.RK_TIDE_REACH * k
	if is_instance_valid(_wave):
		_wave.pose(radius, 1.0)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE:
		return false
	if point.y - centre.y >= Tuning.RK_TIDE_HEIGHT:
		return false
	var d := Vector2(point.x - centre.x, point.z - centre.z).length()
	return absf(d - radius) <= Tuning.RK_TIDE_WIDTH * 0.5 + margin


func _proposed_opening() -> float:
	return Tuning.RK_TIDE_OPEN
