extends SceneTree
## Step 444: drops items in the Spire's crown wells (thrown every way) and on open floor, and
## checks a player could stand within reach of each. $GODOT --headless --fixed-fps 60 --path . --script res://tools/loot_reach.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	var arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)
	for i in 30:
		await physics_frame
	var p = arena.player if "player" in arena else get_nodes_in_group("players")[0]
	var theme := {}
	var at := Vector3(0, 0, 900)      # the chamber alone, on empty ground
	var chamber := CrownChamber.build(arena, at, theme)
	p.global_position = at + Vector3(0, 0.1, 9)
	p.set_physics_process(false)
	for i in 5:
		await physics_frame
	var wells := SpireLeviathan.well_centers(chamber.center)
	var drops: Array[Pickup] = []
	var open: Array[Pickup] = []
	for k in 40:
		var off := Vector3(cos(k), 0, sin(k)) * (k % 5) * 0.6
		drops.append(arena.drop_item(wells[k % 4] + off, {"type": "none", "name": "x"}))
		open.append(arena.drop_item(at + Vector3(14 + k % 7, 0, k / 7.0), {"type": "none", "name": "y"}))
	for i in 180:
		await physics_frame
	var bad := 0
	var far := 0.0
	for d in drops:
		var near_well := INF
		for w in wells:
			near_well = minf(near_well, Vector2(d.global_position.x - w.x, d.global_position.z - w.z).length())
		far = maxf(far, near_well)
		if near_well < SpireLeviathan.WELL_RADIUS + CrownChamber.RIM_WIDTH * 0.5:
			bad += 1
	print("%s loot_reach: %d of %d drops left inside a well, the furthest %.1f m from a well's middle" % ["FAIL" if bad else "PASS", bad, drops.size(), far])
	var moved := open.filter(func(d): return d._slide_to != Vector3.INF or d.global_position.distance_to(at + Vector3(17, 0, 3)) > 9.0).size()
	print("%s loot_reach: %d of %d drops on open floor slid" % ["FAIL" if moved else "PASS", moved, open.size()])
	quit(1 if bad or moved else 0)
