class_name SerpentBody
extends Node3D
## The Spire Leviathan's body (GDD 18, art README §5): one smooth tube rebuilt every frame
## along a curve from deep in its well, up out of the water and over to the back of its head,
## so the neck stretches and arcs as the head rises, lunges and lies stranded. A shader draws
## scale rows, a dark dorsal stripe, a pale banded belly and a line of aether photophores; ribbed
## sail fins ride the spine (spire_leviathan_coil.glb, ModelLibrary.coil_segment); foam rings
## mark where it breaks the water and droplet splashes fly when it breaches, dives or crashes.

const RINGS := 30
const SIDES := 14
const R_BASE := 1.15
const R_NECK := 0.74
const FINS := 6
const DEEP := 4.0

const SHADER := """
shader_type spatial;
uniform vec3 back_col : source_color = vec3(0.07, 0.19, 0.2);
uniform vec3 side_col : source_color = vec3(0.17, 0.4, 0.4);
uniform vec3 belly_col : source_color = vec3(0.8, 0.76, 0.62);
uniform vec3 glow_col : source_color = vec3(0.35, 0.85, 1.0);
uniform float glow = 1.0;
void fragment() {
	// UV.x runs along the body in metres, UV.y round it (0 and 1 on the spine, 0.5 the belly).
	float d = abs(UV.y - 0.5) * 2.0;   // 1 on the spine, 0 on the belly
	vec3 col = mix(belly_col, side_col, smoothstep(0.28, 0.42, d));
	col = mix(col, back_col, smoothstep(0.72, 0.9, d));
	// Scale rows: offset rows of rounded scales, darker at their rims.
	vec2 s = vec2(UV.x * 1.7, UV.y * 18.0);
	s.x += 0.5 * mod(floor(s.y), 2.0);
	vec2 f = fract(s) - 0.5;
	float scale = smoothstep(0.62, 0.3, length(f * vec2(1.0, 1.25)));
	col *= mix(0.72, 1.0, scale) * step(0.3, d) + (1.0 - step(0.3, d));
	// Belly plates: wide bands across the pale underside.
	float band = smoothstep(0.0, 0.12, fract(UV.x * 1.3)) * smoothstep(1.0, 0.85, fract(UV.x * 1.3));
	col *= mix(1.0, mix(0.78, 1.0, band), 1.0 - smoothstep(0.25, 0.32, d));
	// Photophores: a dotted line along each flank.
	float dots = 1.0 - smoothstep(0.12, 0.24, length(vec2(fract(UV.x * 0.9) - 0.5, (d - 0.5) * 5.0)));
	ALBEDO = col;
	ROUGHNESS = mix(0.32, 0.55, scale);
	SPECULAR = 0.55;
	EMISSION = glow_col * dots * glow * 2.2;
}
"""

var head: SpireLeviathan
var color := Color(0.2, 0.45, 0.6)

var _mesh := ArrayMesh.new()
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _fins: Array[Node3D] = []
var _foam: MeshInstance3D
var _foam_mat: StandardMaterial3D
var _foam_at := Vector3.ZERO
var _boiling := false
var _foam_on := false
var _t := 0.0
var _ctrl: Array = []        # the last curve's control points (kept to sink the body after death)
var _sink := -1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_mi = MeshInstance3D.new()
	_mi.mesh = _mesh
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	# The same colours as the head's slots (ModelLibrary._begin): main, dark, belly.
	_mat.set_shader_parameter("side_col", color)
	_mat.set_shader_parameter("back_col", color.darkened(0.6))
	_mat.set_shader_parameter("belly_col", color.lerp(Color(1.0, 0.95, 0.85), 0.45))
	_mi.material_override = _mat
	add_child(_mi)
	for i in FINS:
		var f := ModelLibrary.coil_segment(1.0, color.darkened(0.15), Enums.Element.WATER, true)
		add_child(f)
		_fins.append(f)
	_foam = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.85
	tor.outer_radius = 1.0
	tor.rings = 24
	tor.ring_segments = 6
	_foam.mesh = tor
	_foam_mat = StandardMaterial3D.new()
	_foam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_foam_mat.albedo_color = Color(0.85, 0.95, 1.0, 0.0)
	_foam.material_override = _foam_mat
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)


## Foam at a well: boiling (the tell, wide and churning) or the ring where the body goes in.
func foam_at(at: Vector3, boiling: bool) -> void:
	_foam_at = at
	_boiling = boiling
	_foam_on = true


func _process(delta: float) -> void:
	_t += delta
	if _sink >= 0.0:
		_sink += delta
		for i in _ctrl.size():
			_ctrl[i] += Vector3(0, -delta * (1.2 + 0.8 * i), 0)
		_rebuild(_ctrl)
		_foam_mat.albedo_color.a = maxf(0.0, 0.5 - _sink * 0.2)
		if _sink > 3.0:
			queue_free()
		return
	if not is_instance_valid(head) or not head.is_inside_tree():
		return
	var ctrl := _control_points()
	_ctrl = ctrl
	_rebuild(ctrl)
	_update_foam(delta, ctrl)
	_mat.set_shader_parameter("glow", 0.35 if head.crown_broken else 1.0)


func _control_points() -> Array:
	var anchor := head.body_anchor()
	var lift := head.head_lift()
	var back := head.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var neck := head.global_position + Vector3(0, 1.3 + lift, 0) + back * 0.9
	var flat := Vector3(neck.x - anchor.x, 0, neck.z - anchor.z)
	var reach := flat.length()
	var top := maxf(neck.y, 0.6) + 1.2 + reach * 0.18
	var p0 := anchor + Vector3(0, -DEEP, 0) - flat.normalized() * 0.6
	var p1 := anchor + Vector3(0, top, 0) - flat.normalized() * 0.4
	var p2 := neck + back * minf(2.2, 0.8 + reach * 0.25) + Vector3(0, 0.7, 0)
	return [p0, p1, p2, neck]


