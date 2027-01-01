extends TestCase
## Step 698: Armor Boards have models (docs/art/armor.md), worn low on the back of every form and drawn on cards.

const BOARDS := ["Scout Board", "Sage Board", "Bulwark Board", "Catalyst Board", "Siege Board", "Longsight Board"]
const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


func _gear(family: String, grade: int) -> GearItem:
	return GearItem.of_armor(SliceContent.armor(family, grade))


func _worn(model: CreatureModel) -> Array:
	return model.find_children(ArmorShapes.NODE_PREFIX + "*", "Node3D", true, false)


func _box(n: Node3D) -> AABB:
	var out := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func _tris(n: Node) -> int:
	var out := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(i)
			var index = arrays[Mesh.ARRAY_INDEX]
			out += (index.size() if index != null and index.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return out


func test_every_board_has_a_shape_at_every_grade_within_budget() -> void:
	for family: String in BOARDS:
		eq(SliceContent.armor(family).slot, ArmorDef.Slot.BOARD, family + " is a board")
		var last := 0.0
		for grade in 7:
			var root := ArmorShapes.item_shape(_gear(family, grade))
			var tris := _tris(root)
			check(tris > 150, "%s %d has a model (%d)" % [family, grade, tris])
			check(tris <= 6000, "%s %d is in budget (%d)" % [family, grade, tris])
			var size := _box(root).size   # the card shows Cindrel's board, modelled at 1.3
			check(size.x <= 1.4 and size.y <= 0.8, "%s %d grows out, not up (%s)" % [family, grade, size])
			if grade == 6:
				check(size.x > last, "%s: Omega is the widest" % family)
			else:
				last = maxf(last, size.x)
			ModelLibrary.discard(root)


func test_deep_boards_carry_their_mark() -> void:
	for row in [["Scout Board", &"deep_afterglow"], ["Bulwark Board", &"deep_embrace"]]:
		var deep := _gear(row[0], Enums.Grade.BETA)
		deep.perk = row[1]
		var a := ArmorShapes.item_shape(_gear(row[0], Enums.Grade.BETA))
		var b := ArmorShapes.item_shape(deep)
		check(_tris(b) > _tris(a), "%s: the Deep one is marked" % row[0])
		ModelLibrary.discard(a)
		ModelLibrary.discard(b)


func test_worn_on_every_form_with_a_core() -> void:
	for form: StringName in FORMS:
		var f := SliceContent.form(form)
		var m := ModelLibrary.build(f.id, f.color, f.element)
		ArmorShapes.dress(m, null, _gear("Siege Board", 6))
		eq(_worn(m).size(), 1, "%s wears the board" % form)
		var box := _box(_worn(m)[0])
		check(box.end.z > 0.25 and box.get_center().z > 0.08, "%s: behind the body" % form)
		check(ArmorShapes._family("Siege Board").has(StringName("back__%s" % form)), "%s: a board fitted to it" % form)
		ArmorShapes.dress(m, _gear("Bark Plate", 6), _gear("Siege Board", 6))
		check(_worn(m).size() >= 6, "%s wears core and board together" % form)
		ArmorShapes.dress(m, null, null)
		eq(_worn(m).size(), 0, "%s: bare again" % form)
		ModelLibrary.discard(m)
