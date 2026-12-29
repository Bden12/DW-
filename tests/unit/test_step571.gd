extends TestCase
## Step 571 (revision 1 O1; GDD 22 "Ordeals", GDD 09 "The Tide Bell"): what an Ordeal opens and pays, old saves, tries that cost nothing,
## Saltmere's Tide Bell and its landmark. tools/ordeal_play.gd plays it for real.

const FAR := Vector3(-2600, 0, 2600)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = 100000
	return p


func _ready_for_a_key(p: PlayerProgress) -> PassiveTree:
	var t := PassiveTrees.for_form(&"cindrel")
	for id in [&"ember_a", &"ember_claw_0", &"ember_claw_1", &"ember_claw_2", &"ember_claw_3"]:
		t.buy(p, id)
	t.owned(p)[&"ember_claw_3"] = Tuning.TREE_RING_SPEND
	return t


func _json(p: PlayerProgress) -> Dictionary:
	return JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))


# --- What it opens and pays --------------------------------------------------------------------------

func test_any_one_ordeal_opens_every_form_trees_keystones() -> void:
	var p := _p()
	var t := _ready_for_a_key(p)
	check(t.buy_blocker(p, &"key_0").contains("Ordeal"), "shut, and it says what opens it")
	check(t.buy_blocker(p, &"key_0").contains("Tide Bell"), "... and where")
	check(t.owned(p).size() == 5, "small nodes and notables never asked for one")
	Ordeals.win(p, &"saltmere", false)
	eq(t.buy_blocker(p, &"key_0"), "", "open")
	var before := p.shards_banked
	check(t.buy(p, &"key_0"), "bought")
	eq(before - p.shards_banked, int(Tuning.TREE_COST.key) if t.owned(p).size() < 2 else t.owned(p)[&"key_0"], "it still costs its shards")
	for form in PassiveTrees.lineage(&"magmaul"):
		check(PassiveTrees.for_form(form).needs_ordeal(), "%s asks for one too" % form)
	check(not ElementTree.new().needs_ordeal(), "an element tree never does")


func test_points_once_each_and_the_hard_version_counts_as_both() -> void:
	var p := _p()
	eq(Ordeals.win(p, &"saltmere", false), Tuning.ORDEAL_POINTS)
	eq(Ordeals.win(p, &"saltmere", false), 0, "once")
	eq(Ordeals.win(p, &"saltmere", true), Tuning.ORDEAL_HARD_POINTS)
	eq(Ordeals.win(p, &"saltmere", true) + Ordeals.win(p, &"saltmere", false), 0, "once")
	eq(Ascendancy.earned(p), Tuning.ORDEAL_POINTS + Tuning.ORDEAL_HARD_POINTS)
	var q := _p()
	eq(Ordeals.win(q, &"saltmere", true), Tuning.ORDEAL_POINTS + Tuning.ORDEAL_HARD_POINTS, "straight to Hard")
	check(Ordeals.keystones_open(q), "and it opens the keystones")
	q.old_feat_points = 3
	for f in Ascendancy.FEATS:
		if f.has("kill"):
			q.kills[f.kill] = 1
	check(Ascendancy.earned(q) <= Ascendancy.MAX_POINTS, "the cap holds")
	for f in Ascendancy.FEATS:
		check(not StringName(f.id) in Ordeals.OLD_FEATS, "no feat is only a boss kill")


func test_saves_from_both_sides() -> void:
	var p := _p()
	Ordeals.win(p, &"saltmere", true)
	var d := _json(p)
	var q := SaveService.from_dict(d)
	check(Ordeals.won(q, &"saltmere", true), "kept, version and all")
	check(not q.keystones_kept, "a new save is given nothing")
	d.ordeals["nowhere"] = 1
	check(not SaveService.from_dict(d).ordeals.has(&"nowhere"), "an id the game doesn't know is dropped")
	# From before the step, with nothing done.
	for k in ["ordeals", "old_feat_points", "keystones_kept"]:
		d.erase(k)
	var fresh := SaveService.from_dict(d)
	check(not Ordeals.keystones_open(fresh), "no keystone owned: an Ordeal to win")
	eq(fresh.old_feat_points, 0)
	# From before the step, with a boss beaten and a keystone owned.
	var old := _p()
	old.keystones_kept = true
	var t := _ready_for_a_key(old)
	check(t.buy(old, &"key_0"), "owned a keystone")
	for id in Ordeals.OLD_FEATS:
		var g := Goals.find(id)
		old.kills[g.key] = maxi(int(g.need), 1)
	d = _json(old)
	for k in ["ordeals", "old_feat_points", "keystones_kept"]:
		d.erase(k)
	var back := SaveService.from_dict(d)
	check(t.owned(back).has(&"key_0"), "its keystone is still there")
	check(Ordeals.keystones_open(back), "and it may still buy the others")
	eq(back.old_feat_points, 3, "the boss feats' points stay")
	check(Ascendancy.earned(back) >= 3, "and count")
	eq(SaveService.from_dict(_json(back)).old_feat_points, 3, "saved again, they stay")


