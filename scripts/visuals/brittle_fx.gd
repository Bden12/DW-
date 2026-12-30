class_name BrittleFx
extends ComboFx
## Step 606: Brittle's moment, the clean one: a thin shell of ice takes the enemy, one straight fracture runs across it
## (tink), it holds for a beat, and then the top half slides off the bottom half along the cut. Shatter bursts in every
## direction; this is a single line and two pieces. On a reeling enemy, where it hits harder, the cut is bolder and
## throws far more splinters. A boss gets the line and the chips, not the shell. One it killed is cut the same way.

const TINK_AT := 0.05
const SLIP_AT := 0.22
const PALE := Color(0.93, 0.99, 1.0)
const ICE := Color(0.5, 0.82, 1.0)
const DEEP := Color(0.24, 0.52, 0.8)
const TILT := 0.5               # radians the cut leans

static var _halves: Array[ArrayMesh] = []   # below the cut, above it
static var _shell_mat: ShaderMaterial

var _shells: Array[MeshInstance3D] = []
var _along := Vector3.RIGHT     # down the cut
var _normal := Vector3.UP       # out of the cut, toward the upper half


func _start() -> void:
	life = 2.2
	_hold_dead()
	var right: Vector3 = _view_axes()[0]
	_along = (right * cos(TILT) - Vector3.UP * sin(TILT)).normalized()
	_normal = (right * sin(TILT) + Vector3.UP * cos(TILT)).normalized()
	if not _big:
		_close(right)
	at_time(TINK_AT, _line)
	at_time(SLIP_AT, _slip)


## The two halves of one shell, met along the cut.
func _close(right: Vector3) -> void:
	if _halves.is_empty():
		_halves = _cut_block()
	if _shell_mat == null:
		_shell_mat = ShaderMaterial.new()
		_shell_mat.shader = load("res://scripts/visuals/shaders/fx_ice.gdshader")
	var yaw := atan2(-right.z, right.x)
	var full := Vector3(maxf(_half.x, _half.z), _half.y, maxf(_half.x, _half.z)) * 1.18
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _halves[i]
		mi.material_override = _shell_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter(&"alpha", 0.16)
		add_child(mi)
		mi.position = _mid
		mi.rotation.y = yaw
		mi.scale = full * 0.8
		mi.create_tween().tween_property(mi, "scale", full, 0.05).set_ease(Tween.EASE_OUT)
		_shells.append(mi)


## One straight, hair-thin line across the body, on the side that faces the camera.
func _line() -> void:
	var reach := maxf(_half.x, _half.y) * 1.35 + 0.2
	var at := _mid + _to_eye() * (_half.length() * 0.75 + 0.25)
	for k in 2:
		var cut := FxKit.part(self, FxKit.ribbon([at - _along * reach, at, at + _along * reach],
			(0.2 if k == 0 else 0.07) * (1.7 if strong else 1.0), 0.7), FxKit.RIBBON, ICE if k == 0 else PALE, DEEP if k == 0 else ICE)
		_streak(cut, 0.045, SLIP_AT - TINK_AT + 0.02, 0.22)
	# A glint where it starts.
	_puff(PALE, ICE, 0.14, func(age: float) -> Array:
		return [at - _along * reach * 0.9, 0.5 * (1.0 - age / 0.14), 0.95, 0.0])


