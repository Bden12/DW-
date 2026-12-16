extends TestCase
## Step 116 (X1): off-screen models pose at a lower rate; eyes cast no shadow.


func test_no_camera_means_full_rate() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	(Engine.get_main_loop() as SceneTree).root.add_child(e)
	e.global_position = Vector3(-900, 0, 900)
	check(e.model != null, "has a model")
	check(not e.model._check_off_screen(), "no camera: never treated as off screen")
	e.free()


func test_eye_meshes_cast_no_shadow() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	(Engine.get_main_loop() as SceneTree).root.add_child(e)
	var off := 0
	var on := 0
	for mi: MeshInstance3D in e.model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var only_eyes := true
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			only_eyes = only_eyes and m != null and m.resource_name in ModelLibrary.EYE_SLOTS
		if only_eyes and mi.mesh.get_surface_count() > 0:
			eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "eyes: no shadow")
			off += 1
		else:
			on += 1
	check(on > 3, "the body still casts shadows")
	e.free()
