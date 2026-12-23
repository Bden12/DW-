extends TestCase
## Step 411 (PLAN-region3 "The alarm", D4): the Crucible's alarm in wings 1 and 3: raising, lockdown, ending, resetting.

const HALL := Vector2i(25, 42)          # outside both wings
const WEST_WAY := Vector2i(14, 41)      # wing 1, the way back
const EAST_WAY := Vector2i(40, 20)


func _dungeon(m: Enums.Mode = Enums.Mode.NORMAL) -> Crucible:
	var d := Crucible.new()
	d.mode = m
	TestCase.tree.root.add_child(d)
	return d


func _player(d: Crucible, cell: Vector2i) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.global_position = d.layout.center_v(cell)
	return pc


func _done(d: Crucible, pc: PlayerController) -> void:
	pc.free()
	d.free()


## Three different sources: a lockdown the way play reaches it.
func _lock(d: Crucible, pc: PlayerController, al: CrucibleAlarm) -> void:
	if al.wing == &"west":
		d._start_generator(0)
	for w in al.wires + al.rearm_wires:
		w.tripped.emit(pc)
	for s in al.watchers():
		al.alarm.sentry_spotted(s)


func test_the_wings_are_built_with_wires_boxes_and_a_way_round() -> void:
	var d := _dungeon()
	eq(d.alarms.keys(), [&"west", &"east"], "wings 1 and 3, not wing 2")
	var west: CrucibleAlarm = d.alarms[&"west"]
	var east: CrucibleAlarm = d.alarms[&"east"]
	eq([west.wires.size(), west.rearm_wires.size(), west.gates.size(), west.boxes.size()], [1, 2, 3, 2], "wing 1")
	eq([east.wires.size(), east.rearm_wires.size(), east.gates.size(), east.boxes.size()], [2, 0, 2, 1], "wing 3")
	eq(east.watchers().size(), 1, "a Sentry on watch before the Climb")
	for al in d.alarms.values():
		for b in al.boxes:
			check(al.has_point(b.position), "a box stands in its wing")
			check(d._keep_clear().has(b.position), "no prop hides it")
		for w in al.wires + al.rearm_wires:
			check(al.has_point(w.position + Vector3(0.5, 0, 0)), "a wire lies in its wing")
			check(d.layout.is_floor(d.layout.cell_of(w.position + Vector3(0.5, 0, 0.5)).x, d.layout.cell_of(w.position + Vector3(0.5, 0, 0.5)).y), "across a corridor")
	for w in west.rearm_wires:
		check(not w.active, "the way back's wires sleep until generator 1")
	check(not west.has_point(d.layout.center_v(HALL)) and not west.has_point(d.layout.center_v(Vector2i(25, 25))),
		"the hall and the atrium are outside")
	d.free()


func test_wires_and_sentries_raise_pips_once_each() -> void:
	var d := _dungeon()
	var pc := _player(d, EAST_WAY)
	var al: CrucibleAlarm = d.alarms[&"east"]
	var texts := []
	d.alarm_text.connect(func(t): texts.append(t))
	al.wires[0].tripped.emit(pc)
	eq(al.alarm.pips, 1, "a wire adds one")
	al.wires[0].tripped.emit(pc)
	eq(al.alarm.pips, 1, "the same wire doesn't add another")
	al.alarm.sentry_spotted(al.watchers()[0])
	eq(al.alarm.pips, 2, "a Sentry on watch adds one")
	eq((d.alarms[&"west"] as CrucibleAlarm).alarm.pips, 0, "the other wing doesn't hear it")
	check(not texts.is_empty() and String(texts[-1]).begins_with("ALARM"), "the HUD shows it")
	al.alarm.advance(LabAlarm.FALL + 0.1)
	al.alarm.advance(LabAlarm.FALL + 0.1)
	eq(al.alarm.pips, 0, "quiet brings it back to zero")
	eq(texts[-1], "", "and the bell goes")
	al.wires[0].tripped.emit(pc)
	eq(al.alarm.pips, 1, "after that the wire counts again")
	_done(d, pc)


