extends TestCase
## Step 618 (docs/PLAN-weapon-impact.md, A2): a swing that hits bites, and the body it hits is knocked back. Drawing only: the
## swing is as long as a miss, the next press is never late, and an enemy's tell goes on underneath.

const DT := 1.0 / 60.0

## Every melee family's own swings (step 627; the pilot's three before that).
static func moves() -> Dictionary:
	var out := {}
	for family: String in BlowFeel.BITE:
		var set_ := MoveSets.of(family)
		var acts := []
		for act: String in set_.combo + [set_.finisher, set_.charge]:
			if act not in acts:
				acts.append(act)
		out[family] = acts
	return out


func _model(id := &"cindrel") -> CreatureModel:
	var f := SliceContent.form(id)
	var m := ModelLibrary.build(f.id, f.color, f.element)
	tree.root.add_child(m)
	m.set_process(false)     # the test turns the crank
	for i in 30:
		m._process(DT)
	return m


## The poses of one swing, a frame each; `hit`: whether it bites at its contact.
func _swing(family: String, act: String, hit: bool) -> Array:
	var m := _model()
	var length: float = MoveSets.TIME[act][0]
	var at := CreatureModel.contact_time(act, length)
	m.trigger(act, length)
	var out := []
	var t := 0.0
	var done := false
	while m._action != "":
		if hit and not done and t >= at:
			m.bite(family, act in [MoveSets.of(family).finisher, MoveSets.of(family).charge])
			done = true
		m._process(DT)
		t += DT
		out.append(m._pose.duplicate())
	m.free()
	return out


func test_a_hit_takes_as_long_as_a_miss_and_looks_different() -> void:
	var all := moves()     # a light weapon hardly holds (step 627), so it may differ less
	for family: String in all:
		for act: String in all[family]:
			var miss := _swing(family, act, false)
			var hit := _swing(family, act, true)
			eq(hit.size(), miss.size(), "%s lasts as long on a hit" % act)
			var most := 0.0
			for i in miss.size():
				for ch: String in miss[i]:
					most = maxf(most, absf(float(miss[i][ch]) - float(hit[i].get(ch, 0.0))))
			check(most > (0.12 if SliceContent.weapon(family).weight() > 0 else 0.08), "%s: a hit and a miss differ by only %.2f rad" % [act, most])
			for i in range(int(miss.size() * 0.93), miss.size()):
				for ch: String in miss[i]:
					near(float(hit[i].get(ch, 0.0)), float(miss[i][ch]), 0.03, "%s is home with the miss (%s)" % [act, ch])


func test_the_moment_drawn_never_runs_backwards() -> void:
	for family: String in BlowFeel.BITE:
		var b: Array = BlowFeel.BITE[family]
		for left: float in [0.12, 0.2, 0.3, 0.5]:
			var last := 0.1
			for i in 200:
				var t := 0.1 + left * i / 199.0
				var q := BlowFeel.moment(t, 0.1, b[0] * BlowFeel.BIG, b[1], 0.1 + left)
				check(q >= last - 0.0001 and q <= t + 0.0001, "%s, %.2f s left: %.3f drawn at %.3f after %.3f" % [family, left, q, t, last])
				last = q
			near(last, 0.1 + left, 0.001, "and it is on time at the end")


func test_the_next_press_clears_it() -> void:
	var m := _model()
	m.trigger("wh_over", 0.65)
	for i in 19:
		m._process(DT)
	m.bite("Warhammer", false)
	m._process(DT)
	m.trigger("wh_side", 0.65)
	check(m._bite.is_empty(), "the next swing starts clean")
	m._process(DT)
	near(m._action_t, DT, 0.0001, "and on time")
	m.trigger("lb_cut", 0.3)
	m.bite("Wand", false)
	check(m._bite.is_empty(), "a wand's bolts and a gun's rounds don't bite")
	m.free()


func test_the_body_springs_back_to_where_it_was() -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	holder.rotation.y = 1.1
	holder.scale = Vector3.ONE * 1.7
	var m := ModelLibrary.build(&"gristlehop", Color.GRAY, Enums.Element.NEUTRAL)
	holder.add_child(m)
	m.set_process(false)
	for i in 30:
		m._process(DT)
	var rest := m.position
	var at := m.global_position
	m.trigger("gh_bite", 0.5)     # a flinch can't cut into its bite, a knock can
	m.recoil(Vector3(1, 0, 0), 0.18)
	var far := 0.0
	for i in 40:
		m._process(DT)
		var d := m.global_position - at
		far = maxf(far, d.x)
		check(absf(d.z) < 0.001, "straight away from the blow, whichever way it faces")
		if i == 10:
			eq(m._action, "gh_bite", "its own move goes on")
			near(m._action_t, 11 * DT, 0.001, "on its own clock")
	near(far, 0.18, 0.02, "in world metres, on a body of any size")
	near(m.position.x, rest.x, 0.0001, "and home again")
	near(m.position.z, rest.z, 0.0001, "and home again")
	holder.free()


func test_how_far_a_body_goes() -> void:
	check(BlowFeel.recoil(0, false, false, false, false) < BlowFeel.recoil(1, false, false, false, false)
		and BlowFeel.recoil(1, false, false, false, false) < BlowFeel.recoil(2, false, false, false, false), "heavier hits knock further")
	check(BlowFeel.recoil(2, true, true, false, false) <= 0.03, "a boss hardly moves")
	check(BlowFeel.recoil(2, false, false, true, false) <= 0.15, "an enemy about to strike moves less")
	eq([SliceContent.weapon("Longblade").weight(), SliceContent.weapon("Spear").weight(), SliceContent.weapon("Warhammer").weight()], [1, 1, 2], "the pilot's weights")


func test_the_star_has_thin_points_and_no_square_edge() -> void:
	near(ImpactFx.star_alpha(Vector2.ZERO), 1.0, 0.001, "solid in the middle")
	check(ImpactFx.star_alpha(Vector2(0.5, 0.5)) > 0.5, "a point along the diagonal")
	near(ImpactFx.star_alpha(Vector2(0.5, 0.0)), 0.0, 0.001, "hollow between the points")
	near(ImpactFx.star_alpha(Vector2(0.99, 0.99)), 0.0, 0.001, "gone before the corner of its quad")
