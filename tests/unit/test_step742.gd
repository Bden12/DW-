extends TestCase
## Step 742 (docs/PLAN-boss-mythics.md, rows BM3 and BM4): the Gloam Matriarch's and Specimen Zero's twelve powers.

const AT := Vector3(2600, 0, 1900)
const POISON := Enums.Status.POISON

var dice := rng(742)


func _player(ids: Array) -> PlayerController:
	var pr := PlayerProgress.new()
	pr.level = 60
	for id in ids:
		var g := BossMythics.make(dice, id, BossMythics.roll_drop(dice, 60, Enums.Mode.HARD, 0))
		g.prime = false
		g.unique = &""
		if g.is_weapon():
			g.weapon.status_chance = 0.0
			g.weapon.crit_chance = 0.0
		pr.inventory.add_gear(g)
		if g.is_weapon():
			pr.equipment.weapon = g
		elif g.armor.slot == ArmorDef.Slot.CORE:
			pr.equipment.core = g
		else:
			pr.equipment.board = g
	var p := PlayerController.new()
	p.setup(pr, SliceContent.form(&"cindrel"))
	tree.root.add_child(p)
	own(p)
	p.set_physics_process(false)
	p.global_position = AT
	if pr.equipment.weapon != null:
		p.equip_weapon(pr.equipment.weapon)
	p._sync_chip_rules()
	return p


func _foe(off: Vector3, kind := "Gristlehop") -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 40, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	tree.root.add_child(e)
	own(e)
	e.set_physics_process(false)
	e.global_position = AT + off
	e.max_hp = 1.0e7
	e.hp = e.max_hp
	return e


func _lost(e: Enemy) -> float:
	var out := e.max_hp - e.hp
	e.hp = e.max_hp
	return out


func _near(a: float, b: float, label: String) -> void:
	check(absf(a - b) <= maxf(2.0, absf(b) * 0.02), "%s: %.1f, wanted %.1f" % [label, a, b])


func _blow(p: PlayerController, e: Enemy, finisher := false, charged := false) -> float:
	p._start_swing(0.1)
	p._finishing = finisher
	p._charged_blow = charged
	var r := p.weapon_strike(e, 1.0, false)
	p._finishing = false
	p._charged_blow = false
	return float(r.damage)


func _shot(p: PlayerController, e: Enemy, charged := false, more := {}) -> float:
	p._shots_fired += 1
	p._shot = {"n": p._shots_fired, "charged": charged, "seen": {}, "hit": false}
	p._shot.merge(more)
	p._charged_blow = charged
	var r := p.weapon_strike(e, 1.0, false)
	p._shot = {}
	p._charged_blow = false
	return float(r.damage)


func _hurt(p: PlayerController, e: Enemy, share: float, guarded := false) -> float:
	var was := p.hp
	p.barrier = 0.0
	p.guarding = guarded
	p.receive({"damage": roundi(p.max_hp * share), "crit": false, "blocked": false, "guardable": guarded}, e)
	p.guarding = false
	var out := (was - p.hp) / p.max_hp
	p.hp = p.max_hp
	return out


func test_every_boss_has_a_core_a_board_and_four_weapons() -> void:
	for boss in BossMythics.bosses():
		var n := {"board": 0, "core": 0, "weapon": 0}
		for id in BossMythics.of_boss(boss):
			var row: Dictionary = BossMythics.ROWS[id]
			n["weapon" if row.weapon else ("core" if SliceContent.armor(row.family).slot == ArmorDef.Slot.CORE else "board")] += 1
			check(Tuning.BOSS_MYTHIC.has(id) and BossMythics.describe(id).length() > 40, "%s has numbers and a text" % id)
			check(not BossMythics.describe(id).contains("%s") and not BossMythics.describe(id).contains("%%"), "its text is filled in: %s" % id)
		check(n.core == 1 and n.board == 1 and n.weapon >= 3 and n.weapon <= 5, "%s: %s" % [boss, n])
		check(BossUniques.bosses().has(boss) and BossMythics.BOSS_NAMES.has(boss), "%s is a real boss" % boss)
	var names := BossMythics.ROWS.values().map(func(r): return r.name)
	names.append_array(BossMythics.ROWS.values().map(func(r): return r.power))
	for n in names:
		eq(names.count(n), 1, "no two pieces or powers share the name %s" % n)


# --- The Gloam Matriarch -------------------------------------------------------------------------

