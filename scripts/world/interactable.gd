class_name Interactable
extends Node3D
## Something you walk up to and use with the interact button (F / A): stalls, chests,
## shrines, locked doors. The scene shows `prompt()` when you're in range.

signal used(player: PlayerController)

var talk_range: float = 2.6
var enabled: bool = true
## Set while a camp device sleeps (CampSleep, step 454): the line it shows in place of its prompt. "" = awake.
var sleep_line := ""


func _enter_tree() -> void:
	add_to_group("interactables")


func prompt() -> String:
	return sleep_line


func asleep() -> bool:
	return sleep_line != ""


## False for things you use by other means (e.g. a cracked wall you hit); the prompt then
## shows without "F / A:".
func needs_button() -> bool:
	return not asleep()


func in_range(p: Node3D) -> bool:
	var d := p.global_position - global_position
	d.y = 0.0
	return enabled and d.length() <= talk_range


func interact(p: PlayerController) -> void:
	if not asleep():
		used.emit(p)


## Minimap icon: "" for none, or "chest", "shrine", "door", "shop", "portal".
func map_icon() -> String:
	return ""


## A name over a thing in the world. Kept modest and faded out with distance from the camera
## (GDD 16): nearby names read, the far side of camp doesn't shout over what you're doing.
static func label(parent: Node3D, text: String, color: Color, height: float, size: int = 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0062
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.04, 0.07, 0.9)
	l.font = UiStyle.font(0.35, 1)
	l.visibility_range_end = 30.0
	l.visibility_range_end_margin = 8.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position.y = height
	parent.add_child(l)
	return l
