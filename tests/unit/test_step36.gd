extends TestCase
## Step 36: emergence (GDD 17 D). SpawnStyle's tells, sounds and punish windows; a burrow bumping
## you aside and never coming out inside you; rooms counting what is still climbing out; pods,
## vents and reinforcements; the mimic's etiquette; the Warcaller's horn; and where the field and
## the Spire use them.

const FAR := Vector3(900, 0, 900)   # away from anything other tests left in the tree


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


## A make-callable that builds a Gristlehop where it's told and remembers it.
func _maker(out: Array, kind: String = "Gristlehop") -> Callable:
	return func(at: Vector3) -> Enemy:
		var e := Enemy.new()
		e.setup(kind, 3, Enums.Variant.NORMAL, 5)
		_root().add_child(e)
		e.global_position = at
		out.append(e)
		return e


## Runs every emergence in the tree for `seconds`.
func _run(seconds: float, step: float = 0.05) -> void:
	var t := 0.0
	while t < seconds:
		for s in _tree().get_nodes_in_group("emerging"):
			if not s.is_queued_for_deletion():
				s._process(step)
		t += step


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for s in _tree().get_nodes_in_group("emerging"):
		s.free()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_every_style_is_told_and_heard() -> void:
	eq(SpawnStyle.STYLES.size(), 6, "drop, burrow, rise, hatch, unfold, swarm")
	for st in SpawnStyle.STYLES:
		check(float(SpawnStyle.TELL[st]) >= 0.6, "%s: a tell of at least 0.6 s" % st)
		if st != "drop":
			var p := float(SpawnStyle.PUNISH[st])
			check(p >= 0.5 and p <= 0.8, "%s: a 0.5-0.8 s punish window" % st)
			check(SfxSynth.SOUNDS.has(SpawnStyle.SOUND[st]), "%s: a sound of its own" % st)
	near(float(SpawnStyle.TELL.burrow) - SpawnStyle.RIPPLE, 0.8, 0.001, "the burrow's red circle fills in 0.8 s")
	near(float(SpawnStyle.TELL.rise), 1.0, 0.001, "the rise's in 1.0 s")
	near(SpawnStyle.STREAM_GAP, 0.3, 0.001, "a vent lets one out every 0.3 s")
	for name in ["burrow_rumble", "burrow_burst", "rise_crack", "hatch_crack", "mimic_breath", "vent_rattle"]:
		var a := SfxSynth.render(name, 0)
		var b := SfxSynth.render(name, 3)
		var diff := 0.0
		for i in a.size():
			diff += absf(a[i] - b[i])
		check(diff / a.size() > 0.003, "%s: variants aren't copies" % name)
		check(Sfx.PRIORITY.has(Sfx.group_of(name)), "%s has a voice priority" % name)
	check(CreatureModel.KEYS.has("emerge"), "an emerge action for every creature")


func test_burrow_bumps_you_and_comes_out_beside_you() -> void:
	var pc := _player(FAR)
	var made: Array = []
	var s := SpawnStyle.start(_root(), "burrow", FAR, _maker(made))
	eq(s.owed(), 1, "it owes its enemy while the tell runs")
	var hp := pc.hp
	_run(1.0)
	eq(made.size(), 0, "nothing before the tell is over")
	_run(0.3)
	eq(made.size(), 1, "then it bursts up")
	check(pc.hp < hp and pc.hp >= hp - pc.max_hp * 0.05, "standing on it: a small bump (%.0f -> %.0f)" % [hp, pc.hp])
	check(pc._shove.length() > 1.0, "and you're pushed aside")
	var e: Enemy = made[0]
	var d := _flat(e.global_position, FAR)
	check(d >= 0.9 and d <= 1.01, "it comes out within 1 m of its spot, not inside you (%.2f)" % d)
	check(e.is_emerging(), "climbing out: it can't act yet")
	eq(s.owed(), 0, "nothing more owed")
	var before := e.hp
	e.receive({"damage": 5, "crit": false, "blocked": false})
	check(e.hp < before, "but it can be hit")
	for i in 4:
		e._physics_process(0.1)
	check(e.is_emerging(), "still in its punish window at 0.4 s")
	for i in 3:
		e._physics_process(0.1)
	check(not e.is_emerging(), "free to act after %.2f s" % SpawnStyle.PUNISH.burrow)
	_free(made + [pc])


