extends TestCase
## Step 597: every pair of the seven statuses you put on enemies reacts. Fifteen new reactions; each does what its
## Compendium line says, bosses keep their control, and the borrowed looks leave no colour behind.

const S := Enums.Status
const SEVEN := [S.BURN, S.BLEED, S.CHILL, S.SHOCK, S.POISON, S.WEAKEN, S.EXPOSED]
const FAR := Vector3(900, 0, 900)
const HP := 100000.0


func _player() -> PlayerController:
	Reactions.clock_override = 100.0
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon("Longblade")
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	tree.root.add_child(pc)
	own(pc)
	pc.global_position = FAR
	return pc


func _enemy(off := Vector3.ZERO, kind := "Gristlehop") -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 5, Enums.Variant.NORMAL, 11, Enums.Mode.NORMAL, 0)
	e.max_hp = HP
	e.hp = HP
	tree.root.add_child(e)
	own(e)
	e.global_position = FAR + Vector3(4, 0, 0) + off
	return e


func _react(pc: PlayerController, e: Enemy, a: int, b: int, dmg := 100.0) -> void:
	pc.inflict(e, a as Enums.Status, dmg, false)
	eq(pc.inflict(e, b as Enums.Status, dmg, false), "reaction", "%s + %s" % [Enums.STATUS_NAMES[a], Enums.STATUS_NAMES[b]])


func _end() -> void:
	Reactions.clock_override = -1.0
	ImpactFeel._resume(ImpactFeel._pauses)


func test_every_two_statuses_react_once_and_only_once() -> void:
	eq(Reactions.PAIRS.size(), 21, "seven statuses, 21 pairs")
	var ids := {}
	for p in Reactions.PAIRS:
		ids[p[0]] = true
		check(Reactions.LEAVES.has(p[0]) and Reactions.COLOR.has(p[0]) and Tuning.REACTIONS.has(p[0]), "%s is complete" % p[0])
		check(Reactions.SOUND.has(Reactions.look(p[0])), "%s has a sound" % p[0])
	eq(ids.size(), 21, "each its own id")
	for i in SEVEN.size():
		for j in range(i + 1, SEVEN.size()):
			var n := Reactions.PAIRS.filter(func(p): return (p[2] == SEVEN[i] and p[3] == SEVEN[j]) or (p[2] == SEVEN[j] and p[3] == SEVEN[i])).size()
			eq(n, 1, "%s + %s" % [Enums.STATUS_NAMES[SEVEN[i]], Enums.STATUS_NAMES[SEVEN[j]]])


## Both ways round: it hurts, uses both up and leaves what it says it leaves.
func test_each_hurts_and_leaves_its_status() -> void:
	for p in Reactions.PAIRS:
		for order in 2:
			var pc := _player()
			var e := _enemy()
			_react(pc, e, p[2 + order], p[3 - order])
			check(e.hp < HP, "%s hurts" % p[1])
			eq(pc.last_reaction, p[0])
			for st in (Reactions.LEAVES[p[0]] if p[0] != &"arc_bleed" else []):   # Arc Bleed leaves its on the others
				check(e.statuses.has(st), "%s leaves %s" % [p[1], Enums.STATUS_NAMES[st]])
			for st in [p[2], p[3]]:
				check(st in Reactions.LEAVES[p[0]] or not e.statuses.has(st), "%s uses up %s" % [p[1], Enums.STATUS_NAMES[st]])
			pc.free()
			e.free()
	_end()


func test_a_boss_is_hurt_but_keeps_its_control() -> void:
	for p in Reactions.PAIRS:
		var pc := _player()
		var boss := _enemy()
		boss.boss_rank = "boss"
		_react(pc, boss, p[2], p[3])
		check(boss.hp < HP, "%s hurts a boss" % p[1])
		for st in [S.NUMB, S.BIND, S.BLIND]:
			check(not boss.statuses.has(st), "%s never leaves a boss with %s" % [p[1], Enums.STATUS_NAMES[st]])
		check(not boss.is_stunned(), "%s never staggers a boss" % p[1])
		pc.free()
		boss.free()
	_end()


## The old six still win when an enemy holds several statuses.
func test_the_first_six_go_first() -> void:
	var e := _enemy()
	Reactions.clock_override = 100.0
	e.apply_status(S.BLEED, 10.0)
	e.apply_status(S.CHILL)
	eq(Reactions.pending(e, S.BURN), &"shatter", "not Cauterize")
	_end()


