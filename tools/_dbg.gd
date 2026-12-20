extends SceneTree
func _initialize() -> void:
	var f := GloamfenField.new()
	f.zone_min = 16
	f.zone_max = 21
	root.add_child(f)
	for c in f.get_children():
		if c is StaticBody3D:
			for s in c.get_children():
				if s is CollisionShape3D and s.shape is CylinderShape3D and s.shape.radius > 2.0:
					print("HUT ", c.position, " ", s.shape.radius)
	var st: Vector3 = f.layout.center_v(f.layout.find("h")[0])
	print("H cell ", st, " waystone ", f.layout.center_v(f.layout.find("w")[0]))
	quit()
