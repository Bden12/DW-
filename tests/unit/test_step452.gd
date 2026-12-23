extends TestCase
## Step 452 (PLAN-knellborn row K5): the Knellborn outside their own floors: as Fault Wardens, and on floors reached in a Distorted or Overload run.


func _boss(kind: String) -> Knellborn:
	var e := SliceContent.make_enemy(kind) as Knellborn
	e.setup(kind, 80, Enums.Variant.NORMAL, 1, Enums.Mode.NIGHTMARE)
	return e


func test_only_the_felled_join_your_faults() -> void:
	var p := PlayerProgress.new()
	eq(FaultWardens.felled(p).size(), 0, "none before one falls")
	p.add_kill(&"klaxon")
	eq(FaultWardens.felled(p), [&"strike_floor"] as Array[StringName], "Klaxon, by its floor")
	var from: Array[StringName] = [&"drowned_spire"]
	eq(FaultWardens.pool(from + FaultWardens.felled(p)), [&"drowned_spire", &"strike_floor"] as Array[StringName], "beside the cleared dungeons'")
	for k in Knellborn.KINDS:
		p.add_kill(Knellborn.kill_key(k))
	eq(FaultWardens.felled(p).size(), 4, "all four have a row")


func test_a_warden_floor_lends_no_rooms() -> void:
	for id in FaultWardens.DATA:
		if FaultWardens.DATA[id].kind in Knellborn.KINDS:
			check(not id in FaultRooms.DATA, "%s: a Warden only" % id)
	check(FaultWeekly.sources().all(func(id): return id in FaultRooms.DATA), "the weekly's rooms come from the five dungeons")


func test_a_week_of_older_rules_is_no_match() -> void:
	var p := PlayerProgress.new()
	p.fault_weeks[3000] = {"rules": FaultWeekly.RULES - 1, "tier": 30, "time": 100.0, "level": 99, "form": "", "family": ""}
	check(not FaultWeekly.record(p, 3000, 4, 500.0), "the week has paid already")
	eq([p.fault_weeks[3000].tier, p.fault_weeks[3000].rules], [4, FaultWeekly.RULES], "but the new Fault's close is the one kept")


func test_roused_starts_in_its_second_phase_without_a_knell() -> void:
	for k in Knellborn.KINDS:
		var e := _boss(k)
		var hall := Node3D.new()   # what the phase lays goes with it
		(Engine.get_main_loop() as SceneTree).root.add_child(hall)
		hall.add_child(e)
		e.hold = true
		e.twist = &"phase2"
		e._next_move()
		eq([e.phase, e._knell_next, e.knells], [2, false, 0], "%s: roused, no Knell yet" % k)
		hall.free()


func test_a_borrowed_fury_rings_from_the_first_phase() -> void:
	for i in Knellborn.KINDS.size():
		var e := _boss(Knellborn.KINDS[i])
		var heard := []
		e.echo_played.connect(func(o): heard.append(o))
		eq(e._next_echo(), null, "%s: no voice of its own accord" % e.kind)
		e.twist = &"borrow"
		check(e._next_echo() != null, "%s: a sibling's voice, with none beaten" % e.kind)
		eq(heard, [Knellborn.KINDS[(i + 1) % 4]], "the next of the four")
		e.echoes = [Knellborn.KINDS[(i + 2) % 4]]
		e._next_echo()
		eq(heard[-1], Knellborn.KINDS[(i + 2) % 4], "the ones it knows come first")
		e.free()


func test_a_distortion_goes_down_the_stair() -> void:
	var d := Distortion.new()
	d.dungeon_id = &"blightroot_hollow"
	d.mode = Enums.Mode.VERY_HARD
	d.mods.append_array([&"event_every_spot", &"boss_borrow", &"hazard_mix"])
	d.curses.append(&"dim_mind")
	eq(d.place(), &"blightroot_hollow")
	var f := d.for_floor(WetherBarrow.ID)
	eq([f.place(), f.mode, f.curses], [WetherBarrow.ID, d.mode, d.curses])
	eq(f.mods, [&"reshuffle", &"boss_borrow", &"hazard_mix"] as Array[StringName], "no event spots down there: Shuffled halls")
	eq([f.value(), f.core_element(), f.mix_kinds()], [d.value(), d.core_element(), d.mix_kinds()], "it pays the same, in the same element")
	eq(d.mods[0], &"event_every_spot", "the upper run keeps its own")
	var e := _boss("Bellwether")
	f.empower(e)
	eq(e.twist, &"borrow", "its boss takes the twist")
	e.free()
