class_name SepticFx
extends ComboFx
## Step 599: Septic's moment, the one that sags: the wound throbs twice like a heart (lub, DUB), each beat pushing the
## rot further through the body, then it gives way and everything runs DOWN: thick drips, a spreading pool, and a gob
## lobbed onto each enemy it Poisons. Blight Flare goes up in fire; this only ever falls. One it killed slumps into it.

const BEATS := [0.0, 0.15]
const BURST_AT := 0.32
const LOB := 0.34               # seconds a gob is in the air
const PUS := Color(0.86, 0.88, 0.42)
const ROT := Color(0.44, 0.5, 0.1)
const DEEP := Color(0.24, 0.2, 0.08)
const GOBS := [Color(0.72, 0.76, 0.26), Color(0.48, 0.5, 0.12), Color(0.36, 0.26, 0.12)]

var _veins: Array[MeshInstance3D] = []


func _start() -> void:
	life = 2.8
	_hold_dead()
	if _model_of(_info) != null:
		var mat := _skin_material(Color(0.3, 0.32, 0.08, 0.5), PUS, ROT, _mid, 0.3)
		mat.set_shader_parameter(&"front", 0.0)
		_veins = _skin(_info, mat)
		var far := _half.length() * 2.2
		move(func(age: float) -> bool:
			var beat := 0.0
			for b: float in BEATS:
				if age >= b:
					beat += exp(-(age - b) / 0.05) * minf((age - b) / 0.015, 1.0)
			mat.set_shader_parameter(&"front", far * (0.45 * clampf(age / 0.05, 0.0, 1.0) + 0.55 * clampf((age - BEATS[1]) / 0.06, 0.0, 1.0)))
			mat.set_shader_parameter(&"swell", 0.02 + 0.1 * beat)
			return age < BURST_AT)
	for i in BEATS.size():
		at_time(BEATS[i], _throb.bind(i))
	at_time(BURST_AT, _give_way)


## A beat: a ring pressed out of the wound, bigger the second time.
func _throb(i: int) -> void:
	var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, PUS, ROT, Vector3(_mid.x, 0.08, _mid.z))
	ring.scale = Vector3.ONE * (maxf(_half.x, _half.z) + 0.5 + 0.5 * i)
	FxKit.life(ring, 0.08, 0.0, 0.14, 0.5, Vector3.ZERO, 0.0, false, false)


func _give_way() -> void:
	_shed(_veins)
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.07, "trauma": 0.3, "light": Color(0.8, 0.85, 0.35),
		"energy": 1.8, "reach": 5.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.8, 1.6), FxMarks.mark(&"blot"), Color(0.2, 0.2, 0.04, 0.82), 2.6)
	_run_down(_mid, _half, feet.y, 20)
	# A few thick runs of it cling to the body on the way.
	for i in 6:
		var a := TAU * i / 6.0 + randf_range(-0.35, 0.35)
		var out := Vector3(cos(a), 0, sin(a))
		var top := _mid + out * Vector3(_half.x, 0, _half.z) * 0.85 + Vector3(0, _half.y * randf_range(0.2, 0.7), 0)
		var foot := feet + out * (maxf(_half.x, _half.z) + randf_range(0.0, 0.15)) + Vector3(0, 0.06, 0)
		var rope := FxKit.part(self, FxKit.ribbon([top, top.lerp(foot, 0.35) + out * 0.07, top.lerp(foot, 0.75) + out * 0.05, foot],
			randf_range(0.34, 0.5), 0.75), FxKit.RIBBON, PUS if i % 3 == 0 else ROT, DEEP)
		_streak(rope, randf_range(0.16, 0.3), 0.12, randf_range(0.4, 0.7))
	_drip(_mid, 30, 1.0)
	# The burst: the pool's ragged rim creeps out to its reach.
	var rim := FxKit.part(self, FxKit.ribbon(_lobes(), 0.04), FxKit.RIBBON, PUS, ROT, Vector3(0, 0.08, 0))
	rim.scale = Vector3(_radius, 1.0, _radius)
	FxKit.life(rim, 0.45, 0.05, 0.4, 0.15, Vector3.ZERO, 0.0, false, false)
	for hit in _hits:
		if hit.splash:
			_lob(hit)
		else:
			at_time(BURST_AT + Vector2(hit.at.x, hit.at.z).length() / 12.0, _splat.bind(hit, 5))
	if _dead:
		_slump(_info, Vector3.ZERO)


