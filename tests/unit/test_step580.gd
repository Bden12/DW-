extends TestCase
## Step 580: a waiting job of each kind's own (GDD 17 H, KindJob). Every kind's job runs, can be spoiled and gives way to its turn.

const FAR := Vector3(-1900, 0, -1500)
const DT := 1.0 / 60.0


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _clear() -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is FieldEffect or n is ZoneFence or n is JobProp or n is JobGround or n is Pickup:
			n.free()
	GroupTactics.clear_bookings()
	GroupTactics.clear_packs()


func _player(at: Vector3 = FAR) -> PlayerController:
	_clear()
	ZoneFence.floor_probe = func(_a: Vector3, _b: Vector3) -> bool: return true
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, pc: PlayerController) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	e.ground_probe = func(_p): return true
	e.wall_probe = func(_a, _d, _l): return {}
	_root().add_child(e)
	e.global_position = at
	e.target = pc
	e.aggro_range = 0.0
	e._bolt_cd = 9.0
	e._special_cd = 9.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is Enemy:
				EnemyProfiles.drop_token(n)
			n.free()
	_clear()
	ZoneFence.floor_probe = Callable()


func _hit(e: Enemy, from: Node3D) -> void:
	e.receive({"damage": 1, "crit": false, "blocked": false}, from)


## Its job, begun now. Null (and a failed check) if it can't.
func _begin(e: Enemy) -> KindJob:
	var j := KindJob.make(e)
	var began: bool = j != null and j.ready_to() and e.take_job(j)
	check(began, "%s starts its job" % e.kind)
	return j if began else null


## Runs its job for `secs`; the bodies don't move in a unit test, so `after` may place them.
func _run(e: Enemy, secs: float, after: Callable = Callable()) -> void:
	for i in int(secs / DT):
		if e.job == null:
			return
		var to: Vector3 = e.target.global_position - e.global_position
		to.y = 0.0
		if not e.job.step(to, to.length(), DT):
			e.end_job()
		if after.is_valid():
			after.call()


func _looks(node: String) -> Array:
	return _root().get_children().filter(func(n): return n is JobGround and n.look == node and not n.fading())


func _props() -> Array:
	return _root().get_children().filter(func(n): return n is JobProp and n.live)


func test_every_kind_that_waits_has_one() -> void:
	for kind in SliceContent.ENEMIES:
		var p := EnemyProfiles.of(kind)
		if p.get("commander", false) or p.has("duty") or p.get("special", "") == "boss" or kind == "Brood Frog":
			check(not KindJob.JOBS.has(kind), "%s has its own work already" % kind)
		elif EnemyProfiles.DATA.has(kind):
			check(KindJob.JOBS.has(kind), "%s has a job" % kind)
	eq(KindJob.JOBS.size(), 31)
	var used := {}
	for kind in KindJob.JOBS:
		var d: Dictionary = KindJob.JOBS[kind]
		check(KindJob.WHERE.has(d.job), kind)
		used[d.job] = true
		var base := EnemyProfiles.base_of(kind)
		if base != "":
			eq(d.job, KindJob.JOBS[base].job, "%s keeps its parent's job" % kind)
	eq(used.size(), KindJob.WHERE.size(), "no job without a kind")


func test_the_book_and_the_card_tell_you() -> void:
	for kind in KindJob.JOBS:
		check(CompendiumText.WAITING_TEXT.has(kind), "the Compendium says what the %s does while it waits" % kind)
	eq(CompendiumText.WAITING_TEXT.size(), KindJob.JOBS.size())
	check(LaterCards.TEXT.has("caught") and LaterCards.TEXT.caught.length() <= 75, "one short card")


