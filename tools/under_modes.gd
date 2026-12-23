extends SceneTree
## Step 452 (PLAN-knellborn row K5): a Distorted and an Overload run taken down the stair, in the real scene, headless: arming, the upper hall, the
## stair, the floor below on the same terms, its boss, what is written, and a plain run after it. Enemies are felled by script: the plumbing, not the fight.
## Run: $GODOT --headless --fixed-fps 60 --path . --script res://tools/under_modes.gd -- region=saltmere|gloamfen|aetherworks|skyreach

const N := 27   # past every cache level
var arena
var p: PlayerController
var fails := 0
var key := "saltmere"
var SAVE := "user://under_modes_%d.json" % OS.get_process_id()
var _ticks := 0


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("region="):
			key = a.trim_prefix("region=")
	SaveService.erase(SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)
	_run.call_deferred()


## A script error stops `_run` without ending the process: give up after a while.
func _physics_process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 60 * 300:
		print("FAIL ran out of time")
		quit(1)
		return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		p.max_hp = 1e9
		p.hp = p.max_hp


func _run() -> void:
	p = arena.player
	await _frames(5)
	var def: RegionDef = RegionDef.by_key(key)
	var pr: PlayerProgress = arena.progress
	pr.level = 60
	p.recompute_stats(true)
	pr.record_clear(def.records_id, 600.0, Enums.Mode.NIGHTMARE)
	if def.unlock_after != &"":
		pr.record_clear(def.unlock_after, 600.0, Enums.Mode.NIGHTMARE)
	for m in Enums.Mode.NIGHTMARE:
		pr.unlock_after_master(m)
	_ok(pr.unlock_overload(Enums.Mode.NIGHTMARE), "Overload is open")
	var there: bool = arena.travel_to_region(p, def.id)
	_ok(there, "travel to %s" % key)
	if not there:
		quit(1)
		return
	await _frames(3)
	if Distortion.DUNGEONS.has(def.records_id):   # region 4 has no Distorted dungeon
		for mods in [[&"hastened", &"quick_hazards", &"darkness", &"boss_borrow", &"hazard_spread", &"boss_guard"], [&"event_every_spot", &"boss_phase2", &"hazard_mix", &"roaming_rampager"]]:
			await _distorted(def, mods)
	await _overload(def)
	print("under_modes %s: %d failure(s)" % [key, fails])
	SaveService.erase(SAVE)
	quit(1 if fails > 0 else 0)


## The dungeon of the region, as the armed run makes it, and its boss's stair. Returns the floor below.
func _down(def: RegionDef) -> UnderFloor:
	if key == SkyreachField.KEY:
		SmokeUnder.above(arena, p)
	else:
		arena.dungeon_key = ""
		arena.build_dungeon()
	await _frames(3)
	arena.enter_dungeon(p)
	arena.dungeon.run.start()
	await _frames(3)
	arena.dungeon.open_portal()
	_ok(UnderTrip.open_stair(arena) != null, "its boss down, the stair opens")
	UnderTrip.ask_down(arena, p)
	_ok(arena.menu.is_open(), "it asks: %s" % UnderTrip.carried(arena.dungeon).strip_edges())
	arena.menu.close()
	UnderTrip.go_down(arena, p)
	await _frames(3)
	_ok(arena.dungeon is UnderFloor and arena.dungeon.dungeon_id == def.lower.records_id, "down in the %s" % def.lower.name)
	return arena.dungeon as UnderFloor


## Into the hall below, what its boss is, and its fall. Returns the boss as it stood.
func _fell(f: UnderFloor) -> Knellborn:
	f.run.start()
	var boss: Knellborn
	for i in 2400:
		p.global_position = f.boss_centre() + Vector3(0, 0.1, 9)
		await _frames(1)
		boss = get_nodes_in_group("enemies").filter(func(e): return e is Knellborn and not e.is_dead()).front() if not get_nodes_in_group("enemies").is_empty() else null
		if boss != null and boss._anchored and boss.uses.size() > 0:
			break
	return boss


