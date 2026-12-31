class_name FormView
extends SubViewportContainer
## A creature form on its disc, turning slowly (step 694): the small pictures on the Evolution Shrine's
## tiles and the "now" inset beside the form you are looking at.

var _pivot: Node3D
var _form: StringName
var turns := true


static func make(px: Vector2, tall := 1.35) -> FormView:
	var v := FormView.new()
	v.stretch = true
	v.custom_minimum_size = px
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	v.add_child(vp)
	MenuScreen.light_stage(vp, vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tall
	cam.position = Vector3(0, 0.62, 4.0)
	vp.add_child(cam)
	v._pivot = Node3D.new()
	v._pivot.rotation.y = PI - 0.35
	vp.add_child(v._pivot)
	return v


func show_form(f: CreatureFormDef, coat: Color) -> void:
	if f.id == _form:
		return
	_form = f.id
	for c in _pivot.get_children():
		c.queue_free()
	_pivot.add_child(ModelLibrary.build(f.id, f.color, f.element, coat))
	var k := clampf(1.1 / maxf(f.body_height, 0.6), 0.5, 1.2)
	_pivot.scale = Vector3.ONE * k


func _process(delta: float) -> void:
	if turns and is_visible_in_tree():
		_pivot.rotation.y += delta * 0.45
