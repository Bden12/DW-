class_name WaveRing
extends MeshInstance3D
## A ring of force standing on the floor at a radius (step 386): the Lunarch's tide rolling out, the lines of a gravity well
## drawing in, the shock of a roar or a landing. One mesh, posed by its shader: `pose` moves it every tick and builds nothing.
## The band drawn is `half_w` either side of `radius`, so a move that hurts on a band draws the band that hurts. `edge` colours
## its outer foot (red where touching it costs you), `crest` its body.

const SEGS := 72
const ACROSS := 8

static var _mesh: ArrayMesh
static var _shader: Shader

var radius := 0.0
var _sm: ShaderMaterial


static func make(crest: Color, edge: Color, half_w: float, height: float) -> WaveRing:
	var w := WaveRing.new()
	w._sm.set_shader_parameter(&"crest_col", crest)
	w._sm.set_shader_parameter(&"edge_col", SignalPalette.map_signal(edge))
	w._sm.set_shader_parameter(&"half_w", half_w)
	w._sm.set_shader_parameter(&"height", height)
	return w


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _strip()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_sm = ShaderMaterial.new()
	_sm.shader = _shader
	material_override = _sm
	custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 6, 40))   # the shader moves the points: the mesh's own box is no guide
	pose(0.0, 0.0)


## Breaks the crest into `n` tongues (at most a third of SEGS, or they blur).
func set_strokes(n: int) -> void:
	_sm.set_shader_parameter(&"strokes", float(n))


func pose(p_radius: float, alpha: float) -> void:
	radius = p_radius
	_sm.set_shader_parameter(&"radius", p_radius)
	_sm.set_shader_parameter(&"alpha", alpha)
	visible = alpha > 0.01


## One shock of it: runs from `r0` to `r1` in `seconds`, thinning, and frees itself. Looks only; nothing is hurt by it.
static func pulse(parent: Node, at: Vector3, r0: float, r1: float, seconds: float, col: Color, height: float = 0.35) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var w := make(col, col, 0.55, height)
	parent.add_child(w)
	w.global_position = Vector3(at.x, at.y + 0.05, at.z)
	w.pose(r0, 1.0)
	var tw := w.create_tween()
	tw.tween_method(func(k: float): w.pose(lerpf(r0, r1, 1.0 - (1.0 - k) * (1.0 - k)), (1.0 - k) * 0.9), 0.0, 1.0, seconds)
	tw.tween_callback(w.queue_free)


## A unit circle of points, ACROSS strips deep: UV.x runs round it, UV.y across the band.
static func _strip() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var a := TAU * i / SEGS
		for j in ACROSS + 1:
			v.append(Vector3(cos(a), 0.0, sin(a)))
			uv.append(Vector2(float(i) / SEGS, float(j) / ACROSS))
	var row := ACROSS + 1
	for i in SEGS:
		for j in ACROSS:
			var p := i * row + j
			idx.append_array([p, p + row, p + 1, p + 1, p + row, p + row + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float radius = 1.0;
uniform float half_w = 0.6;
uniform float height = 0.6;
uniform float alpha = 1.0;
uniform float strokes = 0.0;   // > 0: the crest stands in this many separate tongues (a struck bell's ring), so its shape tells it from the others
uniform vec4 crest_col : source_color = vec4(0.45, 0.85, 0.95, 1.0);
uniform vec4 edge_col : source_color = vec4(1.0, 0.1, 0.05, 1.0);
varying float crest;
varying float across;
void vertex() {
	across = UV.y * 2.0 - 1.0;
	float r = max(radius + across * half_w, 0.0);
	crest = pow(clamp(1.0 - abs(across - 0.25) / 1.25, 0.0, 1.0), 1.6) * step(0.001, UV.y) * step(UV.y, 0.999);
	float ripple = 0.86 + 0.14 * sin(UV.x * 6.28318 * 18.0 + TIME * 9.0);
	float tongue = strokes > 0.5 ? smoothstep(-0.35, 0.35, cos(UV.x * 6.28318 * strokes)) : 1.0;
	crest *= mix(0.18, 1.0, tongue);
	VERTEX = vec3(VERTEX.x * r, crest * height * ripple, VERTEX.z * r);
}
void fragment() {
	vec3 c = mix(crest_col.rgb, vec3(1.0), smoothstep(0.72, 1.0, crest) * 0.7);
	float foot = smoothstep(0.55, 0.8, across);
	ALBEDO = mix(c, edge_col.rgb, foot);
	ALPHA = alpha * max(mix(0.12, 0.85, crest), foot * 0.85);
}
"
