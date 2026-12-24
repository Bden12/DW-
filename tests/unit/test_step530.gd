extends TestCase
## Step 530 (docs/PLAN-new-forms.md row F4): Flarelock can be chosen.


func _gunner(shot := 0.0, blast := 0.0) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 15
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	p.tech.values[Enums.WeaponType.SHOT] = shot
	p.tech.values[Enums.WeaponType.BLAST] = blast
	return p


func _player(p: PlayerProgress) -> PlayerController:
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	return pc


func test_guns_open_flarelock_and_it_closes_the_others() -> void:
	var evos := SliceContent.evolutions()
	var p := _gunner(149.0, 149.0)
	var pc := _player(p)
	check(not pc.evolve(evos[2], evos), "149 of each is not enough")
	p.tech.values[Enums.WeaponType.BLAST] = 150.0
	check(pc.evolve(evos[2], evos), "150 Blast is")
	eq(p.form_id, &"flarelock")
	check(p.locked_forms.size() == 3 and not p.locked_forms.has(&"flarelock"), "the others are closed")
	eq(PassiveTrees.lineage(&"flarelock"), [&"cindrel", &"flarelock"] as Array[StringName], "its own tree and Cindrel's")
	pc.free()


## The owner's rule: whoever evolved before this step keeps the form they have.
func test_an_evolved_creature_gets_no_second_pick() -> void:
	for id in [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var p := _gunner(900.0, 900.0)
		p.form_id = id
		eq(EvolutionService.options(SliceContent.evolutions(), p).size(), 0, "%s has nothing left to choose" % id)


func test_a_saved_flarelock_comes_back() -> void:
	var evos := SliceContent.evolutions()
	var p := _gunner(200.0)
	check(EvolutionService.evolve(evos[2], evos, p, StatBlock.new()), "it evolves")
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(back.form_id, &"flarelock")
	check(back.locked_forms.has(&"pyrefang") and back.locked_forms.has(&"magmaul"), "and what it closed stays closed")


func test_the_shrine_shows_every_branch_and_names_what_closes() -> void:
	var p := _gunner(200.0)
	var pc := _player(p)
	pc.recompute_stats(true)
	var all := SliceContent.evolutions()
	var rows := GameMenus._evolution_page(null, pc, all).filter(func(r): return r.get("icon") == "evolve")
	eq(rows.map(func(r): return r.text), ["Pyrefang", "Magmaul", "Flarelock", "Ashveil"])
	eq(rows[2].tag, "READY")
	check(String(rows[2].desc).contains("Shot or Blast"), "its requirement says which guns count: %s" % rows[2].desc)
	var page := GameMenus._evolution_form_page(null, pc, all, all[2], SliceContent.flarelock())
	check(String(page[0].desc).contains("Pyrefang, Magmaul and Ashveil will be closed for good."), "the page warns before the choice")
	var sure := GameMenus._evolve_confirm(null, pc, all, all[2], SliceContent.flarelock())
	check(String(sure[1].desc).contains("Pyrefang, Magmaul and Ashveil will be closed for good."), "and so does the last question")
	pc.free()


## The black giants of the films light their eyes: DarkEyes must find them on the painted forms (lost in step 505).
func test_painted_forms_have_eye_glints() -> void:
	for f in [SliceContent.magmaul(), SliceContent.flarelock()]:
		var m := ModelLibrary.build(f.id, f.color, f.element, Color.WHITE)
		eq(DarkEyes.build(m, Color.WHITE).size(), 2, "%s: one a side" % f.id)
		m.free()
