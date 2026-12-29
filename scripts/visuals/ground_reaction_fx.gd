class_name GroundReactionFx
extends ComboFx
## Step 569: the two reactions two ground fields make (GroupTactics), with moments of their own. Flashfire, after its
## red circle has filled: the whole circle goes up, a wall of flame rolling out to its rim over burning embers. Steam,
## the friendly one: ice cracks and a white column rushes up, then spreads low and thins away. Only looks: the circle,
## its timing and the damage are GroupTactics' own.

const FIRE := Color(1.0, 0.92, 0.45)
const FLAME := Color(0.96, 0.42, 0.04)
const SOOT := Color(0.24, 0.2, 0.02)     # the poison in it
const WHITE := Color(0.95, 0.98, 1.0)
const MIST := Color(0.6, 0.72, 0.82)
const ASH := [Color(0.07, 0.06, 0.055), Color(0.16, 0.14, 0.12), Color(0.3, 0.27, 0.22)]

static var _char: StandardMaterial3D

var _fire := true


## `victims` are the enemies it caught, `known` their ComboFx.remember, taken before the damage.
static func flashfire(parent: Node, center: Vector3, radius: float, victims: Array, known := {}) -> GroundReactionFx:
	return _make(parent, center, radius, victims, known, true)


static func steam(parent: Node, center: Vector3, radius: float) -> GroundReactionFx:
	return _make(parent, center, radius, [], {}, false)


static func _make(parent: Node, center: Vector3, radius: float, victims: Array, known: Dictionary, fire: bool) -> GroundReactionFx:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return null
	var fx := GroundReactionFx.new()
	fx._fire = fire
	fx.begin(parent, null, Vector3(center.x, center.y, center.z), victims, [], radius, known)
	return fx


func _start() -> void:
	life = 2.8
	_hold_dead()
	if _fire:
		_flashfire()
	else:
		_steam()


func _flashfire() -> void:
	ImpactFeel.strike(get_parent(), global_position, {"pause": 0.1, "trauma": 0.48, "light": Color(1.0, 0.62, 0.2),
		"energy": 4.0, "reach": _radius * 2.4})
	ImpactFeel.mark(get_parent(), global_position, _radius * 1.05, FxMarks.mark(&"blot"), Color(0.07, 0.045, 0.01, 0.82), 2.6)
	# The wall of it rolls out to the rim.
	var count := 30
	for i in count:
		var a := TAU * i / count + randf_range(-0.1, 0.1)
		var out := Vector3(cos(a), 0, sin(a))
		var far := _radius * randf_range(0.78, 0.98)
		var size := randf_range(1.0, 1.7)
		var phase := randf() * TAU
		var secs := randf_range(0.75, 1.05)
		var sooty := i % 3 == 0
		_puff(FLAME if sooty else FIRE, SOOT if sooty else FLAME, secs, func(age: float) -> Array:
			var grow := 1.0 - pow(1.0 - clampf(age / 0.34, 0.0, 1.0), 3.0)
			var turn := phase + age * 9.0
			var pos := out * (lerpf(_radius * 0.2, far, grow) + 0.25 * cos(turn)) + Vector3(0, 0.45 + age * 0.9 + 0.25 * sin(turn), 0)
			return [pos, size * (0.55 + 0.7 * grow), 0.8 * clampf((secs - age) / 0.35, 0.0, 1.0),
				clampf((age - 0.25) / (secs - 0.25), 0.0, 1.0) * 0.9])
	for i in 9:   # and stands up in the middle
		var at := Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6))
		var rise := randf_range(2.0, 4.2)
		var size := randf_range(1.2, 2.2)
		_puff(FIRE, FLAME, 0.9, func(age: float) -> Array:
			var u := age / 0.9
			return [at + Vector3(0, rise * (1.0 - pow(1.0 - u, 2.0)), 0), size * (0.7 + u * 0.6), 0.75 * (1.0 - u * u), u])
	var wave := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, FIRE, FLAME, Vector3(0, 0.1, 0))
	wave.scale = Vector3.ONE * _radius
	FxKit.life(wave, 0.24, 0.05, 0.3, 0.15, Vector3.ZERO, 0.0, false, false)
	for i in 56:
		var a := randf() * TAU
		var from := Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * _radius + Vector3(0, randf_range(0.1, 0.9), 0)
		var s := randf_range(0.04, 0.09)
		var bit := debris.chunk(from, Vector3(randf_range(-1, 1), randf_range(1.0, 4.0), randf_range(-1, 1)), Vector3(s, s, s),
			[FIRE, FLAME, Color(0.7, 0.9, 0.2)][randi() % 3], -0.5, randf_range(0.6, 1.9), 0.6)
		if bit:
			bit.gravity = -0.5
			bit.drag = 1.6
			bit.wander = 2.4
	for hit in _hits:
		if hit.dead:
			var at: Vector3 = hit.at
			var mat := _skin_material(Color(0.05, 0.035, 0.02, 0.9), Color(1.0, 0.8, 0.3), Color(0.95, 0.35, 0.02), at + Vector3(0, 1, 0), 0.38)
			var skins := _skin(hit.info, mat)
			at_time(0.22, _crumble.bind(hit.info, at, skins))


