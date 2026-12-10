extends TestCase
## Step 22: each enemy kind has its own senses, leash, movement pattern, attacks and moves
## (EnemyProfiles, EnemyMoves, GDD 08 Behaviour).


const KINDS := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern", "Sluiceguard"]


func _enemy(kind: String) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 7)
	return e


func test_every_kind_has_a_profile() -> void:
	var patterns := {}
	for k in KINDS:
		check(EnemyProfiles.DATA.has(k), "%s has a profile" % k)
		var p := EnemyProfiles.of(k)
		for key in ["pattern", "sight", "cone", "hearing", "notice", "leash", "turn", "special", "special_range", "special_cd", "tell"]:
			check(p.has(key), "%s: %s set" % [k, key])
		check(p.hearing <= p.sight, "%s hears no further than it sees" % k)
		check(p.tell >= 0.6, "%s: specials are telegraphed long enough to read (%.2f)" % [k, p.tell])
		patterns[p.pattern] = true
	eq(patterns.size(), 5, "five movement patterns")
	check(EnemyProfiles.of("Stormwing").sight > EnemyProfiles.of("Rustcarapace").sight, "the flyer spots you further off than the beetle")
	check(EnemyProfiles.of("Rustcarapace").turn < EnemyProfiles.of("Gristlehop").turn * 0.5, "the beetle turns slowly (flank it)")
	eq(EnemyProfiles.of("Hexlantern").cone, 360.0, "the lantern sees all round")
	eq(EnemyProfiles.of("Sluiceguard").leash, 0.0, "the mini-boss never gives up")


func test_sight_cone_hearing_and_line() -> void:
	var p := EnemyProfiles.of("Gristlehop")
	var at := Vector3.ZERO
	var fwd := Vector3(0, 0, -1)
	check(EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, -6), 0.0, true), "sees you ahead")
	check(not EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, -6), 0.0, false), "not through a wall")
	check(not EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, -(p.sight + 1.0)), 0.0, true), "not past its sight")
	check(not EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, 6), 0.0, true), "not standing still behind it")
	check(not EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, 4), 0.5, true), "not creeping behind it")
	check(EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, 4), 4.0, false), "hears you running behind it, even round a corner")
	check(not EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, p.hearing + 1.0), 4.0, true), "out of earshot")
	check(EnemyProfiles.perceives(p, at, fwd, Vector3(0, 0, -(p.sight + 1.0)), 0.0, true, 1.2), "a sharper sentry sees further")
	var hx := EnemyProfiles.of("Hexlantern")
	check(EnemyProfiles.perceives(hx, at, fwd, Vector3(0, 0, 6), 0.0, true), "the lantern sees behind itself")


func test_leash() -> void:
	var p := EnemyProfiles.of("Mirebulb")
	var home := Vector3.ZERO
	check(not EnemyProfiles.past_leash(p, home, Vector3(3, 0, 0), Vector3(p.leash + 2.0, 0, 0)), "you ran off but it hasn't followed far yet")
	check(EnemyProfiles.past_leash(p, home, Vector3(p.leash * 0.6, 0, 0), Vector3(p.leash + 2.0, 0, 0)), "chased too far: gives up")
	check(not EnemyProfiles.past_leash(p, home, Vector3(p.leash, 0, 0), Vector3(p.leash - 1.0, 0, 0)), "you're still near home")
	check(not EnemyProfiles.past_leash(p, Vector3.INF, Vector3(99, 0, 0), Vector3(99, 0, 0)), "no home yet")
	check(not EnemyProfiles.past_leash(EnemyProfiles.of("Sluiceguard"), home, Vector3(50, 0, 0), Vector3(60, 0, 0)), "bosses never leash")



## A sealed ambush room's enemies never give up: one that walked home, healed and stood guard
## across the room would keep the gates shut for good (the bot stalled on it in room C).
func test_sealed_room_enemies_never_leash() -> void:
	var holder := Node3D.new()
	TestCase.tree.root.add_child(holder)
	var spawned: Array[Enemy] = []
	for seals in [true, false]:
		var room := AmbushRoom.new()
		room.seals = seals
		room.build_geometry = false
		room.enemy_spawned.connect(func(e): spawned.append(e))
		holder.add_child(room)
		room._materialize("Gristlehop", 5, Enums.Variant.NORMAL, Vector3.ZERO)
	eq(spawned.size(), 2)
	check(not spawned[0].can_leash, "dropped into a sealed room: no leash")
	check(spawned[1].can_leash, "a path ambush (no gates) still leashes")
	# Chased past its leash: the sealed room's one keeps fighting, the other gives up.
	var player := Combatant.new()
	player.add_to_group("players")
	holder.add_child(player)
	var leash: float = EnemyProfiles.of("Gristlehop").leash
	player.global_position = Vector3(leash + 6.0, 0, 0)
	for e in spawned:
		e._home = Vector3.ZERO
		e.global_position = Vector3(leash * 0.6, 0, 0)
		e._physics_process(1.0 / 60.0)
	check(not spawned[0]._returning, "sealed in: keeps after you")
	check(spawned[1]._returning, "free to: gives up and walks home")
	holder.free()


