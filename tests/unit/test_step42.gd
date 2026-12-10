extends TestCase
## Step 42: group instincts (GDD 17 H): the beat, openings, crossfire, morale and field reactions.

const FAR := Vector3(-1250, 0, 1250)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is FieldEffect:
			n.free()


func test_the_beat_spaces_blows() -> void:
	GroupTactics.clear_beats()
	var pc := _player(FAR)
	var a := Object.new()
	var b := Object.new()
	var c := Object.new()
	eq(GroupTactics.book_beat(pc, a, 10.0, 0.5), 0.0, "the first blow keeps its time")
	var hb := GroupTactics.book_beat(pc, b, 10.0, 0.55)
	check(absf(hb - (GroupTactics.BEAT - 0.05)) < 0.01, "a second landing on the same moment holds its tell to keep the beat")
	var hc := GroupTactics.book_beat(pc, c, 10.0, 0.5)
	check(hc >= GroupTactics.BEAT * 2.0 - 0.01, "a third waits for both")
	check(hc <= GroupTactics.BEAT_MAX_HOLD + 0.001, "never held past the cap")
	eq(GroupTactics.book_beat(pc, a, 20.0, 0.5), 0.0, "old blows are forgotten")
	GroupTactics.clear_beats()
	# In an enemy: a second wind-up on the same player lasts longer than its profile says.
	var e1 := _enemy("Gristlehop", FAR + Vector3(1, 0, 0), pc)
	var e2 := _enemy("Gristlehop", FAR + Vector3(-1, 0, 0), pc)
	e1._begin_windup()
	e2.profile = e2.profile.duplicate()
	e2.profile.erase("delay_chance")
	e2._begin_windup()
	check(absf((e1._timer) - (e2._timer)) >= GroupTactics.BEAT - 0.06, "two wind-ups land a beat apart")
	for x in [a, b, c]:
		x.free()
	_free([pc, e1, e2])
	GroupTactics.clear_beats()


func test_openings_give_one_more_slot() -> void:
	var pc := _player(FAR)
	check(not GroupTactics.opening(pc), "a free player is no opening")
	var foes: Array = []
	for i in 5:
		foes.append(_enemy("Gristlehop", FAR + Vector3(i * 2.0 - 4.0, 0, 2), pc))
	check(foes[0]._token("melee") and foes[1]._token("melee") and foes[2]._token("melee"),
			"three slots as ever")
	check(not foes[3]._token("melee"), "a fourth waits")
	pc.apply_status(Enums.Status.BIND)
	check(GroupTactics.opening(pc), "Bound is an opening")
	check(foes[3]._token("melee"), "an opening lets one more in")
	check(foes[3]._seized, "and it says so")
	check(not foes[4]._token("melee"), "only one more")
	pc.statuses = StatusEffects.new()
	pc.apply_status(Enums.Status.CHILL)
	check(not GroupTactics.opening(pc), "one Chill stack is no opening")
	pc.apply_status(Enums.Status.CHILL)
	check(GroupTactics.opening(pc), "two are")
	pc.statuses = StatusEffects.new()
	pc._on_jolt(0.5)
	check(GroupTactics.opening(pc), "a jolt's stagger is an opening")
	for f in foes:
		EnemyProfiles.drop_token(f)
	_free([pc] + foes)


func test_crossfire_spreads_shooters() -> void:
	var t := Vector3.ZERO
	eq(GroupTactics.crossfire_drift(Vector3(8, 0, 0), t, []), Vector3.ZERO, "alone: stay")
	eq(GroupTactics.crossfire_drift(Vector3(8, 0, 0), t, [Vector3(-8, 0, 0)]), Vector3.ZERO, "opposite sides: stay")
	var d := GroupTactics.crossfire_drift(Vector3(8, 0, 1), t, [Vector3(8, 0, -1)])
	check(d.length() > 0.9 and d.z > 0.5, "bunched: it drifts round, away from the other")
	var d2 := GroupTactics.crossfire_drift(Vector3(8, 0, -1), t, [Vector3(8, 0, 1)])
	check(d2.z < -0.5, "and the other drifts the other way")


