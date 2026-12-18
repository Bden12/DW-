extends TestCase
## Step 58 (GDD 21 §5, V1/V2): reward effects, the camera push-in and its framing rule, loot
## rarity styles, the chest burst, the evolution sequence timing.


func test_push_envelope() -> void:
	eq(CameraRig.push_envelope(-1.0), 0.0, "no push when idle")
	eq(CameraRig.push_envelope(0.0), 0.0, "starts at rest")
	eq(CameraRig.push_envelope(CameraRig.PUSH_IN + 0.1), 1.0, "holds")
	var end := CameraRig.PUSH_IN + CameraRig.PUSH_HOLD + CameraRig.PUSH_OUT
	check(CameraRig.push_envelope(end) <= 0.001, "and eases back out")


func test_push_respects_distance_option() -> void:
	for want in [11.0, 14.0, 17.0]:
		var d := CameraRig.pushed_distance(want, 1.0, false)
		check(d < want, "%s pushes in" % want)
		check(d >= want * CameraRig.PUSH_FLOOR - 0.001, "%s never past the floor" % want)
	eq(CameraRig.pushed_distance(17.0, 1.0, false), 17.0 - CameraRig.PUSH_METRES, "Far pushes by a fixed amount")
	eq(CameraRig.pushed_distance(11.0, 1.0, false), 11.0 * CameraRig.PUSH_FLOOR, "Near is held at the floor")


func test_push_never_breaks_room_framing() -> void:
	var rig := CameraRig.new()
	rig.distance = 14.0
	rig.frame_room(Vector3.ZERO, Vector2(30, 24))
	var want := rig.frame_distance
	eq(want, maxf(14.0, 30.0 * Tuning.CAMERA_ROOM_FRAME), "framing is max(distance, room x CAMERA_ROOM_FRAME)")
	eq(CameraRig.pushed_distance(want, 1.0, true), want, "a framed room is not pushed in on")
	rig.free()


func test_push_off_with_shake_off() -> void:
	var keep := CameraRig.shake_scale
	CameraRig.shake_scale = 0.0
	var rig := CameraRig.new()
	rig.push_in()
	eq(rig._push_age, -1.0, "Screen shake off means no camera motion")
	CameraRig.shake_scale = 1.0
	rig.push_in()
	eq(rig._push_age, 0.0, "otherwise it starts")
	CameraRig.shake_scale = keep
	rig.free()


func test_rarity_styles_climb() -> void:
	for r in range(1, 5):
		var a := RewardFx.style(r - 1)
		var b := RewardFx.style(r)
		check(b.beam_h > a.beam_h, "beam %d taller" % r)
		check(b.pips == a.pips + 1, "one more pip at %d" % r)
		check(b.burst > a.burst, "bigger burst at %d" % r)
	eq(RewardFx.style(0).pips, 1, "common has one pip")
	eq(RewardFx.style(4).pips, 5, "legendary has five")
	eq(RewardFx.style(99).pips, 5, "out of range clamps")


func test_loot_rarity() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.EPIC)
	eq(RewardFx.loot_rarity({"type": "gear", "item": g}), int(Enums.Rarity.EPIC), "gear uses its rarity")
	eq(RewardFx.loot_rarity({"type": "disk"}), 0, "a disk is common")
	eq(RewardFx.loot_rarity({"type": "chip"}), 1, "a chip a step up")


func test_pip_row_counts() -> void:
	for r in 5:
		var row := RewardFx.pip_row(r, Color.WHITE)
		eq(row.get_child_count(), RewardFx.style(r).pips, "pips for rarity %d" % r)
		row.free()


func test_pickup_beam_scales_with_rarity() -> void:
	var rng := RandomNumberGenerator.new()
	var heights := []
	for r in [Enums.Rarity.COMMON, Enums.Rarity.LEGENDARY]:
		var g := GearItem.of_weapon(SliceContent.weapon("Longblade"), r)
		var loot := {"type": "gear", "item": g, "name": g.full_name(), "color": LootFactory.RARITY_COLORS[r]}
		var p := Pickup.spawn(tree.root, Vector3.ZERO, Pickup.Kind.ITEM, 1, loot, Callable(), rng)
		heights.append(p._beam.mesh.height)
		p.free()
	check(heights[1] > heights[0], "a legendary beam stands taller than a common one")


func test_chest_kick_and_burst() -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var c := Chest.new()
	holder.add_child(c)
	c.burst(3, LootFactory.RARITY_COLORS[3])
	check(c.get_child_count() > 0, "the burst adds pips to the chest")
	var parts := 0
	for n in holder.get_children():
		if n is GPUParticles3D:
			parts += 1
	eq(parts, 1, "and one particle burst in its place")
	holder.free()


func test_effects_free_themselves() -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	RewardFx.level_up(holder, Vector3.ZERO)
	check(holder.get_child_count() >= 4, "column, two rings and sparks")
	holder.free()


func test_evolution_sequence_beats() -> void:
	eq(EvolutionSequence.flash_at(0.0), 0.0, "no flash at the start")
	eq(EvolutionSequence.flash_at(EvolutionSequence.SWAP), 1.0, "full flash at the swap")
	eq(EvolutionSequence.flash_at(EvolutionSequence.DURATION), 0.0, "none at the end")
	eq(EvolutionSequence.name_at(0.2, "A", "B"), "A", "the old name first")
	eq(EvolutionSequence.name_at(1.5, "A", "B"), "B", "then the new one")
	check(EvolutionSequence.DURATION <= 2.5, "short")
