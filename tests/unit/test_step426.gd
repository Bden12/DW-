extends TestCase
## Steps 425-426: the Fault Wardens (GDD 11, PLAN-faults-2 rows C1-C2).


func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(FaultRooms.DATA.keys())
	return out


func test_never_the_same_warden_twice_running() -> void:
	for id in FaultWardens.DATA:
		check(not id in FaultWardens.pool(_all(), id), "%s steps back" % id)
	var one: Array[StringName] = [&"crucible"]
	eq(FaultWardens.pool(one, &"crucible"), one, "unless it is the only one")
	var none: Array[StringName] = [&"dawn_sanctum"]
	eq(FaultWardens.pool(none), [FaultWardens.FALLBACK] as Array[StringName], "a dungeon that brings none falls back")


func test_the_warden_changes_no_room() -> void:
	for s in 40:
		var seen := {}
		for id in FaultWardens.DATA:
			var only: Array[StringName] = [id]
			var plan := FaultMap.make(s, _all(), Tuning.FAULT_ROOMS, only)
			eq(plan.warden, id)
			seen[var_to_str([plan.rooms, plan.look])] = true
		eq(seen.size(), 1, "seed %d: the same rooms and look" % s)


func test_shares_of_hp_carry_gauges_and_parts() -> void:
	for id in FaultWardens.DATA:
		var r := FaultWardens.row(id)
		var e := SliceContent.make_enemy(r.kind)
		e.overload = 6
		e.setup(r.kind, 80, Enums.Variant.NORMAL, 1, Enums.Mode.NIGHTMARE)
		var was := {"hp": e.max_hp}
		for g in r.gauges:
			was[g] = e.get(g)
		FaultWardens.ready_for_fault(e, id, &"phase2")
		near(e.max_hp, was.hp * r.hp, 1.0, "%s: its share" % id)
		near(e.hp, e.max_hp, 0.1, "full")
		for g in r.gauges:
			check(was[g] > 0.0, "%s.%s is a real field" % [id, g])
			near(e.get(g), was[g] * r.hp, 1.0, "%s.%s with it" % [id, g])
		eq(e.get("twist"), &"phase2")
		check(e.get(r.part) == false, "%s has the part %s" % [id, r.part])
		check(BossUniques.boss_for_kind(r.kind) != &"" and not BlightSeeds.pool(BossUniques.boss_for_kind(r.kind)).is_empty(), "%s pays relics and seeds" % id)
		e.free()


func test_the_panel_names_it_and_the_save_keeps_it() -> void:
	var f := FaultRun.new(3)
	f.warden = "Astrarch"
	check(f.panel_text().contains("Warden: Astrarch"), "from the start")
	f.start()
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	check(f.panel_text().contains("Astrarch awake"), "and when it wakes")
	var p := PlayerProgress.new()
	p.fault_warden = &"crucible"
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	eq(SaveService.from_dict(d).fault_warden, &"crucible")
	d.erase("fault")
	eq(SaveService.from_dict(d).fault_warden, &"")
