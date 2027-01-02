extends TestCase
## Step 740 (docs/PLAN-boss-mythics.md section 8): every boss Mythic has a model of its own, in hand, worn, on cards and in films, and keeps
## its family's grip and reach.

var dice := rng(740)


func _piece(id: StringName, grade: int = Enums.Grade.DELTA) -> GearItem:
	var drop := BossMythics.roll_drop(dice, 60, Enums.Mode.HARD, 0)
	drop.grade = grade
	var g := BossMythics.make(dice, id, drop)
	g.implicit = &""
	return g


func _plain(like: GearItem) -> GearItem:
	return GearItem.of_weapon(like.weapon, like.rarity) if like.is_weapon() else GearItem.of_armor(like.armor, like.rarity)


func _meshes(root: Node) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.mesh)
	return out


func test_every_piece_has_its_own_model_and_colours() -> void:
	for id: StringName in BossMythics.ROWS:
		var g := _piece(id)
		check(MythicLooks.art(g) != "", "%s has a model of its own" % id)
		check(MythicLooks.LOOKS.has(id), "%s has its colours" % id)
		eq(MythicLooks.art(_plain(g)), "", "%s: a plain piece of the family wears the family's model" % id)
		check(GearArt.look_key(g) != GearArt.look_key(_plain(g)), "%s: cards and the worn model tell it from a plain one" % id)
	for id: StringName in MythicLooks.LOOKS:
		check(BossMythics.has(id), "%s is a piece" % id)
		for slot: String in MythicLooks.LOOKS[id]:
			var c: Color = MythicLooks.LOOKS[id][slot]
			check(not (c.s > 0.55 and c.v > 0.45 and (c.h < 0.035 or c.h > 0.94)), "%s %s is no warning red" % [id, slot])


func test_weapons_keep_the_familys_grip_and_reach() -> void:
	for id: StringName in BossMythics.ROWS:
		if not BossMythics.ROWS[id].weapon:
			continue
		for grade in [Enums.Grade.DELTA, Enums.Grade.OMEGA]:
			var g := _piece(id, grade)
			var mine := ModelLibrary.item_shape(g)
			var family := ModelLibrary.item_shape(_plain(g))
			var a: AABB = (mine.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
			var b: AABB = (family.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
			check((mine.get_node("Mesh") as MeshInstance3D).mesh != (family.get_node("Mesh") as MeshInstance3D).mesh, "%s: not the family's mesh" % id)
			# Worn on the fist, a weapon runs down the arm (y); held, it runs out from the hand (z).
			var axis := 1 if BossMythics.ROWS[id].family in ["Gauntlets", "Talons", "Breakers"] else 2
			check(absf(a.position[axis] - b.position[axis]) <= 0.04, "%s grade %d: the family's reach (%.3f vs %.3f)" % [id, grade, a.position[axis], b.position[axis]])
			check(absf(a.end[axis] - b.end[axis]) <= 0.04, "%s grade %d: the family's length behind the hand (%.3f vs %.3f)" % [id, grade, a.end[axis], b.end[axis]])
			eq(str(mine.get_meta("off_grip", [])), str(family.get_meta("off_grip", [])), "%s: the off hand holds it where it holds the family's" % id)
			for slot in ["metal", "edge", "dark"]:
				check(ModelLibrary.weapon_slot_material(mine, slot) != null, "%s: has %s, for the grade and the endgame layers" % [id, slot])
			ModelLibrary.discard(mine)
			ModelLibrary.discard(family)


func test_armor_is_worn_by_every_form_and_swaps() -> void:
	for id: StringName in BossMythics.ROWS:
		if BossMythics.ROWS[id].weapon:
			continue
		var g := _piece(id)
		var core := g.armor.slot == ArmorDef.Slot.CORE
		var card := ArmorShapes.item_shape(g, true)
		check(not _meshes(card).is_empty(), "%s shows in a small slot" % id)
		ModelLibrary.discard(card)
		for form: StringName in ArmorShapes.FIT:
			var f := SliceContent.form(form)
			var m := ModelLibrary.build(f.id, f.color, f.element)
			var plain := _plain(g)
			ArmorShapes.dress(m, plain if core else null, null if core else plain)
			var was := _worn(m)
			ArmorShapes.dress(m, g if core else null, null if core else g)
			var now := _worn(m)
			check(not now.is_empty(), "%s is worn by %s" % [id, form])
			check(now != was, "%s on %s: swapping it for a plain piece of its family and grade redraws" % [id, form])
			var part := &"chest" if core else &"back"
			check(ArmorShapes.part_mesh(MythicLooks.art(g), part, 3, form) != null, "%s is fitted to %s" % [id, form])
			ModelLibrary.discard(m)


func _worn(m: CreatureModel) -> Array:
	var out: Array = []
	for n in m.find_children(ArmorShapes.NODE_PREFIX + "*", "Node3D", true, false):
		out.append_array(_meshes(n))
	return out
