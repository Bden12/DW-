class_name DeepFreezeFx
extends ComboFx
## Step 603: Deep Freeze's moment, the quiet one: cold falls off the enemy, then one low bank of frost rolls out to 3 m,
## unhurried, and whatever it passes over goes white and still. Nothing breaks and nothing flies. One it killed stands
## for a beat as a statue of snow, then comes down as powder.

const ROLL_AT := 0.18
const ROLL := 0.34              # seconds to its full reach
const HELD := 0.3               # a killed enemy stands this long
const WHITES := 0.95            # seconds a body stays white
const SNOW := Color(0.96, 0.98, 1.0)
const COLD := Color(0.55, 0.74, 1.0)
const BLUE := Color(0.3, 0.5, 0.9)

static var _white: StandardMaterial3D

var _reach := 3.0


func _start() -> void:
	life = 2.8
	_reach = float(Tuning.REACTIONS[&"deep_freeze"].radius)
	_hold_dead()
	# Cold air sinking off its shoulders.
	for i in 9:
		var a := TAU * i / 9.0 + randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var top := _mid + out * Vector3(_half.x, 0, _half.z) * 0.7 + Vector3(0, _half.y * randf_range(0.3, 0.8), 0)
		var size := randf_range(0.4, 0.65)
		_puff(SNOW, COLD, ROLL_AT + 0.08, func(age: float) -> Array:
			var u := age / (ROLL_AT + 0.08)
			return [top + out * 0.25 * u - Vector3(0, (top.y - 0.15) * u * u, 0), size * (0.7 + 0.5 * u), 0.55 * minf(u * 5.0, 1.0), u * 0.3])
	_whiten(_info, _mid, _dead, _big)
	at_time(ROLL_AT, _roll)


## A body goes pale from the ground up and stays so for a while. See-through, so what it is about to do still shows, and
## fainter on a boss (never Numbed); only a kill is white all over.
func _whiten(info: Dictionary, centre: Vector3, dead: bool, big := false) -> void:
	if _model_of(info) == null:
		return
	var feet := Vector3(centre.x, centre.y - _half.y, centre.z)
	var mat := _skin_material(Color(0.93, 0.96, 1.0, 0.7 if dead else (0.18 if big else 0.34)), SNOW, COLD, feet, 0.7)
	mat.set_shader_parameter(&"creep", 1.0)
	mat.set_shader_parameter(&"front", 0.0)
	var skins := _skin(info, mat)
	move(func(age: float) -> bool:
		var u := clampf(age / ROLL_AT, 0.0, 1.0)
		mat.set_shader_parameter(&"front", 4.5 * u)
		mat.set_shader_parameter(&"fade", clampf((WHITES + 0.5 - age) / 0.5, 0.0, 1.0))
		if age >= WHITES + 0.5:
			_shed(skins)
		return age < WHITES + 0.5)


func _roll() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.12, "trauma": 0.2, "light": Color(0.7, 0.84, 1.0),
		"energy": 2.2, "reach": 6.5})
	ImpactFeel.mark(get_parent(), to_global(feet), _reach, FxKit.frost_texture(), Color(0.88, 0.94, 1.0, 0.7))
	# The bank: low soft rolls side by side, thin enough to see a warning through, slowing as they go.
	var n := 22
	for i in n:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / n
		var out := Vector3(cos(a), 0, sin(a))
		var size := randf_range(0.5, 0.75)
		var secs := ROLL + randf_range(0.3, 0.5)
		_puff(SNOW, COLD, secs, func(age: float) -> Array:
			var u := clampf(age / ROLL, 0.0, 1.0)
			var far := lerpf(0.5, _reach, 1.0 - (1.0 - u) * (1.0 - u))
			var gone := clampf((age - ROLL) / (secs - ROLL), 0.0, 1.0)
			return [feet + out * far + Vector3(0, 0.2, 0), size * (0.8 + 0.4 * u), 0.42 * (1.0 - gone), gone * 0.8])
	var edge := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, SNOW, COLD, Vector3(feet.x, 0.09, feet.z))
	edge.scale = Vector3(_reach, 1.0, _reach)
	edge.set_instance_shader_parameter(&"alpha", 0.7)
	FxKit.life(edge, ROLL, 0.12, 0.5, 0.15, Vector3.ZERO, 0.0, false, false)
	_reach_line(_radius, SNOW, COLD, ROLL * 1.3, 0.3)
	# Slow flakes hanging where it has been.
	for i in 26:
		var a := randf() * TAU
		var far := sqrt(randf()) * _reach
		var s := randf_range(0.03, 0.06)
		var bit := debris.chunk(feet + Vector3(cos(a) * far, randf_range(0.6, 1.9), sin(a) * far), Vector3(0, -0.2, 0), Vector3(s, s, s),
			SNOW if i % 3 else COLD, 0.0, randf_range(0.7, 1.4), 0.6)
		if bit:
			bit.gravity = 0.35
			bit.wander = 0.4
			bit.spin = 1.0
	for hit in _hits:
		var far := Vector2(hit.at.x - feet.x, hit.at.z - feet.z).length()
		at_time(ROLL_AT + ROLL * clampf(far / _reach, 0.0, 1.3) * 0.7, _reached.bind(hit))
	if _dead:
		at_time(ROLL_AT + HELD, _powder.bind(_info, Vector3.ZERO))


## The bank passes over another enemy.
func _reached(hit: Dictionary) -> void:
	if hit.splash:
		_whiten(hit.info, hit.at + Vector3(0, _half.y, 0), hit.dead)
	else:
		_dust(hit.at + Vector3(0, 0.5, 0), 5, BLUE)
	if hit.dead:
		at_time(t + HELD, _powder.bind(hit.info, hit.at))


func _dust(at: Vector3, count: int, tint: Color) -> void:
	for i in count:
		var s := randf_range(0.04, 0.09)
		var bit := debris.chunk(at + Vector3(randf_range(-0.45, 0.45), randf_range(-0.4, 0.7), randf_range(-0.45, 0.45)),
			Vector3(randf_range(-0.7, 0.7), randf_range(-0.6, 0.4), randf_range(-0.7, 0.7)), Vector3(s, s, s),
			tint if i % 4 == 0 else SNOW, 0.0, randf_range(0.4, 0.9), 0.5)
		if bit:
			bit.gravity = 5.0
			bit.bounce = 0.0


## The statue lets go: straight down, soft, with no clatter.
func _powder(info: Dictionary, feet: Vector3) -> void:
	if _white == null:
		_white = StandardMaterial3D.new()
		_white.albedo_color = Color(0.93, 0.96, 1.0)
		_white.roughness = 0.9
	var before := debris.parts.size()
	var fall := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(at.x - core.x, 0, at.z - core.z) * 0.5
	var turn := func(_side: int) -> Array:
		return [Vector3.RIGHT, randf_range(-0.8, 0.8)]
	if not _break_apart(info, feet, {"mat": _white, "push": fall, "turn": turn, "melt": 0.12}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 9.0
		bit.bounce = 0.0
	_dust(feet + Vector3(0, 0.8, 0), 26, COLD)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		_puff(SNOW, COLD, 0.7, func(age: float) -> Array:
			var u := age / 0.7
			return [feet + out * (0.2 + 0.7 * u) + Vector3(0, 0.3, 0), 0.6 + 0.6 * u, 0.55 * (1.0 - u), u * 0.7])
