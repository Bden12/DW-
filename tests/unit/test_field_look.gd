extends TestCase
## Step 628 (PLAN-environments EN1): Saltmere's look. It changes what you see and nothing you play on.


func _field(look: bool, squares: bool) -> SaltmereFlats:
	Sim.repeat(628)
	SaltmereFlats.rich_look = look
	var f := SaltmereFlats.new()
	f.name = "SaltmereFlats"
	f.rng.seed = 628
	f.batch_square = 35.0 if squares else 0.0
	f.build()
	SaltmereFlats.rich_look = true
	Sim.release()
	return f


## Every collision shape: where it stands and what it is.
func _solids(n: Node, at: Transform3D, out: Array) -> Array:
	var here := at * (n as Node3D).transform if n is Node3D else at
	if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
		var s := (n as CollisionShape3D).shape
		var size := ""
		for k in ["size", "radius", "height"]:
			if k in s:
				size += str(s.get(k))
		out.append("%s %s %s" % [s.get_class(), size, here])
	for c in n.get_children():
		_solids(c, here, out)
	return out


func _instances(f: FieldArea) -> Dictionary:
	var by := {}
	for c in f.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			by[mm.mesh] = by.get(mm.mesh, 0) + mm.instance_count
	return by


func test_the_look_moves_nothing_you_play_on() -> void:
	var old := _field(false, false)
	var now := _field(true, true)
	var a := _solids(old, Transform3D.IDENTITY, [])
	var b := _solids(now, Transform3D.IDENTITY, [])
	check(a.size() > 500 and a == b, "the same colliders in the same places (%d, %d)" % [a.size(), b.size()])
	check(str(old.events.map(func(e): return e.kind)) == str(now.events.map(func(e): return e.kind)), "the same events rolled")
	check(now.counts.get("sward", 0) > 500, "grass grows in drifts (%d)" % now.counts.get("sward", 0))
	check(now.counts.get("heather", 0) > 20 and now.counts.get("gorse", 0) > 3, "heather and gorse")
	check(old.counts.get("sward", 0) == 0, "none without the look")
	old.free()
	now.free()


func test_squares_hold_every_piece_once() -> void:
	var whole := _field(false, false)
	var cut := _field(false, true)
	check(_instances(whole) == _instances(cut), "the same pieces, in more batches")
	var e := {"mesh": null, "mat": null, "xf": [], "col": []}
	for i in 300:
		e.xf.append(Transform3D(Basis(), Vector3((i * 37) % 200 - 100, 0, (i * 53) % 200 - 100)))
		e.col.append(i)
	var got := []
	for q: Dictionary in cut._squares(e):
		for i in q.xf.size():
			got.append(q.col[i])
			check(q.xf[i] == e.xf[q.col[i]], "a piece keeps its place and tint")
			if floori(q.xf[i].origin.x / cut.batch_square) != floori(q.xf[0].origin.x / cut.batch_square) or floori(q.xf[i].origin.z / cut.batch_square) != floori(q.xf[0].origin.z / cut.batch_square):
				check(false, "a batch is wider than its square")
	got.sort()
	check(got == range(300), "every piece once")
	check(whole._squares(e).size() == 1, "one batch when it is off")
	whole.free()
	cut.free()


## New plants stay off the track, and low where fights are.
func test_plants_keep_clear() -> void:
	var f := _field(true, true)
	var fights: Array[Vector3] = []
	for ch in FieldArea.DRIFT_FIGHTS:
		for cell in f.layout.find(ch):
			fights.append(f.layout.center_v(cell))
	var tall := 0
	var astray := 0
	var on_track := 0
	var seen := 0
	for id: StringName in FieldKit.SWARDS + FieldKit.MOOR + FieldKit.TALL:
		check(FieldKit.has(id), "piece built: %s" % id)
		check(FieldKit.triangles(id) <= 60, "%s within budget (%d)" % [id, FieldKit.triangles(id)])
		var top := FieldKit.part(id, "grass").get_aabb().end.y
		var cap := FieldKit.part(id, "cap")
		if cap != null:
			top = maxf(top, cap.get_aabb().end.y)
		for xf: Transform3D in f.drifts.get(id, []):
			seen += 1
			var near := fights.any(func(p: Vector3) -> bool: return Vector2(p.x - xf.origin.x, p.z - xf.origin.z).length() < FieldArea.DRIFT_FIGHT)
			tall += 1 if near and top * xf.basis.y.length() > FieldArea.DRIFT_LOW + 0.001 else 0
			astray += 1 if f.rich_at(xf.origin) <= 0.0 else 0
			on_track += 1 if f._from_track(xf.origin) < 2.0 else 0
	check(seen > 500, "plants to look at (%d)" % seen)
	check(tall == 0, "nothing over %.2f m where fights are (%d)" % [FieldArea.DRIFT_LOW, tall])
	check(astray == 0, "none outside the stretch (%d)" % astray)
	check(on_track == 0, "none on the track (%d)" % on_track)
	f.free()


func test_other_places_draw_as_before() -> void:
	var g := EnvMaterials.ground(Color.GREEN, Color.YELLOW, Color.BROWN, Color.BEIGE)
	check(g.get_shader_parameter("relief_rect") == null, "ground has no relief unless asked")
	var c := EnvMaterials.cliff(Color.GRAY, Color.DIM_GRAY, Color.GREEN)
	check(c.get_shader_parameter("relief_rect") == null, "nor has rock")
	var s := SaltmereFlats.new()
	check(FieldKit.material("rock", GloamfenField.THEME) != FieldKit.material("rock", s.theme), "each region its own rock")
	s.free()


## Step 634: Saltmere's own trees keep the shared collider, and pieces that share a material keep their own shapes.
func test_wind_trees() -> void:
	for id: StringName in FieldKit.WIND_TREES:
		var bark := FieldKit.part(id, "bark")
		check(bark != null and FieldKit.part(id, "leaf") != null and FieldKit.part(id, "leaves") != null, "%s has bark, core and leaves" % id)
		check(FieldKit.triangles(id) <= 1100, "%s within budget (%d)" % [id, FieldKit.triangles(id)])
		var widest := 0.0
		for v in bark.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if v.y < 0.4:
				widest = maxf(widest, Vector2(v.x, v.z).length())
		check(widest > 0.2 and widest <= 0.31, "%s trunk foot %.2f m matches the 0.28 m collider" % [id, widest])
	var f := _field(true, true)
	var drawn := _instances(f)
	for id: StringName in FieldKit.WIND_TREES:
		check(drawn.get(FieldKit.part(id, "leaves"), 0) > 10, "%s stands in the field" % id)
	for id: StringName in FieldKit.TALL:
		check(drawn.get(FieldKit.part(id, "grass"), 0) > 20, "%s grows (%d)" % [id, drawn.get(FieldKit.part(id, "grass"), 0)])
	for c in f.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null and (c as MultiMeshInstance3D).multimesh.mesh == FieldKit.part(&"wind_tree_a", "leaves"):
			check((c as MultiMeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "only the core casts")
	f.free()
