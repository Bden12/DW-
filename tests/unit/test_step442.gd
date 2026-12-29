extends TestCase
## Step 442: the siege hearts last longer, the Lockdown's walkers stand nearer the player's level, and a walker's spores are light to draw.


func _heart(blight: bool, core: bool) -> RotHeart:
	var h := RotHeart.new()
	h.blight = blight
	h.core = core
	h.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 5)
	return h


func test_the_hearts_last_longer_but_their_sacs_do_not() -> void:
	var d: Dictionary = SliceContent.enemy_data("Rustcarapace")
	var base := float(d.stats[0]) + float(d.growth[0]) * 4.0
	# Step 574 took 3 / 2 / 2 down to these: the shut sides and the walking make up the time (GDD 19), and the sacs stay as they were.
	for row in [[false, false, 1.0, 1.5], [true, false, RotHeart.BLIGHT_HP_MULT, 1.25], [false, true, RotHeart.CORE_HP_MULT, 1.1]]:
		var h := _heart(row[0], row[1])
		var was: float = h.max_hp / float(row[3])
		eq(h.stretch(), row[3], "how much longer")
		near(h.sacs[0].max_hp, was * RotHeart.SAC_HP_SHARE, 1.0, "a sac breaks as fast as before")
		check(was > base * RotHeart.HP_MULT * float(row[2]) * 0.8, "the base is untouched (%.0f)" % was)
		h.free()


func test_the_lockdown_walkers_stand_above_the_field_on_normal_only() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var f := AetherworksField.new()
		f.mode = mode
		f.entry_level = Difficulty.entry_level(70, mode)
		f.rng.seed = 7
		f.build()
		var up := AetherworksField.SIEGE_LEVELS if mode == Enums.Mode.NORMAL else 0
		eq(f.siege.zone_min, AetherworksField.FIELD_BAND.x + up, "the siege's floor")
		eq(f.siege.zone_max, AetherworksField.FIELD_BAND.y + up, "and its ceiling")
		for e in f.pack_enemies:
			e.free()
		f.free()


func test_a_walkers_spores_are_cheap() -> void:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.make_rot()
	var found := 0
	for n in e.find_children("*", "CPUParticles3D", true, false):
		var m := (n as CPUParticles3D).mesh as SphereMesh
		if m != null and (n as CPUParticles3D).amount == 10:
			found += 1
			check(m.radial_segments * m.rings * 2 <= 100, "a mote is under 100 triangles")
	check(found >= 1, "the spores are there")
	e.free()
