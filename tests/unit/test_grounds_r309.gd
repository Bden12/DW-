extends TestCase
## Step 227 (PLAN-region3 row R3-09): relays, alarm, terminals, prism relays, breaker panels, field events, Proving Range.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func add_child_free(n: Node) -> void:
	TestCase.tree.root.add_child(n)


func _field(seed_: int = 1, mode_: int = Enums.Mode.NORMAL) -> AetherworksField:
	var f := AetherworksField.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.rng.seed = seed_
	f.mode = mode_
	f.zone_min = 38
	f.zone_max = 43
	add_child_free(f)
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	return pc


# --- Studies, terminals, saves ----------------------------------------------------------------
func test_a_study_pays_ten_percent_and_saves() -> void:
	var p := PlayerProgress.new()
	LabStudy.bind(p)
	near(LabStudy.mult("Sentry"), 1.0, 0.0001, "unstudied: no bonus")
	check(LabStudy.study(p, "Sentry"), "a first study lands")
	check(not LabStudy.study(p, "Sentry"), "a second does not")
	check(not LabStudy.study(p, "Dragon"), "an unknown kind is refused")
	near(LabStudy.mult("Sentry"), 1.1, 0.0001, "+10% to that kind")
	near(LabStudy.mult("Bulwark"), 1.0, 0.0001, "and only to it")
	p.proving_best = 52.5
	var back := SaveService.from_dict(SaveService.to_dict(p))
	check(back.studied.has("Sentry"), "the study survives a save")
	near(back.proving_best, 52.5, 0.001, "and so does the Proving Range best")
	var old := SaveService.to_dict(PlayerProgress.new())
	old.erase("studied")
	old.erase("proving_best")
	var older := SaveService.from_dict(old)
	check(older.studied.is_empty() and older.proving_best == 0.0, "an older save has none")
	LabStudy.bind(PlayerProgress.new())


func test_every_robot_and_experiment_kind_has_a_weakness_line() -> void:
	for k in ["Sentry", "Bulwark", "Overseer", "Guard Drone", "Repair Drone", "Voltoad", "Splicerling", "Cablestalker"]:
		check(LabStudy.line(k) != "", "%s has a line" % k)


func test_a_terminal_studies_unlocks_a_schematic_or_hints() -> void:
	var p := PlayerProgress.new()
	var m1 := LabTerminal.apply(p, {"kind": "study", "target": "Voltoad", "text": "Log."})
	check(p.studied.has("Voltoad") and m1.contains("+10%"), "a study log studies")
	check(LabTerminal.apply(p, {"kind": "study", "target": "Voltoad", "text": "Log."}).contains("already"), "and says so the second time")
	LabTerminal.apply(p, {"kind": "schematic", "target": "insulated_plate", "text": "Pattern."})
	check(Schematics.known(p, &"insulated_plate"), "a schematic log unlocks the piece")
	var m2 := LabTerminal.apply(p, {"kind": "hint", "text": "A hint."})
	eq(m2, "A hint.", "a hint changes nothing")
	LabStudy.bind(PlayerProgress.new())


func test_every_terminal_entry_is_real() -> void:
	var f := _field()
	eq(f.puzzles.terminals.size(), 12, "twelve terminals stand")
	var studies := 0
	var schematics := 0
	for cell in GroundsPuzzles.TERMINALS:
		var e: Dictionary = GroundsPuzzles.TERMINALS[cell]
		check(f.layout.at(cell.x, cell.y) == "l", "the entry %s is on an l cell" % str(cell))
		match e.kind:
			"study":
				studies += 1
				check(LabStudy.LINES.has(e.target), "%s is a studyable kind" % e.target)
			"schematic":
				schematics += 1
				check(Schematics.DATA.has(StringName(e.target)), "%s is a schematic" % e.target)
				eq(Schematics.DATA[StringName(e.target)].source, "field", "and a field one")
	eq(schematics, 4, "four field schematics on terminals (the fifth is the data cache's event)")
	check(studies >= 5, "studies: %d" % studies)
	eq(GroundsEvents.CACHE_SCHEMATIC, "tidewall_mail")
	eq(Schematics.DATA[&"tidewall_mail"].source, "event", "the cache pays the event one")


