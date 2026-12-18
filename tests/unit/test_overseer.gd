extends TestCase
## Step 225 (plan row R3-06): the Overseer (region 3's hovering commander drone: orders, Reboot, Lockdown
## posts, Focus), its Guard and Repair drones, and the Prototype Elite modules.

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, variant: Enums.Variant = Enums.Variant.NORMAL,
		mode: Enums.Mode = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, variant, 13, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _clean() -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is LockdownRing or n is RobotWreck:
			n.free()


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	_clean()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func test_data_profiles_and_models() -> void:
	for k in ["Overseer", "Guard Drone", "Repair Drone"]:
		check(SliceContent.ENEMIES.has(k), "%s is in the roster" % k)
		var id := ModelLibrary.id_for(k)
		check(ModelLibrary.has_recipe(id), "%s has a rig" % k)
		check(ModelLibrary.art_path(id) != "", "%s has its Blender model" % k)
		eq(EnemyProfiles.family(k), &"robot", "%s is a robot" % k)
	check(EnemyProfiles.is_commander("Overseer"), "the Overseer is a commander")
	eq(Encounter.role("Overseer"), "commander")
	eq(Encounter.role("Guard Drone"), "underling")
	eq(Encounter.role("Repair Drone"), "underling")
	check(bool(EnemyProfiles.of("Overseer").reboots), "it reboots wrecks")
	check(bool(EnemyProfiles.of("Overseer").hover), "it hovers")
	eq(EnemyProfiles.of("Overseer").special, "overseer")
	check(float(EnemyProfiles.of("Overseer").lock_tell) >= 1.0, "Lockdown has a held tell of a second or more")
	check(float(EnemyProfiles.of("Overseer").focus_tell) >= 0.8, "Focus has a held tell")
	eq(EnemyProfiles.underling_duty("Guard Drone"), &"ward")
	eq(EnemyProfiles.underling_duty("Repair Drone"), &"mend")
	for a in ["ov_ready", "ov_lash", "ov_order", "ov_cast", "gd_bolt", "rd_pulse"]:
		check(not EnemyMoves.KEYS.get(a, []).is_empty(), "%s has keys" % a)
	check(EnemyMoves.CONTACT.has("ov_cast") and EnemyMoves.CONTACT.has("ov_lash"), "its blows have contact frames")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 60:
		seen[Encounter.underling(rng, "Overseer")] = true
		check(not ["Warden", "Mender"].has(Encounter.underling(rng, "Overseer")), "the Overseer brings drones")
	eq(seen.size(), 2, "both drones come up")
	check(["Warden", "Mender"].has(Encounter.underling(rng, "Warcaller")), "a Warcaller still brings a Warden or Mender")
	check(["Warden", "Mender"].has(Encounter.underling(rng)), "no lead kind: the old odds")


func test_hover_and_squad() -> void:
	var pc := _player(FAR)
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -6), pc)
	check(o.flies(), "it hovers like a flyer")
	check(o.squad != null, "a commander has a squad")
	var g := _enemy("Gristlehop", FAR + Vector3(2, 0, -4), pc)
	o.squad.add(g)
	check(o.squad.has(g), "it musters")
	_free([o, g, pc])