## What a payout pays: everything both statuses still had to deal, however late the second one lands.
func test_a_payout_is_the_damage_left() -> void:
	var pc := _player()
	var e := _enemy()
	pc.inflict(e, S.BLEED, 1000.0, false)
	var full: float = e.statuses.remaining_dot(S.BLEED)
	check(full > 0.0, "it bleeds")
	e.statuses.tick(0.5)
	var held: float = e.statuses.remaining_dot(S.BLEED)
	check(held < full, "some of it is gone")
	var pair: Array = Reactions.PAIRS.filter(func(p): return p[0] == &"cauterize")[0]
	var owed := Reactions.owed_dot(pc, e, pair, S.BURN, 1000.0)
	var probe := _enemy(Vector3(0, 0, 30))
	pc.inflict(probe, S.BURN, 1000.0, false)
	near(owed, held + probe.statuses.remaining_dot(S.BURN), 1.0, "the Bleed left and the whole new Burn")
	pc.inflict(e, S.BURN, 1000.0, false)
	near(HP - e.hp, 1000.0 * float(Tuning.REACTIONS[&"cauterize"].mult) + owed, 2.0, "all at once")
	check(not e.statuses.has(S.BLEED), "and it stops bleeding")
	_end()


## Gear that makes a Burn last longer doesn't make its payout bigger (it is paid again every 3 s).
func test_a_stretched_status_pays_its_normal_length() -> void:
	var pc := _player()
	var pair: Array = Reactions.PAIRS.filter(func(p): return p[0] == &"cauterize")[0]
	var e := _enemy()
	e.apply_status(S.BURN, 1000.0)
	var plain := Reactions.owed_dot(pc, e, pair, S.BLEED, 1000.0)
	e.statuses.extend(S.BURN, 20.0)
	near(Reactions.owed_dot(pc, e, pair, S.BLEED, 1000.0), plain, 1.0, "a longer Burn on it")
	pc.build.add_rule({"mod": BuildEvents.MOD_STATUS_SECS, "v": 2.0, "source": &"t"})
	near(Reactions.owed_dot(pc, e, pair, S.BLEED, 1000.0), plain, 1.0, "or a longer Bleed landing")
	_end()


func test_who_else_they_reach() -> void:
	var cases := {   # id: [how many of four enemies 1.5 to 3 m away get it, the status]
		&"black_ice": [3, S.POISON], &"septic": [2, S.POISON], &"deep_freeze": [4, S.NUMB], &"rupture": [4, S.BLEED]}
	for id in cases:
		var pc := _player()
		var e := _enemy()
		var others := []
		for i in 4:
			others.append(_enemy(Vector3(0, 0, 1.5 + 0.45 * i)))
		var p: Array = Reactions.PAIRS.filter(func(x): return x[0] == id)[0]
		_react(pc, e, p[2], p[3])
		eq(others.filter(func(o): return o.statuses.has(cases[id][1])).size(), cases[id][0], "%s reaches" % p[1])
		check(others.all(func(o): return Reactions.ready(o)), "%s chains nothing" % p[1])
		for n in others + [pc, e]:
			n.free()
	_end()


func test_splashes_and_the_rod() -> void:
	for id in [&"slag", &"blister", &"lightning_rod"]:
		var cfg: Dictionary = Tuning.REACTIONS[id]
		var pc := _player()
		var e := _enemy()
		var close := _enemy(Vector3(0, 0, 2))
		Reactions.run(pc, e, id, 1000.0)
		near(HP - e.hp, 1000.0 * cfg.mult, 1.0, "%s on the target" % id)
		near(HP - close.hp, 1000.0 * cfg.mult * cfg.splash, 1.0, "%s beside it, once" % id)
		for n in [pc, e, close]:
			n.free()
	_end()


func test_brittle_punishes_a_stagger() -> void:
	var pc := _player()
	var plain := _enemy()
	Reactions.run(pc, plain, &"brittle", 1000.0)
	var reeling := _enemy(Vector3(0, 0, 40))
	reeling.stun(1.0)
	Reactions.run(pc, reeling, &"brittle", 1000.0)
	near(HP - reeling.hp, (HP - plain.hp) * float(Tuning.REACTIONS[&"brittle"].staggered), 2.0)
	_end()


