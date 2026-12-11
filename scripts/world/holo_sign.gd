class_name HoloSign
extends Node3D
## A holo sign (GDD 21 §2 C2), replacing the floating labels: the kit's holo frame (art/props)
## with the name and an icon projected between its posts. The face is drawn once into a texture
## with the UI's own fonts and glyphs (UiStyle, UiIcon), so the world and the menus speak the
## same language; the stall's colour edges it, blue-friendly by default. Faces +z.

const PX := 160.0   ## texture pixels per metre

var text := ""
var icon := "none"
var color := UiStyle.AQUA
var width := 2.0
var height := 1.2
## The frame and its emitter; off for a sign hung on something that has its own (the portal).
var frame := true
var face: MeshInstance3D
var viewport: SubViewport


static func make(p_text: String, p_icon: String, p_color: Color, p_width: float = 2.0, p_frame := true) -> HoloSign:
	var s := HoloSign.new()
	s.text = p_text
	s.icon = p_icon
	s.color = p_color
	s.width = p_width
	s.frame = p_frame
	return s


func _ready() -> void:
	if frame:
		var f := PropKit.place(self, &"holo_frame", Transform3D(Basis.from_scale(Vector3(width / 2.0, 1.0, 1.0)), Vector3.ZERO), color, false)
		f.name = "Frame"
	viewport = SubViewport.new()
	viewport.size = Vector2i(int(width * PX), int(height * PX))
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	_draw_face(viewport)
	face = MeshInstance3D.new()
	face.name = "Face"
	var q := QuadMesh.new()
	q.size = Vector2(width - 0.12, height)
	face.mesh = q
	face.position = Vector3(0, 0.15 + height * 0.5 + 0.05 if frame else 0.0, 0)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/visuals/shaders/holo_sign.gdshader")
	sm.set_shader_parameter("face", viewport.get_texture())
	sm.set_shader_parameter("tint", color)
	sm.set_shader_parameter("seed", fmod(absf(position.x * 0.37 + position.z * 0.11), 1.0))
	face.material_override = sm
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


func _draw_face(vp: SubViewport) -> void:
	var sz := Vector2(vp.size)
	var bg := Panel.new()
	bg.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiStyle.PANEL, 0.55)
	sb.border_color = Color(color, 0.9)
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(10)
	bg.add_theme_stylebox_override("panel", sb)
	vp.add_child(bg)
	var row := HBoxContainer.new()
	row.size = sz
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vp.add_child(row)
	var isz := sz.y * 0.62
	if icon != "none":
		var ic := UiIcon.make(icon, color.lightened(0.25), isz)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	var l := UiStyle.label(row, text, int(sz.y * (0.38 if text.length() < 12 else 0.32)), UiStyle.TEXT, UiStyle.heading_font(), 6)
	l.add_theme_color_override("font_outline_color", Color(UiStyle.INK, 0.9))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