func test_lockdown_ring() -> void:
	var pc := _player(FAR)
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -8), pc)
	var g := _enemy("Gristlehop", FAR + Vector3(2, 0, -10), pc)
	o.squad.add(g)
	var spot := o.lockdown_spot()
	check(spot.distance_to(g.global_position) < 3.0, "Lockdown goes round its squad (%s)" % spot)
	o._overseer_turn = 0
	o._start_special()   # turn 1: Lockdown (you are in range)
	eq(o._state, Enemy.State.SPECIAL, "it holds its cast")
	var lockdowns := Enemy.lockdowns
	check(_root().get_children().any(func(n): return n is AttackTelegraph), "a red ring shows where the posts rise")
	check(not _root().get_children().any(func(n): return n is LockdownRing), "no posts yet: the tell comes first")
	_run(o, func(): return _root().get_children().any(func(n): return n is LockdownRing), 80)
	eq(Enemy.lockdowns, lockdowns + 1, "the ring went up")
	var ring: LockdownRing = null
	for n in _root().get_children():
		if n is LockdownRing:
			ring = n
	check(ring != null, "a ring stands")
	eq(ring.posts.size(), 4, "four posts")
	eq(ring.live_posts(), 4, "all standing")
	eq(ring.segments().size(), 4, "four beams")
	# A player on a beam is burned, once per `again` seconds, never at an enemy.
	var seg: Array = ring.segments()[0]
	var mid: Vector3 = (seg[0] + seg[1]) * 0.5
	pc.global_position = mid
	check(ring.crosses(pc.global_position), "standing on a beam crosses it")
	pc.global_position = ring.center
	check(not ring.crosses(pc.global_position), "the middle of the ring is safe")
	pc.global_position = mid
	var before := pc.hp
	var dmg := ring.burn(pc)
	check(dmg >= 1.0 and pc.hp < before, "the beam burns (%.1f)" % dmg)
	check(pc.statuses.has(Enums.Status.BURN), "and leaves Burn")
	var share := dmg / pc.max_hp
	check(share <= LockdownRing.SHARE * 1.01, "a share of max HP, cut by resistance (%.3f)" % share)
	# Two blows break a post; its two beams go dark.
	var p0: LockdownPost = ring.posts[0]
	check(not p0.strike(), "one blow cracks it")
	check(p0.strike(), "the second breaks it")
	eq(ring.live_posts(), 3, "three posts left")
	eq(ring.segments().size(), 2, "two beams left (a broken post darkens both)")
	# The Overseer falling ends the ring.
	o.hp = 0.0
	ring._physics_process(0.05)
	check(ring.over, "the ring ends when the Overseer falls")
	_free([o, g, pc])


func test_lockdown_ends_on_time_and_two_posts() -> void:
	var pc := _player(FAR)
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -8), pc)
	var ring := LockdownRing.raise(_root(), o, FAR + Vector3(0, 0, -10), 3.6, 4, 6.0)
	for i in 70:
		ring._physics_process(0.1)
	check(ring.over, "it ends after its time")
	var r2 := LockdownRing.raise(_root(), o, FAR + Vector3(0, 0, -10), 3.6, 4, 6.0)
	r2.posts[0].break_down()
	r2.posts[1].break_down()
	r2.posts[2].break_down()
	check(r2.over, "with fewer than two posts standing there is no ring")
	_free([o, pc])


func test_focus_marks_you() -> void:
	var pc := _player(FAR)
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -8), pc)
	var g := _enemy("Mirebulb", FAR + Vector3(3, 0, -10), pc)
	o.squad.add(g)
	var calls := Enemy.focus_calls
	o._overseer_turn = 1   # next is turn 2: Focus
	o._start_special()
	eq(o._state, Enemy.State.SPECIAL)
	check(not pc.statuses.has(Enums.Status.EXPOSED), "not yet: it holds its aim first")
	check(_root().get_children().any(func(n): return n is AttackTelegraph), "a red line shows the mark coming")
	_run(o, func(): return Enemy.focus_calls > calls, 80)
	eq(Enemy.focus_calls, calls + 1, "Focus landed")
	check(pc.statuses.has(Enums.Status.EXPOSED), "you are Exposed")
	eq(o.squad.order, "volley", "its shooters turn on you")
	_free([o, g, pc])


func test_reboot_with_an_overseer_near() -> void:
	var pc := _player(FAR)
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -8), pc)
	var b := _enemy("Bulwark", FAR + Vector3(4, 0, -8), pc)
	b.hp = 0.0
	var wreck := RobotWreck.leave(b)
	check(wreck != null, "a Bulwark leaves a wreck")
	check(wreck.overseer_near(), "the Overseer is within 10 m")
	wreck._process(0.1)
	check(wreck.countdown > 0.0 and wreck.countdown < 6.0, "the reboot countdown runs (%.1f)" % wreck.countdown)
	o.global_position = FAR + Vector3(0, 0, -40)
	wreck._process(0.1)
	check(wreck.countdown < 0.0, "out of its range the countdown stops")
	_free([o, b, pc])


