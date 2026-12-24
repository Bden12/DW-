extends TestCase
## Step 503: Flarelock's body (the gun evolution) is a skinned model like Cindrel's, and nobody can become it yet.


func _build(id: StringName) -> CreatureModel:
	var f := SliceContent.form(id)
	return ModelLibrary.build(f.id, f.color, f.element)


func test_bones_sit_on_the_joints() -> void:
	var m := _build(&"flarelock")
	check(m.skin != null, "Flarelock has a skeleton")
	var sk := m.skin.skeleton
	var names := ModelLibrary.joint_names(m)
	for j: Node3D in names:
		var b := sk.transform * sk.get_bone_global_pose(sk.find_bone(names[j]))
		var at := ModelLibrary.rest_in_model(j, m)
		check(b.origin.distance_to(at.origin) < 0.002, "%s: bone at %s, joint at %s" % [names[j], b.origin, at.origin])
	m.free()


func test_each_form_burns_with_its_own_paint() -> void:
	var paints := []
	for id in [&"cindrel", &"flarelock"]:
		var m := _build(id)
		for mi: MeshInstance3D in m.find_children("*__flame", "MeshInstance3D", true, false):
			var p: Texture2D = (mi.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"paint")
			check(p == (mi.mesh.surface_get_material(0) as StandardMaterial3D).emission_texture, "%s %s" % [id, mi.name])
			paints.append(p)
		m.free()
	eq(paints.size(), 3, "Cindrel's tail; Flarelock's tail and chimneys")


func test_not_offered_yet() -> void:
	check(not SliceContent.FORM_IDS.has(&"flarelock"), "not a playable form until its tree and traits exist (row F2)")
	for e: EvolutionDef in SliceContent.evolutions():
		check(e.to_form != &"flarelock", "no branch leads to it (row F4)")
