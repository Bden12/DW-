extends TestCase
## Step 299 (plan row R4-05): the Skyreach look kit (SkyKit) is built, dressed in game materials, and keeps to
## the palette: nothing red, the star anchor glyph is the safe blue, only aether (seams, aurora, glyph) glows.


func test_kit_is_built_and_dressed_in_game_materials() -> void:
	for id in SkyKit.TERRAIN + SkyKit.TREES + SkyKit.OTHER:
		check(SkyKit.has(id), "piece built: %s" % id)
		check(SkyKit.triangles(id) > 10, "%s has a mesh" % id)
		var m := SkyKit.mesh(id)
		for i in m.get_surface_count():
			check(m.surface_get_material(i) != null, "%s surface %d has a material" % [id, i])


func test_palette_keeps_red_and_blue_for_their_meanings() -> void:
	for c in [SkyKit.STONE, SkyKit.STONE_SHADE, SkyKit.VEIN, SkyKit.CRYSTAL, SkyKit.TURF, SkyKit.TRUNK, SkyKit.GLASS]:
		check(not (c.r > 0.6 and c.r > c.g * 1.6 and c.r > c.b * 1.6), "%s is not a danger red" % c)
		check(not (c.b > c.r * 1.4 and c.b > 0.7 and c.b >= c.g), "%s is not the safe blue" % c)
	check(SkyKit.GLYPH.b > SkyKit.GLYPH.r * 1.4, "the star anchor glyph is blue-white (safe)")
	var glyph := SkyKit.material("glyph") as StandardMaterial3D
	check(glyph.emission_enabled, "the glyph glows (it is aether)")
	check(not (SkyKit.material("stone") as StandardMaterial3D).emission_enabled, "stone never glows")
	check(not (SkyKit.material("turf") as StandardMaterial3D).emission_enabled, "turf never glows")
