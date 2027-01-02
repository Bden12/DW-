extends TestCase
## Step 158 (Builds B6, GDD 22): the passive tree framework: paths, climbing costs, the ring, one keystone,
## refunds that never strand a node, respec stones, forms' trees staying active, the save round trip and the
## old Shardkeeper stat purchases coming back as shards.

const T := preload("res://scripts/progression/passive_tree.gd")


func _p(shards := 100000) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = shards
	return p


func _tree() -> PassiveTree:
	return PassiveTrees.for_form(&"cindrel")


func test_data_is_well_formed() -> void:
	for form in PassiveTrees.lineage(&"pyrefang") + PassiveTrees.lineage(&"magmaul") + [&"flarelock", &"ashveil"]:
		_check_shape(PassiveTrees.for_form(form))
	var t := _tree()
	eq(t.start_id, &"start")
	var keys := 0
	for id in t.nodes:
		var n: Dictionary = t.nodes[id]
		check(t.neighbours(id).size() > 0, "%s is joined to the tree" % id)
		check(n.pos.length() <= 1.0001, "%s fits the circle" % id)
		check(Tuning.TREE_COST.has(n.kind) or n.kind == T.START, "%s has a price" % id)
		for st in n.pct:
			check(absf(n.pct[st]) > 0.0 and absf(n.pct[st]) < 0.5, "%s: stat nodes are small %%" % id)
			check(n.pct[st] > 0.0 or n.kind == T.KEY, "%s: only a keystone's drawback takes stats away" % id)
		check(n.kind == T.START or T.effect_text(n) != "", "%s says what it does" % id)
		if n.kind == T.KEY:
			keys += 1
			check(t.nodes[id].pos.length() > 0.95, "keystones sit on the outer ring")
	check(keys >= 2, "a keystone is a choice, so at least two")
	# Reachable from the start.
	var seen := {t.start_id: true}
	var todo: Array = [t.start_id]
	while not todo.is_empty():
		var c: StringName = todo.pop_back()
		for n in t.neighbours(c):
			if not seen.has(n):
				seen[n] = true
				todo.append(n)
	eq(seen.size(), t.nodes.size(), "every node is reachable from the start")


## Step 251 (T3): each form's tree is a web of 34 nodes: 18 small, 12 notable (6 hub, 6 path), 3 keystones, the start.
func _check_shape(t: PassiveTree) -> void:
	var by := {}
	var hubs := {}
	for id in t.nodes:
		by[t.nodes[id].kind] = int(by.get(t.nodes[id].kind, 0)) + 1
		var h := StringName(t.nodes[id].get("hub", &""))
		if h != &"":
			hubs[h] = int(hubs.get(h, 0)) + 1
	eq(t.nodes.size(), 34, "%s has 34 nodes" % t.form_id)
	eq(by.get(T.SMALL), 18, "%s small" % t.form_id)
	eq(by.get(T.NOTABLE), 12, "%s notable" % t.form_id)
	eq(by.get(T.KEY), 3, "%s keystones" % t.form_id)
	eq(hubs.size(), 3, "%s: three hubs" % t.form_id)
	for h in hubs:
		eq(hubs[h], 2, "%s: hub %s is an either/or pair" % [t.form_id, h])
	for id in t.nodes:
		if t.nodes[id].kind == T.SMALL:
			check(not t.nodes[id].pct.is_empty(), "%s: %s keeps a stat share" % [t.form_id, id])
		if t.nodes[id].kind in [T.NOTABLE, T.KEY]:
			var rules := T.node_rules(t.nodes[id])
			check(not rules.is_empty(), "%s: %s is a rule" % [t.form_id, id])
			for r in rules:
				check(r.has("mod") or r.get("trigger", &"") in BuildEvents.ALL, "%s: %s has a real trigger or mod" % [t.form_id, id])
			if t.nodes[id].kind == T.KEY:
				check(rules.size() >= 2 or not t.nodes[id].pct.is_empty(), "%s: %s carries a drawback" % [t.form_id, id])
	# Every path joins both ends: a keystone is reached from two notables, and a hub pair feeds both its paths.
	for id in t.nodes:
		if t.nodes[id].kind == T.KEY:
			eq(t.neighbours(id).size(), 2, "%s: %s joins two paths" % [t.form_id, id])


