extends TestCase
## Step 568: the hop trail, the stampede, the leaning ruin and the chains (GDD 09 "Waysides"). The real climbs, with the
## player's own legs, are tools/wayside_shot.gd's.

const KEYS := ["saltmere", "gloamfen", "aetherworks", "skyreach"]

var _paid: Array = []


func _field(key: String, forced: Array = [], chain: int = 0, seed_value: int = 5) -> FieldArea:
	var def := RegionDef.by_key(key)
	var f: FieldArea = def.field_script.new()
	f.def = def
	f.zone_min = def.field_band_for(f.mode).x
	f.zone_max = def.field_band_for(f.mode).y
	f.rng.seed = seed_value
	f.forced_hunt = 0
	f.forced_waysides = forced
	f.forced_chain = chain
	TestCase.tree.root.add_child(f)
	_paid = []
	f.event_reward.connect(func(s, _g, _a): _paid.append(s))
	return f


func _drop(f: FieldArea) -> void:
	TestCase.tree.root.remove_child(f)
	f.free()


func _total() -> int:
	return _paid.reduce(func(a, b): return a + b, 0)


func _body(f: FieldArea) -> Node3D:
	var b := Node3D.new()
	f.add_child(b)
	return b


func test_the_climbs_pass_the_jump_kit() -> void:
	WaysideRuin.forced_size = 0
	for key in KEYS:
		var f := _field(key, ["hops", "ruin"])
		eq(f.waysides.map(func(w): return w.kind).size(), 2, "%s: a trail and a ruin fit" % key)
		for w in f.waysides:
			eq(w.course.validate(), [] as Array[String], "%s %s: sizing rules" % [key, w.kind])
			for k in w.course.links.size():
				check(w.course.measure(k).gap >= 0.3, "%s %s: link %d is a jump" % [key, w.kind, k])
			# The prize is out of reach from the grass.
			var top: float = (w as WaysideHops).ledge.position.y if w is WaysideHops else (w as WaysideRuin).height()
			check(top > 2.2, "%s %s: %.1f m up" % [key, w.kind, top])
		_drop(f)
	WaysideRuin.forced_size = -1


func test_hop_trail_rises_ahead_and_sinks_behind() -> void:
	var f := _field("saltmere", ["hops"])
	var t := f.waysides[0] as WaysideHops
	var n := t.pads.size()
	eq(t.pads.map(func(p): return p.raised).count(true), 2, "two pads up at first")
	check(not t.chest.enabled, "the chest is shut to the grass")
	var b := _body(f)
	for i in n:
		b.global_position = t.pads[i].global_position
		t.tick(0.016, [b])
		eq(t.reached, i, "landed on %d" % i)
		if i + 1 < n:
			check(t.pads[i + 1].raised and not t.pads[i + 1].sinking, "the next one is up")
		if i > 0:
			check(t.pads[i - 1].sinking or not t.pads[i - 1].raised, "the last one goes under")
	b.global_position = t.ledge.global_position
	t.tick(0.016, [b])
	check(t.done and t.chest.enabled, "the ledge opens the chest")
	t.tick(0.016, [b])
	eq(_total(), n * Tuning.WAYSIDE_HOP_PAY + Tuning.WAYSIDE_ALL_BONUS, "each pad once, the bonus once")
	check(f.chests.has(t.chest) and Tuning.DROP_TABLE.has(t.chest.loot_table), "a real chest")
	_drop(f)


func test_a_fall_starts_the_trail_over_and_pays_nothing_twice() -> void:
	var f := _field("saltmere", ["hops"])
	var t := f.waysides[0] as WaysideHops
	var b := _body(f)
	for i in 3:
		b.global_position = t.pads[i].global_position
		t.tick(0.016, [b])
	var was := _total()
	b.global_position = t.pads[2].global_position * Vector3(1, 0, 1) + Vector3(2.0, 0, 0)
	for i in 10:
		t.tick(0.2, [b])
	eq(t.reached, -1, "back to the start")
	check(t.pads.all(func(p): return p.sinking or not p.raised), "all of it goes under first")
	eq(_total(), was, "a fall costs no shards")
	# Standing still too long is a fall as well.
	for p in t.pads:
		p.raised = false
		p.sinking = false
	for i in 12:
		t.tick(0.2, [])
	check(t.pads[0].raised and t.pads[1].raised and not t.pads[2].raised, "the first two come up again")
	b.global_position = t.pads[0].global_position
	for i in 14:
		t.tick(0.2, [b])
	check(t.pads[0].sinking, "a pad does not hold you for ever")
	eq(_total(), was, "the same pad does not pay again")
	_drop(f)


