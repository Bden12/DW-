extends TestCase
## Step 570 (GDD 09 "One more enemy"): every wave of a regular fight brings one more enemy, in every place, each place with its own
## number, never twice in one wave, never in a boss's or a mini-boss's fight and never one that leads, wards or hides.

var _fields := {"saltmere": SaltmereFlats, "gloamfen": GloamfenField, "aetherworks": AetherworksField, "skyreach": SkyreachField}


func _rng(s: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Runs `made` with every place's number at `n` and puts the numbers back.
func _with(n: int, made: Callable) -> Variant:
	var was: Dictionary = Tuning.EXTRA_BODIES.duplicate()
	for k in was:
		Tuning.EXTRA_BODIES[k] = n
	var out: Variant = made.call()
	for k in was:
		Tuning.EXTRA_BODIES[k] = was[k]
	return out


func _bodies(wave: Array) -> int:
	return wave.reduce(func(a, e): return a + int(e.get("count", 1)), 0)


func test_every_place_brings_one() -> void:
	eq(Tuning.EXTRA_BODIES.keys(), [&"field_pack", &"field_event", &"dungeon", &"siege", &"fault", &"wager"], "a number per place")
	for k in Tuning.EXTRA_BODIES:
		eq(Tuning.EXTRA_BODIES[k], 1, "%s: one more" % k)


func test_every_recipe_grows_by_one_plain_body() -> void:
	for id in Encounter.RECIPES:
		for mode in Enums.Mode.size():
			for s in 6:
				var plain: Array = Encounter.waves(id, _rng(s), mode)
				var more: Array = Encounter.waves(id, _rng(s), mode, Tuning.AFFINITY_WEIGHTS.saltmere, &"field_event")
				eq(more.size(), plain.size(), "%s: as many waves" % id)
				for i in plain.size():
					eq(_bodies(more[i]), _bodies(plain[i]) + 1, "%s wave %d, mode %d: one more" % [id, i, mode])
					for e in more[i]:
						if e.has("extra"):
							check(not Encounter.role(e.kind) in ["commander", "underling", "mimic"], "%s: a regular (%s)" % [id, e.kind])
							check(e.get("variant", 0) <= Enums.Variant.NORMAL, "%s: no Elite" % id)
							check(more[i][0].has("affinity") == e.has("affinity"), "%s: in the pack's colour" % id)
					check(Encounter.roots_allowed([more[i]], mode) == Encounter.roots_allowed([plain[i]], mode), "%s: no new Bind" % id)


func test_never_twice_and_never_the_authored_list() -> void:
	var src := [[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}]]
	var once := Encounter.add_extra(src, &"field_event")
	eq(_bodies(once[0]), 4)
	eq(_bodies(Encounter.add_extra(once, &"dungeon")[0]), 4, "a wave that has one gets no other")
	eq(_bodies(src[0]), 3, "the list it came from is as it was")
	var two: Array = _with(2, func(): return Encounter.add_extra(src, &"dungeon"))
	eq(_bodies(two[0]), 5, "the number is how many")
	eq(_with(0, func(): return Encounter.add_extra(src, &"dungeon")), src, "0 turns it off")


func test_bosses_get_none() -> void:
	for wave in [[{"kind": "Thornwarden", "count": 1, "at": Vector3.ZERO, "variant": Enums.Variant.NORMAL}], [{"kind": "Lode Warden", "count": 1}],
			DrownedSpire.sluice_wave(Enums.Mode.HARD), [{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE}], []]:
		eq(_bodies(Encounter.add_extra([wave], &"dungeon")[0]), _bodies(wave), "none for %s" % [wave])


## Every ambush room and corridor of a dungeon, with the numbers at 0 and at 1.
func _rooms(script: GDScript, mode: int) -> Dictionary:
	var d: DungeonBase = script.new()
	d.mode = mode as Enums.Mode
	d._build()
	var out := {}
	for r in d.find_children("*", "AmbushRoom", true, false):
		out[r.room_id] = r.waves
	d.free()
	return out


func test_every_dungeon_wave_brings_one_and_only_one() -> void:
	for script in [DrownedSpire, BlightrootHollow, Crucible, StarfallSanctum]:
		for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
			var plain: Dictionary = _with(0, _rooms.bind(script, mode))
			var more := _rooms(script, mode)
			check(plain.size() > 3, "found its rooms")
			eq(more.keys(), plain.keys())
			for id in plain:
				for i in plain[id].size():
					var boss := Encounter.is_boss_wave(plain[id][i])
					eq(_bodies(more[id][i]) - _bodies(plain[id][i]), 0 if boss else 1, "%s wave %d on mode %d" % [id, i, mode])


func test_the_trial_of_the_tide_gets_time_to_match() -> void:
	var d := DrownedSpire.new()
	d._build()
	near(d.trial.time_limit, DrownedSpire.TRIAL_TIME + Tuning.EXTRA_BODY_SECS * d.trial.room.waves.size(), 0.001, "6 s for each extra one")
	d.free()


func _field_bodies(script: GDScript) -> Array:
	var f: FieldArea = script.new()
	f.rng.seed = 5
	f.build()
	# Leaders are rolled, so they are left out of the count.
	var out := [f.pack_enemies.filter(func(e): return not Encounter.role(e.kind) in ["commander", "underling"]).size(),
		(f.triggers + f.trip_zones).map(func(t): return t.waves.map(Encounter.extra_in))]
	f.free()
	return out


func test_field_packs_and_ambushes_bring_one() -> void:
	for key in _fields:
		var plain: Array = _with(0, _field_bodies.bind(_fields[key]))
		var more := _field_bodies(_fields[key])
		check(more[0] >= plain[0] + 5, "%s: its packs are bigger (%d, was %d)" % [key, more[0], plain[0]])
		for i in plain[1].size():
			eq(more[1][i], plain[1][i].map(func(n): return n + 1), "%s: each ambush wave" % key)


func test_siege_waves_bring_one_walker() -> void:
	for waves in [AetherworksField.SIEGE_WAVES, RegionDef.saltmere().siege.waves]:
		var s := GateSiege.new()
		s.waves = waves
		for n in range(1, waves.size() + 3):
			var plain: int = _with(0, func(): return _bodies(s.wave_entries(n)))
			eq(_bodies(s.wave_entries(n)), plain + 1, "wave %d" % n)
			for e in s.wave_entries(n):
				if e.has("extra"):
					check(Encounter.role(e.kind) != "commander", "a plain walker")
		s.free()


func test_faults_and_the_long_wager_bring_one() -> void:
	for s in 5:
		var sources: Array[StringName] = [&"drowned_spire"]
		var build := func(): return FaultMap._fights(sources[0], _rng(s), "").waves.map(_bodies)
		eq(build.call(), _with(0, build).map(func(n): return n + 1), "every Fault wave")
		for id in WagerWaves.RECIPES:
			var wager := func(): return WagerWaves.build(id, _rng(s), 3, 0).size()
			eq(wager.call(), _with(0, wager) + 1, "%s in the Long Wager" % id)
	near(Tuning.fault_time(), Tuning.FAULT_BASE_TIME + Tuning.FAULT_EXTRA_TIME, 0.001, "and the Fault's clock pays for them")
	near(_with(0, Tuning.fault_time), Tuning.FAULT_BASE_TIME, 0.001, "only while they come")