func test_a_lockdown_warns_wakes_the_gates_and_drops_one_squad() -> void:
	var d := _dungeon()
	var pc := _player(d, WEST_WAY)
	var al: CrucibleAlarm = d.alarms[&"west"]
	for w in al.wires:   # before the generator: the three sources come by hand
		w.tripped.emit(pc)
	al.alarm.pips = 2
	al._counted.clear()
	al.wires[0].tripped.emit(pc)
	check(al.alarm.in_lockdown(), "three pips: lockdown")
	for g in al.gates:
		check(g.active and g.look() == &"idle", "a sleeping gate wakes with its quiet gap first")
	check(is_instance_valid(al.ring) and al.pod_left > 0.0, "a red circle first")
	var cell := d.layout.cell_of(al.pod_at)
	eq(d.layout.at(cell.x, cell.y), ".", "on a plain corridor cell, never in a room")
	check(al.pod_at.distance_to(pc.global_position) >= CrucibleAlarm.POD_NEAR, "not on top of you")
	al.step(GroundsPuzzles.POD_WARN * 0.5)
	eq(al.squad.size(), 0, "nobody yet")
	al.step(GroundsPuzzles.POD_WARN)
	check(al.squad.size() >= 5 and al.ring == null, "the squad stands where the circle was")
	al.alarm.advance(LabAlarm.LOCKDOWN + 0.1)
	check(not al.alarm.in_lockdown() and al.alarm.pips == 0, "20 s and it lifts by itself")
	for g in al.gates:
		check(not g.active, "the gates sleep again: no generator yet")
	# Again while the squad stands: no second one.
	al.alarm.pips = 2
	al.wires[0].tripped.emit(pc)
	check(al.alarm.in_lockdown() and al.pod_left == 0.0 and al.pods == 1, "no pod while the last squad stands")
	al.alarm.end_lockdown(true)
	for i in 5:
		for e in al.squad:
			if is_instance_valid(e):
				e.free()
		al.squad.clear()
		al.alarm.pips = 2
		al.wires[0].tripped.emit(pc)
		al.step(GroundsPuzzles.POD_WARN + 0.1)
		al.alarm.end_lockdown(true)
	eq(al.pods, CrucibleAlarm.PODS, "and never more than two in a run")
	_done(d, pc)


func test_a_box_ends_it_and_calls_the_pod_off() -> void:
	var d := _dungeon()
	var pc := _player(d, WEST_WAY)
	var al: CrucibleAlarm = d.alarms[&"west"]
	d._start_generator(0)
	for w in al.wires + al.rearm_wires:
		check(w.active, "generator 1 arms every wire")
		w.tripped.emit(pc)
	check(al.alarm.in_lockdown() and al.pod_left > 0.0, "three wires: lockdown")
	check(al.boxes[1].strike(), "a blow breaks the box")
	check(not al.alarm.in_lockdown() and al.alarm.silenced and al.ring == null, "over, silent, the pod called off")
	al.step(5.0)
	eq(al.squad.size(), 0, "no squad came")
	for w in al.wires + al.rearm_wires:
		check(not w.active, "the wires are dark")
	for g in al.gates:
		check(g.active, "the generator's gates keep cycling")
	_done(d, pc)


func test_the_generator_wakes_a_silenced_wing_only_with_a_box_left() -> void:
	var d := _dungeon()
	var al: CrucibleAlarm = d.alarms[&"west"]
	al.boxes[0].strike()
	check(al.alarm.silenced, "silent on the way in")
	d._start_generator(0)
	check(not al.alarm.silenced and al.rearm_wires[0].active, "the generator wakes it: a box still stands")
	al.boxes[1].strike()
	check(al.alarm.silenced, "the second box ends it for good")
	# The saved run comes back the same way.
	var again := _dungeon()
	for k in d.run.keys:
		again.run.add_key(k)
	again.restore_run()
	var back: CrucibleAlarm = again.alarms[&"west"]
	check(back.boxes[0].broken and back.boxes[1].broken and back.alarm.silenced, "a reload keeps the smashed boxes")
	check(not (again.alarms[&"east"] as CrucibleAlarm).alarm.silenced, "and the other wing's alarm")
	d.free()
	again.free()
	var both := _dungeon()
	for b in (both.alarms[&"west"] as CrucibleAlarm).boxes:
		b.strike()
	both._start_generator(0)
	check((both.alarms[&"west"] as CrucibleAlarm).alarm.silenced, "no box left: it stays silent")
	both.free()


