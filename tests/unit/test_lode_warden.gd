extends TestCase
## Step 435 (GDD 20): the Lode Warden's fight and its hall: posts that catch the Rush, lamps that break free, the Pull, the Burrow, lights out.

const DT := 1.0 / 60.0


var _stage: Node3D


## What a test builds, and everything the fight leaves lying about, hangs on one node.
func _root() -> Node:
	if not is_instance_valid(_stage):
		_stage = Node3D.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	return _stage


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _hall() -> LodeHall:
	var h := LodeHall.new()
	h.light = DeepLight.new()
	h.add_child(h.light)
	_root().add_child(h)
	h.room.quiet = true      # its own hazards: test_step667.gd
	return h


func _boss(pc: Node3D, h: LodeHall, at := Vector3.ZERO, mode := Enums.Mode.NORMAL) -> LodeWarden:
	var e := SliceContent.make_enemy("Lode Warden") as LodeWarden
	e.setup("Lode Warden", 40, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.set_hall(h)
	e.target = pc
	e._last_at = at
	return e


## One move from its start until the brain is idle again. `each` is called every tick.
func _play(e: LodeWarden, which: String, each := Callable(), most := 1500) -> void:
	e.use(which)
	for i in most:
		if e.stage == LodeWarden.Stage.IDLE:
			return
		if each.is_valid():
			each.call()
		e._attack_timer = 99.0
		e._physics_process(DT)
	check(false, "%s never ended" % which)


func _end() -> void:
	_stage.free()


func _blow(damage: float) -> Dictionary:
	return {"damage": damage, "crit": false, "blocked": false}


func test_it_is_a_boss_in_every_list() -> void:
	eq(SliceContent.enemy_data("Lode Warden").boss, "boss")
	eq(ModelLibrary.id_for("Lode Warden"), &"lode_warden")
	eq(BossUniques.of_boss(&"lode_warden").size(), 2)
	check(BlightSeeds.POOLS.has(&"lode_warden") and HardMove.DATA.has("Lode Warden"), "seeds, a Hard move")
	for k in ["lw_ready", "lw_scent", "lw_rush", "lw_stuck", "lw_wrench", "lw_skid", "lw_cock", "lw_rake", "lw_raise", "lw_slam", "lw_hands", "lw_pull",
			"lw_brace", "lw_throw", "lw_spent", "lw_dive", "lw_erupt", "lw_half", "lw_topple", "lw_up", "lw_roar"]:
		check(EnemyMoves.KEYS.has(k), k)


func test_a_post_in_the_lane_catches_the_rush_and_goes_dark() -> void:
	var h := _hall()
	var pc := _player(Vector3(-9.0, 0, -7.0))      # beyond the north-west post
	var e := _boss(pc, h, Vector3(3.0, 0, 2.5))
	eq(h.lit_posts(), 4)
	var open := [0.0]
	_play(e, "rush", func():
		if e.is_open():
			open[0] += DT)
	eq(e.caught, 1, "the post caught it")
	check(open[0] > 3.8, "open for %.1f s" % open[0])
	eq(h.posts[0].state, LodeHall.Post.DARK)
	eq(h.lit_posts(), 3)
	check(e.global_position.distance_to(h.post_at(0)) > 5.0, "it backs off after (%.1f m)" % e.global_position.distance_to(h.post_at(0)))
	# Dark, it still catches; the second blow brings it down.
	_play(e, "rush")
	eq(e.caught, 2)
	eq(h.posts[0].state, LodeHall.Post.FELLED)
	_play(e, "rush")
	eq(e.caught, 2, "a felled post catches nothing")
	eq(e.skids, 1)
	_end()


func test_the_rush_hits_you_in_its_lane_and_not_beside_it() -> void:
	var h := _hall()
	var pc := _player(Vector3(0, 0, 6.0))
	var e := _boss(pc, h, Vector3(0, 0, -6.0))
	_play(e, "rush")
	check(pc.hp < pc.max_hp, "it runs through you")
	pc.hp = pc.max_hp
	e.global_position = Vector3(0, 0, -6.0)
	var aimed := [false]
	_play(e, "rush", func():
		if not aimed[0]:
			aimed[0] = true
			pc.global_position = Vector3(5.0, 0, 4.0))
	eq(pc.hp, pc.max_hp, "step out of the lane and it misses")
	_end()


func test_the_pull_drags_you_and_lets_go_with_every_lamp_you_break() -> void:
	var h := _hall()
	var pc := _player(Vector3(0, 0, 9.0))
	var e := _boss(pc, h)
	var full := e.pull_speed()
	check(full < PlayerController.BASE_MOVE_SPEED - 1.5, "you can walk out of it")
	e._advance_phase()
	_play(e, "pull", func(): pc.global_position = Vector3(0, 0, 9.0))
	check(e.armoured and not h.iron_home, "it wears the iron")
	near(e.modify_incoming(100.0, {}), 100.0 * Tuning.LW_IRON_TAKEN, 0.1)
	check(not e.use("pull"), "no second Pull while it does")
	_play(e, "throw")
	check(not e.armoured and h.iron_home, "and throws it back at the walls")
	e.lamps = 0
	check(e.pull_speed() < full - 1.0, "weaker without its lamps")
	_end()


func test_lamps_break_only_in_openings_and_burn_where_they_roll() -> void:
	var h := _hall()
	var pc := _player(Vector3(0, 0, 5.0))
	var e := _boss(pc, h)
	e.receive(_blow(e.lamp_max * 1.2), pc)
	eq(e.lamps, 5, "not while it is shut")
	e._enter(LodeWarden.Stage.TOPPLED, 5.0)
	e.receive(_blow(e.lamp_max * 1.2), pc)
	eq(e.lamps, 4)
	eq(h.free_lamps.size(), 1)
	var at: Vector3 = h.free_lamps[0].to
	check(absf(at.x) <= h.half.x and absf(at.z) <= h.half.y, "it stays in the hall")
	check(not e.model.find_children("*sac1*", "", true, false).any(func(n): return n.visible), "gone from its back")
	_end()


func test_lights_out_and_the_burrow() -> void:
	var h := _hall()
	var pc := _player(Vector3(0, 0, 8.0))
	var e := _boss(pc, h)
	e.phase = 2
	e._advance_phase()
	eq(h.lit_posts(), 0, "every post is drunk")
	eq(h.standing(), 4, "but they still stand")
	var was := {"under": false, "hit": false}
	_play(e, "burrow", func():
		if e.under:
			was.under = true
			check(not e.is_in_group("enemies") and e.hit_radius() < 0.0, "out of reach below")
			var hp := e.hp
			e.receive(_blow(500.0), pc)
			was.hit = was.hit or e.hp < hp)
	check(was.under and not was.hit, "nothing reaches it down there")
	check(pc.hp < pc.max_hp, "standing still, you are what it comes up through")
	check(e.is_in_group("enemies") and not e.under and e.hit_radius() > 0.0, "and it is back")
	# Kept clear of, it is stuck half out.
	var open := [0.0]
	_play(e, "burrow", func():
		var m := e._cur as LodeMoves.Burrow
		if m != null and m.step == LodeMoves.Burrow.Step.RISE:
			pc.global_position = e.global_position + Vector3(0, 0, 9.0 if e.global_position.z < 0.0 else -9.0)
		if e.is_open():
			open[0] += DT)
	check(open[0] > 3.0, "half out for %.1f s" % open[0])
	_end()


func test_phases_hold_and_the_fight_ends_with_the_lamps_lit() -> void:
	var h := _hall()
	var pc := _player(Vector3(0, 0, 5.0))
	var e := _boss(pc, h)
	e.receive(_blow(e.max_hp * 0.9), pc)
	check(e.hp > e.max_hp * 0.65, "one blow can't skip a phase")
	e.phase = 3
	e.pressure.phase_moves = 9
	h.drink(e)
	e.armoured = true
	e.hp = 1.0
	e._on_died()
	check(not h.drunk and h.iron_home and h.free_lamps.size() == 5, "every lamp comes loose")
	_end()


func test_a_retry_puts_the_hall_back() -> void:
	var h := _hall()
	h.slam_post(0, Vector3.RIGHT)
	h.slam_post(0, Vector3.RIGHT)
	h.slam_post(1, Vector3.RIGHT)
	h.free_lamp(Vector3(0, 4, 0), Vector3(3, 0, 3))
	h.fly_iron(0, Vector3.ZERO, 0.1)
	h.cave_in([Vector3.ZERO, Vector3(3, 0, 0)])
	h.reset()
	eq([h.lit_posts(), h.free_lamps.size(), h.falls.size(), h.iron_home], [4, 0, 0, true])
	_end()


## The Deep's own map of it: the road's end, the hall's walls, the doorway.
func test_the_gate_map_fits_its_hall() -> void:
	var seg := DeepSegment.new()
	seg.prepare(DeepMap.gate())
	check(seg.hazards.all(func(h): return h.at.distance_to(seg.place(seg.map.hall)) > 25.0), "none of the cave's hazards in the hall")
	var mid := seg.place(seg.map.hall)
	var half := LodeHall.new()
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := mid + Vector3(half.half.x * x, 0, half.half.y * z)
			check(seg.layout.is_floor(seg.layout.cell_of(at).x, seg.layout.cell_of(at).y), "the corner %s is floor" % at)
	for p: Vector3 in LodeHall.POSTS:
		check(seg.rock.edge_distance(mid.x + p.x, mid.z + p.z) < -1.5, "a post stands clear of the rock")
	for i in seg.road.point_count:
		var at := seg.road.get_point_position(i)
		check(seg.rock.edge_distance(at.x, at.z) < -1.2, "the beetle fits at point %d" % i)
	half.free()
	seg.free()
