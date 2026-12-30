class_name ShortOutFx
extends ComboFx
## Step 606: Short Out's moment, the one that goes dark: it stutters twice, pops, and everything on the enemy cuts out
## from the head down: a dim band sinks to its feet, the last sparks drip off it and smoke curls away. The other shock
## reactions end brighter than they began; this one ends darker. One it killed folds up like a puppet let go.

const STUTTERS := [0.0, 0.1]
const POP_AT := 0.2
const SINK := 0.4               # seconds the dark takes to reach the floor
const CORE := Color(1.0, 1.0, 0.84)
const VOLT := Color(0.92, 0.94, 0.4)
const DULL := Color(0.4, 0.4, 0.22)
const SMOKE := Color(0.66, 0.66, 0.63)     # pale: dark smoke is lost on a dark floor
const HAZE := Color(0.4, 0.4, 0.4)
const SOOT := Color(0.14, 0.14, 0.15)
const DRIPS := [Color(1.0, 1.0, 0.72), Color(0.96, 0.9, 0.36), Color(0.8, 0.7, 0.26)]


func _start() -> void:
	life = 2.4
	_hold_dead()
	for i in STUTTERS.size():
		at_time(STUTTERS[i], _stutter.bind(i))
	at_time(POP_AT, _pop)


## A few short arcs that catch across the body and fail; weaker the second time.
func _stutter(i: int) -> void:
	var eye := _to_eye() * (_half.length() * 0.6)
	var right: Vector3 = _view_axes()[0]
	for k in 4 - i:
		var y := _half.y * randf_range(-0.6, 0.8)
		var from := _mid + eye - right * _half.x * randf_range(0.5, 1.0) + Vector3(0, y, 0)
		var to := _mid + eye + right * _half.x * randf_range(0.5, 1.0) + Vector3(0, y + randf_range(-0.4, 0.4), 0)
		var arc := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(from, to, 6, 0.16), 0.1 - 0.03 * i), FxKit.RIBBON, CORE, VOLT)
		_streak(arc, 0.025, 0.02, 0.06)
	_drip(4, _half.y)


func _pop() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.1, "trauma": 0.36, "light": Color(1.0, 0.97, 0.6),
		"energy": 2.6, "reach": 5.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.5, 1.2), FxMarks.mark(&"blot"), Color(0.05, 0.05, 0.06, 0.8))
	# The fuse: one small hard star, at the chest.
	var at := _mid + _to_eye() * (_half.length() * 0.7) + Vector3(0, _half.y * 0.2, 0)
	for k in 4:
		var a := PI * k / 4.0 + 0.3
		var out := ((_view_axes()[0] as Vector3) * cos(a) + Vector3.UP * sin(a)) * (0.75 if k % 2 else 1.1)
		var ray := FxKit.part(self, FxKit.ribbon([at - out, at, at + out], 0.13, 0.95), FxKit.RIBBON, CORE, VOLT)
		FxKit.life(ray, 0.03, 0.02, 0.12, 0.3)
	_go_dark()
	_drip(22, _half.y * 1.4)
	_smoke(_mid, 11, _half.y)
	_reach_line(_radius, VOLT, DULL, 0.14, 0.3)
	for hit in _hits:
		at_time(POP_AT + Vector2(hit.at.x, hit.at.z).length() / 24.0, _trip.bind(hit))
	if _dead:
		_fold(_info, Vector3.ZERO)


