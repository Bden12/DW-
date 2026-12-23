class_name DeepOnward
extends Interactable
## The Glimmerwick once its lampstead is held (step 413): feed it, and go on to a cave next to this one instead of home.


func _init() -> void:
	talk_range = 3.0


func prompt() -> String:
	return "feed the Glimmerwick and go on"


func map_icon() -> String:
	return "portal"
