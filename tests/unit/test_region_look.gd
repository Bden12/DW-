extends TestCase
## Step 142 (plan row 141, "Gloamfen look"): a region tints only the fog and background of the
## approved outdoor light, Saltmere and the camp stay exactly as approved, and the HUD's dungeon
## label follows the region.


func _env() -> Array:
	var e := Environment.new()
	var sun := DirectionalLight3D.new()
	return [e, sun]


func test_saltmere_look_is_the_approved_outdoor_look() -> void:
	eq(RegionDef.saltmere().look, {}, "region 1 has no tint")
	var a := _env()
	var b := _env()
	WorldLook.apply(a[0], a[1], 1.0)
	WorldLook.apply(b[0], b[1], 1.0, RegionDef.saltmere().look)
	eq(b[0].fog_light_color, WorldLook.OUTDOOR_LOOK[3], "fog colour unchanged")
	check(is_equal_approx(b[0].fog_density, WorldLook.OUTDOOR_LOOK[4]), "fog density unchanged")
	eq(b[0].fog_height_density, 0.0, "no height fog")
	eq(b[0].fog_sun_scatter, 0.0, "no sun scatter")
	eq(b[0].background_color, a[0].background_color, "background unchanged")
	a[1].free()
	b[1].free()


func test_gloamfen_tints_fog_only_and_keeps_the_light() -> void:
	var look := RegionDef.gloamfen().look
	check(not look.is_empty(), "Gloamfen has a tint")
	for k in look:
		check(k in ["background", "fog_color", "fog_density", "fog_sun_scatter", "fog_height", "fog_height_density"],
			"%s is a fog/background key, not the light" % k)
	var fog: Color = look.fog_color
	check(fog.g <= 0.55 and fog.g - fog.r < 0.12, "grey-teal fog, green only a hint")
	var a := _env()
	var b := _env()
	WorldLook.apply(a[0], a[1], 1.0)
	WorldLook.apply(b[0], b[1], 1.0, look)
	eq(b[1].light_energy, a[1].light_energy, "sun energy unchanged")
	eq(b[1].light_color, a[1].light_color, "sun colour unchanged")
	eq(b[0].ambient_light_color, a[0].ambient_light_color, "ambient unchanged")
	eq(b[0].ambient_light_energy, a[0].ambient_light_energy, "ambient energy unchanged")
	eq(b[0].adjustment_contrast, a[0].adjustment_contrast, "contrast unchanged")
	eq(b[0].glow_hdr_threshold, a[0].glow_hdr_threshold, "glow threshold unchanged")
	check(b[0].fog_density > a[0].fog_density and b[0].fog_height_density > 0.0, "thicker fog and a height mist")
	# Indoors (t = 0) the tint is gone: the dungeon look is the same in every region.
	WorldLook.apply(b[0], b[1], 0.0, look)
	eq(b[0].fog_height_density, 0.0, "no height mist in the dungeon")
	eq(b[0].fog_light_color, WorldLook.DUNGEON_LOOK[3], "the dungeon's own fog")
	a[1].free()
	b[1].free()


func test_flowers_stay_off_red_and_white() -> void:
	for c in GloamfenField.THEME.flowers:
		check(not (c.r > c.g + 0.15 and c.r > c.b + 0.15), "no red flower: %s" % c)
		check(minf(c.r, minf(c.g, c.b)) < 0.7, "no white flower: %s" % c)


func test_dungeon_label_follows_the_region() -> void:
	var arena: Node = load("res://scripts/world/test_arena.gd").new()
	arena.region = &""
	eq(arena.dungeon_title(), DrownedSpire.NAME, "the camp names the Spire (region 1's record)")
	arena.region = SaltmereFlats.ID
	eq(arena.dungeon_title(), DrownedSpire.NAME, "Saltmere: the Drowned Spire")
	eq(arena.dungeon_records_id(), DrownedSpire.ID, "Saltmere: the Spire's records")
	arena.region = GloamfenField.ID
	eq(arena.dungeon_title(), "Blightroot Hollow", "Gloamfen: the Hollow, never the Spire")
	eq(arena.dungeon_records_id(), &"blightroot_hollow", "Gloamfen: the Hollow's records")
	arena.free()