func test_paths_and_prices() -> void:
	var t := _tree()
	var p := _p()
	check(t.buy_blocker(p, &"ember_claw_0") != "", "the path is not next to anything you own")
	eq(t.buy_blocker(p, &"ember_a"), "", "a hub touches the start")
	eq(t.cost(p, &"ember_a"), int(Tuning.TREE_COST.notable), "base notable price")
	check(t.buy(p, &"ember_a"), "buy the hub")
	check(t.cost(p, &"ember_claw_0") > int(Tuning.TREE_COST.small), "the price climbs with the nodes you own")
	eq(t.buy_blocker(p, &"ember_a"), "already yours")
	check(t.buy_blocker(p, &"ember_b").begins_with("either/or"), "its partner is shut")
	eq(p.shards_banked, 100000 - int(Tuning.TREE_COST.notable))
	eq(t.owned(p)[&"ember_a"], int(Tuning.TREE_COST.notable), "the price paid is remembered")
	var poor := _p(50)
	check(not t.buy(poor, &"ember_a"), "not enough shards")
	eq(poor.shards_banked, 50, "nothing spent")


func test_shards_are_spent_carried_first() -> void:
	var t := _tree()
	var p := _p(0)
	var price := int(Tuning.TREE_COST.notable)
	p.shards_carried = price - 20
	p.shards_banked = 100
	check(t.buy(p, &"ember_a"), "buy the hub")
	eq(p.shards_carried, 0)
	eq(p.shards_banked, 80)


func _buy_ember_road(t: PassiveTree, p: PlayerProgress) -> void:
	for id in [&"ember_a", &"ember_claw_0", &"ember_claw_1", &"ember_claw_2"]:
		check(t.buy(p, id), "buy %s" % id)


func test_keystone_needs_the_ring_and_only_one() -> void:
	var t := _tree()
	var p := _p()
	Ordeals.win(p, &"saltmere", false)   # step 571: a keystone also asks for an Ordeal won (test_step571 has that rule)
	for id in [&"ember_a", &"ember_claw_0", &"ember_claw_1", &"ember_claw_2", &"ember_claw_3"]:
		check(t.buy(p, id), "buy %s" % id)
	for id in t.owned(p):
		t.owned(p)[id] = 1   # pretend the spend was low: the ring is about shards spent
	check(t.buy_blocker(p, &"key_0").contains("spend"), "the ring needs shards spent in this tree")
	t.owned(p)[&"ember_claw_3"] = Tuning.TREE_RING_SPEND
	eq(t.buy_blocker(p, &"key_0"), "", "the keystone opens once the ring is spent")
	check(t.buy(p, &"key_0"), "buy the keystone")
	for id in [&"claw_a", &"claw_spark_0", &"claw_spark_1", &"claw_spark_2", &"claw_spark_3"]:
		check(t.buy(p, id), "buy %s" % id)
	check(t.buy_blocker(p, &"key_1").contains("one keystone"), "one keystone per tree")
	check(t.refund(p, &"key_0") > 0, "the keystone can be given up")
	check(t.buy(p, &"key_1"), "after giving the first up, the other can be bought")


func test_refund_is_70_percent_and_never_strands() -> void:
	var t := _tree()
	var p := _p()
	_buy_ember_road(t, p)
	var paid: int = t.owned(p)[&"ember_a"]
	check(t.refund_blocker(p, &"ember_a") != "", "the path hangs off the hub: can't give it up first")
	eq(t.refund(p, &"ember_a"), -1)
	var before := p.shards_banked
	var fh: int = t.owned(p)[&"ember_claw_2"]
	eq(t.refund(p, &"ember_claw_2"), floori(fh * 0.7), "70% of what you paid")
	eq(p.shards_banked, before + floori(fh * 0.7))
	check(not t.owned(p).has(&"ember_claw_2"), "gone from the tree")
	eq(t.refund_blocker(p, &"ember_claw_1"), "")
	check(paid > 0, "paid > 0")
	eq(t.refund_blocker(p, &"claw_a"), "you don't own it")