func test_short_out_staggers_and_wither_fills_the_stacks() -> void:
	var pc := _player()
	var e := _enemy()
	Reactions.run(pc, e, &"short_out", 10.0)
	check(e.is_stunned(), "staggered")
	var w := _enemy(Vector3(0, 0, 40))
	Reactions.run(pc, w, &"wither", 10.0)
	eq(w.statuses.stacks(S.POISON), int(Tuning.STATUSES[S.POISON].stacks), "full stacks")
	_end()


func test_exsanguinate_heals_a_share_with_a_ceiling() -> void:
	var cfg: Dictionary = Tuning.REACTIONS[&"exsanguinate"]
	var pc := _player()
	pc.max_hp = 1000.0
	pc.hp = 100.0
	Reactions.run(pc, _enemy(), &"exsanguinate", 100.0)
	near(pc.hp, 100.0 + 100.0 * cfg.mult * cfg.heal, 1.0, "a share of the damage")
	pc.hp = 100.0
	Reactions.run(pc, _enemy(Vector3(0, 0, 40)), &"exsanguinate", 50000.0)
	near(pc.hp, 100.0 + 1000.0 * cfg.heal_cap, 1.0, "never more than the ceiling")
	_end()


func test_blister_takes_a_plate() -> void:
	var pc := _player()
	var robot: Enemy = null
	for kind in Encounter.REGION3_KINDS:
		var e := _enemy(Vector3(0, 0, 60), kind)
		if RobotRules.plated(e) and RobotRules.plates_left(e) > 1:
			robot = e
			break
	check(robot != null, "a plated robot")
	var had := RobotRules.plates_left(robot)
	Reactions.run(pc, robot, &"blister", 1.0)
	eq(RobotRules.plates_left(robot), had - 1)
	_end()


## A borrowed look is drawn in the new reaction's hue, and the next effect is its own colour again.
func test_borrowed_looks_are_tinted_and_leave_nothing_behind() -> void:
	var pc := _player()
	FxKit.enabled = true
	for id in Reactions.LOOK:
		var e := _enemy(Vector3(0, 0, 80))
		Reactions.run(pc, e, id, 1.0)
		eq(FxKit.recolor.a, 0.0, "%s puts the colours back" % id)
		var fx: ComboFx = null
		for n in tree.root.get_children():
			if n is ComboFx and not n.is_queued_for_deletion():
				fx = n
		check(fx != null, "%s shows something" % id)
		if fx != null:
			eq(fx._recolor, Reactions.COLOR[id], "%s in its own colour" % id)
			fx._process(0.05)
			eq(FxKit.recolor.a, 0.0, "and after each step")
			fx.free()
		e.free()
	FxKit.recolor = Color(0.2, 0.4, 1.0)
	near(FxKit.tinted(Color(1.0, 0.5, 0.0)).h, FxKit.recolor.h, 0.01, "the hue changes")
	eq(FxKit.tinted(Color.WHITE), Color.WHITE, "white stays white")
	FxKit.recolor = Color(0, 0, 0, 0)
	_end()


## The owner's call: a card names its status only; its Reactions key opens the status's Compendium page, which lists all six.
func test_a_weapon_card_links_to_its_status_page() -> void:
	var pc := _player()
	var menu := MenuScreen.new()
	tree.root.add_child(menu)
	own(menu)
	var g := GearItem.of_weapon(SliceContent.weapon("Twinblades"))
	var row := GameMenus.gear_entry(pc, g)
	check(not str(row.sections).contains("Reacts with"), "no list on the card")
	menu.open("Weapons", func(): return [row])
	row.on_reacts.call(menu)
	eq(menu._stack.size(), 2, "a page over the card, so Back returns to it")
	var at: Dictionary = menu._entries[menu._stack[-1].focus]
	eq(at.text, "Poison", "on its status")
	for w in Reactions.partners(S.POISON):
		check(String(at.desc).contains(Reactions.title(w[1])), "it lists %s" % Reactions.title(w[1]))
	check(not GameMenus.gear_entry(pc, GearItem.of_armor(SliceContent.armor("Bark Plate"))).has("on_reacts"), "armor has none")
	eq(GameMenus.chip_reacts(pc, ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.FIRE)).size(), 1, "an Element chip has")
	eq(GameMenus.chip_reacts(pc, ChipDef.make(ChipDef.Family.POWER, 0)).size(), 0, "a Power chip hasn't")
	menu.close()
	_end()
