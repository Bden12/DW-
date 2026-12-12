extends TestCase
## GDD 21 §3 E3: the Spire's wall kit is built within budget and each room theme gets its
## signature props, without collision.

const CAPS := {&"wall_trim": 260, &"wall_broken": 320, &"pillar": 260, &"arch": 420, &"rubble": 160,
	&"chain": 200, &"kelp": 120}


func test_kit_is_built_and_within_budget() -> void:
	for id in SpireKit.IDS:
		check(SpireKit.has(id), "piece built: %s" % id)
		var tris := SpireKit.triangles(id)
		check(tris > 10 and tris <= CAPS[id], "%s within budget (%d <= %d)" % [id, tris, CAPS[id]])


func test_materials_swap_by_slot() -> void:
	for id in SpireKit.IDS:
		var m := SpireKit.mesh(id, DrownedSpire.DRESSING)
		for i in m.get_surface_count():
			check(m.surface_get_material(i) != null, "%s surface %d has a game material" % [id, i])


func test_each_theme_gets_its_signature_props() -> void:
	var d := DrownedSpire.new()
	d._build()
	var c: Dictionary = d.dressing.counts
	for k in ["sig_pillar", "sig_kelp", "sig_wall_broken", "sig_wall_trim", "sig_chain", "sig_rubble", "sig_arch"]:
		check(c.get(k, 0) > 0, "%s placed (%d)" % [k, c.get(k, 0)])
	var nodes := []
	var stack := [d.dressing]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes.append(n)
		stack.append_array(n.get_children())
	check(not nodes.any(func(n): return n is CollisionObject3D), "signature props have no collision")
	d.free()
