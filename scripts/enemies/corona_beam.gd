class_name CoronaBeam
extends BossMove
## The Solarch's Corona Beam (step 329, plan row R4-16; PLAN-region4 "The Royals"), built on the kit so the Zenith Sovereign can
## borrow it: the mane flares for Tuning.RK_CORONA_TELL (the beam's first and last lines lie red on the floor, reflections
## included), then a beam at the mouth sweeps Tuning.RK_CORONA_ARC degrees in RK_CORONA_SWEEP s. Each tick it is traced with the
## Sunlens' own `SunLens.trace` off `mirrors` (set before `start`), so where the court's mirrors point decides where it is safe;
## walls and pillars stop it. With `mirrors` empty it is a plain beam (the borrowed form). Fire; the mane dims and it pants
## after it (the opening: the kit proposes Tuning.RK_CORONA_PANT whether or not it hit).

const HALF_W := 0.55
const MOUTH := 1.6
const BEAM_Y := 1.0

var mirrors: Array = []
var spin := 1.0
var angle0 := 0.0
var angle := 0.0
var path := PackedVector3Array()
var origin := Vector3.ZERO
var arc := deg_to_rad(Tuning.RK_CORONA_ARC)
var _live: LightBeam
var _spark := 0


func _init() -> void:
	id = "corona_beam"
	element = Enums.Element.FIRE
	tell_time = Tuning.RK_CORONA_TELL
	active_time = Tuning.RK_CORONA_SWEEP
	blow = Tuning.RK_CORONA_BLOW


## The traced polyline of a beam leaving the mouth along `ang` (radians; 0 = +X, a quarter turn = +Z).
func path_at(ang: float) -> PackedVector3Array:
	var d := Vector3(cos(ang), 0.0, sin(ang))
	var world: World3D = null
	if _in_tree():
		world = host.move_parent().get_world_3d()
	var o := Vector3(origin.x, BEAM_Y, origin.z) + d * MOUTH
	return SunLens.trace(world, o, d, mirrors, [], [], 40.0).points


func _aim() -> void:
	origin = Vector3(host.move_origin().x, 0.0, host.move_origin().z)
	var ta := 0.0
	if is_instance_valid(target):
		var to := Vector3(target.global_position.x - origin.x, 0.0, target.global_position.z - origin.z)
		ta = atan2(to.z, to.x)
	angle0 = ta - spin * arc * 0.6   # it starts off to one side and crosses you: you see it come
	angle = angle0


func _draw_tell() -> void:
	if not _in_tree():
		return
	for a in [angle0, angle0 + spin * arc]:
		var pts := path_at(a)
		for i in pts.size() - 1:
			var seg := pts[i + 1] - pts[i]
			seg.y = 0.0
			if seg.length() > 0.2:
				_decal(AttackTelegraph.line(host.move_parent(), pts[i], seg.normalized(), seg.length(),
					HALF_W * 2.0, tell_time + _active_len()))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("sun_flare_warn", origin, 2.0, 0.7)


func _contact() -> void:
	if _in_tree():
		Sfx.play("sun_beam", origin, 3.0, 0.7)


func _tick_active(k: float) -> void:
	angle = angle0 + spin * arc * k
	path = path_at(angle)
	if _in_tree():
		_show(path)


## The live beam, on the very line that hits (LightBeam, step 386: it was a row of plain boxes).
func _show(pts: PackedVector3Array) -> void:
	if not is_instance_valid(_live):
		_live = LightBeam.make(Color(1.0, 0.72, 0.3), 0.16, HALF_W)
		host.move_parent().add_child(_live)
		_decal(_live)
	_live.set_path(pts, 0.5 + 0.5 * sin(_t * 22.0))
	_spark -= 1
	if _spark <= 0 and pts.size() >= 2:   # where it bites the wall
		_spark = 8
		ImpactFx.burst(host.move_parent(), pts[pts.size() - 1], Vector3.UP, Color(1.0, 0.75, 0.35), 4)


## The same polyline the live beam draws, as a band `HALF_W` each side.
func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE or path.size() < 2:
		return false
	var p := Vector2(point.x, point.z)
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		if a.distance_to(b) < 0.05:
			continue
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) <= HALF_W + margin:
			return true
	return false


func _proposed_opening() -> float:
	return Tuning.RK_CORONA_PANT
