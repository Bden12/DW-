class_name LeverGate
extends KeyDoor
## A barred gate that a Lever elsewhere raises (GDD 09). You can't open it by hand.

var hint := "Barred. A lever somewhere raises it."


func _init() -> void:
	label_text = "Barred"
	door_color = Color(0.42, 0.32, 0.22)


func prompt() -> String:
	return "" if is_open else hint


func needs_button() -> bool:
	return false


func interact(_p: PlayerController) -> void:
	pass
