extends TestCase
## Step 383 (PLAN-ui-polish U6): the HUD's goal line. What it shows, the Ledger's pin, the save and the option.

func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)   # step 454: past the First steps, which come before the hunts
	return p


func _row(rows: Array, title: String) -> Dictionary:
	for r in rows:
		if r.text == title:
			return r
	return {}


func test_the_default_is_the_first_unfinished_goal_you_can_see() -> void:
	var p := _p()
	var g := Goals.tracked(p)
	eq(g.id, Goals.all()[Goals.FIRST_STEPS.size()].id)
	eq(Goals.line_text(p, g), "Hunt: %s  0 / 10" % Goals.ENEMY_KINDS[0])
	p.add_kill(Goals.kill_key(Goals.ENEMY_KINDS[0]), 4)
	eq(Goals.line_text(p, Goals.tracked(p, g.id)), "Hunt: %s  4 / 10" % Goals.ENEMY_KINDS[0])


func test_a_finished_goal_waits_to_be_claimed_then_the_line_moves_on() -> void:
	var p := _p()
	var at := Goals.FIRST_STEPS.size()
	var id: StringName = Goals.all()[at].id
	p.add_kill(Goals.kill_key(Goals.ENEMY_KINDS[0]), 12)
	var g := Goals.tracked(p, id)
	eq(g.id, id, "what it was showing stays")
	check(Goals.line_text(p, g).ends_with("Done: claim it at the Shardkeeper"), "says to claim")
	check(Goals.claim(p, id), "claims")
	eq(Goals.tracked(p, id).id, Goals.all()[at + 1].id)


func test_hidden_goals_and_unfound_places_are_never_picked() -> void:
	var p := _p()
	var shown: Array = []
	for i in 80:   # finish and claim whatever it offers, until it has nothing left
		var g := Goals.tracked(p)
		if g.is_empty():
			break
		check(Goals.is_visible(p, g), "%s is hidden" % g.id)
		check(not g.id in Goals.SPIRE_GOALS, "%s before the Spire is found" % g.id)
		shown.append(g.id)
		p.goals_claimed[g.id] = true
	check(not shown.is_empty(), "something was offered")
	p.goals_claimed.clear()
	p.quests_done[SaltmereFlats.WAYSTONE_ID] = true
	for id in shown:
		p.goals_claimed[id] = true
	eq(Goals.tracked(p).id, &"sluiceguard", "found: the Spire's goals join")
	p.goal_pinned = &"matriarch"   # a hidden goal in a hand-edited save
	check(Goals.tracked(p).id != &"matriarch", "a hidden pin is not shown")


func test_the_ledger_pins_unpins_and_still_claims() -> void:
	var p := _p()
	var player := PlayerController.new()
	player.progress = p
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var title := "Steady Shield"
	_row(GameMenus.goals_page(menu, player), title).action.call()
	eq(p.goal_pinned, &"parry_10")
	eq(_row(GameMenus.goals_page(menu, player), title).badge, "PINNED")
	eq(Goals.tracked(p).id, &"parry_10", "the pin beats the default")
	_row(GameMenus.goals_page(menu, player), title).action.call()
	eq(p.goal_pinned, &"", "Select again unpins")
	p.goal_pinned = &"parry_10"
	p.add_kill(&"parry", 10)
	eq(Goals.tracked(p).id, &"parry_10", "a finished pin stays until claimed")
	_row(GameMenus.goals_page(menu, player), title).action.call()
	check(Goals.is_claimed(p, Goals.find(&"parry_10")), "Select claims")
	eq(p.goal_pinned, &"", "claiming drops the pin")
	check(_row(GameMenus.goals_page(menu, player), title).disabled, "claimed rows do nothing")
	player.free()
	menu.free()


func test_the_pin_is_saved_and_an_old_save_has_none() -> void:
	var p := _p()
	p.goal_pinned = &"parry_10"
	var d := SaveService.to_dict(p)
	eq(SaveService.from_dict(d).goal_pinned, &"parry_10")
	d.erase("goal_pinned")
	eq(SaveService.from_dict(d).goal_pinned, &"")


func test_the_line_follows_the_option_and_gives_way_to_a_boss() -> void:
	var before: Dictionary = GameSettings.values.duplicate()
	var player := PlayerController.new()
	player.progress = _p()
	var hud := Hud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.player = player
	GameSettings.set_value("goal_line", true)
	hud._update_goal(0.0)
	check(hud._goal.visible, "shown")
	GameSettings.set_value("goal_line", false)
	hud._update_goal(0.0)
	check(not hud._goal.visible, "Off hides it")
	GameSettings.set_value("goal_line", true)
	hud._boss_box.visible = true
	hud._update_goal(0.0)
	check(not hud._goal.visible, "a boss fight hides it")
	hud._boss_box.visible = false
	hud._timer_box.visible = true
	hud._timer.text = "Drowned Spire  1:00\nBest 0:50"
	hud._update_goal(0.0)
	check(hud._goal.position.y > hud._timer_box.position.y + 30.0, "under the run timer")
	hud.player = null
	hud.free()
	player.free()
	GameSettings.values = before
