extends TestCase
## Step 417: the camp's raised north terrace, with every gate and endgame device side by side on it.


func _camp(p: PlayerProgress = null) -> FrontierCamp:
	var camp := FrontierCamp.new()
	camp.progress = p
	(Engine.get_main_loop() as SceneTree).root.add_child(camp)
	return camp


func _gates(camp: FrontierCamp) -> Array:
	return [camp.portal, camp.engine, camp.fault_gate, camp.shaft, camp.wager, camp.vendors.filter(func(v): return v.vendor_id == &"modes")[0]]


func test_the_gates_stand_together_on_the_terrace() -> void:
	var camp := _camp()
	var gates := _gates(camp)
	for g in gates:
		near(g.position.y, FrontierCamp.RISE, 0.01, "%s is up on the terrace" % g.prompt())
		check(g.position.z < FrontierCamp.ORIGIN.z - 20.0, "%s is past the edge" % g.prompt())
		check(FrontierCamp.RECT.grow(-1.8).has_point(Vector2(g.position.x, g.position.z)), "%s is inside the walls" % g.prompt())
		for o in gates:
			if o != g:
				check(o.position.distance_to(g.position) > 5.5, "%s and %s have room between them" % [g.prompt(), o.prompt()])
	for v in camp.vendors:
		if v.vendor_id != &"modes":
			near(v.position.y, 0.0, 0.01, "%s stays on the deck" % v.vendor_id)
	camp.free()


func test_you_arrive_on_the_terrace_and_the_stairs_reach_it() -> void:
	near(FrontierCamp.SPAWN.y, FrontierCamp.floor_y(FrontierCamp.SPAWN - FrontierCamp.ORIGIN) + 0.1, 0.01, "you arrive on the floor, not in it")
	for s in FrontierCamp.STAIRS:
		near(FrontierCamp.floor_y(Vector3(s[0], 0, -20.0 + FrontierCamp.STAIR_RUN)), 0.0, 0.01, "a stair starts on the deck")
		near(FrontierCamp.floor_y(Vector3(s[0], 0, -20.0)), FrontierCamp.RISE, 0.01, "and ends on the terrace")
	check(rad_to_deg(atan2(FrontierCamp.RISE, FrontierCamp.STAIR_RUN)) < 35.0, "gentle enough to walk")


func test_the_shaft_opens_once_you_have_been_down() -> void:
	var p := PlayerProgress.new()
	var camp := _camp(p)
	var went := [0]
	camp.shaft.used.connect(func(_who): went[0] += 1)
	check(not camp.shaft.needs_button(), "boarded up at first: a note, not a button")
	camp.shaft.interact(null)
	eq(went[0], 0, "and it takes you nowhere")
	p.deep_open = true
	camp.apply_progress(p)
	check(camp.shaft.needs_button(), "open once the Spire's shaft is known")
	camp.shaft.interact(null)
	eq(went[0], 1, "down you go")
	camp.free()