func test_borrowed_sac() -> void:
	var p := _player([&"bm_borrowed_sac"])
	var e := _foe(Vector3(0, 0, -2))
	var out := _foe(Vector3(0, 0, -9))
	_near(_hurt(p, e, 0.3) * 100.0, 30.0, "an empty sac takes nothing off")
	p.inflict(e, Enums.Status.CHILL)
	eq(p.myth.gloam.sac, 0, "only Poison fills it")
	p.inflict(e, POISON, 10.0, true, false)
	eq(p.myth.gloam.sac, 0, "and only your own, not what an effect leaves")
	e.statuses.active.clear()
	for i in 20:
		p.inflict(e, POISON, 10.0)
	eq(p.myth.gloam.sac, 8, "eight and no more")
	e.statuses.active.clear()
	_near(_hurt(p, e, 0.08) * 100.0, 8.0, "a small blow leaves it")
	eq(p.myth.gloam.sac, 8)
	_near(_hurt(p, e, 0.3) * 100.0, 18.0, "a big one is cut by 40%")
	eq(p.myth.gloam.sac, 0, "and spends it")
	eq(e.statuses.stacks(POISON), int(StatusEffects.cfg(POISON).stacks), "all within 5 m are Poisoned in full")
	check(not out.statuses.has(POISON), "not beyond")


func test_lily_pads() -> void:
	var p := _player([&"bm_lily_pads"])
	var e := _foe(Vector3(0, 0, -6))
	e.apply_status(Enums.Status.BURN, 100.0)
	_lost(e)
	eq(p.inflict(e, Enums.Status.CHILL, 1000.0), "reaction")
	var bare := _lost(e)
	eq(p.myth.of(MythicGloam.PADS).size(), 1, "a reaction leaves a pad")
	check(p.myth.of(MythicGloam.PADS)[0].global_position.distance_to(p.global_position) < 6.0, "on your side")
	var hp := p.hp
	p.receive({"damage": 50, "crit": false, "blocked": false, "dot": true}, null)
	check(p.hp < hp, "off the pad it hurts")
	p.global_position = p.myth.of(MythicGloam.PADS)[0].global_position
	hp = p.hp
	p.receive({"damage": 50, "crit": false, "blocked": false, "dot": true}, null)
	eq(p.hp, hp, "on it damage over time can't touch you")
	p.receive({"damage": 50, "crit": false, "blocked": false, "dot": true, "hush": true}, null)
	check(p.hp < hp, "but the Hush can")
	e.statuses.active.clear()
	e.set_meta(&"react_until", 0.0)
	e.apply_status(Enums.Status.BURN, 100.0)
	p.inflict(e, Enums.Status.CHILL, 1000.0)
	_near(_lost(e), bare * 1.3, "and reactions deal 30% more")


func test_egg_clutch() -> void:
	var p := _player([&"bm_egg_clutch"])
	var e := _foe(Vector3(0, 0, -2))
	var by := _foe(Vector3(1.5, 0, -2))
	_blow(p, e)
	check(p.myth.marks.is_empty(), "a plain blow lays nothing")
	for i in 6:
		_blow(p, e, true)
	eq(p.myth.marks_of(MythicGloam.CLUTCH)[0].n, 4, "four at most")
	_lost(e)
	_lost(by)
	var hit := _blow(p, e, false, true)
	_near(_lost(by), hit * 0.3 * 4, "a charged blow hatches them all")
	_near(_lost(e), hit * 2.2, "on the host too")
	check(p.myth.marks.is_empty() and by.statuses.has(POISON), "they are gone, and Poisoned")
	_blow(p, e, true)
	_lost(by)
	e.hp = 1.0
	_blow(p, e)
	_near(_lost(by), p.myth.shell(e) * 0.3, "its death hatches the one it has")


func test_lash() -> void:
	var p := _player([&"bm_lash"])
	var e := _foe(Vector3(0, 0, -7))
	var off := _foe(Vector3(5, 0, -5))
	p.myth.charge_swung()
	_near(_lost(e), p.myth.shell(e) * Tuning.CHARGE_MULT * 0.5, "it reaches what the blow didn't")
	check(e._knock.z > 3.0, "and drags it to you (%s)" % e._knock)
	eq(_lost(off), 0.0, "in a line")
	eq(p.myth.gloam._pull_t, 0.0, "a regular enemy comes to you, not you to it")
	_near(_blow(p, off), _lost(off), "a plain blow gains nothing")
	p._start_swing(0.1)
	p._finishing = true
	eq(p.myth.hit_bonus(off), 0.35, "the next finisher +35%")
	p.weapon_strike(off, 1.0, false)
	eq(p.myth.hit_bonus(e), 0.35, "on all it strikes")
	p._start_swing(0.1)
	eq(p.myth.hit_bonus(off), 0.0, "once")
	p._finishing = false
	e.boss_rank = "boss"
	e._knock = Vector3.ZERO
	p.myth.charge_swung()
	eq(e._knock, Vector3.ZERO, "a boss stays put")
	var far := p.global_position.distance_to(e.global_position)
	for i in 40:
		p.myth.tick(1.0 / 60.0)
	check(p.global_position.distance_to(e.global_position) < far - 3.0, "and you are pulled to it")