func test_a_studied_enemy_takes_ten_percent_more() -> void:
	var p := PlayerProgress.new()
	LabStudy.bind(p)
	var e := Enemy.new()
	e.setup("Sentry", 40, Enums.Variant.NORMAL, 0, Enums.Mode.NORMAL)
	_root().add_child(e)
	var before := e.modify_incoming(100.0, {"dot": true})
	LabStudy.study(p, "Sentry")
	var after := e.modify_incoming(100.0, {"dot": true})
	near(after, before * 1.1, 0.01, "+10%% (%.1f -> %.1f)" % [before, after])
	e.free()
	LabStudy.bind(PlayerProgress.new())


# --- Relays ------------------------------------------------------------------------------------
func test_a_relay_needs_its_guards_down_and_three_seconds() -> void:
	var f := _field()
	var gp := f.puzzles
	eq(gp.relays.size(), 3, "three relays")
	var r := gp.relays[1]
	var guard: Enemy = r.guards[0]
	check(not r.guards_down(), "its guards stand")
	var pc := _player()
	pc.global_position = r.global_position + Vector3(1.5, 0, 0)
	r.interact(pc)
	check(not r.spinning, "it will not start with the guards up")
	for e in r.guards:
		e.hp = 0.0
	check(r.guards_down(), "dead guards: down")
	r.interact(pc)
	check(r.spinning, "it spins up")
	r.advance(1.0, pc)
	check(not r.is_lit, "one second: not yet")
	pc.global_position = r.global_position + Vector3(9, 0, 0)
	r.advance(0.5, pc)
	check(not r.spinning and r.spin_left == 0.0, "walking away stops it")
	pc.global_position = r.global_position + Vector3(1.5, 0, 0)
	r.interact(pc)
	r.advance(2.9, pc)
	check(not r.is_lit, "2.9 s: not yet")
	r.advance(0.2, pc)
	check(r.is_lit, "3 s: lit")
	pc.free()


func test_a_lit_relay_wakes_its_districts_security_once() -> void:
	var f := _field()
	var gp := f.puzzles
	var sentries_before := 0
	for e in f.get_children():
		if e is Enemy and e.kind == "Sentry":
			sentries_before += 1
	gp.wake_security(0)
	var after := 0
	for e in f.get_children():
		if e is Enemy and e.kind == "Sentry":
			after += 1
	eq(after - sentries_before, GroundsPuzzles.SECURITY[0].posts.size(), "its posts deploy Sentries")
	gp.wake_security(0)
	var again := 0
	for e in f.get_children():
		if e is Enemy and e.kind == "Sentry":
			again += 1
	eq(again, after, "waking twice adds none")
	check(gp.woken[0] and not gp.woken[1], "only that district")


func test_the_console_wants_all_three_relays() -> void:
	var f := _field()
	var gp := f.puzzles
	var pc := _player()
	gp.console.set_relays(2)
	gp.console.interact(pc)
	check(not gp.console.is_powered, "two relays: no")
	check(gp.console.prompt().contains("2 / 3"), "it says how many")
	gp.console.set_relays(3)
	gp.console.interact(pc)
	check(gp.console.is_powered, "three relays: powered")
	check(f.gate_door.lock_text == AetherworksField.GATE_POWERED, "the doors say they have power but are held")
	pc.free()


