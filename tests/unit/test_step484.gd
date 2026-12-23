extends TestCase
## Step 484 (GDD 20): the Deep's enemy levels by depth and mode.


## The floor never falls as you go down, and above Normal it is no further above the depth than a region's dungeon would be.
func test_the_floor_rises_with_depth_on_every_mode() -> void:
	for m: Enums.Mode in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		var was := 0
		for depth in range(1, 90):
			var b := DeepChart.band(depth, m)
			var low := Difficulty.enemy_level(b.x, b.y, 1, m)
			check(low > was, "mode %d: depth %d stands at %d, the one above at %d" % [m, depth, low, was])
			was = low
	var b := DeepChart.band(1, Enums.Mode.NIGHTMARE)
	eq(Difficulty.enemy_level(b.x, b.y, 99, Enums.Mode.NIGHTMARE), 99 + Tuning.MODE_LEVEL_LEAD[3], "a Nightmare player meets their own level and its lead")


func test_normal_follows_you_as_before() -> void:
	for at in [[1, 5, 14], [1, 20, 20], [12, 20, 25], [12, 70, 60], [40, 51, 53]]:
		var b := DeepChart.band(at[0], Enums.Mode.NORMAL)
		eq(Difficulty.enemy_level(b.x, b.y, at[1], Enums.Mode.NORMAL), at[2], "depth %d at level %d" % [at[0], at[1]])


func test_a_trip_uses_it() -> void:
	for m: Enums.Mode in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		var d := DeepDungeon.new()
		d.prepare(8, m, 12)
		eq(Vector2i(d.zone_min, d.zone_max), DeepChart.band(8, m))
		d.free()