func test_venom_weave() -> void:
	var p := _player([&"bm_venom_weave"])
	var e := _foe(Vector3(0, 0, -2))
	eq(p.myth.gloam.drops({"n": 2}) + p.myth.gloam.drops({"n": 3}), 0, "two shots are the cone")
	eq(p.myth.gloam.drops({"n": 4}), 12, "the next twelve drops")
	for s in tree.root.find_children("*", "Projectile", true, false):
		s.free()
	p._shots_fired = 3
	p.shoot()
	var shots := tree.root.find_children("*", "Projectile", true, false)
	eq(shots.size(), 12)
	var behind := 0
	for s in shots:
		own(s)
		behind += 1 if s.direction.z > 0.1 else 0
	check(behind >= 4, "all round you (%d behind)" % behind)
	_shot(p, e)
	check(not e.statuses.has(POISON), "the cone doesn't Poison")
	_shot(p, e, false, {"weave": true})
	check(e.statuses.has(POISON), "the drops do")
	var ring := {}
	check(p.myth.gloam.first_drop(ring, e) and not p.myth.gloam.first_drop(ring, e), "one a ring for each enemy")


func test_spreading_gloom() -> void:
	var p := _player([&"bm_spreading_gloom"])
	var e := _foe(Vector3(0, 0, -2))
	_blow(p, e)
	check(p.myth.spots.is_empty(), "a plain blow leaves none")
	var hit := _blow(p, e, true)
	_lost(e)
	p.myth.gloam._seep()
	_near(_lost(e), hit * 0.10, "one pool: 10% a second")
	for i in 5:
		_blow(p, e, true)
	eq(p.myth.of(MythicGloam.GLOOM).size(), 4, "four at most")
	_lost(e)
	p.myth.gloam._seep()
	check(_lost(e) >= hit * 0.45, "joined they hurt five times as much, once")
	p.myth.of(MythicGloam.GLOOM)[0].global_position += Vector3(30, 0, 0)
	eq(MythicGloam.groups(p.myth.of(MythicGloam.GLOOM)).map(func(g): return g.size()).max(), 3, "one apart is one fewer")


# --- Specimen Zero --------------------------------------------------------------------------------

func test_red_heat() -> void:
	var p := _player([&"bm_red_heat", &"bm_lash"])
	var e := _foe(Vector3(0, 0, -2))
	for i in 4:
		p.inflict(e, Enums.Status.BURN, 10.0)
	eq(p.myth.hit_bonus(e), 0.0)
	p.inflict(e, Enums.Status.BURN, 10.0)
	eq(p.myth.hit_bonus(e), 0.20, "five Burns: +20%")
	eq(p.myth.spell_bonus(null), 0.20, "spells too")
	_near(_hurt(p, e, 0.2) * 100.0, 23.0, "+15% taken")
	_lost(e)
	p.guard_up()
	p.guard_down()
	check(_lost(e) >= p.stats.strength * 0.98, "the guard vents it, and the coolant meets the Burn")
	eq(p.myth.hit_bonus(e), 0.0, "cold again")
	for i in 5:
		p.inflict(e, Enums.Status.BURN, 10.0)
	p.myth.tick(6.1)
	eq(p.myth.zero.hot, 0.0, "6 s")


func test_locked_on() -> void:
	var p := _player([&"bm_locked_on", &"bm_prisms"])
	var e := _foe(Vector3(0, 0, -6))
	var z: MythicZero = p.myth.zero
	for i in 30:
		z.look_at(e)
		z._aim_t += 0.1
	eq(z.emitters(), 3, "three at most")
	_lost(e)
	p.myth.fired({"charged": false})
	eq(_lost(e), 0.0, "a plain shot leaves them")
	p.myth.fired({"charged": true})
	_near(_lost(e), p.myth.shell(e) * Tuning.CHARGE_MULT * 0.4 * 3, "a charged one fires all three")
	eq(z.emitters(), 0, "and spends them")
	z._aim_t = 0.5
	z.look_at(e)
	eq(z.emitters(), 0, "0.6 s of aim for each")


func test_left_in() -> void:
	var p := _player([&"bm_left_in"])
	var e := _foe(Vector3(0, 0, -2))
	var by := _foe(Vector3(2, 0, -2))
	_blow(p, e, false, true)
	eq(p.myth.marks_of(MythicZero.TIP).size(), 1, "the tip stays in")
	var sum := 0.0
	for i in 3:
		sum += _blow(p, e)
	sum += _blow(p, e, false, true)
	_blow(p, by, false, true)
	eq(p.myth.marks_of(MythicZero.TIP).size(), 1, "one at a time")
	_lost(e)
	_lost(by)
	p.myth.tick(6.1)
	_near(_lost(by), sum * 0.2, "it bursts for 20% of what you did there")
	_near(_lost(e), sum * 0.2, "on the enemy too")
	check(p.myth.marks.is_empty(), "and is gone")


