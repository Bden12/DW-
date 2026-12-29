extends TestCase
## Step 566: jobs for waiting enemies (GDD 17 H "Jobs"). Who has no slot blocks your open side, lands a shot beside you or raises
## a fence; there is always a way out; never in a boss fight or a siege.

const FAR := Vector3(-1500, 0, -1500)
const DT := 1.0 / 60.0


class Siege extends Node:
	var on := true
	func active() -> bool:
		return on


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3 = FAR) -> PlayerController:
	_clear()
	ZoneFence.floor_probe = func(_a: Vector3, _b: Vector3) -> bool: return true
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: int = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.aggro_range = 0.0
	e._bolt_cd = 5.0
	return e


func _clear() -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is FieldEffect or n is ZoneFence:
			n.free()
	GroupTactics.clear_bookings()
	GroupTactics.clear_packs()
	GroupTactics.jobs_on = true


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			EnemyProfiles.drop_token(n)
			n.free()
	_clear()
	ZoneFence.floor_probe = Callable()


## `n` Gristlehops bunched on one side, three of them with the slots, the rest asking for one.
func _crowd(pc: PlayerController, n: int, mode: int = 0) -> Array:
	var out: Array = []
	for i in n:
		var e := _enemy("Gristlehop", pc.global_position + GroupTactics.toward(-0.4 + 0.8 * i / n) * 3.2, pc, mode)
		out.append(e)
		e._token("melee")
	return out


func _look(e: Enemy, st_ready: bool = false) -> Dictionary:
	var now := GroupTactics.now()
	GroupTactics.tick_jobs(e, now)
	var st: Dictionary = GroupTactics._jobs[e.target.get_instance_id()]
	st.next = now
	st["mind"] = 0.0
	if st_ready:
		st.herd = now
		st.fence = now
	return st


## The way out, checked by looking in 72 directions instead of through the code under test: is there a quarter turn with no fence,
## no blocker's body and no red circle that isn't already under the player?
func _free_quarter(pc: PlayerController, blockers: Array) -> bool:
	var at := Vector2(pc.global_position.x, pc.global_position.z)
	var open: Array = []
	for i in 72:
		var ok := true
		for k in 30:
			var p := at + Vector2.from_angle(TAU * i / 72.0) * (k + 1) * 0.25
			var q := Vector3(p.x, 0, p.y)
			for f in ZoneFence.live(_root().get_tree()):
				ok = ok and Geometry2D.get_closest_point_to_segment(p, Vector2(f.a.x, f.a.z), Vector2(f.b.x, f.b.z)).distance_to(p) > 0.13
			for b in blockers:
				ok = ok and Vector2(b.x, b.z).distance_to(p) > 0.8
			for t in _root().get_children():
				if t is AttackTelegraph and t.shape == AttackTelegraph.Shape.LINE and not t.has_meta(&"fence"):
					var l0 := Vector2(t.global_position.x, t.global_position.z)
					var l1: Vector2 = l0 + Vector2(t.direction.x, t.direction.z) * t.length
					if Geometry2D.get_closest_point_to_segment(at, l0, l1).distance_to(at) > t.width * 0.5 + pc.telegraph_margin():
						ok = ok and Geometry2D.get_closest_point_to_segment(p, l0, l1).distance_to(p) > 0.13
			for c in GroupTactics.circles(_root().get_tree()):
				if Vector2(c[0].x, c[0].z).distance_to(at) > c[1] + pc.telegraph_margin():
					ok = ok and GroupTactics._flat(c[0] - q) > c[1] - 0.05
		open.append(ok)
	var run := 0
	var best := 0
	for i in 144:
		run = run + 1 if open[i % 72] else 0
		best = maxi(best, run)
	return best >= 17   # 17 rays of 5 degrees in a row: the 90 less the grid


func test_the_arcs() -> void:
	near(GroupTactics.widest_gap([])[0], TAU, 0.001, "nothing round you: all of it is free")
	var g := GroupTactics.widest_gap([[0.0, 0.5], [PI, 0.5]])
	near(g[0], PI - 1.0, 0.001)
	g = GroupTactics.widest_gap([[0.0, 0.5], [1.0, 0.6], [0.2, 0.1]])
	near(g[0], TAU - 2.1, 0.001, "overlapping arcs count once")
	near(wrapf(g[1] - (0.55 + PI), -PI, PI), 0.0, 0.01, "its middle is straight across")
	var a := GroupTactics.arc_of_line(FAR, FAR + Vector3(-2.5, 0, 3.5), FAR + Vector3(2.5, 0, 3.5))
	near(a[0], PI * 0.5, 0.001)
	near(rad_to_deg(a[1]) * 2.0, 71.0, 0.5, "a fence at 3.5 m closes 71 degrees")


