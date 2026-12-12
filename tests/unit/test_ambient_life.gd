extends TestCase
## GDD 21 §3 E4: ambient life is placed, is purely visual (no collision, no physics, no script
## per instance) and stays small enough for the perf budgets.


func _descendants(root: Node) -> Array:
	var out := []
	var stack := [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		stack.append_array(n.get_children())
	return out


func test_field_has_gulls_dragonflies_and_fish() -> void:
	var f := SaltmereFlats.new()
	f.build()
	check(f.ambient.get("gulls", 0) >= 3, "gulls over the river (%d)" % f.ambient.get("gulls", 0))
	check(f.ambient.get("dragonflies", 0) >= 6, "dragonflies at the shores (%d)" % f.ambient.get("dragonflies", 0))
	check(f.ambient.get("fish", 0) >= 3, "fish shadows in the river (%d)" % f.ambient.get("fish", 0))
	check(f.ambient.gulls <= 8 and f.ambient.dragonflies <= 16 and f.ambient.fish <= 24, "kept small")
	for id in ["Gulls", "Dragonflies", "FishShadows"]:
		var n := f.get_node_or_null(id) as MultiMeshInstance3D
		check(n != null, "%s is one MultiMesh" % id)
		if n:
			check(n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % id)
			check(n.multimesh.custom_aabb.size.length() > 1.0, "%s has a culling box" % id)
	f.free()


func test_fish_shadows_lie_on_the_river() -> void:
	var f := SaltmereFlats.new()
	f.build()
	var n := f.get_node("FishShadows") as MultiMeshInstance3D
	for i in n.multimesh.instance_count:
		var at := n.multimesh.get_instance_transform(i).origin
		var c := f.layout.cell_of(at)
		check(f.layout.at(c.x, c.y) == "~", "fish %d starts over water" % i)
		check(at.y < 0.0, "fish %d is below ground level" % i)
	f.free()


func test_spire_has_drips_and_motes_without_collision() -> void:
	var d := DrownedSpire.new()
	d._build()
	var c: Dictionary = d.dressing.counts
	check(c.get("ambient_drip", 0) > 0 and c.get("ambient_drip", 0) == d.dressing.puddle_points.size(),
		"a drip over every puddle (%d)" % c.get("ambient_drip", 0))
	check(c.get("ambient_mote", 0) >= 20 and c.get("ambient_mote", 0) <= 120, "motes in the rooms (%d)" % c.get("ambient_mote", 0))
	for id in ["Drips", "Ripples", "Motes"]:
		check(d.dressing.get_node_or_null(id) != null, "%s placed" % id)
	check(not _descendants(d.dressing).any(func(n): return n is CollisionObject3D), "no collision in the dressing")
	d.free()


func test_shader_compiles_for_every_kind() -> void:
	for kind in [AmbientLife.GULL, AmbientLife.DRAGONFLY, AmbientLife.FISH, AmbientLife.DRIP, AmbientLife.RIPPLE, AmbientLife.MOTE]:
		var m := AmbientLife._material(kind, Color.WHITE, 0.0)
		check(m != null and m.shader != null, "material for kind %d" % kind)
		check(AmbientLife._mesh(kind).get_faces().size() > 0 or kind >= AmbientLife.DRIP, "mesh for kind %d" % kind)
