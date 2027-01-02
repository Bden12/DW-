extends TestCase
## Step 49: the Frontier Camp built (GDD 21 §2, C1-C4): the prop kit, holo signs, the Realm
## Portal as the centrepiece, keepers at the stalls and hooks for the camp to grow.


func _camp() -> FrontierCamp:
	var camp := FrontierCamp.new()
	camp._ready()
	for v in camp.vendors:
		v._ready()
	camp.portal._ready()
	return camp


## Names floating over things. Your own records, written on a plaque or the Wager's cup, are not names.
func _labels(n: Node) -> int:
	var k := 1 if n is Label3D and not n.name in [&"RecordsPlaque", &"WagerCupPlate"] else 0
	for c in n.get_children():
		k += _labels(c)
	return k


func test_prop_kit_is_built_and_within_budget() -> void:
	# Budgets as in tools/blender/build_props.py BUDGET.
	for id in PropKit.IDS:
		check(PropKit.has(id), "prop built: %s" % id)
		var tris := PropKit.triangles(id)
		var cap := 7000 if id == &"portal_ring" else (4000 if String(id).begins_with("stall_") else (1000 if String(id).begins_with("chest_") else 500))
		check(tris > 20 and tris <= cap, "%s within budget (%d <= %d)" % [id, tris, cap])


func test_prop_materials_swap_by_slot() -> void:
	var m := PropKit.mesh(&"stall_forge", Color(0.9, 0.55, 0.25))
	var names := []
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i)
		check(mat != null, "every surface has a game material")
		if mat is ShaderMaterial:
			names.append("panel")
		elif mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
			names.append("lit")
	check("panel" in names, "the alloy uses the camp's panel shader")
	check("lit" in names, "the stall's colour and the glow are lit")
	check(PropKit.mesh(&"stall_forge", Color(0.9, 0.55, 0.25)) == m, "cached per accent")


func test_every_stall_has_its_own_prop_sign_and_keeper() -> void:
	var camp := _camp()
	for v in camp.vendors:
		check(v.get_node_or_null(String(Vendor.PROP_AS.get(v.vendor_id, "stall_" + String(v.vendor_id)))) != null, "%s stands in its own stall" % v.vendor_id)
		check(v.sign != null and v.sign.text == v.display_name, "%s has a holo sign" % v.vendor_id)
		check(v.keeper != null, "%s has a keeper" % v.vendor_id)
		var g := v.color
		check(not (g.r > 0.7 and g.g < 0.4 and g.b < 0.4), "%s glows no danger red" % v.vendor_id)
	eq(_labels(camp), 0, "no floating labels left in camp")
	camp.free()


func test_portal_is_the_centrepiece() -> void:
	var camp := _camp()
	near(camp.portal.position.x, FrontierCamp.ORIGIN.x, 0.01, "the portal stands on the camp's middle line")
	near(camp.portal.position.y, FrontierCamp.RISE, 0.01, "up on the terrace")
	check(camp.portal.get_node_or_null("portal_ring") != null, "built from the kit")
	var d := FrontierCamp.SPAWN - camp.portal.position
	d.y = 0
	check(d.z > 3.4, "you arrive in front of it, off its dais")
	check(camp.portal.talk_range >= 3.5, "reachable from the dais's front step")
	camp.free()


func test_camp_grows_with_progress() -> void:
	var camp := _camp()
	for k in FrontierCamp.HOOKS:
		check(camp.hook(k) != null, "hook %s" % k)
	var banner := Node3D.new()
	camp.grow(banner, 1, "spire_banner")
	check(not banner.visible, "nothing to show before the Spire is cleared")
	var p := PlayerProgress.new()
	p.record_clear(&"drowned_spire", 600.0, Enums.Mode.NORMAL)
	camp.apply_progress(p)
	eq(camp.stage, 1, "the Spire cleared: stage 1")
	check(banner.visible, "what that stage brings shows")
	p.record_clear(&"drowned_spire", 500.0, Enums.Mode.HARD)
	eq(FrontierCamp.stage_of(p), 2, "cleared on Hard: stage 2")
	camp.free()
