extends TestCase
## Step 17: a winding Saltmere Flats (chasms and bridges) and random field events.


func _field(forced: Array = []) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.rng.seed = 11
	f.forced_events = forced
	f.build()
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies + f.event_enemies:
		e.free()
	f.free()


func test_the_valley_winds() -> void:
	var l := SaltmereFlats.make_layout()
	var f := SaltmereFlats.new()
	f.layout = l
	var cells := l.path(l.find("C")[0], l.find("E")[0], func(k: Vector2i) -> bool: return f._nav_blocked(k))
	# Straight up would be 40 cells; the valley makes you walk three times that.
	check(cells.size() > 110, "camp to gate is a long winding walk (%d cells)" % cells.size())
	f.free()


func test_chasms_need_their_bridges() -> void:
	var f := _field()
	var l := f.layout
	check(f.counts.get("chasm", 0) >= 20, "two chasms (%d cells)" % f.counts.get("chasm", 0))
	var start := l.find("C")[0]
	var bridges: Array = []
	for b in l.find("="):
		if f._chasm_cell(b):
			bridges.append(b)
	eq(bridges.size(), 4, "two two-cell bridges over chasms")
	var no_chasm_bridges := func(k: Vector2i) -> bool: return f._nav_blocked(k) or k in bridges
	check(l.path(start, l.find("E")[0], no_chasm_bridges).is_empty(), "no way round the chasms")
	# The ravine drops away under the bridge; the meadow beside it doesn't.
	var b0 := l.center_v(bridges[0])
	check(f.height_at(b0.x, b0.z) < -6.0, "the chasm is deep under the bridge (%.1f m)" % f.height_at(b0.x, b0.z))
	var meadow := l.center(9, 31)
	check(f.height_at(meadow.x, meadow.z) < 0.1, "the meadow is level")
	_free(f)


func test_events_roll_seven_different_kinds() -> void:
	var seen := {}
	for sd in [1, 2, 3, 4, 5]:
		var f := SaltmereFlats.new()
		f.rng.seed = sd
		f.build()
		eq(f.events.size(), FieldArea.EVENTS_PER_TRIP, "seven events a trip")
		var kinds := {}
		for ev in f.events:
			kinds[ev.kind] = true
			seen[[sd, ev.cell]] = ev.kind
			check(not ev.fired, "nothing happens until you come near")
		eq(kinds.size(), FieldArea.EVENTS_PER_TRIP, "all different")
		_free(f)
	var layouts := {}
	for k in seen:
		layouts[k[0]] = layouts.get(k[0], "") + "%s%s" % [k[1], seen[k]]
	check(layouts.values().size() > 1 and layouts[1] != layouts[2] or layouts[2] != layouts[3],
		"different trips roll different events")


func test_each_event_kind() -> void:
	var f := _field([&"meteor", &"elite", &"rockslide", &"traveler"])
	var pc := _player()
	eq(f.events.size(), 4, "forced: one per spot")
	var said := []
	f.field_event.connect(func(k, t, _at): said.append([k, t]))
	# The Elite's pack is there from the start, led by an Elite, apart from the regular packs.
	check(f.event_enemies.size() >= 2 and f.event_enemies[0].variant == Enums.Variant.ELITE, "an Elite-led pack")
	for e in f.event_enemies:
		check(not e in f.pack_enemies, "kept apart from the regular packs")
	# The rockslide is a drop-in ambush that doesn't lock anything.
	eq(f.event_triggers.size(), 1, "the rockslide's trigger")
	check(not f.event_triggers[0].seals and f.event_triggers[0].waves.size() == 2, "two waves, no gates")
	eq(f.triggers.size(), 1, "the pass ambush is still the only regular one")
	for ev in f.events:
		f.fire_event(ev)
		f.fire_event(ev)
	eq(said.size(), 4, "each event speaks once")
	# The meteor lands as a rich bloom.
	eq(f.event_blooms.size(), 1, "a meteor bloom")
	check(not f.event_blooms[0].enabled, "out of reach until the shower has ended and its crust is broken (step 513)")
	var sky: StarShower = f.events.filter(func(e): return e.kind == &"meteor")[0].shower
	for i in 200:
		sky.tick(0.05, [])
	for i in StarShower.CRUST_HITS:
		sky.crust.strike()
	var got := []
	f.bloom_harvested.connect(func(_b, _p, n): got.append(n))
	f.event_blooms[0].interact(pc)
	check(got.size() == 1 and got[0] >= 30, "worth more than a bloom (%s)" % [got])
	check(not f.event_blooms[0] in f.blooms, "and not counted with the regular blooms")
	# The traveller gives disks, once.
	var trav: Dictionary = f.events.filter(func(e): return e.kind == &"traveler")[0]
	check(not trav.node.enabled, "not while the pack has them cornered")
	for e in trav.enemies:
		e.hp = 0.0
	FieldEventKit.tick(f, trav, 0.1)
	var before: int = pc.progress.inventory.disk_counts.get(&"hp_disk_a", 0)
	trav.node.interact(pc)
	trav.node.interact(pc)
	eq(pc.progress.inventory.disk_counts.get(&"hp_disk_a", 0), before + 2, "two HP disks, once")
	check(said[-1][0] == &"gift", "and says so")
	pc.free()
	_free(f)


## Knocked back through a gate as it slams: the sealed room resets rather than lock you out.
func test_a_sealed_room_resets_when_nobody_is_inside() -> void:
	var l := AmbushRoomState.new(1)
	check(not l.occupancy(5.0, false), "an idle room never resets")
	l.player_entered()
	check(not l.occupancy(1.0, false), "a moment outside is forgiven")
	check(not l.occupancy(0.1, true), "coming back in")
	check(not l.occupancy(1.5, false), "restarts the grace")
	check(l.occupancy(1.0, false), "two seconds with nobody in: reset")
