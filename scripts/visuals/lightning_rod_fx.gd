class_name LightningRodFx
extends ComboFx
## Step 608: Lightning Rod's moment, the one that happens overhead: a thin rod of light stands up out of the opening in
## the enemy, waits a beat, and the bolt comes to its tip and runs down it. Then the rod throws the charge on, one high
## arch at a time, over everyone's heads to the two nearest. Conduct strikes the body and crawls along the ground; here
## the floor stays empty. One it killed is split down the rod, left half and right half.

const BOLT_AT := 0.22
const LEAPS := [0.08, 0.2]        # after BOLT_AT: one arch, then the other
const FLIGHT := 0.09              # seconds an arch takes to come down
const CORE := Color(0.97, 0.95, 1.0)
const VIOLET := Color(0.6, 0.5, 1.0)
const DUSK := Color(0.3, 0.24, 0.62)
const SPARKS := [Color(0.95, 0.93, 1.0), Color(0.7, 0.62, 1.0), Color(0.46, 0.38, 0.88)]

var _tip := Vector3.ZERO


func _start() -> void:
	life = 2.2
	_hold_dead()
	_tip = Vector3(_mid.x, _mid.y + _half.y + clampf(_half.y * 1.1, 1.0, 1.4), _mid.z)
	# The rod: it stands up fast, then holds until the last arch has left it.
	var foot := _mid + Vector3(0, _half.y * 0.3, 0)
	var rod := FxKit.part(self, FxKit.ribbon([foot, foot.lerp(_tip, 0.5), _tip], 0.2), FxKit.RIBBON, CORE, VIOLET)
	_streak(rod, 0.1, BOLT_AT + 0.16, 0.22)
	# Fine feelers off its tip, reaching for the sky: the charge has found it.
	at_time(0.1, _feel.bind(4, 0.4))
	at_time(0.16, _feel.bind(6, 0.6))
	at_time(BOLT_AT, _bolt)


func _feel(count: int, far: float) -> void:
	for i in count:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / count
		var to := _tip + Vector3(cos(a) * far * 0.6, far * randf_range(0.5, 0.9), sin(a) * far * 0.6)
		var line := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(_tip, to, 4, 0.06), 0.06, 0.4), FxKit.RIBBON, CORE, VIOLET)
		_streak(line, 0.03, 0.02, 0.08)


func _bolt() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.11, "trauma": 0.46, "light": Color(0.76, 0.7, 1.0),
		"energy": 3.4, "reach": 8.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.3, 1.0), FxMarks.mark(&"spokes"), Color(0.06, 0.05, 0.12, 0.85))
	# In from high on one side to the tip, never to the body: the bend at the tip is what says "rod".
	var right: Vector3 = _view_axes()[0]
	var sky := _tip + right * 2.4 + Vector3(0, 5.0, 0)
	var main := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(sky, _tip, 8, 0.34), 0.34), FxKit.RIBBON, CORE, VIOLET)
	_streak(main, 0.025, 0.06, 0.18)
	var down := FxKit.part(self, FxKit.ribbon([_tip, _mid, feet + Vector3(0, 0.1, 0)], 0.26), FxKit.RIBBON, CORE, VIOLET)
	_streak(down, 0.03, 0.05, 0.2)
	_star(_tip, 0.8)
	_star(_mid + _to_eye() * (_half.length() * 0.6), 0.55)
	_sparks(_tip, 20, 4.5)
	_reach_line(_radius, VIOLET, DUSK, 0.14, 0.26)
	if _model_of(_info) != null and not _dead:   # it shows through the body for a blink, thin on a boss
		var mat := _skin_material(Color(0.6, 0.52, 1.0, 0.16 if _big else 0.34), CORE, VIOLET, _mid, 0.35)
		var skins := _skin(_info, mat)
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"fade", clampf(1.0 - age / 0.34, 0.0, 1.0))
			if age >= 0.34:
				_shed(skins)
			return age < 0.34)
	var n := 0
	for hit in _hits:
		if hit.splash:
			at_time(BOLT_AT + LEAPS[mini(n, LEAPS.size() - 1)], _leap.bind(hit, n))
			n += 1
		else:
			at_time(BOLT_AT + 0.1, _graze.bind(hit))
	if _dead:
		_split_open(_info, Vector3.ZERO)


