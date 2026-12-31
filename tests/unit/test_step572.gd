extends TestCase
## Step 572 (revision 1 O2; GDD 09 "Ordeals"): the Ordeals of regions 2 to 4: that each can be won, by any weapon, and is lost for the reason
## it gives, and that its landmark stands clear. tools/ordeal_bot.gd plays them for real.

const FAR := Vector3(-2600, 0, 2600)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _try(o: Ordeal, mode := Enums.Mode.NORMAL) -> PlayerController:
	Reactions.clock_override = 100.0
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR
	o.mode = mode
	o.level = 14
	o.position = FAR
	o.arena_at = FAR + Vector3(0, 0, 400)
	_root().add_child(o)
	o.enter(pc)
	pc.global_position = o.arrival()
	return pc


func _done(set_: Array) -> void:
	for n in set_:
		n.free()
	for e in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("enemies"):
		e.free()
	for n in _root().get_children():
		if n is Label3D or n is AttackTelegraph:
			n.free()
	GroupTactics.clear_bookings()
	Reactions.clock_override = -1.0


## A blow of `pc`'s, as its weapon lands one.
func _hit(pc: PlayerController, g: OrdealGuardian) -> void:
	g.receive({"damage": 5, "crit": false, "blocked": false, "dot": false}, pc)


func _pass(o: Ordeal, secs: float) -> void:
	Reactions.clock_override += secs
	for g in (o as OrdealLights).living():
		g._quiet = maxf(g._quiet - secs, 0.0)
		g.statuses.tick(secs)
	o._physics_process(secs)


func _lamp(o: OrdealLights, status: int) -> OrdealLantern:
	for l in o.lanterns:
		if l.status == status:
			return l
	return null


## Strikes every guardian's layers open at the lanterns it names.
func _crack_all(pc: PlayerController, o: OrdealLights) -> void:
	for g in o.living():
		while not g.is_done() and is_instance_valid(g):
			for s in g.pair():
				var l := _lamp(o, s)
				l.wake()
				g.global_position = l.global_position
				_hit(pc, g)
			_pass(o, 1.0)
			if not is_instance_valid(g) or g.is_dead():
				break


# --- Gloamfen: the Lantern Rite ------------------------------------------------------------------------

func test_the_rite_is_won_by_combos_alone() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var o := OrdealLanternRite.new()
		var pc := _try(o, mode)
		for i in 12:
			_pass(o, 2.0)
			_crack_all(pc, o)
			if o.state != Ordeal.State.RUN:
				break
		check(o.is_won(), "mode %d: won" % mode)
		eq(o.cracks, OrdealLanternRite.layers_in(o.table()), "every layer cracked")
		_done([o, pc])
	check(OrdealLanternRite.layers_in(OrdealLanternRite.HARD_WAVES) > OrdealLanternRite.layers_in(OrdealLanternRite.WAVES), "Hard asks for more")


func test_no_blow_marks_a_husk_and_the_wrong_light_is_wasted() -> void:
	var o := OrdealLanternRite.new()
	var pc := _try(o)
	_pass(o, 2.0)
	var g: OrdealGuardian = o.living()[0]
	var hp := g.hp
	g.position = Vector3.ZERO
	g.receive({"damage": 999999, "crit": true, "blocked": false, "dot": false}, pc)
	eq(g.hp, hp, "not a scratch")
	eq(g.statuses.active.size(), 0, "and no light in the open")
	var a: OrdealLantern = _lamp(o, g.pair()[0])
	g.global_position = a.global_position
	_hit(pc, g)
	check(g.statuses.has(a.status), "it takes the lantern's light")
	check(not a.burning(), "which is spent")
	_pass(o, 0.5)
	var wrong: OrdealLantern = o.lanterns.filter(func(l): return not l.status in g.pair())[0]
	g.global_position = wrong.global_position
	_hit(pc, g)
	check(g.statuses.active.is_empty(), "the wrong light puts out the right one")
	eq(g.layer, 0)
	a.wake()
	g.global_position = a.global_position
	_hit(pc, g)
	_pass(o, o.hold + 0.5)
	eq(g.lacks(), -1, "the light went out")
	eq(o.cracks, 0)
	_done([o, pc])


