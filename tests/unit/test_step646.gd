extends TestCase
## Step 646 (playtest 6, item P): the mirror puzzles' dials take only light off their mirrors, from anywhere you can stand;
## the intended answers still light them; straight light glances off and says why.

const SPOT_STEP := 2.0
const AIMS := 90


func _dawn() -> DawnSanctum:
	var d := DawnSanctum.new()
	TestCase.tree.root.add_child(d)
	return d


## Every beam from a grid of spots over the room that lights `dial`; `bad` counts those that skipped a mirror. No walls
## (a superset of what the room allows).
func _sweep(mid: Vector3, half: Vector2, mirrors: Array, dial: SunDial) -> Dictionary:
	var lit := 0
	var bad := 0
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var from := mid + Vector3(x, Tuning.LENS_HEIGHT, z)
			for i in AIMS:
				var res := SunLens.trace(null, from, Vector3(0, 0, -1).rotated(Vector3.UP, TAU * i / AIMS), mirrors, [dial], [])
				if dial in res.hits:
					lit += 1
					for m in mirrors:
						if not (m in res.hits):
							bad += 1
			z += SPOT_STEP
		x += SPOT_STEP
	return {"lit": lit, "bad": bad}


func test_puzzle_one_takes_no_straight_or_shortcut_beam() -> void:
	var d := _dawn()
	eq(d.dial.min_bounces, 2, "off both mirrors")
	var mirrors: Array = [d.posts[0].mirror, d.posts[1].mirror]
	var half := Vector2(d.layout.room_size("C").x, d.layout.room_size("C").y) * 0.5 - Vector2.ONE
	var mid := d.layout.room_center("C")
	for turns in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 3), Vector2i(2, 3)]:   # as found, one set, the other, both
		for i in 2:
			d.posts[i].mirror.rotation.y = deg_to_rad([DawnSanctum.MIRROR_1, DawnSanctum.MIRROR_2][i].start + 45.0 * turns[i])
		var r := _sweep(mid, half, mirrors, d.dial)
		eq(r.bad, 0, "turns %s: no beam lights it without both mirrors (%d do light it)" % [turns, r.lit])
	d.free()


func test_the_sun_eye_still_lights_it_and_only_when_both_are_set() -> void:
	var d := _dawn()
	var good: Array = []
	for a in 8:
		for b in 8:
			d.posts[0].mirror.rotation.y = deg_to_rad(DawnSanctum.MIRROR_1.start + 45.0 * a)
			d.posts[1].mirror.rotation.y = deg_to_rad(DawnSanctum.MIRROR_2.start + 45.0 * b)
			if SunHazard.path_hits(d.eye.beam_path(), d.dial.global_position):
				good.append(Vector2i(a, b))
	eq(good, [Vector2i(2, 3)], "the sun-eye's beam reaches the dial with both mirrors set, and no other way")
	d.free()


func test_the_lens_dial_needs_the_mirror() -> void:
	var d := _dawn()
	eq(d.lens_dial.min_bounces, 1, "off the mirror")
	var half := Vector2(d.layout.room_size("L").x, d.layout.room_size("L").y) * 0.5 - Vector2.ONE
	var found := 0
	for turns in 8:
		d.lens_post.mirror.rotation.y = deg_to_rad(DawnSanctum.LENS_MIRROR.start + 45.0 * turns)
		var r := _sweep(d.lens_origin, half, [d.lens_post.mirror], d.lens_dial)
		eq(r.bad, 0, "turns %d: straight light never lights it" % turns)
		found += r.lit
	check(found > 0, "the mirror can still send light to it")
	d.lens_post.mirror.rotation.y = deg_to_rad(DawnSanctum.LENS_MIRROR.solved)
	check(d.lens_dial in d.fire_lens(DawnSanctum.LENS_AIM).hits, "the answer from the stand spot")
	d.free()


func test_straight_light_glances_off_and_says_why() -> void:
	var d := _dawn()
	var from := d.dial.global_position + Vector3(0, Tuning.LENS_HEIGHT, 5)
	var res := SunLens.trace(null, from, Vector3(0, 0, -1), [], [d.dial], [])
	check(res.hits.is_empty() and res.glances.size() == 1, "it glances")
	eq(SunLens.glance_line(int(res.glances[0].bounces)), "Only reflected light opens this")
	eq(SunLens.progress_of(res.hits), -1.0, "nothing fills")
	var lens := SunLens.new()
	for i in 60:
		lens.apply(res, 1.0 / 30.0)
	check(not d.dial.is_lit, "two seconds of straight light: still cold")
	eq(int(d.dial.glance_seen.get("said", 0)), 1, "the line once, not every step")
	check(SunLens.glance_line(1) != SunLens.glance_line(0), "one mirror of two gets its own words")
	d.free()
