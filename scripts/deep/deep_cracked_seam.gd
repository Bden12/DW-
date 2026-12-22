class_name DeepCrackedSeam
extends BreakableWall
## A cracked seam (step 404, GDD 20): a secret wall that wears the mine's rock. Strike it down for the cache behind it.


func _ready() -> void:
	size = Vector3(4.4, 3.4, 0.9)
	hint = "The rock is split here, and something shines behind it. Strike it!"
	super._ready()
	for c in get_children():       # the rock is what you see; the plain slab under it only stops you
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	(_body.get_child(0) as MeshInstance3D).visible = false
	var m := MeshInstance3D.new()
	m.mesh = DeepKit.mesh(&"seam_cracked")
	add_child(m)
