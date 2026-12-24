extends TestCase
## Step 483: Cindrel is one skinned mesh set whose bones follow the joints CreatureModel moves.


func _fox(coat := Color.WHITE) -> CreatureModel:
	var f := SliceContent.form(&"cindrel")
	return ModelLibrary.build(f.id, f.color, f.element, coat)


func _bone_in_model(m: CreatureModel, bone: String) -> Transform3D:
	var sk := m.skin.skeleton
	return sk.transform * sk.get_bone_global_pose(sk.find_bone(bone))


func test_bones_sit_on_the_joints() -> void:
	var m := _fox()
	check(m.skin != null, "Cindrel has a skeleton")
	var names := ModelLibrary.joint_names(m)
	for j: Node3D in names:
		var b := _bone_in_model(m, names[j])
		var at := ModelLibrary.rest_in_model(j, m)
		check(b.origin.distance_to(at.origin) < 0.002, "%s: bone at %s, joint at %s" % [names[j], b.origin, at.origin])
		check(b.basis.is_equal_approx(at.basis), "%s: unturned at rest" % names[j])
	m.free()


func test_bones_follow_a_swing() -> void:
	var m := _fox()
	Engine.get_main_loop().root.add_child(m)
	m.trigger("attack")
	for i in 5:
		m._process(0.03)
	var names := ModelLibrary.joint_names(m)
	for j: Node3D in names:
		var b := _bone_in_model(m, names[j])
		var at := ModelLibrary.rest_in_model(j, m)
		check(b.origin.distance_to(at.origin) < 0.01, "%s follows its joint (%.3f m off)" % [names[j], b.origin.distance_to(at.origin)])
	check(m.arms[0].rotation.length() > 0.2, "the sword arm did move")
	m.queue_free()


func test_eyes_shut_when_down_and_open_again() -> void:
	var m := _fox()
	Engine.get_main_loop().root.add_child(m)
	var lids: MeshInstance3D = m.skin._lids[0][0]
	m.trigger("die")
	m._process(0.05)
	eq(lids.get_blend_shape_value(m.skin._lids[0][1]), 1.0, "shut")
	m.reset()
	m.skin._wait = 9.0
	m.skin._shut = 0.0
	m._process(0.05)
	eq(lids.get_blend_shape_value(m.skin._lids[0][1]), 0.0, "open")
	m.queue_free()


func test_a_coat_leaves_the_eyes_and_the_flame() -> void:
	var m := _fox(Color(0.4, 0.5, 0.9))
	var fur := 0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat and mat.resource_name == "fox_fur":
				fur += 1
				check(mat.albedo_color.b > mat.albedo_color.r, "%s is washed" % mi.name)
			elif mat:
				check(not mat.albedo_color.is_equal_approx(Color(0.4, 0.5, 0.9)), "%s keeps its colour" % mi.name)
	check(fur >= 4, "fur on %d surfaces" % fur)
	m.free()
