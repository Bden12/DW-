extends TestCase
## Step 622: one plain shape casts the shadow of a part painted in several colours (ShadowShape, baked by
## tools/import/shadow_shapes.gd). The same triangles at every distance, so the picture can't change; only fewer draws.


func _parts(id: StringName) -> Array:
	var m := ModelLibrary.build(id, Color.GREEN, Enums.Element.NEUTRAL)
	tree.root.add_child(m)
	m.set_process(false)
	return [m, m.find_children("*", "MeshInstance3D", true, false)]


## Triangles of a surface when edges up to `edge` may be lost, as the engine picks its coarser copies.
func _tris(m: Mesh, s: int, edge: float) -> int:
	var d: Dictionary = (m.get("_surfaces") as Array)[s]
	@warning_ignore("integer_division")
	var n: int = d.index_count / 3
	var lods: Array = d.get("lods", [])
	for i in range(0, lods.size(), 2):
		if lods[i] <= edge:
			@warning_ignore("integer_division")
			n = (lods[i + 1] as PackedByteArray).size() / 3 / (2 if d.vertex_count <= 65536 else 4)
	return n


func test_a_shape_has_the_triangles_of_its_part_at_every_distance() -> void:
	var wrong := []
	for id: StringName in ModelLibrary.IDS:
		var got := _parts(id)
		for mi: MeshInstance3D in got[1]:
			var s := ShadowShape.of(mi)
			if s == null:
				continue
			var edges := [0.0]
			for d: Dictionary in mi.mesh.get("_surfaces"):
				for i in range(0, (d.get("lods", []) as Array).size(), 2):
					edges.append(d.lods[i])
			for e: float in edges:
				var n := 0
				for i in mi.mesh.get_surface_count():
					n += _tris(mi.mesh, i, e)
				if _tris(s._mesh, 0, e) != n:
					wrong.append("%s/%s at %.4f" % [id, mi.name, e])
			if not s._mesh.get_aabb().grow(0.002).encloses(mi.mesh.get_aabb()):
				wrong.append("%s/%s size" % [id, mi.name])
		(got[0] as Node).free()
	check(wrong.is_empty(), "the same triangles at every step: %s" % [wrong])


## Fails for a new creature whose .glb.import lacks the import script: set import_script/path as the others do.
func test_no_part_casts_once_per_paint() -> void:
	var loose := []
	for id: StringName in ModelLibrary.IDS:
		var got := _parts(id)
		for mi: MeshInstance3D in got[1]:
			if mi.mesh and mi.mesh.get_surface_count() > 1 and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				loose.append("%s/%s" % [id, mi.name])
		(got[0] as Node).free()
	check(loose.is_empty(), "every part of several paints has a shadow shape: %s" % [loose])


func test_a_shape_goes_where_its_part_goes() -> void:
	var got := _parts(&"rustcarapace")
	var bent := 0
	for mi: MeshInstance3D in got[1]:
		var s := ShadowShape.of(mi)
		if s == null:
			continue
		check(s.global_transform.is_equal_approx(mi.global_transform), "in the same place")
		check(s._bones == mi.get_skin_reference(), "bent by the same bones")
		bent += int(s._bones != null)
		mi.visible = false
		check(not s.is_visible_in_tree(), "hidden with its part")
		check(not s in mi.get_children(), "unseen by code that walks the model")
	check(bent == 4, "four legs bend")
	(got[0] as Node).free()


func test_no_shadow_means_none() -> void:
	var got := _parts(&"gristlehop")
	ShadowShape.none(got[0])
	for g: GeometryInstance3D in (got[0] as Node).find_children("*", "GeometryInstance3D", true, false):
		if g is ShadowShape:
			check(not g.visible and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "the shape is gone, never drawn itself")
		else:
			check(g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, String(g.name))
	(got[0] as Node).free()


func test_see_through_paint_keeps_its_own_shadow() -> void:
	var m := ModelLibrary.build(&"gristlehop", Color.GREEN, Enums.Element.NEUTRAL)
	var mi := ShadowShape.of(m.hips.find_children("*", "MeshInstance3D", true, false)[0]).get_parent() as MeshInstance3D
	ShadowShape.of(mi).free()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.set_surface_override_material(0, glass)
	check(ShadowShape.give(mi) == null, "glass casts for itself")
	mi.set_surface_override_material(0, StandardMaterial3D.new())
	check(ShadowShape.give(mi) != null, "solid paint is handed over")
	m.free()


func _part(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	return mi


func test_boxes_of_any_size_share_one_shape() -> void:
	var place := Node3D.new()
	tree.root.add_child(place)
	var a := BoxMesh.new()
	a.size = Vector3(3, 1, 2)
	var b := BoxMesh.new()
	b.size = Vector3(0.2, 5, 0.2)
	var one := _part(a, StandardMaterial3D.new())
	var two := _part(b, null)
	place.add_child(one)
	place.add_child(two)
	ShadowShape.build(place)
	ShadowShape.build(place)      # twice is once
	eq(one.get_children(true).size(), 1, "one shape each")
	var s := ShadowShape.of(one)
	var t := ShadowShape.of(two)
	check(s._mesh == t._mesh, "the same shape, so the engine draws them in one go")
	eq(s.scale, a.size, "stretched to the box")
	a.size = Vector3(1, 4, 1)
	eq(s.scale, a.size, "and it follows a box that is resized")
	place.free()


func test_only_paint_that_leaves_the_shape_alone_is_handed_over() -> void:
	var place := Node3D.new()
	tree.root.add_child(place)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var leaf := StandardMaterial3D.new()
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kept := [glass, leaf]
	for name in ["ground", "rot_skin"]:      # one cuts holes, the other moves the corners
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/visuals/shaders/%s.gdshader" % name)
		kept.append(m)
	for m: Material in kept:
		place.add_child(_part(BoxMesh.new(), m))
	var wall := ShaderMaterial.new()
	wall.shader = load("res://scripts/visuals/shaders/stone_wall.gdshader")
	place.add_child(_part(BoxMesh.new(), wall))
	ShadowShape.build(place)
	for i in kept.size():
		check(ShadowShape.of(place.get_child(i)) == null, "keeps its own shadow: %d" % i)
	check(ShadowShape.of(place.get_child(kept.size())) != null, "a stone wall is handed over")
	place.free()


func test_a_chests_crystal_is_left_out() -> void:
	var place := Node3D.new()
	tree.root.add_child(place)
	var lid := PropKit.place(place, &"chest_lid", Transform3D.IDENTITY)
	var solid := 0
	for i in lid.mesh.get_surface_count():
		solid += _tris(lid.mesh, i, 0.0) if (lid.get_active_material(i) is ShaderMaterial
			or (lid.get_active_material(i) as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED) else 0
	ShadowShape.build(place)
	var s := ShadowShape.of(lid)
	check(s != null, "it has a shape")
	eq(_tris(s._mesh, 0, 0.0), solid, "of all but the glass")
	place.free()