func test_poses_are_no_attacks() -> void:
	for f in ["face_jobs", "pack_jobs", "ground_jobs"]:
		var text := FileAccess.get_file_as_string("res://scripts/enemies/jobs/%s.gd" % f)
		var re := RegEx.create_from_string("animate\\(\"(jb_[a-z_]+)\"")
		for m in re.search_all(text):
			check(EnemyMoves.KEYS.has(m.get_string(1)), m.get_string(1))
		re = RegEx.create_from_string("(?:say\\(|Sfx\\.play\\(|sound = )\"([a-z_]+)\"")
		for m in re.search_all(text):
			check(SfxSynth.SOUNDS.has(m.get_string(1)), "sound " + m.get_string(1))
	for kind in EnemyMoves.BASIC:
		for m in EnemyMoves.BASIC[kind].values():
			check(not String(m).begins_with("jb_"), "%s attacks with its own moves" % kind)


func test_caught_out_opens_it_without_a_stun_guard() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", FAR + Vector3(0, 0, 2.4), pc)
	_begin(e)
	_run(e, 0.3)
	_hit(e, pc)
	eq(e._state, Enemy.State.DAZED, "hit at its job: caught out")
	check(e.job == null and e.statuses.has(Enums.Status.EXPOSED), "e.job == null and e.statuses.has(Enums.Status.EXPOSED)")
	check(e.can_be_stunned(), "the next real stun still lands")
	check(e._job_cd > GroupTactics.now() + 5.0, "not straight back to it")
	_free([e, pc])


func test_dare_bites_only_who_ignores_it() -> void:
	for turned in [false, true]:
		var pc := _player()
		var e := _enemy("Gristlehop", FAR + Vector3(0, 0, 2.4), pc)
		e.global_position.z = FAR.z + e._reach() + 0.8
		pc.rotation.y = PI if not turned else 0.0   # it faces -Z: turned round, it looks at the enemy
		var before: int = GroupTactics.job_count.hurt
		_begin(e)
		_run(e, 2.5)
		eq(GroupTactics.job_count.hurt - before, 1 if turned else 0, "back turned: a nip. Faced: none" )
		check(e.job == null, "e.job == null")
		_free([e, pc])


func test_its_turn_ends_the_job_but_not_a_short_pose() -> void:
	var pc := _player()
	var e := _enemy("Brinecrab Sentinel", FAR + Vector3(0, 0, 3.0), pc)
	var others := [_enemy("Mirebulb", FAR + Vector3(0, 0, 9.0), pc), _enemy("Mirebulb", FAR + Vector3(3, 0, 9.0), pc)]   # alone it has no job
	_begin(e)
	e._since = DT
	check(not e._job_step(pc.global_position - e.global_position, 3.0), "a free slot: it attacks")
	check(e.job == null and EnemyProfiles.has_token(pc, e, "melee"), "e.job == null and EnemyProfiles.has_token(pc, e, 'melee')")
	var g := _enemy("Stormwing", FAR + Vector3(0, 0, 6.0), pc)
	_begin(g)
	g._bolt_cd = 0.0
	g._since = DT
	check(g._job_step(pc.global_position - g.global_position, 6.0), "a second's pose is finished first")
	_free([e, g, pc] + others)


func test_brace_stops_your_shots_and_opens_from_behind() -> void:
	var pc := _player()
	var e := _enemy("Rustcarapace", FAR + Vector3(0, 0, 5.0), pc)
	var f := _enemy("Mirebulb", FAR + Vector3(0, 0, 9.0), pc)
	_begin(e)
	_run(e, 1.0)
	var up := Vector3(0, 1, 0)
	check(KindJob.cover_on_path(FAR + up + Vector3(0, 0, 3.0), FAR + up + Vector3(0, 0, 4.8)), "from the front: stopped")
	check(not KindJob.cover_on_path(FAR + up + Vector3(3, 0, 3.0), FAR + up + Vector3(3, 0, 4.8)), "past it: not")
	check(not KindJob.cover_on_path(FAR + up + Vector3(0, 0, 8.0), FAR + up + Vector3(0, 0, 5.2)), "from behind: not")
	_hit(e, pc)
	check(e.job != null, "a blow on the shell doesn't spoil it")
	pc.global_position = FAR + Vector3(0, 0, 7.0)
	_hit(e, pc)
	eq(e._state, Enemy.State.DAZED, "from behind it does")
	check(not KindJob.cover_on_path(FAR + up + Vector3(0, 0, 3.0), FAR + up + Vector3(0, 0, 4.8)), "and the cover is gone")
	_free([e, f, pc])