func test_each_relay_sits_inside_the_pocket_or_beside_its_pack() -> void:
	var f := _field()
	var gp := f.puzzles
	for i in 3:
		var cell: Vector2i = GroundsPuzzles.RELAY_CELLS[i]
		eq(f.layout.at(cell.x, cell.y), "G", "relay %d is on its G cell" % i)
		var q: Vector2i = GroundsPuzzles.GUARD_CELLS[i]
		eq(f.layout.at(q.x, q.y), "q", "its guard cell %d is a q" % i)
		check(f.guard_packs.has(q), "its guard pack stands")
	eq(gp.gates.size(), 2, "two barred pockets (the Gardens' and the Yard's)")
	check(gp.wall_boxes >= 8, "pocket walls: %d" % gp.wall_boxes)


# --- The alarm -----------------------------------------------------------------------------------
func test_the_alarm_pips_fall_and_a_lockdown_ends() -> void:
	var a := LabAlarm.new()
	_root().add_child(a)
	var got := {"lock": 0, "ended": 0}
	a.lockdown_started.connect(func(): got.lock += 1)
	a.lockdown_ended.connect(func(_e): got.ended += 1)
	a.raise()
	eq(a.pips, 1)
	a.advance(LabAlarm.FALL - 1.0)
	eq(a.pips, 1, "19 s of quiet: still one pip")
	a.advance(1.1)
	eq(a.pips, 0, "20 s of quiet: it falls")
	a.raise()
	a.raise()
	check(not a.in_lockdown(), "two pips: no lockdown")
	a.raise()
	check(a.in_lockdown() and got.lock == 1, "three pips: lockdown")
	check(a.hud_text().contains("●●●") and a.hud_text().contains("LOCKDOWN"), "the HUD reads it: %s" % a.hud_text())
	var total := a.raised_total
	a.raise()
	eq(a.raised_total, total, "no stacking in a lockdown")
	a.advance(LabAlarm.LOCKDOWN + 0.1)
	check(not a.in_lockdown() and a.pips == 0 and got.ended == 1, "it ends on its own and the pips are gone")
	a.raise()
	a.raise()
	a.raise()
	a.end_lockdown(true)
	check(not a.in_lockdown() and got.ended == 2, "breaking the alarm box or the Sentries ends it early")
	a.silenced = true
	a.raise()
	eq(a.pips, 0, "a smashed alarm box silences it")
	a.free()


func test_a_tripwire_and_a_sentry_raise_pips() -> void:
	var f := _field()
	var gp := f.puzzles
	eq(gp.tripwires.size(), 3, "three tripwires on the Range road")
	var pc := _player()
	gp.tripwires[0].tripped.emit(pc)
	eq(gp.alarm.pips, 1, "a tripwire adds one")
	gp.alarm.sentry_spotted(null)
	eq(gp.alarm.pips, 2, "a Sentry that saw you first adds one")
	pc.free()


func test_a_lockdown_drops_a_pod_squad() -> void:
	var f := _field()
	var gp := f.puzzles
	var before := f.pack_enemies.size()
	gp.alarm.pips = 2
	var pc := _player()
	pc.global_position = f.arrival_point()
	gp.alarm.raise()
	check(gp.alarm.in_lockdown(), "lockdown")
	var ring := gp.drop_pod(f.arrival_point() + Vector3(8, 0, 0))
	check(is_instance_valid(ring) and ring.get_parent() == f, "a red circle warns first")
	gp.land_pod(ring, f.arrival_point() + Vector3(8, 0, 0))
	check(gp.pod_squads >= 1 and f.pack_enemies.size() > before, "the squad lands after the red circle")
	pc.free()


func test_the_alarm_box_ends_the_lockdown_and_silences_it() -> void:
	var f := _field()
	var gp := f.puzzles
	gp.alarm.pips = 2
	gp.alarm.raise()
	check(gp.alarm.in_lockdown(), "lockdown")
	check(gp.alarm_box.strike(), "a blow breaks the box")
	check(not gp.alarm.in_lockdown() and gp.alarm.silenced, "lockdown over and silenced")