## Step 443: a wall beside a corridor. The free spot a metre aside lay inside it, and the enemy fell out of the world.
## The unit runner never steps the physics, so this corridor (5 m wide, walls beyond) is told, not built; the real rooms are
## walked by tools/spawn_spots.gd.
class Corridor extends SpawnStyle:
	var mid := 0.0
	func standable(at: Vector3) -> bool:
		return absf(at.x - mid) <= 2.1
	func _in_sight(_at: Vector3) -> bool:
		return true


func test_nothing_comes_out_inside_a_wall_or_off_the_floor() -> void:
	var at := FAR + Vector3(300, 0, 0)
	var sp := Corridor.new()
	sp.mid = at.x
	_root().add_child(sp)
	for x in [-2.0, -1.0, 0.0, 1.0, 2.0]:   # where the player stands across the corridor
		var pc := _player(at + Vector3(x, 0, 0))
		for off in [-3.4, -2.0, -0.4, 0.0, 0.4, 2.0, 3.4]:   # and where it was meant to come out, walls and beyond included
			var spot := sp._free_spot(at + Vector3(off, 0, 0.1))
			check(sp.standable(spot) and sp._clearance(spot) > 0.5,
				"player at %.1f, meant for %.1f: comes out at %.2f, %.2f m from the player" % [x, off, spot.x - at.x, sp._clearance(spot)])
		pc.free()
	sp.free()


func test_an_enemy_that_fell_is_put_back() -> void:
	var at := FAR + Vector3(600, 0, 0)
	var pc := _player(at)
	var made: Array = []
	var e: Enemy = _maker(made).call(at + Vector3(4, 0, 0))
	e.target = pc
	e.global_position = at + Vector3(4, -Enemy.FELL_FOR + 1.0, 0)
	e._mind_the_floor()
	check(e.global_position.y < -5.0, "a short drop is its own business")
	e.global_position.y = at.y - 5000.0
	e._mind_the_floor()
	check(_flat(e.global_position, at) < 1.0 and absf(e.global_position.y - at.y) < 1.0, "never stood anywhere: back beside its target")
	e._footing = at + Vector3(7, 0, 0)
	e.global_position.y = at.y - 5000.0
	e._mind_the_floor()
	check(_flat(e.global_position, e._footing) < 0.1 and absf(e.global_position.y - at.y) < 1.0, "back where it last stood")
	_free(made + [pc])


func test_rooms_wait_for_what_is_still_emerging() -> void:
	var pc := _player(FAR)
	var room := AmbushRoom.new()
	room.room_id = &"t36"
	room.seals = false
	room.build_geometry = false
	room.size = Vector2(12, 12)
	room.waves = [[{"kind": "Gristlehop", "count": 2, "style": "burrow"}]]
	room.position = FAR
	_root().add_child(room)
	room._physics_process(0.1)   # stepped in
	for i in 10:
		room._physics_process(0.1)
	eq(room.logic.wave_index, 0, "the wave started")
	eq(room.pending(), 2, "two on their way")
	eq(room.alive(), 2, "and they count as alive")
	var spots: Array = []
	for s in _tree().get_nodes_in_group("emerging"):
		if s.room == room.group_name():
			spots.append(s.global_position)
	eq(spots.size(), 2)
	check(spots.any(func(p): return _flat(p, FAR) < 0.1), "the first burrows up where you stand")
	check(spots.any(func(p): return _flat(p, FAR) > 2.5), "the other comes up around you")
	_run(1.6)
	var es := _tree().get_nodes_in_group(room.group_name())
	eq(es.size(), 2, "both out, in the room's group")
	eq(room.pending(), 0)
	for e in es:
		e.hp = 0.0
	room._physics_process(0.1)
	check(room.is_cleared(), "cleared once they're down")
	_free(es + [room, pc])


