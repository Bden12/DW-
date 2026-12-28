class_name ShellPlate
extends Node3D
## Step 311 (PLAN-region4 R4-06): the Starshell Sentinel's shell, torn off by the Starhook's pull. A light object
## (group `hook_light`, the pull's other kind of target): it flies to the puller's feet in FLY_TIME s, rests,
## and fades after `life` s as the shell regrows. It is scenery: it never hurts and never blocks.

const GROUP := &"hook_light"
const FLY_TIME := 0.35

var _from := Vector3.ZERO
var _puller: Node3D
var _t := 0.0
var _life := 4.0
var landed := false
static var _shell: ArrayMesh


static func fly(parent: Node, from: Vector3, puller: Node3D, life: float) -> ShellPlate:
	var p := ShellPlate.new()
	p._from = from
	p._puller = puller
	p._life = life
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	add_to_group(GROUP)
	var m := MeshInstance3D.new()
	m.mesh = shell_mesh()
	m.material_override = shell_material()
	add_child(m)


## A curved plate of star-glass with raised ribs, about 0.9 m across (step 558: it was a flat box; the Starhook's film shows it close).
static func shell_mesh() -> ArrayMesh:
	if _shell != null:
		return _shell
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 6
	var cols := 24
	for y in rows:
		for x in cols:
			var q := [_dome(y, x, rows, cols), _dome(y, x + 1, rows, cols), _dome(y + 1, x, rows, cols), _dome(y + 1, x + 1, rows, cols)]
			for v in [q[0], q[1], q[3], q[0], q[3], q[2]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	_shell = st.commit()
	return _shell


static func _dome(y: int, x: int, rows: int, cols: int) -> Vector3:
	var down := 1.25 * y / rows
	var round_ := TAU * x / cols
	var r := 1.0 + (0.06 if x % 4 == 0 and y > 0 else 0.0) + (0.05 * sin(round_ * 3.0) if y == rows else 0.0)
	return Vector3(sin(down) * cos(round_) * 0.5, (cos(down) - 0.6) * 0.42, sin(down) * sin(round_) * 0.42) * r


## Takes the star-glass off a Sentinel's back (the soft hide under it shows), or puts it back.
static func bare(model: Node3D, off: bool) -> void:
	var hips := model.find_child("Hips__body", true, false) as MeshInstance3D
	if hips == null or hips.mesh == null:
		return
	for i in hips.mesh.get_surface_count():
		var src := hips.mesh.surface_get_material(i)
		if src == null or not src.resource_name in ["accent", "glow", "metal"]:
			continue
		var kept := &"shell_%d" % i
		if off and not hips.has_meta(kept):
			hips.set_meta(kept, [hips.get_surface_override_material(i)])
			hips.set_surface_override_material(i, _hide())
		elif not off and hips.has_meta(kept):
			hips.set_surface_override_material(i, hips.get_meta(kept)[0])
			hips.remove_meta(kept)


static func _hide() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.33, 0.4)
	m.roughness = 0.55
	return m


static func shell_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.84, 0.95)
	mat.roughness = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.75, 1.0)
	mat.emission_energy_multiplier = 0.6
	return mat


func _process(delta: float) -> void:
	_t += delta
	if _t < FLY_TIME and is_instance_valid(_puller):
		var rest := _puller.global_position + Vector3(0, 0.1, 0)
		global_position = _from.lerp(rest, smoothstep(0.0, 1.0, _t / FLY_TIME))
		rotation.y += delta * 14.0
	else:
		landed = true
	if _t >= _life:
		queue_free()