# --- Puzzles -------------------------------------------------------------------------------------
func test_the_prism_trace_bends_at_a_prism_and_stops_at_the_receiver() -> void:
	var em := Vector3(0, 0, 0)
	var rc := Vector3(10, 0, 8)
	var prisms: Array = [Vector3(10, 0, 0)]
	var miss := PrismRelay.trace(em, 1, prisms, [0], rc)
	check(not miss.hit, "facing north: the beam misses")
	eq(miss.segments.size(), 2, "emitter to prism, prism on north")
	var hit := PrismRelay.trace(em, 1, prisms, [2], rc)
	check(hit.hit, "facing south: it reaches the receiver")
	eq(hit.bends, 1)
	var none := PrismRelay.trace(em, 3, prisms, [2], rc)
	check(not none.hit and none.segments.size() == 1, "pointing away: a single long beam")
	var loop := PrismRelay.trace(em, 1, [Vector3(5, 0, 0), Vector3(5, 0, 5)], [2, 3], rc)
	check(not loop.hit and loop.segments.size() <= 4, "a bounce never loops forever")


func test_the_gardens_prism_takes_two_blows_and_opens_the_pocket() -> void:
	var f := _field()
	var gp := f.puzzles
	var gate: PuzzleGate = gp.gates[0]
	check(not gp.prism.is_solved and not gate.is_open, "barred")
	gp.prism.turn_prism(0)
	check(not gp.prism.is_solved, "one blow: not yet")
	gp.prism.turn_prism(0)
	check(gp.prism.is_solved and gate.is_open, "two blows: the beam arrives and the gate opens")
	var live := 0
	for b in gp.prism._beams:
		if b.active:
			live += 1
	eq(live, 0, "and the beam goes safe")


func test_a_blow_turns_a_prism() -> void:
	var f := _field()
	var pr := f.puzzles.prism
	var prism_node: Node = null
	for c in pr.get_children():
		if c.has_method("strike"):
			prism_node = c
	check(prism_node != null and prism_node.is_in_group(ShotBreak.GROUP), "the prism is a ShotBreak piece")
	prism_node.strike()
	eq(pr.facings[0], 1, "a blow turns it a quarter")


func test_breaker_rules_follow_the_combination() -> void:
	var rules := {"on": [0, 1], "off": [2]}
	check(BreakerPanel.laser_on(rules, [false, false, false]), "all down: burning")
	check(BreakerPanel.laser_on(rules, [true, true, true]), "C up: burning")
	check(not BreakerPanel.laser_on(rules, [true, true, false]), "A and B up, C down: safe")


func test_the_yard_breakers_open_the_pocket() -> void:
	var f := _field()
	var gp := f.puzzles
	var gate: PuzzleGate = gp.gates[1]
	check(not gate.is_open, "barred")
	gp.breakers.flip(0)
	gp.breakers.flip(1)
	check(not gp.breakers.is_solved, "A and B up, C still up: no")
	gp.breakers.flip(2)
	check(gp.breakers.is_solved and gate.is_open, "A, B up and C down: the door fence dies and the gate opens")
	var fence_live := 0
	for h in f.get_tree().get_nodes_in_group("hazards"):
		if h is LaserHazard and h.tag == &"r3_door" and h.active:
			fence_live += 1
	eq(fence_live, 0, "its lasers are off")


func test_bot_solve_does_what_a_player_does() -> void:
	var f := _field()
	f.puzzles.bot_solve(0)
	f.puzzles.bot_solve(2)
	check(f.puzzles.prism.is_solved and f.puzzles.breakers.is_solved, "both puzzles open")
	check(f.puzzles.gates[0].is_open and f.puzzles.gates[1].is_open, "and both gates")


# --- Proving Range and events ----------------------------------------------------------------------
func test_proving_range_grades() -> void:
	eq(ProvingRange.grade_for(30.0), ProvingRange.Grade.GOLD)
	eq(ProvingRange.grade_for(60.0), ProvingRange.Grade.SILVER)
	eq(ProvingRange.grade_for(90.0), ProvingRange.Grade.BRONZE)
	eq(ProvingRange.grade_for(130.0), ProvingRange.Grade.NONE)
	check(ProvingRange.SHARDS[3] > ProvingRange.SHARDS[2] and ProvingRange.SHARDS[2] > ProvingRange.SHARDS[1], "gold pays most")


