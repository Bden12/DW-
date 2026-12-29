class_name SlagFx
extends ComboFx
## Step 603: Slag's moment, the heavy, slow one: the enemy's surface melts from the top down and sags, then it pours off
## and spreads along the ground in thick, overlapping pools to 3 m, toward each enemy it scalds, and goes dark as it cools.
## Overload blasts and sparks; this only flows. Gold to black, never red. One it killed sinks into its own puddle.

const POUR_AT := 0.2
const FLOW := 0.42              # seconds the pools take to reach their end
const COOLS := 0.75             # seconds from gold to crust
const CORE := Color(1.0, 0.94, 0.62)
const GOLD := Color(0.98, 0.7, 0.16)
const CRUST := Color(0.13, 0.11, 0.1)
const CRUST_EDGE := Color(0.24, 0.19, 0.15)
const LUMPS := [Color(0.96, 0.72, 0.22), Color(0.4, 0.27, 0.13), Color(0.16, 0.13, 0.12)]

static var _molten: StandardMaterial3D
static var _pools: Array[ArrayMesh] = []


func _start() -> void:
	life = 2.6
	_hold_dead()
	if _model_of(_info) != null:
		var top := _mid + Vector3(0, _half.y, 0)
		var mat := _skin_material(Color(0.95, 0.66, 0.16, 0.6), CORE, GOLD, top, 0.4)
		mat.set_shader_parameter(&"creep", 1.0)
		mat.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, mat)
		var far := _half.y * 2.0 + _half.x
		move(func(age: float) -> bool:
			var u := clampf(age / POUR_AT, 0.0, 1.0)
			mat.set_shader_parameter(&"front", far * u)
			mat.set_shader_parameter(&"swell", 0.05 * u)
			mat.set_shader_parameter(&"fade", clampf((POUR_AT + 0.4 - age) / 0.4, 0.0, 1.0))
			if age >= POUR_AT + 0.4:
				_shed(skins)
			return age < POUR_AT + 0.4)
	at_time(POUR_AT, _pour)


func _pour() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.08, "trauma": 0.36, "light": Color(1.0, 0.76, 0.34),
		"energy": 2.6, "reach": 6.0})
	var wide := maxf(_half.x, _half.z)
	ImpactFeel.mark(get_parent(), to_global(feet), wide + 1.2, FxMarks.mark(&"blot"), Color(0.07, 0.06, 0.05, 0.88), 2.4)
	var reach := float(Tuning.REACTIONS[&"slag"].radius)
	# One big pool under it, a run of smaller ones toward each enemy it scalds, and a few more round the rest.
	_pool(feet, wide + 0.75, 0.0)
	var taken := []
	for hit in _hits:
		if hit.splash:
			var way := Vector3(hit.at.x - feet.x, 0, hit.at.z - feet.z)
			taken.append(atan2(way.z, way.x))
			_spill(feet, way, wide)
			at_time(POUR_AT + FLOW * 0.8, _scald.bind(hit, true))
		else:
			at_time(POUR_AT + Vector2(hit.at.x, hit.at.z).length() / 12.0, _scald.bind(hit, false))
	for i in 5:
		var a := TAU * i / 5.0 + randf_range(-0.3, 0.3)
		if taken.all(func(b: float) -> bool: return absf(angle_difference(a, b)) > 0.6):
			_spill(feet, Vector3(cos(a), 0, sin(a)) * reach * randf_range(0.5, 0.85), wide)
	_slop(_mid, 22, wide)
	_reach_line(_radius, CORE, GOLD, 0.35, 0.25)
	if _dead:
		_sink(_info, Vector3.ZERO)


## Pools that well up one after another along `way`, each running into the last.
func _spill(feet: Vector3, way: Vector3, wide: float) -> void:
	var far := way.length()
	var dir := way / maxf(far, 0.01)
	var side := Vector3(-dir.z, 0, dir.x)
	var d := wide + 0.55
	while d < far + 0.2:
		var u := clampf(d / maxf(far, 0.01), 0.0, 1.0)
		_pool(feet + dir * d + side * randf_range(-0.22, 0.22), randf_range(0.55, 0.8) * (1.15 - 0.3 * u), FLOW * u * u * 0.8)
		d += 0.5


