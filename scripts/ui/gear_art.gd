class_name GearArt
extends Control
## The picture at the head of a gear card (GDD 16 "The gear card", step 686): a piece is its own model,
## lit and held still in a small viewport; armor without one yet is an emblem drawn here. Behind both
## lie the rarity's light and rings: one more ring from Epic up, so the shelf says rarity by shape too.

var gear: GearItem
var small := false   ## a round gear slot: a core shows one pauldron
var color := UiStyle.AQUA
var _box: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _key := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Rebuilt only when the piece's look changes (the model and its layers), so scrolling a list stays cheap.
func show_gear(g: GearItem) -> void:
	gear = g
	color = UiStyle.rarity_color(g.rarity)
	queue_redraw()
	var key := look_key(g)
	if key == _key:
		return
	_key = key
	if not has_model(g):
		if _box:
			_box.visible = false
		return
	if DisplayServer.get_name() == "headless":
		return   # nothing is drawn (tests, bots): the dummy renderer complains about the weapon's materials
	_build_stage()
	_box.visible = true
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()
	var model := ArmorShapes.item_shape(g, small) if not g.is_weapon() else ModelLibrary.item_shape(g)
	_stage.add_child(model)
	frame(_cam, model)


static func has_model(g: GearItem) -> bool:
	return g.is_weapon() or ArmorShapes.has_model(g.armor)


static func look_key(g: GearItem) -> String:
	if not g.is_weapon():
		return "armor/%s/%d/%d/%s/%s/%s" % [g.armor.family, g.armor.grade, g.rarity, g.implicit, g.aetherforged,
			g.perk if DeepGear.is_deep(g) else &""]
	return "%s/%d/%s/%s/%s" % [g.weapon.family, g.weapon.grade, g.implicit, g.aetherforged, g.perk if DeepGear.is_deep(g) else &""]


func _build_stage() -> void:
	if _box:
		return
	_box = SubViewportContainer.new()
	_box.stretch = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_box.add_child(_vp)
	# The card may not be laid out yet when the piece goes in (2 px wide): frame again once it has its size.
	_vp.size_changed.connect(func():
		if _stage.get_child_count() > 0:
			frame(_cam, _stage.get_child(0)))
	MenuScreen.light_stage(_vp, _vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_vp.add_child(_stage)


## The camera looks at the weapon's broad side and rolls it onto the diagonal.
static func frame(cam: Camera3D, model: Node3D) -> void:
	var box := AABB()
	var first := true
	for n in model.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var at := box.get_center()
	if model.name == "Armor":
		_frame_armor(cam, model)
		return
	var dir := Vector3(1, 0.12, 0.25) if box.size.y >= box.size.x else Vector3(0.25, 1.0, 0.0)
	dir = dir.normalized()
	var up := Vector3(0, 0, -1) if absf(dir.y) > 0.9 else Vector3.UP
	var basis := Basis.looking_at(-dir, up)
	# A negative roll of the camera turns the point up and to the right.
	cam.transform = Transform3D(basis.rotated(basis.z, deg_to_rad(-45.0)), at + dir * 10.0)
	cam.size = maxf(box.size.z, maxf(box.size.x, box.size.y)) * 0.86


## Armor's views (docs/art/armor.md "Palettes"): [yaw from the front, pitch down], degrees. Cores face -z, a
## board's face +z.
const ARMOR_VIEWS := {
	"Bark Plate": [35.0, 30.0], "Tide Mail": [35.0, 22.0], "Cinder Coat": [60.0, 25.0], "Storm Harness": [20.0, 28.0],
	"Gloam Shroud": [35.0, 20.0], "Bloodrust Cage": [45.0, 30.0], "Scout Board": [180.0, 12.0], "Sage Board": [180.0, 0.0],
	"Bulwark Board": [155.0, 15.0], "Catalyst Board": [150.0, 35.0], "Siege Board": [150.0, -5.0], "Longsight Board": [180.0, 0.0],
}


static func _frame_armor(cam: Camera3D, model: Node3D) -> void:
	var view: Array = ARMOR_VIEWS.get(model.get_meta(&"family", ""), [35.0, 25.0])
	var pitch := deg_to_rad(view[1])
	var dir := Vector3(0, sin(pitch), -cos(pitch)).rotated(Vector3.UP, deg_to_rad(view[0]))
	var basis := Basis.looking_at(-dir, Vector3.UP)
	# The box as this camera sees it, so a wide piece fills the card and a deep one is not cut.
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for n in model.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var box := mi.mesh.get_aabb()
		for i in 8:
			var p := basis.inverse() * (mi.transform * box.get_endpoint(i))
			lo = lo.min(p)
			hi = hi.max(p)
	var at := basis * ((lo + hi) * 0.5)
	cam.transform = Transform3D(basis, at + dir * 10.0)
	var view_size := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2.ONE
	var aspect := view_size.x / view_size.y if view_size.x > 1.0 and view_size.y > 1.0 else 1.0
	cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) / aspect) * 1.12


