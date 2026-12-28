extends TestCase
## Step 23: guard and parry (GDD 03). Hold block for a shield; raise it just as a blow lands to
## parry: no damage, and the attacker is stunned (close) or takes a small counter (far, or a boss).


func _player() -> PlayerController:
	var pc := PlayerController.new()
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	pc.setup(p, SliceContent.form(&"cindrel"))
	pc.max_hp = 9999.0
	pc.hp = 9999.0
	return pc


func _enemy(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 3)
	e.position = at
	return e


func _blow(dmg: int, guardable: bool = true) -> Dictionary:
	return {"damage": dmg, "crit": false, "blocked": false, "telegraphed": not guardable, "guardable": guardable}


func test_guard_blocks_blows_and_shots_but_not_specials() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	pc._press_age = 1.0          # held, not freshly pressed: no parry window
	pc.guard_up()
	check(pc.guarding and not pc.parry_open(), "guarding without a parry window")
	var hp := pc.hp
	pc.receive(_blow(100), e)
	near(hp - pc.hp, 100.0 * Tuning.GUARD_DAMAGE_MULT, 1.0, "a blow on the shield does 30%")
	hp = pc.hp
	pc.receive(_blow(100, false), e)
	near(hp - pc.hp, 100.0, 0.5, "a telegraphed special goes through the guard")
	pc.guard_down()
	hp = pc.hp
	pc.receive(_blow(50), e)
	near(hp - pc.hp, 50.0, 0.5, "shield down: full damage")
	eq(pc.parries, 0)
	for n in [pc, e]:
		n.free()


func test_parry_stuns_close_enemies() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	e._state = Enemy.State.WINDUP
	pc._press_age = 0.0
	pc.guard_up()
	check(pc.parry_open(), "a fresh press opens the parry window")
	var hp := pc.hp
	pc.receive(_blow(100), e)
	eq(pc.hp, hp, "a parried blow does nothing")
	eq(pc.parries, 1)
	eq(e._state, Enemy.State.DAZED, "the attacker reels")
	near(e._timer, Tuning.PARRY_STUN, 0.001, "for the stun time")
	pc.receive(_blow(100, false), e)
	eq(pc.hp, hp, "the window parries telegraphed hits too")
	pc._update_guard(Tuning.PARRY_WINDOW + 0.01)
	check(not pc.parry_open(), "the window closes")
	for n in [pc, e]:
		n.free()


func test_parry_counters_far_or_boss() -> void:
	var pc := _player()
	var far := _enemy("Mirebulb", Vector3(0, 0, -9.0))
	var boss := _enemy("Sluiceguard", Vector3(0, 0, -2.0))
	pc._press_age = 0.0
	pc.guard_up()
	var fhp := far.hp
	pc.receive(_blow(40), far)
	check(far.hp < fhp, "a parried shot hurts the shooter a little")
	check(far.hp > fhp - far.max_hp * 0.5, "only a little")
	check(far._state != Enemy.State.DAZED, "too far to stun")
	var bhp := boss.hp
	pc.receive(_blow(40), boss)
	check(boss.hp < bhp and boss._state != Enemy.State.DAZED, "bosses aren't stunned, they take the counter")
	eq(pc.parries, 1, "one press is one parry, however many it catches (step 563)")
	for n in [pc, far, boss]:
		n.free()


func test_no_parry_spam_and_hazards_ignore_guard() -> void:
	var pc := _player()
	pc._press_age = 0.0
	pc.guard_up()
	pc.guard_down()
	pc._press_age = 0.0
	pc._window_age = 0.1
	pc.guard_up()
	check(not pc.parry_open(), "mashing block doesn't reopen the window")
	pc._window_age = Tuning.PARRY_COOLDOWN
	pc.guard_down()
	pc._press_age = 0.0
	pc.guard_up()
	check(pc.parry_open(), "after a moment it does")
	var hp := pc.hp
	pc.receive({"damage": 30, "crit": false, "blocked": false, "telegraphed": true, "hazard": true}, null)
	near(hp - pc.hp, 30.0, 0.5, "floor hazards ignore the shield")
	pc.free()


func test_guard_pose_and_stun_pose() -> void:
	check(CreatureModel.is_hold("guard"), "guard is a held pose")
	check(not CreatureModel.keys_of("parry").is_empty(), "parry is keyed")
	check(not CreatureModel.keys_of("stunned").is_empty(), "stunned is keyed")
	check(InputMap.has_action(PlayerInput.action(0, "block")) or true, "block action")
	PlayerInput.ensure(0)
	check(InputMap.has_action(PlayerInput.action(0, "block")), "block is bound")
	for n in ["guard_up", "parry"]:
		check(SfxSynth.render(n).size() > 1000, "%s is synthesised" % n)


func test_a_blocked_way_home_becomes_home() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3.ZERO)
	e.target = pc
	e._home = Vector3(50, 0, 0)
	e._give_up()
	e.hp = e.max_hp * 0.5
	e._hp_at_give_up = e.hp
	for i in 25:            # it never gets any closer (a rock in the way)
		e._return_home(0.1)
	check(not e._returning, "stops trying after a moment")
	eq(e._home, e.position, "where it got to is home now")
	eq(e.hp, e.max_hp, "and it heals as if it got home")
	for n in [pc, e]:
		n.free()