func test_a_sealed_room_holds_the_alarm() -> void:
	var d := _dungeon()
	var pc := _player(d, WEST_WAY)
	var al: CrucibleAlarm = d.alarms[&"west"]
	_lock(d, pc, al)
	check(al.alarm.in_lockdown() and al.pod_left > 0.0, "lockdown with a pod on its way")
	var room: AmbushRoom = d.rooms.filter(func(r): return r.room_id == &"gen1")[0]
	pc.global_position = room.global_position
	room.logic.player_entered()
	check(room.is_sealed(), "generator 1's room shuts")
	al.step(0.1)
	check(al.ring == null and al.pod_left == 0.0, "the pod is called off: nothing lands on a sealed fight")
	al.alarm.advance(LabAlarm.LOCKDOWN + 0.1)
	check(not al.alarm.in_lockdown(), "the clock runs out behind the doors")
	al.wires[0].tripped.emit(pc)
	eq(al.alarm.pips, 0, "nothing raises it in there")
	al.alarm.pips = 2
	al.step(0.1)
	al.alarm.advance(LabAlarm.FALL * 3.0)
	eq(al.alarm.pips, 2, "a sealed fight isn't quiet: the pips keep still")
	room.reset()
	al.step(0.1)
	al.alarm.advance(LabAlarm.FALL + 0.1)
	eq(al.alarm.pips, 1, "outside they fall again")
	_done(d, pc)


func test_an_ambush_rooms_sentry_never_raises_it() -> void:
	var d := _dungeon()
	var pc := _player(d, EAST_WAY)
	var al: CrucibleAlarm = d.alarms[&"east"]
	var s := d._patrol("Sentry", d.layout.center_v(Vector2i(40, 21)))
	s.add_to_group(&"room_reactor")
	al.alarm.sentry_spotted(s)
	eq(al.alarm.pips, 0, "a wave's Sentry doesn't count")
	eq(al.watchers().size(), 1, "and isn't on watch")
	_done(d, pc)


func test_the_last_sentry_down_ends_it() -> void:
	var d := _dungeon()
	var pc := _player(d, EAST_WAY)
	var al: CrucibleAlarm = d.alarms[&"east"]
	_lock(d, pc, al)
	check(al.alarm.in_lockdown(), "two wires and the Sentry: lockdown")
	al.step(0.1)
	check(al.alarm.in_lockdown(), "it stands, so it goes on")
	for s in al.watchers():
		s.free()
	al.step(0.1)
	check(not al.alarm.in_lockdown() and al.ring == null, "the last Sentry down lifts it")
	_done(d, pc)


func test_leaving_the_wing_and_a_knock_out_clear_it() -> void:
	var d := _dungeon()
	var pc := _player(d, WEST_WAY)
	var al: CrucibleAlarm = d.alarms[&"west"]
	var texts := []
	d.alarm_text.connect(func(t): texts.append(t))
	_lock(d, pc, al)
	pc.global_position = d.layout.center_v(HALL)
	al.step(0.1)
	check(not al.alarm.in_lockdown() and al.alarm.pips == 0 and al.ring == null, "outside the wing it is over")
	eq(texts[-1], "", "and off the HUD")
	pc.global_position = d.layout.center_v(WEST_WAY)
	_lock(d, pc, al)
	al.step(GroundsPuzzles.POD_WARN + 0.1)
	check(al.squad.size() > 0, "a squad landed")
	d.reset_unfinished_rooms()
	check(not al.alarm.in_lockdown() and al.alarm.pips == 0 and al.squad.is_empty(), "a knock-out clears the lockdown and the squad")
	check(al.gates.all(func(g): return g.active), "the generator's gates stay on")
	_done(d, pc)


func test_the_grounds_alarm_doesnt_hear_the_crucible() -> void:
	var f := AetherworksField.new()
	f.rng.seed = 1
	f.zone_min = 38
	f.zone_max = 43
	TestCase.tree.root.add_child(f)
	var d := _dungeon()
	var s: Enemy = (d.alarms[&"east"] as CrucibleAlarm).watchers()[0]
	TestCase.tree.call_group("alarm_listeners", "sentry_spotted", s)
	eq(f.puzzles.alarm.pips, 0, "a Crucible Sentry is not the Grounds' business")
	d.free()
	f.free()


## Step 430: a generator used to deploy a Sentry in the middle of the safe room `Q` (GDD 09: no spawns).
func test_no_sentry_post_lies_in_a_safe_room() -> void:
	var l := Crucible.make_layout(Enums.Mode.HARD)
	var posts: Array[Vector2i] = []
	for gen: int in Crucible.REARM:
		posts.append_array(Crucible.REARM[gen].posts)
	for wing: StringName in Crucible.ALARMS:
		for post: Array in Crucible.ALARMS[wing].posts:
			posts.append(l.cell_of(l.center_v(post[0]) + post[1]))
	for cell in posts:
		check(l.is_floor(cell.x, cell.y), "the post at %s stands on floor" % cell)
		check(not l.at(cell.x, cell.y) in ["Q", "q", "u", "z"], "the post at %s is outside the safe room and the shrine rooms" % cell)
	check(posts.size() >= 6, "the wings still have their Sentries (%d)" % posts.size())
