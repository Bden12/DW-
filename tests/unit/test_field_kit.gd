extends TestCase
## GDD 21 §3 E1/E2: the field kit (boulders in three sizes, cliff faces, the Spire's gate front)
## is built, within the budgets of tools/blender/build_field_props.py, and placed by Saltmere.

const CAPS := {&"boulder_s": 120, &"boulder_m": 340, &"boulder_l": 340, &"cliff_a": 1100,
	&"cliff_b": 1100, &"cliff_c": 1100, &"spire_gate": 11000, &"waystone": 3200}


func test_kit_is_built_and_within_budget() -> void:
	for id in FieldKit.IDS:
		check(FieldKit.has(id), "piece built: %s" % id)
		var tris := FieldKit.triangles(id)
		check(tris > 20 and tris <= CAPS[id], "%s within budget (%d <= %d)" % [id, tris, CAPS[id]])


func test_materials_swap_by_slot() -> void:
	var m := FieldKit.mesh(&"spire_gate", SaltmereFlats.THEME)
	for i in m.get_surface_count():
		check(m.surface_get_material(i) != null, "gate surface %d has a game material" % i)
	var rock := FieldKit.mesh(&"cliff_a", SaltmereFlats.THEME)
	check(rock.surface_get_material(0) is ShaderMaterial, "cliff faces use the cliff shader")


func test_saltmere_places_faces_boulders_and_the_gate() -> void:
	var f := SaltmereFlats.new()
	f.build()
	check(f.counts.get("cliff_face", 0) > 40, "cliff faces placed (%d)" % f.counts.get("cliff_face", 0))
	check(f.counts.get("boulder", 0) > 50, "boulders placed")
	check(f.get_node_or_null("GateFront") != null, "the gate front stands")
	check(f.gate_door != null, "the gate still has its door")
	f.free()


func test_boulders_faces_and_gate_are_solid() -> void:
	var f := SaltmereFlats.new()
	f.build()
	var solids := 0
	var in_doorway := 0
	var door_at: Vector3 = f.gate_door.position
	for ch in f.get_children():
		# Standing bodies only: the door is a body too, and the ground tiles are bodies at y = 0.
		if ch is StaticBody3D and not ch is Interactable and ch.position.y > 0.3:
			solids += 1
			var d := Vector2(ch.position.x - door_at.x, ch.position.z - door_at.z)
			if absf(d.x) < 1.5 and absf(d.y) < 1.0:
				in_doorway += 1
	var wanted: int = f.counts.get("boulder", 0) + f.counts.get("cliff_face", 0)
	check(solids >= wanted, "every boulder and cliff face has a collider (%d bodies, %d pieces)" % [solids, wanted])
	check(in_doorway == 0, "nothing solid stands in the doorway you walk through (%d)" % in_doorway)
	f.free()


func test_vegetation_pieces_are_built_and_trunk_matches_collider() -> void:
	for id in FieldKit.TREES:
		var bark := FieldKit.part(id, "bark")
		var leaf := FieldKit.part(id, "leaf")
		check(bark != null and leaf != null, "%s has bark and leaf surfaces" % id)
		if bark == null:
			continue
		# FieldArea._tree's collider is 0.28 m radius at scale 1: the trunk's foot must fit it.
		var widest := 0.0
		for v in bark.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if v.y < 0.4:
				widest = maxf(widest, Vector2(v.x, v.z).length())
		check(widest > 0.2 and widest <= 0.31, "%s trunk foot %.2f m matches the 0.28 m collider" % [id, widest])
	for id in FieldKit.TUFTS:
		check(FieldKit.part(id, "grass") != null, "%s has blades" % id)


func test_gate_void_is_the_kits_pointed_arch() -> void:
	var f := SaltmereFlats.new()
	f.build()
	var d: DungeonDoor = f.gate_door
	check(d.arch_spring > 0.5 and not d.stone_frame, "the gate door fills the kit's pointed doorway")
	check(is_equal_approx(d.arch_half_width(2.0), d.width * 0.5), "vertical jambs up to the springing")
	check(d.arch_half_width(d.height * 0.9) < d.width * 0.25, "the arch narrows toward the apex")
	check(d.arch_half_width(d.height) <= 0.001, "and meets in a point")
	check(d.lock_text != "", "the siege still shuts it (rot over the opening)")
	d.set_lock("")
	check(d.lock_text == "", "and it opens again")
	f.free()
