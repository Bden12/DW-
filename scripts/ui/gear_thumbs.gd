class_name GearThumbs
extends Node
## The small weapon pictures on the Bag's rows (step 688): each look is rendered once, one at a time,
## and kept as a texture, so sixty rows cost nothing to draw. Armor without a model keeps its icon.

const SIZE := Vector2i(112, 112)

static var _cache := {}   ## GearArt.look_key -> ImageTexture

var _queue: Array = []   ## [key, GearItem]
var _waiting := {}       ## key -> Array of TextureRect
var _busy := false


## Fills `into` with the piece's picture, now or once it is drawn; the icon behind it then goes.
func ask(g: GearItem, into: TextureRect) -> void:
	if not GearArt.has_model(g) or DisplayServer.get_name() == "headless":
		return
	var key := GearArt.look_key(g)
	if _cache.has(key):
		_fill(into, _cache[key])
		return
	if not _waiting.has(key):
		_waiting[key] = []
		_queue.append([key, g])
	_waiting[key].append(into)
	_next()


static func _fill(into: TextureRect, tex: Texture2D) -> void:
	into.texture = tex
	var icon := into.get_parent().get_child(0) as CanvasItem
	if icon != into:
		icon.visible = false


func _next() -> void:
	if _busy or _queue.is_empty() or not is_inside_tree():
		return
	_busy = true
	var job: Array = _queue.pop_front()
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	MenuScreen.light_stage(vp, vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var g: GearItem = job[1]
	var model := ModelLibrary.item_shape(g) if g.is_weapon() else ArmorShapes.item_shape(g, true)
	vp.add_child(model)
	GearArt.frame(cam, model)
	for i in 3:   # a few frames: an Ascended layer's materials are not ready on the first
		await RenderingServer.frame_post_draw
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	_cache[job[0]] = tex
	for into in _waiting.get(job[0], []):
		if is_instance_valid(into):
			_fill(into, tex)
	_waiting.erase(job[0])
	vp.queue_free()
	_busy = false
	_next()
