class_name ToadTongue
extends MeshInstance3D
## A great toad's tongue (step 391): a wet, tapering muscle from the mouth to a fat sticky tip. One mesh posed by its shader:
## `pose(mouth, tip)` moves it every tick and builds nothing. `slack` lets it droop and wave; 0 is pulled taut.

const SEGS := 28
const SIDES := 10

static var _mesh: ArrayMesh
static var _shader: Shader

var _sm: ShaderMaterial


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = _tube()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_sm = ShaderMaterial.new()
	_sm.shader = _shader
	material_override = _sm
	custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))   # the shader moves the points: the mesh's own box is no guide
	visible = false


## World points. `width` is its radius at the mouth.
func pose(mouth: Vector3, tip: Vector3, slack: float = 0.0, width: float = 0.42) -> void:
	if not is_inside_tree():
		return
	global_transform = Transform3D(Basis.IDENTITY, mouth)
	var to := tip - mouth
	visible = to.length() > 0.3
	_sm.set_shader_parameter(&"tip", to if to.length() > 0.01 else Vector3(0, 0, 0.01))
	_sm.set_shader_parameter(&"slack", slack)
	_sm.set_shader_parameter(&"width", width)


static func _tube() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		for s in SIDES + 1:
			var a := TAU * s / SIDES
			v.append(Vector3(cos(a), sin(a), float(i) / SEGS))
			n.append(Vector3(cos(a), sin(a), 0.0))
	var row := SIDES + 1
	for i in SEGS:
		for s in SIDES:
			var p := i * row + s
			idx.append_array([p, p + 1, p + row, p + 1, p + row + 1, p + row])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


const CODE := "
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tip = vec3(0.0, 0.0, 1.0);
uniform float slack = 0.0;
uniform float width = 0.42;
varying float along;
varying float belly;
void vertex() {
	float t = VERTEX.z;
	along = t;
	belly = VERTEX.y;
	vec3 f = normalize(tip);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f) + vec3(0.0001, 0.0, 0.0));
	vec3 u = cross(f, r);
	float arc = sin(t * PI);
	vec3 c = tip * t + r * sin(t * 9.0 - TIME * 16.0) * arc * 0.35 * slack - vec3(0.0, 1.0, 0.0) * arc * 0.9 * slack;
	// Thick at the root, thin along its length, a fat pad at the end that closes to a point.
	float w = width * mix(1.0, 0.5, smoothstep(0.0, 0.55, t));
	w += width * 0.75 * smoothstep(0.86, 0.95, t);
	w *= sqrt(clamp((1.0 - t) * 22.0, 0.0, 1.0));
	vec3 n = r * VERTEX.x + u * VERTEX.y;
	VERTEX = c + n * w;
	NORMAL = n;
}
void fragment() {
	float ridges = 0.5 + 0.5 * sin(along * 130.0);
	vec3 top = vec3(0.42, 0.05, 0.1);
	vec3 under = vec3(0.2, 0.02, 0.07);
	ALBEDO = mix(under, top, smoothstep(-0.6, 0.5, belly)) * mix(0.7, 1.0, ridges);
	ROUGHNESS = 0.22;
	SPECULAR = 0.7;
	RIM = 0.4;
	RIM_TINT = 0.4;
}
"
