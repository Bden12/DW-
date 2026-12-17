extends TestCase
## Step 166 (Builds B13b, GDD 22 "Distorted dungeons 2"): boss twists, hazard spread and mixing,
## darkness, reshuffled waves, the roaming Rampager and the lingering Weaken.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _with(id: StringName, mods: Array, curses: Array = [], m := Enums.Mode.HARD) -> Distortion:
	var d := Distortion.new()
	d.dungeon_id = id
	d.mode = m
	for x in mods:
		d.mods.append(x)
	for x in curses:
		d.curses.append(x)
	return d


func _spire(mods: Array, seed_value := 166) -> DrownedSpire:
	var d := DrownedSpire.new()
	d.rng.seed = seed_value
	d.mode = Enums.Mode.HARD
	if not mods.is_empty():
		d.distortion = _with(&"drowned_spire", mods)
	_root().add_child(d)
	return d


func test_new_rows_have_a_cue_and_a_family() -> void:
	for id in [&"hazard_spread", &"hazard_mix", &"darkness", &"reshuffle", &"roaming_rampager",
			&"boss_phase2", &"boss_borrow"]:
		check(Distortion.MODS.has(id), "%s is a row" % id)
		var m: Dictionary = Distortion.MODS[id]
		check(Distortion.FAMILIES.has(m.family), "%s has a real family" % id)
		check(String(m.line).length() > 10 and String(m.name) != "", "%s is readable" % id)
	check(Distortion.CURSES.has(&"lasting_weaken"), "the Weaken curse is a row")


func test_boss_twists_roll_in_both_dungeons() -> void:
	for id in [&"drowned_spire", &"blightroot_hollow"]:
		var seen := false
		for s in 200:
			seen = seen or Distortion.roll(rng(s), id, Enums.Mode.NIGHTMARE).boss_twist() != &""
		check(seen, "%s can roll a boss twist" % id)


func test_twist_reaches_the_matriarch() -> void:
	var gm := GloamMatriarch.new()
	_with(&"blightroot_hollow", [&"boss_phase2"]).empower(gm)
	eq(gm.twist, &"phase2")
	var gm2 := GloamMatriarch.new()
	_with(&"blightroot_hollow", [&"boss_borrow"]).empower(gm2)
	eq(gm2.twist, &"borrow")
	gm.free()
	gm2.free()


func test_twist_reaches_the_leviathan_not_other_bosses() -> void:
	var lev := SpireLeviathan.new()
	_with(&"drowned_spire", [&"boss_phase2"]).empower(lev)
	eq(lev.twist, &"phase2")
	var lev2 := SpireLeviathan.new()
	_with(&"drowned_spire", [&"boss_borrow"]).empower(lev2)
	eq(lev2.twist, &"borrow")
	var plain := SpireLeviathan.new()
	_with(&"drowned_spire", [&"quick_hazards"]).empower(plain)
	eq(plain.twist, &"")
	lev.free()
	lev2.free()
	plain.free()


func test_mixed_set_is_the_other_dungeons() -> void:
	var d := _with(&"drowned_spire", [&"hazard_mix"])
	check(d.mix_kinds().has(FloorHazard.Kind.TOXIC) and not d.mix_kinds().has(FloorHazard.Kind.SHOCK), "the Spire borrows the swamp's")
	var h := _with(&"blightroot_hollow", [&"hazard_mix"])
	check(h.mix_kinds().has(FloorHazard.Kind.SHOCK) and not h.mix_kinds().has(FloorHazard.Kind.ROOTS), "the Hollow borrows the Spire's")
	check(_with(&"drowned_spire", []).mix_kinds().is_empty(), "no mix without the modifier")


