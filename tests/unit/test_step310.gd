extends TestCase
## Step 310: the camp's stalls rebuilt: a prop of its own for every service, one moving piece on
## five of them, a working forge, and nothing in the keeper's way.


func test_every_stall_has_a_prop_of_its_own() -> void:
	var seen := {}
	for id in Vendor.ICONS:
		var prop: StringName = Vendor.PROP_AS.get(id, StringName("stall_%s" % id))
		check(PropKit.IDS.has(prop), "%s is in the kit" % prop)
		check(not seen.has(prop), "%s has a stall no other service uses" % id)
		seen[prop] = true


func test_moving_pieces_stand_on_their_stalls() -> void:
	var camp := FrontierCamp.new()
	camp._ready()
	for v in camp.vendors:
		if v.sign == null:
			v._ready()
		eq(v.moving != null, Vendor.MOVING.has(v.vendor_id), "%s: its moving piece" % v.vendor_id)
		if v.moving:
			var box: AABB = v.moving.get_aabb()
			check(PropKit.triangles(Vendor.MOVING[v.vendor_id][0]) <= 500, "%s: a small piece" % v.vendor_id)
			check(v.moving.position.y + box.position.y > 0.9, "%s: clear of the deck and the counter" % v.vendor_id)
		eq(v.has_node("Sparks") and v.has_node("Smoke"), v.vendor_id == &"forge", "%s: only the forge burns" % v.vendor_id)
	camp.free()


func test_the_keepers_corner_is_clear() -> void:
	# The keeper stands at (w / 2 + 0.75, 0.85); nothing of the stall may stand there.
	for id in Vendor.ICONS:
		var w := 3.4 if id == &"shardkeeper" else 2.6
		var at := Vector2(w * 0.5 + 0.75, 0.85)
		var m := PropKit.mesh(StringName("stall_%s" % id))
		var near := INF
		for s in m.get_surface_count():
			for p: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y > 0.2:
					near = minf(near, at.distance_to(Vector2(p.x, p.z)))
		check(near > 0.35, "%s leaves its keeper room (%.2f m)" % [id, near])