func test_stampede_waits_bolts_and_is_gone() -> void:
	var f := _field("saltmere", ["herd"])
	var h := f.waysides[0] as WaysideHerd
	eq(f.find_children("Herd", "MultiMeshInstance3D", true, false).size(), 1, "the herd is one MultiMesh")
	eq(h._herd.instance_count, Tuning.WAYSIDE_HERD, "all of them")
	var b := _body(f)
	b.global_position = h.path[2] + Vector3(0, 0, Tuning.WAYSIDE_HERD_WAKE + 2.0)
	h.tick(0.1, [b])
	check(not h.running, "they graze until you come near")
	b.global_position = h.path[2] + Vector3(0, 0, Tuning.WAYSIDE_HERD_WAKE - 1.0)
	h.tick(0.016, [b])
	check(h.running and h.started, "they bolt")
	var secs := 0.0
	while not h.over and secs < 30.0:
		h.tick(0.05, [b])
		secs += 0.05
	check(secs > 5.0 and secs < 14.0, "a run of %.1f s" % secs)
	check(not h.done and h.gone.all(func(g): return g), "gone into their burrows, the golden one too")
	_drop(f)


## A plain runner at the player's base pace who sets off a moment late still gets there, but not at once.
func test_the_golden_one_can_be_caught_and_pays_once() -> void:
	for key in KEYS:
		var f := _field(key, ["herd"])
		var h := f.waysides[0] as WaysideHerd
		var b := _body(f)
		var back: Vector3 = (h.path[0] - h.path[4]).normalized()
		b.global_position = h.path[2] + back * (Tuning.WAYSIDE_HERD_WAKE - 0.2)
		var secs := 0.0
		while not h.over and secs < 30.0:
			h.tick(0.02, [b])
			secs += 0.02
			if secs > 0.5 and not h.caught:
				b.global_position = b.global_position.move_toward(h.spot(0), PlayerController.BASE_MOVE_SPEED * 0.02)
		check(h.done and h.caught, "%s: caught" % key)
		check(h._run_t > 2.5, "%s: not before a chase (%.1f s)" % [key, h._run_t])
		check(_paid.count(Tuning.WAYSIDE_GOLD_PAY) == 1, "%s: paid once" % key)
		check(_total() <= Tuning.WAYSIDE_GOLD_PAY + (Tuning.WAYSIDE_HERD - 1) * Tuning.WAYSIDE_HERD_PAY, "%s: each of the others at most once" % key)
		_drop(f)


func test_ruin_cracks_under_you_and_pays_at_the_top() -> void:
	WaysideRuin.forced_size = 0
	var f := _field("saltmere", ["ruin"])
	var r := f.waysides[0] as WaysideRuin
	var b := _body(f)
	for i in r.steps.size():
		var p := r.steps[i]
		p._who = [b]
		b.global_position = p.global_position
		p.advance(0.016)
		r.tick(0.016, [b])
		eq(p.state, "cracking", "step %d cracks" % i)
		p.advance(Tuning.WAYSIDE_RUIN_HOLD * 0.8)
		check(p.solid(), "it holds a moment")
		p.advance(Tuning.WAYSIDE_RUIN_HOLD * 0.3)
		check(not p.solid(), "and falls")
		b.global_position = Vector3(p.global_position.x, 0, p.global_position.z)
		p.advance(Tuning.WAYSIDE_RUIN_BACK + 0.1)
		if i >= 2:   # the hanging ones clear your head, the others wait until you have moved
			check(p.solid() and p.top_y() - p.size.y - p.pillar >= 1.9, "step %d is back over your head" % i)
		else:
			check(not p.solid(), "step %d doesn't grow into you" % i)
	check(not r.done, "nothing is paid on the way")
	b.global_position = Vector3(r.layout.mid.x, 0, r.layout.mid.z)
	r.tick(0.016, [b])
	check(not r.done, "nor from the grass")
	b.global_position = r.crown.global_position
	for i in 3:
		r.tick(0.016, [b])
	check(r.done, "the crown")
	eq(_total(), Tuning.WAYSIDE_RUIN_PAY, "the prize, once")
	_drop(f)
	WaysideRuin.forced_size = -1