func test_pods_wait_pulse_and_hatch() -> void:
	var pc := _player(FAR + Vector3(30, 0, 0))
	var room := AmbushRoom.new()
	room.room_id = &"t36n"
	room.seals = false
	room.build_geometry = false
	room.size = Vector2(16, 16)
	room.waves = [[{"kind": "Gristlehop", "count": 3, "style": "hatch", "at": Vector3(4, 0, 4)}]]
	room.position = FAR
	_root().add_child(room)
	var nest: SpawnStyle = room._nests.get("w0_0")
	check(nest != null and nest.is_waiting(), "the pods stand there from the start")
	near(_flat(nest.global_position, FAR + Vector3(4, 0, 4)), 0.0, 0.01, "where the wave says")
	eq(nest.owed(), 0, "waiting pods owe nothing yet")
	nest._breath = 0.0
	nest._process(0.5)
	var far_rate := nest._breath
	pc.global_position = FAR + Vector3(4, 0, 6)
	nest._breath = 0.0
	nest._process(0.5)
	check(nest._breath > far_rate * 2.5, "they pulse faster as you come near")
	pc.global_position = FAR
	for i in 12:
		room._physics_process(0.1)
	eq(nest.owed(), 3, "the wave releases them")
	_run(1.0)
	var es := _tree().get_nodes_in_group(room.group_name())
	eq(es.size(), 3, "a small swarm spills out")
	check(es.all(func(e): return _flat(e.global_position, nest.global_position) <= 1.0 + SpawnStyle.FREE + 0.01), "out of the pods")
	_free(es + [room, pc])


func test_a_vent_lets_them_out_one_at_a_time() -> void:
	var pc := _player(FAR + Vector3(20, 0, 0))
	var made: Array = []
	SpawnStyle.start(_root(), "swarm", FAR, _maker(made), 3)
	_run(0.95)
	eq(made.size(), 1, "the first as the rattle ends")
	_run(0.31)
	eq(made.size(), 2, "then one every 0.3 s")
	_run(0.31)
	eq(made.size(), 3)
	_free(made + [pc])


func test_reinforcements_join_mid_fight() -> void:
	var pc := _player(FAR)
	var room := AmbushRoom.new()
	room.room_id = &"t36r"
	room.seals = false
	room.build_geometry = false
	room.size = Vector2(20, 20)
	room.waves = [[{"kind": "Gristlehop", "count": 2}]]
	room.reinforcements = [{"wave": 0, "down": 0.5, "style": "swarm", "at": Vector3(6, 0, -6),
		"entries": [{"kind": "Gristlehop", "count": 2}]}]
	room.position = FAR
	_root().add_child(room)
	eq(room._vents.size(), 1, "the vent is in the floor from the start")
	for i in 11:
		room._physics_process(0.1)
	_run(1.2)
	var es := _tree().get_nodes_in_group(room.group_name())
	eq(es.size(), 2, "the wave is in")
	room._physics_process(0.1)
	eq(room.pending(), 0, "no reinforcements yet")
	es[0].hp = 0.0
	room._physics_process(0.1)
	eq(room.pending(), 2, "half the wave down: the vent starts to rattle")
	es[1].hp = 0.0
	room._physics_process(0.1)
	check(not room.is_cleared(), "the room waits for them")
	_run(1.6)
	eq(_tree().get_nodes_in_group(room.group_name()).filter(func(e): return not e.is_dead()).size(), 2, "two more")
	room._physics_process(0.1)
	eq(room.pending(), 0, "only once")
	_free(_tree().get_nodes_in_group(room.group_name()) + [room, pc])


func test_mimic_etiquette() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var made: Array = []
	var dropped: Array = []
	var m := SpawnStyle.lurk(_root(), "unfold", FAR, _maker(made, "Rustcarapace"))
	m.loot = func(at: Vector3): dropped.append(at)
	m._process(0.5)
	check(m.is_waiting(), "it sits there like a chest")
	var y0: float = m._prop.scale.y
	m._process(0.5)
	check(absf(m._prop.scale.y - y0) > 0.001, "but it breathes (the tell you can learn)")
	pc.global_position = FAR + Vector3(2.0, 0, 0)
	m._process(0.05)
	check(not m.is_waiting() and m.owed() == 1, "come close to open it and it twitches")
	_run(1.1)
	eq(made.size(), 1, "then it unfolds")
	check(made[0].is_emerging(), "with a punish window")
	made[0].receive({"damage": 99999, "crit": false, "blocked": false})
	eq(dropped.size(), 1, "it drops what the chest held")
	_free(made + [pc])


