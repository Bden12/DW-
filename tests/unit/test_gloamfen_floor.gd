extends TestCase
## Step 201: Gloamfen's Normal level floor is raised (Tuning.GLOAMFEN_FLOOR_BONUS); the other modes
## and region 1 keep exactly the bands and mode shifts they had.


func test_bonus_array_is_one_per_mode() -> void:
	eq(Tuning.GLOAMFEN_FLOOR_BONUS.size(), Enums.Mode.size(), "one value per Enums.Mode")


func test_normal_floor_raised() -> void:
	var d := RegionDef.gloamfen()
	eq(d.field_band_for(Enums.Mode.NORMAL), Vector2i(20, 21), "field floor 16 -> 20")
	eq(d.dungeon_band_for(Enums.Mode.NORMAL), Vector2i(20, 30), "Hollow floor 16 -> 20")
	eq(Difficulty.enemy_level(20, 30, 11, Enums.Mode.NORMAL), 20, "an under-level player meets the new floor")


func test_other_modes_unchanged() -> void:
	var d := RegionDef.gloamfen()
	for m in range(1, Enums.Mode.size()):
		for pair in [[d.field_band, d.field_band_for(m)], [d.dungeon_band, d.dungeon_band_for(m)]]:
			var old: Vector2i = pair[0]
			var now: Vector2i = pair[1]
			eq(now, old, "%s band unchanged" % Enums.MODE_NAMES[m])
			eq(Difficulty.mode_shift(now.x, now.y, m), Difficulty.mode_shift(old.x, old.y, m),
				"%s shift unchanged" % Enums.MODE_NAMES[m])


func test_saltmere_untouched() -> void:
	var d := RegionDef.saltmere()
	for m in Enums.Mode.size():
		eq(d.field_band_for(m), d.field_band, "field band, every mode")
		eq(d.dungeon_band_for(m), d.dungeon_band, "dungeon band, every mode")
