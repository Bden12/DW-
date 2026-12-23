class_name FlameSource
extends Interactable
## Somewhere to take a flame from on the way to the Drowned Gate (step 441): the Glimmerwick, or a lamp that burns. Open while you
## carry none (`free`).

var free := Callable()      # () -> bool


func _init() -> void:
	talk_range = 3.0


func in_range(p: Node3D) -> bool:
	return super(p) and (not free.is_valid() or free.call())


func prompt() -> String:
	return "take a flame"
