extends TestCase
## Step 126 (PLAN-region2): evolved kinds 2. The Bogmarshal (evolved Warcaller): a spore field in
## place of the banner, the Torpor sigil kept, and every third special a Burrow order that sinks
## its squad and surfaces it in a ring round you.

const FAR := Vector3(-1350, 0, 1350)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, level: int = 16) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, level, Enums.Variant.NORMAL, 17)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.rotation.y = 0.0
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _new_circles(before: Array) -> Array:
	return _telegraphs().filter(func(x): return not (x in before) and x.shape == AttackTelegraph.Shape.CIRCLE)


func _clouds() -> Array:
	return _root().get_children().filter(func(n): return n is FloorHazard)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	for c in _clouds():
		c.free()


## A Bogmarshal with `n` Gristlehops in its squad, you 8 m ahead of it.
func _squad(n: int, kind: String = "Bogmarshal") -> Array:
	var pc := _player(FAR + Vector3(0, 0, -8.0))
	var e := _enemy(kind, FAR, pc)
	var members: Array = []
	for i in n:
		var m := _enemy("Gristlehop", FAR + Vector3(-3.0 + 2.0 * i, 0, -2.0), pc)
		m._state = Enemy.State.MOVE
		e.squad.add(m)
		members.append(m)
	return [e, pc, members]


func _ang(from: Vector3, to: Vector3) -> float:
	return atan2(to.z - from.z, to.x - from.x)


