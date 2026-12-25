extends TestCase
## Step 468 (GDD 21 G3): coats: earned by goals and jobs, worn on every form, kept in the save.


func _fur(m: CreatureModel) -> Array:
	var out := []
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta(&"coat"):
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s) as StandardMaterial3D
				if mat and mat.albedo_texture and mat.resource_name != "fox_eyes":   # step 483: the eyes are painted too, and stay
					out.append(mat)
	return out


func test_every_coat_can_be_earned() -> void:
	var p := PlayerProgress.new()
	eq(Coats.owned_count(p), 1, "one to start with")
	for id in Coats.ALL:
		var from: Variant = Coats.ALL[id][2]
		if from is StringName:
			check(not Goals.find(from).is_empty(), "%s: goal %s exists" % [id, from])
			check("coat" in Goals.reward_text(Goals.find(from)), "the ledger says so: %s" % from)
			eq(Coats.of_goal(from), id)
			p.goals_claimed[from] = true
		elif from is int:
			eq(Coats.of_job(from), id)
			p.kills[Jobs.DONE] = maxi(int(p.kills.get(Jobs.DONE, 0)), from)
	ChallengeRecords.file = "user://test_coats_records.json"   # step 545: two come from finished Challenge Runs
	ChallengeRecords.forget()
	var runs := Coats.ALL.keys().filter(func(id): return Coats.ALL[id][2] is Dictionary)
	eq(Coats.owned_count(p), Coats.ALL.size() - runs.size(), "all but the Challenge Runs' own")
	var hard := ChallengeRun.make(&"nothing")
	check(hard.burden() >= 8, "a named challenge is heavy enough for the second")
	ChallengeRecords.finish(hard, p)
	eq(Coats.owned_count(p), Coats.ALL.size(), "all of them")
	SaveService._remove(ChallengeRecords.file)
	ChallengeRecords.file = ChallengeRecords.PATH
	ChallengeRecords.forget()


func test_worn_only_if_owned_and_saved() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.coat = &"russet"
	eq(Coats.worn(p), Coats.PLAIN, "not earned yet")
	p.goals_claimed[&"spire_clear"] = true
	eq(Coats.worn(p), &"russet")
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	eq(Coats.worn(SaveService.from_dict(d)), &"russet", "kept in the save")
	d.erase("coat")
	eq(Coats.worn(SaveService.from_dict(d)), Coats.PLAIN, "an old save wears Snow")
	d.coat = "no such coat"
	eq(Coats.worn(SaveService.from_dict(d)), Coats.PLAIN, "and so does a strange one")


func test_the_fur_takes_the_colour_and_nothing_else_does() -> void:
	var c: Color = Coats.ALL[&"tide"][1]
	for id in [&"cindrel", &"pyrefang", &"magmaul"]:
		var f := SliceContent.form(id)
		var plain := ModelLibrary.build(id, f.color, f.element)
		var tide := ModelLibrary.build(id, f.color, f.element, c)
		check(not _fur(tide).is_empty(), "%s: painted fur found" % id)
		check(_fur(tide).all(func(m): return m.albedo_color.is_equal_approx(c)), "%s: washed" % id)
		check(_fur(plain).all(func(m): return m.albedo_color.is_equal_approx(Color.WHITE)), "%s: the shared fur is untouched" % id)
		plain.free()
		tide.free()


func test_hidden_goals_give_nothing_away() -> void:
	var p := PlayerProgress.new()
	eq(Coats.how(p, &"dusk"), "", "the Sovereign is not named before you meet it")
	check("job board" in Coats.how(p, &"sand"), "jobs are said plainly")
	var rows := GameMenus.coats_page(null, null, p)
	eq(rows.size(), Coats.ALL.size())
	for r in rows:
		check(r.get("disabled", false) or r.text == "Snow", "%s is locked" % r.text)
		check(not "Sovereign" in r.desc and not "Citadel" in r.desc, "no spoiler: %s" % r.desc)