func test_who_waits_blocks_the_open_side() -> void:
	var pc := _player()
	var foes := _crowd(pc, 6)
	var st := _look(foes[0])
	check(st.who.size() >= 1 and st.who.size() <= Tuning.JOB_BLOCKERS, "some of the waiting take a side (%d)" % st.who.size())
	for id in st.who:
		check(not EnemyProfiles.has_token(pc, instance_from_id(id), "melee"), "never one whose turn it is")
	var first: Dictionary = st.who.values()[0]
	check(absf(wrapf(first.angle, -PI, PI)) > PI * 0.6, "the first goes to the empty side, across from the bunch")
	check(GroupTactics.leaves_way_out(GroupTactics._blocked(st, pc)), "and they leave a way out")
	# It keeps asking for its slot, and walks round you, not through you.
	var e := instance_from_id(st.who.keys()[0]) as Enemy
	e._want["melee"][1] = GroupTactics.now() - 0.4
	e._pattern(pc.global_position - e.global_position, 3.2, DT)
	near(e._want["melee"][1], GroupTactics.now(), 0.001, "a blocker stays in the queue for a slot")
	var out := (e.global_position - pc.global_position).normalized()
	check(Vector3(e.velocity.x, 0, e.velocity.z).length() > 0.5 and e.velocity.normalized().dot(-out) < 0.5, "it goes round")
	# A slot comes free: it attacks instead.
	for f in foes:
		EnemyProfiles.drop_token(f)
	check(e._token("melee"), "it takes the slot")
	_look(foes[0])
	check(not e.blocking(), "and its job ends")
	_free(foes + [pc])


func test_brutes_and_guards_step_off_you() -> void:
	for kind in ["Rustcarapace", "Brinecrab Sentinel"]:
		var pc := _player()
		var foes := _crowd(pc, 3)
		var big := _enemy(kind, FAR + Vector3(1.6, 0, 0), pc)
		big.look_at(FAR)
		big._token("melee")
		check(not EnemyProfiles.has_token(pc, big, "melee"), "%s: the slots are taken" % kind)
		var st := _look(big)
		check(st.who.has(big.get_instance_id()), "%s takes a side" % kind)
		big._pattern(pc.global_position - big.global_position, 1.6, DT)
		check(big.velocity.dot(big.global_position - pc.global_position) > 0.0, "%s leaves the inner circle" % kind)
		_free(foes + [big, pc])


func test_a_herding_shot_lands_beside_you() -> void:
	var pc := _player()
	var foes := _crowd(pc, 3)
	var bulb := _enemy("Mirebulb", FAR + Vector3(0, 0, 7), pc)
	foes.append(bulb)
	GroupTactics.book(pc, [GroupTactics.part(foes[1], 3.0)], 0)
	eq(GroupTactics.attacker(foes, pc), foes[1], "the first contact booked is whose turn it is")
	var before: int = GroupTactics.job_count.herd
	_look(foes[0], true)
	var st := _look(foes[0])
	eq(GroupTactics.job_count.herd, before + 1, "the shooter lands one")
	var spots: Array = GroupTactics.circles(_root().get_tree())
	eq(spots.size(), 1)
	var to: Vector3 = spots[0][0] - pc.global_position
	check(to.length() - spots[0][1] >= 3.0, "never within 3 m of you")
	check(to.normalized().dot((foes[1].global_position - pc.global_position).normalized()) < 0.0, "on the side away from whose turn it is")
	eq(GroupTactics.booked_by(pc, bulb).size(), 1, "booked like any attack: a parry answers it if you walk in")
	check(st.herd > GroupTactics.now() + 5.0, "then not again for a while")
	# No room in the schedule: no shot, and nobody's turn is claimed.
	_clear()
	GroupTactics.book(pc, [GroupTactics.part(foes[1], 1.0)], 0)
	check(not bulb.herd_shot(FAR + Vector3(0, 0, 5)), "a contact at that moment: it doesn't shoot")
	eq(GroupTactics._turn.size(), 0, "and claims no turn")
	_free(foes + [pc])


func test_a_zoner_raises_a_fence() -> void:
	var pc := _player()
	var foes := _crowd(pc, 3)
	var bulb := _enemy("Mirebulb", FAR + Vector3(0, 0, 7), pc)
	foes.append(bulb)
	_look(foes[0])
	GroupTactics._jobs[pc.get_instance_id()].fence = GroupTactics.now()
	_look(foes[0])
	var up := ZoneFence.on(pc)
	eq(up.size(), 1, "it raises one")
	if up.size() == 1:
		var f: ZoneFence = up[0]
		near(f.a.distance_to(f.b), 5.0, 0.01, "5 m long")
		near(GroupTactics._flat(f.middle() - pc.global_position), 3.5, 0.01, "3.5 m off")
		eq(bulb._state, Enemy.State.SPECIAL, "the zoner is busy with it")
		f.advance(0.5, [pc])
		bulb._state = Enemy.State.DAZED
		f.advance(DT, [pc])
		eq(f.phase, ZoneFence.Phase.FALL, "stunning it stops the fence")
	_free(foes + [pc])


