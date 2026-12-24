extends TestCase
## Step 505: Pyrefang and Magmaul are skinned, painted models like Cindrel; their bones sit on the joints the game animates.


func test_bones_sit_on_the_joints() -> void:
	for id in [&"pyrefang", &"magmaul"]:
		var f := SliceContent.form(id)
		var m := ModelLibrary.build(f.id, f.color, f.element)
		check(m.skin != null, "%s has a skeleton" % id)
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		for j: Node3D in names:
			var b := sk.transform * sk.get_bone_global_pose(sk.find_bone(names[j]))
			var at := ModelLibrary.rest_in_model(j, m)
			check(b.origin.distance_to(at.origin) < 0.002, "%s %s: bone at %s, joint at %s" % [id, names[j], b.origin, at.origin])
		eq(m.tail.size(), 3, "%s's tail bends" % id)
		m.free()