func test_inheritance_and_data() -> void:
	eq(EnemyProfiles.base_of("Bogmarshal"), "Warcaller")
	eq(EnemyProfiles.lineage("Bogmarshal"), ["Warcaller", "Bogmarshal"])
	var p := EnemyProfiles.of("Bogmarshal")
	eq(p.pattern, "command", "it runs the Warcaller's brain")
	eq(p.special, "command")
	eq(p.string, EnemyProfiles.of("Warcaller").string, "its string comes from the parent (moves swap the keys)")
	check(EnemyProfiles.is_commander("Bogmarshal"), "a commander through the profile flag, not its name")
	check(not EnemyProfiles.is_commander("Gristlehop"), "a plain kind is not")
	eq(p.field_style, "spores")
	check(not EnemyProfiles.of("Warcaller").has("field_style") and not EnemyProfiles.of("Warcaller").has("burrow_every"),
		"the Warcaller is untouched")
	eq(Encounter.role("Bogmarshal"), "commander")
	var d: Dictionary = SliceContent.ENEMIES["Bogmarshal"]
	var b: Dictionary = SliceContent.ENEMIES["Warcaller"]
	eq(d.element, Enums.Element.DARK)
	for i in d.stats.size():
		check(float(d.stats[i]) >= float(b.stats[i]) and float(d.growth[i]) >= float(b.growth[i]), "stat %d at least the parent's" % i)
	var e := Enemy.new()
	e.setup("Bogmarshal", 16, Enums.Variant.NORMAL, 3)
	var w := Enemy.new()
	w.setup("Warcaller", 16, Enums.Variant.NORMAL, 3)
	check(e.max_hp > w.max_hp, "more HP than the Warcaller (%d vs %d)" % [e.max_hp, w.max_hp])
	eq(e.role, "commander")
	check(e.squad != null, "it leads a squad")
	e.free()
	w.free()
	check(ModelLibrary.has_recipe(&"bogmarshal"), "a rig")
	check(ModelLibrary.art_path(&"bogmarshal") != "", "its Blender model")
	check(CompendiumText.ENEMY_TEXT.has("Bogmarshal"), "compendium text")
	for from in p.moves:
		check(EnemyMoves.KEYS.has(p.moves[from]), "%s is keyed" % p.moves[from])
		check(EnemyMoves.KEYS[p.moves[from]] != EnemyMoves.KEYS.get(from), "its own move, not %s" % from)
	for snd in p.sounds.values() + ["mud_surge", "mud_surface"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is synthesised" % snd)
	for a in ["bm_ready", "bm_order", "bm_horn", "bm_burrow"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["bm_sweep", "bm_sweep2", "bm_thrust", "bm_throw", "bm_slam"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Bogmarshal", "strike", ""), "bm_sweep")


func test_commander_checks_use_the_flag() -> void:
	var wave := [{"kind": "Bogmarshal", "count": 1, "variant": Enums.Variant.NORMAL},
		{"kind": "Gristlehop", "count": 6, "variant": Enums.Variant.NORMAL}]
	Encounter.add_underling(wave, RandomNumberGenerator.new())
	eq(Encounter.role(wave[1].kind), "underling", "a Bogmarshal gets its underling behind it")
	Encounter.trim_to_budget(wave, Enums.Mode.NORMAL)
	check(wave.any(func(x): return x.kind == "Bogmarshal"), "and the budget trim never drops the commander")


func test_the_spore_field_replaces_the_banner() -> void:
	var s := _squad(2)
	var e: Enemy = s[0]
	e._banner_cd = 0.0
	e._command_special(1.0)
	eq(e._banner_cd, float(e.profile.banner_cd), "the banner turn is spent")
	check(e.squad.banner == null or e.squad.banner.get_ref() == null, "no banner stands")
	var before := _telegraphs()
	var clouds := _clouds().size()
	e._thrown_landed(FAR + Vector3(0, 0, -4.0), "field")
	var circles := _new_circles(before)
	eq(circles.size(), int(e.profile.spore_count), "a red circle per spore pod")
	near(circles[0].duration, float(e.profile.spore_bloom), 0.001, "each fills before it blooms")
	eq(_clouds().size(), clouds, "no cloud before the warning has filled")
	for c in circles:
		c.landed.emit(c.global_position, c.radius)
	eq(_clouds().size(), clouds + circles.size(), "then each blooms into a poison cloud")
	_free([e, s[1]] + s[2])


func test_the_sigil_stays() -> void:
	var s := _squad(2)
	var e: Enemy = s[0]
	e._banner_cd = 99.0
	e._throw_turn = 0
	var before := _telegraphs()
	e._command_special(1.0)
	eq(e._throw_turn, 1, "off the field's cooldown it throws the Torpor sigil and the flask by turns")
	check(e._state == Enemy.State.SPECIAL, "throwing")
	_free([e, s[1]] + s[2])


func test_burrow_ring_has_an_open_side() -> void:
	var s := _squad(4)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	var before := _telegraphs()
	check(e._burrow_order(), "the order starts")
	var circles := _new_circles(before)
	eq(circles.size(), 4, "a red circle at every spot, shown at once")
	var angles: Array = []
	for c in circles:
		var r := Vector2(c.global_position.x - pc.global_position.x, c.global_position.z - pc.global_position.z).length()
		near(r, float(e.profile.burrow_ring), 0.05, "on the ring")
		angles.append(_ang(pc.global_position, c.global_position))
	angles.sort()
	var widest: float = TAU - (angles[-1] - angles[0])
	for i in range(1, angles.size()):
		widest = maxf(widest, angles[i] - angles[i - 1])
	check(widest >= deg_to_rad(85.0), "an open arc of at least 90 degrees (%.0f)" % rad_to_deg(widest))
	var ahead := _ang(pc.global_position, pc.global_position + Vector3(0, 0, -1))
	check(angles.all(func(a): return absf(wrapf(a - ahead, -PI, PI)) > deg_to_rad(40.0)), "it opens where you face")
	for m in s[2]:
		check(m._state == Enemy.State.SPECIAL, "every member is committed to the trip")
	check(e._state == Enemy.State.SPECIAL and e._timer >= float(e.profile.burrow_tell), "the commander holds its tell")
	_free([e, pc] + s[2])


func test_the_squad_runs_under_and_surfaces() -> void:
	var s := _squad(3)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	var members: Array = s[2]
	var before := _telegraphs()
	var surfaced := Enemy.burrow_surfaces
	check(e._burrow_order(), "the order starts")
	var circles := _new_circles(before)
	eq(circles.size(), 3)
	eq(Enemy.burrow_surfaces, surfaced, "every circle is up before anyone comes out")
	var spots: Array = circles.map(func(c): return c.global_position)
	var last: Array = members.map(func(m): return m.global_position)
	var buried_seen := 0
	var worst := 0.0
	var was: Array = members.map(func(_m): return false)
	var came_up: Array = members.map(func(_m): return {})
	for step in 90:
		e._physics_process(0.05)
		for i in members.size():
			var m: Enemy = members[i]
			var from := m.global_position
			m._physics_process(0.05)
			# Outside a physics frame move_and_slide() steps by the frame's time, not by this 0.05 (nothing, or a third of
			# it under --fixed-fps): put the body exactly where its velocity takes it.
			var flat := Vector3(m.velocity.x, 0.0, m.velocity.z) * 0.05
			if m._state == Enemy.State.TRAVEL:
				m.global_position = Vector3(from.x + flat.x, m.global_position.y, from.z + flat.z)
			worst = maxf(worst, flat.length())
			if m.buried:
				buried_seen += 1
			if was[i] and not m.buried and came_up[i].is_empty():
				came_up[i] = {"at": m.global_position, "state": m._state}
			was[i] = m.buried
	check(buried_seen > 0, "they were under the ground on the way")
	check(worst <= float(e.profile.burrow_speed) * 0.05 + 0.01, "never a teleport: the biggest step was %.2f m" % worst)
	eq(Enemy.burrow_surfaces, surfaced + 3, "all three surfaced")
	for i in members.size():
		var up: Dictionary = came_up[i]
		check(not up.is_empty(), "member %d came up" % i)
		if up.is_empty():
			continue
		check(not members[i].buried, "nobody left under the ground")
		check(spots.any(func(p): return Vector2(up.at.x - p.x, up.at.z - p.z).length() < 1.0),
			"each came up on one of the circles (%s)" % [up.at - FAR])
		eq(up.state, Enemy.State.EMERGE, "with a punish window before it can act")
	_free([e, pc] + members)


func test_the_order_outlives_its_commander() -> void:
	var s := _squad(3)
	var e: Enemy = s[0]
	var members: Array = s[2]
	check(e._burrow_order(), "the order starts")
	for step in 12:
		for m in members:
			m._physics_process(0.05)
	e.free()
	for step in 100:
		for m in members:
			m._physics_process(0.05)
	for m in members:
		check(not m.buried, "nobody stays buried when the commander falls")
	_free([s[1]] + members)


func test_who_may_not_sink() -> void:
	var s := _squad(1)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	var storm := _enemy("Stormwing", FAR + Vector3(1, 0, 0), pc)
	storm._state = Enemy.State.MOVE
	e.squad.add(storm)
	var warden := _enemy("Warden", FAR + Vector3(2, 0, 0), pc)
	warden._state = Enemy.State.MOVE
	e.squad.add(warden)
	var busy := _enemy("Gristlehop", FAR + Vector3(3, 0, 0), pc)
	busy._state = Enemy.State.WINDUP
	e.squad.add(busy)
	var before := Enemy.burrow_orders
	check(not e._burrow_order(), "one free walker is not a squad: no order")
	eq(Enemy.burrow_orders, before)
	for m in [storm, warden, busy, s[2][0]]:
		check(not m.buried and m._state != Enemy.State.SPECIAL, "nobody was touched")
	e.squad.start_order("surround", pc)
	var extra := _enemy("Gristlehop", FAR + Vector3(4, 0, 0), pc)
	extra._state = Enemy.State.MOVE
	e.squad.add(extra)
	check(not e._burrow_order(), "no Burrow order over a standing order")
	_free([e, pc, storm, warden, busy, extra] + s[2])


func test_every_third_special_is_the_burrow_order() -> void:
	var s := _squad(3)
	var e: Enemy = s[0]
	e._burrow_turn = int(e.profile.burrow_every) - 1
	var before := Enemy.burrow_orders
	e._start_special()
	eq(Enemy.burrow_orders, before + 1)
	_free([e, s[1]] + s[2])
	var lone := _squad(0)
	var l: Enemy = lone[0]
	l._burrow_turn = int(l.profile.burrow_every) - 1
	l._banner_cd = 0.0
	l._start_special()
	eq(Enemy.burrow_orders, before + 1, "with nobody to sink it throws instead of wasting the turn")
	_free([l, lone[1]])


func test_the_warcaller_never_burrows() -> void:
	var s := _squad(3, "Warcaller")
	var e: Enemy = s[0]
	var before := Enemy.burrow_orders
	for i in 6:
		e._start_special()
	eq(Enemy.burrow_orders, before)
	for m in s[2]:
		check(not m.buried, "nobody is sunk")
	_free([e, s[1]] + s[2])


func test_surfacing_blows_take_attack_slots() -> void:
	var s := _squad(1)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	var m: Enemy = s[2][0]
	var at: Vector3 = pc.global_position
	var others: Array = []
	for i in EnemyProfiles.limit("melee") + EnemyProfiles.bonus(pc, "melee"):
		var o := _enemy("Gristlehop", FAR + Vector3(20 + i, 0, 0), pc)
		EnemyProfiles.take_token(pc, o, "melee")
		others.append(o)
	var hp := pc.hp
	e._burrow_bump(m, at, 1.0)
	eq(pc.hp, hp, "every slot taken: the surfacing member only comes up, no blow")
	for o in others:
		EnemyProfiles.drop_token(o)
	e._burrow_bump(m, at, 1.0)
	check(pc.hp < hp, "a free slot: a small blow to whoever stands on the circle")
	_free([e, pc, m] + others)
