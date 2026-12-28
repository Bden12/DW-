extends TestCase
## Step 53: ambience beds, one-shots and stingers (docs/audio/README.md, "Ambience and stingers").

const SCALE := 0.4


func _peak(b: PackedFloat32Array) -> float:
	var p := 0.0
	for x in b:
		p = maxf(p, absf(x))
	return p


func _rms(b: PackedFloat32Array, from: int, to: int) -> float:
	var s := 0.0
	for i in range(from, to):
		s += b[i] * b[i]
	return sqrt(s / maxf(to - from, 1))


func _scene_player() -> AmbiencePlayer:
	var p := AmbiencePlayer.new()
	p.audible = false
	return p


func test_every_bed_has_three_or_four_loops_and_shots() -> void:
	for area in AmbienceSynth.BEDS:
		var bed: Dictionary = AmbienceSynth.BEDS[area]
		check(bed.loops.size() >= 3 and bed.loops.size() <= 4, "%s has 3-4 loops" % area)
		check(bed.shots.size() >= 3, "%s has one-shots" % area)
		var lens := []
		for nm in bed.loops:
			check(not lens.has(bed.loops[nm].len), "%s/%s has its own length, so the seams drift" % [area, nm])
			lens.append(bed.loops[nm].len)
	check(AmbienceSynth.BEDS.camp.loops.has("portal"), "the Realm Portal hum is in the camp bed")
	check(AmbienceSynth.BEDS.flats.loops.has("river"), "the river is in the flats bed")


func test_loops_wrap_without_a_click_and_have_energy() -> void:
	for area in AmbienceSynth.BEDS:
		for nm in AmbienceSynth.BEDS[area].loops:
			var b := AmbienceSynth.loop(area, nm, SCALE)
			var p := _peak(b)
			check(p > 0.5 and p <= 0.81, "%s/%s is audible and doesn't clip (%.2f)" % [area, nm, p])
			var step := absf(b[0] - b[b.size() - 1])
			var typical := 0.0
			for i in range(1, 2000):
				typical = maxf(typical, absf(b[i] - b[i - 1]))
			check(step <= maxf(typical * 1.5, 0.05), "%s/%s ends where it starts (jump %.3f vs %.3f)" % [area, nm, step, typical])


func test_loops_of_a_bed_differ() -> void:
	for area in AmbienceSynth.BEDS:
		var names: Array = AmbienceSynth.BEDS[area].loops.keys()
		for i in names.size():
			for k in range(i + 1, names.size()):
				var a := AmbienceSynth.loop(area, names[i], SCALE)
				var b := AmbienceSynth.loop(area, names[k], SCALE)
				var diff := 0.0
				for s in range(0, mini(a.size(), b.size()), 7):
					diff += absf(a[s] - b[s])
				check(diff > 10.0, "%s: %s and %s are not the same sound" % [area, names[i], names[k]])


func test_shot_variants_differ_and_fade() -> void:
	for area in AmbienceSynth.BEDS:
		for nm in AmbienceSynth.BEDS[area].shots:
			var a := AmbienceSynth.shot(area, nm, 0)
			var b := AmbienceSynth.shot(area, nm, 1)
			eq(a.size(), int(AmbienceSynth.BEDS[area].shots[nm] * AmbienceSynth.RATE), "%s/%s length" % [area, nm])
			check(_peak(a) > 0.5 and _peak(a) <= 0.81, "%s/%s audible, no clip" % [area, nm])
			near(a[a.size() - 1], 0.0, 0.01, "%s/%s ends in silence" % [area, nm])
			var diff := 0.0
			for s in range(0, a.size(), 5):
				diff += absf(a[s] - b[s])
			check(diff > 1.0, "%s/%s variants differ" % [area, nm])


func test_stingers_render_and_fade() -> void:
	for nm in AmbienceSynth.STINGERS:
		var b := AmbienceSynth.stinger(nm)
		eq(b.size(), int(AmbienceSynth.STINGERS[nm] * AmbienceSynth.RATE), "%s length" % nm)
		check(_peak(b) > 0.8 and _peak(b) <= 0.91, "%s audible, no clip (%.2f)" % [nm, _peak(b)])
		near(b[b.size() - 1], 0.0, 0.01, "%s ends in silence" % nm)
		var n := b.size()
		check(_rms(b, n - n / 10, n) < _rms(b, 0, n / 3) * 0.5, "%s dies away" % nm)
	for nm in [&"ambush", &"cleared", &"boss_phase", &"level_up", &"evolution", &"chest"]:
		check(AmbienceSynth.STINGERS.has(nm), "stinger %s exists" % nm)