func test_horn_reinforcements_emerge_and_fizzle_with_their_commander() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var c := Enemy.new()
	c.setup("Warcaller", 5, Enums.Variant.NORMAL, 7)
	_root().add_child(c)
	c.global_position = FAR
	var call: Array = EnemyProfiles.of("Warcaller").horn_call
	eq(call[0].style, "burrow", "the horn's wave burrows up")
	var got: Array = []
	c.summoned.connect(func(e): got.append(e))
	var sp: Array = c.call_reinforcements()
	eq(sp.size(), 2, "two Gristlehops")
	check(sp.all(func(s): return _flat(s.global_position, FAR) >= 1.9 and _flat(s.global_position, FAR) <= 3.6), "round the squad")
	_run(1.8)
	eq(got.size(), 2, "they come out and are announced (so they're tracked)")
	check(got.all(func(e): return e.is_emerging()), "climbing out")
	# A second call, and the commander falls during the tell: nothing comes.
	var sp2: Array = c.call_reinforcements()
	_run(0.3)
	c.free()
	_run(1.8)
	check(sp2.all(func(s): return not is_instance_valid(s) or s.owed() == 0), "they fizzle with their commander")
	eq(got.size(), 2, "and never come out")
	_free(got + [pc])


func test_field_trip_zone_and_burrow_event() -> void:
	check(&"burrow" in own(FieldArea.new()).event_kinds(), "a burrow ambush field event")
	var forced: Array = [&"meteor", &"elite", &"rockslide", &"traveler", &"burrow"]
	var f := SaltmereFlats.new()
	f.rng.seed = 11
	f.forced_events = forced
	f.build()
	eq(f.layout.find("e").size(), 9, "nine event spots")
	eq(f.layout.find("z").size(), 1, "a trip zone on the lake path")
	eq(f.trip_zones.size(), 1)
	var styles: Array = []
	for entry in f.trip_zones[0].waves[0]:
		styles.append(entry.style)
	check("rise" in styles and "burrow" in styles, "Mirebulbs rise, a Gristlehop burrows")
	check(f._on_track(f.layout.find("z")[0].x, f.layout.find("z")[0].y), "the zone lies on the track")
	var burrow: Dictionary = f.events.filter(func(ev): return ev.kind == &"burrow")[0]
	var r: AmbushRoom = burrow.node
	check(r.waves[0].all(func(e): return e.style == "burrow"), "the event's diggers burrow")
	check(r in f.event_triggers, "it's an event trigger")
	check(not f.open_at(f.layout.center_v(Vector2i(0, 0))), "rock isn't ground to come out of")
	check(f.open_at(f.layout.center_v(f.layout.find("z")[0])), "the track is")
	f.free()


func test_spire_ambushes_emerge() -> void:
	var d := DrownedSpire.new()
	d._build()
	var styles := {}
	for t in d.triggers:
		for w in t.waves:
			for entry in w:
				styles[entry.get("style", "drop")] = true
	check(styles.has("burrow") and styles.has("rise"), "burrow and rise path ambushes in the corridors")
	var b: AmbushRoom = d.rooms.filter(func(r): return r.room_id == &"b")[0]
	eq(b.reinforcements.size(), 1, "Ambush B gets mid-fight reinforcements")
	eq(b.reinforcements[0].style, "swarm", "out of a vent")
	var side: AmbushRoom = d.rooms.filter(func(r): return r.room_id == &"side")[0]
	check(side.waves[1].any(func(e): return e.get("style", "") == "hatch"), "the side room is a nest")
	check(side.emergence_spots().size() == 1 and b.emergence_spots().size() == 1, "dressing keeps clear of pods and vents")
	d.free()
