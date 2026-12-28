extends TestCase
## Step 54: the adaptive area score (docs/audio/README.md, "The adaptive score").

const SCALE := 0.25


func _player() -> ScorePlayer:
	var p := ScorePlayer.new()
	own(p)
	p.audible = false
	p.set_area(&"flats")
	return p


## Runs the player `seconds` long with the sensed state held, in 0.1 s ticks.
func _run(p: ScorePlayer, sensed: StringName, seconds: float) -> void:
	p.sense(sensed)
	for i in int(seconds * 10.0):
		p.tick(0.1)


func _states(p: ScorePlayer) -> Array:
	return p.log.filter(func(e): return e.kind == "state").map(func(e): return e.state)


func test_stems_are_equal_length_loud_enough_and_do_not_clip() -> void:
	for area in AreaScore.AREAS:
		var st := AreaScore.stems(area, SCALE)
		check(st.size() == AreaScore.STEMS.size(), "%s has every stem" % area)
		var n: int = (st["pad"] as PackedFloat32Array).size()
		for k in AreaScore.STEMS:
			var b: PackedFloat32Array = st[k]
			check(b.size() == n, "%s/%s has the loop's length" % [area, k])
			var peak := 0.0
			for x in b:
				peak = maxf(peak, absf(x))
			check(peak > 0.02, "%s/%s has sound in it (%.3f)" % [area, k, peak])
			check(peak <= 0.65, "%s/%s doesn't clip (%.3f)" % [area, k, peak])
		var boss := AreaScore.mix(st, AreaScore.STATES[&"boss"])
		var p2 := 0.0
		for x in boss:
			p2 = maxf(p2, absf(x))
		check(p2 <= 0.66, "%s's fullest mix stays under 0.66 (%.2f)" % [area, p2])


func test_stems_wrap_without_a_jump() -> void:
	for area in AreaScore.AREAS:
		var st := AreaScore.stems(area, SCALE)
		for k in AreaScore.STEMS:
			var b: PackedFloat32Array = st[k]
			var typical := 0.0
			for i in range(1, 4000):
				typical = maxf(typical, absf(b[i] - b[i - 1]))
			var jump := absf(b[0] - b[b.size() - 1])
			check(jump <= maxf(typical * 1.5, 0.02), "%s/%s ends where it starts (%.3f vs %.3f)" % [area, k, jump, typical])


func test_the_two_areas_differ_and_the_spire_is_darker() -> void:
	var a := AreaScore.stems(&"flats", SCALE)
	var b := AreaScore.stems(&"spire", SCALE)
	check(AreaScore.loop_seconds(&"spire") > AreaScore.loop_seconds(&"flats"), "the Spire is slower")
	var ca := _centroid(AreaScore.mix(a, AreaScore.STATES[&"explore"]))
	var cb := _centroid(AreaScore.mix(b, AreaScore.STATES[&"explore"]))
	check(cb < ca, "the Spire sits lower than Saltmere (%.0f vs %.0f Hz)" % [cb, ca])


## Mean frequency of a buffer: a cheap "how dark" number (zero crossings, not an FFT).
func _centroid(b: PackedFloat32Array) -> float:
	var crossings := 0
	for i in range(1, b.size()):
		if (b[i - 1] < 0.0) != (b[i] < 0.0):
			crossings += 1
	return float(crossings) * 0.5 * AreaScore.RATE / b.size()


func test_states_add_layers_in_order() -> void:
	var e: Dictionary = AreaScore.STATES[&"explore"]
	var c: Dictionary = AreaScore.STATES[&"combat"]
	var b: Dictionary = AreaScore.STATES[&"boss"]
	for k in ["drums", "drive"]:
		check(float(e[k]) == 0.0 and float(c[k]) > 0.0 and float(b[k]) > 0.0, "%s comes in with combat" % k)
	for k in ["lead", "heavy"]:
		check(float(c[k]) == 0.0 and float(b[k]) > 0.0, "%s comes in with the boss" % k)
	for k in ["pad", "arp", "bass"]:
		check(float(e[k]) > 0.0, "%s plays while exploring: the calm rhythm never stops" % k)
	check(float(e["arp"]) > 0.0 and float(c["arp"]) > 0.0, "the plucked rhythm carries through the fight")


func test_state_from_enemies() -> void:
	check(ScorePlayer.state_of([]) == &"explore", "nobody near: explore")
	check(ScorePlayer.state_of([{"dist": 10.0, "boss": false}]) == &"combat", "an awake enemy: combat")
	check(ScorePlayer.state_of([{"dist": ScorePlayer.RADIUS + 5.0, "boss": false}]) == &"explore", "one far away is no fight")
	check(ScorePlayer.state_of([{"dist": 10.0, "boss": false}, {"dist": 20.0, "boss": true}]) == &"boss", "a boss near: boss")
	check(ScorePlayer.state_of([{"dist": 80.0, "boss": true}]) == &"explore", "a boss far off is not engaged")


func test_zone_maps_to_area_and_camp_has_none() -> void:
	check(ScorePlayer.area_of("field") == &"flats", "the field plays Saltmere's score")
	check(ScorePlayer.area_of("dungeon") == &"spire", "the dungeon plays the Spire's")
	check(ScorePlayer.area_of("camp") == &"", "the camp has no synth score: it keeps the owner's track")


