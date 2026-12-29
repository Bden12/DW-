extends TestCase
## Step 170 (Builds B7, GDD 22): ascendancy points from feats, spending limits, respec, signature and minor traits,
## the shrine pick, and the save round trip (old saves too).


func _p(form: StringName = &"pyrefang") -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = form
	return p


func _do_feat(p: PlayerProgress, i: int) -> void:
	var f: Dictionary = Ascendancy.FEATS[i]
	if f.has("kill"):
		p.kills[f.kill] = 1
		return
	var g := Goals.find(f.goal)
	match g.kind:
		"count": p.kills[g.key] = maxi(int(g.need), 1)
		"clear_mode":
			var r: Dictionary = p.dungeon_records.get(g.key, {"best_time": 99999.0, "best_mode": 0})
			r["best_mode"] = int(g.need) - 1
			p.dungeon_records[g.key] = r
		"clear_under":
			var r2: Dictionary = p.dungeon_records.get(g.key, {"best_time": 99999.0, "best_mode": 0})
			r2["best_time"] = float(g.need) - 1.0
			p.dungeon_records[g.key] = r2


func test_each_feat_earns_a_point_and_the_cap_holds() -> void:
	var p := _p()
	eq(Ascendancy.earned(p), 0)
	for i in Ascendancy.FEATS.size():
		_do_feat(p, i)
		check(Ascendancy.feat_done(p, Ascendancy.FEATS[i]), "feat %s counts once done" % Ascendancy.FEATS[i].id)
		eq(Ascendancy.earned(p), mini(i + 1, Ascendancy.MAX_POINTS), "points after feat %d" % i)
	check(Ascendancy.FEATS.size() > Ascendancy.MAX_POINTS, "more feats than points")


