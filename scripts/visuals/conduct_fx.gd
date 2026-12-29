class_name ConductFx
extends ComboFx
## Step 569: Conduct's moment. A thread drops from the sky, then the strike: one heavy bolt from above into the body
## and a branching scorch where it went in. Then the current crawls along the ground, jagged, from that enemy to each
## one it reaches, and climbs it on arrival (a zap each, climbing in pitch). One it killed stands charred for a beat and
## crumbles to ash.

const STRIKE_AT := 0.08
const CRAWL := 17.0          # m/s along the ground
const HELD := 0.2            # seconds a charred kill stands
const CORE := Color(1.0, 1.0, 0.92)
const EDGE := Color(1.0, 0.82, 0.12)
const ASH := [Color(0.07, 0.06, 0.055), Color(0.16, 0.14, 0.12), Color(0.3, 0.27, 0.22)]

static var _char: StandardMaterial3D

var _sky := Vector3.ZERO


func _start() -> void:
	life = 2.4
	_hold_dead()
	_sky = _mid + Vector3(randf_range(-0.9, 0.9), 9.0, randf_range(-0.6, 0.3))
	# Build-up: a thin leader feels its way down and a ring closes on the feet.
	var leader := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(_sky, _mid + Vector3(0, _half.y, 0), 12, 0.3), 0.06), FxKit.RIBBON, CORE, EDGE)
	_streak(leader, STRIKE_AT * 0.95, 0.0, 0.05)
	var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, EDGE, Vector3(0, 0.08, 0))
	ring.scale = Vector3.ONE * maxf(_half.x, 0.6)
	FxKit.life(ring, STRIKE_AT, 0.0, 0.06, 3.0, Vector3.ZERO, 0.0, false, false)
	at_time(STRIKE_AT, _strike)


func _strike() -> void:
	var feet := Vector3(_mid.x, 0.05, _mid.z)
	_bolt(0.62, 0.07)
	at_time(STRIKE_AT + 0.09, _bolt.bind(0.34, 0.03))   # it flickers back once, thinner
	var flash := FxKit.part(self, FxKit.puff(), FxKit.PUFF, CORE, EDGE, _mid)
	flash.scale = Vector3.ONE * (_half.y * 2.0 + 1.4)
	FxKit.life(flash, 0.02, 0.02, 0.12, 0.4)
	# Where it earths: jagged spurs along the ground and a spray of sparks.
	for i in 7:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 7.0
		var tip := feet + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 2.0)
		var spur := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(feet, tip, 5, 0.22), 0.15), FxKit.RIBBON, CORE, EDGE)
		_streak(spur, 0.04, 0.06, 0.22)
	_sparks(_mid, 22, 3.0, 8.0)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.1, "trauma": 0.42, "light": Color(1.0, 0.93, 0.55),
		"energy": 3.6, "reach": 8.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 2.0, 2.0), FxMarks.mark(&"fern"), Color(0.09, 0.07, 0.02, 0.92))
	# The burst's reach: a crackling ring (the shape says how far, never the colour alone).
	var reach := FxKit.part(self, FxKit.ribbon(_rough_ring(_radius, 0.045), 0.08), FxKit.RIBBON, CORE, EDGE)
	reach.set_instance_shader_parameter(&"alpha", 0.75)
	_streak(reach, 0.14, 0.02, 0.3)
	var n := 0
	for hit in _hits:
		_crawl(hit, n)
		n += 1
	if _dead:
		_scorch(_info, Vector3.ZERO)


## One bolt from the sky into the body and on into the ground, with two forks off it.
func _bolt(width: float, hold: float) -> void:
	var pts := FxKit.bolt_points(_sky, _mid, 9, 0.55)
	pts.append_array(FxKit.bolt_points(_mid, Vector3(_mid.x, 0.02, _mid.z), 3, 0.25).slice(1))
	var main := FxKit.part(self, FxKit.ribbon(pts, width), FxKit.RIBBON, CORE, EDGE)
	FxKit.life(main, 0.012, hold, 0.13)
	for i in [3, 6]:
		var from: Vector3 = pts[i]
		var to := from + Vector3(randf_range(-2.4, 2.4), randf_range(-2.2, -0.8), randf_range(-1.4, 1.4))
		var fork := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(from, to, 5, 0.28), width * 0.32), FxKit.RIBBON, CORE, EDGE)
		FxKit.life(fork, 0.02, hold * 0.6, 0.1)


