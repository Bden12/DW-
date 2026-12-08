extends TestCase
## Step 13: set dressing (DungeonDressing) and environment materials for the Drowned Spire.


func _spire(m: Enums.Mode = Enums.Mode.NORMAL) -> DrownedSpire:
	var d := DrownedSpire.new()
	d.mode = m
	d._build()
	return d


func _collect(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		_collect(c, out)


func test_dressing_is_visual_only() -> void:
	var d := _spire()
	check(d.dressing != null, "the spire is dressed")
	var nodes := []
	_collect(d.dressing, nodes)
	check(not nodes.any(func(n): return n is CollisionObject3D or n is CollisionShape3D),
		"no collision in the dressing (it can't block a path, a spawn or a fight)")
	check(nodes.any(func(n): return n is MultiMeshInstance3D), "repeated pieces are batched")
	check(nodes.size() < 120, "batched: %d nodes, not thousands" % nodes.size())
	d.free()


func test_dressing_has_the_pieces() -> void:
	var d := _spire()
	var c: Dictionary = d.dressing.counts
	for kind in ["cap", "pilaster", "door_post", "puddle", "weed", "sconce", "crystal", "coral", "rubble", "ruin"]:
		check(c.get(kind, 0) > 0, "has %s (%d)" % [kind, c.get(kind, 0)])
	# Every room doorway gets a post on each side: 2 per doorway, shared where doorways meet.
	check(c.door_post >= 20, "door posts on every room doorway (%d)" % c.door_post)
	var lights := d.dressing.lights.size()
	check(lights >= 12 and lights <= 45, "a light per room plus some sconces and crystals (%d)" % lights)
	d.free()


func test_dressing_keeps_objectives_clear() -> void:
	var d := _spire()
	var keep := d._keep_clear()
	for p in d.dressing.prop_points:
		for k in keep:
			check(Vector2(p.x - k.x, p.z - k.z).length() >= DungeonDressing.AVOID_RADIUS,
				"prop at %s is clear of %s" % [p, k])
	# The boss arena's floor (its lightning grid) stays bare.
	var arena := Rect2(DrownedSpire.BOSS_CENTER.x - 15, DrownedSpire.BOSS_CENTER.z - 15, 30, 30)
	check(not d.dressing.prop_points.any(func(p): return arena.has_point(Vector2(p.x, p.z))), "no props in the boss arena")
	d.free()


func test_dressing_is_stable() -> void:
	var a := _spire()
	var b := _spire()
	eq(a.dressing.counts, b.dressing.counts, "same seed, same dressing")
	eq(a.dressing.prop_points, b.dressing.prop_points)
	a.free()
	b.free()
	var hard := _spire(Enums.Mode.HARD)
	check(hard.dressing.counts.get("pilaster", 0) > 0, "Hard (with the hidden room) dresses too")
	hard.free()


func test_env_materials_are_shared() -> void:
	var a := EnvMaterials.flagstone(Color.GRAY, Color.GREEN)
	var b := EnvMaterials.flagstone(Color.GRAY, Color.GREEN)
	check(a == b, "cached: one material per look")
	check(a.shader != null and a.shader.code.contains("stone_size"), "flagstone shader loads")
	check(EnvMaterials.stone_wall(Color.GRAY, Color.GREEN, Color.BLUE, 2.5).shader != null, "wall shader loads")
	check(EnvMaterials.water(Color.BLUE, Color.CYAN).shader != null, "water shader loads")
