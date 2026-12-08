class_name Vendor
extends Interactable
## A camp stall (GDD 06): a counter, a sign, and whoever runs it. Walk up and press interact.

var vendor_id: StringName = &""
var display_name: String = ""
var color: Color = Color(0.6, 0.5, 0.4)


func _ready() -> void:
	add_to_group("vendors")
	LevelGeometry.box(self, Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.0), color.darkened(0.3))
	LevelGeometry.box(self, Vector3(0, 1.4, -0.8), Vector3(0.5, 1.6, 0.5), color)
	Interactable.label(self, display_name, color.lightened(0.4), 2.7)


func prompt() -> String:
	return "talk to %s" % display_name


func map_icon() -> String:
	return "shop"
