extends TestCase
## Step 413: the sieges' models (SiegeKit). Looks only: numbers are tested in test_wards and test_siege*.


func _ward(id: StringName, tier: int, fork: StringName = &"") -> Ward:
	var w := Ward.new()
	w.id = id
	w.tier = tier
	w.fork = fork
	w._ready()
	return w


func test_every_piece_is_built_in_game_materials() -> void:
	for id in SiegeKit.PIECES:
		for part in SiegeKit.parts(id):
			var key := "%s/%s" % [id, part]
			check(SiegeKit.triangles(key) > 10, "%s has a mesh" % key)
			check(SiegeKit.triangles(key) <= 9000, "%s: %d triangles" % [key, SiegeKit.triangles(key)])
			var m := SiegeKit.mesh(key)
			for i in m.get_surface_count():
				check(m.surface_get_material(i) != null, "%s surface %d has a material" % [key, i])


func test_every_tier_and_fork_has_its_own_model() -> void:
	for id in WardDef.ORDER:
		var seen := {}
		for st in [[1, &""], [2, &""]] + WardDef.forks(id).keys().map(func(f): return [3, f]):
			var w := _ward(id, st[0], st[1])
			check(w.has_art(), "%s is modelled" % w.art_key())
			check(SiegeKit.has(w.art_key() + "_head"), "%s has a head that turns" % w.art_key())
			check(not seen.has(w.art_key()), "%s is its own model" % w.art_key())
			seen[w.art_key()] = true
			w.free()


func test_an_upgrade_swaps_the_model() -> void:
	var w := _ward(&"frost", 1)
	var first := w._body.mesh
	w.tier = 3
	w.fork = &"hail"
	w._refresh_model()
	check(w._body.mesh != first, "a new state, a new mesh")
	eq(w._head.get_child_count(), 1, "one head, not two")
	w.choke(2.0, true)
	check(w._crust.visible and not w._light.visible, "the crust shows and the light goes out")
	w.clear_choke()
	check(not w._crust.visible and w._light.visible, "and both come back")
	w.free()


func test_the_primitives_stand_in_without_the_kit() -> void:
	SiegeKit.use_art = false
	var w := _ward(&"beacon", 2)
	check(w._body == null and w._tier_marks.size() == 3, "the old post and rings")
	w.choke(1.0, true)
	check(w._crust != null, "and the old crust")
	w.free()
	var p := WardPlinth.new()
	p._ready()
	check(p.get_child_count() == 2, "a disc and a rune")
	p.free()
	SiegeKit.use_art = true


# --- Step 414: the Rotbloom ---------------------------------------------------------------------------

func _heart(art: bool, blight := false) -> RotHeart:
	SiegeKit.use_art = art
	var h := RotHeart.new()
	h.blight = blight
	h.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 5)
	SiegeKit.use_art = true
	return h


func test_the_hearts_model_changes_nothing_but_its_look() -> void:
	var old := _heart(false)
	var new := _heart(true)
	eq(new.hit_radius(), old.hit_radius(), "the same hit area")
	eq(new.body_radius, old.body_radius, "the same body")
	eq(new.max_hp, old.max_hp, "the same HP")
	eq(new._petals.size(), old._petals.size(), "six petals that open")
	eq(new._roots.size(), old._roots.size(), "eight roots that thrash")
	for i in 3:
		eq(new.sacs[i].position, old.sacs[i].position, "sac %d stands where it stood" % i)
		eq(new.sacs[i].hit_radius(), old.sacs[i].hit_radius(), "and is as big to hit")
	check(new._core_mat != null and new._skin_mat != null, "its core and hide are its own to light and wither")
	old.free()
	new.free()


func test_the_blight_has_its_own_palette() -> void:
	check(SiegeKit.material("rot", SiegeKit.VENOM) != SiegeKit.material("rot", SiegeKit.ROT), "violet flesh, not green")
	var h := _heart(true, true)
	check(h.sacs[0].body_mesh.mesh == SiegeKit.mesh("rot_heart/sac", SiegeKit.VENOM), "its sacs too")
	h.free()