func test_streams_loop_only_for_beds() -> void:
	var w := AmbienceSynth.to_wav(AmbienceSynth.loop(&"spire", "hum", SCALE), true)
	eq(w.loop_mode, AudioStreamWAV.LOOP_FORWARD, "a bed loops")
	var s := AmbienceSynth.to_wav(AmbienceSynth.stinger(&"chest"), false)
	eq(s.loop_mode, AudioStreamWAV.LOOP_DISABLED, "a stinger plays once")


func test_zone_maps_to_area() -> void:
	eq(AmbiencePlayer.area_of("camp"), &"camp", "camp")
	eq(AmbiencePlayer.area_of("field"), &"flats", "field")
	eq(AmbiencePlayer.area_of("dungeon"), &"spire", "dungeon")
	eq(AmbiencePlayer.area_of("moon"), &"", "unknown")
	var own: Dictionary = RegionDef.gloamfen().sound   # step 557
	eq(AmbiencePlayer.area_of("field", own), &"fen", "Gloamfen's field")
	eq(AmbiencePlayer.area_of("dungeon", own), &"hollow", "Blightroot Hollow")
	eq(AmbiencePlayer.area_of("camp", own), &"camp", "the camp is the camp from any region")


func test_switching_logs_once_and_keeps_the_hold() -> void:
	var p := _scene_player()
	p.set_area(&"camp")
	p.tick(0.1)
	eq(p.area, &"camp", "the first area starts at once")
	p.set_area(&"camp")
	p.tick(0.5)
	eq(p.log.size(), 1, "the same area again is a no-op")
	p.set_area(&"flats")
	p.tick(1.0)
	eq(p.area, &"camp", "a switch inside the hold waits")
	p.tick(AmbiencePlayer.HOLD)
	eq(p.area, &"flats", "then it happens")
	eq(p.log.size(), 2, "one log line per switch")
	# Flicking across a door: only the last wish counts after the hold.
	p.set_area(&"spire")
	p.set_area(&"flats")
	p.tick(AmbiencePlayer.HOLD + 1.0)
	eq(p.area, &"flats", "going back before the hold ends cancels the move")
	eq(p.log.size(), 2, "and logs nothing")
	p.free()


func test_stingers_log_duck_and_limit() -> void:
	var p := _scene_player()
	check(p.stinger(&"chest"), "a stinger plays")
	check(not p.stinger(&"chest"), "not twice inside the gap")
	p.tick(AmbiencePlayer.STINGER_GAP + 0.1)
	check(p.stinger(&"chest"), "again after the gap")
	check(not p.stinger(&"nothing"), "unknown names are refused")
	check(p._duck > 0.9, "beds duck")
	p.tick(AmbiencePlayer.DUCK_SECONDS + 0.1)
	near(p._duck, 0.0, 0.001, "and recover")
	eq(p.log.filter(func(l): return l.kind == "stinger").size(), 2, "stingers are logged")
	p.free()


func test_river_follows_water() -> void:
	var dry := func(_p): return 0.0
	var wet := func(_p): return 1.0
	var bank := func(p: Vector3): return 1.0 if p.x > 2.0 else 0.0
	near(AmbiencePlayer.river_level(dry, Vector3.ZERO), 0.0, 0.001, "no water, no river")
	near(AmbiencePlayer.river_level(wet, Vector3.ZERO), 1.0, 0.001, "in water, full river")
	var half := AmbiencePlayer.river_level(bank, Vector3.ZERO)
	check(half > 0.2 and half < 1.0, "a bank is in between (%.2f)" % half)
	check(AmbiencePlayer.river_level(bank, Vector3(8, 0, 0)) > half, "closer is louder")


func test_buses_exist_and_send_to_master() -> void:
	var p := _scene_player()
	var root := Node.new()
	root.add_child(p)
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	for b in [AmbiencePlayer.BUS, AmbiencePlayer.STINGER_BUS]:
		var i := AudioServer.get_bus_index(b)
		check(i >= 0, "%s bus exists" % b)
		eq(AudioServer.get_bus_send(i), &"Master", "%s sends to Master" % b)
	GameSettings.path = "user://test_ambience_settings.cfg"
	GameSettings.set_value("ambience", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(AmbiencePlayer.BUS)), "the Ambience option mutes its bus")
	GameSettings.set_value("ambience", GameSettings.DEFAULTS.ambience)
	root.free()
