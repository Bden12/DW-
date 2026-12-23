extends TestCase
## Step 309: the Frontier Camp made a place: the spring under the deck, planting, drones, people
## passing through, and what the camp gains as you progress.


func _camp() -> FrontierCamp:
	var camp := FrontierCamp.new()
	camp._ready()
	for f in camp.folk:
		f._ready()
	return camp


func _cleared(mode: int) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.record_clear(DrownedSpire.ID, 600.0, mode)
	return p


func test_people_stand_in_pairs_with_room_round_them() -> void:
	var camp := _camp()
	eq(camp.folk.size(), FrontierCamp.FOLK.size(), "everyone is in camp")
	for f in camp.folk:
		check(f.person != null, "%s has a body" % f.display_name)
		if f.display_name != "Pell":   # step 469: Pell stands alone, waiting for you
			check(f.partner != null and f.partner.partner == f and f.partner.leads != f.leads, "%s talks with one other" % f.display_name)
			var d := f.position.distance_to(f.partner.position)
			check(d > 0.9 and d < 2.5, "%s stands beside their companion (%.1f m)" % [f.display_name, d])
		# You must always be able to reach a stall without someone's prompt in the way.
		for v in camp.vendors:
			check(f.position.distance_to(v.position) > 4.0, "%s is clear of %s" % [f.display_name, v.vendor_id])
		check(f.position.distance_to(camp.portal.position) > camp.portal.talk_range + f.talk_range, "%s is clear of the portal" % f.display_name)
	camp.free()


func test_what_they_say_follows_your_progress() -> void:
	var camp := _camp()
	var said := []
	camp.folk_spoke.connect(func(t): said.append(t))
	var f: CampFolk = camp.folk[0]
	f.interact(null)
	camp.apply_progress(_cleared(Enums.Mode.NORMAL))
	f.interact(null)
	eq(said.size(), 2, "the camp passes on what is said")
	check(said[0].begins_with(f.display_name) and said[0] != said[1], "new words after the Spire")
	for who in FrontierCamp.FOLK:
		eq(who[4].size(), 3, "%s has words for every stage" % who[1])
	camp.free()


func test_the_camp_gains_things() -> void:
	var camp := _camp()
	var flag: Node3D = camp.hook("spire_banner").get_child(0)
	var trophy: Node3D = camp.hook("trophy").get_node("Trophy")
	var lights: Node3D = camp.hook("growth_lights").get_child(0)
	check(not flag.visible and not trophy.visible and not lights.visible, "nothing yet in a new game")
	camp.apply_progress(_cleared(Enums.Mode.NORMAL))
	check(flag.visible and trophy.visible and not lights.visible, "the Spire's banner and trophy")
	camp.apply_progress(_cleared(Enums.Mode.HARD))
	check(lights.visible, "lights on the plaza after Hard")
	camp.free()


func test_drones_stay_over_the_camp_and_over_heads() -> void:
	var d := CampDrones.new()
	d._ready()
	var inside := Rect2(-28, -20, 56, 40)
	var moved := 0.0
	for i in 400:
		var before: Vector3 = d.get_child(0).position
		d._fly(0.1)
		moved += before.distance_to(d.get_child(0).position)
		for n in d.get_children():
			check(inside.has_point(Vector2(n.position.x, n.position.z)), "a drone stays inside the walls")
			check(n.position.y > 2.6, "a drone stays above your head")
	check(moved > 20.0, "the drones make their rounds (%.0f m)" % moved)
	d.free()