func test_the_planted_shield_leaves_it_open() -> void:
	var pc := _player()
	var e := _enemy("Bulwark", FAR + Vector3(0, 0, 6.0), pc)
	var f := _enemy("Sentry", FAR + Vector3(0, 0, 10.0), pc)
	_begin(e)
	_run(e, 1.5)
	eq(_props().size(), 1, "the slab stands")
	check(e.is_open() and not e.claw_guards(pc.global_position), "and the Bulwark is open")
	var up := Vector3(0, 1, 0)
	for i in 3:
		check(KindJob.cover_on_path(FAR + up, FAR + up + Vector3(0, 0, 6.0)), "it stops shot %d" % (i + 1))
	eq(e._state, Enemy.State.DAZED, "three knock it over")
	check(e.model == null or e.model.arms[0].visible, "it has its arm back")
	_free([e, f, pc])


func test_gust_pushes_and_a_guard_throws_it_back() -> void:
	for guard in [false, true]:
		var pc := _player()
		pc.guarding = guard
		var e := _enemy("Stormwing", FAR + Vector3(0, 0, 6.0), pc)
		_begin(e)
		check(not GroupTactics.booked_by(pc, e).is_empty(), "the push is booked like a blow")
		check(_root().get_children().any(func(n): return n is AttackTelegraph and not GroupTactics._is_red(n)), "its lane is not red")
		_run(e, 1.3)
		check((pc._shove.length() > 1.0) != guard, "pushed, unless you guard")
		check((e._state == Enemy.State.DAZED) == guard, "guarded: it is caught out")
		_free([e, pc])


func test_no_push_off_an_edge_or_into_red() -> void:
	var pc := _player()
	var e := _enemy("Stormwing", FAR + Vector3(0, 0, 6.0), pc)
	var dir := Vector3(0, 0, -1)
	near(KindJob.push_room(e, pc, dir, 2.5), 2.5)
	e.ground_probe = func(p): return p.z > FAR.z - 2.0
	check(KindJob.push_room(e, pc, dir, 2.5) <= 1.21, "it stops short of the edge")
	e.ground_probe = func(_p): return true
	AttackTelegraph.circle(_root(), FAR + Vector3(0, 0, -2.5), 1.0, 2.0)
	check(KindJob.push_room(e, pc, dir, 2.5) < 1.2, "and of a red circle")
	_free([e, pc])


func test_the_aurorawing_leaves_a_slipstream() -> void:
	var pc := _player()
	var e := _enemy("Aurorawing", FAR + Vector3(0, 0, 6.0), pc)
	_begin(e)
	_run(e, 1.3)
	var s: Array = _looks("stream")
	eq(s.size(), 1)
	pc.velocity = Vector3(0, 0, -4)
	s[0].advance(DT, [pc], [])
	near(pc.terrain_mult, 1.3, 0.001, "with it: faster, you too")
	pc._terrain_t = 0.0
	pc.velocity = Vector3(0, 0, 4)
	s[0].advance(DT, [pc], [])
	near(pc.terrain_mult, 0.75, 0.001, "against it: slower")
	_free([e, pc])


func test_press_leans_and_slips() -> void:
	var pc := _player()
	var e := _enemy("Brinecrab Sentinel", FAR + Vector3(0, 0, 1.6), pc)
	_begin(e)
	_run(e, 1.2)
	check(pc._shove.length() > 0.5 and pc._shove.z < 0.0, "it leans you back")
	pc.guarding = true
	_run(e, 0.7)
	eq(e._state, Enemy.State.DAZED, "hold against it and it slips")
	_free([e, pc])


