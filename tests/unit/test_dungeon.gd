extends TestCase
## Step 7: dungeon run, records, boss geometry helpers, first-clear bump.


func test_run_timer_keys_and_checkpoint() -> void:
	var run := DungeonRun.new(&"drowned_spire")
	run.tick(5.0)
	near(run.elapsed, 0.0, 0.0001, "timer waits for the entrance")
	run.set_checkpoint(&"shrine")
	eq(run.checkpoint, &"camp", "no checkpoint before the run starts")
	check(run.start(), "starts")
	check(not run.start(), "starts once")
	run.tick(1.5)
	run.tick(2.0)
	near(run.elapsed, 3.5)
	check(not run.has_key(&"spire_key"), "no key yet")
	run.add_key(&"spire_key")
	check(run.has_key(&"spire_key"), "key held")
	run.set_checkpoint(&"shrine")
	eq(run.checkpoint, &"shrine")


func test_run_records_first_clear_and_best() -> void:
	var p := PlayerProgress.new()
	check(DungeonRun.is_first_clear(p, &"drowned_spire"), "never cleared")
	var run := DungeonRun.new(&"drowned_spire", Enums.Mode.NORMAL)
	run.start()
	run.tick(600.0)
	var r := run.finish(p)
	check(r.first_clear, "first clear")
	near(p.dungeon_records[&"drowned_spire"].best_time, 600.0)
	eq(run.finish(p), {}, "finishing twice does nothing")
	var slow := DungeonRun.new(&"drowned_spire")
	slow.start()
	slow.tick(700.0)
	var r2 := slow.finish(p)
	check(not r2.first_clear and not r2.new_best, "slower run is not a best")
	near(p.dungeon_records[&"drowned_spire"].best_time, 600.0, 0.001, "best kept")
	var fast := DungeonRun.new(&"drowned_spire", Enums.Mode.HARD)
	fast.start()
	fast.tick(500.0)
	check(fast.finish(p).new_best, "faster run is a new best")
	eq(p.dungeon_records[&"drowned_spire"].best_mode, Enums.Mode.HARD)


func test_abandoned_runs_record_nothing() -> void:
	var p := PlayerProgress.new()
	var run := DungeonRun.new(&"drowned_spire")
	run.start()
	run.tick(10.0)
	run.abandon()
	eq(run.finish(p), {})
	check(DungeonRun.is_first_clear(p, &"drowned_spire"), "still uncleared")


func test_format_time() -> void:
	eq(DungeonRun.format_time(754.32), "12:34.3")
	eq(DungeonRun.format_time(5.0), "00:05.0")
	eq(DungeonRun.format_time(INF), "--:--.-")


func test_cone_shape() -> void:
	var apex := Vector3.ZERO
	var dir := Vector3.FORWARD
	check(AttackTelegraph.point_in_cone(Vector3(0, 0, -5), apex, dir, 10.0, 90.0), "straight ahead")
	check(AttackTelegraph.point_in_cone(Vector3(3, 0, -5), apex, dir, 10.0, 90.0), "inside the wedge")
	check(not AttackTelegraph.point_in_cone(Vector3(6, 0, -5), apex, dir, 10.0, 90.0), "outside the angle")
	check(not AttackTelegraph.point_in_cone(Vector3(0, 0, 5), apex, dir, 10.0, 90.0), "behind")
	check(not AttackTelegraph.point_in_cone(Vector3(0, 0, -11), apex, dir, 10.0, 90.0), "too far")


func test_leviathan_tiles() -> void:
	var c := Vector3(0, 0, -161)
	var tiles := SpireLeviathan.tile_centers(c)
	eq(tiles.size(), 25)
	near(tiles[12].x, c.x)
	near(tiles[12].z, c.z, 0.0001, "middle tile is the obelisk's")
	check(SpireLeviathan.on_safe_tile(tiles[3] + Vector3(2.9, 0, -2.9), [tiles[3]]), "edge of a safe tile")
	check(not SpireLeviathan.on_safe_tile(tiles[3] + Vector3(3.2, 0, 0), [tiles[3]]), "next tile over")


func test_bosses_are_data() -> void:
	eq(SliceContent.enemy_data("Sluiceguard").boss, "mini_boss")
	eq(SliceContent.enemy_data("Spire Leviathan").boss, "boss")
	var made := [SliceContent.make_enemy("Sluiceguard"), SliceContent.make_enemy("Spire Leviathan"),
		SliceContent.make_enemy("Gristlehop")]
	check(made[0] is Sluiceguard, "mini-boss brain")
	check(made[1] is SpireLeviathan, "boss brain")
	check(not (made[2] is Sluiceguard), "regular brain")
	for e in made:
		e.free()
	check(Tuning.DROP_TABLE.has("mini_boss") and Tuning.DROP_TABLE.has("boss") and Tuning.DROP_TABLE.has("chest"), "drop tables")


func test_first_clear_bump() -> void:
	var r := rng(3)
	var d := {"rarity": Enums.Rarity.RARE, "grade": 0, "prime": false, "chip_slots": 1, "stat_roll": 1.0, "affixes": 1}
	var b := LootRoller.bump(r, d, Enums.Rarity.EPIC)
	eq(b.rarity, Enums.Rarity.EPIC)
	check(b.chip_slots >= 2, "Epic chip slots")
	eq(b.affixes, Tuning.AFFIX_COUNT[Enums.Rarity.EPIC])
	eq(d.rarity, Enums.Rarity.RARE, "original untouched")
	var leg := {"rarity": Enums.Rarity.LEGENDARY, "grade": 0, "prime": false, "chip_slots": 3, "stat_roll": 1.1, "affixes": 3}
	eq(LootRoller.bump(r, leg, Enums.Rarity.EPIC), leg, "already better: unchanged")