## The current runs along the ground to one enemy: two strands that take turns, so it crackles as it goes.
func _crawl(hit: Dictionary, n: int) -> void:
	var from := Vector3(_mid.x, 0.12, _mid.z)
	var to: Vector3 = hit.at
	to.y += 0.12
	var dist := from.distance_to(to)
	var secs := clampf(dist / CRAWL, 0.09, 0.4)
	var strands: Array[MeshInstance3D] = []
	for k in 2:
		var pts := []
		var kinks := maxi(int(dist * 2.2), 5)
		var side := (to - from).cross(Vector3.UP).normalized()
		for i in kinks + 1:
			var u := float(i) / kinks
			pts.append(from.lerp(to, u) + side * randf_range(-0.28, 0.28) * (0.0 if i == 0 or i == kinks else 1.0))
		var s := FxKit.part(self, FxKit.ribbon(pts, 0.22 if hit.splash else 0.15), FxKit.RIBBON, CORE, EDGE)
		_streak(s, secs, 0.16, 0.22)
		strands.append(s)
	var refs := [weakref(strands[0]), weakref(strands[1])]
	move(func(age: float) -> bool:
		var which := int(age / 0.04) % 2
		for k in 2:
			var s = refs[k].get_ref()
			if s != null:
				s.transparency = 0.0 if k == which else 0.72
		return age < secs + 0.4)
	# Current that has passed leaves small spits behind it.
	for i in 3:
		var u := (i + 1.0) / 4.0
		at_time(t + secs * u, _sparks.bind(from.lerp(to, u), 3, 1.0, 3.0))
	at_time(t + secs, _arrive.bind(hit, n))


## It climbs the enemy it reached: three arcs up from the feet, sparks, a zap.
func _arrive(hit: Dictionary, n: int) -> void:
	var at: Vector3 = hit.at
	var high := 1.6 if hit.splash else 1.1
	for i in 3:
		var a := TAU * i / 3.0 + randf()
		var base := at + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55)
		var top := at + Vector3(-cos(a) * 0.2, high * randf_range(0.8, 1.25), -sin(a) * 0.2)
		var arc := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(base, top, 5, 0.2), 0.11), FxKit.RIBBON, CORE, EDGE)
		_streak(arc, 0.05, 0.08, 0.14)
	var ring := FxKit.part(self, FxKit.ribbon(_rough_ring(0.8, 0.18, 18), 0.09), FxKit.RIBBON, CORE, EDGE, Vector3(at.x, at.y, at.z))
	FxKit.life(ring, 0.06, 0.04, 0.2, 0.4, Vector3.ZERO, 0.0, false, false)
	_sparks(at + Vector3(0, 0.8, 0), 7, 2.0, 5.0)
	Sfx.play("conduct_zap", to_global(at) + Vector3(0, 0.8, 0), -4.0, 1.0 + 0.07 * mini(n, 6))
	if hit.dead:
		_scorch(hit.info, at)


func _sparks(at: Vector3, count: int, slow: float, fast: float) -> void:
	for i in count:
		var dir := Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		var bit := debris.chunk(at, dir * randf_range(slow, fast) * 0.7 + Vector3(0, randf_range(slow, fast), 0),
			Vector3(0.035, 0.035, 0.05), [CORE, EDGE, EDGE][randi() % 3], 0.0, randf_range(0.25, 0.6), 0.25)
		if bit:
			bit.streak = 0.55
			bit.bounce = 0.5
			bit.spin = 0.0


## A kill: the body chars over, holds a beat with the current still in it, then comes down as ash.
func _scorch(info: Dictionary, feet: Vector3) -> void:
	if not info.get("breaks", false) or _model_of(info) == null:
		return
	var mat := _skin_material(Color(0.05, 0.04, 0.03, 0.9), Color(1.0, 0.97, 0.7), Color(1.0, 0.6, 0.1), feet + Vector3(0, 1, 0), 0.38)
	var skins := _skin(info, mat)
	at_time(t + HELD, _crumble.bind(info, feet, skins))


func _crumble(info: Dictionary, feet: Vector3, skins: Array) -> void:
	_shed(skins)
	if _char == null:
		_char = StandardMaterial3D.new()
		_char.albedo_color = Color(0.09, 0.075, 0.065)
		_char.roughness = 0.95
	var down := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		var out := Vector3(at.x - core.x, 0, at.z - core.z).normalized()
		return out * randf_range(0.3, 1.1) + Vector3(0, randf_range(-0.5, 0.9), 0)
	if not _break_apart(info, feet, {"cuts": false, "mat": _char, "push": down, "melt": 0.55}):
		return
	var body := feet + Vector3(0, 0.9, 0)
	for i in 34:
		var dir := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5)
		var s := randf_range(0.05, 0.15)
		var bit := debris.chunk(body + dir * 0.9, Vector3(dir.x, 0, dir.z) * randf_range(0.4, 1.8) + Vector3(0, randf_range(-0.4, 2.2), 0),
			Vector3(s, s * 0.35, s), ASH[randi() % 3], feet.y, randf_range(0.7, 1.4), 0.6)
		if bit:
			bit.gravity = 6.0
			bit.drag = 1.2
	for i in 6:
		var start := body + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.3), randf_range(-0.5, 0.5))
		var size := randf_range(0.8, 1.3)
		_puff(Color(0.5, 0.47, 0.4), Color(0.14, 0.12, 0.1), 1.1, func(age: float) -> Array:
			return [start + Vector3(0, age * 0.9, 0), size * (0.5 + age * 0.8), 0.5 * clampf(age * 8.0, 0.0, 1.0), clampf((age - 0.35) / 0.75, 0.0, 1.0)])