func test_trees_are_ten_nodes_and_names_are_new() -> void:
	var seen := {}
	for form in [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var t := Ascendancy.tree_for(form)
		eq(t.nodes.size(), 11, "start + 10 nodes")
		for id in t.nodes:
			var n: Dictionary = t.nodes[id]
			if n.kind == PassiveTree.START:
				continue
			check(t.neighbours(id).size() > 0, "%s joined" % id)
			check(n.rule.is_empty() or n.rule.has("mod") or n.rule.trigger in BuildEvents.ALL, "%s real trigger" % id)
			check(not n.rule.is_empty() or not n.pct.is_empty(), "%s does something" % id)
			seen[n.name] = true
	for f in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var tr := PassiveTrees.for_form(f)
		for id in tr.nodes:
			if tr.nodes[id].kind in [PassiveTree.NOTABLE, PassiveTree.KEY]:
				check(not seen.has(tr.nodes[id].name), "ascendancy name %s is new" % tr.nodes[id].name)
		check(not FormTraits.signature(f).is_empty(), "signature for %s" % f)
		check(not seen.has(FormTraits.signature(f).name), "trait name new")
		for m in FormTraits.minors(f):
			check(not seen.has(m.name), "minor name %s new" % m.name)


func test_spending_limits_and_paths() -> void:
	var p := _p()
	check(Ascendancy.buy_blocker(p, &"pyrefang", &"pa1") != "", "no points yet")
	for i in 3:
		_do_feat(p, i)
	eq(Ascendancy.buy_blocker(p, &"pyrefang", &"pa2"), "take a node next to one you own" if Ascendancy.points_left(p, &"pyrefang") > 0 else "x")
	check(Ascendancy.buy(p, &"pyrefang", &"pa1"), "first node touches the start")
	check(Ascendancy.buy(p, &"pyrefang", &"pa2"), "ok")
	check(Ascendancy.buy(p, &"pyrefang", &"pb1"), "ok")
	eq(Ascendancy.points_left(p, &"pyrefang"), 0)
	check(not Ascendancy.buy(p, &"pyrefang", &"pa3"), "out of points")
	check(not Ascendancy.buy(p, &"pyrefang", &"pa1"), "not twice")
	for i in range(3, Ascendancy.FEATS.size()):   # step 571: eight feats, the boss kills are gone
		_do_feat(p, i)
	for id in [&"pa3", &"pb2", &"pb3"]:
		check(Ascendancy.buy(p, &"pyrefang", id), "buy %s" % id)
	eq(Ascendancy.spent(p, &"pyrefang"), 6)
	check(not Ascendancy.buy(p, &"pyrefang", &"pcap"), "six is the most, so the capstone stays out of reach")
	eq(Ascendancy.points_left(p, &"pyrefang"), 0)


func test_respec_gives_points_back_not_shards() -> void:
	var p := _p()
	for i in 2:
		_do_feat(p, i)
	Ascendancy.buy(p, &"pyrefang", &"pa1")
	Ascendancy.buy(p, &"pyrefang", &"pa2")
	p.shards_banked = 77
	check(Ascendancy.respec(p, &"pyrefang") == -1, "needs a stone")
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	eq(Ascendancy.respec(p, &"pyrefang"), 2)
	eq(p.shards_banked, 77, "no shards change hands")
	eq(Ascendancy.points_left(p, &"pyrefang"), 2)
	eq(PassiveTree.respec_stones(p), 0)
	check(Ascendancy.rules(p).is_empty(), "ok")


func test_nodes_feed_stats_and_rules() -> void:
	var p := _p()
	_do_feat(p, 0)
	Ascendancy.buy(p, &"pyrefang", &"pa1")
	near(PassiveTree.stat_pct(p).get_stat(Enums.Stat.SPD), 0.08, 0.0001)
	_do_feat(p, 1)
	Ascendancy.buy(p, &"pyrefang", &"pa2")
	var r := Ascendancy.rules(p)
	eq(r.size(), 1)
	eq(r[0].source, Ascendancy.SOURCE)


func test_signature_and_minor_traits() -> void:
	var p := _p(&"magmaul")
	eq(FormTraits.rules(p).size(), 2, "cindrel + magmaul signatures")
	eq(FormTraits.pending(p), [&"magmaul"], "only evolved forms pick")
	check(FormTraits.pick(p, &"magmaul", &"tremor"), "ok")
	check(not FormTraits.pick(p, &"magmaul", &"slag_plate"), "permanent")
	check(not FormTraits.pick(p, &"pyrefang", &"keen_nose"), "not in your line")
	check(not FormTraits.pick(_p(&"cindrel"), &"cindrel", &"x"), "cindrel has no pool")
	eq(FormTraits.rules(p).size(), 3)
	for r in FormTraits.rules(p):
		eq(r.source, FormTraits.SOURCE)
	eq(FormTraits.pending(p), [])


func test_stun_trigger_and_extend_status_run() -> void:
	check(BuildEvents.STUN in BuildEvents.ALL, "ok")
	var se := StatusEffects.new()
	se.apply(Enums.Status.BURN, 10.0, 0.0, false)
	var before := se.time_left(Enums.Status.BURN)
	check(se.extend(Enums.Status.BURN, 2.0), "ok")
	near(se.time_left(Enums.Status.BURN), before + 2.0, 0.001)
	check(not se.extend(Enums.Status.BLEED, 2.0), "nothing to extend")


func test_save_round_trip_and_old_saves() -> void:
	var p := _p()
	for i in 4:
		_do_feat(p, i)
	Ascendancy.buy(p, &"pyrefang", &"pa1")
	Ascendancy.buy(p, &"pyrefang", &"pa2")
	FormTraits.pick(p, &"pyrefang", &"hunters_rest")
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	var q := SaveService.from_dict(d)
	eq(Ascendancy.owned(q, &"pyrefang"), [&"pa1", &"pa2"])
	eq(FormTraits.picked(q, &"pyrefang"), &"hunters_rest")
	eq(Ascendancy.earned(q), 4)
	# An old save: no new keys, feats already done, no pick yet.
	d.erase("ascendancy")
	d.erase("minor_traits")
	d.erase("ascendancy_earned")
	var o := SaveService.from_dict(d)
	eq(Ascendancy.earned(o), 4, "feats already done give their points")
	eq(Ascendancy.spent(o, &"pyrefang"), 0)
	eq(FormTraits.pending(o), [&"pyrefang"], "an evolved save picks at its next shrine visit")
	# Junk ids are dropped.
	d["ascendancy"] = {"pyrefang": ["pa1", "nope"], "gone_form": ["x"]}
	d["minor_traits"] = {"pyrefang": "nope"}
	var j := SaveService.from_dict(d)
	eq(Ascendancy.owned(j, &"pyrefang"), [&"pa1"])
	eq(FormTraits.picked(j, &"pyrefang"), &"")
