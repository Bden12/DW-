extends TestCase
## Step 41: encounter recipes (GDD 17 G) and region 1 rebalanced with the full eleven-kind cast:
## recipes as data with roles, costs and a budget, commanders rolled for ambush waves and events,
## colour packs, the kill zone's mire, the treasure trap's Siltmaw and the Spire's door guard.

const CAST := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern", "Warcaller",
	"Siltmaw", "Brinecrab Sentinel", "Gullrake", "Tidepot", "Reedlash"]


func _rng(s: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _kinds_in(waves: Array, into: Dictionary) -> void:
	for w in waves:
		for entry in w:
			into[entry.kind] = true


func test_every_kind_has_a_role_and_cost() -> void:
	for k in CAST:
		check(Encounter.ROLES.has(k), "%s has a role" % k)
		check(Encounter.THREAT.has(k), "%s has a cost" % k)   # step 396: per kind, not per role
	near(Encounter.cost_of("Gullrake"), 0.5)
	near(Encounter.cost_of("Warcaller"), 2.8)
	near(Encounter.cost_of("Rustcarapace", Enums.Variant.ELITE), 0.8 * 3.5, 0.0001, "an Elite counts three and a half times")


func test_recipes_fit_the_budget() -> void:
	for id in Encounter.RECIPES:
		var r: Dictionary = Encounter.RECIPES[id]
		var lineups: Array = [r.waves] if r.has("waves") else r.pools
		for waves in lineups:
			for w in waves:
				check(Encounter.wave_cost(w) <= Encounter.budget(Enums.Mode.NORMAL) + 0.5,
					"%s: a wave costs %.1f on Normal (budget 11)" % [id, Encounter.wave_cost(w)])
		for s in 20:
			for w in Encounter.waves(id, _rng(s), Enums.Mode.HARD):
				# A rolled commander and its underling (+4.5) ride on top of the budget.
				var lead := 4.5 if w.any(func(e): return EnemyProfiles.is_commander(e.kind)) and r.commander == "roll" else 0.0
				check(Encounter.wave_cost(w) - lead <= Encounter.budget(Enums.Mode.HARD) + 0.75,
					"%s: within the Hard budget" % id)


func test_hard_grows_waves() -> void:
	var n: Array = Encounter.waves("warband", _rng(), Enums.Mode.NORMAL)
	var h: Array = Encounter.waves("warband", _rng(), Enums.Mode.HARD)
	check(h[0].size() > n[0].size(), "Hard adds to the warband")
	var boss := [[{"kind": "Sluiceguard", "count": 1, "at": Vector3(0, 0, -5), "variant": Enums.Variant.NORMAL}]]
	eq(Encounter.fill(boss, Enums.Mode.HARD, ["Gristlehop"])[0].size(), 1, "a boss wave is left alone")


func test_commanders_roll_for_ambushes_and_events() -> void:
	var r := _rng(3)
	var led := 0
	for i in 500:
		var w: Array = Encounter.waves("rockslide", r, Enums.Mode.NORMAL)[0]
		if w.any(func(e): return EnemyProfiles.is_commander(e.kind)):
			led += 1
	check(led > 160 and led < 240, "a rockslide is led about 40%% of the time (%d of 500)" % led)
	for i in 50:
		var w: Array = Encounter.waves("burrow_ambush", r, Enums.Mode.NORMAL)[0]
		check(not w.any(func(e): return EnemyProfiles.is_commander(e.kind)), "diggers never come with a commander")
	check(Encounter.waves("warband", r, Enums.Mode.NORMAL)[0].any(func(e): return e.kind == "Warcaller"),
		"a warband always has its Warcaller")


func test_colour_pack_is_one_colour() -> void:
	for s in 12:
		var waves: Array = Encounter.waves("colour_pack", _rng(s), Enums.Mode.NORMAL)
		var colours := {}
		for w in waves:
			for entry in w:
				colours[entry.affinity] = true
		# One colour, or (step 42) a clash: two that react with each other.
		check(colours.size() == 1 or (colours.size() == 2 and Encounter.CLASHES.any(
			func(p): return colours.has(p[0]) and colours.has(p[1]))), "one colour, or a reacting pair")
		check(not colours.has(Affinity.Kind.NONE), "and a real one")


func test_saltmere_uses_the_whole_cast() -> void:
	var seen := {"Tidepot": true}   # the Tidepot is a dungeon mimic (urns), not a field kind
	for id in SaltmereFlats.PACKS:
		_kinds_in(Encounter.RECIPES[id].waves, seen)
	for id in ["elite", "rockslide", "burrow_ambush", "rise", "pass"]:
		_kinds_in(Encounter.RECIPES[id].waves, seen)
	for k in CAST:
		check(seen.has(k), "Saltmere meets %s" % k)


func test_saltmere_kill_zone_and_colour_event() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 5
	f.forced_events = [&"colour", &"burrow", &"rockslide", &"elite", &""]
	f.build()
	eq(f.mire.size(), SaltmereFlats.KILL_ZONE_MIRE.size(), "the kill zone's mire")
	var marsh: Vector3 = f.layout.center_v(f.layout.find("p")[3])
	var reeds := f.pack_enemies.filter(func(e): return e.kind == "Reedlash")
	eq(reeds.size(), 3, "three Reedlashes in the marsh (step 45 C)")
	for h in f.mire:
		check(h.position.distance_to(marsh) < 12.0, "mire within the Reedlashes' reach")
	var colour: Array = f.event_enemies.filter(func(e): return e.affinity != 0)
	var ev: Dictionary = f.events.filter(func(x): return x.kind == &"colour")[0]
	check(ev.affinity != 0, "the colour pack has a colour")
	check(ev.text.contains(Affinity.name_of(ev.affinity)), "and says which")
	check(colour.size() >= 3, "its members all wear it")
	var burrow: Dictionary = f.events.filter(func(x): return x.kind == &"burrow")[0]
	eq(burrow.node.waves.size(), 2, "the burrow ambush: Siltmaws, then a drop-in")
	eq(burrow.node.waves[0][0].kind, "Siltmaw")
	for e in f.pack_enemies + f.event_enemies:
		e.free()
	f.free()


func test_spire_uses_the_whole_cast() -> void:
	var d := DrownedSpire.new()
	d._build()
	var seen := {"Tidepot": true}
	for r in d.rooms + d.triggers:
		_kinds_in(r.waves, seen)
	for k in DrownedSpire.PATROLS:
		seen[k] = true
	for k in CAST:
		check(seen.has(k), "the Spire has %s" % k)
	eq(d.door_guard.kind, "Brinecrab Sentinel", "a Brinecrab guards the key door")
	check(d.door_guard.position.distance_to(d.layout.center_v(d.layout.find("K")[0])) < 5.0, "beside it")
	eq(d.triggers[0].waves[0][0].kind, "Siltmaw", "the first path ambush is the Burrow ambush recipe")
	for room in DrownedSpire.TRAPS:
		check(DrownedSpire.MIMICS.has(room), "a treasure trap has its Tidepot")
	# Every room wave on Normal keeps within the budget (bosses aside).
	for r in d.rooms:
		for w in r.waves:
			if w.size() == 1 and w[0].has("at"):
				continue
			check(Encounter.wave_cost(w) <= Encounter.budget(Enums.Mode.NORMAL) + 0.5,
				"%s: a wave costs %.1f" % [r.room_id, Encounter.wave_cost(w)])
	d.free()
