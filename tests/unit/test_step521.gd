extends TestCase
## Step 521: Ashveil's body (the spell evolution) is a skinned model like Cindrel's, with a mane that streams, and nobody can become it yet.


func _build() -> CreatureModel:
	var f := SliceContent.form(&"ashveil")
	return ModelLibrary.build(f.id, f.color, f.element)


func test_bones_sit_on_the_joints() -> void:
	var m := _build()
	check(m.skin != null, "Ashveil has a skeleton")
	var sk := m.skin.skeleton
	var names := ModelLibrary.joint_names(m)
	for j: Node3D in names:
		var b := sk.transform * sk.get_bone_global_pose(sk.find_bone(names[j]))
		var at := ModelLibrary.rest_in_model(j, m)
		check(b.origin.distance_to(at.origin) < 0.002, "%s: bone at %s, joint at %s" % [names[j], b.origin, at.origin])
	eq(m.tail.size(), 4, "the tail bends in four places")
	m.free()


func test_the_mane_moves_and_stays_on_the_neck() -> void:
	var m := _build()
	var sk := m.skin.skeleton
	var b := sk.find_bone("Mane")
	check(b >= 0, "a bone of its own")
	var rest := sk.get_bone_pose_position(b)
	m.head.rotation = Vector3(0.0, 0.8, 0.0)
	for i in 60:
		m.skin.follow(m, 1.0 / 60.0)
	var turned := sk.get_bone_pose_rotation(b).get_euler()
	check(turned.y > 0.15 and turned.y <= 0.5, "it follows the head part of the way: %.2f" % turned.y)
	check(sk.get_bone_pose_position(b).is_equal_approx(rest), "it turns on the spot")
	m.free()


func test_not_offered_yet() -> void:
	check(not SliceContent.FORM_IDS.has(&"ashveil"), "not a playable form until its tree and traits exist (row A2)")
	for e: EvolutionDef in SliceContent.evolutions():
		check(e.to_form != &"ashveil", "no branch leads to it (row A4)")