func _fence(pc: PlayerController, mode: int = 0) -> ZoneFence:
	var line := ZoneFence.spot_for(pc, 0.0, [])
	var z := Node.new()
	var f := ZoneFence.place(_root(), z, pc, line)
	f.mode = mode as Enums.Mode
	z.free()
	return f


func test_the_fence_is_a_nuisance_not_a_trap() -> void:
	var pc := _player()
	pc.hp = pc.max_hp
	var f := _fence(pc)
	pc.global_position = f.middle()
	f.advance(0.9, [pc])
	eq(pc.hp, pc.max_hp, "the warning hurts nobody")
	f.advance(0.2, [pc])
	eq(f.phase, ZoneFence.Phase.UP)
	pc.global_position = f.middle() + Vector3(0, 0.9, 0)
	f.advance(DT, [pc])
	eq(pc.hp, pc.max_hp, "a jump clears it")
	pc.global_position = f.middle()
	f.advance(DT, [pc])
	var lost: float = pc.max_hp - pc.hp
	check(lost > 0.0 and lost <= pc.max_hp * 0.06, "crossing costs a little (%.1f of %.0f)" % [lost, pc.max_hp])
	f.advance(DT, [pc])
	near(pc.max_hp - pc.hp, lost, 0.001, "once, not every tick")
	near(pc.terrain_mult, Tuning.FENCE_SLOW, 0.001, "and a slow")
	check(not pc.statuses.has(Enums.Status.BIND) and not pc.statuses.has(Enums.Status.CHILL) and not GroupTactics.opening(pc), "that opens you up to nobody")
	pc.global_position = FAR
	for i in 80:
		f.advance(DT, [pc])
	check(f._slow.is_empty(), "the slow is short")
	for i in 240:
		f.advance(DT, [pc])
	eq(f.phase, ZoneFence.Phase.FALL, "it stands about 4 s")
	_free([pc])


func test_a_few_blows_break_it_anywhere() -> void:
	for end in [0.02, 0.5, 0.98]:
		var pc := _player()
		var f := _fence(pc)
		f.advance(1.1, [pc])
		var out := (f.middle() - FAR).normalized()
		pc.global_position = f.a.lerp(f.b, end) - out
		f.advance(DT, [pc])
		check(f._handle.surface_distance(pc.global_position) < 0.8, "a swing reaches it at %.2f of its length" % end)
		check(f._handle.global_position.distance_to(pc.global_position) < 1.2, "and faces it there")
		check(f._handle.hit_by_segment(pc.global_position + Vector3(0, 0.8, 0), pc.global_position + Vector3(0, 0.8, 0) + out * 2.0, 0.1), "so does a shot")
		check(not f._handle.hit_by_segment(pc.global_position + Vector3(0, 0.8, 0), pc.global_position + Vector3(0, 0.8, 0) - out * 2.0, 0.1), "one fired away doesn't")
		for i in Tuning.FENCE_BLOWS:
			eq(f.phase, ZoneFence.Phase.UP)
			f._handle.strike()
		eq(f.phase, ZoneFence.Phase.FALL, "%d blows break it" % Tuning.FENCE_BLOWS)
		_free([pc])


func test_the_fence_budget() -> void:
	eq(Tuning.FENCE_MAX, [1, 1, 2, 2], "the owner's: one, two on Very Hard and up")
	for m in Enums.Mode.size():
		var pc := _player()
		var foes := _crowd(pc, 3, m)
		for i in 4:
			foes.append(_enemy("Mirebulb", FAR + GroupTactics.toward(1.0 + i) * 7.0, pc, m))
		var most := 0
		for i in 12:
			_look(foes[0])
			GroupTactics._jobs[pc.get_instance_id()].fence = GroupTactics.now()
			for f in foes:
				if f._state == Enemy.State.SPECIAL:
					f._state = Enemy.State.MOVE
			most = maxi(most, ZoneFence.on(pc).size())
		check(most >= 1 and most <= Tuning.FENCE_MAX[m], "mode %d: %d up at once" % [m, most])
		_free(foes + [pc])


func test_never_through_a_wall_a_course_or_another_fence() -> void:
	var pc := _player()
	ZoneFence.floor_probe = func(_a: Vector3, _b: Vector3) -> bool: return false
	eq(ZoneFence.spot_for(pc, 0.0, []), {}, "no open floor, no fence")
	eq(GroupTactics.herd_spot(pc, 0.0, []), Vector3.INF, "and no herding shot")
	ZoneFence.floor_probe = func(_a: Vector3, _b: Vector3) -> bool: return true
	var f := _fence(pc)
	var second := ZoneFence.spot_for(pc, 0.0, [])
	check(second.is_empty() or ZoneFence._between(second.a, second.b, f.a, f.b) >= ZoneFence.APART, "clear of the first")
	_free([pc])


