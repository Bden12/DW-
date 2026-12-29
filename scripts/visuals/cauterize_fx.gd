class_name CauterizeFx
extends ComboFx
## Step 599: Cauterize's moment, the one that closes: a white-hot seam is drawn slowly across the wound, hissing and
## spitting where it touches, then clamps shut, and steam goes straight up off it. One long line where Arc Bleed is
## three quick ones. One it killed is charred through and drops where it stood.

const SEAL_AT := 0.26          # the seam reaches the far side and clamps
const CORE := Color(1.0, 0.97, 0.86)
const HOT := Color(1.0, 0.5, 0.08)
const COOL := Color(0.45, 0.16, 0.04)
const STEAM := Color(0.93, 0.92, 0.9)
const SPARKS := [Color(1.0, 0.86, 0.45), Color(1.0, 0.6, 0.18), Color(1.0, 0.97, 0.85)]
const CHAR := [Color(0.12, 0.1, 0.09), Color(0.2, 0.16, 0.13), Color(0.55, 0.26, 0.08)]

static var _char: StandardMaterial3D

var _a := Vector3.ZERO   # the seam's two ends, on the side of the body that faces the camera
var _b := Vector3.ZERO


func _start() -> void:
	life = 2.6
	_hold_dead()
	var axes := _view_axes()
	var right: Vector3 = axes[0]
	var reach := maxf(_half.x, _half.y * 0.8) * 1.25 + 0.35
	var dir := (right + Vector3.UP * 0.42).normalized()
	var centre := _mid + _to_eye() * (_half.length() * 0.75 + 0.3)
	_a = centre - dir * reach
	_b = centre + dir * reach
	var bow := dir.cross(axes[2]).normalized() * reach * 0.12
	# A wide dull heat and a thin white line in it, drawn at an even, unhurried speed.
	for k in 2:
		var seam := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(_a, _b, 0.0, bow, 20), 0.42 if k == 0 else 0.15, 0.6),
			FxKit.RIBBON, HOT if k == 0 else CORE, COOL if k == 0 else HOT)
		_streak(seam, SEAL_AT, 0.16 if k == 0 else 0.1, 0.55 if k == 0 else 0.3)
	# The iron's point: a glare that travels along it, spitting.
	_puff(CORE, HOT, SEAL_AT, func(age: float) -> Array:
		return [_a.lerp(_b, age / SEAL_AT) + bow * sin(PI * age / SEAL_AT), 0.6 + 0.12 * sin(age * 90.0), 0.95, 0.0])
	for i in 9:
		var u := (i + 0.5) / 9.0
		at_time(SEAL_AT * u, _spit.bind(_a.lerp(_b, u) + bow * sin(PI * u), dir, 3))
	at_time(SEAL_AT, _seal)


func _spit(at: Vector3, along: Vector3, count: int) -> void:
	for i in count:
		var s := randf_range(0.03, 0.065)
		var bit := debris.chunk(at, -along * randf_range(0.5, 3.0) + Vector3(randf_range(-1, 1), randf_range(1.5, 4.5), randf_range(-1, 1)),
			Vector3(s, s, s), SPARKS[randi() % 3], 0.0, randf_range(0.25, 0.6), 0.25)
		if bit:
			bit.streak = 0.22
			bit.spin = 0.0


func _seal() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.09, "trauma": 0.36, "light": Color(1.0, 0.7, 0.35),
		"energy": 3.0, "reach": 6.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.5, 1.3), FxMarks.mark(&"fissure"), Color(0.1, 0.05, 0.02, 0.88))
	# It clamps: two short bars close on the seam from above and below.
	var along := (_b - _a).normalized()
	var over := along.cross(_view_axes()[2]).normalized()
	var mid := (_a + _b) * 0.5
	for i in 5:
		var at := _a.lerp(_b, 0.18 + 0.16 * i)
		var stitch := FxKit.part(self, FxKit.ribbon([at - over * 0.34, at, at + over * 0.34], 0.13, 0.8), FxKit.RIBBON, CORE, HOT)
		FxKit.life(stitch, 0.03, 0.12, 0.3, 1.6)
	_spit(mid, along, 8)
	_spit(mid, -along, 8)
	# Steam, straight up in three columns, never out: the wound is shut.
	for i in 12:
		var from := _a.lerp(_b, randf_range(0.15, 0.85))
		var born := randf_range(0.0, 0.3)
		var secs := randf_range(0.9, 1.35)
		var size := randf_range(0.45, 0.8)
		var lean := randf_range(-0.15, 0.15)
		_puff(STEAM, Color(0.6, 0.55, 0.52), secs, func(age: float) -> Array:
			var u := clampf((age - born) / (secs - born), 0.0, 1.0)
			return [from + Vector3(lean * u, 3.0 * (1.0 - pow(1.0 - u, 2.0)), 0), size * (0.5 + 1.3 * u), 0.5 * signf(u) * (1.0 - u), u * 0.8])
	# The burst: a breath of heat along the ground out to its reach.
	_reach_line(_radius, CORE, HOT, 0.2, 0.25)
	for hit in _hits:
		at_time(SEAL_AT + Vector2(hit.at.x, hit.at.z).length() / 22.0, _brand.bind(hit))
	if _dead:
		_crumble(_info, Vector3.ZERO)


## The heat reaches another enemy: one short seam on it, a wisp of steam.
func _brand(hit: Dictionary) -> void:
	var axes := _view_axes()
	var dir := ((axes[0] as Vector3) + Vector3.UP * 0.42).normalized()
	var at: Vector3 = hit.at + Vector3(0, 0.7, 0) + _to_eye() * 0.8
	var seam := FxKit.part(self, FxKit.ribbon([at - dir * 0.65, at, at + dir * 0.65], 0.22, 0.8), FxKit.RIBBON, CORE, HOT)
	_streak(seam, 0.09, 0.06, 0.3)
	_spit(at, dir, 4)
	_puff(STEAM, Color(0.6, 0.55, 0.52), 0.7, func(age: float) -> Array:
		return [at + Vector3(0, age * 2.2, 0), 0.4 + age * 0.7, 0.42 * (1.0 - age / 0.7), age])
	if hit.dead:
		_crumble(hit.info, hit.at)


## A kill is burnt through: black, it falls straight down in its own pieces.
func _crumble(info: Dictionary, feet: Vector3) -> void:
	if _char == null:
		_char = StandardMaterial3D.new()
		_char.albedo_color = Color(0.1, 0.08, 0.07)
		_char.roughness = 0.95
	var drop := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(at.x - core.x, 0, at.z - core.z) * randf_range(0.4, 1.4) + Vector3(0, randf_range(-1.0, 0.3), 0)
	if not _break_apart(info, feet, {"mat": _char, "push": drop, "melt": 0.95}):
		return
	for i in 18:
		var s := randf_range(0.05, 0.12)
		debris.chunk(feet + Vector3(randf_range(-0.5, 0.5), randf_range(0.3, 1.5), randf_range(-0.5, 0.5)),
			Vector3(randf_range(-1, 1), randf_range(-0.5, 1.0), randf_range(-1, 1)), Vector3(s, s * 0.6, s), CHAR[randi() % 3],
			feet.y, randf_range(0.6, 1.2), 0.5)
