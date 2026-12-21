extends TestCase
## Step 341 (plan row R4-26, PLAN-region4 "The mode chain"): Hard opens only when the Zenith Sovereign falls on Normal,
## each later mode when it falls on the one before. The opened modes are a saved list (`modes_unlocked`); a save from
## before it has none and is seeded once from the old rule (a Spire clear on the mode before), so no old save relocks.


## An old-format save dict (no `modes_unlocked`) with this Spire record (-1 = never cleared).
func _old_save(spire_best_mode: int) -> Dictionary:
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("modes_unlocked")
	if spire_best_mode >= 0:
		d["dungeon_records"] = {"drowned_spire": {"best_time": 700.0, "best_mode": spire_best_mode}}
	return d


func test_a_new_game_has_only_normal() -> void:
	var p := PlayerProgress.new()
	check(p.mode_unlocked(Enums.Mode.NORMAL), "Normal is always open")
	for m in range(1, Enums.MODE_NAMES.size()):
		check(not p.mode_unlocked(m as Enums.Mode), "%s shut on a new game" % Enums.MODE_NAMES[m])
	eq(p.bag_size(), Tuning.BAG_SIZE, "the bag starts at its base")


func test_only_the_sovereign_opens_modes_one_at_a_time() -> void:
	var p := PlayerProgress.new()
	for m in Enums.Mode.values():
		p.record_clear(DrownedSpire.ID, 600.0, m)   # even a Nightmare Spire clear opens nothing now
	check(not p.mode_unlocked(Enums.Mode.HARD), "Spire clears open no mode")
	eq(p.unlock_after_master(Enums.Mode.HARD), -1, "a kill on a shut mode opens nothing: no skipping ahead")
	check(not p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard still shut")
	var q := PlayerProgress.new()
	eq(q.unlock_after_master(Enums.Mode.NORMAL), Enums.Mode.HARD, "Normal kill: Hard")
	eq(q.unlock_after_master(Enums.Mode.NORMAL), -1, "again: nothing new")
	eq(q.unlock_after_master(Enums.Mode.HARD), Enums.Mode.VERY_HARD, "Hard kill: Very Hard")
	eq(q.unlock_after_master(Enums.Mode.VERY_HARD), Enums.Mode.NIGHTMARE, "Very Hard kill: Nightmare")
	eq(q.unlock_after_master(Enums.Mode.NIGHTMARE), -1, "Nightmare kill: nothing (Overload is not a mode yet, D7)")
	eq(q.bag_size(), Tuning.BAG_SIZE + Tuning.BAG_PER_MODE * Enums.Mode.NIGHTMARE, "the bag grew with each mode")
	eq(q.inventory.capacity, q.bag_size(), "and the inventory with it")


func test_old_saves_keep_the_modes_they_had() -> void:
	var none := SaveService.from_dict(_old_save(-1))
	check(not none.mode_unlocked(Enums.Mode.HARD), "old save, no Spire clear: Normal only")
	var normal := SaveService.from_dict(_old_save(Enums.Mode.NORMAL))
	check(normal.mode_unlocked(Enums.Mode.HARD), "old save, Spire on Normal: Hard kept")
	check(not normal.mode_unlocked(Enums.Mode.VERY_HARD), "but not Very Hard")
	eq(normal.inventory.capacity, Tuning.BAG_SIZE + Tuning.BAG_PER_MODE, "its bag keeps the Hard slots")
	var hard := SaveService.from_dict(_old_save(Enums.Mode.HARD))
	check(hard.mode_unlocked(Enums.Mode.VERY_HARD) and not hard.mode_unlocked(Enums.Mode.NIGHTMARE),
		"old save, Spire on Hard: Hard and Very Hard, not Nightmare")
	var top := SaveService.from_dict(_old_save(Enums.Mode.NIGHTMARE))
	for m in range(1, Enums.MODE_NAMES.size()):
		check(top.mode_unlocked(m as Enums.Mode), "old save, Spire on Nightmare: %s kept" % Enums.MODE_NAMES[m])
	eq(SaveService.to_dict(normal).get("modes_unlocked"), [Enums.Mode.HARD], "the seed is written back as the list")


func test_old_save_fixture_file_is_grandfathered() -> void:
	# A committed save from before step 341: the Spire is cleared on Normal and there is no list.
	# Its own file since step 369: the region fixtures are written by today's SaveService.
	var path := "res://tests/fixtures/old_save_step340.json"
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(raw is Dictionary and not (raw as Dictionary).has("modes_unlocked"), "the fixture is old-format")
	var p := SaveService.load_progress(path)
	check(p != null and p.mode_unlocked(Enums.Mode.HARD), "it loads with Hard kept")


func test_a_saved_list_is_never_reseeded() -> void:
	var p := PlayerProgress.new()
	p.record_clear(DrownedSpire.ID, 600.0, Enums.Mode.VERY_HARD)
	var back := SaveService.from_dict(SaveService.to_dict(p))
	check(not back.mode_unlocked(Enums.Mode.HARD), "a new-rule save with a Spire clear still has Hard shut after a load")
	var d := _old_save(Enums.Mode.NIGHTMARE)
	d["modes_unlocked"] = []
	check(not SaveService.from_dict(d).mode_unlocked(Enums.Mode.HARD), "an empty list is trusted, not reseeded")
	d["modes_unlocked"] = [2, 2, 99, -1, 0, "x"]
	var odd := SaveService.from_dict(d)
	eq(odd.modes_unlocked, [Enums.Mode.VERY_HARD] as Array[int], "duplicates, Normal and out-of-range values dropped")
	var q := PlayerProgress.new()
	q.unlock_after_master(Enums.Mode.NORMAL)
	q.unlock_after_master(Enums.Mode.HARD)
	eq(SaveService.from_dict(SaveService.to_dict(q)).modes_unlocked, [1, 2] as Array[int], "round-trips")


func test_distortion_needs_the_mode_and_the_dungeon_clear() -> void:
	var p := PlayerProgress.new()
	p.record_clear(DrownedSpire.ID, 600.0, Enums.Mode.NORMAL)
	check(p.dungeon_mode_cleared(Enums.Mode.HARD, DrownedSpire.ID), "the Spire is cleared on the mode before Hard")
	check(not (p.mode_unlocked(Enums.Mode.HARD) and p.dungeon_mode_cleared(Enums.Mode.HARD, DrownedSpire.ID)),
		"but Hard is shut, so no Hard distortion before the Sovereign")
	p.unlock_after_master(Enums.Mode.NORMAL)
	check(p.mode_unlocked(Enums.Mode.HARD) and p.dungeon_mode_cleared(Enums.Mode.HARD, DrownedSpire.ID), "both: open")
	check(not p.dungeon_mode_cleared(Enums.Mode.HARD, &"blightroot_hollow"), "another dungeon still needs its own clear")


func test_the_sovereigns_death_branch_opens_the_next_mode() -> void:
	# Other rows edit this branch (its drops, R4-24): a guard that the unlock line survives their merges.
	var src := FileAccess.get_file_as_string("res://scripts/world/test_arena.gd")
	var at := src.find("\"Zenith Sovereign\":")
	check(at > 0, "the death branch exists")
	var branch := src.substr(at, src.find("\n\t\t\"", at + 10) - at)
	check(branch.contains("announce_mode_unlock(progress.unlock_after_master(_run_mode()))"), "it opens the next mode")
