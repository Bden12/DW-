class_name SunderFx
extends ComboFx
## Step 569: Sunder's moment, the heavy one. A great blade falls through the enemy and into the ground: the earth
## splits along the line of the cut, slabs heave up beside it, and armour plates fly off the body, land flat and lie
## there. One it killed is cleft and falls in two.

const CHOP_AT := 0.09
const CORE := Color(1.0, 0.96, 0.85)
const EDGE := Color(1.0, 0.6, 0.16)
const EARTH := [Color(0.42, 0.34, 0.26), Color(0.3, 0.25, 0.2), Color(0.55, 0.47, 0.37)]
const PLATE := [Color(0.62, 0.6, 0.57), Color(0.45, 0.43, 0.42), Color(0.7, 0.55, 0.34)]

var _line := Vector3.RIGHT    # the cut, along the ground
var _side := Vector3.BACK     # across it
var _length := 5.0
var _plates: FxDebris


func _start() -> void:
	life = 2.9
	_hold_dead()
	var axes := _view_axes()
	_line = (axes[0] as Vector3).rotated(Vector3.UP, 0.62)
	_side = _line.cross(Vector3.UP).normalized()
	_length = clampf(_radius * 1.45, 4.5, 7.5)
	_more_debris(FxKit.ice_chunk(), FxMarks.lit_material(0.9), FxKit.spike(), FxMarks.lit_material(0.9))
	_plates = _more_debris(FxMarks.box(), FxMarks.lit_material(0.28, 0.7, 0.07), FxMarks.box(), FxMarks.lit_material(0.3))
	# The cleave comes down: a broad crescent from high on one side into the ground on the other.
	var from := _mid - _line * 1.5 + Vector3(0, _half.y + 2.4, 0)
	var to := Vector3(_mid.x, 0.1, _mid.z) + _line * (_half.x + 0.9)
	for k in 2:
		var bow: Vector3 = _line * (1.1 - 0.5 * k)
		var blade := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(from, to, 0.5 - 0.3 * k, bow, 18), 1.15 - 0.65 * k, 1.0),
			FxKit.RIBBON, CORE, EDGE, _side * (0.05 * k))
		_streak(blade, CHOP_AT * 0.95, 0.07, 0.2)
	at_time(CHOP_AT, _chop)


func _chop() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	var here := to_global(feet)
	ImpactFeel.strike(get_parent(), here, {"pause": 0.14 if _dead else 0.12, "trauma": 0.56, "light": Color(1.0, 0.78, 0.45),
		"energy": 3.2, "reach": 7.0})
	var split := ImpactFeel.mark(get_parent(), here, _length * 0.55, FxMarks.mark(&"fissure"), Color(0.05, 0.035, 0.02, 0.95), 2.7)
	if split:
		split.size = Vector3(_length * 1.15, 1.2, 2.2)
		split.rotation.y = atan2(-_line.z, _line.x)
	# The crack runs out both ways from the blow, its lips lit.
	for sgn: float in [-1.0, 1.0]:
		var pts := [feet + Vector3(0, 0.1, 0)]
		for i in range(1, 9):
			pts.append(feet + _line * sgn * _length * 0.5 * i / 8.0 + _side * randf_range(-0.22, 0.22) + Vector3(0, 0.1, 0))
		var lips := FxKit.part(self, FxKit.ribbon(pts, 0.3, 0.0), FxKit.RIBBON, CORE, EDGE)
		_streak(lips, 0.07, 0.22, 0.45)
	_slabs(feet)
	_rubble(feet)
	_armour(_mid, 10 + int(_info.get("plates", 0)) * 2, 1.0)
	_dust(feet, 10, 1.0)
	_reach()
	for hit in _hits:
		var d: float = Vector2(hit.at.x, hit.at.z).length()
		at_time(CHOP_AT + d / 26.0, _jolt.bind(hit))
		if d > 0.8:   # the split runs on to them
			var to: Vector3 = hit.at + Vector3(0, 0.1, 0)
			var pts := FxKit.bolt_points(feet + Vector3(0, 0.1, 0), to, maxi(int(d * 1.6), 4), 0.18)
			for p in pts.size():
				pts[p].y = lerpf(0.1, to.y, float(p) / (pts.size() - 1))
			var run := FxKit.part(self, FxKit.ribbon(pts, 0.14), FxKit.RIBBON, CORE, EDGE)
			_streak(run, d / 26.0, 0.12, 0.35)
	if _dead:
		_cleave(_info, Vector3.ZERO)


## The ground heaves up along both lips of the split.
func _slabs(feet: Vector3) -> void:
	var rock := _more[0]
	for i in 30:
		var s := randf_range(-0.5, 0.5) * _length
		var sgn := -1.0 if i % 2 else 1.0
		var taper := 1.0 - absf(s) / (_length * 0.55)
		var pos := feet + _line * s + _side * sgn * randf_range(0.14, 0.4)
		var up := (Vector3.UP + _side * sgn * randf_range(0.5, 1.3) + _line * randf_range(-0.3, 0.3)).normalized()
		rock.spike(pos, up, Vector3(randf_range(1.6, 2.8), randf_range(0.3, 0.75) * (0.4 + taper), randf_range(1.6, 2.4)),
			EARTH[randi() % 3], absf(s) / 40.0, randf_range(1.2, 1.8), 0.6)


