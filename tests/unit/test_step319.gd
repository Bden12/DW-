extends TestCase
## Step 319: region 1's redrawn monsters carry a painted hide (baked shading in the vertex colour).


func test_painted_hides() -> void:
	for id: StringName in ModelLibrary.HIDES:
		var tint := Color(0.3, 0.5, 0.7)
		var m: Node3D = _pup(tint) if id == &"spout_pup" else ModelLibrary.build(id, tint, Enums.Element.WATER)
		var painted := 0
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(s) as StandardMaterial3D
				check(mat != null, "%s %s: the slot takes a tracked material" % [id, mi.name])
				if mat and mat.vertex_color_use_as_albedo and mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null:
					painted += 1
				if mat and mat.resource_name == "main":
					check(mat.albedo_color.b > mat.albedo_color.r, "%s: the main slot still follows the variant tint" % id)
		check(painted >= 5, "%s: %d painted surfaces" % [id, painted])
		m.free()


## The Spout Pup has no CreatureModel: its script hangs the skull, jaw and neck itself (step 327).
func _pup(tint: Color) -> Node3D:
	var parts := ModelLibrary.pup_parts(tint, Enums.Element.WATER)
	var m := Node3D.new()
	for joint: String in ["Hips", "Head", "Tail0"]:
		m.add_child(parts[joint])
	return m
