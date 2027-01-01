class_name ArmorRoll
extends Node3D
## A torso-mounted pauldron that lifts its outer edge out of the way as its arm is raised past level
## (docs/art/armor.md "Parts"). Presentation only.

const MOST := deg_to_rad(25.0)
const FULL := deg_to_rad(60.0)   ## how far past level the arm is when the pauldron is right out

var arm: Node3D
var side := 1.0


func _process(_delta: float) -> void:
	if arm == null or not is_instance_valid(arm):
		return
	var raised := (arm.basis * Vector3.DOWN).angle_to(Vector3.DOWN)
	rotation.z = side * MOST * clampf((raised - PI / 2.0) / FULL, 0.0, 1.0)
