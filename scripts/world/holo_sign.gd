class_name HoloSign
extends Node3D
## A holo sign (GDD 21 §2 C2), replacing the floating labels: the kit's holo frame (art/props)
## with the name and an icon projected between its posts. The face is drawn once into a texture
## with the UI's own fonts and glyphs (UiStyle, UiIcon), so the world and the menus speak the
## same language; the stall's colour edges it, blue-friendly by default. Faces +z.

const PX := 200.0   ## texture pixels per metre
## Signs lean back toward the game's high camera (55 degrees), so the name isn't foreshortened.
const LEAN := -0.6
const GAP := 0.12      ## between icon and name, and kept clear at the panel's ends (m)

var text := ""
var icon := "none"
var color := UiStyle.AQUA
var width := 2.0
var height := 1.2
## A board on a hinge (a stall's sign); off: a panel projected between two rails (banners, the portal).
var frame := true
var face: MeshInstance3D
var viewport: SubViewport
var label: Label
var _mat: ShaderMaterial
var _lit: Tween
var _asleep := false


static func make(p_text: String, p_icon: String, p_color: Color, p_width: float = 2.0, p_frame := true) -> HoloSign:
	var s := HoloSign.new()
	s.text = p_text
	s.icon = p_icon
	s.color = p_color
	s.width = p_width
	s.frame = p_frame
	return s


func _ready() -> void:
	var wide := Basis.from_scale(Vector3(width / 2.0, 1.0, 1.0))
	if frame:
		PropKit.place(self, &"holo_frame", Transform3D(wide, Vector3.ZERO), color, false).name = "Frame"
	else:
		PropKit.place(self, &"holo_rail", Transform3D(wide, Vector3(0, height * 0.5, 0)), color, false).name = "RailTop"
		PropKit.place(self, &"holo_rail", Transform3D(wide * Basis(Vector3.BACK, PI), Vector3(0, -height * 0.5, 0)), color, false).name = "RailBottom"
	var size := Vector2(width - 0.12, height)
	viewport = SubViewport.new()
	viewport.size = Vector2i(size * PX)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	_draw_face(viewport)
	face = MeshInstance3D.new()
	face.name = "Face"
	var q := QuadMesh.new()
	q.size = size
	face.mesh = q
	face.position = Vector3(0, 0.215 + height * 0.5, 0.0) if frame else Vector3.ZERO
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/visuals/shaders/holo_sign.gdshader")
	_mat.set_shader_parameter("face", viewport.get_texture())
	_mat.set_shader_parameter("tint", color)
	_mat.set_shader_parameter("lit", 0.0)   # set, so set_lit can tween it
	_mat.set_shader_parameter("asleep", 1.0 if _asleep else 0.0)
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("backing", 0.9 if frame else 0.78)
	_mat.set_shader_parameter("seed", fmod(absf(position.x * 0.37 + position.z * 0.11), 1.0))
	face.material_override = _mat
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


## Brighter while you stand at what it names.
func set_lit(on: bool) -> void:
	if _mat == null or not is_inside_tree():
		return
	if _lit:
		_lit.kill()
	_lit = create_tween()
	_lit.tween_property(_mat, "shader_parameter/lit", 1.0 if on else 0.0, 0.35)


## Grey and unlit, over a device that sleeps (CampSleep).
func set_asleep(on: bool) -> void:
	_asleep = on
	if _mat:
		_mat.set_shader_parameter("asleep", 1.0 if on else 0.0)


## Only the icon and the name: the panel behind them is drawn by the shader.
func _draw_face(vp: SubViewport) -> void:
	var sz := Vector2(vp.size)
	var row := HBoxContainer.new()
	row.size = sz
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(GAP * PX))
	vp.add_child(row)
	var room := sz.x - 2.0 * GAP * PX
	if icon != "none":
		var isz := sz.y * 0.64
		var ic := UiIcon.make(icon, color.lightened(0.25), isz)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		room -= isz + GAP * PX
	var fit := fit_text(text, Vector2(room, sz.y * 0.86))
	label = UiStyle.label(row, fit[0], fit[1], UiStyle.TEXT, UiStyle.heading_font(), 6)
	label.add_theme_color_override("font_outline_color", Color(UiStyle.INK, 0.9))
	label.add_theme_constant_override("line_spacing", -4)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# A tall line height may make the row taller than the panel: keep it centred on it.
	row.position.y = minf(0.0, (sz.y - row.get_combined_minimum_size().y) * 0.5)


## The largest setting of a name that fits `room` (pixels), on one line or broken at a space:
## [text, font size]. A name is never cut off.
static func fit_text(t: String, room: Vector2) -> Array:
	var font := UiStyle.heading_font()
	var best := [t, 8]
	var options := [t]
	for i in t.length():
		if t[i] == " ":
			options.append(t.substr(0, i) + "\n" + t.substr(i + 1))
	for o: String in options:
		var lines := o.split("\n")
		# Capped by size, not by the font's own line height: the fallback font's jumps about with size.
		var size := int(room.y * (0.5 if lines.size() == 1 else 0.42))
		while size > best[1]:
			var w := 0.0
			for l in lines:
				w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 12.0)
			if w <= room.x:
				best = [o, size]
				break
			size -= 1
	return best
