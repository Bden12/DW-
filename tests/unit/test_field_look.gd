extends TestCase
## Step 628 (PLAN-environments EN1): Saltmere's look. It changes what you see and nothing you play on.


func _field(look: bool, squares: bool, kind: GDScript = SaltmereFlats) -> FieldArea:
	Sim.repeat(628)
	FieldArea.rich_look = look
	var f: FieldArea = kind.new()
	f.name = "Field"
	f.rng.seed = 628
	if not squares:
		f.batch_square = 0.0
	f.build()
	FieldArea.rich_look = true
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


## Step 640: Gloamfen in the same system. Nothing you play on moves, and no plant hides a trap.
func test_gloamfen_keeps_its_ground() -> void:
	var old := _field(false, true, GloamfenField)
	var now := _field(true, true, GloamfenField) as GloamfenField
	var a := _solids(old, Transform3D.IDENTITY, [])
	var b := _solids(now, Transform3D.IDENTITY, [])
	check(a.size() > 500 and a == b, "the same colliders in the same places (%d, %d)" % [a.size(), b.size()])
	check(str(old.events.map(func(e): return e.kind)) == str(now.events.map(func(e): return e.kind)), "the same events rolled")
	var over := 0
	for id: StringName in FieldKit.SWARDS + FieldKit.FEN_MOOR + FieldKit.TALL:
		check(FieldKit.has(id) and FieldKit.triangles(id) <= 60, "%s built and within budget" % id)
		check(now.drifts.get(id, []).size() > 5, "%s grows (%d)" % [id, now.drifts.get(id, []).size()])
		for xf: Transform3D in now.drifts.get(id, []):
			for h in now.hazards:
				over += 1 if Vector2(h.position.x - xf.origin.x, h.position.z - xf.origin.z).length() < maxf(h.size.x, h.size.y) * 0.5 else 0
	check(over == 0, "none over a trap or a pool (%d)" % over)
	for id: StringName in FieldKit.FEN_TREES:
		check(FieldKit.part(id, "bark") != null and FieldKit.part(id, "leaves") != null and FieldKit.triangles(id) <= 1100, "%s built" % id)
	old.free()
	now.free()


## Step 640: the game reads COLOR_0; a piece exported with its shading in COLOR_1 shows none.
func test_baked_light_reaches_the_game() -> void:
	for id: StringName in FieldKit.CRAGS + FieldKit.RIMS:
		var low := 1.0
		for c: Color in FieldKit.mesh(id, SaltmereFlats.THEME).surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			low = minf(low, c.r)
		check(low < 0.8, "%s carries its baked light (%.2f)" % [id, low])


## Step 643: the Aetherworks in the same system: nothing you play on moves, and vents and laser runs stay bare.
func test_the_aetherworks_keep_their_ground() -> void:
	var old := _field(false, true, AetherworksField)
	var now := _field(true, true, AetherworksField) as AetherworksField
	var a := _solids(old, Transform3D.IDENTITY, [])
	var b := _solids(now, Transform3D.IDENTITY, [])
	check(a.size() > 500 and a == b, "the same colliders in the same places (%d, %d)" % [a.size(), b.size()])
	check(str(old.events.map(func(e): return e.kind)) == str(now.events.map(func(e): return e.kind)), "the same events rolled")
	check(now.counts.get("rubble", 0) > 50, "rubble along the broken edges (%d)" % now.counts.get("rubble", 0))
	var over := 0
	var runs := now._run_cell_set()
	for id: StringName in FieldKit.SWARDS + [&"ivy", &"gorse", &"fern", &"drygrass"]:
		check(now.drifts.get(id, []).size() > 5, "%s grows (%d)" % [id, now.drifts.get(id, []).size()])
		for xf: Transform3D in now.drifts.get(id, []):
			over += 1 if runs.has(now.layout.cell_of(xf.origin)) else 0
			for h in now.hazards:
				over += 1 if Vector2(h.position.x - xf.origin.x, h.position.z - xf.origin.z).length() < maxf(h.size.x, h.size.y) * 0.5 else 0
	check(runs.size() > 0 and over == 0, "none over a laser run or a vent (%d)" % over)
	old.free()
	now.free()


## Step 656: the Skyreach in the same system: nothing you play on moves, and nothing hangs over an edge or hides a hook line.
func test_the_skyreach_keeps_its_ground() -> void:
	var old := _field(false, true, SkyreachField)
	var now := _field(true, true, SkyreachField) as SkyreachField
	var a := _solids(old, Transform3D.IDENTITY, [])
	var b := _solids(now, Transform3D.IDENTITY, [])
	check(a.size() > 200 and a == b, "the same colliders in the same places (%d, %d)" % [a.size(), b.size()])
	check(str(old.events.map(func(e): return e.kind)) == str(now.events.map(func(e): return e.kind)), "the same events rolled")
	check(old.counts.get("sky_tree", 0) == now.counts.get("sky_tree", 0), "the same trees")
	var astray := 0
	for id: StringName in FieldKit.SWARDS + [&"starbloom", &"sedge", &"drygrass"]:
		check(now.drifts.get(id, []).size() > 5, "%s grows (%d)" % [id, now.drifts.get(id, []).size()])
		for xf: Transform3D in now.drifts.get(id, []):
			var c := now.layout.cell_of(xf.origin)
			astray += 1 if "v=".contains(now.layout.at(c.x, c.y)) else 0
	for xf: Transform3D in now.drifts.get(&"drygrass", []):
		astray += 1 if now._hook_line_dist(xf.origin) < SkyreachField.HOOK_CLEAR else 0
	check(astray == 0, "none over the edge, on a bridge or in a hook's line (%d)" % astray)
	for id: StringName in FieldKit.STAR_TREES:
		check(FieldKit.part(id, "leaves") != null and FieldKit.triangles(id) <= 1100, "%s built" % id)
	old.free()
	now.free()
