extends TestCase


func test_roster_has_all_five_roles_covered() -> void:
	var roles := {}
	for k in SliceContent.ENEMIES:
		var d: Dictionary = SliceContent.ENEMIES[k]
		check(d.has("role") and d.has("element") and d.stats.size() == 7 and d.growth.size() == 7, "%s is complete" % k)
		roles[d.role] = true
	eq(SliceContent.ENEMIES.size(), 41)   # step 67: + Warden, Mender; step 125: + Sporewing, Hollowstump; step 126: + Bogmarshal; step 127: + Gloomtoad, Leechling; step 128: + Rootstalker; step 222: + Voltoad, Splicerling, Cablestalker; step 221: + Sentry, Bulwark; step 225: + Overseer, Guard Drone, Repair Drone; step 289: + Brood Frog; step 305: + Dawn Lion, Tidemoth, Starstag; step 304: + Aurorawing, Zenith Marshal, Starmote; step 311: + Cloudmaw, Starshell Sentinel, Skyrake
	for r in ["melee", "caster", "ranged", "support", "commander"]:
		check(roles.has(r), "role %s exists" % r)


func test_trait_counts_by_rank() -> void:
	var r := rng()
	eq(EliteTraits.roll(r, Enums.Variant.NORMAL).size(), 0)
	eq(EliteTraits.roll(r, Enums.Variant.RARE).size(), 0)
	eq(EliteTraits.roll(r, Enums.Variant.ELITE).size(), 1)
	for i in 200:
		var t := EliteTraits.roll(r, Enums.Variant.SUPER_ELITE)
		eq(t.size(), 2)
		check(t[0] != t[1], "super elite traits are distinct")


func test_every_trait_can_roll() -> void:
	var r := rng(7)
	var seen := {}
	for i in 500:
		for t in EliteTraits.roll(r, Enums.Variant.ELITE):
			seen[t] = true
	eq(seen.size(), EliteTraits.Trait.size())


func test_shielded_math() -> void:
	# 100 damage into a 200 shield: 50 taken, 50 absorbed.
	eq(EliteTraits.shielded_hit(100, 200), [50.0, 150.0])
	# 100 damage into a 30 shield: 50 taken + 20 overflow, shield breaks.
	eq(EliteTraits.shielded_hit(100, 30), [70.0, 0.0])
	eq(EliteTraits.shielded_hit(100, 0), [100.0, 0.0])


func test_barrier_absorb() -> void:
	eq(Combatant.absorb(40, 100), [0.0, 60.0])
	eq(Combatant.absorb(150, 100), [50.0, 0.0])
	eq(Combatant.absorb(40, 0), [40.0, 0.0])


func test_line_and_circle_hit_shapes() -> void:
	var start := Vector3.ZERO
	var dir := Vector3(0, 0, -1)
	check(AttackTelegraph.point_in_line(Vector3(0, 0, -5), start, dir, 10, 2), "on the line")
	check(AttackTelegraph.point_in_line(Vector3(0.9, 0, -5), start, dir, 10, 2), "inside the width")
	check(not AttackTelegraph.point_in_line(Vector3(1.5, 0, -5), start, dir, 10, 2), "outside the width")
	check(not AttackTelegraph.point_in_line(Vector3(0, 0, 1), start, dir, 10, 2), "behind the start")
	check(not AttackTelegraph.point_in_line(Vector3(0, 0, -11), start, dir, 10, 2), "past the end")
	check(AttackTelegraph.point_in_line(Vector3(0, 0, -10.2), start, dir, 10, 2, 0.3), "margin")
	check(AttackTelegraph.point_in_circle(Vector3(1, 5, 1), Vector3.ZERO, 1.5), "height ignored")
	check(not AttackTelegraph.point_in_circle(Vector3(2, 0, 0), Vector3.ZERO, 1.5), "outside circle")


func test_room_seals_once_and_runs_waves() -> void:
	var room := AmbushRoomState.new(3)
	eq(room.tick(1.0, 0), [], "idle rooms do nothing")
	check(room.player_entered(), "entering seals")
	check(not room.player_entered(), "can't seal twice")
	eq(room.tick(1.0, 0), ["spawn_wave:0"])
	eq(room.tick(0.1, 4), [], "enemies alive: wait")
	eq(room.tick(0.1, 0), [], "wave down: short pause first")
	eq(room.tick(2.0, 0), ["spawn_wave:1"])
	room.tick(0.1, 0)
	eq(room.tick(2.0, 0), ["spawn_wave:2"])
	eq(room.tick(0.1, 3), [])
	eq(room.tick(0.1, 0), ["cleared"])
	eq(room.state, AmbushRoomState.State.CLEARED)
	check(not room.player_entered(), "cleared rooms stay open")
	eq(room.tick(5.0, 0), [])


func test_room_waits_for_pending_spawns() -> void:
	# The room node counts enemies still dropping in as alive, so a wave can't "clear" early.
	var room := AmbushRoomState.new(1)
	room.player_entered()
	room.tick(1.0, 0)
	eq(room.tick(0.1, 2), [], "2 pending spawns count as alive")
	eq(room.tick(0.1, 0), ["cleared"])


func test_wall_segments_leave_door_gaps() -> void:
	var segs := LevelGeometry.wall_segments(20.0, [0.0], 4.0)
	eq(segs, [[-10.0, -2.0], [2.0, 10.0]])
	eq(LevelGeometry.wall_segments(20.0, [], 4.0), [[-10.0, 10.0]])
	eq(LevelGeometry.wall_segments(20.0, [-5.0, 5.0], 2.0).size(), 3)


## What a Warcaller, the Astrarch or the Sovereign has in the air outlives them: it still lands, and nobody is called.
func test_a_throw_lands_after_its_thrower_is_gone() -> void:
	for gone in [false, true]:
		var who := Enemy.new()
		var ball := Node3D.new()
		var land := Enemy.landing(ball, who, &"set_meta", [&"landed", true])
		if gone:
			who.free()
		land.call()
		check(ball.is_queued_for_deletion(), "cleared away (thrower gone: %s)" % gone)
		if not gone:
			check(who.has_meta(&"landed"), "a living thrower hears of it")
			who.free()
