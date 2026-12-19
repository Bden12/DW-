extends TestCase
## Step 274: the Aetherworks' lab kit and the Crucible's dressing (LabKit, LabDressing).


func test_kit_is_built_and_dressed_in_game_materials() -> void:
	for id in LabKit.INSIDE + LabKit.OUTSIDE:
		check(LabKit.has(id), "piece built: %s" % id)
		check(LabKit.triangles(id) > 10, "%s has a mesh" % id)
		var m := LabKit.mesh(id)
		for i in m.get_surface_count():
			check(m.surface_get_material(i) != null, "%s surface %d has a material" % [id, i])


func test_the_crucible_is_a_lab_not_a_ruin() -> void:
	var d := Crucible.new()
	d._build()
	var c: Dictionary = d.dressing.counts
	for k in ["lab_bench", "lab_tank", "lab_tank_broken", "lab_server", "lab_console", "lab_post", "lab_pipes", "lab_cables",
			"lab_lamp", "lab_vines", "lab_litter", "furniture"]:
		check(c.get(k, 0) > 0, "%s placed (%d)" % [k, c.get(k, 0)])
	for k in ["crystal", "coral", "column", "sconce", "sig_arch", "sig_pillar"]:
		eq(c.get(k, 0), 0, "no %s in a lab" % k)
	var keep := d._keep_clear()
	for p in d.dressing.prop_points:
		for a in keep:
			if Vector2(a.x - p.x, a.z - p.z).length() < 2.0:
				check(false, "a prop at %s crowds an objective at %s" % [p, a])
	var arena := d._area(d.layout.room_rect("M")).grow(-1.5)
	check(not d.dressing.prop_points.any(func(p): return arena.has_point(Vector2(p.x, p.z))), "no props in the boss arena")
	check(d.dressing.find_children("*", "CollisionObject3D", true, false).is_empty(), "the dressing has no collision")
	var again := Crucible.new()
	again._build()
	eq(again.dressing.counts, c, "same seed, same dressing")
	d.free()
	again.free()