func _finish(f: UnderFloor) -> void:
	for i in 3000:
		if f.boss_room.is_cleared():
			break
		p.global_position = f.boss_centre() + Vector3(0, 0.1, 9)
		await _frames(1)
		for e in get_nodes_in_group(f.boss_room.group_name()):
			if e is Enemy and not e.is_dead():
				e.hp = 0.0
				e.died.emit(e)
	_ok(f.boss_room.is_cleared() and is_instance_valid(f.portal), "it falls, and the portal opens")
	arena._on_portal_used(p)
	await _frames(200)
	_ok(arena.zone == "camp", "home")
	arena.travel_to_region(p, RegionDef.by_key(key).id)
	await _frames(3)


func _distorted(def: RegionDef, mods: Array) -> void:
	print("-- Distorted: ", mods)
	var d := Distortion.new()
	d.dungeon_id = def.records_id
	d.mode = Enums.Mode.VERY_HARD
	d.mods.assign(mods)
	d.curses.append(&"thin_guard")
	arena.distortion = d
	var pr: PlayerProgress = arena.progress
	var before: Array = [def.records_id, def.lower.records_id].map(func(id): return [int(pr.kills.get(Distortion.feat_key(id), 0)), int(pr.kills.get(Distortion.best_key(id), 0))])
	var f := await _down(def)
	_ok(_written(def.records_id, before[0], d), "the dungeon above is written as a Distorted clear, value %d" % d.value())
	_ok(f.distortion != null and f.distortion.place() == f.dungeon_id and f.mode == Enums.Mode.VERY_HARD and p.distortion == f.distortion, "Distorted below too, curses on")
	_ok(arena.distortion == null and arena._timer_text().contains("Distortion"), "taken up, and on the panel")
	_ok(not f.distortion.has(&"event_every_spot"), "nothing it can't do down there")
	if d.has(&"hazard_mix"):
		_ok(f.borrowed.size() == Tuning.DISTORT_MIX_COUNT[f.mode], "Borrowed floor: %d of the other dungeon's hazards" % f.borrowed.size())
	if d.has(&"roaming_rampager"):
		_ok(f.get_children().any(func(c): return c is Enemy and c.rampager), "a Rampager roams")
	_ground(f)
	var clear := f.hazards.filter(func(h): return is_instance_valid(h) and f.chimes.any(func(c): return c.position.distance_to(h.position) < 2.0))
	_ok(clear.is_empty(), "no hazard on a chime (%d hazards)" % f.hazards.size())
	await _fall(f)
	var b := await _fell(f)
	_ok(b != null and b.twist == d.boss_twist() and b.phase == (2 if b.twist == &"phase2" else 1) and b.mode == Enums.Mode.VERY_HARD, "%s with its twist: %s" % [b.kind if b else "none", d.boss_twist()])
	var guards := get_nodes_in_group(f.boss_room.group_name()).size() - 1
	_ok(guards == (2 if d.has(&"boss_guard") and not d.has(&"boss_super") else 0), "its guard: %d" % guards)
	await _finish(f)
	_ok(_written(def.lower.records_id, before[1], d) and pr.dungeon_records.has(def.lower.records_id), "the floor's own Distorted best is written")
	_ok(arena.dungeon == null or arena.dungeon.distortion == null, "the next run is a plain one")


