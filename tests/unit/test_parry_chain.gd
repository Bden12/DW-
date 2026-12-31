extends TestCase
## Step 563 (docs/PLAN-revision-1.md C2): a parry pays off. It readies the next at once (a window that catches nothing
## still costs the cooldown), parries chain into a counterburst, and a red circle on you says "parry now".

const FAR := Vector3(900, 0, 900)   # clear of anything another test leaves in the tree


## A hazard's stand-in: a scene node, not an enemy, that waits on a telegraph.
class Listener extends Node3D:
	var hits := 0

	func hit(_center: Vector3, _radius: float) -> void:
		hits += 1

	func listen(t: AttackTelegraph) -> void:
		t.landed.connect(func(_c: Vector3, _r: float): hits += 1)


func _player() -> PlayerController:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.model = null
	pc.global_position = FAR
	pc.max_hp = 9999.0
	pc.hp = 9999.0
	return pc


func _enemy(kind: String, at: Vector3, e: Enemy = null) -> Enemy:
	if e == null:
		e = Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 3)
	own(e)
	TestCase.tree.root.add_child(e)
	e.add_to_group("enemies")
	e.global_position = FAR + at
	e.max_hp = 100000.0
	e.hp = 100000.0
	return e


func _blow(dmg: int = 40, guardable: bool = true) -> Dictionary:
	return {"damage": dmg, "crit": false, "blocked": false, "telegraphed": not guardable, "guardable": guardable}


## A fresh press of the guard, as _update_guard makes one.
func _press(pc: PlayerController) -> void:
	pc.guard_down()
	pc._press_age = 0.0
	pc.guard_up()


func _parry_one(pc: PlayerController, e: Enemy) -> void:
	_press(pc)
	pc.receive(_blow(), e)


func test_a_parry_readies_the_next() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	_parry_one(pc, e)
	pc._update_guard(0.05)
	_press(pc)
	check(pc.parry_open(), "ready again at once after a parry")
	var hp := pc.hp
	pc.receive(_blow(100, false), e)
	eq(pc.hp, hp, "and it parries")
	eq(pc.parries, 2)


func test_a_window_that_catches_nothing_costs_the_cooldown() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	_parry_one(pc, e)
	_press(pc)                       # catches nothing
	pc._update_guard(0.2)
	_press(pc)
	check(not pc.parry_open(), "mashing still doesn't parry")
	pc._update_guard(Tuning.PARRY_COOLDOWN - 0.3)
	_press(pc)
	check(not pc.parry_open(), "not before the whole cooldown")
	pc._update_guard(0.2)
	_press(pc)
	check(pc.parry_open(), "then it opens")


func test_one_press_is_one_parry_however_many_it_catches() -> void:
	var pc := _player()
	var a := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	var b := _enemy("Gristlehop", Vector3(1.5, 0, 0))
	var fired := {}
	pc.build.fired.connect(func(t, _c): fired[t] = fired.get(t, 0) + 1)
	_parry_one(pc, a)
	pc.receive(_blow(), b)
	eq(pc.parries, 1, "one parry")
	eq(int(fired.get(BuildEvents.PARRY, 0)), 1, "perks, relics and tree nodes fire once")
	eq(pc._chain, 1, "one step of the chain")
	eq(b._state, Enemy.State.DAZED, "but both attackers reel")


func test_the_chain_counts_and_runs_out() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	_parry_one(pc, e)
	pc._update_guard(Tuning.PARRY_CHAIN_SECS - 0.1)
	_parry_one(pc, e)
	eq(pc._chain, 2, "within the time it counts up")
	pc._update_guard(Tuning.PARRY_CHAIN_SECS + 0.1)
	_parry_one(pc, e)
	eq(pc._chain, 1, "later it starts again")


func test_a_hit_that_gets_through_ends_the_chain() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	_parry_one(pc, e)
	pc._update_guard(Tuning.PARRY_WINDOW + 0.01)
	pc._press_age = 1.0               # held, not freshly pressed
	pc.guard_up()
	pc.receive(_blow(), e)
	eq(pc._chain, 1, "a blow your guard holds doesn't end it")
	pc.receive({"damage": 5, "crit": false, "blocked": false, "dot": true}, e)
	eq(pc._chain, 1, "nor a burning tick")
	pc.receive(_blow(40, false), e)
	eq(pc._chain, 0, "a special through the guard does")
	_parry_one(pc, e)
	pc.receive({"damage": 5, "crit": false, "blocked": false, "hazard": true}, null)
	eq(pc._chain, 0, "so does a hazard")


func test_the_third_parry_bursts() -> void:
	var pc := _player()
	var near_one := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	var beside := _enemy("Gristlehop", Vector3(3.5, 0, 0))
	var away := _enemy("Gristlehop", Vector3(14, 0, 0))
	var asleep := _enemy("Gristlehop", Vector3(-3, 0, 0))
	asleep.aggro_range = 8.0
	var fired := {}
	pc.build.fired.connect(func(t, _c): fired[t] = fired.get(t, 0) + 1)
	for i in 2:
		_parry_one(pc, near_one)
		check(beside._state != Enemy.State.DAZED, "no burst before the third")
	var near_hp := near_one.hp
	var beside_hp := beside.hp
	_parry_one(pc, near_one)
	eq(beside._state, Enemy.State.DAZED, "a neighbour staggers")
	near(beside._timer, Tuning.PARRY_BURST_STAGGER, 0.001, "briefly")
	check(beside.statuses.has(Enums.Status.EXPOSED), "and is left Exposed")
	check(near_one.statuses.has(Enums.Status.EXPOSED), "so is the attacker")
	check(near_one._timer > Tuning.PARRY_BURST_STAGGER, "whose longer stun isn't cut short")
	eq(beside.hp, beside_hp, "no damage from the burst")
	eq(near_one.hp, near_hp, "none to the attacker either")
	check(away._state != Enemy.State.DAZED and not away.statuses.has(Enums.Status.EXPOSED), "far ones are left alone")
	check(asleep._state != Enemy.State.DAZED and asleep.aggro_range > 0.0, "sleepers stay asleep")
	eq(pc._chain, 0, "the chain starts again")
	eq(int(fired.get(BuildEvents.PARRY, 0)), 3, "three parries, three times: the burst fires none of its own")