func test_every_kind_turns_up_and_pays_less_than_an_event() -> void:
	for key in KEYS:
		var met := {}
		for sd in [5, 8]:   # step 570: two layouts; where the packs and events stand decides how much room a kind finds
			var f := _field(key, [""], 0, sd)
			var s := Wayside.Survey.of(f)
			for i in 20:
				if met.size() == Wayside.KINDS.size() and not sweeping():
					break   # every kind has turned up: more trips can't change that
				for got in Wayside.plan(s, 300 + i):
					met[got.kind] = met.get(got.kind, 0) + 1
			_drop(f)
		if sweeping():
			print("  waysides on 40 trips, %s: %s" % [key, met])
		for kind in Wayside.KINDS:
			check(met.get(kind, 0) >= 1, "%s: %s turns up (%d in 40 trips)" % [key, kind, met.get(kind, 0)])
	check(Tuning.WAYSIDE_RUIN_PAY < BloomSurge.SHARDS and Tuning.WAYSIDE_GOLD_PAY + Tuning.WAYSIDE_HERD < BloomSurge.SHARDS
		and Tuning.WAYSIDE_HOPS.y * Tuning.WAYSIDE_HOP_PAY + Tuning.WAYSIDE_ALL_BONUS < BloomSurge.SHARDS, "small beside a field event")


# --- Chains --------------------------------------------------------------------------------------------

func _finish_some(f: FieldArea) -> WaysideChain:
	for ev in f.events:
		ev.fired = true
		f.finish_event(ev)
		if f.chain:
			return f.chain
	return null


func test_a_chain_leads_to_unexplored_ground_and_reveals_nothing() -> void:
	for key in KEYS:
		var f := _field(key, [""], 1)
		check(f.waysides.is_empty() and f.wayside_spares.size() >= 3, "%s: %d places kept ready, none built" % [key, f.wayside_spares.size()])
		var shown: Array = []
		f.reveal_requested.connect(func(at): shown.append(at))
		f.explored = func(p: Vector3) -> bool: return p.z > f.arrival_point().z - 20.0
		var before := f.wayside_spares.size()
		var c := _finish_some(f)
		check(c != null, "%s: a chain" % key)
		if c == null:
			_drop(f)
			continue
		eq(f.wayside_spares.size(), before - 1, "%s: its place is taken" % key)
		eq(f.waysides, [c.way] as Array[Wayside], "%s: one wayside woken" % key)
		check(not c.way.points().any(func(p): return f.explored.call(p)), "%s: on ground the map hasn't uncovered" % key)
		for p in c.path:
			check(f.walkable(f.layout.cell_of(p).x, f.layout.cell_of(p).y), "%s: the light keeps to ground you can walk" % key)
		# It waits for you, then leads you in.
		var b := _body(f)
		b.global_position = c.path[0] + Vector3(0, 0, 200)
		for i in 60:
			c.tick(0.05, [b])
		check(c.run < 1.0, "%s: it waits" % key)
		var secs := 0.0
		while not c.arrived and secs < 60.0:
			b.global_position = b.global_position.move_toward(c.at_run(c.run), PlayerController.BASE_MOVE_SPEED * 0.05) if secs > 0.0 else c.path[0]
			c.tick(0.05, [b])
			secs += 0.05
			check(Wayside.flat(b.global_position, c.at_run(c.run)) < Tuning.WAYSIDE_CHAIN_AHEAD + 2.0, "never out of sight")
		check(c.arrived, "%s: it gets there" % key)
		check(shown.is_empty(), "%s: nothing revealed" % key)
		_drop(f)


func test_a_chain_never_starts_where_all_is_explored_and_only_sometimes_otherwise() -> void:
	var f := _field("saltmere", [""], 1)
	f.explored = func(_p): return true
	check(_finish_some(f) == null, "nothing left to find, no light")
	_drop(f)
	var none := _field("saltmere", [], 0)
	check(none.wayside_spares.is_empty() and _finish_some(none) == null, "0 never")
	_drop(none)
	# The roll itself, over many trips.
	f = _field("saltmere", [], -1)
	check(not f.wayside_spares.is_empty(), "a usual trip keeps places ready")
	var spares := f.wayside_spares.duplicate()
	var hits := 0
	for i in 200:
		f.rng.seed = i
		f.wayside_spares = spares.duplicate()
		f.chain = null
		var c := WaysideChain.offer(f, f.events[0])
		if c:
			hits += 1
			f.waysides.erase(c.way)
			c.way.free()
			c.free()
	check(hits > 45 and hits < 95, "about one in three (%d of 200)" % hits)
	_drop(f)


func test_a_chained_one_pays_a_little_more() -> void:
	WaysideRuin.forced_size = 0
	var f := _field("saltmere", ["ruin"])
	var r := f.waysides[0] as WaysideRuin
	r.chained = true
	var b := _body(f)
	b.global_position = r.crown.global_position
	r.tick(0.016, [b])
	eq(_total(), Tuning.WAYSIDE_RUIN_PAY + Tuning.WAYSIDE_CHAIN_BONUS, "with the chain's bonus")
	_drop(f)
	WaysideRuin.forced_size = -1