func test_ground_slows_pricks_and_springs() -> void:
	var pc := _player()
	var mud := JobGround.put(_root(), FAR, "mud", 1.0, 4.0)
	mud.advance(DT, [pc], [])
	near(pc.terrain_mult, 0.75)
	var hp := pc.hp
	eq(mud.pricks, 0)
	mud.free()
	var thorns := JobGround.put(_root(), FAR, "thorns", 1.0, 4.0)
	for i in 30:
		thorns.advance(DT, [pc], [])
	eq(thorns.pricks, 1, "one prick a second")
	check(pc.hp < hp and pc.hp > hp * 0.9, "a small one")
	pc.global_position.y += 1.0
	pc._terrain_t = 0.0
	pc.terrain_mult = 1.0
	thorns.advance(1.5, [pc], [])
	eq(thorns.pricks, 1, "jump it")
	thorns.free()
	near(JobGround.spring(FAR), 1.0)
	var cloud := JobGround.put(_root(), FAR, "cloud", 1.0, 4.0)
	near(JobGround.spring(FAR) * JobGround.spring(FAR), 1.5, 0.001, "half as high again")
	cloud.free()
	near(JobGround.spring(FAR), 1.0)
	_free([pc])


func test_water_and_sap() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", FAR + Vector3(0, 0, 5.0), pc)
	var water := JobGround.put(_root(), e.global_position, "water", 2.0, 8.0)
	e.apply_status(Enums.Status.BURN, 5.0)
	water.advance(DT, [], [e])
	check(not e.statuses.has(Enums.Status.BURN), "water puts Burn out")
	e.apply_status(Enums.Status.SHOCK)
	eq(e.statuses.stacks(Enums.Status.SHOCK), 2, "and carries Shock: one more")
	water.free()
	var sap := JobGround.put(_root(), e.global_position, "sap", 2.0, 8.0)
	var pace := e._speed()
	sap.advance(DT, [], [e])
	near(e._speed() / pace, 0.7, 0.01, "sap slows its own side")
	e.apply_status(Enums.Status.BURN, 5.0)
	sap.advance(DT, [], [e])
	check(sap.fading() and e._state == Enemy.State.DAZED, "fire sets it off")
	_free([e, pc])


func test_laid_ground_leaves_a_way_out() -> void:
	var pc := _player()
	var st := {"who": {}}
	for i in 8:
		JobGround.put(_root(), FAR + GroupTactics.toward(TAU * i / 8.0) * 2.4, "thorns", 1.4, 6.0)
	check(not GroupTactics.leaves_way_out(GroupTactics.obstacles(pc)), "not GroupTactics.leaves_way_out(GroupTactics.obstacles(pc))")
	GroupTactics._mind_way_out(st, pc)
	check(GroupTactics.leaves_way_out(GroupTactics.obstacles(pc)), "the oldest go until a quarter is free")
	check(not _looks("thorns").is_empty(), "and no more than that")
	_free([pc])


func test_the_bud() -> void:
	for pop in [true, false]:
		var pc := _player()
		var e := _enemy("Mirebulb", FAR + Vector3(0, 0, 9.0), pc)
		var f := _enemy("Gristlehop", FAR + Vector3(0, 0, 5.0), pc)
		_begin(e)
		_run(e, 1.0)
		eq(_props().size(), 1, "a bud by its friend")
		var bud: JobProp = _props()[0]
		if pop:
			bud.strike()
			eq(f._state, Enemy.State.DAZED, "popped: the friend is caught out")
		else:
			for i in 320:
				if is_instance_valid(bud):
					bud.advance(DT)
			check(f.petals, "ripe: petals")
			var hp := f.hp
			_hit(f, pc)
			check(f.hp == hp and not f.petals, "they soak up one blow")
			_hit(f, pc)
			check(f.hp < hp, "and only one")
		_free([e, f, pc])