func test_struck_beside_a_lantern_you_take_its_light() -> void:
	var o := OrdealLanternRite.new()
	var pc := _try(o)
	var l: OrdealLantern = o.lanterns[0]
	pc.global_position = l.global_position
	pc.damaged.emit(pc, {"damage": 10, "dot": false})
	check(pc.statuses.has(l.status), "you burn")
	check(not l.burning(), "and the lantern is spent")
	_done([o, pc])


func test_every_weapon_and_form_can_crack_a_shell() -> void:
	for f in SliceContent.FAMILIES:
		var o := OrdealLanternRite.new()
		var pc := _try(o)
		pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(f)))
		_pass(o, 2.0)
		var g: OrdealGuardian = o.living()[0]
		_crack_all(pc, o)
		eq(o.cracks, 1, "%s" % f)
		_done([o, pc])


## A build that brings a status of its own may use it: it is one half of the pair.
func test_your_own_status_counts() -> void:
	var o := OrdealLanternRite.new()
	var pc := _try(o)
	_pass(o, 2.0)
	var g: OrdealGuardian = o.living()[0]
	pc.inflict(g, g.pair()[0], 5.0)
	check(g.statuses.has(g.pair()[0]), "it takes hold")
	var l := _lamp(o, g.pair()[1])
	g.global_position = l.global_position
	_hit(pc, g)
	eq(o.cracks, 1)
	_done([o, pc])


# --- In the fields ---------------------------------------------------------------------------------------

func _clear_landmark(f: FieldArea, kind: Variant) -> void:
	f.rng.seed = 5
	_root().add_child(f)
	var o := f.ordeal
	check(is_instance_of(o, kind), "its Ordeal")
	check(not Ordeals.find(o.id).is_empty(), "with its row")
	check(o.door != null and o.ring == null, "a door, and no arena until someone goes in")
	var cell := f.layout.cell_of(o.door_step())
	check(f.walkable(cell.x, cell.y), "you can stand at the door")
	var at := Vector2(o.position.x, o.position.z)
	for c in f.chests + f.npcs + f.blooms:
		check(at.distance_to(Vector2(c.position.x, c.position.z)) > 7.0, "clear of %s at %s" % [c.name, c.position])
	var was := f.arrival_point()
	for stop in f.route():
		if not stop.has("at"):   # hanging from a star anchor
			was = stop.get("to", was)
			continue
		check(at.distance_to(Vector2(stop.at.x, stop.at.z)) > 3.5, "never on the route (%s)" % stop.at)
		for w in f.nav_path(was, stop.at):
			var near := Geometry3D.get_closest_point_to_segment(o.door.global_position, was, w)
			check(near.distance_to(o.door.global_position) > o.door.talk_range + 1.5, "the walk passes clear of the door (%s)" % w)
			was = w
	check(not f.bounds().grow(100.0).has_point(Vector2(o.arena_at.x, o.arena_at.z)), "the ring is a place of its own")
	f.free()


func test_gloamfen_has_its_landmark_clear_of_everything() -> void:
	_clear_landmark(GloamfenField.new(), OrdealLanternRite)


func test_the_aetherworks_has_its_landmark_clear_of_everything() -> void:
	_clear_landmark(AetherworksField.new(), OrdealColdCore)


# --- The Aetherworks: the Cold Core ------------------------------------------------------------------------

func test_every_lap_can_be_crossed_and_is_worth_crossing() -> void:
	for hard in [false, true]:
		for n in OrdealColdCore.LAPS.size() + 1:
			var c := OrdealColdCore.make_course(n, hard)
			_root().add_child(c)
			eq(c.validate(), [] as Array[String], "lap %d hard %s: every jump can be made" % [n + 1, hard])
			eq(c.shape_issues(), [] as Array[String], "lap %d hard %s: its shape" % [n + 1, hard])
			c.free()


## Stands `pc` on plate `i` of the lap and lets the Ordeal see it.
func _stand(pc: PlayerController, o: OrdealColdCore, i: int) -> void:
	pc.global_position = o.course.mark(i)
	pc.velocity = Vector3.ZERO
	o._stood(i)


func test_the_core_is_won_by_running_every_lap_in_order() -> void:
	for f in ["Longblade", "Rifle", "Staff"]:   # nothing in it asks what you hold
		var o := OrdealColdCore.new()
		var pc := _try(o)
		pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(f)))
		_stand(pc, o, 0)
		eq(o.lap, 0, "standing at the breaker is not a lap")
		_stand(pc, o, o.course.platforms.size() - 1)
		_stand(pc, o, 0)
		eq(o.lap, 0, "nor is going round the wrong way")
		for lap in 4:
			for i in range(1, o.course.platforms.size()):
				_stand(pc, o, i)
			if lap < 3:
				_stand(pc, o, 0)
				eq(o.lap, lap + 1, "%s: breaker %d" % [f, lap + 1])
		check(o.is_won(), "%s: the core wakes" % f)
		_done([o, pc])


