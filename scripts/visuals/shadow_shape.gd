class_name ShadowShape
extends GeometryInstance3D
## One plain shape that casts a model part's shadow in place of the part (step 622). The engine draws a shadow once per
## paint on the part, in every step of the sun's shadow; a shadow has no paint, so one shape gives the same picture for a
## third of the draw calls. The shapes are baked with the models (tools/import/shadow_shapes.gd): the same triangles, at
## every distance. Not a MeshInstance3D and an internal child, so the code that walks a model's meshes doesn't meet it;
## whatever hides, moves or frees the part takes its shadow along. To take a model's shadow away use `none`.

const KEY := &"shadow_shape"

var _mesh: Mesh                 # kept: the drawing server only holds its id
var _bones: SkinReference


## Gives every part of `model` that has a shape its shape. Call it when the parts wear their paint.
static func dress(model: Node) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		give(mi)


static func give(mi: MeshInstance3D) -> ShadowShape:
	if mi.mesh == null or not mi.mesh.has_meta(KEY) or mi.cast_shadow != SHADOW_CASTING_SETTING_ON or of(mi) != null:
		return null
	if not _solid(mi, mi.mesh.get_meta(&"shadow_glass", PackedInt32Array())):
		return null
	return _hang(mi, mi.mesh.get_meta(KEY))


static func _hang(mi: MeshInstance3D, shape: Mesh) -> ShadowShape:
	var s := ShadowShape.new()
	s.name = "Shadow"
	s._mesh = shape
	s.set_base(s._mesh.get_rid())
	s.layers = mi.layers
	s.cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.cast_shadow = SHADOW_CASTING_SETTING_OFF
	mi.add_child(s, false, Node.INTERNAL_MODE_BACK)
	return s


## The same for what a place is built of (step 622): every plain box and round thing under `root` casts through a shared shape,
## a unit box stretched to size or one per proportion. The engine draws equal shapes in one go; the parts' own meshes
## are all different to it. Call it once when the place stands. A box that is resized later takes its shadow along.
static func build(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.cast_shadow != SHADOW_CASTING_SETTING_ON or mi.visibility_range_end > 0.0:
			continue
		var shape := _common(mi.mesh)
		if shape == null:
			give(mi)      # a painted model from the props, if it is one
			continue
		if of(mi) != null or not _solid(mi):
			continue
		var s := _hang(mi, shape)
		s._fit()
		mi.mesh.changed.connect(s._fit)


static var _box: BoxMesh
static var _rounds := {}

static func _common(m: Mesh) -> Mesh:
	if m is BoxMesh:
		if _box == null:
			_box = BoxMesh.new()
		return _box
	var key := []
	if m is CylinderMesh:
		var c := m as CylinderMesh
		key = ["c", c.top_radius, c.bottom_radius, c.height, c.radial_segments, c.rings, c.cap_top, c.cap_bottom]
	elif m is SphereMesh:
		var b := m as SphereMesh
		key = ["s", b.radius, b.height, b.radial_segments, b.rings, b.is_hemisphere]
	elif m is TorusMesh:
		var t := m as TorusMesh
		key = ["t", t.inner_radius, t.outer_radius, t.rings, t.ring_segments]
	else:
		return null
	if not _rounds.has(key):
		_rounds[key] = m.duplicate()
		(_rounds[key] as PrimitiveMesh).material = null
	return _rounds[key]


func _fit() -> void:
	var m := (get_parent() as MeshInstance3D).mesh
	if m is BoxMesh:
		scale = (m as BoxMesh).size.max(Vector3.ONE * 0.0001)
	elif _mesh != _common(m):
		_mesh = _common(m)
		set_base(_mesh.get_rid())


static func of(mi: Node) -> ShadowShape:
	for c in mi.get_children(true):
		if c is ShadowShape:
			return c
	return null


## No shadow from any part of `model` (a ghost, a hologram, a lantern seen from inside).
static func none(model: Node) -> void:
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		if g is ShadowShape:
			g.visible = false      # "off" would draw the bare shape itself
		else:
			g.cast_shadow = SHADOW_CASTING_SETTING_OFF


## For a before and after (tools/shadow_view.gd): the shapes cast, or the parts themselves as before.
static func show_all(root: Node, on: bool) -> void:
	for s in root.find_children("*", "GeometryInstance3D", true, false):
		if s is ShadowShape:
			swap(s, on)


static func swap(s: ShadowShape, on: bool) -> void:
	s.visible = on
	(s.get_parent() as MeshInstance3D).cast_shadow = SHADOW_CASTING_SETTING_OFF if on else SHADOW_CASTING_SETTING_ON


## Only plain paint casts what the bare shape casts: see-through, cut-out, two-sided and shader paint keep their own shadow.
## `glass`: surfaces the shape leaves out, so they must be see-through (Godot gives those no shadow).
static func _solid(mi: MeshInstance3D, glass := PackedInt32Array()) -> bool:
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i)
		if i in glass:
			if not m is BaseMaterial3D or (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
				return false
			continue
		if m == null:
			continue
		if m is ShaderMaterial:
			if not _solid_shader((m as ShaderMaterial).shader) or m.next_pass != null:
				return false
			continue
		var b := m as BaseMaterial3D
		if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.cull_mode != BaseMaterial3D.CULL_BACK \
				or b.next_pass != null or b.grow or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
				or b.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
			return false
	return true


static var _shaders := {}
static var _own_shape: RegEx
static var _include: RegEx

## Whether a shader leaves the shape as it is: moves no corner, cuts no hole, shows no back.
static func _solid_shader(sh: Shader) -> bool:
	if sh == null:
		return true
	if not _shaders.has(sh):
		if _own_shape == null:
			_own_shape = RegEx.create_from_string("\\bALPHA|\\bdiscard\\b|\\bVERTEX\\s*(\\.\\w+\\s*)?[-+*/]?=[^=]|\\bPOSITION\\b|\\bDEPTH\\b|cull_(front|disabled)|shadows_disabled|skip_vertex|world_vertex")
			_include = RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
		_shaders[sh] = _own_shape.search(_code(sh.code)) == null
	return _shaders[sh]


## A shader's text with what it includes.
static func _code(text: String) -> String:
	for hit in _include.search_all(text):
		var inc := load(hit.get_string(1)) as ShaderInclude
		text += "\n" + (_code(inc.code) if inc else "ALPHA")   # not found: say no
	return text


func _enter_tree() -> void:      # a limb that bends: its shadow bends with it (the part is in the tree before its child)
	_bones = (get_parent() as MeshInstance3D).get_skin_reference()
	if _bones != null:
		RenderingServer.instance_attach_skeleton(get_instance(), _bones.get_skeleton())
