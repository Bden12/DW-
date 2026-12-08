class_name Chest
extends Interactable
## A treasure chest (GDD 09). Opening it drops loot (the scene rolls it); it stays open.

var opened := false
## Which Tuning.DROP_TABLE entry the scene rolls when it opens.
var loot_table := "chest"
var _lid: Node3D


func _ready() -> void:
	LevelGeometry.box(self, Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), Color(0.5, 0.33, 0.15))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.7, 0.4)
	add_child(_lid)
	var lid := LevelGeometry.box(_lid, Vector3(0, 0.1, -0.4), Vector3(1.25, 0.2, 0.85), Color(0.75, 0.55, 0.2))
	lid.get_child(1).disabled = true
	talk_range = 2.2


func prompt() -> String:
	return "open the chest"


func interact(p: PlayerController) -> void:
	if opened:
		return
	opened = true
	enabled = false
	_lid.create_tween().tween_property(_lid, "rotation:x", -1.9, 0.35)
	used.emit(p)


func map_icon() -> String:
	return "" if opened else "chest"
