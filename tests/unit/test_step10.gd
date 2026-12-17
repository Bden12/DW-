extends TestCase
## Step 10: creature models (ModelLibrary recipes, CreatureModel animation, Combatant hookup).


func _height_of(m: Node3D) -> float:
	var top := 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n := mi as MeshInstance3D
		var aabb: AABB = _xf(n) * n.mesh.get_aabb()
		top = maxf(top, aabb.end.y)
	return top


## Transform of n relative to the scene root, without needing a tree.
func _xf(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent() as Node3D
	while p:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t


func test_npc_people_are_modelled() -> void:
	for id in ModelLibrary.NPC_IDS:
		var m := ModelLibrary.build(id, Color(0.5, 0.5, 0.5), Enums.Element.WATER)
		check(ModelLibrary.has_recipe(id) and ModelLibrary.art_path(id) != "", "%s has a recipe and a glb" % id)
		check(m.hips != null and m.head != null and m.arms.size() == 2 and m.legs.size() == 2, "%s has the human rig" % id)
	var n := Npc.new()
	n.model_id = &"scout"
	n.display_name = "T"
	Engine.get_main_loop().root.add_child(n)
	check(n.person != null, "an Npc with a model id builds its person")
	n.queue_free()


func test_every_recipe_builds() -> void:
	for id in ModelLibrary.IDS:
		var m := ModelLibrary.build(id, Color(0.5, 0.5, 0.5), Enums.Element.FIRE)
		check(not m.imported, "%s is a stand-in (no art/models override yet)" % id)
		check(m.hips != null, "%s has hips" % id)
		check(m.glows.size() >= 1, "%s has a glowing core" % id)
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		if ModelLibrary.art_path(id) == "":
			check(meshes.size() >= 8 and meshes.size() <= 80, "%s part count %d inside budget" % [id, meshes.size()])
		else:   # Blender-built: one mesh per joint and material group, held to a triangle budget
			var tris := 0
			for mi in meshes:
				var mesh: Mesh = (mi as MeshInstance3D).mesh
				for si in mesh.get_surface_count():
					var a := mesh.surface_get_arrays(si)
					tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var cap := 35000 if id in [&"gloam_matriarch", &"spire_leviathan"] else 30000   # bosses: up to 35k (step 162)
			if id in SliceContent.FORM_IDS and id != &"cindrel":
				cap = 25000   # player forms: up to 25k (step 176); Cindrel is the converted fox (about 30k, its source is not in the repo)
			check(meshes.size() >= 3 and tris >= 4000 and tris <= cap, "%s: %d parts, %d triangles inside budget" % [id, meshes.size(), tris])
		m.free()


func test_models_fit_their_bodies() -> void:
	for id in [&"cindrel", &"pyrefang", &"magmaul"]:
		var f := SliceContent.form(id)
		var m := ModelLibrary.build(id, f.color, f.element)
		var h := _height_of(m)
		check(h > f.body_height * 0.85 and h < f.body_height * 1.25,
			"%s is %.2f m tall for a %.2f m body" % [id, h, f.body_height])
		m.free()


func test_ids_and_fallback() -> void:
	eq(ModelLibrary.id_for("Spire Leviathan"), &"spire_leviathan")
	eq(ModelLibrary.id_for("Gristlehop"), &"gristlehop")
	for kind in ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern", "Sluiceguard", "Spire Leviathan"]:
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(kind)), kind + " has a recipe")
	eq(ModelLibrary.override_path(&"cindrel"), "", "no imported override shipped")
	var m := ModelLibrary.build(&"nobody", Color.RED, Enums.Element.NEUTRAL)
	check(m.hips != null and m.glows.size() >= 1, "unknown ids get a readable capsule")
	m.free()
	check(ModelLibrary.glow_color(Enums.Element.FIRE) != ModelLibrary.glow_color(Enums.Element.WATER),
		"elements glow differently")


func test_flyers_and_limbs() -> void:
	var s := ModelLibrary.build(&"stormwing", Color.WHITE, Enums.Element.THUNDER)
	check(s.flyer and s.wings.size() == 2, "Stormwing flies on two wings")
	s.free()
	var c := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
	eq(c.legs.size(), 2)
	eq(c.arms.size(), 2)
	eq(c.tail.size(), 3)
	check(c.find_child("hand_r", true, false) != null, "has a weapon hand")
	c.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Longblade")))
	check(c.find_child("Weapon", true, false) != null, "holds the weapon")
	c.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe")))
	eq(c.find_children("Weapon", "", true, false).size(), 1, "swapping weapons replaces the old one")
	c.free()


func test_actions_and_flash() -> void:
	var m := ModelLibrary.build(&"cindrel", Color(0.9, 0.4, 0.2), Enums.Element.FIRE)
	m._ready()
	var rest := m.hips.position
	m.trigger("attack")
	eq(m.current_action(), "attack")
	m._process(0.1)
	check(m.hips.position.z < rest.z, "lunges forward (-Z) mid-swing")
	m.trigger("hit")
	eq(m.current_action(), "attack", "a flinch doesn't cancel a swing")
	m._process(0.5)
	eq(m.current_action(), "", "the swing ends")
	m.trigger("hit")
	eq(m.current_action(), "hit")
	m.flash(true)
	eq(m._mats[0].albedo_color, Color.WHITE, "flashes white")
	m.flash(false)
	eq(m._mats[0].albedo_color, Color(0.9, 0.4, 0.2), "back to its colour")
	m.trigger("die")
	m._process(2.0)
	eq(m.current_action(), "die", "stays down")
	m.trigger("attack")
	eq(m.current_action(), "die", "the dead don't swing")
	m.reset()
	eq(m.current_action(), "", "gets back up")
	m.free()


func test_combatant_attach() -> void:
	var c := Combatant.new()
	c.build_body(Color.RED, 0.5, 1.6)
	c.attach_model(ModelLibrary.build(&"cindrel", Color.RED, Enums.Element.FIRE), 1.6)
	check(c.model != null and c.model.get_parent() == c.body_mesh, "model hangs under body_mesh")
	eq(c.body_mesh.mesh, null, "capsule hidden")
	near(c.body_mesh.position.y + c.model.position.y, 0.0, 0.0001, "model origin on the ground")
	eq(c.model.mover, c)
	c.receive({"damage": 1, "crit": false, "blocked": false})
	eq(c.model.current_action(), "hit", "taking damage flinches")
	c.build_body(Color.RED, 0.5, 1.6)
	eq(c.model, null, "a rebuilt body drops the old model")
	c.free()


func test_player_dresses_and_evolves() -> void:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	check(pc.model != null and pc.model.id == &"cindrel", "Cindrel model")
	check(pc.model.find_child("Weapon", true, false) != null, "weapon in hand")
	pc.become(SliceContent.form(&"magmaul"))
	check(pc.model != null and pc.model.id == &"magmaul", "evolving swaps the model")
	check(pc.model.find_child("Weapon", true, false) != null, "still armed")
	pc.free()


func test_coil_segment() -> void:
	var s := ModelLibrary.coil_segment(0.9, Color.BLUE, Enums.Element.WATER, true)
	var parts := s.find_children("*", "MeshInstance3D", true, false)
	if ModelLibrary.art_path(&"spire_leviathan_coil") == "":
		check(parts.size() >= 5, "plates, fins and a spine")
	else:
		check(parts.size() >= 2, "a Blender-built segment and its spine")
	s.free()
