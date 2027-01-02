extends SceneTree
## Step 401: an Aether Fault end to end in the real scene, headless: the camp's gate and page, a run with a fall, the
## Warden, the key, the way home, a save, a late run, walking out, and the Gate Disk. Enemies are felled by script: this
## checks the plumbing, not the fight.
## Run both parts side by side: $GODOT --headless --fixed-fps 60 --path . --script res://tools/fault_check.gd -- run
## and the same with -- weekly (step 439: two players, one Fault), with -- late, and -- run warden=<FaultWardens row> for another Warden.

const TIER := 3
var arena
var p: PlayerController
var fails := 0
var late := "late" in OS.get_cmdline_user_args()
var weekly := "weekly" in OS.get_cmdline_user_args()
var who := &"drowned_spire"
var _off := Vector3(0, 0.1, 6)   # where in a room the player stands
var SAVE := "user://fault_check_%d.json" % OS.get_process_id()


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("warden="):
			who = StringName(a.trim_prefix("warden="))
	SaveService.erase(SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	arena.forced_warden = who
	root.add_child(arena)
	_run.call_deferred()


## A script error stops `_run` without ending the process: give up after a while.
func _physics_process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 60 * 600:
		print("FAIL ran out of time")
		quit(1)
		return true
	return false


var _ticks := 0


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## The flags that tell the story: a one-time hint (`tip_parry`, step 454's kind) may come up in any fight.
func _story(flags: Dictionary) -> Array:
	return flags.keys().filter(func(k): return not String(k).begins_with("tip_"))


func _stand(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.snap_visual()


## Walks into `r` and fells everything it sends until it clears. Returns whether it did.
func _clear(r: AmbushRoom) -> bool:
	for i in 4000:
		if r.is_cleared():
			return true
		if p.is_dead():
			return false
		_heal()
		_stand(r.global_position + _off)
		await physics_frame
		for e in get_nodes_in_group(r.group_name()):
			if e is Enemy and not e.is_dead():
				e.hp = 0.0
				e.died.emit(e)
	return false


func _heal() -> void:
	p.max_hp = 1e9   # a level 60 without gear: this checks the place, not the fight
	p.hp = p.max_hp


func _fault() -> FaultDungeon:
	return arena.dungeon as FaultDungeon


func _run() -> void:
	await _frames(5)
	p = arena.player
	var pr: PlayerProgress = arena.progress
	pr.level = 60
	p.recompute_stats(true)
	if late:
		await _late(pr)
		return
	if weekly:
		await _weekly(pr)
		return
	_ok(not arena.enter_fault(p, 1), "shut on a new game")
	_ok(GameMenus._fault_page(arena.menu, p, arena, {"tier": 0})[0].disabled, "the page says so")
	for id in FaultRooms.DATA:
		pr.record_clear(id, 600.0, Enums.Mode.NIGHTMARE)
	if FaultWardens.row(who).kind in Knellborn.KINDS:
		pr.kills[Knellborn.kill_key(FaultWardens.row(who).kind)] = 1   # felled on its own floor before
	pr.overload_open = true
	pr.fault_key = TIER
	var records := var_to_str(pr.dungeon_records)
	arena.camp.apply_progress(pr)   # step 454: the gate sleeps until the camp sees Faults are open
	_stand(FrontierCamp.ORIGIN + FrontierCamp.HOOKS["fault"] + Vector3(0, 0.1, 2.2))
	await _frames(20)
	_ok(arena._nearest_interactable(p) is FaultGate, "the camp's gate is in reach")
	arena._on_interact(p)
	await _frames(2)
	_ok(arena.menu.is_open(), "it opens its page")
	arena.menu.close()
	_ok(not arena.enter_fault(p, TIER + 1), "no tier past the key")
	arena.forced_fault_seed = 11
	_ok(arena.enter_fault(p, TIER), "in at tier %d" % TIER)
	var f := _fault()
	_ok(arena.zone == "dungeon" and not arena.camp.is_inside_tree(), "the camp waits outside")
	_ok(arena.score.area == &"fault", "a Fault plays its own score")   # step 592
	_ok(f.fault.state == FaultRun.State.WAITING, "the clock waits in the mouth")
	await _frames(30)
	_ok(f.fault.elapsed == 0.0, "and doesn't run there")
	_stand(f.layout.center_v(f.layout.find("E")[0]) + Vector3(0, 0.1, -14.0))
	await _frames(10)
	_ok(f.fault.state == FaultRun.State.OPEN and arena._timer_text().contains("Tier 3"), "it runs from the first steps, on the panel")
	# A fall in the second room: time, the last cleared room, and nothing on the meter.
	_ok(await _clear(f.rooms[0]), "room 1 clears")
	var meter := f.fault.meter()
	pr.shards_carried = 500
	_stand(f.rooms[1].global_position + Vector3(0, 0.1, 6))
	for i in 900:
		await physics_frame
		if not get_nodes_in_group(f.rooms[1].group_name()).is_empty():
			break
	var before := f.fault.left()
	p.hp = 0.0
	p.died.emit(p)
	_ok(before - f.fault.left() >= Tuning.FAULT_FALL_COST - 0.01, "a fall costs %d s" % roundi(before - f.fault.left()))
	await _frames(400)
	_ok(not p.is_dead() and p.global_position.distance_to(f.rooms[0].global_position) < 3.0, "back in the room last cleared")
	_ok(not f.rooms[1].is_sealed() and f.fault.meter() == meter and pr.shards_carried >= 500, "the room reset, no meter, no shards lost")
	arena._on_gate_requested(p)
	_ok(arena.in_fault() and pr.gate_return.is_empty(), "the Gate Disk refuses")
	var n := 1
	while f.fault.state == FaultRun.State.OPEN and n < f.rooms.size() - 1:
		_ok(await _clear(f.rooms[n]), "room %d clears, meter %d%%" % [n + 1, roundi(f.fault.meter() * 100)])
		n += 1
	_ok(f.fault.state == FaultRun.State.WARDEN and f.gate.is_open, "the meter wakes the Warden")
	_stand(f.warden_room.global_position + Vector3(0, 0.1, 11))
	var boss: Enemy
	var pay := [pr.quests_done.duplicate(), pr.kills.duplicate()]
	for i in 3000:
		await physics_frame
		_heal()
		boss = get_first_node_in_group(f.warden_room.group_name()) as Enemy
		if boss != null and boss.get("_anchored"):
			break
	_ok(boss != null and boss.overload == TIER and boss.twist == f.plan.twist and boss.mode == Enums.Mode.NIGHTMARE,
		"the Warden is on the tier with its twist (%s)" % f.plan.twist)
	# One whole loop in a hall that isn't its own: it lunges, lies stranded, and goes back under. Left alone, a roused
	# Warden opens with its storm and lunges only after some 30 s.
	var seen := []
	for i in 60 * 45:
		await physics_frame
		_heal()
		if not is_instance_valid(boss):
			break
		if seen.is_empty() or seen[-1] != boss.stage:
			seen.append(boss.stage)
		if boss is SpireLeviathan and boss.stage == SpireLeviathan.Stage.SUBMERGED and SpireLeviathan.Stage.STRANDED in seen:
			break
		if boss is SpecimenZero and boss.stage == SpecimenZero.Stage.IDLE and SpecimenZero.Stage.VENT in seen and SpecimenZero.Stage.LUNGE in seen:
			break
		if boss is GloamMatriarch and GloamMatriarch.Stage.SUNK in seen and (GloamMatriarch.Stage.LASH in seen or GloamMatriarch.Stage.ERUPT in seen):
			break
		if boss is Knellborn:
			if _loop_seen(boss):
				break
		if boss is Solarch and boss.beams > 0 and boss.pounces > 0 and boss.glares > 0 and boss.mirror_turns > 0:
			break
		if boss is Astrarch and boss.starfalls > 0 and boss.line_runs > 0 and boss.comet_runs > 0:
			break
	if boss is SpecimenZero:
		_ok(SpecimenZero.Stage.SWEEP in seen and SpecimenZero.Stage.VENT in seen and SpecimenZero.Stage.LUNGE in seen and boss.phase >= 2 and boss.rails.size() == 2,
			"it fights here, sweep to vent and a lunge, in the Breach: %s" % [seen.map(func(x): return SpecimenZero.Stage.keys()[x])])
		boss.hp = boss.max_hp * 0.6
		await _frames(5)
		_ok(boss.gates_done == 0 and boss.gate_adds == null, "no elite gate")
	elif boss is GloamMatriarch:
		_ok(GloamMatriarch.Stage.LEAP in seen and GloamMatriarch.Stage.SUNK in seen and boss._pillars.size() == 4 and not boss._mere.is_empty(),
			"it fights here, leap to sink, among four root pillars and the mere: %s" % [seen.map(func(x): return GloamMatriarch.Stage.keys()[x])])
	elif boss is Knellborn:
		_knellborn_fought(boss, f)
	elif boss is Solarch:
		_ok(boss.beams > 0 and boss.pounces > 0 and boss.glares > 0 and boss.mirror_turns > 0 and boss.arena == f.court and boss._court_level == boss.phase,
			"it fights here: beam %d, pounce %d, glare %d, the mirrors turn %d" % [boss.beams, boss.pounces, boss.glares, boss.mirror_turns])
		f.court.fall_pillar(0)
		f.court.mend()
		_ok(f.court.pillars_standing() == 4 and f.court.live_shades().size() == 4, "a new try has every shade again")
	elif boss is Astrarch:
		_ok(boss.starfalls > 0 and boss.line_runs > 0 and boss.comet_runs > 0 and boss.phase >= 2 and f.star_map != null and f.star_map.nodes[0].position.distance_to(
			boss.node_points()[0]) < 0.5, "it fights here, all three moves, its stars turning with it")
	else:
		_ok(SpireLeviathan.Stage.LUNGE in seen and SpireLeviathan.Stage.STRANDED in seen and seen[-1] == SpireLeviathan.Stage.SUBMERGED,
			"it fights here, a whole loop: %s" % [seen.map(func(x): return SpireLeviathan.Stage.keys()[x])])
	if boss is Knellborn:
		boss = await _fall_in_hall(boss, f)
		if boss == null:
			_done()
			return
	boss.set(f.warden().part, true)
	_off = Vector3(0, 0.1, -9)   # the far end from where the portal opens: a knock into it would take us home before the checks (step 452)
	_ok(await _clear(f.warden_room), "the Warden falls")
	await _frames(5)
	if not is_instance_valid(f):
		_ok(false, "still in the Fault after the kill")
		_done()
		return
	var id := BossUniques.boss_for_kind(f.warden().kind)
	_ok(pr.kills.get(id, 0) == pay[1].get(id, 0) + 1 and pr.kills.get(f.warden().counter, 0) == 1, "its counters move once")
	_ok(_story(pr.quests_done) == _story(pay[0]) and not pr.inventory.materials.has(Tuning.STAR_SEAL), "no seal, no story flag")
	var cores: int = arena.get_children().filter(func(n): return n is Pickup and str(n.loot.get("item", "")) == str(f.warden().core.item)).size()
	var due := 2 if f.warden().core == FaultWardens.BELL_SHARD else 1   # step 727: a Prime Heart is one a kill, a Knellborn's shards are not
	_ok(cores == due, "%d of its material for a broken part (%d)" % [due, cores])
	_ok(f.fault.gained == 3 and pr.fault_key == TIER + 3 and pr.fault_best == TIER, "the key climbs three tiers, once")
	_ok(f.portal != null, "a portal opens")
	_ok(var_to_str(pr.dungeon_records) == records and OverloadLadder.best_any(pr) == 0, "no dungeon record, no Overload best")
	arena._on_portal_used(p)
	await _frames(200)
	_ok(not arena.in_fault() and arena.region == &"" and arena.zone == "camp" and arena.camp.is_inside_tree(), "home")
	_ok(get_nodes_in_group("enemies").is_empty(), "nothing followed")
	var back := SaveService.load_progress(SAVE)
	_ok(back != null and back.fault_key == TIER + 3, "the save has the key")
	_done()


func _knellborn_fought(k: Knellborn, f: FaultDungeon) -> void:
	var roused := k.twist == &"phase2"
	_ok(k.center.distance_to(f.warden_room.global_position) < 0.1 and k.arena_half == Vector2(15, 15), "it carries its hall with it")
	_ok(k.uses.size() >= 3, "it fights here: %s" % str(k.uses))
	if roused:
		_ok(k.phase >= 2, "roused: phase %d" % k.phase)
	else:
		_ok(k.phase == 1 and k.echoes_played > 0, "a borrowed fury: %d echoes in phase %d" % [k.echoes_played, k.phase])


func _loop_seen(k: Knellborn) -> bool:
	return k.uses.size() >= 3 and (k.echoes_played > 0 or k.twist == &"phase2")


## A fall in its hall: the room resets, and it stands there again as it first did, with nothing of the old fight left.
func _fall_in_hall(old: Knellborn, f: FaultDungeon) -> Knellborn:
	var was := [old.kind, old.twist, old.max_hp]
	if old is Vesper:
		var lit: float = WorldLook.DUNGEON_LOOK[2]
		_ok(old.dark > 0.9 and arena._env.ambient_light_energy < lit * 0.8, "Lights Out dims the Fault: %.2f of %.2f" % [arena._env.ambient_light_energy, lit])
	p.hp = 0.0
	p.died.emit(p)
	await _frames(400)
	_ok(not p.is_dead() and get_nodes_in_group(f.warden_room.group_name()).filter(func(e): return e is Knellborn and not e.is_dead()).is_empty(), "a fall in the hall empties it")
	if was[0] == "Vesper":
		_ok(get_nodes_in_group(&"darkens").is_empty() and not arena._lantern.visible, "and the lights come back")
	_stand(f.warden_room.global_position + Vector3(0, 0.1, 11))
	for i in 1500:
		await physics_frame
		_heal()
		var again := get_nodes_in_group(f.warden_room.group_name()).filter(func(e): return e is Knellborn and not e.is_dead())
		if again.size() > 0 and again[0]._anchored:
			var k: Knellborn = again[0]
			_ok(again.size() == 1 and [k.kind, k.twist, k.max_hp] == was and k.center.distance_to(f.warden_room.global_position) < 0.1, "it waits there again, one of it, with its twist and share")
			return k
	_ok(false, "it waits there again")
	return null


func _done() -> void:
	print("fault_check %s: %d failure(s)" % ["late" if late else ("weekly" if weekly else "run"), fails])
	SaveService.erase(SAVE)
	quit(1 if fails > 0 else 0)


func _hear(k: Knellborn, into: Array) -> void:
	into.append(k.echoes.duplicate())


## The week's Fault met by a player who has cleared everything and by one who has cleared nothing, standing elsewhere, at
## another level: the same enemies, Elites, affinities and traits.
func _weekly(pr: PlayerProgress) -> void:
	var no := 2972
	for a in OS.get_cmdline_user_args():
		if a == "knell":   # the first week whose Warden is a Knellborn: its voices are the same for everyone too
			while not FaultWardens.row(FaultWeekly.plan(no).warden).kind in Knellborn.KINDS:
				no += 1
	FaultWeekly.forced_week = no
	var heard: Array = []
	var met: Array = []
	for turn in 2:
		pr.level = 60 if turn == 0 else 99
		p.recompute_stats(true)
		pr.dungeon_records.clear()
		pr.overload_open = true
		pr.fault_key = 5
		if turn == 0:
			for id in FaultRooms.DATA:
				pr.record_clear(id, 600.0, Enums.Mode.NIGHTMARE)
		_off = Vector3(0, 0.1, 6) if turn == 0 else Vector3(-4, 0.1, -3)
		seed(turn)
		arena.rng.seed = turn
		arena.forced_warden = &""
		_ok(arena.enter_fault(p, 5, FaultWeekly.now()), "in, turn %d" % turn)
		var f := _fault()
		_ok(arena._timer_text().contains("Weekly Fault"), "the panel says it is the weekly")
		var seen := {}
		for r in f.rooms:
			seen[r.room_id] = []
			r.enemy_spawned.connect(func(e): seen[r.room_id].append("%s %d %d %s" % [e.kind, e.variant, e.affinity, e.traits]))
		for r in f.rooms:
			if r != f.warden_room and f.fault.state != FaultRun.State.WARDEN:
				_ok(await _clear(r), "%s clears" % r.room_id)
		f.warden_room.enemy_spawned.connect(func(e): if e is Knellborn: _hear.call_deferred(e, heard))
		_ok(await _clear(f.warden_room), "the Warden falls: %s" % f.plan.warden)
		for k in seen:
			seen[k].sort()
		met.append([f.plan.warden, f.plan.twist, var_to_str(seen)])
		await _frames(5)
		_ok(f.fault.week_paid == (turn == 0) and pr.seed_picks == 1, "the week pays once")
		arena._on_portal_used(p)
		await _frames(200)
		_ok(not arena.in_fault(), "home")
	_ok(met[0] == met[1], "both met the same fights")
	if FaultWardens.row(met[0][0]).kind in Knellborn.KINDS:
		_ok(heard.size() == 2 and heard[0].size() == 3 and heard[0] == heard[1], "with all three siblings' voices, both times: %s" % [heard])
		_ok(FaultWardens.felled(pr).is_empty() and pr.kills.get(Knellborn.kill_key(FaultWardens.row(met[0][0]).kind), 0) == 0, "and it still has to be felled on its own floor")
	if met[0] != met[1]:
		print(met[0], "\n", met[1])
	print("MET ", met[0][2].replace("\n", " ").left(700))
	var back := SaveService.load_progress(SAVE)
	_ok(back != null and FaultWeekly.best(back, no).tier == 5 and back.seed_picks == 1, "saved")
	_done()


## A late run pays but the key stays; walking out.
func _late(pr: PlayerProgress) -> void:
	for id in FaultRooms.DATA:
		pr.record_clear(id, 600.0, Enums.Mode.NIGHTMARE)
	pr.overload_open = true
	pr.fault_key = TIER
	arena.forced_fault_seed = 12
	_ok(arena.enter_fault(p, TIER), "in again")
	var f := _fault()
	f.fault.start()
	f.fault.tick(Tuning.fault_time() + 1.0)
	f.fault.state = FaultRun.State.WARDEN
	f.gate.open()
	_ok(await _clear(f.warden_room), "a late Warden falls")
	_ok(f.fault.gained == 0 and pr.fault_key == TIER and pr.fault_best == 0, "the key keeps its tier")
	_ok(f.portal != null, "and the way home opens")
	arena._on_portal_used(p)
	await _frames(200)
	# Walking out.
	arena.enter_fault(p, 1)
	arena.ask_leave_fault(p)
	_ok(arena.menu.is_open(), "the way out asks")
	arena.menu.close()
	arena._leave_place("out")
	await _frames(200)
	_ok(arena.zone == "camp" and pr.fault_key == TIER, "walking out keeps the key")
	# Step 410: the tenth timed Fault at the Aetherforge tier pays a Faultglass and a themed cache.
	_ok(Aetherforge.glass(pr) == 0 and pr.fault_timed == 0, "no Faultglass so far")
	pr.fault_key = Tuning.AETHERFORGE_TIER
	pr.fault_timed = Tuning.FAULT_CACHE_EVERY - 1
	_ok(arena.enter_fault(p, Tuning.AETHERFORGE_TIER), "in at the Aetherforge tier")
	f = _fault()
	f.fault.start()
	f.fault.state = FaultRun.State.WARDEN
	f.gate.open()
	_ok(await _clear(f.warden_room), "its Warden falls in time")
	_ok(Aetherforge.glass(pr) == 1 and BuildTargets.caches(pr) == 1, "a Faultglass and a cache")
	_ok(arena._fault_line().contains("themed cache"), "the message says so")
	var back := SaveService.load_progress(SAVE)
	_ok(back != null and Aetherforge.glass(back) == 1 and BuildTargets.caches(back) == 1 and back.fault_timed == Tuning.FAULT_CACHE_EVERY, "saved at once")
	_done()