func test_attack_tokens() -> void:
	var player := Combatant.new()
	var a := _enemy("Gristlehop")
	var b := _enemy("Gristlehop")
	var c := _enemy("Gristlehop")
	var d := _enemy("Gristlehop")
	check(EnemyProfiles.take_token(player, a, "melee"), "first attacker gets a slot")
	check(EnemyProfiles.take_token(player, a, "melee"), "asking again keeps it")
	check(EnemyProfiles.take_token(player, b, "melee"), "second attacker gets a slot")
	check(EnemyProfiles.take_token(player, d, "melee"), "third attacker gets a slot")
	check(not EnemyProfiles.take_token(player, c, "melee"), "the fourth waits its turn")
	check(EnemyProfiles.take_token(player, c, "ranged"), "shots have their own slots")
	eq(EnemyProfiles.holders(player, "melee"), EnemyProfiles.MELEE_TOKENS)
	EnemyProfiles.drop_token(a)
	check(EnemyProfiles.take_token(player, c, "melee"), "a slot frees after a blow")
	EnemyProfiles.drop_token(b)
	b.hp = 0.0
	EnemyProfiles.drop_token(c)
	EnemyProfiles.drop_token(d)
	for n in [a, b, c, d, player]:
		n.free()


func test_every_kind_has_its_own_moves() -> void:
	var all := {}
	for k in EnemyMoves.BASIC:
		for what in EnemyMoves.BASIC[k]:
			var act: String = EnemyMoves.BASIC[k][what]
			check(not CreatureModel.keys_of(act).is_empty(), "%s %s (%s) is keyed" % [k, what, act])
	for act in EnemyMoves.KEYS:
		all[act] = true
		if act in EnemyMoves.HOLDS:
			check(CreatureModel.is_hold(act), "%s holds" % act)
			continue
		if EnemyMoves.CONTACT.has(act):
			var c := CreatureModel.contact_time(act, 1.0)
			check(c > 0.1 and c < 0.95, "%s lands on a contact frame (%.2f)" % [act, c])
	for a in ["gh_coil", "gh_bite", "gh_leap", "rc_curl", "rc_roll", "rc_dazed", "mb_puff", "mb_plant",
			"sw_rear", "sw_dive", "hx_ward", "hx_blink", "sg_shield", "sg_charge", "sg_brace", "lev_sweep"]:
		check(all.has(a), "%s exists" % a)


func test_roll_and_blink_channels() -> void:
	var m := ModelLibrary.build(&"rustcarapace", Color.WHITE, Enums.Element.GROUND)
	m._ready()
	m.trigger("rc_roll", 1.0)
	m._process(0.5)
	check(absf(m.rotation.x) > 1.0, "a rolling beetle turns over itself")
	m.trigger("hit")
	eq(m.current_action(), "rc_roll", "a flinch doesn't stop a roll")
	m._process(0.49)
	m.trigger("rc_dazed", 1.0)
	check(absf(m._from.get("tumble", 0.0)) <= PI, "it doesn't unwind the roll afterwards")
	m.free()
	var h := ModelLibrary.build(&"hexlantern", Color.WHITE, Enums.Element.DARK)
	h._ready()
	h.trigger("hx_blink", 0.6)
	h._process(0.3)
	check(h.scale.x < 0.2, "blinks away to nothing")
	h._process(0.35)
	h._process(0.1)
	near(h.scale.x, 1.0, 0.05, "and back")
	h.free()


func test_travel_moves_instead_of_teleporting() -> void:
	var e := _enemy("Stormwing")
	var start := e.position
	e._begin_travel(Vector3(1, 0, 0), 9.0, 18.0, "sw_dive", 0.0, Callable(), Enemy.State.RECOVER, 0.4)
	eq(e._state, Enemy.State.TRAVEL)
	e._travel_step(0.1)
	eq(e.position, start, "no teleport: it moves by its velocity")
	near(e.velocity.x, 18.0, 0.001, "along the line at its speed")
	e._travel_step(0.45)
	eq(e._state, Enemy.State.RECOVER, "recovers after the trip (half a second at 18 m/s for 9 m)")
	near(e.velocity.x, 0.0, 0.001, "and stops")
	e.free()


func test_sentries_and_support_hiding() -> void:
	var e := _enemy("Rustcarapace")
	e.make_sentry(3.0)
	near(e.aggro_range, EnemyProfiles.of("Rustcarapace").sight, 0.001, "a sentry uses its kind's sight")
	eq(e.wander_radius, 3.0)
	e.wake()
	eq(e.aggro_range, 0.0, "awake")
	near(e._sentry_range, EnemyProfiles.of("Rustcarapace").sight, 0.001, "remembers its watch range for when it goes home")
	e.free()
	var s := Enemy.hide_spot(Vector3.ZERO, Vector3(0, 0, 10), [Vector3(-1, 0, 0), Vector3(1, 0, 0)])
	check(s.z < -1.0, "hides behind its allies, away from you")
	eq(Enemy.hide_spot(Vector3.ZERO, Vector3(0, 0, 10), []), Vector3.INF, "nobody to hide behind")