# --- A try -------------------------------------------------------------------------------------------

func _try(mode := Enums.Mode.NORMAL) -> Array:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR
	var o := OrdealTideBell.new()
	o.mode = mode
	o.level = 5
	o.position = FAR
	o.arena_at = FAR + Vector3(0, 0, 400)
	_root().add_child(o)
	return [pc, o]


func _done(set_: Array) -> void:
	for n in set_:
		n.free()
	for e in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("enemies"):
		e.free()
	for n in _root().get_children():
		if n is Label3D or n is AttackTelegraph:
			n.free()
	GroupTactics.clear_bookings()


func _enter(pc: PlayerController, o: Ordeal) -> void:
	o.enter(pc)
	pc.global_position = o.arrival()


func test_a_lost_try_costs_nothing_and_the_next_is_free() -> void:
	var s := _try()
	var pc: PlayerController = s[0]
	var o: OrdealTideBell = s[1]
	var lost: Array = []
	o.over.connect(func(w, why): lost.append([w, why]))
	pc.progress.shards_carried = 500
	pc.hp = pc.max_hp * 0.6
	pc.caster.mp = pc.caster.max_mp * 0.5
	var hp := pc.hp
	var mp := pc.caster.mp
	for n in 3:
		_enter(pc, o)
		check(o.running(), "try %d runs" % (n + 1))
		eq(pc.hp, pc.max_hp, "you fight it whole")
		eq(pc.disks_left, 0, "no disks inside")
		pc.receive({"damage": 999999, "crit": false, "blocked": false, "dot": false}, null)
		check(not pc.is_dead(), "nothing in there knocks you out")
		o._physics_process(0.016)
		o._physics_process(Tuning.ORDEAL_FAIL_SHOW + 0.01)
		check(not o.running(), "over")
		eq(lost.size(), n + 1)
		check(not lost[n][0], "lost")
		near(pc.hp, hp, 0.01, "the health you came with")
		near(pc.caster.mp, mp, 0.01, "and the MP")
		eq(pc.progress.shards_carried, 500, "no shards lost")
		eq(pc.disks_left, -1, "disks work again")
		eq(pc.floor_hp, 0.0, "and so do blows")
	_done(s)


func test_leaving_time_and_being_carried_off_end_it() -> void:
	var s := _try()
	var pc: PlayerController = s[0]
	var o: OrdealTideBell = s[1]
	pc.hp = 20.0
	_enter(pc, o)
	o.finish(false, "")
	eq(o.state, Ordeal.State.SHOWN)
	o._physics_process(5.0)
	near(pc.hp, 20.0, 0.01, "left: as you came")
	_enter(pc, o)
	o.left = 0.001
	o._physics_process(0.016)
	eq(o._why, "Out of time")
	o._physics_process(5.0)
	_enter(pc, o)
	pc.global_position = FAR
	o._physics_process(0.016)
	eq(o.state, Ordeal.State.SHOWN, "carried off: it ends")
	o._physics_process(5.0)
	_enter(pc, o)
	o.free()   # the field is left mid-try
	eq(pc.floor_hp, 0.0, "nothing borrowed is kept")
	near(pc.hp, 20.0, 0.01)
	s.erase(o)
	_done([pc])


# --- The Tide Bell -----------------------------------------------------------------------------------

func _parry(pc: PlayerController, o: OrdealTideBell) -> void:
	pc.parries += 1
	o._heard_parries()


func _blow(guarded := false) -> Dictionary:
	return {"damage": 5, "crit": false, "blocked": guarded, "guarded": guarded, "dot": false}


func test_chains_ring_the_bells_and_a_held_guard_never_does() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var s := _try(mode)
		var pc: PlayerController = s[0]
		var o: OrdealTideBell = s[1]
		var won: Array = []
		o.won.connect(func(): won.append(1))
		_enter(pc, o)
		eq(o.is_hard(), mode == Enums.Mode.HARD)
		for i in int(o.now_bell().need) - 1:
			_parry(pc, o)
		eq(o.bell, 0, "one short")
		o._on_struck(null, _blow(true))
		eq(o.chain, 0, "a blow only held on the guard ends the chain")
		_parry(pc, o)
		o._on_struck(null, _blow())
		eq(o.chain, 0, "and so does one that lands")
		_parry(pc, o)
		o._hold = 0.001
		o._run(0.016)
		eq(o.chain, 0, "it ebbs if nothing follows")
		for i in 40:
			o._on_struck(null, _blow(true))
		eq(o.bell, 0, "forty blocked blows ring nothing")
		for b in o.table():
			eq(won.size(), 0)
			for i in int(b.need):
				_parry(pc, o)
		eq(o.bell, 6)
		eq(won.size(), 1, "six bells: won, once")
		pc.hp = 3.0
		o._physics_process(Tuning.ORDEAL_WIN_SHOW + 0.1)
		eq(pc.hp, pc.max_hp, "a win sends you home whole")
		_done(s)


