extends TestCase
## Step 482, on step 474's Wickgulper: its trophy, goal, job, hit sound and its relic, the Swallowed Ember.

const FAR := Vector3(900, 0, 900)


func test_beating_it_counts_everywhere() -> void:
	var p := PlayerProgress.new()
	check(not Trophies.beaten(p, &"wickgulper") and not "boss:wickgulper" in Jobs.pool(p), "nothing before you beat it")
	p.add_kill(&"wickgulper")
	check(Trophies.beaten(p, &"wickgulper"), "it can stand on the plinth")
	check("boss:wickgulper" in Jobs.pool(p), "it can be a job")
	eq(Jobs.read("boss:wickgulper").type, "mini")
	var g: Array = Goals.all().filter(func(x): return x.id == &"wickgulper" or x.id == "wickgulper")
	eq(g.size(), 1, "one goal")
	eq(SfxHits.material_sound("Wickgulper"), "impact_earth")
	eq(BossUniques.of_boss(&"wickgulper").size(), 1, "one relic")
	check(BossUniques.MINI.has(&"wickgulper"), "at a mini-boss's chance")
	eq(BossUniques.boss_for_kind("Wickgulper"), &"wickgulper")


## What a relic's rule adds after a charged blow of 1000: [on the enemy struck, on the one 2 m beside it, on the one 6 m off], burn and all.
func _adds(relic: StringName) -> Array:
	var root := (Engine.get_main_loop() as SceneTree).root
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = FAR + Vector3(0, 0, 2)
	var foes: Array = []
	for x in [0.0, 2.0, 6.0]:
		var e := SliceContent.make_enemy("Gristlehop")
		e.setup("Gristlehop", 40, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
		root.add_child(e)
		e.set_physics_process(false)
		e.global_position = FAR + Vector3(x, 0, 0)
		e.max_hp = 1.0e6
		e.hp = e.max_hp
		foes.append(e)
	var r: RelicDef = SliceContent.relics().filter(func(q): return q.id == relic)[0]
	BuildEvents.nova(pc, r.rule.effect, {"enemy": foes[0], "charged": true, "result": {"damage": 1000}})
	var out: Array = foes.map(func(e): return e.max_hp - e.hp + e.statuses.remaining_dot(Enums.Status.BURN))
	for e in foes:
		e.free()
	pc.free()
	return out


func test_the_ember_adds_no_more_than_second_voice() -> void:
	var got := _adds(&"swallowed_ember")
	check(got[0] > 350.0 and got[0] <= 450.0, "burst and burn: at most Second Voice's 45%% of the blow (%d of 1000)" % roundi(got[0]))
	check(got[1] > 350.0 and got[1] <= 450.0, "the same on the one beside it (%d)" % roundi(got[1]))
	eq(got[2], 0.0, "nothing 6 m off")