static func bezier(c: Array, t: float) -> Vector3:
	var u := 1.0 - t
	return c[0] * u * u * u + c[1] * 3.0 * u * u * t + c[2] * 3.0 * u * t * t + c[3] * t * t * t


static func bezier_tangent(c: Array, t: float) -> Vector3:
	var u := 1.0 - t
	return ((c[1] - c[0]) * 3.0 * u * u + (c[2] - c[1]) * 6.0 * u * t + (c[3] - c[2]) * 3.0 * t * t).normalized()


func _rebuild(c: Array) -> void:
	_mesh.clear_surfaces()
	var neck: Vector3 = c[3]
	visible = neck.y > -2.4
	if not visible:
		return
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	# Parallel-transported frame: the spine faces away from the head where the body rises out
	# of the water, and turns to face up as it arches over.
	var t0 := bezier_tangent(c, 0.0)
	var away: Vector3 = c[0] - Vector3(neck.x, c[0].y, neck.z)
	var n := (away - t0 * away.dot(t0)).normalized()
	if n.length() < 0.5:
		n = Vector3.FORWARD
	var dist := 0.0
	var prev: Vector3 = c[0]
	var frames: Array = []
	for i in RINGS:
		var t := float(i) / (RINGS - 1)
		var p := bezier(c, t)
		var along := bezier_tangent(c, t)
		n = (n - along * n.dot(along)).normalized()
		dist += p.distance_to(prev)
		prev = p
		var r := lerpf(R_BASE, R_NECK, smoothstep(0.45, 1.0, t)) * (1.0 + 0.04 * sin(t * 18.0 + _t * 2.0))
		frames.append([p, along, n, r, t])
		var b := along.cross(n)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var dir := n * cos(a) + b * sin(a)
			verts.append(p + dir * r - global_position)
			norms.append(dir)
			uvs.append(Vector2(dist, float(k) / SIDES))
	for i in RINGS - 1:
		for k in SIDES:
			var a := i * (SIDES + 1) + k
			var b2 := a + SIDES + 1
			idx.append_array([a, b2, a + 1, a + 1, b2, b2 + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Sail fins along the spine, raked back toward the tail, only where the body is above water.
	for i in _fins.size():
		var fr: Array = frames[int(lerpf(RINGS * 0.38, RINGS - 3, float(i) / (_fins.size() - 1)))]
		var f := _fins[i]
		var up: Vector3 = fr[2]
		var fwd: Vector3 = fr[1]
		var side := fwd.cross(up).normalized()
		var s: float = fr[3] * (1.0 - 0.08 * i)
		f.global_transform = Transform3D(Basis(side, up, -fwd).scaled(Vector3.ONE * s), fr[0] + up * fr[3] * 0.78)
		f.visible = fr[0].y + up.y * fr[3] > 0.1


func _update_foam(delta: float, c: Array) -> void:
	var surfaced := not head.is_submerged() and (c[3] as Vector3).y > 0.0
	if surfaced:
		_foam_at = head.body_anchor()
		_boiling = false
		_foam_on = true
	var want := 0.0
	if _foam_on:
		want = 0.75 if _boiling else 0.45
	var col := _foam_mat.albedo_color
	col.a = move_toward(col.a, want, delta * 2.5)
	_foam_mat.albedo_color = col
	var r := (2.1 + 0.25 * sin(_t * 9.0)) if _boiling else 1.35 + 0.08 * sin(_t * 3.0)
	_foam.global_position = Vector3(_foam_at.x, 0.12, _foam_at.z)
	_foam.scale = Vector3(r, 1.0 + (0.6 if _boiling else 0.0), r)
	_foam.visible = col.a > 0.01
	if _boiling and int(_t * 20.0) % 3 == 0:
		splash(_foam_at + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 0.25)


## A burst of spray: droplets flung up and out that fall back.
func splash(at: Vector3, size: float) -> void:
	if not is_inside_tree():
		return
	var s := Splash.new()
	s.count = int(8 + 14 * size)
	s.power = 4.0 + 4.0 * size
	get_parent().add_child(s)
	s.global_position = Vector3(at.x, 0.2, at.z)


func sink() -> void:
	_sink = 0.0
	if _ctrl.is_empty():
		queue_free()


class Splash extends Node3D:
	var count := 12
	var power := 6.0
	var _drops: Array = []
	var _life := 0.0
	static var _mesh: SphereMesh
	static var _mat: StandardMaterial3D

	func _ready() -> void:
		if _mesh == null:
			_mesh = SphereMesh.new()
			_mesh.radius = 0.09
			_mesh.height = 0.18
			_mesh.radial_segments = 6
			_mesh.rings = 3
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.albedo_color = Color(0.82, 0.93, 1.0)
		for i in count:
			var m := MeshInstance3D.new()
			m.mesh = _mesh
			m.material_override = _mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			var a := randf() * TAU
			var out := randf_range(0.3, 1.0) * power * 0.45
			_drops.append([m, Vector3(sin(a) * out, randf_range(0.6, 1.0) * power, cos(a) * out)])

	func _process(delta: float) -> void:
		_life += delta
		for d in _drops:
			d[1].y -= 20.0 * delta
			d[0].position += d[1] * delta
			d[0].scale = Vector3.ONE * maxf(0.05, 1.0 - _life * 0.9)
		if _life > 1.1:
			queue_free()
