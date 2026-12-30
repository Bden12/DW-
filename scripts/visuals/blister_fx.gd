class_name BlisterFx
extends ComboFx
## Step 608: Blister's moment, the round, wet one: three clear bubbles swell on the enemy one after another, each bigger
## than the last, stretch, and the big one bursts and takes the others with it. Its drops land out to 3 m, and each
## raises a small bubble on the floor that pops in turn: pop, then a scatter of little pops running outward. Blight Flare
## bloats the whole body and burns; this stays see-through and never catches fire. A robot sheds a plate. One it killed
## puffs up tight and goes with the big one.

const SWELLS := [0.0, 0.07, 0.15]   # when each bubble starts
const BURST_AT := 0.3
const CORE := Color(0.98, 1.0, 0.8)
const LIME := Color(0.78, 0.9, 0.24)
const MOSS := Color(0.36, 0.46, 0.08)
const DROPS := [Color(0.95, 1.0, 0.62), Color(0.76, 0.88, 0.26), Color(0.5, 0.62, 0.14)]
const METAL := [Color(0.62, 0.64, 0.68), Color(0.42, 0.44, 0.49), Color(0.72, 0.6, 0.35)]

var _plates: FxDebris
var _spots: Array = []   # where each bubble sits: [place, size]


func _start() -> void:
	life = 2.4
	_hold_dead()
	_plates = _more_debris(FxMarks.box(), FxMarks.lit_material(0.3, 0.75, 0.06), FxMarks.box(), FxMarks.lit_material(0.3))
	var right: Vector3 = _view_axes()[0]
	var eye := _to_eye() * (_half.length() * 0.45)
	var size := clampf(_half.length() * 0.42, 0.34, 0.55 if _big else 0.7)   # small on a boss: its tells stay clear
	_spots = [[_mid + eye - right * _half.x * 0.75 - Vector3(0, _half.y * 0.25, 0), size * 0.6],
		[_mid + eye + right * _half.x * 0.8 + Vector3(0, _half.y * 0.15, 0), size * 0.78],
		[_mid + eye + Vector3(0, _half.y * 0.75, 0) - right * _half.x * 0.1, size * 1.2]]
	for i in _spots.size():
		_swell(_spots[i][0], _spots[i][1], SWELLS[i], BURST_AT)
	var model := _model_of(_info)
	if _dead and model != null and _info.get("breaks", false):
		var tw := create_tween()
		tw.tween_property(model, "scale", model.scale * 1.16, BURST_AT).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	at_time(BURST_AT, _burst)


## A clear bubble: a thin skin, a bright rim and one highlight; it grows, wobbles tight, and is gone at `until`.
func _swell(at: Vector3, size: float, from: float, until: float) -> void:
	var skin := FxKit.part(self, FxKit.shell(), FxKit.SOLID, LIME, CORE, at)
	var glint := FxKit.part(self, FxKit.puff(), FxKit.PUFF, Color(1, 1, 1), CORE, at)
	skin.set_instance_shader_parameter(&"alpha", 0.0)
	var refs := [weakref(skin), weakref(glint)]
	var shine := _to_eye() * size * 0.9 + Vector3(0, size * 0.35, 0) - (_view_axes()[0] as Vector3) * size * 0.35
	var born := t
	move(func(_age: float) -> bool:
		var s = refs[0].get_ref()
		var g = refs[1].get_ref()
		if s == null or g == null:
			return false
		var u := clampf((t - born - from) / maxf(until - from, 0.01), 0.0, 1.0)
		var grow := 1.0 - (1.0 - u) * (1.0 - u)
		var wob := 0.07 * sin(u * 16.0) * (1.0 - u)
		s.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob) * maxf(size * grow, 0.01)
		s.set_instance_shader_parameter(&"alpha", 0.0 if u <= 0.0 else 0.24 - 0.12 * u)   # thinner as it stretches
		g.position = at + shine * grow
		g.scale = Vector3.ONE * maxf(size * 0.5 * grow, 0.01)
		g.set_instance_shader_parameter(&"alpha", 0.8 * u)
		if u >= 1.0:
			s.queue_free()
			g.queue_free()
		return u < 1.0)


func _burst() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.09, "trauma": 0.4, "light": Color(0.9, 1.0, 0.5),
		"energy": 2.6, "reach": 6.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.5, 1.3), FxMarks.mark(&"blot"), Color(0.16, 0.19, 0.04, 0.8))
	for spot: Array in _spots:
		_rag(spot[0], float(spot[1]))
	var reach := float(Tuning.REACTIONS[&"blister"].radius)
	_splash(_mid + Vector3(0, _half.y * 0.4, 0), 40, reach)
	# The drops that count: each lands, raises a bubble and pops, the near ones first.
	for i in 11:
		var a := TAU * i / 11.0 + randf_range(-0.2, 0.2)
		var d: float = reach * [0.55, 0.95, 0.75][i % 3]
		var lands: float = BURST_AT + 0.08 + d * 0.085
		at_time(lands, _small.bind(feet + Vector3(cos(a) * d, 0.06, sin(a) * d), randf_range(0.15, 0.24)))
	_reach_line(_radius, CORE, LIME, 0.2, 0.28)
	_shed_plates(_target.get_ref() if _target else null, _info, _mid)
	for hit in _hits:
		at_time(BURST_AT + Vector2(hit.at.x, hit.at.z).length() / 16.0, _spatter.bind(hit))
	if _dead:
		_go_pop(_info, Vector3.ZERO)


