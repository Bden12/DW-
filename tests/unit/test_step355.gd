extends TestCase
## Step 355 (playtest 4, S1): the sun-dial looks like a sundial and shows its progress and its lock. The shadow line turns
## from its rest mark to the target mark while the beam rests on it; locking lights the plate, the target mark and a glow;
## unlit it stays plain stone (no glow, nothing red).


func _dial() -> SunDial:
	var d := SunDial.new()
	TestCase.tree.root.add_child(d)
	return d


func test_shadow_turns_to_the_target_mark() -> void:
	var d := _dial()
	near(d._shadow.rotation.y, -SunDial.REST_ANGLE, 0.001, "the shadow starts on its rest mark")
	d.sun_hit(Tuning.LENS_DIAL_TIME * 0.5)
	near(d.progress(), 0.5, 0.001, "half the dial time: half way")
	near(d._shadow.rotation.y, -lerpf(SunDial.REST_ANGLE, SunDial.TARGET_ANGLE, 0.5), 0.001, "and the shadow half way round")
	d.sun_hit(Tuning.LENS_DIAL_TIME)
	check(d.is_lit, "locked")
	near(d._shadow.rotation.y, -SunDial.TARGET_ANGLE, 0.001, "the shadow rests on the target mark")
	d.free()


func test_lock_glows_blue_white_and_unlit_is_plain() -> void:
	var d := _dial()
	check(not d._plate_mat.emission_enabled and not d._target_mat.emission_enabled, "unlit: no glow")
	eq(d._glow.light_energy, 0.0, "unlit: no light")
	check(d._target_mat.albedo_color.r <= d._target_mat.albedo_color.b, "the unlit target mark is not red")
	d.light()
	check(d._plate_mat.emission_enabled and d._target_mat.emission_enabled, "locked: plate and mark glow")
	check(d._target_mat.emission.b >= d._target_mat.emission.r, "the glow is blue-white")
	check(d._glow.light_energy > 0.0, "locked: the dial lights its spot")
	d.free()


func test_bigger_dial_is_built_to_its_plate() -> void:
	var small := _dial()
	var big := SunDial.new()
	big.plate_radius = 1.2
	TestCase.tree.root.add_child(big)
	check(big._plate_y > small._plate_y, "the bigger dial stands taller in proportion")
	small.free()
	big.free()