func test_a_refund_can_not_drop_a_keystone_below_its_spend() -> void:
	var t := _tree()
	var p := _p()
	# ring + 25 shards in the tree: taking the 95-shard leaf would leave the keystone under its ring spend.
	var set := {&"ember_a": 5, &"ember_claw_0": 5, &"ember_claw_1": 5, &"ember_claw_2": 5, &"ember_claw_3": 5,
		&"key_0": t.ring_spend - 100, &"claw_a": 95}
	p.tree_nodes[&"cindrel"] = set
	check(t.refund_blocker(p, &"claw_a") != "", "giving it up would leave the keystone under its spend")
	set[&"ember_claw_3"] = 100   # with enough spent elsewhere the same leaf may go
	eq(t.refund_blocker(p, &"claw_a"), "", "enough left over")


func test_respec_stone_refunds_a_whole_tree_in_full() -> void:
	var t := _tree()
	var p := _p()
	_buy_ember_road(t, p)
	var spent := t.spent(p)
	check(spent > 0, "spent > 0")
	eq(t.respec_blocker(p), "needs a respec stone")
	eq(t.respec(p), -1)
	p.items_held[T.RESPEC_ITEM] = 2
	var before := p.shards_banked
	eq(t.respec(p), spent)
	eq(p.shards_banked, before + spent, "full refund")
	eq(T.respec_stones(p), 1, "one stone used")
	check(t.owned(p).is_empty(), "t.owned(p).is_empty()")
	eq(t.respec_blocker(p), "nothing to refund here")


func test_respec_stones_come_from_goals() -> void:
	var p := _p()
	p.kills[&"crown_broken"] = 1
	check(Goals.claim(p, &"crown"), "the crown goal pays out")
	eq(T.respec_stones(p), 1)
	check(Goals.reward_text(Goals.find(&"crown")).contains("respec stone"), "Goals.reward_text(Goals.find(&crown)).contains(respec stone)")


func test_stats_and_rules_come_from_owned_nodes() -> void:
	var t := _tree()
	var p := _p()
	near(T.stat_pct(p).hp, 0.0)
	check(t.buy(p, &"ember_a"), "buy the hub")
	check(t.buy(p, &"ember_claw_0"), "a small with a themed modifier")
	check(t.buy(p, &"ember_claw_1"), "a plain stat small")
	near(T.stat_pct(p).hp, 0.04)
	near(T.stat_pct(p).defense, 0.04)
	var base := StatBlock.make(100, 50, 10, 10, 10, 10, 10)
	near(p.equipment.total_stats(base, T.stat_pct(p)).hp, 104.0)
	near(p.equipment.total_stats(base).hp, 100.0, 0.001, "no extra % without trees")
	var rules := T.rules(p)
	eq(rules.size(), 2, "the hub's rule and the small's modifier")
	eq(rules[0].source, T.SOURCE)
	eq(rules[0].trigger, BuildEvents.TAKEN)
	eq(rules[1].mod, BuildEvents.MOD_DMG_TAKEN)
	check(t.nodes[&"ember_a"].rule.get("source") == null, "the tree's own data is not edited")


func test_a_tree_rule_fires_through_the_bus() -> void:
	var t := _tree()
	var p := _p()
	for id in [&"ember_a", &"ember_claw_0", &"ember_claw_1"]:
		t.buy(p, id)
	var bus := BuildEvents.new()
	for r in T.rules(p):
		bus.add_rule(r)
	eq(bus.rules.size(), 2)
	bus.clear_source(T.SOURCE)
	eq(bus.rules.size(), 0, "tree rules sit under one source, so a refund can drop them")


