class_name BlackIceFx
extends ComboFx
## Step 605: Black Ice's moment, the one that travels: a dark slick spreads under the enemy, then up to three crooked
## seams of near-black ice go skittering along the floor, one to each enemy it Poisons, and stand up as dark crystals at
## their feet. Shatter's spikes run straight, white and tall; these stay low, dark and crooked, edged in teal. One it
## killed breaks into slabs that slide away across it.

const RUN_AT := 0.16
const SPEED := 17.0             # m/s along the floor
const LOOSE := 3                # seams it sends when there is nobody to send them to
const BLACK := Color(0.02, 0.05, 0.06)
const DARK := Color(0.04, 0.15, 0.16)
const TEAL := Color(0.26, 0.78, 0.7)
const GLINT := Color(0.78, 1.0, 0.95)

static var _dark: StandardMaterial3D

var _ice: FxDebris


func _start() -> void:
	life = 2.6
	if _dark == null:   # near-black glass: Shatter's ice has a light of its own, which turned this blue
		_dark = ShatterFx.chunk_material().duplicate()
		_dark.emission = Color(0.1, 0.5, 0.45)
		_dark.emission_energy_multiplier = 0.1
		_dark.metallic_specular = 0.5
		_dark.rim = 0.35
		_dark.roughness = 0.25
	_ice = _more_debris(FxKit.ice_chunk(), _dark, FxKit.spike(), _dark)
	_hold_dead()
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	var wide := maxf(_half.x, _half.z)
	ImpactFeel.mark(get_parent(), to_global(feet), wide + 1.0, FxKit.frost_texture(), Color(0.04, 0.16, 0.18, 0.95), 2.4)
	var rim := FxKit.part(self, FxKit.ribbon(SepticFx._lobes(), 0.05), FxKit.RIBBON, GLINT, TEAL, Vector3(feet.x, 0.08, feet.z))
	rim.scale = Vector3(wide + 0.7, 1.0, wide + 0.7)
	FxKit.life(rim, RUN_AT, 0.05, 0.3, 0.2, Vector3.ZERO, 0.0, false, false)
	# The dark climbs it from the floor.
	if _model_of(_info) != null:
		var mat := _skin_material(Color(0.05, 0.2, 0.22, 0.55), TEAL, DARK, feet, 0.36)
		mat.set_shader_parameter(&"creep", 1.0)
		mat.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, mat)
		var far := _half.y * 2.2 + wide
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"front", far * clampf(age / (RUN_AT * 1.4), 0.0, 1.0))
			mat.set_shader_parameter(&"fade", clampf((1.1 - age) / 0.45, 0.0, 1.0))
			if age >= 1.1:
				_shed(skins)
			return age < 1.1)
	at_time(RUN_AT, _run)


func _run() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.07, "trauma": 0.3, "light": Color(0.36, 0.86, 0.8),
		"energy": 1.8, "reach": 5.5})
	var sent := 0
	for hit in _hits:
		if hit.splash:
			_seam(feet, hit.at, randf_range(-1.0, 1.0))
			var far := Vector2(hit.at.x - feet.x, hit.at.z - feet.z).length()
			at_time(RUN_AT + far / SPEED, _stand.bind(hit))
			sent += 1
		else:
			at_time(RUN_AT + Vector2(hit.at.x, hit.at.z).length() / SPEED, _touch.bind(hit))
	var turn := randf() * TAU
	for i in (LOOSE if sent == 0 else 0):
		var a := turn + TAU * i / LOOSE
		_seam(feet, feet + Vector3(cos(a), 0, sin(a)) * 2.4, randf_range(-1.0, 1.0))
	_crystals(feet, maxf(_half.x, _half.z) + 0.25, 7, 0.55)
	_reach_line(_radius, GLINT, TEAL, 0.2, 0.25)
	if _dead:
		_slabs(_info, Vector3.ZERO)


