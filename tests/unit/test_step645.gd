extends TestCase
## Step 645 (playtest 6 item F): sludge only slows feet that are in it, never somebody in a jump.

const DT := 1.0 / 60.0


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _pool(kind: FloorHazard.Kind) -> FloorHazard:
	var h := FloorHazard.make(kind, Vector3.ZERO, Vector2(5, 5))
	h.advance(0.0, [])
	return h


func test_the_sludge_slows_feet_and_never_a_jumper() -> void:
	for kind in [FloorHazard.Kind.MIRE, FloorHazard.Kind.TOXIC, FloorHazard.Kind.SAND]:
		var pc := _player()
		var h := _pool(kind)
		h.advance(DT, [pc])
		check(pc.terrain_mult < 1.0, "%d: standing in it slows you" % kind)
		pc._launch = 6.0
		pc._update_jump(DT)
		check(pc.in_jump(), "%d: up in the air" % kind)
		eq(pc.terrain_mult, 1.0, "%d: the slow does not follow you off the floor" % kind)
		h.advance(DT, [pc])
		eq(pc.terrain_mult, 1.0, "%d: nor is it put back while you are over the pool" % kind)
		pc._airborne = false
		h.advance(DT, [pc])
		check(pc.terrain_mult < 1.0, "%d: landing in it slows you again" % kind)
		h.free()
		pc.free()


## A latched creature or a fence still drags at you in the air: only the floor lets go.
func test_other_slows_still_reach_a_jumper() -> void:
	var pc := _player()
	pc._launch = 6.0
	pc._update_jump(DT)
	pc.apply_terrain(0.5)
	eq(pc.terrain_mult, 0.5)
	pc.free()


## Headless the warm-up sleeps; its pieces still build, and none is left where a fighting bot or the room would take it for real.
func test_the_leviathans_warm_up_leaves_nothing_live() -> void:
	for w in [LeviathanWarmup.new(), GloamWarmup.new()]:   # both share BossWarmup
		tree.root.add_child(w)
		w._fill()
		check(w.steps.size() >= 8, "it has its pieces")
		for s in w.steps:
			(s as Callable).call()
		if w is LeviathanWarmup:
			for g in [&"telegraphs", &"hazards", &"water_tornado", &"enemies"]:
				for n in tree.get_nodes_in_group(g):
					check(not w.is_ancestor_of(n), "nothing of it in %s" % g)
		w.free()
