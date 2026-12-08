class_name Vendor
extends Node3D
## A camp stall (GDD 06): a counter, a sign, and whoever runs it. Walk up and press interact.

const TALK_RANGE := 2.6

var vendor_id: StringName = &""
var display_name: String = ""
var color: Color = Color(0.6, 0.5, 0.4)


func _ready() -> void:
	add_to_group("vendors")
	LevelGeometry.box(self, Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.0), color.darkened(0.3))
	LevelGeometry.box(self, Vector3(0, 1.4, -0.8), Vector3(0.5, 1.6, 0.5), color)
	var sign := Label3D.new()
	sign.text = display_name
	sign.font_size = 48
	sign.pixel_size = 0.008
	sign.outline_size = 12
	sign.outline_modulate = Color.BLACK
	sign.modulate = color.lightened(0.4)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	sign.position.y = 2.7
	add_child(sign)


func in_range(p: Node3D) -> bool:
	var d := p.global_position - global_position
	d.y = 0.0
	return d.length() <= TALK_RANGE
