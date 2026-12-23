extends SceneTree
## Step 161 (Builds B13): the Distortion Engine end to end in the real scene, headless. Arms a roll
## from camp, travels to Saltmere, checks the Spire was built Distorted while the field kept story
## mode, walks in (curses on), walks out (curses off), and builds the Engine's menu pages.
## Run: $GODOT --headless --path . --script res://tools/distort_check.gd

const SAVE := "user://distort_check.json"
var arena
var fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	SaveService.erase(SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await _frames(5)
	var p: PlayerController = arena.player
	_ok(arena.distortable().is_empty(), "nothing to distort before a clear")
	arena.progress.record_clear(DrownedSpire.ID, 600.0, Enums.Mode.NORMAL)
	arena.progress.unlock_after_master(Enums.Mode.NORMAL)   # step 341: a mode opens from the Sovereign, not from this clear
	var list: Array = arena.distortable()
	_ok(list.size() == 1 and list[0].id == DrownedSpire.ID, "the cleared Spire is offered")
	# The menu's three pages build (dungeon, mode, roll).
	var st := {"dungeon": &"", "mode": -1, "roll": null}
	_ok(GameMenus._distort_page(arena.menu, p, arena, st).size() >= 2, "dungeon page")
	st.dungeon = DrownedSpire.ID
	var modes: Array = GameMenus._distort_page(arena.menu, p, arena, st)
	_ok(modes.size() == 5 and not modes[0].get("disabled", false) and modes[1].get("disabled", false),
		"mode page: Hard open, Very Hard locked, Back, Leave")
	st.roll = Distortion.roll(arena.rng, DrownedSpire.ID, Enums.Mode.HARD)
	_ok(GameMenus._distort_page(arena.menu, p, arena, st).size() >= 7, "roll page lists value, mods, curse, actions")
	var d := Distortion.new()
	d.dungeon_id = DrownedSpire.ID
	d.mode = Enums.Mode.HARD
	d.mods.append_array([&"shielded", &"boss_super", &"quick_hazards"])
	d.curses.append(&"frail_mending")
	arena.arm_distortion(d)
	_ok(arena.travel_to_region(p, SaltmereFlats.ID), "travel to Saltmere")
	await _frames(3)
	_ok(arena.dungeon.distortion == d, "the Spire was built Distorted")
	_ok(arena.dungeon.mode == Enums.Mode.HARD and arena.mode == Enums.Mode.NORMAL, "the Spire on Hard, story mode still Normal")
	_ok(arena.field.mode == Enums.Mode.NORMAL, "the field keeps story mode")
	_ok(arena.distortion == null, "the armed roll is used up")
	await _frames(3)
	_ok(p.distortion == null, "no curses in the field")
	arena.enter_dungeon(p)
	await _frames(3)
	_ok(p.distortion == d, "curses on inside the dungeon")
	arena.dungeon.run.start()
	_ok(arena._timer_text().contains("Distortion"), "the run panel names it")
	arena.leave_dungeon(p)
	await _frames(3)
	_ok(p.distortion == null, "curses off once out")
	arena._distorted_clear(d)
	_ok(int(arena.progress.kills.get(Distortion.feat_key(DrownedSpire.ID), 0)) == 1, "a clear records the feat")
	_ok(int(arena.progress.kills.get(Distortion.best_key(DrownedSpire.ID), 0)) == d.value(), "and the best value")
	# B13b (step 166): Lanternlight, the lingering Weaken and the new dungeon hooks in the real scene.
	var d2 := Distortion.new()
	d2.dungeon_id = DrownedSpire.ID
	d2.mode = Enums.Mode.HARD
	d2.mods.append_array([&"darkness", &"hazard_mix", &"roaming_rampager", &"boss_phase2"])
	d2.curses.append(&"lasting_weaken")
	arena.arm_distortion(d2)
	arena.build_dungeon()   # the next build of the dungeon takes the armed roll
	await _frames(3)
	_ok(arena.dungeon.distortion == d2, "the second roll was taken")
	arena.enter_dungeon(p)
	await _frames(60)
	_ok(is_instance_valid(arena._lantern) and arena._lantern.visible, "the lantern is lit inside the dark dungeon")
	_ok(arena._env.ambient_light_energy < WorldLook.DUNGEON_LOOK[2], "the dungeon's light is dimmed")
	_ok(is_equal_approx(p.statuses.weaken_residue, Tuning.DISTORT_WEAKEN_RESIDUE), "the Weaken trace is on you")
	_ok(arena.dungeon.hazards.size() > 0 and arena.dungeon.get_children().any(func(c): return c is Enemy and c.rampager), "the Rampager roams")
	arena.leave_dungeon(p)
	await _frames(90)
	_ok(not arena._lantern.visible, "the lantern goes out once you leave")
	_ok(is_equal_approx(p.statuses.weaken_residue, 1.0), "the Weaken trace lifts")
	# Boss twists reach a real boss's first frame (Roused boss: both bosses start in phase 2).
	for k in ["Spire Leviathan", "Gloam Matriarch"]:
		var b := SliceContent.make_enemy(k)
		b.setup(k, 10, Enums.Variant.NORMAL, 1, Enums.Mode.HARD)
		d2.empower(b)   # no twist yet: phase 1
		b.twist = &"phase2"
		arena.add_child(b)
		b.global_position = Vector3(400, 0, 400)
		await _frames(4)
		_ok(b.phase == 2, "%s starts in phase 2 with Roused boss" % k)
		b.queue_free()
	print("distort_check: %d failure(s)" % fails)
	SaveService.erase(SAVE)
	quit(1 if fails > 0 else 0)
