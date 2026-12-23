extends SceneTree
## Step 443: does everything an AmbushRoom sends out come out on open ground? For every room and corridor ambush of the seven
## dungeons, with a player standing at many places in it: the spots its styles aim at (AmbushRoom), as SpawnStyle moves them.
##   $GODOT --headless --path . --script res://tools/spawn_spots.gd
## Prints each room with bad spots (inside a wall or pillar, or over nothing) and "SPAWN_SPOTS <n> bad of <all>"; exits 1 on any.

const DRAWS := 150


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var makers := [DrownedSpire, BlightrootHollow, Crucible, DawnSanctum, MoonwellSanctum, StarfallSanctum, OrreryCitadel]
	var bad := 0
	var all := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 443
	for m in makers:
		var d: Node3D = m.new()
		d.mode = Enums.Mode.NIGHTMARE
		root.add_child(d)
		var pc := PlayerController.new()
		pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
		root.add_child(pc)
		pc.process_mode = Node.PROCESS_MODE_DISABLED
		for i in 4:
			await physics_frame
		var rooms: Array = d.find_children("*", "Node3D", true, false).filter(func(n): return n is AmbushRoom)
		for r: AmbushRoom in rooms:
			r.process_mode = Node.PROCESS_MODE_DISABLED
			var sp := SpawnStyle.new()
			sp.process_mode = Node.PROCESS_MODE_DISABLED
			r.get_parent().add_child(sp)
			var miss := 0
			var eg := ""
			for i in DRAWS:
				var at := r.global_position + Vector3(dice.randf_range(-0.5, 0.5) * (r.size.x - 1.2), 0, dice.randf_range(-0.5, 0.5) * (r.size.y - 1.2))
				if not _open(at):
					continue   # the player can't stand there either
				pc.global_position = at
				for how in ["any", "under", "beside"]:
					var want: Vector3 = r._spawn_point() if how == "any" else r._around_player(0.0 if how == "under" else 3.0)
					var spot := sp._free_spot(want)
					all += 1
					if not _open(spot):
						miss += 1
						eg = "%s: player %s, aimed %s, out at %s" % [how, at.snappedf(0.1), want.snappedf(0.1), spot.snappedf(0.1)]
			bad += miss
			if miss > 0:
				print("  %s %s (%s): %d bad, e.g. %s" % [m.get_global_name(), r.room_id, "sealed" if r.seals else "corridor", miss, eg])
			sp.free()
		print("%s: %d rooms" % [m.get_global_name(), rooms.size()])
		pc.free()
		d.free()
		await physics_frame
	print("SPAWN_SPOTS %d bad of %d" % [bad, all])
	quit(1 if bad > 0 else 0)


## Its own check, not SpawnStyle's: floor under the spot, and its middle not inside anything.
func _open(at: Vector3) -> bool:
	var space := root.get_world_3d().direct_space_state
	var bodies: Array[RID] = []
	for g in ["players", "enemies"]:
		for c in get_nodes_in_group(g):
			if c is CollisionObject3D:
				bodies.append(c.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 1.0, 0))
	ray.exclude = bodies
	var pt := PhysicsPointQueryParameters3D.new()
	pt.position = at + Vector3(0, 1.0, 0)
	pt.exclude = bodies
	return not space.intersect_ray(ray).is_empty() and space.intersect_point(pt, 1).is_empty()
