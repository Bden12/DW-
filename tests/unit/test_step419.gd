extends TestCase
## Step 419 (docs/PLAN-top-tier.md row T7): Ascended veins and the Aetherforged gleam on held weapons.


func _pass(g: GearItem, slot := "metal") -> ShaderMaterial:
	var w: Node3D = own(ModelLibrary.item_shape(g))
	var m := ModelLibrary.weapon_slot_material(w, slot)
	return m.next_pass as ShaderMaterial if m else null


func test_every_power_has_a_colour_that_is_not_red_or_aether() -> void:
	var aether: Color = ModelLibrary.GRADE_TRIM[Enums.Grade.OMEGA]
	for id in Tuning.IMPLICITS:
		if Tuning.IMPLICITS[id].slot != "weapon":
			continue
		check(ModelLibrary.VEIN_COLORS.has(id), "%s has a colour" % id)
		var c: Color = ModelLibrary.VEIN_COLORS.get(id, Color.RED)
		check(c.s < 0.5 or (c.h > 0.06 and c.h < 0.92), "%s isn't red" % id)
		check(c.s < 0.3 or absf(c.h - aether.h) > 0.05, "%s isn't Omega's aether" % id)


func test_only_layered_weapons_pay_for_the_pass() -> void:
	for fam in SliceContent.FAMILIES:
		var g := GearItem.of_weapon(SliceContent.weapon(fam, Enums.Grade.OMEGA), Enums.Rarity.MYTHIC)
		check(_pass(g) == null, "%s: a plain one has none" % fam)
		g.aetherforged = true
		var m := _pass(g)
		check(m != null and m.get_shader_parameter("forged") == 1.0 and m.get_shader_parameter("veins") == 0.0, "%s: forged" % fam)
		g.implicit = &"swift"
		m = _pass(g)
		check(m != null and m.get_shader_parameter("veins") == 1.0 and m.get_shader_parameter("vein_color") == ModelLibrary.VEIN_COLORS[&"swift"], "%s: veins" % fam)
		check(m.get_shader_parameter("reach") > 0.1, "%s: a reach for the gleam" % fam)
