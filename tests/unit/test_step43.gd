extends TestCase
## Step 43: the hunt (GDD 09 Field events): a named Rare roams the field a quarter of trips,
## leaving a trail on the map where you've explored; run it down for a heart-shard.


func _field(hunt: int, seed_value: int = 7) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.rng.seed = seed_value
	f.forced_hunt = hunt
	f.build()
	return f


func test_quarter_of_trips_roll_a_hunt() -> void:
	eq(FieldArea.HUNT_CHANCE, 0.25)
	var hunts := 0
	var f := _field(0)
	f.forced_hunt = -1
	for s in 40:   # one field, forty rolls: building it is the slow part
		f.rng.seed = s
		f._roll_hunt()
		if f.hunt:
			hunts += 1
			f.hunt.free()
			f.hunt = null
	f.free()
	check(hunts >= 4 and hunts <= 18, "about a quarter of trips have a hunt (%d of 40)" % hunts)
	var none := _field(0)
	check(none.hunt == null, "forced off: no hunt")
	none.free()


func test_the_quarry() -> void:
	var f := _field(1)
	var e := f.hunt
	check(e != null, "forced on: a quarry")
	eq(e.variant, Enums.Variant.RARE, "a Rare")
	check(e.title in FieldArea.HUNT_NAMES and e.display_name().begins_with(e.title), "with a name")
	check(e.kind in FieldArea.HUNT_KINDS, "one of the hunt kinds")
	check(e.reward_mult >= FieldArea.HUNT_REWARD, "double rewards")
	check(e._dormant() and e.roam_next.is_valid(), "it roams while it hasn't seen you")
	check(not (e in f.event_enemies) and not (e in f.pack_enemies), "it belongs to no pack or event")
	var home := f.arrival_point()
	check(Vector2(e.position.x - home.x, e.position.z - home.z).length() >= FieldArea.HUNT_FROM_HOME - 0.1,
		"it starts well away from the portal home")
	var leg: Array[Vector3] = e.roam_next.call()
	check(not leg.is_empty(), "it always has somewhere to go")
	for p in leg:
		check(f.open_at(p), "its legs keep to open ground")
	f.free()


func test_roaming_leaves_a_trail_and_kill_pays() -> void:
	var f := _field(1)
	var e := f.hunt
	var root := (Engine.get_main_loop() as SceneTree).root
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = Vector3(5000, 0, 5000)   # far off: it keeps roaming
	f.remove_child(e)
	root.add_child(e)
	e.global_position = Vector3(0, 0, 0)
	e.target = pc
	var path: Array[Vector3] = [Vector3(30, 0, 0)]
	e.roam_next = func() -> Array[Vector3]: return path.duplicate()
	for i in 60:
		e._sentry(0.1)
	check(e.trail.size() >= 2, "it leaves a trail as it goes")
	check(e._roam_path.size() == 1, "following its leg")
	check(e._home.distance_to(e.global_position) < 0.01, "home moves with it (a chase that gives up ends here)")
	root.remove_child(e)
	f.add_child(e)
	var got := []
	f.field_event.connect(func(k, _t, _a): got.append(k))
	e.died.emit(e)
	var b: AetherBloom = f.hunt_shard
	check(b != null and b.get_parent() == f, "a heart-shard where it fell")
	check(b.shards >= FieldArea.HUNT_SHARDS.x and b.shards <= FieldArea.HUNT_SHARDS.y, "a rich one")
	check(&"hunt_done" in got, "and a message")
	check(f.hunt == null, "the hunt is over")
	f.free()
	pc.free()