func test_proving_range_runs_and_records() -> void:
	var f := _field()
	var pr := f.puzzles.proving
	var got := {"grade": -1, "secs": 0.0}
	f.puzzles.proving_done.connect(func(g, s): got.grade = g; got.secs = s)
	pr.best = 80.0
	pr.start()
	check(pr.running and not pr.enemies.is_empty(), "a pack comes out")
	pr.advance(40.0)
	for e in pr.enemies:
		e.hp = 0.0
	pr.advance(0.1)
	check(pr.done and got.grade == ProvingRange.Grade.GOLD, "gold in 40 s (got %d)" % got.grade)
	check(pr.is_record(), "and a new best")


func test_the_field_rolls_the_labs_own_events() -> void:
	var f := _field(5)
	var kinds := f.event_kinds()
	for k in GroundsEvents.KINDS:
		check(kinds.has(k), "%s is in the pool" % k)
	for k in [&"meteor", &"traveler"]:
		check(not kinds.has(k), "%s is not (no meteors inside the fence)" % k)


func test_each_lab_event_sets_up_and_pays() -> void:
	for kind in GroundsEvents.KINDS:
		var f := AetherworksField.new()
		f.rng.seed = 7
		f.mode = Enums.Mode.NORMAL
		f.zone_min = 38
		f.zone_max = 43
		f.forced_events = [kind, kind, kind, kind, kind, kind, kind]
		add_child_free(f)
		check(f.events.size() >= 1, "%s: an event was rolled" % kind)
		var ev: Dictionary = f.events[0]
		eq(ev.kind, kind)
		check(ev.text != "", "%s: it has its line" % kind)
		check(FieldEventKit.title_of(kind) != "", "%s: a title" % kind)
		var logs: Array = []
		f.puzzles.lab_log.connect(func(e): logs.append(e))
		match kind:
			&"cache":
				check(ev.prism != null and not ev.terminal.enabled, "the terminal waits behind its fence")
				ev.prism.turn_prism(0)
				ev.prism.turn_prism(0)
				check(ev.terminal.enabled, "the prism puzzle switches the fence off")
				ev.terminal.interact(null)
				check(ev.done and logs.size() == 1 and logs[0].target == "tidewall_mail", "reading it finishes the event with the schematic")
			&"supply":
				for e in ev.guards:
					e.hp = 0.0
				f.puzzles._watch_events()
				check(ev.done, "supply: guards down, the pod opens")
			&"specimen":
				for e in ev.guards:
					e.hp = 0.0
				f.puzzles._watch_events()
				check(ev.done and logs.size() == 1 and logs[0].kind == "study", "specimen: its note studies")
			&"malfunction":
				for e in ev.guards:
					e.hp = 0.0
				var paid := {"n": 0}
				f.event_reward.connect(func(s, _g, _a): paid.n = s)
				f.puzzles._watch_events()
				check(ev.done and paid.n == GroundsEvents.MALFUNCTION_SHARDS, "malfunction pays shards")
		f.queue_free()


func test_the_route_walks_the_relays_and_the_console() -> void:
	var f := _field()
	var acts := {}
	for step in f.route():
		acts[step.get("action", "")] = int(acts.get(step.get("action", ""), 0)) + 1
	eq(acts.get("relay", 0), 3, "three relay steps")
	eq(acts.get("solve", 0), 2, "two puzzle steps")
	eq(acts.get("console", 0), 1, "the console")
	check(acts.get("terminal", 0) >= 3, "terminals on the way")
	var last_relay := -1
	var console_at := -1
	var i := 0
	for step in f.route():
		if step.get("action", "") == "relay":
			last_relay = i
		if step.get("action", "") == "console":
			console_at = i
		i += 1
	check(console_at > last_relay, "the console comes after the last relay")