## Borrowed and spreading hazards keep off the rooms, the doors and gates, and anything a puzzle or a player needs.
func _ground(f: UnderFloor) -> void:
	f._spread_left = 40
	for i in 60:
		f._spread_t = 1e9
		f._tick_spread(0.0)
	var map: Array = []
	for r in f.layout.height:
		for c in f.layout.rows[r].length():
			if f.layout.at(c, r) in ["k", "K", "v", "J", "s", "t", "r", "g"]:
				map.append(Vector2i(c, r))
	var added := f.hazards.filter(func(h): return not f.layout.is_room(f.layout.cell_of(h.position).x, f.layout.cell_of(h.position).y) and not f.layout.cell_of(h.position) in map)
	var need: Array = f.chimes + [f.shrine, f.shrine2, f.boss_gate, f.exit_door] + f.chests
	var bad := []
	for h in added:
		var c := f.layout.cell_of(h.position)
		if f.layout.at(c.x, c.y) != ".":
			bad.append([c, f.layout.at(c.x, c.y)])
		for n in need:
			if is_instance_valid(n) and n.position.distance_to(h.position) < 3.5:
				bad.append([c, n.get_script().get_global_name()])
	_ok(bad.is_empty(), "%d hazards more than the map's %d, all on plain passages: %s" % [added.size(), map.size(), bad])
	var rope: Array = f.get("run_hazards") if f.get("run_hazards") != null else []
	_ok(rope.all(func(h): return h.rest_mult == 1.0), "a timed run's own hazards keep their pace")
	if f.distortion.has(&"quick_hazards"):
		var rest: Array = f.hazards.filter(func(h): return is_instance_valid(h) and not h in rope)
		_ok(not rest.is_empty() and rest.all(func(h): return h.rest_mult < 1.0), "and every other rests less")


## A fall below: back to its shrine, on the same terms, with nothing armed again.
func _fall(f: UnderFloor) -> void:
	p.global_position = f.layout.room_center("H") + Vector3(0, 0.1, 0)
	await _frames(30)
	p.hp = 0.0
	p.died.emit(p)
	for i in 400:
		await physics_frame
	_ok(arena.dungeon == f and not p.is_dead() and p.global_position.distance_to(f.checkpoint_position()) < 4.0 and arena.distortion == null and arena.overload_armed.is_empty(),
		"a fall leads to the floor's shrine, the run as it was")
	arena._on_gate_requested(p)
	arena.autosave()
	var back := SaveService.load_progress(SAVE)
	_ok(back != null and back.gate_return.is_empty(), "nothing of the floor in the save: a quit below ends the run, as on a plain one")


func _written(id: StringName, before: Array, d: Distortion) -> bool:
	var pr: PlayerProgress = arena.progress
	return int(pr.kills.get(Distortion.feat_key(id), 0)) == before[0] + 1 and int(pr.kills.get(Distortion.best_key(id), 0)) == maxi(before[1], d.value())


func _overload(def: RegionDef) -> void:
	print("-- Overload ", N)
	var pr: PlayerProgress = arena.progress
	arena.overload_armed = {"id": def.records_id, "level": N}
	var f := await _down(def)
	_ok(f.overload == N and f.mode == Enums.Mode.NIGHTMARE and f.run.overload == N and arena.overload_armed.is_empty(), "Overload %d below too, on Nightmare" % N)
	_ok(OverloadLadder.best(pr, def.records_id) == N and OverloadLadder.best(pr, def.lower.records_id) == 0, "the dungeon above is written, the floor not yet")
	await _fall(f)
	var b := await _fell(f)
	_ok(b != null and b.overload == N and b.twist == &"", "%s on the level" % (b.kind if b else "none"))
	var mythics := func(): return pr.inventory.gear.filter(func(g): return g.rarity == Enums.Rarity.MYTHIC).size()
	var had: int = mythics.call()
	await _finish(f)
	_ok(OverloadLadder.best(pr, def.lower.records_id) == N and mythics.call() - had >= Tuning.OVERLOAD_CACHES.size(), "the floor's own best and its three caches")
	_ok(OverloadLadder.dungeons(pr).all(func(x): return x.id != def.lower.records_id), "the Mode Stone lists only the dungeon above: the stair is the way")
	_ok(pr.overload_open and OverloadLadder.top_pick(pr) == N + Tuning.OVERLOAD_REACH, "the ladder climbs as it did (open %s, best %d, pick %d)" % [pr.overload_open, OverloadLadder.best_any(pr), OverloadLadder.top_pick(pr)])
