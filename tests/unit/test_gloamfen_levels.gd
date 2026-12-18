extends TestCase
## Steps 201 and 209: Gloamfen's bands move up Tuning.GLOAMFEN_LEVEL_BONUS levels on every mode (the whole
## band, so the gaps between modes stay as they were); region 1 and the Blight Siege keep their bands.


func test_bonus_array_is_one_per_mode() -> void:
	eq(Tuning.GLOAMFEN_LEVEL_BONUS.size(), Enums.Mode.size(), "one value per Enums.Mode")


func test_normal_bands_raised() -> void:
	var d := RegionDef.gloamfen()
	eq(d.field_band_for(Enums.Mode.NORMAL), Vector2i(22, 27), "field 16-21 -> 22-27")
	eq(d.dungeon_band_for(Enums.Mode.NORMAL), Vector2i(22, 36), "Hollow 16-30 -> 22-36")
	eq(Difficulty.enemy_level(22, 36, 11, Enums.Mode.NORMAL), 22, "an under-level player meets the new floor")


func test_every_mode_raised_by_the_same_and_keeps_its_shift() -> void:
	var d := RegionDef.gloamfen()
	for m in Enums.Mode.size():
		var b: int = Tuning.GLOAMFEN_LEVEL_BONUS[m]
		for pair in [[d.field_band, d.field_band_for(m)], [d.dungeon_band, d.dungeon_band_for(m)]]:
			var old: Vector2i = pair[0]
			var now: Vector2i = pair[1]
			eq(now, old + Vector2i(b, b), "%s band moved up %d" % [Enums.MODE_NAMES[m], b])
			eq(Difficulty.mode_shift(now.x, now.y, m), Difficulty.mode_shift(old.x, old.y, m),
				"%s shift unchanged" % Enums.MODE_NAMES[m])
	# Hard's field floor sits a whole band above Normal's, as before the bonus.
	eq(Difficulty.enemy_level(d.field_band_for(Enums.Mode.HARD).x, d.field_band_for(Enums.Mode.HARD).y, 1,
		Enums.Mode.HARD), 28, "Hard field floor 22 -> 28")


func test_saltmere_untouched() -> void:
	var d := RegionDef.saltmere()
	for m in Enums.Mode.size():
		eq(d.field_band_for(m), d.field_band, "field band, every mode")
		eq(d.dungeon_band_for(m), d.dungeon_band, "dungeon band, every mode")