## A crooked line along the floor: a dark band, a bright hair in it, and low splinters lying along it.
func _seam(from: Vector3, to: Vector3, lean: float) -> void:
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var far := way.length()
	if far < 0.4:
		return
	var dir := way / far
	var side := dir.cross(Vector3.UP)
	var pts := []
	var n := maxi(int(far / 0.55), 3)
	for i in n + 1:
		var u := float(i) / n
		var off := (0.24 if i % 2 else -0.24) * randf_range(0.5, 1.2) + lean * 0.5 * sin(PI * u)
		if i == 0 or i == n:
			off = 0.0
		pts.append(Vector3(from.x, 0.0, from.z) + way * u + side * off + Vector3(0, lerpf(from.y, to.y, u) + 0.07, 0))
	var secs := far / SPEED
	var bed := FxKit.part(self, FxKit.ribbon(pts, 0.34, 0.3), FxKit.RIBBON, BLACK, DARK)
	_streak(bed, secs, 0.7, 0.6)
	var hair := FxKit.part(self, FxKit.ribbon(pts, 0.09, 0.2), FxKit.RIBBON, GLINT, TEAL, Vector3(0, 0.02, 0))
	_streak(hair, secs, 0.3, 0.5)
	for i in range(1, n):
		for k in 2:
			var at: Vector3 = pts[i] + side * randf_range(-0.12, 0.12) - Vector3(0, 0.07, 0)
			var up := (Vector3.UP * 0.55 + dir * 0.9 + side * (0.7 if k else -0.7)).normalized()
			_ice.spike(at, up, Vector3(0.8, randf_range(0.28, 0.5), 0.8), [BLACK, DARK, DARK, TEAL][randi() % 4],
				secs * i / n, 0.75, 0.4)


func _crystals(at: Vector3, wide: float, count: int, tall: float) -> void:
	for i in count:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / count
		var out := Vector3(cos(a), 0, sin(a))
		_ice.spike(at + out * wide, (Vector3.UP + out * 0.45).normalized(), Vector3(1.3, tall * randf_range(0.6, 1.2), 1.3),
			[BLACK, DARK, BLACK, DARK, TEAL][i % 5], 0.0, 0.85, 0.4)


## It reaches the next enemy: dark crystals stand up round its feet, and the Poison beads off them.
func _stand(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	_crystals(at, 0.45, 6, 0.8)
	for i in 5:
		var a := randf() * TAU
		var from := at + Vector3(cos(a) * 0.45, 0.35, sin(a) * 0.45)
		var size := randf_range(0.16, 0.28)
		_puff(TEAL, DARK, 0.6, func(age: float) -> Array:
			return [from + Vector3(0, age * 1.1, 0), size, 0.85 * (1.0 - age / 0.6), age])
	if hit.dead:
		_slabs(hit.info, at)


func _touch(hit: Dictionary) -> void:
	_crystals(hit.at, 0.4, 4, 0.4)
	if hit.dead:
		_slabs(hit.info, hit.at)


## A kill comes apart in dark slabs that slide off over the slick, low and far.
func _slabs(info: Dictionary, feet: Vector3) -> void:
	var before := debris.parts.size()
	var slide := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		var out := Vector3(at.x - core.x, 0, at.z - core.z)
		out = out.normalized() if out.length() > 0.05 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		return out * randf_range(4.0, 7.5) + Vector3(0, randf_range(-1.0, 0.3), 0)
	var turn := func(_side: int) -> Array:
		return [Vector3.UP, randf_range(-5.0, 5.0)]
	if not _break_apart(info, feet, {"push": slide, "turn": turn, "melt": 0.85, "inner": inner_of(Color(0.1, 0.3, 0.32), TEAL)}):
		return
	for bit in debris.parts.slice(before):
		bit.bounce = 0.0
	for i in 12:
		var a := randf() * TAU
		var s := randf_range(0.07, 0.15)
		_ice.chunk(feet + Vector3(cos(a) * 0.3, 0.5, sin(a) * 0.3), Vector3(cos(a) * 4.0, randf_range(0.2, 1.4), sin(a) * 4.0),
			Vector3(s, s * 0.6, s * 1.6), [BLACK, DARK, TEAL][i % 3], feet.y, 0.7, 0.5)