func test_prototype_modules() -> void:
	var pc := _player(FAR)
	var hard := _enemy("Bulwark", FAR + Vector3(0, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	check(hard.module != null, "an Elite robot on Hard rolls a module")
	var plain := _enemy("Bulwark", FAR + Vector3(6, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.NORMAL)
	check(plain.module == null, "an Elite on Normal has none in the field")
	var regular := _enemy("Bulwark", FAR + Vector3(9, 0, -8), pc, Enums.Variant.NORMAL, Enums.Mode.HARD)
	check(regular.module == null, "a plain robot has none")
	var brute := _enemy("Rustcarapace", FAR + Vector3(12, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	check(brute.module == null, "an Experiment or a creature has none (robots only)")
	# In an Overseer's warband an Elite carries one on Normal too.
	var o := _enemy("Overseer", FAR + Vector3(0, 0, -20), pc)
	o.squad.add(plain)
	check(plain.module != null, "an Overseer's warband Elite is a Prototype on any mode")
	var seen := {}
	for i in 40:
		var e := Enemy.new()
		e.setup("Sentry", 5, Enums.Variant.ELITE, 100 + i, Enums.Mode.HARD)
		if e.module != null:
			seen[e.module.id] = true
		e.free()
	eq(seen.size(), PrototypeModule.MODULES.size(), "every module comes up (%s)" % [seen.keys()])
	# Shield emitter: damage cut while it stands; three blows break it; the kill pays an extra roll.
	var shielded := _enemy("Bulwark", FAR + Vector3(15, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	shielded.module.queue_free()
	shielded.module = null
	var m := PrototypeModule.attach(shielded, &"shield_emitter")
	eq(m.damage_taken_mult(), PrototypeModule.SHIELD_TAKEN, "the emitter cuts damage")
	check(not m.strike() and not m.strike(), "two blows crack it")
	check(m.strike(), "the third breaks it")
	eq(m.damage_taken_mult(), 1.0, "broken: full damage")
	check(shielded.module_broken, "the kill will pay one extra roll")
	# Overclock: Rallied until it breaks.
	var oc := _enemy("Bulwark", FAR + Vector3(18, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	oc.module.queue_free()
	oc.module = null
	var om := PrototypeModule.attach(oc, &"overclock")
	check(oc.statuses.has(Enums.Status.RALLIED), "overclocked: Rallied")
	om.break_off()
	check(not oc.statuses.has(Enums.Status.RALLIED), "broken: no longer")
	# Mine layer: a red circle at its feet.
	var ml := _enemy("Bulwark", FAR + Vector3(21, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	ml.module.queue_free()
	ml.module = null
	var mm := PrototypeModule.attach(ml, &"mine_layer")
	var n0 := _root().get_children().filter(func(n): return n is AttackTelegraph).size()
	mm.lay_mine()
	eq(_root().get_children().filter(func(n): return n is AttackTelegraph).size(), n0 + 1, "a mine's circle")
	# Repair arm: the wreck stands up by itself, once.
	var ra := _enemy("Bulwark", FAR + Vector3(24, 0, -8), pc, Enums.Variant.ELITE, Enums.Mode.HARD)
	ra.module.queue_free()
	ra.module = null
	PrototypeModule.attach(ra, &"repair_arm")
	ra.hp = 0.0
	var wreck := RobotWreck.leave(ra)
	check(wreck != null and wreck.self_reboot, "the repair arm's wreck reboots itself")
	wreck._process(0.1)
	check(wreck.countdown > 0.0, "with no Overseer near, the countdown still runs")
	_free([hard, plain, regular, brute, o, shielded, oc, ml, ra, pc])
