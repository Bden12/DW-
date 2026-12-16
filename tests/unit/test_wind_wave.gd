extends TestCase
## W4: Wind Seam / Gale Tip numbers, and that the wave outdoes the Quake relics' ring in value.


func _relic(id: StringName) -> RelicDef:
	for r in SliceContent.relics():
		if r.id == id:
			return r
	return null


func test_wind_wave_numbers() -> void:
	var seam := _relic(&"wind_seam")
	var gale := _relic(&"gale_tip")
	near(seam.power, 1.2, 0.001, "Wind Seam power")
	near(gale.power, 1.2, 0.001, "Gale Tip power")
	near(seam.radius, 9.0 * 1.3, 0.01, "Wind Seam length +30%")
	near(gale.radius, 11.0 * 1.3, 0.01, "Gale Tip length +30%")
	check(seam.description.contains("11.7") and gale.description.contains("14.3"), "descriptions state the lengths")
	check(seam.power > _relic(&"quake_brand").power, "wave hits harder than the ring")


func test_wave_shapes_exist() -> void:
	check(ShotFx.EFFECTS.seam_wave.width >= 2.5, "seam wave drawn 2.5 m wide")
	check(ShotFx.EFFECTS.has("gale_gust"), "gale gust shape")


func test_prime_wave_greatblade_bigger() -> void:
	var l: Array = Tuning.PRIME_WAVE_SIZE["Longblade"]
	var g: Array = Tuning.PRIME_WAVE_SIZE["Greatblade"]
	check(l[0] > 9.0 and l[1] > 0.45 + 0.35, "longblade wave bigger than before")
	check(g[0] > l[0] and g[1] > l[1] and g[2] > l[2], "greatblade wave bigger than longblade")


func test_finisher_wave_greatblade_bigger() -> void:
	var l: Array = Tuning.FINISH_WAVE_SIZE["Longblade"]
	var g: Array = Tuning.FINISH_WAVE_SIZE["Greatblade"]
	check(l[0] > 7.0 and l[1] > 0.5, "longblade finisher wave larger than the old 7 m")
	check(g[0] > l[0] and g[1] > l[1], "greatblade finisher wave bigger than longblade")