## The dark sinks through it from the head down, a dying band of light at its edge. Thin enough on a boss to read it by.
func _go_dark() -> void:
	var top := _mid + Vector3(0, _half.y * 1.1, 0)
	if _model_of(_info) != null and not _dead:
		var mat := _skin_material(Color(0.03, 0.03, 0.05, 0.3 if _big else 0.52), DULL, SOOT, top, 0.6)
		mat.set_shader_parameter(&"creep", 1.0)
		mat.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, mat)
		var far := _half.y * 2.4 + _half.x
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"front", far * clampf(age / SINK, 0.0, 1.0))
			mat.set_shader_parameter(&"fade", clampf((1.0 - age) / 0.35, 0.0, 1.0))   # lit again as the stagger ends
			if age >= 1.0:
				_shed(skins)
			return age < 1.0)
	for i in 2:
		var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, VOLT if i == 0 else DULL, DULL, top)
		var wide := maxf(_half.x, _half.z) * 1.15 + 0.1
		var late := 0.07 * i
		var ref: WeakRef = weakref(ring)
		move(func(age: float) -> bool:
			var g = ref.get_ref()
			if g == null:
				return false
			var u := clampf((age - late) / SINK, 0.0, 1.0)
			g.position = Vector3(top.x, lerpf(top.y, 0.1, u * u), top.z)
			g.scale = Vector3.ONE * wide * (0.8 + 0.3 * u)
			g.set_instance_shader_parameter(&"alpha", (0.75 - 0.3 * i) * (1.0 - u * 0.7))
			if u >= 1.0:
				g.queue_free()
				return false
			return true)


## Sparks with no throw left in them: they fall off it, bounce once and go out.
func _drip(count: int, high: float) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.03, 0.06)
		var bit := debris.chunk(Vector3(_mid.x, 0, _mid.z) + Vector3(cos(a) * _half.x, _mid.y + randf_range(-0.2, 0.5) * high, sin(a) * _half.z),
			Vector3(cos(a) * randf_range(0.2, 1.1), randf_range(-0.5, 0.8), sin(a) * randf_range(0.2, 1.1)), Vector3(s, s, s),
			DRIPS[i % 3], 0.0, randf_range(0.4, 1.0), 0.3)
		if bit:
			bit.streak = 0.12
			bit.spin = 0.0


## Thin smoke that curls as it climbs, out of the shoulders.
func _smoke(at: Vector3, count: int, high: float) -> void:
	for i in count:
		var from := at + Vector3(randf_range(-0.5, 0.5) * _half.x, high * randf_range(0.1, 0.7), randf_range(-0.5, 0.5) * _half.z)
		var born := randf_range(0.05, 0.6)
		var secs := born + randf_range(0.8, 1.2)
		var size := randf_range(0.28, 0.5)
		var curl := randf() * TAU
		_puff(SMOKE, HAZE, secs, func(age: float) -> Array:
			var u := clampf((age - born) / (secs - born), 0.0, 1.0)
			return [from + Vector3(sin(curl + u * 5.0) * 0.28 * u, 1.7 * u, cos(curl + u * 5.0) * 0.28 * u), size * (0.8 + 1.4 * u),
				0.7 * signf(u) * (1.0 - u * u), u * 0.6])


## The burst trips another enemy: a spark, a wisp.
func _trip(hit: Dictionary) -> void:
	var at: Vector3 = hit.at + Vector3(0, 0.8, 0) + _to_eye() * 0.7
	var right: Vector3 = _view_axes()[0]
	var arc := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(at - right * 0.5, at + right * 0.5, 5, 0.18), 0.09), FxKit.RIBBON, CORE, VOLT)
	_streak(arc, 0.03, 0.03, 0.1)
	for k in 2:
		_puff(SMOKE, HAZE, 0.8, func(age: float) -> Array:
			var u := age / 0.8
			return [hit.at + Vector3(0.12 * sin(u * 5.0 + k), 0.9 + 1.1 * u, 0.0), 0.35 + 0.5 * u, 0.65 * (1.0 - u * u), u * 0.6])
	if hit.dead:
		_fold(hit.info, hit.at)


## A kill: whatever held it up is off. It folds straight down, whole parts, no throw at all.
func _fold(info: Dictionary, feet: Vector3) -> void:
	var before := debris.parts.size()
	var drop := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(core.x - at.x, 0, core.z - at.z) * 0.6
	var turn := func(_side: int) -> Array:
		return [Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), randf_range(-1.8, 1.8)]
	if not _break_apart(info, feet, {"cuts": false, "push": drop, "turn": turn, "melt": 0.9, "inner": inner_of(Color(0.16, 0.16, 0.18), Color(0.5, 0.48, 0.2))}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 11.0
		bit.bounce = 0.0