func _rubble(feet: Vector3) -> void:
	var rock := _more[0]
	for i in 30:
		var s := randf_range(-0.4, 0.4) * _length
		var sgn := -1.0 if i % 2 else 1.0
		var size := randf_range(0.07, 0.2)
		rock.chunk(feet + _line * s + Vector3(0, 0.15, 0),
			_side * sgn * randf_range(1.0, 3.5) + _line * randf_range(-1.0, 1.0) + Vector3(0, randf_range(2.5, 7.0) * (1.0 - absf(s) / _length), 0),
			Vector3(size, size * 0.8, size * 1.2), EARTH[randi() % 3], feet.y, randf_range(0.9, 1.5), 0.5)


## Armour flying off: flat plates that spin, clang down and lie where they land.
func _armour(at: Vector3, count: int, size: float) -> void:
	for i in count:
		var a := TAU * (i + randf_range(-0.35, 0.35)) / count
		var out := Vector3(cos(a), 0, sin(a))
		var s := randf_range(0.26, 0.44) * size
		var bit := _plates.chunk(at + out * 0.3 + Vector3(0, randf_range(-0.2, 0.4), 0),
			out * randf_range(2.6, 5.4) + Vector3(0, randf_range(4.0, 7.5), 0), Vector3(s, 0.055, s * randf_range(0.6, 1.0)),
			PLATE[randi() % 3], 0.0, randf_range(1.6, 2.1), 0.4)
		if bit:
			bit.flat = true
			bit.bounce = 0.3


func _dust(feet: Vector3, count: int, size: float) -> void:
	for i in count:
		var sgn := -1.0 if i % 2 else 1.0
		var start := feet + _line * randf_range(-0.35, 0.35) * _length * size + _side * sgn * 0.3 + Vector3(0, 0.25, 0)
		var drift := _side * sgn * randf_range(0.8, 2.0)
		var wide := randf_range(0.8, 1.4) * size
		_puff(Color(0.66, 0.56, 0.42), Color(0.34, 0.27, 0.19), 0.95, func(age: float) -> Array:
			var u := age / 0.95
			return [start + drift * (1.0 - pow(1.0 - u, 2.0)) + Vector3(0, u * 0.35, 0), wide * (0.5 + u), 0.45, u])


## The burst's reach: an X split to it and a low ring (the shape says how far).
func _reach() -> void:
	for k in 2:
		var dir := _line.rotated(Vector3.UP, PI * 0.25 + PI * 0.5 * k)
		for sgn: float in [-1.0, 1.0]:
			var pts := FxKit.bolt_points(Vector3(0, 0.08, 0), dir * sgn * _radius + Vector3(0, 0.08, 0), 7, 0.16)
			for p in pts.size():
				pts[p].y = 0.08
			var leg := FxKit.part(self, FxKit.ribbon(pts, 0.11), FxKit.RIBBON, CORE, EDGE)
			leg.set_instance_shader_parameter(&"alpha", 0.8)
			_streak(leg, 0.13, 0.08, 0.3)
	var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, Color(0.55, 0.45, 0.35), Vector3(0, 0.06, 0))
	ring.scale = Vector3.ONE * _radius
	ring.set_instance_shader_parameter(&"alpha", 0.6)
	FxKit.life(ring, 0.16, 0.05, 0.35, 0.3, Vector3.ZERO, 0.0, false, false)


## The shock reaches another enemy: rock bursts at its feet.
func _jolt(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	var rock := _more[0]
	for i in 7:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		rock.spike(at + out * 0.5, (Vector3.UP + out).normalized(), Vector3(2.2, randf_range(0.4, 0.75), 2.2), EARTH[randi() % 3],
			0.0, 0.8, 0.5)
	_armour(at + Vector3(0, 0.8, 0), 3, 0.75)
	_dust(at, 3, 0.55)
	if hit.dead:
		_cleave(hit.info, at)


## A kill falls in two, each half tipping away from the cut.
func _cleave(info: Dictionary, feet: Vector3) -> void:
	var across := _side
	var along := _line
	var halves := func(at: Vector3, core: Vector3) -> int:
		return 1 if (at - core).dot(across) > 0.0 else -1
	var apart := func(_at: Vector3, _core: Vector3, _size: Vector3, side: int) -> Vector3:
		return across * side * 2.3 + along * randf_range(-0.3, 0.3) + Vector3(0, 2.4, 0)
	var tip := func(side: int) -> Array:
		return [along, -3.4 * side]
	_break_apart(info, feet, {"group": halves, "push": apart, "turn": tip, "melt": 1.25,
		"inner": inner_of(Color(0.82, 0.62, 0.36), Color(0.75, 0.42, 0.08))})
