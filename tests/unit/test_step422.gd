extends TestCase
## Step 422 (GDD 20 Biomes): the Lantern Deep's three biomes and their hazards. A cave's biome comes from its depth, the
## approved look stays untouched, hazards keep off the beetle's road, and what falls from the roof warns first.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_biomes_follow_the_depth_and_leave_the_approved_look_alone() -> void:
	eq([1, 4, 5, 8, 9, 12].map(func(d: int) -> StringName: return DeepBiome.at(d)), [DeepBiome.WORKINGS, DeepBiome.WORKINGS,
		DeepBiome.CRYSTAL, DeepBiome.CRYSTAL, DeepBiome.FOSSIL, DeepBiome.FOSSIL], "four depths each")
	for t: Dictionary in [DeepBiome.SWAP, DeepBiome.ROCK, DeepBiome.FLOOR]:
		check(t[DeepBiome.WORKINGS].is_empty(), "the Flooded Workings change nothing")
	check(DeepBiome.AIR[DeepBiome.WORKINGS].is_empty() and DeepBiome.GROWTH[DeepBiome.WORKINGS].is_empty(), "nor their air")
	for b: StringName in DeepBiome.NAMES:
		check(DeepBiome.ABOUT.has(b) and DeepHazards.PAIR[b].size() == 2, "%s has its words and its pair" % b)
		for id: StringName in DeepBiome.SWAP[b]:
			check(id in DeepKit.PIECES, "%s is a mine piece" % id)
			for to: StringName in DeepBiome.SWAP[b][id][0]:
				check(to in DeepKit.PIECES and DeepKit.has(to), "%s is built" % to)
	eq(DeepKit.biome, DeepBiome.WORKINGS, "no cave leaves its stone behind")


func test_hazards_keep_off_the_road_and_away_from_what_you_stop_for() -> void:
	var first := DeepSegment.new()
	first.prepare(DeepMap.first())
	check(first.hazards.is_empty(), "the first trip teaches the dark, not the floor")
	first.free()
	var seen := {}
	var least := 99
	for n in 72:
		var depth := 1 + n % 16
		var m := DeepMap.make(n * 6151 + 5, depth)
		var s := DeepSegment.new()
		s.prepare(m)
		var who := "seed %d depth %d" % [m.seed, depth]
		least = mini(least, s.hazards.size())
		for h in s.hazards:
			seen[h.what] = int(seen.get(h.what, 0)) + 1
			check(h.what in DeepHazards.PAIR[DeepBiome.at(depth)], who + ": %s belongs here" % h.what)
			for p in DeepHazards.rim(h.what, h.at, h.along):
				check(s.road.get_closest_point(p).distance_to(p) >= DeepHazards.ROAD, who + ": %s leaves the road clear" % h.what)
				check(s.rock.edge_distance(p.x, p.z) < 0.0, who + ": %s is on open floor" % h.what)
			for q: Array in m.pieces:
				if q[0] in ["crook_lamp", "seam_a", "seam_b", "seam_c", "glowmoss"]:
					check(s.spot(q[1], q[2]).distance_to(h.at) > DeepHazards.REACH[h.what].x + 1.0, who + ": you can work at the %s" % q[0])
			check(s.place(m.stead).distance_to(h.at) > 10.0 and s.place(m.arrive).distance_to(h.at) > 11.0, who + ": not at either end")
		if n < 6:
			var again := DeepSegment.new()
			again.prepare(DeepMap.make(m.seed, depth))
			eq(var_to_str(again.hazards), var_to_str(s.hazards), who + ": the same cave, the same hazards")
			again.free()
		s.free()
	eq(seen.size(), 8, "all eight turn up: %s" % seen)
	check(least >= 2, "no cave is without (fewest %d)" % least)


func test_a_fall_shows_its_ring_before_it_lands_and_hits_once() -> void:
	for k in [DeepFall.Kind.CRYSTAL, DeepFall.Kind.ROCK]:
		var f := DeepFall.make(k, Vector3.ZERO)
		var pc := _player()
		pc.position = f.marks[0]
		f.advance(f.warn_at(0) + 0.02, [pc])
		eq(f.look(), &"warn", "the ring closes first")
		f.advance(DeepFall.WARN - 0.1, [pc])
		eq(pc.hp, pc.max_hp, "nothing until it lands")
		f.advance(0.1, [pc])
		near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, DeepFall.SHARE[k], Enums.Element.GROUND), 0.5, "its share of max HP")
		var hp := pc.hp
		f.advance(0.2, [pc])
		eq(pc.hp, hp, "once")
		var out := _player()
		out.position = f.marks[0] + Vector3(DeepFall.RADIUS[k] + 0.2, 0, 0)
		var g := DeepFall.make(k, Vector3.ZERO)
		for i in 300:
			g.advance(1.0 / 30.0, [out])
		eq(out.hp, out.max_hp, "past the ring is safe, the whole cycle through")
		# A cave that starts it mid-warning must not drop what nobody saw coming.
		var late := DeepFall.make(k, Vector3.ZERO, 0.0, f.land_at(0) - 0.1)
		var sly := _player()
		sly.position = late.marks[0]
		late.advance(0.2, [sly])
		eq(sly.hp, sly.max_hp, "no landing without its warning")
		for n: Object in [f, g, late, pc, out, sly]:
			n.free()


func test_a_fall_never_kills_from_health_and_hard_shortens_only_the_quiet() -> void:
	var f := DeepFall.make(DeepFall.Kind.CRYSTAL, Vector3.ZERO, 0.0, 0.0, Enums.Mode.NIGHTMARE)
	var pc := _player()
	pc.hp = pc.max_hp * 0.16
	f.advance(f.warn_at(0) + 0.01, [pc])
	f.advance(DeepFall.WARN, [pc])
	check(pc.hp >= 1.0 and not pc.is_dead(), "it leaves you standing")
	check(f.rest() < DeepFall.REST, "less quiet")
	near(f.land_at(0) - f.warn_at(0), DeepFall.WARN, 0.001, "the same warning")
	check(Minimap.HAZARD_KINDS.has(f.map_kind()) and Minimap.HAZARD_MARKS.has(f.map_kind()), "on the map, with a mark of its own")
	f.free()
	pc.free()


func test_a_round_mire_holds_you_only_where_you_see_it() -> void:
	var m: FloorHazard = DeepHazards.build({"what": DeepHazards.MIRE, "at": Vector3.ZERO, "along": 0.0, "offset": 0.0})[0]
	var h := m.size * 0.5
	check(m.covers(Vector3(h.x * 0.95, 0, 0)) and m.covers(Vector3(0, 0, h.y * 0.95)), "to its edges")
	check(not m.covers(Vector3(h.x * 0.9, 0, h.y * 0.9)), "but not in corners it does not have")
	m.free()
