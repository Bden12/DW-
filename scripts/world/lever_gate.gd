class_name LeverGate
extends KeyDoor
## A barred gate that a Lever elsewhere raises (GDD 09). You can't open it by hand.

var hint := "Barred. A lever somewhere raises it."


func _init() -> void:
	label_text = "Barred"
	door_color = Color(0.42, 0.32, 0.22)


## A portcullis (step 546; it was a flat slab): iron bars with spiked feet, crossbars and a heavy beam, rust in `door_color`.
func _dress(s: Vector3) -> void:
	var bars: Array = []
	var cross: Array = []
	var n := maxi(int(s.x / 0.42), 4)
	for i in n:
		var x := lerpf(-0.5, 0.5, (i + 0.5) / n) * s.x
		bars.append([Vector3(x, 0.06, 0), Vector3(0.13, s.y - 0.12, 0.13)])
		bars.append([Vector3(x, -s.y * 0.5 + 0.06, 0), Vector3(0.06, 0.12, 0.06)])
	for y in [-0.24, 0.1]:
		cross.append([Vector3(0, y * s.y, 0), Vector3(s.x, 0.13, 0.24)])
	cross.append([Vector3(0, s.y * 0.5 - 0.17, 0), Vector3(s.x, 0.34, s.z * 0.7)])
	_boxes(bars, EnvMaterials.flat(Color(0.36, 0.36, 0.4), Color.BLACK, 0.0, 0.5, 0.55))
	_boxes(cross, EnvMaterials.flat(door_color.darkened(0.35), Color.BLACK, 0.0, 0.7, 0.35))


func prompt() -> String:
	return "" if is_open else hint


func needs_button() -> bool:
	return false


func interact(_p: PlayerController) -> void:
	pass