func test_morale_enrages_a_brute_and_breaks_a_skirmisher() -> void:
	var pc := _player(FAR)
	var dead := _enemy("Gristlehop", FAR + Vector3(0, 0, 5), pc)
	var brute := _enemy("Rustcarapace", FAR + Vector3(3, 0, 5), pc)
	var brute2 := _enemy("Brinecrab Sentinel", FAR + Vector3(-3, 0, 5), pc)
	var hop := _enemy("Gristlehop", FAR + Vector3(0, 0, 8), pc)
	var far_one := _enemy("Rustcarapace", FAR + Vector3(0, 0, 40), pc)
	hop.hp = hop.max_hp * 0.3
	var out := GroupTactics.morale(dead, [dead, brute, brute2, hop, far_one])
	var enraged := out.filter(func(p): return p[1] == "enrage")
	eq(enraged.size(), 1, "one avenger")
	check(not out.any(func(p): return p[0] == far_one), "only allies near it")
	check(not out.any(func(p): return p[0] == hop), "a hurt skirmisher holds while its pack is big")
	out = GroupTactics.morale(dead, [dead, hop, brute])
	check(out.any(func(p): return p[0] == hop and p[1] == "falter"), "down to the last few, it falters")
	hop.hp = hop.max_hp
	out = GroupTactics.morale(dead, [dead, hop, brute])
	check(not out.any(func(p): return p[0] == hop), "an unhurt one doesn't")
	brute.enrage()
	check(brute.statuses.has(Enums.Status.RALLIED), "enraged is Rallied")
	var tell := brute._tell_mult()
	check(tell >= brute.windup_mult - 0.001, "which never shortens a tell")
	hop.hp = hop.max_hp * 0.3
	hop.falter()
	eq(hop._state, Enemy.State.DAZED, "a falter is a punish window")
	_free([pc, dead, brute, brute2, hop, far_one])


func test_field_reactions() -> void:
	eq(GroupTactics.reaction(Enums.Status.POISON, Enums.Status.BURN), "flashfire")
	eq(GroupTactics.reaction(Enums.Status.CHILL, Enums.Status.BURN), "steam")
	eq(GroupTactics.reaction(Enums.Status.CHILL, Enums.Status.POISON), "")
	var anchor := Node3D.new()
	_root().add_child(anchor)
	anchor.global_position = FAR
	var pc := _player(FAR + Vector3(0.5, 0, 0))
	var foe := _enemy("Gristlehop", FAR + Vector3(-0.5, 0, 0), pc)
	# Fire + frost: steam, both end, nobody hurt.
	var a := FieldEffect.place(anchor, null, FAR, Enums.Status.BURN, 2.0, 0.8, 6.0, 5.0)
	var b := FieldEffect.place(anchor, null, FAR + Vector3(3, 0, 0), Enums.Status.CHILL, 2.0, 0.8, 6.0)
	a.advance(0.9, [])
	b.advance(0.9, [])
	a.advance(0.016, [])   # both armed: the next frame finds the other
	eq(a.phase, FieldEffect.Phase.FADE, "steam: the fire goes out")
	eq(b.phase, FieldEffect.Phase.FADE, "and the frost")
	# Fire + poison: a telegraphed flashfire that burns everyone in it, enemies too.
	var c := FieldEffect.place(anchor, null, FAR + Vector3(0, 0, 10), Enums.Status.POISON, 2.0, 0.8, 6.0, 5.0)
	var d := FieldEffect.place(anchor, null, FAR + Vector3(3, 0, 10), Enums.Status.BURN, 2.0, 0.8, 6.0, 5.0)
	pc.global_position = FAR + Vector3(1.5, 0, 10)
	foe.global_position = FAR + Vector3(0, 0, 10)
	c.advance(0.9, [])
	d.advance(0.9, [])
	c.advance(0.016, [])
	check(c.reacting and d.reacting, "they catch")
	eq(c.phase, FieldEffect.Phase.ACTIVE, "but nothing happens before the circle fills")
	var tels := anchor.get_children().filter(func(n): return n is AttackTelegraph)
	eq(tels.size(), 1, "one red circle over both")
	var hp_p := pc.hp
	var hp_e := foe.hp
	tels[0]._process(GroupTactics.REACT_WARN + 0.01)
	check(pc.hp < hp_p and pc.statuses.has(Enums.Status.BURN), "you burn")
	check(foe.hp < hp_e, "and so does the enemy standing in it")
	check(c.phase == FieldEffect.Phase.FADE and d.phase == FieldEffect.Phase.FADE, "both pools are spent")
	anchor.free()
	_free([pc, foe])


func test_clash_packs_and_sounds() -> void:
	var clashes := 0
	for s in 30:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var colours := {}
		for w in Encounter.waves("colour_pack", r, Enums.Mode.NORMAL):
			for entry in w:
				colours[entry.affinity] = true
		if colours.size() == 2:
			clashes += 1
			var ks := colours.keys()
			check(GroupTactics.reaction(Affinity.data(ks[0]).field, Affinity.data(ks[1]).field) != "",
				"a clash's two colours react")
	check(clashes > 3 and clashes < 20, "some colour packs clash (%d of 30)" % clashes)
	for name in ["flash_ignite", "steam_hiss"]:
		check(SfxSynth.SOUNDS.has(name), "%s has its sound" % name)
		var a := SfxSynth.render(name, 0)
		var b := SfxSynth.render(name, 3)
		var diff := 0.0
		for i in a.size():
			diff += absf(a[i] - b[i])
		check(diff / a.size() > 0.005, "%s: variants aren't copies" % name)
