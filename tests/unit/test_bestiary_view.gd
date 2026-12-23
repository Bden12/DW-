extends TestCase
## Step 462 (GDD 21 G2, PLAN-bestiary row B2): the bestiary's model viewer.


func _view(kind: String) -> BestiaryView:
	var v := BestiaryView.new(kind)
	own(v)
	return v


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _done(m: MenuScreen) -> void:
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func test_every_kind_has_a_model_and_an_attack_that_exists() -> void:
	for kind in CompendiumPages.all_kinds():
		if kind != "Spout Pup":
			check(ModelLibrary.has_recipe(ModelLibrary.id_for(kind)), "%s has a model" % kind)
			for a in BestiaryView.attack_clip(kind):
				check(not CreatureModel.keys_of(a[0]).is_empty(), "%s: %s is a move" % [kind, a[0]])
		var v := _view(kind)
		check(v._bounds.size.y > 0.2 and v._bounds.size.y < 40.0, "%s has a size (%s)" % [kind, v._bounds.size])
		check(v.distance() > v._radius(), "%s: the camera stands outside it" % kind)


func test_moves_go_round_and_the_attack_repeats() -> void:
	var v := _view("Gristlehop")
	eq(v.poses, ["Idle", "Walk", "Attack"], "three things to show")
	v.show_pose(1)
	check(v._mover.velocity.length() > 1.0, "walking on the spot")
	v.show_pose(2)
	eq(v._mover.velocity, Vector3.ZERO, "stands to attack")
	var seen := []
	for i in 200:
		v._advance(0.05)
		if v._step >= 0 and (seen.is_empty() or seen[-1] != v._step):
			seen.append(v._step)
	check(seen.size() >= 4 and seen.slice(0, 4) == [0, 1, 0, 1], "wind-up, blow, and again: %s" % [seen])
	v.show_pose(3)
	eq(v.pose, 0, "past the last comes the first")
	eq(BestiaryView.poses_of("Sentry"), ["Idle", "Attack"], "a turret doesn't walk")


func test_turn_and_zoom() -> void:
	var v := _view("Gristlehop")
	var far := v.distance()
	for i in 40:
		v.zoom_by(0.9)
	near(v.zoom, BestiaryView.ZOOM_IN, 0.001, "zoom stops")
	check(v.distance() < far, "closer")
	var at := v.yaw
	v.turn(0.5)
	check(v._taken and not is_equal_approx(v.yaw, at), "turned, and it stops turning by itself")


func test_the_page_opens_it_once_met_and_bosses_once_beaten() -> void:
	var p := Compendium.sample_progress()
	Records.mark_met(p, "Gristlehop")
	Records.mark_met(p, "Spire Leviathan")
	var m := _menu()
	var c := Compendium.context(p)
	c["menu"] = m
	var row := func(kind: String) -> Dictionary: return CompendiumPages.enemy_entries(c).filter(func(e): return e.text == kind)[0]
	check(not row.call("Spire Leviathan").has("action"), "a boss you haven't beaten stays hidden")
	check(row.call("Spire Leviathan").desc.contains("once you have beaten it"), "and the page says when it opens")
	p.add_kill(Goals.kill_key("Spire Leviathan"))
	check(row.call("Spire Leviathan").has("action"), "beaten: it opens")
	m.open("Enemies", func(): return CompendiumPages.enemy_entries(c), "", true)
	row.call("Gristlehop").action.call()
	check(m._view is BestiaryView, "the viewer is up")
	check(m._entries[0].desc.contains("Defeated"), "with the lore beside it")
	m.back()
	check(m._view == null and m.visible, "back to the list")
	_done(m)