func test_gloamfen_has_its_own_score() -> void:   # step 557
	var own: Dictionary = RegionDef.gloamfen().sound
	eq(ScorePlayer.area_of("field", own), &"fen", "Gloamfen's field")
	eq(ScorePlayer.area_of("dungeon", own), &"hollow", "Blightroot Hollow")
	eq(ScorePlayer.area_of("camp", own), &"", "the camp keeps the owner's track")
	eq(ScorePlayer.area_of("field", RegionDef.saltmere().sound), &"flats", "Saltmere is as it was")


## Every area a region names must exist in both synths, or the region would fall silent.
func test_every_region_sound_exists() -> void:
	for d in RegionDef.all():
		for zone in d.sound:
			check(ScorePlayer.AREAS.has(zone) or d.dungeon(zone) != null, "%s: %s is a zone or a dungeon" % [d.key, zone])
			check(AreaScore.AREAS.has(d.sound[zone]), "%s has a score for %s" % [d.key, d.sound[zone]])
			check(AmbienceSynth.BEDS.has(d.sound[zone]), "%s has a bed for %s" % [d.key, d.sound[zone]])


func test_regions_3_and_4_have_their_own_scores() -> void:   # step 560
	var lab := RegionDef.aetherworks()
	eq(ScorePlayer.area_of("field", lab.sound_for("")), &"grounds", "the Grounds")
	eq(ScorePlayer.area_of("dungeon", lab.sound_for("below")), &"crucible", "the Crucible, and the floor under it")
	var sky := RegionDef.skyreach()
	for k in ["sun", "moon", "star"]:
		eq(ScorePlayer.area_of("dungeon", sky.sound_for(k)), &"sanctum", "the %s sanctum" % k)
		eq(ScorePlayer.area_of("field", sky.sound_for(k)), &"isles", "the isles outside it")
	for k in ["citadel", "below"]:
		eq(AmbiencePlayer.area_of("dungeon", sky.sound_for(k)), &"citadel", "the citadel (%s)" % k)
	var used := {}
	for d in RegionDef.all():
		for a in d.sound.values():
			check(not used.has(a) or used[a] == d.key, "%s is one region's alone" % a)
			used[a] = d.key


func test_gloamfen_does_not_move_like_region_1() -> void:
	eq(AreaScore.AREAS[&"fen"]["beats_per_bar"], 3, "the fen sways in three")
	eq(AreaScore.AREAS[&"hollow"]["beats_per_bar"], 5, "the Hollow limps in five")
	for area in AreaScore.AREAS:
		var d: Dictionary = AreaScore.AREAS[area]
		eq((d["motif"] as Array).size(), (d["chords"] as Array).size(), "%s: a motif phrase a chord" % area)
		eq((d["lead"] as Array).size(), (d["chords"] as Array).size(), "%s: a lead phrase a chord" % area)


func test_a_fight_logs_combat_in_and_out_once() -> void:
	var p := _player()
	_run(p, &"explore", 3.0)
	_run(p, &"combat", 20.0)
	_run(p, &"explore", 20.0)
	check(_states(p) == [&"combat", &"explore"], "combat in once and out once: %s" % [_states(p)])


func test_a_straggler_does_not_make_the_score_thrash() -> void:
	var p := _player()
	_run(p, &"combat", 12.0)
	_run(p, &"explore", 2.0)   # the pack is down...
	_run(p, &"combat", 3.0)    # ...and a straggler wakes before RELEASE is up
	_run(p, &"combat", 12.0)
	_run(p, &"explore", 20.0)
	check(_states(p) == [&"combat", &"explore"], "one entry and one exit: %s" % [_states(p)])


func test_the_minimum_hold_is_kept() -> void:
	var p := _player()
	_run(p, &"combat", 8.0)
	var t_in: float = p.log.filter(func(e): return e.kind == "state")[0].t
	_run(p, &"boss", 30.0)
	_run(p, &"explore", 30.0)
	var changes: Array = p.log.filter(func(e): return e.kind == "state")
	check(changes.size() == 3, "explore → combat → boss → explore: %d changes" % changes.size())
	for i in range(1, changes.size()):
		check(float(changes[i].t) - float(changes[i - 1].t) >= ScorePlayer.HOLD - 0.001, "change %d came after the %.0f s hold" % [i, ScorePlayer.HOLD])
	check(t_in < 1.0, "a fight on arrival is answered at once, not after the hold (%.1f s)" % t_in)


func test_a_brief_blip_costs_one_short_fight_and_no_more() -> void:
	var p := _player()
	_run(p, &"explore", 10.0)
	_run(p, &"combat", 0.4)    # a bat flickers through
	_run(p, &"explore", 20.0)
	check(_states(p).size() <= 2, "a flicker climbs at most once and returns: %s" % [_states(p)])


func test_leaving_the_area_resets_the_state() -> void:
	var p := _player()
	_run(p, &"combat", 10.0)
	p.set_area(&"spire")
	check(p.state == &"explore", "a new area starts calm")
	p.set_area(&"")
	check(p.area == &"", "no area: the camp")


func test_entries_tolerate_bodies_that_are_not_enemies() -> void:
	# The siege's RotHeart is a Combatant in the "enemies" group: no aggro_range, no boss_rank.
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 3, Enums.Mode.NORMAL, 5)
	r.add_child(h)
	var got := ScorePlayer.entries([h], Vector3(4, 0, 0))
	eq(got.size(), 1, "the heart is read as a live body")
	check(not got[0].boss, "and is not a ranked boss")
	r.free()