func test_a_raised_plate_stands_clear_of_a_low_fence() -> void:
	check(OrdealColdCore.HIGH > LaserHazard.LOW_H, "over it")
	for row in OrdealColdCore.LAPS:
		check(row.plates.any(func(p): return p != null and p[1] > LaserHazard.LOW_H), "every lap has one")
	var o := OrdealColdCore.new()
	var pc := _try(o)
	var f: LaserHazard = o.fences[0]
	var d := Vector2.from_angle(f._sweeper_angle(f._t)) * OrdealColdCore.R
	var hp := pc.hp
	f.advance(0.0, [_at(pc, o.arena_at + Vector3(d.x, OrdealColdCore.HIGH, d.y))])
	eq(pc.hp, hp, "it passes under you")
	f.advance(0.0, [_at(pc, o.arena_at + Vector3(d.x, 0, d.y))])
	near(hp - pc.hp, roundf(pc.max_hp * Tuning.ORDEAL_FENCE_HIT[0]), 2.0, "a touch is a share of your health")
	_done([o, pc])


func _at(pc: PlayerController, p: Vector3) -> PlayerController:
	pc.global_position = p
	return pc


func test_the_chasing_fence_never_gathers_in_front_of_you() -> void:
	var o := OrdealColdCore.new()
	var pc := _try(o)
	o.lap = 1
	o._set_lap(1)
	pc.global_position = o.arena_at + OrdealColdCore.slot(4, -1)
	o._gather()
	var d := pc.global_position - o.arena_at
	var off := angle_difference(o.chaser._sweeper_angle(o.chaser._t), atan2(d.z, d.x))
	near(absf(off), OrdealColdCore.LEAD, 0.01, "a lead again")
	check(signf(off) == signf(o.chaser.tip_speed), "and it comes from behind")
	_done([o, pc])


func test_skyreach_has_its_landmark_clear_of_everything() -> void:
	_clear_landmark(SkyreachField.new(), OrdealStarStair)


# --- Skyreach: the Star Stair ----------------------------------------------------------------------------

func test_both_crossings_can_be_made_and_are_worth_making() -> void:
	for hard in [false, true]:
		for n in 2:
			var c := OrdealStarStair.make_crossing(n, hard)
			_root().add_child(c)
			eq(c.validate(), [] as Array[String], "crossing %d hard %s: every jump can be made" % [n + 1, hard])
			eq(c.shape_issues(), [] as Array[String], "crossing %d hard %s: its shape" % [n + 1, hard])
			c.free()


func _parry_open(pc: PlayerController, o: OrdealStarStair) -> void:
	for i in 9:
		if not o.living()[0].sealed:
			return
		pc.parries += 1
		_pass(o, 0.1)


func test_the_stair_is_won_by_parries_combos_and_crossings() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		for f in SliceContent.FAMILIES:   # step 570: every family, as the Rite
			var o := OrdealStarStair.new()
			var pc := _try(o, mode)
			pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(f)))
			for i in 3:
				_pass(o, 2.0)
				var g: OrdealGuardian = o.living()[0]
				for n in g.layers.size():
					check(g.sealed, "sealed before layer %d" % (n + 1))
					_parry_open(pc, o)
					check(not g.sealed, "parried open")
					for s in g.pair():
						var l := _lamp(o, s)
						g.global_position = l.global_position
						_hit(pc, g)
						if is_instance_valid(g) and not g.is_done():
							_pass(o, 0.1)
					if o.state == Ordeal.State.RUN:
						_pass(o, 1.0)   # its shell is hard for a moment after a crack
				if i < 2:
					check(o.crossing, "the way opens")
					check(o._gates["%dn" % i].bar.visible == false, "north")
					pc.global_position = o.centre(i + 1) + Vector3(0, 0, 5)
					o._arrive(i + 1)
			check(o.is_won(), "%s mode %d: won" % [f, mode])
			eq(o.cracks, o.layers_all())
			_done([o, pc])