func test_the_ember() -> void:
	for spoil in [false, true]:
		var pc := _player()
		var e := _enemy("Hexlantern", FAR + Vector3(0, 0, 7.0), pc)
		var f := _enemy("Rustcarapace", FAR + Vector3(3, 0, 5.0), pc)
		f.hp = f.max_hp * 0.5
		check(not KindJob.make(e).ready_to(), "nobody fell")
		KindJob.fallen.append({"at": FAR + Vector3(0, 0, 5.0), "t": GroupTactics.now()})
		_begin(e)
		if spoil:
			pc.global_position = FAR + Vector3(0, 0, 5.0)
		_run(e, 3.2)
		near(f.shield, 0.0 if spoil else f.max_hp * 0.1, 0.01, "a ward of a tenth, unless you stand on the spot")
		check((e._state == Enemy.State.DAZED) == spoil, "(e._state == Enemy.State.DAZED) == spoil")
		_free([e, f, pc])


func test_mouthful() -> void:
	for kind in ["Gloomtoad", "Voltoad", "Comet Toad"]:
		for hit in [false, true]:
			var pc := _player()
			var e := _enemy(kind, FAR + Vector3(0, 0, 5.0), pc)
			var f := _enemy("Gristlehop", FAR + Vector3(2, 0, 6.0), pc)
			f._token("melee")
			EnemyProfiles.drop_token(f)
			_begin(e)
			_run(e, 0.8)
			check(f.hit_radius() < 0.0 and not f.drawn().visible, "%s has it in its mouth" % kind)
			if hit:
				_hit(e, pc)
				check(e._state == Enemy.State.DAZED and f._state == Enemy.State.DAZED, "%s: both are caught out" % kind)
				check(f.hit_radius() > 0.0 and f.drawn().visible, "and the friend is back")
			else:
				_run(e, 1.2)
				eq(f._state, Enemy.State.TRAVEL, "%s spat it out" % kind)
				check(f._travel.dir.z < -0.7, "over your head")
				var red: bool = _root().get_children().any(func(n): return GroupTactics._is_red(n))
				eq(red, kind != "Gloomtoad", "%s: red only where it hurts" % kind)
				f.global_position = FAR + Vector3(0, 0, -3.0)
				f._travel.left = 0.0
				f._travel_step(DT)
				check(f.hit_radius() > 0.0 and f._state == Enemy.State.RECOVER, "down again")
				eq(_looks("spark").size(), 1 if kind == "Voltoad" else 0)
			_free([e, f, pc])


func test_nurses() -> void:
	var pc := _player()
	var host := _enemy("Rustcarapace", FAR + Vector3(0, 0, 5.0), pc)
	var e := _enemy("Leechling", FAR + Vector3(0, 0, 6.0), pc)
	check(not KindJob.make(e).ready_to(), "nobody is hurt")
	host.hp = host.max_hp * 0.5
	_begin(e)
	_run(e, 3.05)
	near(host.hp / host.max_hp, 0.53, 0.004, "a hundredth a second")
	_hit(host, pc)
	eq(e._state, Enemy.State.DAZED, "a blow on the host knocks it off")
	check(e.collision_layer != 0 and KindJob.nurses(host).is_empty(), "e.collision_layer != 0 and KindJob.nurses(host).is_empty()")
	host.set_meta(&"nursed", Tuning.NURSE_CAP)
	e._state = Enemy.State.MOVE
	check(not KindJob.make(e).ready_to(), "eight hundredths and no more")
	_free([e, host, pc])