func _slip() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.13 if strong else 0.1, "trauma": 0.46 if strong else 0.36,
		"light": Color(0.7, 0.9, 1.0), "energy": 3.6 if strong else 2.8, "reach": 6.5})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.5, 1.2), FxMarks.mark(&"fissure"), Color(0.1, 0.2, 0.3, 0.8))
	var floor_drop := _mid.y
	for i in _shells.size():
		var ref: WeakRef = weakref(_shells[i])
		var from := _shells[i].position
		var turn := _shells[i].rotation
		var slide := _along if i == 1 else Vector3.ZERO
		var axis := _along.cross(_normal).normalized()
		move(func(age: float) -> bool:
			var g = ref.get_ref()
			if g == null:
				return false
			var u := clampf(age / 0.55, 0.0, 1.0)
			# The top slides along the cut, then falls; the bottom only settles.
			var fall := maxf(age - 0.12, 0.0)
			g.position = from + slide * (1.9 * u * u + 0.25 * minf(age / 0.05, 1.0)) - Vector3(0, minf(7.0 * fall * fall, floor_drop * 0.55) if i == 1 else 0.0, 0)
			g.rotation = turn
			g.rotate(axis, -0.7 * u * u if i == 1 else 0.0)
			g.set_instance_shader_parameter(&"alpha", maxf(0.16 * (1.0 - clampf((age - 0.3) / 0.35, 0.0, 1.0)), 0.0))
			if age >= 0.62:
				g.queue_free()
				return false
			return true)
	_splinters(_mid, 34 if strong else 14)
	_reach_line(_radius, PALE, ICE, 0.16, 0.25)
	for hit in _hits:
		at_time(SLIP_AT + Vector2(hit.at.x, hit.at.z).length() / 26.0, _nick.bind(hit))
	if _dead:
		_part_ways(_info, Vector3.ZERO)


## Thin splinters thrown off along the cut, both ways, and nowhere else.
func _splinters(at: Vector3, count: int) -> void:
	for i in count:
		var way := _along * (1.0 if i % 2 else -1.0)
		var s := randf_range(0.05, 0.11) * (1.3 if strong else 1.0)
		var bit := debris.chunk(at + _along * randf_range(-0.7, 0.7) * _half.x, way * randf_range(2.5, 7.5) + _normal * randf_range(0.3, 2.2)
			+ Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6)), Vector3(s, s * 0.35, s * 2.4), [PALE, ICE, DEEP][i % 3], 0.0,
			randf_range(0.5, 0.95), 0.35)
		if bit:
			bit.spin = randf_range(4.0, 9.0)


## Another enemy in the burst: one short line of its own.
func _nick(hit: Dictionary) -> void:
	var at: Vector3 = hit.at + Vector3(0, 0.75, 0) + _to_eye() * 0.8
	var cut := FxKit.part(self, FxKit.ribbon([at - _along * 0.6, at, at + _along * 0.6], 0.13, 0.8), FxKit.RIBBON, PALE, ICE)
	_streak(cut, 0.04, 0.08, 0.25)
	_splinters(at, 4)
	if hit.dead:
		_part_ways(hit.info, hit.at)


## A kill: in two along the cut, the upper part sliding off the lower.
func _part_ways(info: Dictionary, feet: Vector3) -> void:
	var n := _normal
	var along := _along
	var above := _half.y * 0.25   # a body's parts sit high in its box: cut at the middle and nothing stays below
	var side := func(at: Vector3, core: Vector3) -> int:
		return 1 if (at - core).dot(n) > above else 0
	var push := func(_at: Vector3, _core: Vector3, _size: Vector3, group: int) -> Vector3:
		return along * 3.2 + n * 1.6 if group == 1 else -along * 1.5
	var turn := func(group: int) -> Array:
		return [along.cross(n).normalized(), -3.4 if group == 1 else 1.0]
	_break_apart(info, feet, {"group": side, "push": push, "turn": turn, "melt": 0.8, "inner": inner_of(Color(0.7, 0.9, 1.0), Color(0.3, 0.6, 0.85))})


## FxKit's rough block of ice, its faces shared out to the two sides of the cut.
static func _cut_block() -> Array[ArrayMesh]:
	var verts: PackedVector3Array = FxKit.ice_block().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var index: Variant = FxKit.ice_block().surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var order: Array = Array(index) if index != null and not (index as PackedInt32Array).is_empty() else range(verts.size())
	var n := Vector3(sin(TILT), cos(TILT), 0.0)
	var tools := [SurfaceTool.new(), SurfaceTool.new()]
	for st: SurfaceTool in tools:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
	for i in range(0, order.size(), 3):
		var tri := [verts[order[i]], verts[order[i + 1]], verts[order[i + 2]]]
		var above: bool = ((tri[0] + tri[1] + tri[2]) as Vector3).dot(n) > 0.0
		for v: Vector3 in tri:
			(tools[1 if above else 0] as SurfaceTool).add_vertex(v)
	var out: Array[ArrayMesh] = []
	for st: SurfaceTool in tools:
		st.generate_normals()
		out.append(st.commit())
	return out
