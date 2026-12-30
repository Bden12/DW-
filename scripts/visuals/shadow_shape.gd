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
	if mi.material_override != null or not _solid(mi):
		return null
	var s := ShadowShape.new()
	s.name = "Shadow"
	s._mesh = mi.mesh.get_meta(KEY)
	s.set_base(s._mesh.get_rid())
	s.layers = mi.layers
	s.cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.cast_shadow = SHADOW_CASTING_SETTING_OFF
	mi.add_child(s, false, Node.INTERNAL_MODE_BACK)
	return s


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
			(s as ShadowShape).visible = on
			(s.get_parent() as MeshInstance3D).cast_shadow = SHADOW_CASTING_SETTING_OFF if on else SHADOW_CASTING_SETTING_ON


## Only plain paint casts what the bare shape casts: see-through, cut-out, two-sided and shader paint keep their own shadow.
static func _solid(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i)
		if m == null:
			continue
		var b := m as BaseMaterial3D
		if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.cull_mode != BaseMaterial3D.CULL_BACK \
				or b.next_pass != null or b.grow or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
				or b.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
			return false
	return true


func _enter_tree() -> void:      # a limb that bends: its shadow bends with it (the part is in the tree before its child)
	_bones = (get_parent() as MeshInstance3D).get_skin_reference()
	if _bones != null:
		RenderingServer.instance_attach_skeleton(get_instance(), _bones.get_skeleton())
