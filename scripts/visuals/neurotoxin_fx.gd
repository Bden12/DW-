class_name NeurotoxinFx
extends ComboFx
## Step 606: Neurotoxin's moment, the nervous one: thin green sparks climb the body in uneven jerks, feet to head, and go
## off there as a crown of fine twitching filaments, like nerves firing. Conduct strikes down from the sky; this climbs
## up from inside and stays small, all of it at the head, where what it takes away is. The filaments change three times,
## each fading into the next: a twitch, never a strobe. One it killed jerks once and drops limp.

const JERKS := [0.0, 0.08, 0.12, 0.2]    # uneven on purpose
const FIRE_AT := 0.24
const TWITCHES := [0.0, 0.17, 0.27]      # after FIRE_AT
const CORE := Color(0.94, 1.0, 0.76)
const ACID := Color(0.58, 0.92, 0.24)
const MURK := Color(0.2, 0.42, 0.1)
const FLECKS := [Color(0.86, 1.0, 0.5), Color(0.56, 0.86, 0.22), Color(0.3, 0.5, 0.14)]


func _start() -> void:
	life = 2.0
	_hold_dead()
	if _model_of(_info) != null:
		var feet := Vector3(_mid.x, 0.0, _mid.z)
		var mat := _skin_material(Color(0.0, 0.0, 0.0, 0.0), ACID, MURK, feet, 0.22)
		mat.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, mat)
		var far := _half.y * 2.2 + _half.x
		move(func(age: float) -> bool:
			var got := 0
			for j: float in JERKS:
				got += 1 if age >= j else 0
			mat.set_shader_parameter(&"front", far * got / JERKS.size())
			mat.set_shader_parameter(&"fade", clampf((FIRE_AT + 0.35 - age) / 0.35, 0.0, 1.0))
			if age >= FIRE_AT + 0.35:
				_shed(skins)
			return age < FIRE_AT + 0.35)
	for i in JERKS.size():
		at_time(JERKS[i], _climb.bind(i))
	at_time(FIRE_AT, _fire)


## One jerk: three short crooked sparks, a storey higher than the last ones.
func _climb(i: int) -> void:
	var low := _half.y * 2.0 * i / JERKS.size()
	var high := _half.y * 2.0 * (i + 1.15) / JERKS.size()
	var eye := _to_eye() * (_half.length() * 0.5)
	for k in 3:
		var a := TAU * k / 3.0 + i * 0.9
		var side := Vector3(cos(a) * _half.x, 0, sin(a) * _half.z) * 0.95 + eye
		var turn := Vector3(cos(a + 0.8) * _half.x, 0, sin(a + 0.8) * _half.z) * 0.95 + eye
		var base := Vector3(_mid.x, 0, _mid.z)
		var spark := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(base + side + Vector3(0, low, 0), base + turn + Vector3(0, high, 0), 5, 0.13), 0.075),
			FxKit.RIBBON, CORE, ACID)
		_streak(spark, 0.035, 0.03, 0.12)


func _head() -> Vector3:
	return Vector3(_mid.x, _mid.y + _half.y * 0.85, _mid.z) + _to_eye() * 0.35


func _fire() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.07, "trauma": 0.3, "light": Color(0.74, 1.0, 0.45),
		"energy": 2.2, "reach": 5.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.4, 1.1), FxMarks.mark(&"fern"), Color(0.1, 0.2, 0.03, 0.75))
	var head := _head()
	var size := clampf(_half.length() * 0.8, 0.7, 1.6)
	for w in TWITCHES.size():
		at_time(FIRE_AT + TWITCHES[w], _crown.bind(head, size * (1.0 - 0.14 * w), 11 - 2 * w))
	_flecks(head, 18)
	_reach_line(_radius, CORE, ACID, 0.14, 0.25)
	var n := 0
	for hit in _hits:
		at_time(FIRE_AT + 0.05 + 0.045 * n, _pass_on.bind(head, hit))
		n += 1
	if _dead:
		_drop(_info, Vector3.ZERO, true)


## Fine branching filaments standing out round the head, each with one fork.
func _crown(at: Vector3, size: float, count: int) -> void:
	var axes := _view_axes()
	var right: Vector3 = axes[0]
	var up := _to_eye().cross(right).normalized()
	if up.y < 0.0:
		up = -up
	for i in count:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / count
		var out := right * cos(a) + up * sin(a)
		var tip := at + out * size * randf_range(0.65, 1.15)
		var pts := FxKit.bolt_points(at + out * size * 0.22, tip, 5, 0.1)
		var line := FxKit.part(self, FxKit.ribbon(pts, 0.055, 0.3), FxKit.RIBBON, CORE, ACID)
		_streak(line, 0.03, 0.05, 0.16)
		var bend := out.rotated(_to_eye(), 0.7 if i % 2 else -0.7)
		var fork := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(pts[3], pts[3] + bend * size * 0.32, 3, 0.05), 0.035, 0.3), FxKit.RIBBON, CORE, ACID)
		_streak(fork, 0.04, 0.03, 0.14)


func _flecks(at: Vector3, count: int) -> void:
	for i in count:
		var dir := Vector3(randf() - 0.5, randf() - 0.2, randf() - 0.5).normalized()
		var s := randf_range(0.03, 0.06)
		var bit := debris.chunk(at + dir * 0.25, dir * randf_range(0.8, 3.0), Vector3(s, s, s), FLECKS[i % 3], 0.0, randf_range(0.4, 1.0), 0.4)
		if bit:
			bit.gravity = 1.5
			bit.drag = 2.5
			bit.wander = 2.2


## The burst goes head to head: one thin thread over, and a small crown.
func _pass_on(from: Vector3, hit: Dictionary) -> void:
	var to: Vector3 = hit.at + Vector3(0, 1.15, 0)
	var thread := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(from, to, 9, 0.16), 0.05), FxKit.RIBBON, CORE, ACID)
	_streak(thread, 0.05, 0.03, 0.16)
	_crown(to, 0.5, 6)
	if hit.dead:
		_drop(hit.info, hit.at, false)


## A kill: one jerk upward, every part its own way, then no strength left in any of it.
func _drop(info: Dictionary, feet: Vector3, hard: bool) -> void:
	var before := debris.parts.size()
	var jerk := func(_at: Vector3, _core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(randf_range(-1.3, 1.3), randf_range(2.4, 4.2) if hard else 2.0, randf_range(-1.3, 1.3))
	var turn := func(_side: int) -> Array:
		return [Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), randf_range(3.0, 6.0) * (1.0 if randf() < 0.5 else -1.0)]
	if not _break_apart(info, feet, {"cuts": false, "push": jerk, "turn": turn, "melt": 0.85, "inner": inner_of(Color(0.4, 0.6, 0.16), Color(0.4, 0.65, 0.12))}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 24.0
		bit.bounce = 0.0