func test_earlier_forms_trees_stay_active() -> void:
	eq(PassiveTrees.lineage(&"cindrel"), [&"cindrel"] as Array[StringName])
	eq(PassiveTrees.lineage(&"pyrefang"), [&"cindrel", &"pyrefang"] as Array[StringName])
	eq(PassiveTrees.lineage(&"magmaul"), [&"cindrel", &"magmaul"] as Array[StringName])
	var p := _p()
	check(_tree().buy(p, &"ember_a"), "buy the hub")
	check(_tree().buy(p, &"ember_claw_0"), "a path")
	check(_tree().buy(p, &"ember_claw_1"), "a stat")
	p.form_id = &"pyrefang"
	near(T.stat_pct(p).hp, 0.04, 0.0001, "the Cindrel tree still counts after evolving")
	eq(PassiveTrees.trees_for(p).size(), 2, "Cindrel's tree and Pyrefang's")
	check(_tree().buy(p, &"ember_claw_2"), "and stays open to buy (step 576)")


func test_save_round_trip_and_defaults() -> void:
	var t := _tree()
	var p := _p()
	_buy_ember_road(t, p)
	p.items_held[T.RESPEC_ITEM] = 2
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.tree_nodes[&"cindrel"], p.tree_nodes[&"cindrel"], "nodes and what was paid survive a save")
	eq(q.shards_banked, p.shards_banked, "no refund for a save that is already aware")
	eq(T.respec_stones(q), 2)
	# A save with no tree fields at all (made before this step) loads empty.
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("passive_trees")
	check(SaveService.from_dict(d).tree_nodes.is_empty(), "SaveService.from_dict(d).tree_nodes.is_empty()")


func test_old_stat_purchases_come_back_as_shards() -> void:
	var old := SaveService.to_dict(PlayerProgress.new())
	old.erase("tree_aware")
	old["shards_banked"] = 50
	old["stat_buys"] = {str(Enums.Stat.STR): 3, str(Enums.Stat.HP): 1}
	old["bought_stats"] = {str(Enums.Stat.STR): 3.0, str(Enums.Stat.HP): 10.0}
	var expect := Shardkeeper.stat_cost(0) + Shardkeeper.stat_cost(1) + Shardkeeper.stat_cost(2) + Shardkeeper.stat_cost(0)
	eq(expect, 20 + 57 + 104 + 20, "20, 57, 104 for STR and 20 for HP")
	var p := SaveService.from_dict(old)
	eq(p.shards_banked, 50 + expect, "every shard spent there is back, in full")
	near(p.bought_stats.strength, 0.0, 0.0001, "the bought stats are gone: the trees replace them")
	# Saving then loading again never refunds twice.
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.shards_banked, p.shards_banked)


func test_a_node_dropped_by_a_later_version_is_refunded() -> void:
	var d := SaveService.to_dict(PlayerProgress.new())
	d["passive_trees"] = {"cindrel": {"ember_a": 120, "gone_node": 1000}, "lost_form": {"x": 200}}
	var p := SaveService.from_dict(d)
	eq(p.tree_nodes[&"cindrel"].keys(), [&"ember_a"])
	eq(p.shards_banked, 700 + 140, "70% of the nodes that no longer exist come back")


func test_menu_pages_list_and_act() -> void:
	var p := _p()
	var menu := MenuScreen.new()
	var player := PlayerController.new()
	player.progress = p
	var trees := GameMenus._trees_page(menu, player)
	check(trees.size() >= 2, "a tree row and the respec stones")
	var rows := GameMenus._tree_page(menu, player, _tree())
	var buyable := rows.filter(func(r): return not r.get("disabled", false))
	check(buyable.size() >= 3, "the nodes next to the start are on offer")
	check(rows.any(func(r): return r.tag == "LOCKED"), "far nodes say LOCKED in words")
	player.free()
	menu.free()