func test_there_is_always_a_way_out() -> void:
	var bad := 0
	var fences := 0
	var blocks := 0
	var rounds := seeds(15, 60)
	for s in rounds:
		var rng := RandomNumberGenerator.new()
		rng.seed = 566 + s
		var pc := _player()
		var foes: Array = []
		for i in rng.randi_range(4, 9):
			var kind: String = ["Gristlehop", "Gristlehop", "Rustcarapace", "Mirebulb"][rng.randi_range(0, 3)]
			var e := _enemy(kind, FAR + GroupTactics.toward(rng.randf() * TAU) * rng.randf_range(2.0, 7.0), pc, s % 4)
			foes.append(e)
			if e.profile.pattern != "caster":
				e._token("melee")
		for step in 12:
			if rng.randf() < 0.3:
				AttackTelegraph.line(_root(), pc.global_position + GroupTactics.toward(rng.randf() * TAU) * rng.randf_range(2.0, 5.0), GroupTactics.toward(rng.randf() * TAU), 7.0, 1.0, 9.0)
			for i in rng.randi_range(0, 2):   # ordinary specials come down where they like
				AttackTelegraph.circle(_root(), pc.global_position + GroupTactics.toward(rng.randf() * TAU) * rng.randf_range(0.0, 5.0), rng.randf_range(1.0, 2.0), 9.0)
			pc.global_position += GroupTactics.toward(rng.randf() * TAU) * rng.randf_range(0.0, 1.5)
			var st := _look(foes[0], true)
			var jobs: int = ZoneFence.on(pc).size() + st.who.size()
			fences += ZoneFence.on(pc).size()
			blocks += st.who.size()
			var spots: Array = st.who.keys().map(func(id): return pc.global_position + GroupTactics.toward(st.who[id].angle) * instance_from_id(id).wait_ring())
			if jobs > 0 and not _free_quarter(pc, spots):
				bad += 1
			for n in _root().get_children():   # circles come and go; the fences stay
				if n is AttackTelegraph and rng.randf() < 0.5:
					n.free()
		_free(foes + [pc])
	eq(bad, 0, "no job ever stands in the last quarter that is free")
	check(fences > rounds / 2 and blocks > rounds * 5 / 3, "and the jobs were there to judge (%d fences, %d blocks)" % [fences, blocks])


func test_none_in_boss_fights_sieges_or_plays() -> void:
	var pc := _player()
	var foes := _crowd(pc, 6)
	foes.append(_enemy("Mirebulb", FAR + Vector3(0, 0, 7), pc))
	check(not _look(foes[0]).who.is_empty(), "a plain crowd has jobs")
	var f := _fence(pc)
	foes[6].boss_rank = "mini_boss"
	check(_look(foes[0], true).who.is_empty(), "none beside a boss")
	eq(f.phase, ZoneFence.Phase.FALL, "and a fence that stood falls")
	_look(foes[0])
	eq(ZoneFence.on(pc).size(), 0)
	foes[6].boss_rank = ""
	check(not _look(foes[0]).who.is_empty(), "back once it is gone")
	var siege := Siege.new()
	siege.add_to_group("gate_siege")
	_root().add_child(siege)
	check(_look(foes[0], true).who.is_empty(), "none in a siege")
	siege.on = false
	check(not _look(foes[0]).who.is_empty(), "a siege that isn't on doesn't count")
	siege.free()
	GroupTactics._packs[pc.get_instance_id()] = {"next": INF, "play": "flank", "start": GroupTactics.now(), "until": GroupTactics.now() + 5.0, "who": {}}
	check(_look(foes[0]).who.is_empty(), "a running pack play keeps everyone")
	GroupTactics._packs.clear()
	for e in foes.slice(2):
		e.free()
	check(_look(foes[0]).who.is_empty(), "two aren't a crowd")
	_free(foes.slice(0, 2) + [pc])


func test_every_region_has_zoners() -> void:
	for pre in ["", "fen_", "aw_", "sky_"]:
		var n := 0
		for id in Encounter.RECIPES:
			var mine: bool = id.begins_with(pre) if pre != "" else not (id.begins_with("fen_") or id.begins_with("aw_") or id.begins_with("sky_"))
			if mine and SliceContent.ENEMIES.keys().any(func(k): return "zoner" in EnemyProfiles.of(k).get("pack_roles", []) and str(Encounter.RECIPES[id]).contains('"%s"' % k)):
				n += 1
		check(n >= 4, "%s: %d recipes can raise a fence" % [pre if pre != "" else "saltmere", n])