func test_maws_lanes_pods_and_caches_are_modelled() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 7
	f.build()
	var s := f.siege
	for m in s._maw_nodes:
		check(m.get_node_or_null("maw") != null, "a maw has its model")
	eq(s._lane_mats.size(), s.lanes.size(), "one glow per lane")
	s._set_lane_glow(0, 1.5)
	eq((s._lane_mats[0] as ShaderMaterial).get_shader_parameter(&"energy"), 1.5, "and it pulses")
	s._pods[0]._ready()
	check(s._pods[0].get_node_or_null("pod") != null, "a sap pod has its model")
	for clean in [false, true]:
		var c := RotCache.new()
		c.clean = clean
		c._ready()
		eq(c.loot_table, "hidden_chest" if clean else "chest", "the table follows the lane")
		check(c.get_node_or_null("clean" if clean else "sap") != null, "and the look says which")
		c.free()
	for e in f.pack_enemies:
		e.free()
	f.free()


# --- Step 415: the Lockdown Siege ---------------------------------------------------------------------

func test_the_door_core_is_the_same_fight_in_machinery() -> void:
	var h := RotHeart.new()
	h.core = true
	h.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 5)
	eq(h._art, "door_core", "its own kit file")
	eq(h._petals.size(), 6, "shutters that open like the petals")
	check(h.sacs[0].body_mesh.mesh == SiegeKit.mesh("door_core/sac", SiegeKit.AMBER), "its sacs are capacitors")
	eq(h.sacs[0].hit_radius(), 0.9, "and as big to hit")
	h.sacs[0].free()
	h._enter_phase(2)
	check(h.sacs[0].body_mesh.mesh == SiegeKit.mesh("door_core/sac", SiegeKit.AMBER), "one that grows back is a capacitor too")
	h.free()


func test_a_drop_pod_opens_and_a_fence_stays_as_wide() -> void:
	var s := GateSiege.new()
	var pod := s._pod_mesh(Vector3.ZERO)
	var shut := (pod.get_node("pod") as MeshInstance3D).mesh
	s._open_pod(pod)
	check((pod.get_node("pod") as MeshInstance3D).mesh != shut, "its plates are thrown open")
	s.free()
	var f := LaneFence.new()
	f.setup(0, Vector3.ZERO, Vector3.FORWARD)
	var box := (f._body.get_child(0) as CollisionShape3D).shape as BoxShape3D
	eq(box.size, Vector3(LaneFence.HALF_WIDTH * 2.0, 3.0, 0.6), "the same wall")
	eq(f._beams.size(), 3, "three beams")
	f.free()


# --- Step 416: the map --------------------------------------------------------------------------------

func test_the_map_shows_the_siege_only_where_you_have_been() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 7
	f.build()
	var s := f.siege
	var kinds := {}
	for m in s.map_marks():
		kinds[m.kind] = kinds.get(m.kind, 0) + 1
	eq(kinds, {"plinth": s.plinths.size(), "maw": 3, "wardheart": 1}, "every plinth and maw, and the Wardheart")
	var mm := Minimap.new()
	mm.rects = f.map_rects
	eq(mm.siege_segments(s.map_lanes()).size(), 0, "nothing of a lane is drawn before you have been there")
	var p := s.lanes[0].points[3]
	mm.reveal_around(Vector2(p.x, p.z))
	var part := mm.siege_segments(s.map_lanes()).size()
	check(part > 0 and part < 8, "only the uncovered stretch (%d pieces)" % part)
	check(not mm._revealed(s.maws[2]), "a maw you have not found is not on the map")
	s.state = GateSiege.State.WON
	eq(s.map_marks().size() + s.map_lanes().size(), 0, "a won siege leaves the map")
	mm.free()
	for e in f.pack_enemies:
		e.free()
	f.free()
