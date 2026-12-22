class_name LightBeam
extends Node3D
## One beam of light along a polyline (step 386; region 4's Sun kit): a hot core in a soft additive glow, a flare on every
## bounce and one where it ends. The Sunlens, the sun-eyes and the Solarch's Corona Beam all draw with it, so sunlight looks
## the same wherever it comes from. It is drawn exactly where the path runs (world points in, no offsets of its own), so what
## you see is what hits. Pieces are pooled: `set_path` can be called every frame and builds nothing once the pool is warm.
## `FloorDashes` below is its warning twin: the same path as dashes lying on the floor.

const SUN := Color(1.0, 0.86, 0.45)

var color := SUN
var core_r := 0.07
var glow_r := 0.26
## 0..1: scales the beam's brightness (a fade in or out); 0 hides it.
var strength := 1.0

static var _rod: CylinderMesh
static var _ball: SphereMesh

var _segs: Array = []      # [{core, glow}]
var _flares: Array = []
var _core_mat: StandardMaterial3D
var _glow_mat: ShaderMaterial
var _flare_mat: ShaderMaterial
static var _soft: Shader


static func make(p_color: Color = SUN, p_core: float = 0.07, p_glow: float = 0.26) -> LightBeam:
	var b := LightBeam.new()
	b.color = p_color
	b.core_r = p_core
	b.glow_r = p_glow
	return b


func _init() -> void:
	top_level = true   # its points are world points, whatever it hangs from
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func _materials() -> void:
	if _core_mat != null:
		return
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.albedo_color = color.lerp(Color.WHITE, 0.65)
	_core_mat.disable_receive_shadows = true
	_glow_mat = _soft_mat(color)
	_flare_mat = _soft_mat(color.lerp(Color.WHITE, 0.3))


## Light round the core: bright where you look straight through it, nothing at its rim, so it has no edge.
static func _soft_mat(c: Color) -> ShaderMaterial:
	if _soft == null:
		_soft = Shader.new()
		_soft.code = "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 0.5;
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = col.rgb;
	ALPHA = power * f * f * f;
}
"
	var m := ShaderMaterial.new()
	m.shader = _soft
	m.set_shader_parameter(&"col", c)
	return m


static func _meshes() -> void:
	if _rod != null:
		return
	_rod = CylinderMesh.new()   # a unit rod along Y, scaled to each leg
	_rod.top_radius = 1.0
	_rod.bottom_radius = 1.0
	_rod.height = 1.0
	_rod.radial_segments = 10
	_rod.rings = 1
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 14
	_ball.rings = 7


func _piece(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Where a unit rod must stand to run from `a` to `b` with radius `r`.
static func rod_transform(a: Vector3, b: Vector3, r: float) -> Transform3D:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return Transform3D(Basis().scaled(Vector3(r, 0.001, r)), a)
	var y := d / length
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x * r, d, x.cross(y) * r), (a + b) * 0.5)


## Draws the beam along `pts` (world points). `pulse` 0..1 swells the glow a little (a heartbeat, a hit).
func set_path(pts: PackedVector3Array, pulse: float = 0.0) -> void:
	var n := pts.size() - 1
	visible = n >= 1 and strength > 0.01
	if not visible:
		return
	_meshes()
	_materials()
	_core_mat.albedo_color.a = strength
	_glow_mat.set_shader_parameter(&"power", 0.6 * strength)
	_flare_mat.set_shader_parameter(&"power", 0.8 * strength)
	while _segs.size() < n:
		_segs.append({"core": _piece(_rod, _core_mat), "glow": _piece(_rod, _glow_mat)})
		_flares.append(_piece(_ball, _flare_mat))
	var swell := 1.0 + 0.35 * pulse
	for i in _segs.size():
		var on := i < n
		_segs[i].core.visible = on
		_segs[i].glow.visible = on
		_flares[i].visible = on
		if not on:
			continue
		_segs[i].core.global_transform = rod_transform(pts[i], pts[i + 1], core_r)
		_segs[i].glow.global_transform = rod_transform(pts[i], pts[i + 1], glow_r * swell)
		var fr := glow_r * (1.5 if i == n - 1 else 1.15) * swell
		_flares[i].global_transform = Transform3D(Basis().scaled(Vector3.ONE * fr), pts[i + 1])


## Another colour, same beam (the Sovereign's tether takes its ring's).
func tint(c: Color) -> void:
	if c == color:
		return
	color = c
	_materials()
	_core_mat.albedo_color = c.lerp(Color.WHITE, 0.65)
	_glow_mat.set_shader_parameter(&"col", c)
	_flare_mat.set_shader_parameter(&"col", c.lerp(Color.WHITE, 0.3))


func clear() -> void:
	visible = false


## The segments drawn now (tests).
func legs() -> int:
	return _segs.filter(func(s): return s.core.visible).size() if visible else 0
