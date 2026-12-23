extends TestCase
## Step 400: Overload N (GDD 10). The level multiplies every enemy of its dungeon exactly once, summons and rebooted
## robots included, and pays by the enemy, never by the scene; it opens from the Sovereign on Nightmare and is saved.

const N := 10


func _enemy(kind: String, n: int) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.overload = n
	e.setup(kind, 70, Enums.Variant.NORMAL, 7, Enums.Mode.NIGHTMARE)
	return e


func _root() -> Node3D:
	var r := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(r)
	return r


## A dungeon on level `n` that never builds itself.
class BareDungeon extends DungeonBase:
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)


func _ratio(a: Enemy, b: Enemy, what: String) -> void:
	near(a.max_hp / b.max_hp, pow(1.18, N), 0.01, what + ": HP once")
	near(a.dmg_mult / b.dmg_mult, pow(1.10, N), 0.001, what + ": damage once")


func test_every_kind_scales_once() -> void:
	for k in ["Gristlehop", "Sentry", "Spout Pup", "Leechling", "Spire Leviathan", "Gloam Matriarch", "Specimen Zero",
			"Solarch", "Lunarch", "Astrarch", "Zenith Sovereign"]:
		var a := _enemy(k, N)
		var b := _enemy(k, 0)
		_ratio(a, b, k)
		near(a.summon_dmg(), b.summon_dmg(), 0.001, k + ": its summons don't take the level twice")
		a.free()
		b.free()


func test_a_rebooted_robot_and_a_call_for_help_keep_the_level() -> void:
	var root := _root()
	var a := _enemy("Sentry", N)
	root.add_child(a)
	var plain := _enemy("Sentry", 0)
	var up := RobotWreck.leave(a).reboot()
	_ratio(up, plain, "rebooted")
	eq(up.overload, N)
	var boss := _enemy("Gristlehop", N)
	boss.variant = Enums.Variant.SUPER_ELITE
	root.add_child(boss)
	var adds: Array = []
	boss.summoned.connect(func(e): adds.append(e))
	boss.hp = 1.0
	boss._check_summon()
	check(adds.size() > 0, "it called for help")
	var g := _enemy("Gristlehop", 0)
	for e in adds:
		_ratio(e, g, "called in")
	g.free()
	plain.free()
	root.free()


func test_what_stands_in_the_dungeon_is_on_its_level() -> void:
	var root := _root()
	var d := BareDungeon.new()
	d.overload = N
	root.add_child(d)
	var inner := Node3D.new()
	d.add_child(inner)
	eq(OverloadLadder.of(inner), N, "inside")
	eq(OverloadLadder.of(root), 0, "outside")
	var h := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO, Vector2(5, 5), 0.0, Enums.Mode.NIGHTMARE)
	inner.add_child(h)
	eq(h.overload, N, "a hazard made without the level finds it")
	var out := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO, Vector2(5, 5), 0.0, Enums.Mode.NIGHTMARE)
	root.add_child(out)
	eq(out.overload, 0, "a field's stays plain")
	var room := AmbushRoom.new()
	room.mode = Enums.Mode.NIGHTMARE
	room.build_geometry = false
	d.add_child(room)
	var e := room._materialize("Gristlehop", 70, Enums.Variant.NORMAL, Vector3.ZERO)
	eq(e.overload, N, "a room's spawn")
	root.free()


func test_hazards_stop_short_of_one_shots() -> void:
	near(FloorHazard.share_mult(Enums.Mode.NIGHTMARE, 3), 1.75 * pow(1.1, 3), 0.001, "follows the damage early")
	near(FloorHazard.share_mult(Enums.Mode.NIGHTMARE, 500), 1.75 * Tuning.OVERLOAD_HAZARD_CAP, 0.001, "then stops")
	check(StarHazard.STAR_SHARE * FloorHazard.share_mult(Enums.Mode.NIGHTMARE, 500) < 0.6, "the biggest hit leaves you standing")