func test_lasting_weaken_never_clears() -> void:
	var st := StatusEffects.new()
	near(st.dealt_mult(), 1.0)
	st.weaken_residue = Tuning.DISTORT_WEAKEN_RESIDUE
	near(st.dealt_mult(), Tuning.DISTORT_WEAKEN_RESIDUE)
	st.apply(Enums.Status.WEAKEN)
	near(st.dealt_mult(), Tuning.STATUSES[Enums.Status.WEAKEN].dealt, 0.0001, "a real Weaken hits harder")
	st.clear_debuffs()
	near(st.dealt_mult(), Tuning.DISTORT_WEAKEN_RESIDUE, 0.0001, "a cure leaves the trace")
	check(st.entries().any(func(e): return e.kind == Enums.Status.WEAKEN and e.has("lasting")), "the HUD shows it")
	check(Tuning.DISTORT_WEAKEN_RESIDUE > Tuning.STATUSES[Enums.Status.WEAKEN].dealt, "the trace is mild")
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.distortion = _with(&"drowned_spire", [], [&"lasting_weaken"])
	near(pc.statuses.weaken_residue, Tuning.DISTORT_WEAKEN_RESIDUE)
	pc.distortion = null
	near(pc.statuses.weaken_residue, 1.0, 0.0001, "every way out lifts it")
	pc.free()


func _wave_kinds(d: DungeonBase) -> Array:
	var out: Array = []
	for r in d.rooms:
		if r.room_id in [&"boss", &"hidden", &"trial"]:
			continue
		for w in r.waves:
			for entry in w:
				out.append("%s x%d" % [entry.kind, entry.get("count", 1)])
	out.sort()
	return out


func test_reshuffle_keeps_every_wave_and_the_boss_room() -> void:
	var plain := _spire([])
	var shuffled := _spire([&"reshuffle"])
	eq(_wave_kinds(shuffled), _wave_kinds(plain), "the same waves, dealt again")
	var moved := false
	for i in plain.rooms.size():
		if plain.rooms[i].room_id == &"boss":
			eq(shuffled.rooms[i].waves.size(), plain.rooms[i].waves.size())
		elif str(plain.rooms[i].waves) != str(shuffled.rooms[i].waves):
			moved = true
		eq(shuffled.rooms[i].waves.size(), plain.rooms[i].waves.size(), "each room keeps its wave count")
	check(moved, "some room got another wave")
	plain.free()
	shuffled.free()


func test_borrowed_floor_adds_the_other_set_with_room_to_move() -> void:
	var plain := _spire([])
	var mixed := _spire([&"hazard_mix"])
	var added := mixed.hazards.size() - plain.hazards.size()
	check(added >= 1 and added <= Tuning.DISTORT_MIX_COUNT[Enums.Mode.HARD], "a few borrowed hazards (%d)" % added)
	for i in range(plain.hazards.size(), mixed.hazards.size()):
		var h: FloorHazard = mixed.hazards[i]
		check(mixed.distortion.mix_kinds().has(h.kind), "a borrowed kind")
		var cell := mixed.layout.cell_of(h.position)
		eq(mixed.layout.at(cell.x, cell.y), ".", "on a plain corridor cell")
		check(h.position.distance_to(mixed.entrance_point()) > 9.0, "not at the mouth")
	plain.free()
	mixed.free()


func test_creeping_floor_grows_copies_up_to_the_cap() -> void:
	var d := _spire([&"hazard_spread"])
	var before := d.hazards.size()
	check(d._spread_sources.size() > 0, "corridor hazards can spread")
	for i in 60:
		d._tick_spread(Tuning.DISTORT_SPREAD_PERIOD + 0.1)
	var grown := d.hazards.size() - before
	check(grown >= 1, "at least one copy grew")
	check(grown <= Tuning.DISTORT_SPREAD_MAX, "never past the cap (%d)" % grown)
	for i in range(before, d.hazards.size()):
		var cell := d.layout.cell_of(d.hazards[i].position)
		eq(d.layout.at(cell.x, cell.y), ".", "a copy stays in the corridor")
	d.free()


func test_roaming_rampager_is_placed_far_from_the_mouth() -> void:
	var d := _spire([&"roaming_rampager"])
	var ramp: Enemy = null
	for c in d.get_children():
		if c is Enemy and (c as Enemy).rampager:
			ramp = c
	check(ramp != null, "a Rampager roams")
	if ramp:
		check(ramp.global_position.distance_to(d.entrance_point()) >= 30.0, "far from where you arrive")
		eq(ramp.boss_rank, "", "an ordinary brute, not a boss")
	d.free()