func test_prisms() -> void:
	var p := _player([&"bm_prisms"])
	var e := _foe(Vector3(0, 0, -6))
	_shot(p, e, true)
	eq(p.myth.of(MythicZero.PRISM).size(), 1, "a charged shot hangs one")
	_lost(e)
	var hit := _shot(p, e)
	_near(_lost(e), hit * (1.0 + p.myth.num(MythicZero.PRISM, "lone")), "back into a lone enemy")
	var a := _foe(Vector3(4, 0, -6))
	var b := _foe(Vector3(-5, 0, -6))
	var c := _foe(Vector3(0, 0, -14))
	hit = _shot(p, e)
	_near(_lost(a), hit * 0.3, "on to the nearest")
	_near(_lost(b), hit * 0.3, "and the next")
	eq(_lost(c), 0.0, "two, not three")
	p.global_position += Vector3(12, 0, -5.5)
	var far := _foe(Vector3(12, 0, -12))
	_lost(a)
	_shot(p, far)
	eq(_lost(a), 0.0, "a shot that passes none doesn't split")


func test_sweep() -> void:
	var p := _player([&"bm_sweep"])
	var e := _foe(Vector3(0, 0, -7))
	var z: MythicZero = p.myth.zero
	check(not z.hold(1.4) and z.turn_cap() == INF, "not yet")
	check(z.hold(1.5) and z.turn_cap() < INF, "after 1.5 s it burns, and you turn slowly")
	for shot in tree.root.find_children("*", "Projectile", true, false):
		shot.free()
	var fired := p._shots_fired
	p.myth.tick(1.0 / 60.0)
	eq(p._shots_fired, fired + 1, "the gun fires by itself, at its own pace")
	p.myth.tick(1.0 / 60.0)
	eq(p._shots_fired, fired + 1, "and no faster")
	var jets := tree.root.find_children("*", "Projectile", true, false)
	check(jets.size() >= p.weapon.pellets, "every jet of the spray")
	for shot in jets:
		own(shot)
		check(shot.direction.angle_to(p.forward()) < 0.01, "down one line")
	var near := _foe(Vector3(0, 0, 3))
	p._swing_cd = 0.0
	check(z.let_go(), "letting go vents")
	check(_lost(near) > 0.0 and p._swing_cd >= 0.99, "a scald all round, and a second without fire")
	check(not z.let_go(), "once")


func test_off_the_leash() -> void:
	var p := _player([&"bm_off_leash"])
	var e := _foe(Vector3(0, 0, -1.5))
	var slow := p.attack_speed()
	for i in 4:
		_blow(p, e)
	_near(p.attack_speed() * 1000.0, (slow + 4 * p.myth.num(MythicZero.LEASH)) * 1000.0, "faster with each punch")
	_hurt(p, e, 0.05, true)
	eq(p.myth.zero.punches, 4, "a guarded blow keeps the run")
	for i in 20:
		_blow(p, e)
	_near(p.myth.haste() * 1000.0, p.myth.num(MythicZero.LEASH, "cap") * 1000.0, "to the top")
	check(p.myth.spots.is_empty(), "plain punches leave no puddle")
	_blow(p, e, true)
	eq(p.myth.of(MythicZero.LEASH).size(), 1, "where a finisher leaves a puddle")
	p.myth.zero._beat = 0.0
	p.myth.tick(0.01)
	check(e.statuses.has(Enums.Status.SHOCK), "that Shocks")
	for i in 40:   # the fists may dodge one
		if p.myth.haste() > 0.0:
			_hurt(p, e, 0.05)
	eq(p.myth.haste(), 0.0, "a blow that gets through ends it")
	_blow(p, e)
	p.myth.tick(2.1)
	eq(p.myth.haste(), 0.0, "and so do 2 s without a punch")


func test_nothing_of_theirs_outlives_the_gear() -> void:
	var p := _player([&"bm_egg_clutch", &"bm_borrowed_sac"])
	var e := _foe(Vector3(0, 0, -2))
	_blow(p, e, true)
	eq(p.myth.marks.size(), 1)
	p.myth.reset()
	check(p.myth.marks.is_empty() and p.myth.gloam.sac == 0, "a fall clears it")
	eq(p.myth.meters().size(), 1, "the HUD shows what you wear")
	p.progress.equipment.core = null
	eq(p.myth.meters().size(), 0, "and only that")