func test_omega_stays_rare() -> void:
	var r := rng(5)
	var omega := 0
	for i in 8000:
		if LootRoller.grade_for(r, 115, Enums.Mode.NIGHTMARE, N) == Enums.Grade.OMEGA:
			omega += 1
	near(omega / 8000.0, Tuning.OMEGA_CHANCE + Tuning.OVERLOAD_OMEGA_PER * N, 0.015, "Omega share at N 10")
	near(Difficulty.overload_omega_chance(1000), Tuning.OVERLOAD_OMEGA_CAP, 0.0001, "capped")


func test_the_sovereign_on_nightmare_opens_it() -> void:
	var p := PlayerProgress.new()
	check(not p.unlock_overload(Enums.Mode.NIGHTMARE), "Nightmare still shut")
	for m in 3:
		p.unlock_after_master(m as Enums.Mode)
	check(not p.unlock_overload(Enums.Mode.VERY_HARD), "Very Hard opens only Nightmare")
	check(p.unlock_overload(Enums.Mode.NIGHTMARE) and p.overload_open, "opened")
	check(not p.unlock_overload(Enums.Mode.NIGHTMARE), "once")


func test_saves() -> void:
	var p := PlayerProgress.new()
	p.record_clear(SkyreachField.CITADEL_ID, 600.0, Enums.Mode.NIGHTMARE)
	var d := SaveService.to_dict(p)
	eq(d.overload_open, false, "always written")
	check(not SaveService.from_dict(d).overload_open, "a written false is trusted")
	d.erase("overload_open")
	check(SaveService.from_dict(d).overload_open, "an older save with the citadel cleared on Nightmare has it")
	d["dungeon_records"] = {}
	check(not SaveService.from_dict(d).overload_open, "one without does not")
	p.overload_open = true
	OverloadLadder.record_clear(p, DrownedSpire.ID, 7)
	var q := SaveService.from_dict(SaveService.to_dict(p))
	check(q.overload_open, "kept")
	eq(OverloadLadder.best(q, DrownedSpire.ID), 7, "so is the best level")


func test_the_ladder() -> void:
	var p := PlayerProgress.new()
	eq(OverloadLadder.top_pick(p), Tuning.OVERLOAD_REACH, "the first rungs")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 4), [] as Array[int])
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 7), [5] as Array[int], "the first cache")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 7), [] as Array[int], "paid once")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 3), [] as Array[int])
	eq(OverloadLadder.best(p, DrownedSpire.ID), 7, "a lower clear changes nothing")
	eq(OverloadLadder.top_pick(p), 7 + Tuning.OVERLOAD_REACH)
	p.record_clear(DrownedSpire.ID, 600.0, Enums.Mode.NORMAL)
	p.record_clear(SkyreachField.DAWN_ID, 600.0, Enums.Mode.NORMAL)
	eq(OverloadLadder.dungeons(p).map(func(e): return e.id), [DrownedSpire.ID, SkyreachField.DAWN_ID], "cleared ones, sanctums too")


## Step 458: the caches came down from 25, 50 and 100, so an older save can be past some it was never paid for.
func test_an_older_save_is_paid_the_caches_it_passed() -> void:
	var p := PlayerProgress.new()
	p.kills[OverloadLadder.best_key(DrownedSpire.ID)] = 11
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 11), [] as Array[int], "not a new best")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 12), [5, 10] as Array[int], "the next new best pays both")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 16), [15] as Array[int], "then only what is new")
	eq(OverloadLadder.record_clear(p, DrownedSpire.ID, 60), [] as Array[int], "and that was the last")


func test_a_parked_run_remembers_its_level() -> void:
	var run := DungeonRun.new(DrownedSpire.ID, Enums.Mode.NIGHTMARE)
	run.overload = N
	var d := GateReturn.make(&"saltmere_flats", Vector3.ZERO, run)
	eq(int(d.run.overload), N)
	eq(d.run.dungeon, String(DrownedSpire.ID))
