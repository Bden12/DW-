class_name ExsanguinateFx
extends ComboFx
## Step 600: Exsanguinate's moment, the only one that comes to YOU: the enemy pales, threads are pulled out of it and stream
## across to the player who set it off, following them if they move, and close as a soft ring round them as the heal lands.
## Everything else flies away from the enemy. Rose, not red. One it killed is drained to a husk that crumples toward you.

const PULL_AT := 0.12           # the threads tear free
const DRINK_AT := 0.44          # they arrive
const THREADS := 10
const CORE := Color(1.0, 0.88, 0.98)
const ROSE := Color(0.92, 0.4, 0.84)
const DEEP := Color(0.72, 0.3, 0.66)
const BEADS := [Color(1.0, 0.72, 0.94), Color(0.92, 0.42, 0.84), Color(0.66, 0.2, 0.62)]

static var _husk: StandardMaterial3D
static var _strands := {}       # which thread -> its mesh, 1 m long along +Z

var _last := Vector3.ZERO       # where the drinker was last seen


func _start() -> void:
	life = 2.2
	_hold_dead()
	_last = _mid + (_view_axes()[2] as Vector3) * 3.0   # nobody to drink it: it still streams off
	# It pales, and the rose runs back to the wound.
	if _model_of(_info) != null:
		var mat := _skin_material(Color(0.86, 0.8, 0.86, 0.26), CORE, ROSE, _mid, 0.32)
		mat.set_shader_parameter(&"fade", 0.0)
		var skins := _skin(_info, mat)
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"front", maxf(_half.length() * 2.4 * (1.0 - age / DRINK_AT), 0.0))
			mat.set_shader_parameter(&"fade", minf(age / 0.08, 1.0) * clampf((DRINK_AT + 0.3 - age) / 0.3, 0.0, 1.0))
			if age >= DRINK_AT + 0.3:
				_shed(skins)
			return age < DRINK_AT + 0.3)
	at_time(PULL_AT, _pull)
	at_time(DRINK_AT, _drink)


## The drinker's chest, from this node.
func _drinker() -> Vector3:
	var who: Variant = by.get_ref() if by else null
	if who != null and (who as Node3D).is_inside_tree():
		_last = to_local((who as Node3D).global_position) + Vector3(0, 1.0, 0)
	return _last


func _pull() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.07, "trauma": 0.28, "light": Color(1.0, 0.6, 0.92),
		"energy": 2.0, "reach": 5.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.4, 1.1), FxMarks.mark(&"fern"), Color(0.3, 0.05, 0.28, 0.75))
	for i in THREADS:
		var a := TAU * i / THREADS
		var from := _mid + Vector3(cos(a) * _half.x, sin(a) * _half.y * 0.8, sin(a) * _half.z) * 0.6
		at_time(PULL_AT + 0.013 * i, _thread.bind(from, i))
	_beads(24)
	# The burst closes in from its reach instead of going out to it.
	var near := maxf(maxf(_half.x, _half.z), 0.6)
	_reach_line(near, CORE, ROSE, 0.3, 0.16, _radius / near)
	for hit in _hits:
		_sip(hit)
	if _dead:
		_wither(_info, Vector3.ZERO)


## One thread, held at the body and at the drinker, so it follows them; drawn toward the drinker, then eaten after it.
func _thread(from: Vector3, i: int) -> void:
	var mi := FxKit.part(self, _strand(i), FxKit.RIBBON, CORE if i % 2 else ROSE, ROSE if i % 2 else DEEP)
	mi.position = from
	_streak(mi, 0.2, 0.06, 0.24)
	var ref: WeakRef = weakref(mi)
	move(func(age: float) -> bool:
		var g = ref.get_ref()
		if g == null or age > 0.6:
			return false
		var way := _drinker() - from
		var far := maxf(way.length(), 0.3)
		var z := way / far
		var x := Vector3.UP.cross(z)
		x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
		g.transform = Transform3D(Basis(x, z.cross(x), z * far), from)   # as long as the gap, as wide as it was made
		return true)


## A thread 1 m long, bowed out to its own side; its length is stretched, its bow and width are not.
static func _strand(i: int) -> ArrayMesh:
	if not _strands.has(i):
		var pts := []
		var a := TAU * i / THREADS + 0.4
		for k in 19:
			var u := k / 18.0
			var out := sin(PI * u) * (0.28 + 0.16 * (i % 3)) + 0.07 * sin(TAU * 2.0 * u + i) * (1.0 - u)
			pts.append(Vector3(cos(a) * out, sin(a) * out * 0.6 + 0.35 * sin(PI * u), u))
		_strands[i] = FxKit.ribbon(pts, 0.06 if i % 2 else 0.11, 0.7)
	return _strands[i]


## Beads running along the stream, faster and faster, into the drinker.
func _beads(count: int) -> void:
	for i in count:
		var from := _mid + Vector3(randf_range(-1, 1), randf_range(-0.8, 0.9), randf_range(-1, 1)) * _half * 0.7
		var side := Vector3(randf_range(-1, 1), randf_range(-0.1, 0.9), randf_range(-1, 1)) * 0.7
		var born := randf_range(0.0, 0.2)
		var secs := DRINK_AT - PULL_AT + randf_range(-0.04, 0.1)
		var size := randf_range(0.14, 0.28)
		_puff(BEADS[i % 3], DEEP if i % 3 else ROSE, born + secs, func(age: float) -> Array:
			var u := clampf((age - born) / secs, 0.0, 1.0)
			return [from.lerp(_drinker(), u * u) + side * sin(PI * u), size * (1.0 - 0.4 * u), 0.95 * signf(u), 0.0])


## It arrives: a soft ring closes on the drinker and lifts.
func _drink() -> void:
	var at := _drinker()
	for k in 2:
		var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, ROSE, at + Vector3(0, -0.7 + 0.5 * k, 0))
		ring.scale = Vector3.ONE * (0.7 - 0.12 * k)
		FxKit.life(ring, 0.14 + 0.08 * k, 0.05, 0.3, 2.2, Vector3(0, 0.8, 0), 0.0, false, false)
	for i in 7:
		var a := TAU * i / 7.0
		_puff(CORE, ROSE, 0.55, func(age: float) -> Array:
			var u := age / 0.55
			return [_drinker() + Vector3(cos(a) * 0.45, -0.6 + 1.5 * u, sin(a) * 0.45), 0.24 * (1.0 - 0.5 * u), 0.8 * (1.0 - u), u * 0.6])


## The burst draws a wisp out of another enemy, into this one's stream.
func _sip(hit: Dictionary) -> void:
	var from: Vector3 = hit.at + Vector3(0, 0.8, 0)
	var line := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(from, _mid, 0.5, Vector3.ZERO, 12), 0.18, 0.8), FxKit.RIBBON, CORE, ROSE)
	_streak(line, 0.16, 0.03, 0.24)
	if hit.dead:
		_wither(hit.info, hit.at)


## A kill is left a grey husk: it folds in on itself and falls toward whoever drained it.
func _wither(info: Dictionary, feet: Vector3) -> void:
	if _husk == null:
		_husk = StandardMaterial3D.new()
		_husk.albedo_color = Color(0.56, 0.5, 0.55)
		_husk.roughness = 1.0
	var toward := _drinker() - feet
	toward.y = 0.0
	toward = toward.normalized()
	var fold := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(core.x - at.x, 0, core.z - at.z) * 2.0 + toward * randf_range(1.2, 2.6) + Vector3(0, randf_range(-0.5, 0.8), 0)
	_break_apart(info, feet, {"mat": _husk, "push": fold, "melt": 0.7})
