extends TestCase
## GDD 21 §3 E1/E2: the field kit (boulders in three sizes, cliff faces, the Spire's gate front)
## is built, within the budgets of tools/blender/build_field_props.py, and placed by Saltmere.

const CAPS := {&"boulder_s": 120, &"boulder_m": 340, &"boulder_l": 340, &"cliff_a": 1100,
	&"cliff_b": 1100, &"cliff_c": 1100, &"spire_gate": 9000}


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
