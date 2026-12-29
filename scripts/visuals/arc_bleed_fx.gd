class_name ArcBleedFx
extends ComboFx
## Step 569: Arc Bleed's moment, the fast one, in a rhythm you hear: three cuts across the enemy (ta, ta, TAH), then
## a slash leaps to the next enemy, and the next, one beat apart, each a note higher. Rose, not red: red means danger.
## One it killed comes apart in slices on the cut that did it.

const CUTS := [0.06, 0.17, 0.28]
const LEAP_GAP := 0.11         # seconds between two leaps landing
const LEAP_FLIGHT := 0.08
const LEAPS_MAX := 5
const CORE := Color(1.0, 0.93, 0.96)
const EDGE := Color(0.82, 0.2, 0.66)
const DROPS := [Color(0.86, 0.3, 0.68), Color(0.6, 0.14, 0.52), Color(1.0, 0.72, 0.88)]


func _start() -> void:
	life = 2.4
	_hold_dead()
	for i in CUTS.size():
		at_time(CUTS[i], _cut.bind(i))
	# Then it leaps, enemy to enemy: nearest first, one beat apart.
	var from := _mid
	var order := _hits.duplicate()
	order.sort_custom(func(a, b): return a.splash and not b.splash if a.splash != b.splash else a.at.length() < b.at.length())
	for i in order.size():
		var hit: Dictionary = order[i]
		var to: Vector3 = hit.at + Vector3(0, maxf(_half.y * 0.7, 0.7), 0)
		if i >= LEAPS_MAX:
			if hit.dead:
				at_time(CUTS[2] + LEAP_GAP * LEAPS_MAX, _slice.bind(hit.info, hit.at))
			continue
		var lands: float = CUTS[2] + LEAP_GAP * (i + 1)
		at_time(lands - LEAP_FLIGHT, _leap.bind(from, to))
		at_time(lands, _land.bind(hit, to, i))
		from = to


## A crescent from a to b, on the side of the body that faces the camera.
func _stroke(a: Vector3, b: Vector3, bow: Vector3, width: float, grow: float, hold: float, fade: float) -> void:
	for k in 2:
		var s := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(a, b, 0.0, bow * (1.0 - 0.45 * k), 16), width * (1.0 - 0.6 * k), 1.0),
			FxKit.RIBBON, CORE, EDGE if k == 0 else CORE)
		_streak(s, grow, hold, fade)


func _cut(i: int) -> void:
	var axes := _view_axes()
	var right: Vector3 = axes[0]
	var back: Vector3 = axes[2]
	var dir: Vector3 = [(right * 0.75 + Vector3.UP).normalized(), (-right * 0.75 + Vector3.UP).normalized(), right][i]
	var last := i == CUTS.size() - 1
	var reach := maxf(_half.x, _half.y) * (1.55 if last else 1.2) + 0.55
	var centre := _mid + back * (_half.z + 0.25)
	var bow := dir.cross(back).normalized() * reach * 0.34
	_stroke(centre - dir * reach, centre + dir * reach, bow, 0.66 if last else 0.46, 0.035, 0.05 if last else 0.02, 0.2)
	_droplets(centre, dir, 14 if last else 7)
	if not last:
		return
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.08, "trauma": 0.38, "light": Color(1.0, 0.66, 0.86),
		"energy": 2.6, "reach": 6.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.7, 1.5), FxMarks.mark(&"scratches"), Color(0.3, 0.03, 0.24, 0.9))
	# The burst's reach: three curved slashes round it on the ground.
	for k in 3:
		var a := TAU * k / 3.0
		var p0 := Vector3(cos(a), 0, sin(a)) * _radius + Vector3(0, 0.08, 0)
		var p1 := Vector3(cos(a + 1.9), 0, sin(a + 1.9)) * _radius + Vector3(0, 0.08, 0)
		var sweep := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(p0, p1, 0.0, (p0 + p1).normalized() * _radius * 0.3, 14), 0.26, 1.0),
			FxKit.RIBBON, CORE, EDGE)
		_streak(sweep, 0.11, 0.05, 0.28)
	if _dead:
		_slice(_info, Vector3.ZERO)


func _droplets(at: Vector3, along: Vector3, count: int) -> void:
	for i in count:
		var s := randf_range(0.04, 0.09)
		var bit := debris.chunk(at + along * randf_range(-0.6, 0.6),
			along * randf_range(2.0, 7.0) + Vector3(randf_range(-1, 1), randf_range(0.5, 3.0), randf_range(-1, 1)),
			Vector3(s, s, s), DROPS[randi() % 3], 0.0, randf_range(0.35, 0.8), 0.3)
		if bit:
			bit.streak = 0.3
			bit.spin = 0.0


## The slash in flight from one body to the next: a high curve.
func _leap(from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	var side := (to - from).cross(Vector3.UP).normalized() * dist * 0.14
	var arc := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(from, to, 0.7 + dist * 0.12, side, 18), 0.46, 0.75), FxKit.RIBBON, CORE, EDGE)
	_streak(arc, LEAP_FLIGHT, 0.04, 0.2)


## It lands: two cuts crossing on the body, drops, its note.
func _land(hit: Dictionary, at: Vector3, n: int) -> void:
	var axes := _view_axes()
	var right: Vector3 = axes[0]
	var front: Vector3 = axes[2] * 0.6
	var tilt := -1.0 if n % 2 else 1.0
	for k in 2:
		var dir := (right * (0.8 if k == 0 else -0.8) * tilt + Vector3.UP * 0.7).normalized()
		_stroke(at + front - dir * 0.85, at + front + dir * 0.85, dir.cross(axes[2]).normalized() * 0.2, 0.34, 0.03, 0.04, 0.18)
	_droplets(at + front, (right * tilt + Vector3.UP * 0.3).normalized(), 8)
	var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, EDGE, Vector3(hit.at.x, hit.at.y + 0.07, hit.at.z))
	ring.scale = Vector3.ONE * 0.95
	FxKit.life(ring, 0.05, 0.02, 0.2, 0.3, Vector3.ZERO, 0.0, false, false)
	Sfx.play("arc_bleed_leap", to_global(at), -3.5, pow(1.0595, n * 2))
	if hit.dead:
		_slice(hit.info, hit.at)


## A kill comes apart in three slices that slide past each other.
func _slice(info: Dictionary, feet: Vector3) -> void:
	var right: Vector3 = _view_axes()[0]
	var back: Vector3 = _view_axes()[2]
	var model := _model_of(info)
	if model == null:
		return
	var tall := maxf(_half.y * 2.0, 0.9)
	var bands := func(at: Vector3, _core: Vector3) -> int:
		return clampi(int((at.y - feet.y) / tall * 3.0), 0, 2)
	var slide := func(_at: Vector3, _core: Vector3, _size: Vector3, band: int) -> Vector3:
		return right * [-1.4, 2.6, -2.4][band] + Vector3(0, [0.8, 2.2, 4.0][band], 0)
	var turn := func(band: int) -> Array:
		return [back, [1.2, -2.6, 3.4][band]]
	_break_apart(info, feet, {"group": bands, "push": slide, "turn": turn, "melt": 1.1,
		"inner": inner_of(Color(0.9, 0.55, 0.78), Color(0.7, 0.18, 0.55))})