## A round, lazy outline, like something thick that has spread.
static func _lobes() -> Array:
	var pts := []
	var p := randf() * TAU
	for i in 73:
		var a := TAU * i / 72.0
		var r := 1.0 + 0.035 * sin(a * 5.0 + p) + 0.025 * sin(a * 8.0 - p * 2.0)
		pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
	return pts


## Soft gobs that slide off the body, faster and faster, and flatten into the pool.
func _run_down(at: Vector3, half: Vector3, floor_y: float, count: int) -> void:
	for i in count:
		var a := TAU * i / count + randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var from := at + out * Vector3(half.x, 0, half.z) * 0.9 + Vector3(0, half.y * randf_range(-0.1, 0.85), 0)
		var born := randf_range(0.0, 0.22)
		var secs := born + randf_range(0.7, 1.05)
		var size := randf_range(0.42, 0.8)
		var down := randf_range(5.0, 9.0)
		var bright := i % 4 == 0
		_puff(PUS if bright else ROT, ROT if bright else DEEP, secs, func(age: float) -> Array:
			var u := maxf(age - born, 0.0)
			var y := maxf(from.y - down * u * u, floor_y + 0.12)
			var landed := y <= floor_y + 0.121
			return [Vector3(from.x, y, from.z) + out * (0.15 * u + (0.35 * u if landed else 0.0)), size * (1.15 if landed else 0.9),
				0.85 * signf(u), clampf((age - secs + 0.35) / 0.35, 0.0, 1.0) * 0.9])


## Heavy drops: thrown a little, pulled down hard, flat where they land.
func _drip(at: Vector3, count: int, size: float) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.07, 0.17) * size
		var bit := debris.chunk(at + Vector3(cos(a), randf_range(-0.4, 0.5), sin(a)) * 0.45,
			Vector3(cos(a), 0, sin(a)) * randf_range(0.6, 3.2) + Vector3(0, randf_range(0.0, 2.6), 0),
			Vector3(s, s * 0.8, s), GOBS[randi() % 3], 0.0, randf_range(0.5, 1.1), 0.7)
		if bit:
			bit.gravity = 22.0
			bit.spin = 1.5


## A gob in a high arc, landing on the enemy it Poisons.
func _lob(hit: Dictionary) -> void:
	var from := _mid
	var to: Vector3 = hit.at + Vector3(0, 0.8, 0)
	var high := 1.2 + from.distance_to(to) * 0.18
	for k in 3:   # a string of three, the later ones smaller
		var lag := 0.035 * k
		_puff(PUS if k == 0 else ROT, ROT if k == 0 else DEEP, LOB + lag, func(age: float) -> Array:
			var u := clampf((age - lag) / LOB, 0.0, 1.0)
			return [from.lerp(to, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0), 0.75 - 0.17 * k, 0.95 * signf(u), 0.0])
	at_time(BURST_AT + LOB, _splat.bind(hit, 12))


func _splat(hit: Dictionary, count: int) -> void:
	var at: Vector3 = hit.at
	_drip(at + Vector3(0, 0.8, 0), count, 0.8)
	if hit.splash:
		_run_down(at + Vector3(0, 0.7, 0), Vector3(0.45, 0.5, 0.45), at.y, 7)
	for i in 2:
		var a := TAU * i / 2.0 + randf()
		var top := at + Vector3(cos(a) * 0.4, 1.0, sin(a) * 0.4)
		var foot := at + Vector3(cos(a) * 0.5, 0.06, sin(a) * 0.5)
		var rope := FxKit.part(self, FxKit.ribbon([top, top.lerp(foot, 0.5) + Vector3(cos(a), 0, sin(a)) * 0.15, foot], 0.18, 0.5),
			FxKit.RIBBON, PUS, ROT)
		_streak(rope, 0.18, 0.08, 0.4)
	if hit.dead:
		_slump(hit.info, at)


## A kill has nothing left to stand on: its parts sag outward and drop into the pool.
func _slump(info: Dictionary, feet: Vector3) -> void:
	var sag := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(at.x - core.x, 0, at.z - core.z).normalized() * randf_range(0.6, 1.8) + Vector3(0, randf_range(-2.0, -0.4), 0)
	var turn := func(_side: int) -> Array:
		return [Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), randf_range(0.8, 2.2)]
	if _break_apart(info, feet, {"push": sag, "turn": turn, "melt": 0.8, "inner": inner_of(Color(0.45, 0.46, 0.14), Color(0.4, 0.42, 0.08))}):
		_drip(feet + Vector3(0, 0.8, 0), 14, 1.2)
