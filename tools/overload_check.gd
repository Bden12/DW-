extends SceneTree
## Step 400: Overload end to end in the real scene, headless: the menu, arming, the built dungeon, what a kill pays,
## a clear, its caches, and a parked run after a quit.
## Run: $GODOT --headless --path . --script res://tools/overload_check.gd

const SAVE := "user://overload_check.json"
const N := 5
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


## The gold `e`'s death drops.
func _gold_for(e: Enemy) -> int:
	var before: Array = arena.get_children()
	arena._on_enemy_died(e)
	var gold := 0
	for c in arena.get_children():
		if c is Pickup and not c in before and c.kind == Pickup.Kind.GOLD:
			gold += c.amount
	return gold


func _run() -> void:
	await _frames(5)
	var p: PlayerController = arena.player
	var pr: PlayerProgress = arena.progress
	_ok(not arena.arm_overload(DrownedSpire.ID, 1), "shut on a new game")
	pr.record_clear(DrownedSpire.ID, 600.0, Enums.Mode.NORMAL)
	for m in 3:
		pr.unlock_after_master(m)
	var row: Dictionary = GameMenus._modes_page(arena.menu, p, arena).filter(func(r): return r.text == "Overload")[0]
	_ok(row.disabled, "the Mode Stone shows it locked")
	pr.unlock_overload(Enums.Mode.NIGHTMARE)
	GameMenus.open_modes(arena.menu, p, arena)
	GameMenus._modes_page(arena.menu, p, arena).filter(func(r): return r.text == "Overload")[0].action.call()
	var st := {"dungeon": &"", "name": "", "level": 1}
	var pick: Array = GameMenus._overload_page(arena.menu, p, arena, st)
	_ok(pick.size() == 2, "the cleared Spire and Back")
	pick[0].action.call()
	_ok(st.dungeon == DrownedSpire.ID and st.level == 1, "it starts at level 1")
	GameMenus._overload_page(arena.menu, p, arena, st)[2].action.call()
	_ok(st.level == Tuning.OVERLOAD_REACH, "raised by 5, no further than the reach")
	_ok(not arena.arm_overload(DrownedSpire.ID, Tuning.OVERLOAD_REACH + 1), "no skipping ahead")
	GameMenus._overload_page(arena.menu, p, arena, st)[0].action.call()
	_ok(arena.overload_armed.get("level", 0) == N and not arena.menu.is_open(), "armed, and the menu closed")
	_ok(arena.travel_to_region(p, SaltmereFlats.ID), "travel to Saltmere")
	await _frames(5)
	var d: DungeonBase = arena.dungeon
	_ok(d.overload == N and d.mode == Enums.Mode.NIGHTMARE and d.run.overload == N, "the Spire is Overload 5 on Nightmare")
	_ok(arena.mode == Enums.Mode.NORMAL and arena.field.mode == Enums.Mode.NORMAL, "story mode and the field stay Normal")
	_ok(arena.overload_armed.is_empty(), "used up")
	_ok(not d.hazards.is_empty() and d.hazards.all(func(h): return h.overload == N), "every hazard is on the level")
	var inside: Array = d.find_children("*", "", true, false).filter(func(c): return c is Enemy)
	_ok(not inside.is_empty() and inside.all(func(e): return e.overload == N), "%d dungeon enemies are too" % inside.size())
	var outside: Array = arena.field.find_children("*", "", true, false).filter(func(c): return c is Enemy)
	_ok(not outside.is_empty() and outside.all(func(e): return e.overload == 0), "%d field enemies are not" % outside.size())
	var pays := []
	for n in [0, N]:
		var e := SliceContent.make_enemy("Gristlehop")
		e.overload = n
		e.setup("Gristlehop", 60, Enums.Variant.NORMAL, 3, Enums.Mode.NIGHTMARE)
		arena.add_child(e)
		pays.append(_gold_for(e))
		e.queue_free()
	_ok(pays[0] > 0 and absf(float(pays[1]) / pays[0] - Difficulty.overload_shard_mult(N)) < 0.05, "gold by the enemy's own level: %s" % [pays])
	arena.enter_dungeon(p)
	await _frames(3)
	d.run.start()
	_ok(arena._timer_text().contains("Overload 5"), "the run panel names it")
	# A quit with the run parked: rebuilt on its level.
	var parked: Dictionary = JSON.parse_string(JSON.stringify(GateReturn.make(arena.region, p.global_position, d.run)))
	arena.go_to_hub(p)
	await _frames(5)
	pr.gate_return = parked
	arena._return_through_gate(p)
	await _frames(5)
	_ok(is_instance_valid(arena.dungeon) and arena.dungeon.overload == N, "a rebuilt run keeps its level")
	# Clears.
	arena._overload_clear(DrownedSpire.ID, N)
	_ok(OverloadLadder.best(pr, DrownedSpire.ID) == N, "the best level is kept")
	var had := pr.inventory.gear.size()
	arena._overload_clear(DrownedSpire.ID, 50)
	var got: Array = pr.inventory.gear.slice(had)
	_ok(got.size() == 2 and got.all(func(g): return g.rarity == Enums.Rarity.MYTHIC), "levels 10 and 15 pay a Mythic each")
	print("overload_check: %d failure(s)" % fails)
	SaveService.erase(SAVE)
	quit(1 if fails > 0 else 0)
