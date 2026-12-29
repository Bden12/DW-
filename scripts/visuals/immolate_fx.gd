class_name ImmolateFx
extends ComboFx
## Step 600: Immolate's moment, the one that stands up: two sparks catch at the feet, then one narrow pillar of white-gold
## fire roars straight up through the enemy and is gone from the bottom first. Blight Flare's fire rolls outward; this never
## leaves its column, so the ground round it stays clear. One it killed goes up with it.

const CATCH := [0.0, 0.07]      # the two sparks
const LIGHT_AT := 0.14          # the pillar
const BURNS := 0.62             # seconds it is fed from below
const CORE := Color(1.0, 0.98, 0.84)
const GOLD := Color(1.0, 0.84, 0.36)
const AMBER := Color(0.9, 0.6, 0.14)
const SPARKS := [Color(1.0, 0.95, 0.7), Color(1.0, 0.8, 0.32), Color(0.95, 0.6, 0.16)]

static var _ash: StandardMaterial3D

var _tall := 4.6
var _wide := 0.6


func _start() -> void:
	life = 2.4
	_hold_dead()
	_wide = clampf(maxf(_half.x, _half.z) * 0.75, 0.45, 1.3)
	_tall = clampf(_half.y * 2.0 + 2.8, 4.0, 7.5)
	var axes := _view_axes()
	for i in CATCH.size():
		at_time(CATCH[i], _catch.bind(Vector3(_mid.x, 0.15, _mid.z) + (axes[0] as Vector3) * _wide * (-0.9 if i == 0 else 0.9)))
	at_time(LIGHT_AT, _light_up)


## A spark strikes at the enemy's foot and runs in under it.
func _catch(at: Vector3) -> void:
	var centre := Vector3(_mid.x, 0.15, _mid.z)
	_puff(CORE, GOLD, 0.16, func(age: float) -> Array:
		var u := age / 0.16
		return [at.lerp(centre, u * u), 0.5 + 0.35 * u, 0.95, 0.0])
	_rise(at, 4, 0.1, 2.5)


func _light_up() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.1, "trauma": 0.42, "light": Color(1.0, 0.84, 0.5),
		"energy": 4.0, "reach": 8.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_wide * 2.2, 1.3), FxMarks.mark(&"spokes"), Color(0.1, 0.06, 0.02, 0.85))
	# The heart of it: a straight white line, there at once and thinning to a thread.
	for k in 2:
		var line := FxKit.part(self, FxKit.ribbon([feet, feet + Vector3(0, _tall * 0.4, 0), feet + Vector3(0, _tall, 0)],
			_wide * (1.7 if k == 0 else 0.8), 0.55), FxKit.RIBBON, GOLD if k == 0 else CORE, AMBER if k == 0 else GOLD)
		line.set_instance_shader_parameter(&"alpha", 0.6 if k == 0 else 0.9)
		_streak(line, 0.07, BURNS * 0.55, 0.42)
	_pillar(feet, _wide, _tall, 30, BURNS)
	_rise(feet, 26, _wide * 0.7, 9.0)
	_reach_line(_radius, CORE, GOLD, 0.18, 0.22)
	for hit in _hits:
		at_time(LIGHT_AT + Vector2(hit.at.x, hit.at.z).length() / 20.0, _candle.bind(hit))
	if _dead:
		_carry_up(_info, Vector3.ZERO)


## Flames that climb one column, fed from the ground for `fed` seconds, narrowing as they go: never outward.
func _pillar(feet: Vector3, wide: float, tall: float, count: int, fed: float) -> void:
	for i in count:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a)) * wide * randf_range(0.15, 0.75)
		var born := fed * i / count
		var climb := randf_range(0.34, 0.5)
		var size := wide * randf_range(1.3, 2.0)
		var bright := i % 3 == 0
		var sway := randf() * TAU
		_puff(CORE if bright else GOLD, GOLD if bright else AMBER, born + climb, func(age: float) -> Array:
			var u := clampf((age - born) / climb, 0.0, 1.0)
			var side := out * (1.0 - 0.75 * u) + Vector3(sin(sway + u * 7.0), 0, cos(sway + u * 7.0)) * wide * 0.12
			return [feet + side + Vector3(0, 0.15 + tall * u, 0), size * (1.0 - 0.62 * u), 0.72 * signf(u), u * u * 0.85])


## Sparks that go straight up and burn out.
func _rise(at: Vector3, count: int, wide: float, speed: float) -> void:
	for i in count:
		var s := randf_range(0.035, 0.075)
		var bit := debris.chunk(at + Vector3(randf_range(-wide, wide), randf_range(0.1, 0.8), randf_range(-wide, wide)),
			Vector3(randf_range(-0.5, 0.5), speed * randf_range(0.5, 1.1), randf_range(-0.5, 0.5)), Vector3(s, s, s),
			SPARKS[randi() % 3], -0.5, randf_range(0.4, 1.1), 0.5)
		if bit:
			bit.gravity = 0.8
			bit.drag = 1.3
			bit.wander = 0.8


## The heat reaches another enemy: a small straight flame stands on it.
func _candle(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	var line := FxKit.part(self, FxKit.ribbon([at, at + Vector3(0, 0.9, 0), at + Vector3(0, 2.1, 0)], 0.42, 0.7), FxKit.RIBBON, CORE, GOLD)
	_streak(line, 0.06, 0.08, 0.3)
	_pillar(at, 0.36, 2.0, 5, 0.12)
	_rise(at, 4, 0.25, 4.5)
	if hit.dead:
		_carry_up(hit.info, at)


## A kill is lifted off its feet and burns away on the way up, black against the gold.
func _carry_up(info: Dictionary, feet: Vector3) -> void:
	if _ash == null:
		_ash = StandardMaterial3D.new()
		_ash.albedo_color = Color(0.16, 0.1, 0.06)
		_ash.roughness = 0.95
		_ash.emission_enabled = true
		_ash.emission = Color(1.0, 0.55, 0.15)
		_ash.emission_energy_multiplier = 0.06
	var before := debris.parts.size()
	var up := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(core.x - at.x, 0, core.z - at.z) * 0.5 + Vector3(0, randf_range(6.5, 10.0), 0)
	if not _break_apart(info, feet, {"mat": _ash, "push": up, "melt": 0.3}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 7.0
	_rise(feet, 12, 0.4, 7.0)
