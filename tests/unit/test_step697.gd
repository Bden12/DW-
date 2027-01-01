extends TestCase
## Step 697: Armor Cores have models (docs/art/armor.md), worn on every form and drawn on cards.

const CORES := ["Bark Plate", "Tide Mail", "Cinder Coat", "Storm Harness", "Gloam Shroud", "Bloodrust Cage"]
const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


func _gear(family: String, grade: int) -> GearItem:
	return GearItem.of_armor(SliceContent.armor(family, grade))


func _worn(model: CreatureModel) -> Array:
	return model.find_children(ArmorShapes.NODE_PREFIX + "*", "Node3D", true, false)


func _tris(n: Node) -> int:
	var out := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(i)
			var index = arrays[Mesh.ARRAY_INDEX]
			out += (index.size() if index != null and index.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return out


func test_every_core_has_a_shape_at_every_grade_within_budget() -> void:
	for family: String in CORES:
		check(SliceContent.ARMOR_FAMILIES.has(family), family + " is a family")
		var seen := {}
		for grade in 7:
			var root := ArmorShapes.item_shape(_gear(family, grade))
			var tris := _tris(root)
			check(tris > 200, "%s %d has a model" % [family, grade])
			check(tris <= 8500, "%s %d is in budget (%d)" % [family, grade, tris])
			for part in [&"shoulder", &"chest"]:
				check(ArmorShapes.part_mesh(family, part, grade) != null, "%s %d has its %s" % [family, grade, part])
			for form: StringName in FORMS:
				check(ArmorShapes._family(family).has(StringName("chest__%s" % form)), "%s has a yoke fitted to %s" % [family, form])
			seen[GearArt.look_key(_gear(family, grade))] = true
			root.free()
		eq(seen.size(), 7, family + ": each grade is its own picture")


func test_item_shape_and_card_take_armor() -> void:
	var g := _gear("Tide Mail", Enums.Grade.DELTA)
	var root := ModelLibrary.item_shape(g)
	eq(String(root.name), "Armor", "an armor piece gets its own shape, not a weapon's")
	root.free()
	check(GearArt.has_model(g), "the card draws the model")


func test_deep_mark_only_on_deep_pieces() -> void:
	var plain := _gear("Bark Plate", Enums.Grade.BETA)
	var deep := _gear("Bark Plate", Enums.Grade.BETA)
	deep.perk = &"deep_lamplighter"
	var a := ArmorShapes.item_shape(plain)
	var b := ArmorShapes.item_shape(deep)
	check(_tris(b) > _tris(a), "Lampwright Plate carries its lantern")
	check(GearArt.look_key(plain) != GearArt.look_key(deep), "and is drawn as itself")
	a.free()
	b.free()


func test_worn_on_every_form_swapped_and_taken_off() -> void:
	for form: StringName in FORMS:
		var f := SliceContent.form(form)
		var m := ModelLibrary.build(f.id, f.color, f.element)
		ArmorShapes.dress(m, _gear("Bloodrust Cage", 6), null)
		var first := _worn(m).size()
		check(first >= 3, "%s wears pauldrons and collar (%d)" % [form, first])
		ArmorShapes.dress(m, _gear("Bloodrust Cage", 6), null)
		eq(_worn(m).size(), first, "%s: dressing twice adds nothing" % form)
		ArmorShapes.dress(m, _gear("Bark Plate", 6), null)
		eq(_worn(m).size(), first, "%s: a swap replaces" % form)
		ArmorShapes.dress(m, null, null)
		eq(_worn(m).size(), 0, "%s: bare again" % form)
		m.free()


func test_raised_arm_rolls_the_pauldron_out() -> void:
	var f := SliceContent.form(&"pyrefang")
	var m := ModelLibrary.build(f.id, f.color, f.element)
	ArmorShapes.dress(m, _gear("Bark Plate", 0), null)
	var rolls := _worn(m).filter(func(n): return n is ArmorRoll)
	eq(rolls.size(), 2, "one a side")
	for r: ArmorRoll in rolls:
		r.arm.rotation.x = 2.8
		r._process(0.0)
		check(r.rotation.z * r.side > 0.1, "the outer edge lifts")
		r.arm.rotation.x = 0.0
		r._process(0.0)
		near(r.rotation.z, 0.0, 0.001, "and settles")
	m.free()
