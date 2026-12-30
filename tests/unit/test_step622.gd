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
