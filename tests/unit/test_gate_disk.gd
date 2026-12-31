extends TestCase
## D1: the shared disk cooldown on every use path, and the Gate Disk's return point
## (the record, the run state laid back on a rebuilt dungeon, and the save round trip).


func _player() -> PlayerController:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	pc.hp = 10.0
	return pc


func test_cooldown_numbers() -> void:
	near(Tuning.disk_cooldown(&"gate_disk"), 60.0, 0.001, "Gate Disk 60 s")
	near(Tuning.disk_cooldown(&"hp_disk_a"), 20.0, 0.001, "an HP Disk 20 s (step 651)")
	near(Tuning.disk_cooldown(&"mp_disk_a"), 8.0, 0.001, "other disks 8 s")
	for id in SliceContent.DISK_IDS:
		check(Tuning.disk_cooldown(id) >= 8.0, "%s has a cooldown" % id)


func test_cooldown_blocks_every_path() -> void:
	var pc := _player()
	var inv := pc.progress.inventory
	inv.add_disk(SliceContent.disk(&"hp_disk_a"), 3)
	var slot := inv.quick_slots.find(&"hp_disk_a")
	var before := inv.disk_count(&"hp_disk_a")
	check(pc.use_disk(slot), "first use works")
	eq(inv.disk_count(&"hp_disk_a"), before - 1, "one used")
	near(pc.disk_cooldown_left(), 20.0, 0.001, "20 s started")
	check(not pc.use_disk(slot), "quick slot blocked")
	check(not pc.use_disk_id(&"hp_disk_a"), "bag / menu path blocked")
	eq(inv.disk_count(&"hp_disk_a"), before - 1, "nothing was spent while cooling down")
	pc._disk_cd = 0.0
	check(pc.use_disk_id(&"hp_disk_a"), "usable again afterwards")
	pc.free()


func test_gate_disk_asks_the_scene_and_costs_nothing_until_it_opens() -> void:
	var pc := _player()
	var asked := [0]
	pc.gate_requested.connect(func(_p): asked[0] += 1)
	check(not pc.use_disk_id(&"gate_disk"), "the scene decides, not the player")
	eq(asked[0], 1, "scene asked")
	near(pc.disk_cooldown_left(), 0.0, 0.001, "a refused Gate Disk starts no cooldown")
	pc.start_disk_cooldown(&"gate_disk")
	near(pc.disk_cooldown_left(), 60.0, 0.001, "an opened one starts 60 s")
	near(pc.disk_cooldown_total(), 60.0, 0.001, "total kept for the HUD sweep")
	check(not pc.use_disk_id(&"gate_disk"), "blocked while cooling")
	eq(asked[0], 1, "the scene isn't asked during the cooldown")
	pc.free()


func test_return_point_keeps_the_run() -> void:
	var run := DungeonRun.new(DrownedSpire.ID)
	run.start()
	run.elapsed = 123.5
	run.add_key(&"spire_key")
	run.set_checkpoint(&"shrine1")
	var d := GateReturn.make(SaltmereFlats.ID, Vector3(1.5, 0.1, -42.0), run)
	check(GateReturn.valid(d), "valid record")
	eq(GateReturn.region(d), SaltmereFlats.ID, "region")
	check(GateReturn.position(d).is_equal_approx(Vector3(1.5, 0.1, -42.0)), "position")
	var fresh := DungeonRun.new(DrownedSpire.ID)
	GateReturn.apply_run(d, fresh)
	eq(fresh.state, DungeonRun.State.RUNNING, "still running")
	near(fresh.elapsed, 123.5, 0.001, "clock kept")
	check(fresh.has_key(&"spire_key"), "key kept")
	eq(fresh.checkpoint, &"shrine1", "checkpoint kept")


func test_waiting_run_stays_waiting() -> void:
	var d := GateReturn.make(SaltmereFlats.ID, Vector3.ZERO, DungeonRun.new(DrownedSpire.ID))
	var fresh := DungeonRun.new(DrownedSpire.ID)
	GateReturn.apply_run(d, fresh)
	eq(fresh.state, DungeonRun.State.WAITING, "a run not yet begun stays unbegun")


func test_save_round_trip_of_the_return_point() -> void:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var run := DungeonRun.new(DrownedSpire.ID)
	run.start()
	run.elapsed = 77.0
	run.add_key(&"spire_key")
	p.gate_return = GateReturn.make(SaltmereFlats.ID, Vector3(3.0, 0.1, -10.0), run)
	var text := JSON.stringify(SaveService.to_dict(p))
	var back := SaveService.from_dict(JSON.parse_string(text))
	check(GateReturn.valid(back.gate_return), "return point survives")
	eq(GateReturn.region(back.gate_return), SaltmereFlats.ID, "region")
	check(GateReturn.position(back.gate_return).is_equal_approx(Vector3(3.0, 0.1, -10.0)), "position")
	var again := DungeonRun.new(DrownedSpire.ID)
	GateReturn.apply_run(back.gate_return, again)
	near(again.elapsed, 77.0, 0.001, "run clock survives the save")
	check(again.has_key(&"spire_key"), "key survives the save")


func test_old_saves_and_junk_load_without_a_return_point() -> void:
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("gate_return")
	check(SaveService.from_dict(d).gate_return.is_empty(), "old save: none")
	d["gate_return"] = {"region": "x"}
	check(SaveService.from_dict(d).gate_return.is_empty(), "malformed: none")
	d["gate_return"] = "junk"
	check(SaveService.from_dict(d).gate_return.is_empty(), "wrong type: none")