func test_the_weld_and_the_halo() -> void:
	var pc := _player()
	var host := _enemy("Bulwark", FAR + Vector3(0, 0, 5.0), pc)
	var e := _enemy("Splicerling", FAR + Vector3(0, 0, 6.0), pc)
	RobotRules.break_plates(host, 2)
	var left := RobotRules.plates_left(host)
	_begin(e)
	_run(e, 3.2)
	eq(RobotRules.plates_left(host), left + 1, "a plate back on")
	e._job_cd = 0.0
	_begin(e)
	_run(e, 1.0)
	_hit(host, pc)
	check(RobotRules.plates_left(host) <= left, "cut short, the weld blows")
	_free([e, host, pc])
	pc = _player()
	host = _enemy("Rustcarapace", FAR + Vector3(0, 0, 5.0), pc)
	host.hp = host.max_hp * 0.5
	var mote := _enemy("Starmote", FAR + Vector3(0, 0, 6.0), pc)
	_begin(mote)
	_run(mote, 0.5)
	mote.job.died()
	mote.end_job()
	eq(host._state, Enemy.State.DAZED, "killed on its friend, it catches the friend out")
	_free([mote, host, pc])


func test_rescue() -> void:
	for kind in ["Rootstalker", "Cablestalker", "Voidstalker"]:
		for cut in [false, true]:
			var pc := _player()
			var e := _enemy(kind, FAR + Vector3(0, 0, 8.0), pc)
			var f := _enemy("Rustcarapace", FAR + Vector3(0, 0, 2.0), pc)
			e._set_buried(true)
			check(not KindJob.make(e).ready_to(), "nobody to save")
			f.stun(3.0)
			_begin(e)
			_run(e, 0.4)
			if cut:
				_props()[0].strike()
				check(e._state == Enemy.State.DAZED and not e.buried, "%s: cut, it is pulled up" % kind)
				eq(f._knock, Vector3.ZERO)
			else:
				_run(e, 0.7)
				near(f._knock.length(), 6.0 if kind == "Voidstalker" else 4.0, 0.05, "%s drags it off" % kind)
				if kind == "Voidstalker":
					eq(e._state, Enemy.State.TRAVEL, "and comes in its place")
					e._travel.left = 0.0
					e._travel_step(DT)
					check(not e.buried and e._state == Enemy.State.RECOVER and e._timer > 0.7, "open")
			_free([e, f, pc])


func test_the_thief_gives_it_back() -> void:
	var pc := _player()
	var e := _enemy("Gullrake", FAR + Vector3(0, 0, 8.0), pc)
	check(not KindJob.make(e).ready_to(), "nothing to steal")
	var p := Pickup.new()
	p.kind = Pickup.Kind.SHARDS
	p.on_collect = func(_who): return true
	_root().add_child(p)
	p.global_position = FAR + Vector3(0.2, 0, 8.0)
	p._popping = false
	_begin(e)
	_run(e, 0.5)
	check(not p.is_physics_processing() and p.global_position.y > 0.5, "it carries it")
	_hit(e, pc)
	check(p.is_physics_processing() and is_instance_valid(p) and p.global_position.y < 0.5, "hit: dropped")
	e._state = Enemy.State.MOVE
	_begin(e)
	_run(e, 9.0)
	check(e.job == null and p.is_physics_processing(), "left alone it lets go by itself")
	e._job_cd = 0.0
	_begin(e)
	_run(e, 0.3)
	e.hp = 0.0
	e.died.emit(e)
	check(p.is_physics_processing(), "killed: dropped")
	_free([e, p, pc])