func test_a_sealed_guardian_drinks_no_light_and_a_blow_mends_its_seal() -> void:
	var o := OrdealStarStair.new()
	var pc := _try(o)
	_pass(o, 2.0)
	var g: OrdealGuardian = o.living()[0]
	var l := _lamp(o, g.pair()[0])
	g.global_position = l.global_position
	_hit(pc, g)
	check(g.statuses.active.is_empty() and l.burning(), "sealed: nothing takes, nothing is spent")
	pc.parries += 1
	_pass(o, 0.1)
	var full: int = o.table()[0].parries
	eq(o.notches, full - 1)
	pc.damaged.emit(pc, {"damage": 10, "dot": false})
	eq(o.notches, full, "a blow puts it back")
	pc.damaged.emit(pc, {"damage": 10, "dot": false})
	eq(o.notches, full, "and never more than it had")
	_parry_open(pc, o)
	check(not g.sealed, "open")
	_pass(o, Tuning.ORDEAL_STAIR_OPEN[0] + 0.1)
	check(g.sealed, "too slow: it closes again")
	_done([o, pc])


## The names on its lanterns can always make the combos it asks for.
func test_every_isle_has_the_lanterns_its_guardian_needs() -> void:
	for t in [OrdealStarStair.ISLES, OrdealStarStair.HARD_ISLES]:
		for row in t:
			for id in row.layers:
				var p: Array = Reactions.PAIRS.filter(func(x): return x[0] == id)[0]
				check(p[2] in row.lamps and p[3] in row.lamps, "%s has both lights of %s" % [row.name, id])
	for t in [OrdealLanternRite.WAVES, OrdealLanternRite.HARD_WAVES]:
		for w in t:
			for h in w:
				for id in h:
					var p: Array = Reactions.PAIRS.filter(func(x): return x[0] == id)[0]
					check(p[2] in OrdealLanternRite.ORDER and p[3] in OrdealLanternRite.ORDER, "the Rite has both lights of %s" % id)


# --- Step 647: the Cold Core shows its way ------------------------------------------------------------------

func test_every_plate_points_to_the_next_and_only_the_next_is_framed() -> void:
	var o := OrdealColdCore.new()
	var pc := _try(o)
	for lap in 3:
		o.lap = lap
		o._set_lap(lap)
		var last := o.course.platforms.size() - 1
		for i in o.course.platforms.size():
			var a: Node3D = o._marks[i].arrow
			var want: Vector3 = o.course.platforms[0 if i == last else i + 1]._home - o.course.platforms[i]._home
			var points := a.global_transform.basis.x
			check(Vector2(points.x, points.z).normalized().dot(Vector2(want.x, want.z).normalized()) > 0.99, "lap %d plate %d points on" % [lap + 1, i])
		eq(o._marks.filter(func(m): return m.frame.visible).size(), 1, "one plate is framed")
		check(o._marks[1].frame.visible, "lap %d: the first one" % (lap + 1))
		_stand(pc, o, 1)
		check(o._marks[2].frame.visible and not o._marks[1].frame.visible, "and it moves on as you stand")
		for i in range(2, last + 1):
			_stand(pc, o, i)
		check(o._marks[0].frame.visible, "lap %d: then the breaker" % (lap + 1))
	_done([o, pc])


func test_the_cold_core_says_which_way_and_says_other_way_once_a_landing() -> void:
	var o := OrdealColdCore.new()
	var pc := _try(o)
	check(o.hud_state().line.contains("RIGHT"), "lap 1 goes right: %s" % o.hud_state().line)
	var last := o.course.platforms.size() - 1
	_stand(pc, o, 0)
	eq(o.other_way_cues, 0, "the breaker's own plate is not the wrong way")
	for k in 5:
		_stand(pc, o, last)
	eq(o.other_way_cues, 1, "landing the back way says so, once, however long you stand")
	eq(o.far, 0, "and counts for nothing, as before")
	_stand(pc, o, 0)
	_stand(pc, o, 1)
	_stand(pc, o, 3)
	eq(o.other_way_cues, 1, "skipping one plate is allowed, as before")
	_stand(pc, o, 1)
	eq(o.other_way_cues, 1, "a plate already passed is silent")
	o.lap = 1
	o._set_lap(1)
	check(o.hud_state().line.contains("LEFT"), "lap 2 turns round: %s" % o.hud_state().line)
	_done([o, pc])
