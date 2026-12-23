extends SceneTree
## Step 452 (PLAN-knellborn row K5): a Distorted and an Overload run taken down the stair, in the real scene, headless: arming, the upper hall, the
## stair, the floor below on the same terms, its boss, what is written, and a plain run after it. Enemies are felled by script: the plumbing, not the fight.
## Run: $GODOT --headless --fixed-fps 60 --path . --script res://tools/under_modes.gd -- region=saltmere|gloamfen|aetherworks|skyreach

const N := 27   # past the first cache level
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
	pr.unlock_overload(Enums.Mode.NIGHTMARE)
	_ok(arena.travel_to_region(p, def.id), "travel to %s" % key)
	await _frames(3)
	if Distortion.DUNGEONS.has(def.records_id):   # region 4 has no Distorted dungeon
		for mods in [[&"hastened", &"darkness", &"boss_borrow", &"hazard_spread", &"boss_guard"], [&"event_every_spot", &"boss_phase2", &"hazard_mix", &"roaming_rampager"]]:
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
	var f := await _down(def)
	var up_best := int(pr.kills.get(Distortion.best_key(def.records_id), 0))
	_ok(up_best == d.value(), "the dungeon above is written as a Distorted clear (%d)" % up_best)
	_ok(f.distortion != null and f.distortion.place() == f.dungeon_id and f.mode == Enums.Mode.VERY_HARD and p.distortion == f.distortion, "Distorted below too, curses on")
	_ok(arena.distortion == null and arena._timer_text().contains("Distortion"), "taken up, and on the panel")
	_ok(not f.distortion.has(&"event_every_spot"), "nothing it can't do down there")
	var clear := f.hazards.filter(func(h): return is_instance_valid(h) and f.chimes.any(func(c): return c.position.distance_to(h.position) < 2.0))
	_ok(clear.is_empty(), "no hazard on a chime (%d hazards)" % f.hazards.size())
	var b := await _fell(f)
	_ok(b != null and b.twist == d.boss_twist() and b.phase == (2 if b.twist == &"phase2" else 1) and b.mode == Enums.Mode.VERY_HARD, "%s with its twist: %s" % [b.kind if b else "none", d.boss_twist()])
	var guards := get_nodes_in_group(f.boss_room.group_name()).size() - 1
	_ok(guards == (2 if d.has(&"boss_guard") and not d.has(&"boss_super") else 0), "its guard: %d" % guards)
	await _finish(f)
	_ok(int(pr.kills.get(Distortion.best_key(def.lower.records_id), 0)) == d.value() and pr.dungeon_records.has(def.lower.records_id), "the floor's own Distorted best is written")
	_ok(arena.dungeon == null or arena.dungeon.distortion == null, "the next run is a plain one")


func _overload(def: RegionDef) -> void:
	print("-- Overload ", N)
	var pr: PlayerProgress = arena.progress
	arena.overload_armed = {"id": def.records_id, "level": N}
	var f := await _down(def)
	_ok(f.overload == N and f.mode == Enums.Mode.NIGHTMARE and f.run.overload == N and arena.overload_armed.is_empty(), "Overload %d below too, on Nightmare" % N)
	_ok(OverloadLadder.best(pr, def.records_id) == N and OverloadLadder.best(pr, def.lower.records_id) == 0, "the dungeon above is written, the floor not yet")
	var b := await _fell(f)
	_ok(b != null and b.overload == N and b.twist == &"", "%s on the level" % (b.kind if b else "none"))
	var gear := pr.inventory.gear.size()
	await _finish(f)
	_ok(OverloadLadder.best(pr, def.lower.records_id) == N and pr.inventory.gear.size() > gear, "the floor's own best and its first cache")
	_ok(OverloadLadder.dungeons(pr).all(func(x): return x.id != def.lower.records_id), "the Mode Stone lists only the dungeon above: the stair is the way")
	_ok(pr.overload_open and OverloadLadder.top_pick(pr) == N + Tuning.OVERLOAD_REACH, "the ladder climbs as it did")