func test_kills_pay_nothing_and_ring_nothing() -> void:
	var s := _try()
	var o: OrdealTideBell = s[1]
	_enter(s[0], o)
	for i in 3:
		o._tend(0.3)
	eq(o.echoes.size(), int(o.now_bell().crowd), "the crowd is there")
	var e: Enemy = o.echoes[0]
	check(e.conducted and e.veiled and not e.can_leash and e.reward_mult == 0.0, "an echo: called, nameless, worth nothing")
	check(not e._pack_play(Vector3.FORWARD, 0.1), "no pack play and no job of its own")
	e._retry_t = 1.0
	check(not e._token("melee") and not e._token("special"), "it can't strike unless it is called")
	e.receive({"damage": 999999, "crit": false, "blocked": false, "dot": false}, s[0])
	eq(o.bell, 0)
	eq(o.chain, 0)
	eq(o._back.size(), 1, "it is on its way back")
	o._tend(Tuning.ORDEAL_ECHO_BACK + 0.01)
	eq(o.living().size(), int(o.now_bell().crowd), "back again")
	_done(s)


func test_the_rhythm_fits_the_owners_gaps_and_builds() -> void:
	for t in [[OrdealTideBell.BELLS, [Enums.Mode.NORMAL]], [OrdealTideBell.HARD_BELLS, [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]]]:
		var need := 0
		var fast := INF
		for b in t[0]:
			check(int(b.need) >= need, "chains only grow")
			need = b.need
			if t[0] == OrdealTideBell.BELLS and b != t[0][0]:
				check(b.phrase.min() < b.phrase.max(), "step 583: after the first bell the beat changes, so it must be watched")
			var mean: float = b.phrase.reduce(func(a, x): return a + x, 0.0) / b.phrase.size()
			check(mean <= fast + 0.1, "it only quickens (%s)" % [b])
			fast = minf(fast, mean)
			for m in t[1]:
				check(float(b.phrase.min()) >= GroupTactics.gap(m) + Tuning.CONTACT_SLACK - 0.031, "%s leaves a parry's room on mode %d" % [b, m])
	eq(OrdealTideBell.BELLS.size(), OrdealTideBell.HARD_BELLS.size())
	for i in OrdealTideBell.BELLS.size():   # step 583: Normal is harder than it was, and Hard still harder than that
		var n: Dictionary = OrdealTideBell.BELLS[i]
		var h: Dictionary = OrdealTideBell.HARD_BELLS[i]
		check(int(h.need) >= int(n.need) and h.phrase.min() <= n.phrase.min() and h.phrase.max() <= n.phrase.max() and int(h.crowd) >= int(n.crowd),
			"bell %d: Hard asks more" % (i + 1))


# --- In the field ------------------------------------------------------------------------------------

func test_saltmere_has_its_landmark_clear_of_everything() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 5
	_root().add_child(f)
	var o := f.ordeal
	check(o is OrdealTideBell, "the Tide Bell")
	check(not Ordeals.find(o.id).is_empty(), "with its row")
	check(o.door != null and o.ring == null, "a door, and no arena until someone goes in")
	check(f.wayside_keep_out.any(func(r): return r.has_point(Vector2(o.position.x, o.position.z))), "waysides keep out")
	var cell := f.layout.cell_of(o.door_step())
	check(f.walkable(cell.x, cell.y), "you can stand at the door")
	var at := Vector2(o.position.x, o.position.z)
	for c in f.chests + f.npcs + f.blooms:
		check(at.distance_to(Vector2(c.position.x, c.position.z)) > 7.0, "clear of %s" % c.name)
	var was := f.arrival_point()
	for stop in f.route():
		check(at.distance_to(Vector2(stop.at.x, stop.at.z)) > 3.5, "never on the route (%s)" % stop.at)
		for w in f.nav_path(was, stop.at):   # the way there: the door asks whoever comes near it
			var near := Geometry3D.get_closest_point_to_segment(o.door.global_position, was, w)
			check(near.distance_to(o.door.global_position) > o.door.talk_range + 1.5, "the walk passes clear of the door (%s)" % w)
			was = w
	check(not f.bounds().grow(100.0).has_point(Vector2(o.arena_at.x, o.arena_at.z)), "the ring is a place of its own")
	f.free()