## What is left of a bubble as it goes: its rim, flying wide and thin, and short rays of skin.
func _rag(at: Vector3, size: float) -> void:
	var right: Vector3 = _view_axes()[0]
	var up := _to_eye().cross(right).normalized()
	if up.y < 0.0:
		up = -up
	var pts := []
	for i in 41:
		var a := TAU * i / 40.0
		pts.append((right * cos(a) + up * sin(a)) * size * (1.0 + randf_range(-0.03, 0.03) * signf(i % 40)))
	var rim := FxKit.part(self, FxKit.ribbon(pts, 0.05), FxKit.RIBBON, CORE, LIME, at)
	rim.scale = Vector3.ONE * 1.9
	FxKit.life(rim, 0.12, 0.0, 0.14, 0.55, Vector3.ZERO, 0.0, false, false)
	for i in 7:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 7.0
		var out := right * cos(a) + up * sin(a)
		var ray := FxKit.part(self, FxKit.ribbon([at + out * size * 0.9, at + out * size * 1.4, at + out * size * randf_range(1.7, 2.3)], 0.1, 0.8),
			FxKit.RIBBON, CORE, LIME)
		_streak(ray, 0.05, 0.02, 0.12)


## Wet drops: thrown up and out, they land and stay down.
func _splash(at: Vector3, count: int, reach: float) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.045, 0.1)
		var bit := debris.chunk(at, Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 1.9) * reach + Vector3(0, randf_range(1.0, 5.0), 0),
			Vector3(s, s, s), DROPS[i % 3], 0.0, randf_range(0.5, 0.95), 0.35)
		if bit:
			bit.gravity = 17.0
			bit.bounce = 0.0
			bit.streak = 0.08
			bit.spin = 0.0


## A bubble on the floor: up, and gone with a tick.
func _small(at: Vector3, size: float) -> void:
	_swell(at, size, 0.0, 0.16)
	at_time(t + 0.16, _rag.bind(at + Vector3(0, size * 0.5, 0), size * 0.7))


## It lands on another enemy: two bubbles on it, then they go.
func _spatter(hit: Dictionary) -> void:
	var at: Vector3 = hit.at + _to_eye() * 0.5
	var right: Vector3 = _view_axes()[0]
	for i in (2 if hit.splash else 1):
		var spot := at + right * (0.3 if i else -0.25) + Vector3(0, 0.7 + 0.35 * i, 0)
		var size := 0.24 + 0.08 * i
		_swell(spot, size, 0.0, 0.12 + 0.07 * i)
		at_time(t + 0.12 + 0.07 * i, _rag.bind(spot, size))
	_shed_plates(hit.victim.get_ref(), hit.info, hit.at + Vector3(0, 0.8, 0))
	if hit.dead:
		_go_pop(hit.info, hit.at)


## A robot that lost a plate to this drops it: it is pushed off, not blown off.
func _shed_plates(who: Variant, info: Dictionary, at: Vector3) -> void:
	if who == null or not is_instance_valid(who):
		return
	var lost: int = int(info.get("plates", 0)) - RobotRules.plates_left(who as Combatant)
	for i in lost * 4:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var s := randf_range(0.22, 0.4)
		var bit := _plates.chunk(at + out * 0.4, out * randf_range(1.5, 3.0) + Vector3(0, randf_range(2.0, 4.0), 0),
			Vector3(s, 0.06, s * randf_range(0.55, 1.0)), METAL[i % 3], 0.0, randf_range(1.4, 1.8), 0.4)
		if bit:
			bit.flat = true
			bit.bounce = 0.25


## A kill goes with the bubble: its parts hop out low and even, all round, and slap down wet.
func _go_pop(info: Dictionary, feet: Vector3) -> void:
	var before := debris.parts.size()
	var hop := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		var out := Vector3(at.x - core.x, 0, at.z - core.z)
		out = out.normalized() if out.length() > 0.05 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		return out * randf_range(2.4, 3.6) + Vector3(0, randf_range(3.0, 4.2), 0)
	if not _break_apart(info, feet, {"push": hop, "melt": 0.8, "inner": inner_of(Color(0.76, 0.88, 0.3), Color(0.6, 0.75, 0.14))}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 19.0
		bit.bounce = 0.08
	_splash(feet + Vector3(0, 0.9, 0), 14, 1.6)
