class_name Interactable
extends Node3D
## Something you walk up to and use with the interact button (F / A): stalls, chests,
## shrines, locked doors. The scene shows `prompt()` when you're in range.

signal used(player: PlayerController)

var talk_range: float = 2.6
var enabled: bool = true


func _enter_tree() -> void:
	add_to_group("interactables")


func prompt() -> String:
	return ""


## False for things you use by other means (e.g. a cracked wall you hit); the prompt then
## shows without "F / A:".
func needs_button() -> bool:
	return true


func in_range(p: Node3D) -> bool:
	var d := p.global_position - global_position
	d.y = 0.0
	return enabled and d.length() <= talk_range


func interact(p: PlayerController) -> void:
	used.emit(p)


## Minimap icon: "" for none, or "chest", "shrine", "door", "shop", "portal".
func map_icon() -> String:
	return ""


static func label(parent: Node3D, text: String, color: Color, height: float, size: int = 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.008
	l.outline_size = 12
	l.outline_modulate = Color.BLACK
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position.y = height
	parent.add_child(l)
	return l
