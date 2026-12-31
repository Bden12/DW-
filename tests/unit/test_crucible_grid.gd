extends TestCase
## Step 678 (playtest 6 row T): the Trial of the Grid. Every deal can be walked with no fuse lost at two speeds in every mode, a
## mistake costs one fuse and no health, and losing, retrying, the grade, the chest and a saved run work.

const DT := 1.0 / 60.0
const MODES := [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _trial(m: Enums.Mode = Enums.Mode.NORMAL, dice: int = 1) -> GridTrial:
	var g := GridTrial.new()
	g.mode = m
	TestCase.tree.root.add_child(g)
	g.set_physics_process(false)
	g.rng.seed = dice
	return g


## Walks `pc` by the trial's guide, a reaction late after every change of tiles, and jumps the bars with the real arc.
func _walk(g: GridTrial, pc: PlayerController, speed: float) -> Dictionary:
	pc.position = g.plate_at
	g.start(pc)
	var t := 0.0
	var y := 0.0
	var vy := 0.0
	var seen := 0.0
	var was := -1
	var jumps := 0
	var had := 3
	var lost_at := ""
	while g.state == CrucibleTrial.State.RUNNING and t < 120.0:
		if g.beat != was:
			was = g.beat
			seen = 0.0
		if g.phase == &"show":
			seen += DT
		var at := Vector3(pc.position.x, 0, pc.position.z)
		var goes := g.phase == &"rest" or seen >= 0.35
		var vel := (at.move_toward(g.guide(at), speed * DT) - at) / DT if goes else Vector3.ZERO
		if y <= 0.0 and vy <= 0.0 and g.jump_now(at, vel):
			vy = Tuning.JUMP_SPEED
			jumps += 1
		if vy != 0.0 or y > 0.0:
			vy -= MoveFeel.gravity(PlayerController.GRAVITY, vy, true) * DT
			y = maxf(y + vy * DT, 0.0)
			if y <= 0.0:
				vy = 0.0
		at += vel * DT
		pc.position = Vector3(at.x, y, at.z)
		g.advance(DT, [pc])
		if g.fuses < had:
			had = g.fuses
			lost_at += " beat %d %s at %s%s" % [g.beat, g.phase, pc.position, " (bar)" if g.bar.active else ""]
		t += DT
	return {"jumps": jumps, "lost": lost_at}


func test_every_deal_walks_clean_at_two_speeds_in_every_mode() -> void:
	var pc := _player()
	var jumps := 0
	for m in MODES:
		var bad: Array = []
		for dice in 8:
			for speed in [6.0, GridTrial.WALK]:
				var g := _trial(m, dice + 1)
				var w := _walk(g, pc, speed)
				jumps += w.jumps
				if g.finishes != 1 or g.fuses != 3:
					bad.append("seed %d at %.1f: finished %d, fuses %d,%s" % [dice + 1, speed, g.finishes, g.fuses, w.lost])
				elif dice == 0:
					check(g.elapsed > 30.0 and g.elapsed < 75.0, "mode %d: about a minute (%.0f s)" % [m, g.elapsed])
				g.free()
		check(bad.is_empty(), "mode %d: %s" % [m, bad])
	check(jumps > 60, "bars were jumped on the way (%d)" % jumps)
	pc.free()


func test_every_pattern_is_dealt_within_a_walkers_reach() -> void:
	for m in MODES:
		var g := _trial(m)
		var seen := {}
		var worst := 0.0
		for dice in 60:
			g.rng.seed = dice + 100
			var last: Array = []
			for b in g.deal():
				check(not b.lit.is_empty() and b.lit.size() <= 35, "a beat lights some tiles")
				if not last.is_empty() and b.round == last[1] and not GridTrial.APRON in b.lit:
					worst = maxf(worst, GridTrial.reach(last[0], b.lit) - GridTrial.stride(b.show))
				last = [b.lit, b.round]
				if b.round < 3:
					seen[str(b.lit)] = true
		check(worst <= 0.001, "mode %d: every next tile is in reach (%.2f m over)" % [m, worst])
		check(seen.size() >= 16, "mode %d: tries differ (%d patterns seen)" % [m, seen.size()])
		g.free()


func test_a_mistake_costs_one_fuse_and_no_health() -> void:
	var g := _trial()
	var pc := _player()
	pc.position = g.plate_at
	g.start(pc)
	var hp := pc.hp
	pc.position = Vector3(16.0, 0, 8.0)   # off the grid: its rim is live
	while g.fuses == 3 and g.elapsed < 10.0:
		g.advance(DT, [pc])
	eq(g.fuses, 2, "the floor fired and took one fuse")
	eq(pc.hp, hp, "but no health")
	pc.position = Vector3(16.0, 1.2, 8.0)
	while g.state == CrucibleTrial.State.RUNNING and g.elapsed < 20.0:
		g.advance(DT, [pc])
	eq(g.losses, 1, "a jump doesn't save you, and the third fuse ends the try")
	check(pc.position.distance_to(g.back_at) < 0.2, "set down beside the plate")
	check(g.chest.sealed and not g.bar.active, "the chest stays sealed and the bar sleeps")
	pc.position = g.plate_at
	for i in 40:
		g.advance(DT, [pc])
	check(g.state == CrucibleTrial.State.RUNNING and g.fuses == 3, "the plate starts a fresh try")
	pc.free()
	g.free()


func test_a_bar_that_is_not_jumped_costs_a_fuse() -> void:
	var g := _trial()
	var pc := _player()
	g.start(pc)
	pc.position = Vector3(GridTrial.FIELD_AT.x, 0, 0)
	g._send_bar()
	for i in 240:
		g.bar.advance(DT, [pc])
	eq(g.fuses, 2, "one pass, one fuse")
	pc.free()
	g.free()


func test_the_grade_makes_the_chest_and_pays_the_difference() -> void:
	var g := _trial()
	var pc := _player()
	g.start(pc)
	g.fuses = 1
	g._short_out()
	eq(g.last_grade, 1)
	check(not g.chest.sealed and g.chest.loot_table == "chest", "Bronze opens a plain chest")
	eq(g.take_pay(), CrucibleTrial.PAY[1])
	g.start(pc)
	g._short_out()
	eq(g.last_grade, 3)
	eq(g.chest.loot_table, "hidden_chest", "Gold makes it the rich one")
	eq(g.take_pay(), CrucibleTrial.PAY[3] - CrucibleTrial.PAY[1], "and pays the difference")
	g.start(pc)
	pc.position = Vector3(0, 0, -14)
	g.advance(DT, [pc])
	check(g.state == CrucibleTrial.State.DONE and g.timer_text() == "", "walking out stops it")
	check(not g.chest.sealed, "and the chest stays open to you")
	pc.free()
	g.free()


func test_nothing_shows_over_the_roof() -> void:
	for t in [GridTrial.new(), SwarmTrial.new()]:
		TestCase.tree.root.add_child(t)
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			var top: float = (mi.global_transform * mi.get_aabb()).end.y
			check(top <= 2.5, "%s: %s reaches %.2f m" % [t.title, mi.get_path(), top])
		t.free()