## One flat, lobed pool: it wells up, goes from gold to crust from its rim inward, and is gone.
func _pool(at: Vector3, size: float, after: float) -> void:
	if _pools.is_empty():
		for i in 4:
			_pools.append(_lobed())
	var mi := FxKit.part(self, _pools[randi() % 4], FxKit.RIBBON, CORE, GOLD, Vector3(at.x, 0.05 + randf() * 0.025, at.z))
	mi.rotation.y = randf() * TAU
	mi.visible = false
	var ref: WeakRef = weakref(mi)
	move(func(age: float) -> bool:
		var g = ref.get_ref()
		if g == null:
			return false
		var lit := age - after
		var u := clampf(lit / 0.3, 0.0, 1.0)
		var cold := clampf((lit - 0.1) / COOLS, 0.0, 1.0)
		var gone := clampf((lit - 0.1 - COOLS) / 0.7, 0.0, 1.0)
		g.visible = lit > 0.0 and gone < 1.0
		g.scale = Vector3.ONE * maxf(size * (1.0 - (1.0 - u) * (1.0 - u)), 0.01)
		g.set_instance_shader_parameter(&"core_color", CORE.lerp(CRUST_EDGE, cold))
		g.set_instance_shader_parameter(&"edge_color", GOLD.lerp(CRUST, minf(cold * 1.6, 1.0)))
		g.set_instance_shader_parameter(&"alpha", 0.9)
		g.set_instance_shader_parameter(&"erode", gone * 0.95)
		return gone < 1.0)


## A flat pool of radius about 1 with a round, uneven rim: thick in the middle (UV.y 0.5), thin at the edge (0).
static func _lobed() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := randf() * TAU
	var rim := func(i: int) -> Vector3:
		var a := TAU * i / 40.0
		var r := 1.0 + 0.1 * sin(a * 3.0 + p) + 0.06 * sin(a * 5.0 - p * 2.0)
		return Vector3(cos(a) * r, 0, sin(a) * r)
	for i in 40:
		for v: Array in [[Vector3.ZERO, 0.5], [rim.call(i), 0.0], [rim.call(i + 1), 0.0]]:
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()


## Heavy lumps that drop off it, land with no bounce and lie there.
func _slop(at: Vector3, count: int, wide: float) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.1, 0.24)
		var bit := debris.chunk(at + Vector3(cos(a) * wide * 0.8, randf_range(-0.2, 0.5), sin(a) * wide * 0.8),
			Vector3(cos(a), 0, sin(a)) * randf_range(0.8, 3.0) + Vector3(0, randf_range(0.2, 2.0), 0),
			Vector3(s, s * 0.55, s), LUMPS[i % 3], 0.0, randf_range(0.8, 1.3), 0.6)
		if bit:
			bit.gravity = 26.0
			bit.bounce = 0.0
			bit.spin = 2.0


## It washes over an enemy's feet.
func _scald(hit: Dictionary, full: bool) -> void:
	var at: Vector3 = hit.at
	for i in (6 if full else 3):
		var a := TAU * i / 6.0 + randf()
		var from := at + Vector3(cos(a), 0, sin(a)) * 0.35 + Vector3(0, 0.1, 0)
		var size := randf_range(0.35, 0.6)
		_puff(CORE, GOLD, 0.4, func(age: float) -> Array:
			var u := age / 0.4
			return [from + Vector3(cos(a), 0, sin(a)) * 0.3 * u + Vector3(0, 0.7 * sin(PI * u * 0.7), 0), size * (1.0 - 0.4 * u), 0.85, u * u])
	if full:
		_slop(at + Vector3(0, 0.6, 0), 5, 0.3)
	if hit.dead:
		_sink(hit.info, at)


## A kill melts where it stands: it goes down, not out.
func _sink(info: Dictionary, feet: Vector3) -> void:
	if _molten == null:
		_molten = StandardMaterial3D.new()
		_molten.albedo_color = Color(0.5, 0.33, 0.1)
		_molten.roughness = 0.4
		_molten.emission_enabled = true
		_molten.emission = Color(1.0, 0.68, 0.18)
		_molten.emission_energy_multiplier = 0.35
	var before := debris.parts.size()
	var down := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(at.x - core.x, 0, at.z - core.z) * 0.8 + Vector3(0, randf_range(-1.6, -0.6), 0)
	var turn := func(_side: int) -> Array:
		return [Vector3.UP, randf_range(-0.5, 0.5)]
	if not _break_apart(info, feet, {"mat": _molten, "push": down, "turn": turn, "melt": 0.25}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 6.0
		bit.bounce = 0.0
	_slop(feet + Vector3(0, 0.6, 0), 10, 0.5)
