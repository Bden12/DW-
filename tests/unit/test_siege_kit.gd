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