## A kill burns down to ash.
func _crumble(info: Dictionary, feet: Vector3, skins: Array) -> void:
	_shed(skins)
	if _char == null:
		_char = StandardMaterial3D.new()
		_char.albedo_color = Color(0.09, 0.075, 0.065)
		_char.roughness = 0.95
	var down := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		var out := Vector3(at.x - core.x, 0, at.z - core.z).normalized()
		return out * randf_range(0.3, 1.2) + Vector3(0, randf_range(-0.5, 1.0), 0)
	if not _break_apart(info, feet, {"cuts": false, "mat": _char, "push": down, "melt": 0.55}):
		return
	for i in 24:
		var s := randf_range(0.05, 0.14)
		var bit := debris.chunk(feet + Vector3(randf_range(-0.7, 0.7), randf_range(0.3, 1.5), randf_range(-0.7, 0.7)),
			Vector3(randf_range(-1, 1), randf_range(0.0, 2.0), randf_range(-1, 1)), Vector3(s, s * 0.35, s), ASH[randi() % 3],
			feet.y, randf_range(0.7, 1.4), 0.6)
		if bit:
			bit.gravity = 6.0
			bit.drag = 1.2


func _steam() -> void:
	ImpactFeel.strike(get_parent(), global_position, {"pause": 0.0, "trauma": 0.16, "light": Color(0.82, 0.9, 1.0),
		"energy": 1.6, "reach": 6.0})
	ImpactFeel.mark(get_parent(), global_position, _radius * 0.9, FxMarks.mark(&"blot"), Color(0.12, 0.18, 0.26, 0.5), 2.4)
	# The ice breaks under it.
	var ice := _more_debris(FxKit.ice_chunk(), ShatterFx.chunk_material(), FxKit.spike(), ShatterFx.spike_material())
	for i in 16:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 16.0
		var out := Vector3(cos(a), 0, sin(a))
		var s := randf_range(0.08, 0.18)
		ice.chunk(out * 0.4 + Vector3(0, 0.15, 0), out * randf_range(2.0, 5.0) + Vector3(0, randf_range(2.0, 5.0), 0),
			Vector3(s, s * 0.7, s * 1.3), [ShatterFx.PALE, ShatterFx.ICE][randi() % 2], 0.0, randf_range(0.6, 1.0), 0.5)
	# A column rushes up...
	for i in 14:
		var at := Vector3(randf_range(-0.7, 0.7), 0.3, randf_range(-0.7, 0.7))
		var rise := randf_range(2.2, 5.0)
		var size := randf_range(1.0, 1.9)
		var born := i * 0.022
		_puff(WHITE, MIST, 1.3 + born, func(age: float) -> Array:
			var u := clampf((age - born) / 1.3, 0.0, 1.0)
			return [at * (1.0 + u) + Vector3(0, rise * (1.0 - pow(1.0 - u, 3.0)), 0), size * (0.45 + u * 1.3),
				0.55 * signf(u) * (1.0 - u * u), u * 0.9])
	# ...and a low cloud rolls out to where the fields were.
	for i in 18:
		var a := TAU * i / 18.0 + randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0, sin(a))
		var far := _radius * randf_range(0.65, 0.95)
		var size := randf_range(1.0, 1.6)
		_puff(WHITE, MIST, 1.7, func(age: float) -> Array:
			var u := age / 1.7
			return [out * far * (1.0 - pow(1.0 - u, 3.0)) + Vector3(0, 0.35 + 0.5 * u, 0), size * (0.6 + u), 0.34, u])
	for i in 26:   # droplets falling out of it
		var s := randf_range(0.03, 0.06)
		var bit := debris.chunk(Vector3(randf_range(-1.4, 1.4), randf_range(2.0, 3.6), randf_range(-1.4, 1.4)),
			Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 2.0), randf_range(-0.6, 0.6)), Vector3(s, s * 1.8, s), WHITE, 0.0,
			randf_range(0.8, 1.4), 0.3)
		if bit:
			bit.bounce = 0.0
			bit.gravity = 9.0
			bit.spin = 0.0