func test_churn_and_stare_and_slack_and_star() -> void:
	var pc := _player()
	var s := _enemy("Siltmaw", FAR + Vector3(0, 0, 3.0), pc)
	s._set_buried(true)
	_begin(s)
	_run(s, 2.0)
	check(_looks("mud").size() >= 2, "a trail of mud")
	_props()[0].strike()
	check(s._state == Enemy.State.DAZED and not s.buried, "strike the fin: flipped")
	_free([s, pc])
	for faced in [true, false]:
		pc = _player()
		var l := _enemy("Dawn Lion", FAR + Vector3(0, 0, 4.0), pc)
		pc.rotation.y = PI if faced else 0.0
		_begin(l)
		_run(l, 1.5)
		check((l._state == Enemy.State.DAZED) == faced, "face it and it backs down")
		check(faced or l.velocity.length() > 0.1, "look away and it creeps in")
		_free([l, pc])
	pc = _player()
	var m := _enemy("Tidemoth", FAR + Vector3(0, 0, 6.0), pc)
	var t0 := m.shot_lands()
	_begin(m)
	_run(m, 1.4)
	eq(_looks("slack").size(), 1)
	check(m.shot_lands() > t0 + 0.02, "its own shots are booked later through it")
	_free([m, pc])
	for broken in [true, false]:
		pc = _player()
		var g := _enemy("Starstag", FAR + Vector3(0, 0, 8.0), pc)
		_begin(g)
		_run(g, 1.0)
		var star: JobProp = _props()[0]
		if broken:
			star.strike()
			eq(g._state, Enemy.State.DAZED, "broken early: the stag is caught out")
		else:
			for i in 320:
				if is_instance_valid(star):
					star.advance(DT)
			check(g.extra_star, "one more star next time")
		_free([g, pc])


func test_pour_and_thorns_and_bluff() -> void:
	for pair in [["Tidepot", "water"], ["Hollowstump", "sap"], ["Reedlash", "thorns"]]:
		var pc := _player()
		var e := _enemy(pair[0], FAR + Vector3(0, 0, 6.0), pc)
		_begin(e)
		_run(e, 1.5)
		eq(_looks(pair[1]).size(), 1, "%s lays %s" % pair)
		if pair[1] == "thorns":
			check(_looks("thorns")[0].global_position.z > e.global_position.z, "on its blind side")
			_props()[0].strike()
			check(_looks("thorns").is_empty(), "one blow clears it")
		_free([e, pc])
	var pc2 := _player()
	var g := _enemy("Gullrake", FAR + Vector3(0, 0, 3.0), pc2)
	eq(KindJob.make(g, true).id, "dare", "nothing to steal: it bluffs")
	check(not KindJob.make(g, true).data.has("nip"), "and never bites")
	check(KindJob.make(_enemy_rooted(pc2), true) == null, "a rooted one doesn't")
	for n in _root().get_children():
		if n is Enemy:
			n.free()
	_free([pc2])


func _enemy_rooted(pc: PlayerController) -> Enemy:
	return _enemy("Reedlash", FAR + Vector3(4, 0, 6.0), pc)


func test_who_gets_one() -> void:
	var pc := _player()
	var foes: Array = []
	for i in 6:
		var e := _enemy(["Gristlehop", "Stormwing", "Mirebulb"][i % 3], FAR + GroupTactics.toward(TAU * i / 6.0) * 5.0, pc)
		foes.append(e)
		e._token("melee")
		EnemyProfiles.drop_token(e)
	var st := {}
	var now := GroupTactics.now()
	check(KindJob.give(foes, st, pc, now, foes[0].rng) and KindJob.give(foes, st, pc, now, foes[0].rng), "KindJob.give(foes, st, pc, now, foes[0].rng) and KindJob.give(foes, st, pc, now, foes[0].rng)")
	check(not KindJob.give(foes, st, pc, now, foes[0].rng), "two at once and no more")
	var ids: Array = foes.filter(func(e): return e.job != null).map(func(e): return e.job.id)
	check(ids[0] != ids[1], "never the same twice")
	GroupTactics._end_kind_jobs(foes)
	check(foes.all(func(e): return e.job == null), "foes.all(func(e): return e.job == null)")
	check(foes.filter(func(e): return KindJob.waits(e, now)).size() == 4, "and those two rest a while")
	_free(foes + [pc])