func test_every_tree_rule_uses_an_effect_the_bus_runs() -> void:
	var kinds := ["apply_status", "buff_self", "heal", "mp", "damage_buff", "barrier", "extra_strike", "nova", "reflect",
		"timed_mod", "dmg_stack", "detonate", "push", "focus", "crit_window", "spread_status", "next_spell"]
	var mods := []
	var consts: Dictionary = (load("res://scripts/combat/build_events.gd") as GDScript).get_script_constant_map()
	for c in consts:
		if str(c).begins_with("MOD_") or str(c).begins_with("LOCK_"):
			mods.append(consts[c])
	var conds := ["enemy_has", "boss", "elite_or_boss", "unblocked", "hp_below", "hp_above", "enemy_hp_below", "stacks_on_you",
		"self_has", "enemy_full_hp", "has_barrier", "enemy_stunned", "charging", "charged", "near", "status_is", "gun", "aimed", "aiming", "shot_first", "enemy_within", "enemy_beyond", "mp_above", "mp_below", "by_spell"]
	for form in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var t := PassiveTrees.for_form(form)
		for id in t.nodes:
			for r in T.node_rules(t.nodes[id]):
				if r.has("mod"):
					check(r.mod in mods, "%s/%s modifier %s is one the hooks read" % [form, id, r.mod])
				else:
					check(r.effect.kind in kinds, "%s/%s effect %s" % [form, id, r.effect.kind])
				for c in r.get("conds", []):
					check(c.k in conds, "%s/%s condition %s" % [form, id, c.k])


## Step 251 (T3): every form-tree node has its own name, and none repeats a trait, an ascendancy node, an element-tree
## node or a trigger chip (the camp shows them side by side).
func test_names_are_unique_and_clear_of_other_systems() -> void:
	var others := {}
	for form in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var sig := FormTraits.signature(form)
		if not sig.is_empty():
			others[sig.name.to_lower()] = "trait"
		for m in FormTraits.minors(form):
			others[m.name.to_lower()] = "minor trait"
		var asc := Ascendancy.tree_for(form)
		if asc != null:
			for id in asc.nodes:
				others[asc.nodes[id].name.to_lower()] = "ascendancy"
	for el in ElementTrees.ORDER:
		var et := ElementTrees.tree(el)
		for id in et.nodes:
			others[et.nodes[id].name.to_lower()] = "element tree"
	for key in Tuning.TRIGGER_CHIPS:
		others[str(Tuning.TRIGGER_CHIPS[key].name).to_lower()] = "chip"
	var seen := {}
	for form in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var t := PassiveTrees.for_form(form)
		for id in t.nodes:
			if id == t.start_id:
				continue
			var n := str(t.nodes[id].name).to_lower()
			check(not seen.has(n), "%s is unique across the form trees" % t.nodes[id].name)
			check(not others.has(n), "%s clashes with a %s" % [t.nodes[id].name, others.get(n, "")])
			seen[n] = true


## Step 203: a keystone bought under the old, lower ring spend stays refundable around (grandfathered).
func test_old_keystone_under_new_ring_spend() -> void:
	var t := _tree()
	var p := _p()
	var key: StringName = &""
	for id in t.nodes:
		if t.nodes[id].kind == T.KEY:
			key = id
			break
	# Shortest path start -> key.
	var prev := {t.start_id: null}
	var todo: Array = [t.start_id]
	while not todo.is_empty() and not prev.has(key):
		var cur = todo.pop_front()
		for n in t.neighbours(cur):
			if not prev.has(n):
				prev[n] = cur
				todo.append(n)
	var path: Array = []
	var at = key
	while at != t.start_id:
		path.push_front(at)
		at = prev[at]
	var held := {}
	for id in path:
		held[id] = 100   # old prices: far under today's ring spend
	var extra: StringName = &""
	for n in t.neighbours(t.start_id):
		if not held.has(n) and not t.hub_partners(path[0]).has(n):   # not the hub's own either/or partner: it joins the path too
			extra = n
			break
	held[extra] = 100
	p.tree_nodes[t.form_id] = held
	check(t._legal(held, held) == false, "setup: under today's ring spend")
	eq(t.refund_blocker(p, extra), "", "a side node can still be refunded")
	if path.size() > 1:
		check(t.refund_blocker(p, path[0]) != "", "the keystone's path still can't be cut")