## One high arch from the rod's tip to the top of another enemy, which it strikes from above.
func _leap(hit: Dictionary, n: int) -> void:
	var to: Vector3 = hit.at + Vector3(0, 1.3, 0)
	var lift := clampf(_tip.distance_to(to) * 0.3, 0.7, 1.8)
	var pts := FxKit.arc_points(_tip, to, lift, Vector3.ZERO, 12)
	for i in range(1, pts.size() - 1):
		pts[i] += Vector3(randf_range(-0.13, 0.13), randf_range(-0.13, 0.13), randf_range(-0.13, 0.13))
	var arch := FxKit.part(self, FxKit.ribbon(pts, 0.22 - 0.05 * n), FxKit.RIBBON, CORE, VIOLET)
	_streak(arch, FLIGHT, 0.08, 0.2)
	_star(_tip, 0.45)
	at_time(BOLT_AT + LEAPS[mini(n, LEAPS.size() - 1)] + FLIGHT, _land.bind(hit))


func _land(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	_star(at + Vector3(0, 1.1, 0) + _to_eye() * 0.5, 0.6)
	var down := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(at + Vector3(0, 1.3, 0), at + Vector3(0, 0.1, 0), 4, 0.12), 0.14), FxKit.RIBBON, CORE, VIOLET)
	_streak(down, 0.03, 0.04, 0.14)
	_sparks(at + Vector3(0, 1.0, 0), 9, 3.0)
	if hit.dead:
		_split_open(hit.info, at)


## Only the burst reached this one: a spark on it.
func _graze(hit: Dictionary) -> void:
	_star(hit.at + Vector3(0, 0.9, 0) + _to_eye() * 0.5, 0.35)
	if hit.dead:
		_split_open(hit.info, hit.at)


## A small hard star, long up and down: three crossed needles.
func _star(at: Vector3, size: float) -> void:
	var right: Vector3 = _view_axes()[0]
	for k in 3:
		var a := PI * k / 3.0 + PI * 0.5
		var out := (right * cos(a) + Vector3.UP * sin(a)) * size * (1.25 if k == 0 else 0.7)
		var ray := FxKit.part(self, FxKit.ribbon([at - out, at, at + out], 0.13, 0.95), FxKit.RIBBON, CORE, VIOLET)
		FxKit.life(ray, 0.03, 0.03, 0.14, 0.3)


func _sparks(at: Vector3, count: int, fast: float) -> void:
	for i in count:
		var a := randf() * TAU
		var bit := debris.chunk(at, Vector3(cos(a) * randf_range(0.4, 1.0) * fast, randf_range(-0.5, 0.7) * fast, sin(a) * randf_range(0.4, 1.0) * fast),
			Vector3(0.035, 0.035, 0.06), SPARKS[i % 3], 0.0, randf_range(0.35, 0.8), 0.3)
		if bit:
			bit.streak = 0.3
			bit.spin = 0.0


## A kill: the rod was a wedge. Two halves lean away from it, to the left and the right, and drop.
func _split_open(info: Dictionary, feet: Vector3) -> void:
	var right: Vector3 = _view_axes()[0]
	var back: Vector3 = _view_axes()[2]
	var side := func(at: Vector3, core: Vector3) -> int:
		return 1 if (at - core).dot(right) > 0.0 else 0
	var push := func(_at: Vector3, _core: Vector3, _size: Vector3, group: int) -> Vector3:
		return right * (2.7 if group == 1 else -2.7) + Vector3(0, 2.4, 0)
	var turn := func(group: int) -> Array:
		return [back, -2.6 if group == 1 else 2.6]
	_break_apart(info, feet, {"group": side, "push": push, "turn": turn, "melt": 0.9,
		"inner": inner_of(Color(0.7, 0.62, 1.0), Color(0.6, 0.5, 1.0))})