func test_bosses_take_a_counter_and_their_gauge_never_the_stagger() -> void:
	var pc := _player()
	var hop := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	var boss := _enemy("Spire Leviathan", Vector3(0, 0, -4.0), SpireLeviathan.new())
	var mini_boss := _enemy("Sluiceguard", Vector3(-4, 0, 0))
	_parry_one(pc, hop)
	_parry_one(pc, hop)
	var bhp := boss.hp
	var mhp := mini_boss.hp
	var gauge: float = boss.get("break_gauge")
	_parry_one(pc, hop)
	for b in [boss, mini_boss]:
		check(b._state != Enemy.State.DAZED, "%s is never staggered" % b.kind)
		check(not b.statuses.has(Enums.Status.EXPOSED), "%s is not left Exposed" % b.kind)
	check(boss.hp < bhp and mini_boss.hp < mhp, "they take the small counter")
	check(float(boss.get("break_gauge")) > gauge, "and the boss's break gauge shakes")


func test_a_boss_parried_third_takes_one_counter() -> void:
	var pc := _player()
	var hop := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	var mini_boss := _enemy("Sluiceguard", Vector3(-2, 0, 0))
	_parry_one(pc, hop)
	_parry_one(pc, hop)
	pc.rng.seed = 5
	var before := mini_boss.hp
	_parry_one(pc, mini_boss)
	var took := before - mini_boss.hp
	check(took > 0.0, "the counter")
	before = mini_boss.hp
	pc._chain = 0
	pc.rng.seed = 5
	_parry_one(pc, mini_boss)
	near(before - mini_boss.hp, took, 0.5, "the same as any parry: the burst doesn't counter it twice")


# --- "Parry now" ------------------------------------------------------------------------

func _circle(at: Vector3, secs: float = 1.0, color: Color = AttackTelegraph.DANGER) -> AttackTelegraph:
	var t := AttackTelegraph.circle(TestCase.tree.root, FAR + at, 2.0, secs, color)
	own(t)
	return t


func test_the_cue_is_for_a_red_circle_on_you_in_its_last_moment() -> void:
	var pc := _player()
	var t := _circle(Vector3(1, 0, 0))
	check(not t.cue_for(pc, 0.6), "not while it is filling")
	check(t.cue_for(pc, 0.44) and t.cue_for(pc, 0.2), "in the last 0.45 s (step 651)")
	check(not t.cue_for(pc, 0.0), "gone as it lands")
	check(not _circle(Vector3(6, 0, 0)).cue_for(pc, 0.2), "not one you stand outside")
	check(not _circle(Vector3.ZERO, 1.0, AttackTelegraph.BUFF).cue_for(pc, 0.2), "not a blue one")
	t._process(0.6)
	check(t.get_node_or_null("ParryNow") != null and not (t.get_node("ParryNow/Now") as Node3D).visible, "the ring, before a press would catch it")
	t._process(0.2)
	check((t.get_node("ParryNow/Now") as Node3D).visible, "and the arrowheads once it would")
	check(t.get_node_or_null("ParryNow") != null and (t.get_node("ParryNow") as Node3D).visible, "the ring shows")
	pc.global_position = FAR + Vector3(9, 0, 0)
	t._process(0.05)
	check(not (t.get_node("ParryNow") as Node3D).visible, "and hides as you step out")


func test_the_cue_never_shows_on_a_hazard() -> void:
	var pc := _player()
	var marked := _circle(Vector3.ZERO)
	marked.parry_cue = false
	check(not marked.cue_for(pc, 0.2), "a circle that says so")
	var tagged := _circle(Vector3.ZERO)
	tagged.set_meta(&"no_parry", true)
	check(not tagged.cue_for(pc, 0.2), "or carries the tag")
	var hazard := Listener.new()
	own(hazard)
	var t := _circle(Vector3.ZERO)
	t.landed.connect(hazard.hit)
	check(not t.cue_for(pc, 0.2), "a scene node that is no enemy waits on it: a hazard")
	var by_lambda := _circle(Vector3.ZERO)
	hazard.listen(by_lambda)
	check(not by_lambda.cue_for(pc, 0.2), "by a lambda too")
	var e := _enemy("Gristlehop", Vector3(0, 0, -5))
	var mine := _circle(Vector3.ZERO)
	mine.landed.connect(func(_c: Vector3, _r: float): e.wake())
	check(mine.cue_for(pc, 0.2), "an enemy's circle shows it")
	var theirs := _circle(Vector3.ZERO)
	theirs.landed.connect(e._on_slam_landed)
	check(theirs.cue_for(pc, 0.2), "by a method too")