func _draw() -> void:
	if gear == null:
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	var strength := 0.10 + gear.rarity * 0.07
	for i in 8:   # a soft light, brighter the rarer
		draw_circle(c, size.y * (0.62 - i * 0.06), Color(color, strength * 0.14))
	var rings := maxi(1, gear.rarity - 1)
	for i in rings:
		var half := Vector2(size.y * (0.52 + i * 0.13), size.y * (0.085 + i * 0.022))
		var pts := PackedVector2Array()
		for k in 49:
			var a := TAU * k / 48.0
			pts.append(Vector2(c.x + cos(a) * half.x, size.y * 0.84 + sin(a) * half.y))
		draw_polyline(pts, Color(color, 0.55 - i * 0.12), 2.0, true)
	if not has_model(gear):
		_emblem(c, size.y * 0.38)


## Armor's picture: a shield with a core for the body piece, a tilted plate with traces for the board.
func _emblem(c: Vector2, r: float) -> void:
	var edge := Color(0.04, 0.07, 0.11)
	var face := color.lerp(Color.WHITE, 0.25)
	var deep := Color(0.1, 0.17, 0.26)
	if gear.armor.slot == ArmorDef.Slot.CORE:
		var shield := _points(c, r, [Vector2(0, -1), Vector2(0.82, -0.66), Vector2(0.66, 0.36), Vector2(0, 1), Vector2(-0.66, 0.36), Vector2(-0.82, -0.66)])
		draw_colored_polygon(shield, face)
		draw_polyline(shield + PackedVector2Array([shield[0]]), edge, 3.0, true)
		draw_colored_polygon(_points(c, r * 0.68, [Vector2(0, -1), Vector2(0.82, -0.6), Vector2(0.64, 0.36), Vector2(0, 0.95), Vector2(-0.64, 0.36), Vector2(-0.82, -0.6)]), deep)
		draw_colored_polygon(_points(c, r * 0.34, [Vector2(0, -1.2), Vector2(0.7, 0), Vector2(0, 1.2), Vector2(-0.7, 0)]), UiStyle.AQUA)
		return
	var turn := Transform2D(deg_to_rad(-20.0), c)
	var plate := turn * _points(Vector2.ZERO, r, [Vector2(-0.92, -0.62), Vector2(0.72, -0.62), Vector2(0.92, -0.42), Vector2(0.92, 0.62), Vector2(-0.72, 0.62), Vector2(-0.92, 0.42)])
	draw_colored_polygon(plate, face)
	draw_polyline(plate + PackedVector2Array([plate[0]]), edge, 3.0, true)
	draw_colored_polygon(turn * _points(Vector2.ZERO, r * 0.78, [Vector2(-0.95, -0.58), Vector2(0.95, -0.58), Vector2(0.95, 0.58), Vector2(-0.95, 0.58)]), deep)
	for line in [[Vector2(-0.56, -0.24), Vector2(-0.14, -0.24), Vector2(0.06, 0.04), Vector2(0.56, 0.04)],
			[Vector2(-0.56, 0.24), Vector2(0.14, 0.24), Vector2(0.3, 0.1), Vector2(0.56, 0.1)]]:
		draw_polyline(turn * _points(Vector2.ZERO, r, line), UiStyle.AQUA, 4.0, true)


static func _points(c: Vector2, r: float, unit: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in unit:
		out.append(c + p * r)
	return out
