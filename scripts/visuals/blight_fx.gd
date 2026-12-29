class_name BlightFx
extends ComboFx
## Step 569: Blight Flare's moment. The body swells and blisters for a beat, then goes up: a green fireball that rolls
## outward and over itself as it rises, embers that drift and die, and a burnt blot on the ground. Slow and round where
## the others are sharp. One it killed bloats and pops.

const POP_AT := 0.16
const CORE := Color(0.92, 1.0, 0.5)
const HOT := Color(0.5, 0.78, 0.08)
const DARK := Color(0.11, 0.18, 0.03)
const EMBERS := [Color(0.8, 1.0, 0.3), Color(1.0, 0.82, 0.25), Color(0.42, 0.66, 0.1)]

var _swell: Array[MeshInstance3D] = []


func _start() -> void:
	life = 2.9
	_hold_dead()
	_swell = _swell_up(_info, Vector3.ZERO, _dead)
	# Blisters rise on it.
	for i in 9:
		var dir := Vector3(randf() - 0.5, randf() - 0.35, randf() - 0.5).normalized()
		var at := _mid + dir * _half * 0.95
		var born := randf_range(0.0, POP_AT * 0.6)
		var size := randf_range(0.3, 0.6)
		_puff(CORE, HOT, POP_AT, func(age: float) -> Array:
			var u := clampf((age - born) / (POP_AT - born), 0.0, 1.0)
			return [at + dir * u * 0.18, size * u, 0.9 * signf(u), 0.0])
	at_time(POP_AT, _pop)


## The skin goes tight and green and pushes out; a kill's whole body bloats with it.
func _swell_up(info: Dictionary, feet: Vector3, dead: bool) -> Array[MeshInstance3D]:
	var none: Array[MeshInstance3D] = []
	var model := _model_of(info)
	if model == null:
		return none
	var mat := _skin_material(Color(0.3, 0.46, 0.05, 0.62), Color(0.95, 1.0, 0.45), Color(0.4, 0.62, 0.05), feet + Vector3(0, 1, 0), 0.34)
	var skins := _skin(info, mat)
	var out := 0.14 if info.get("breaks", false) else 0.08
	var secs := POP_AT
	move(func(age: float) -> bool:
		var u := clampf(age / secs, 0.0, 1.0)
		mat.set_shader_parameter(&"swell", out * u * u)
		return age < secs)
	if dead and info.get("breaks", false):
		var tw := create_tween()
		tw.tween_property(model, "scale", model.scale * 1.24, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	return skins


func _pop() -> void:
	_shed(_swell)
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.09, "trauma": 0.42, "light": Color(0.7, 1.0, 0.3),
		"energy": 3.4, "reach": 8.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(float(Tuning.REACTIONS[&"blight"].radius) * 0.62, 2.0),
		FxMarks.mark(&"blot"), Color(0.11, 0.16, 0.02, 0.86), 2.6)
	_fireball(float(Tuning.REACTIONS[&"blight"].radius))
	# The wave along the ground, out to the burst's reach.
	var wave := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, HOT, Vector3(0, 0.08, 0))
	wave.scale = Vector3.ONE * _radius
	FxKit.life(wave, 0.3, 0.05, 0.35, 0.12, Vector3.ZERO, 0.0, false, false)
	_embers(_mid, 46, 1.0)
	for hit in _hits:
		var d: float = Vector2(hit.at.x, hit.at.z).length()
		at_time(POP_AT + d / 15.0, _lick.bind(hit))
	if _dead:
		_burst_body(_info, Vector3.ZERO)


## A fireball that rolls: a ring of soft flames turning over itself as it widens and climbs, round a bright heart.
func _fireball(radius: float) -> void:
	var centre := _mid
	var wide := clampf(radius * 0.55, 1.4, 2.6)
	for i in 3:
		var start := centre + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		_puff(Color(1.0, 1.0, 0.8), CORE, 0.34, func(age: float) -> Array:
			var u := age / 0.34
			return [start, 1.0 + 2.0 * (1.0 - pow(1.0 - u, 3.0)), 0.7 * (1.0 - u * u), u * 0.5])
	for i in 22:
		var a := TAU * i / 22.0 + randf_range(-0.12, 0.12)
		var out := Vector3(cos(a), 0, sin(a))
		var phase := randf() * TAU
		var size := randf_range(0.9, 1.45)
		var far := wide * randf_range(0.8, 1.15)
		var secs := randf_range(1.05, 1.35)
		var bright := i % 4 == 0
		_puff(CORE if bright else HOT, HOT if bright else DARK, secs, func(age: float) -> Array:
			var grow := 1.0 - pow(1.0 - clampf(age / 0.55, 0.0, 1.0), 3.0)
			var turn := phase + age * 8.0 * (1.0 - age / secs * 0.6)
			var roll := 0.2 + 0.5 * grow
			var pos := centre + out * (far * grow + roll * cos(turn)) + Vector3(0, age * 1.15 + roll * sin(turn), 0)
			return [pos, size * (0.55 + 0.95 * grow), 0.68 * clampf((secs - age) / 0.45, 0.0, 1.0),
				clampf((age - 0.4) / (secs - 0.4), 0.0, 1.0) * 0.9])


## Embers that float up, wander and go out.
func _embers(at: Vector3, count: int, size: float) -> void:
	for i in count:
		var dir := Vector3(randf() - 0.5, randf() * 0.6, randf() - 0.5).normalized()
		var s := randf_range(0.04, 0.09) * size
		var bit := debris.chunk(at + dir * randf_range(0.2, 0.9), dir * randf_range(1.5, 6.0) + Vector3(0, randf_range(0.5, 2.5), 0),
			Vector3(s, s, s), EMBERS[randi() % 3], -0.5, randf_range(0.7, 2.0), 0.6)
		if bit:
			bit.gravity = -0.55
			bit.drag = 2.1
			bit.wander = 2.6


## The flare reaches another enemy: a lick of green flame climbs it.
func _lick(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	for i in 5:
		var a := TAU * i / 5.0 + randf()
		var start := at + Vector3(cos(a) * 0.4, 0.2, sin(a) * 0.4)
		var secs := randf_range(0.45, 0.65)
		var size := randf_range(0.55, 0.9)
		_puff(CORE, HOT, secs, func(age: float) -> Array:
			return [start + Vector3(0, age * 2.4, 0), size * (1.0 - age / secs * 0.5), 0.85, clampf(age / secs, 0.0, 1.0)])
	_embers(at + Vector3(0, 0.6, 0), 7, 0.8)
	if hit.dead:
		var skins := _swell_up(hit.info, at, true)
		at_time(t + POP_AT, func():
			_shed(skins)
			_burst_body(hit.info, at))


## A kill pops: its parts thrown with gobs of the green.
func _burst_body(info: Dictionary, feet: Vector3) -> void:
	var lob := func(at: Vector3, core: Vector3, size: Vector3, _group: int) -> Vector3:
		return ComboFx._burst_push(at, core, size) * 0.75
	if not _break_apart(info, feet, {"inner": inner_of(Color(0.42, 0.62, 0.1), Color(0.4, 0.6, 0.05)), "push": lob}):
		return
	var body := feet + Vector3(0, 0.9, 0)
	for i in 22:
		var dir := Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5).normalized()
		var s := randf_range(0.08, 0.2)
		debris.chunk(body + dir * 0.4, Vector3(dir.x, 0, dir.z) * randf_range(2.0, 5.5) + Vector3(0, randf_range(2.0, 6.0), 0),
			Vector3(s, s * 0.7, s), EMBERS[randi() % 3], feet.y, randf_range(0.6, 1.0), 0.6)
