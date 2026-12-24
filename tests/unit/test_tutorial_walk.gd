extends TestCase
## Step 498: Pell walks smoothly (drawn between physics steps, eased, feet down) and the taught rabbit's bite shows
## when it is coming.

const DT := 1.0 / 60.0


class Flat extends FirstlightDell:
	func _ready() -> void:
		pass
	func ground_y(_x: float, _z: float) -> float:
		return 0.0
	func nav_path(_a: Vector3, _b: Vector3) -> Array[Vector3]:
		var out: Array[Vector3] = [Vector3(0, 0, -5)]
		return out


func _pell() -> Pell:
	var d := Flat.new()
	tree.root.add_child(own(d))
	var p := Pell.new()
	p.dell = d
	d.add_child(p)
	p.set_physics_process(false)
	p.person.set_process(false)
	return p


func test_all_of_pell_is_drawn_between_steps() -> void:
	var p := _pell()
	var frame := DrawnFrame.of(p)
	eq(p.person.get_parent(), frame, "the model")
	eq(frame.find_children("*", "OmniLight3D", false, false).size(), 1, "the lantern")
	eq(frame.find_children("*", "Label3D", false, false).size(), 1, "the name")
	p.send(Vector3(0, 0, -20))
	for i in 90:
		p._physics_process(DT)
		frame._physics_process(DT)
	var steps: Array[float] = []
	var last := DrawnFrame.between(frame._prev, frame._cur, 0.0).origin
	for i in 2:   # three pictures a physics step, as on a 180 Hz screen
		for f in [1.0 / 3.0, 2.0 / 3.0, 1.0]:
			var at := DrawnFrame.between(frame._prev, frame._cur, f).origin
			steps.append(at.distance_to(last))
			last = at
		p._physics_process(DT)
		frame._physics_process(DT)
	for s in steps:
		near(s, Pell.SPEED * DT / 3.0, 0.0005, "even steps on screen")


func test_pell_eases_off_stops_and_arrives() -> void:
	var p := _pell()
	var frame := DrawnFrame.of(p)
	var m: PersonModel = p.person
	m._yaw = PI   # facing the other way from the walk
	m.settle()
	p.send(Vector3(5, 0, -5))
	var speed := 0.0
	var jump := 0.0
	var slid := 0.0
	var backwards := 0.0
	var down := {}
	var prev := p.global_position
	for i in 360:
		p._physics_process(DT)
		frame.global_transform = p.global_transform
		m._pose_body(DT)
		var v := (p.global_position - prev) / DT
		prev = p.global_position
		jump = maxf(jump, absf(v.length() - speed))
		speed = v.length()
		if speed > 1.0 and i > 15:
			backwards = minf(backwards, (Basis(Vector3.UP, m._yaw) * Vector3.FORWARD).dot(v.normalized()))
		for f in 2:
			var foot: Array = m._feet[f]
			var at: Vector3 = p.global_position + (foot[0] as Vector3)
			at.y = 0.0
			if foot[2] >= 1.0 and m._walk_in > 0.0:
				if down.has(f):
					slid += at.distance_to(down[f])
				down[f] = at
			else:
				down.erase(f)
	check(jump <= maxf(Pell.ACCEL, Pell.BRAKE) * DT + 0.001, "no jump in speed (%.2f m/s in a step)" % jump)
	check(p.arrived() and p.global_position.distance_to(Vector3(5, 0, -5)) < 0.01, "arrives (%s)" % p.global_position)
	check(backwards > -0.01, "never walks backwards (%.2f)" % backwards)
	check(slid < 0.3, "planted feet stay planted (%.2f m slid in 6 s)" % slid)


func test_the_taught_bite_shows_itself() -> void:
	var h := TaughtHop.make()
	var action: String = h.profile.string[0]
	check(CreatureModel.contact_time(action, float(h.profile.string_time[0])) >= 0.35, "contact well after the cue starts")
	var cue: Dictionary = EnemyMoves.KEYS[action][0][1]
	check(float(cue.air) >= 0.25 and float(cue.lean) < -0.15, "it rears up and draws back first, out of the crouch")
	eq(EnemyProfiles.of("Gristlehop").string, ["gh_bite", "gh_bite2"], "Saltmere's keep theirs")
	near(CreatureModel.contact_time("gh_bite", 1.0), 0.25, 0.001)
	h.free()


func _parry_lesson() -> Lessons:
	var l := Lessons.new()
	l._player = own(PlayerController.new())
	l.card = LessonCard.new()
	tree.root.add_child(own(l.card))
	own(l)
	l.part = Lessons.Part.TWO
	for i in 2:
		var h := TaughtHop.make()
		tree.root.add_child(own(h))
		l.hops.append(h)
	l._now = "parry"
	return l


func test_no_pounce_while_you_learn_to_parry() -> void:
	var l := _parry_lesson()
	l.hops[0].may_pounce = true
	l._loosen()
	for h in l.hops:
		check(not h.may_pounce, "a red circle can't be guarded")
		h.combo_pounce(Vector3.ZERO, 1.0)
		h.relay_pounce(0.5)
		check(not h._queued.is_valid(), "and the pack's plays don't start one")
		h.ready_special()
		check(not h._special_ready(Vector3(0, 0, 5)), "nor by readying it")


func test_the_parry_lesson_ends() -> void:
	var by_hand := _parry_lesson()
	by_hand._player.parries = 1
	by_hand._fight(DT)
	eq(by_hand.results.get("parry"), true, "by a parry")
	var let_go := _parry_lesson()
	let_go._lesson_t = Lessons.WAIT
	let_go._fight(DT)
	eq(let_go.results.get("parry"), false, "or it lets go")
	var killed := _parry_lesson()
	killed.part = Lessons.Part.ONE
	killed.hops.clear()
	killed._fight(DT)
	eq(killed._now, "", "or the fight is over")
