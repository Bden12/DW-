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
	for form in PassiveTrees.lineage(&"pyrefang") + PassiveTrees.lineage(&"magmaul"):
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
			check(n.pct[st] > 0.0 and n.pct[st] < 0.5, "%s: stat nodes are small %%" % id)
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


## B7: each form's tree is 35 nodes: 20 small, 10 notable, 4 keystones and the start.
func _check_shape(t: PassiveTree) -> void:
	var by := {}
	for id in t.nodes:
		by[t.nodes[id].kind] = int(by.get(t.nodes[id].kind, 0)) + 1
	eq(t.nodes.size(), 35, "%s has 35 nodes" % t.form_id)
	eq(by.get(T.SMALL), 20, "%s small" % t.form_id)
	eq(by.get(T.NOTABLE), 10, "%s notable" % t.form_id)
	eq(by.get(T.KEY), 4, "%s keystones" % t.form_id)
	for id in t.nodes:
		if t.nodes[id].kind != T.SMALL and t.nodes[id].kind != T.START:
			check(not t.nodes[id].rule.is_empty(), "%s: %s is a rule" % [t.form_id, id])
			check(t.nodes[id].rule.get("trigger", &"") in BuildEvents.ALL, "%s: %s has a real trigger" % [t.form_id, id])


func test_paths_and_prices() -> void:
	var t := _tree()
	var p := _p()
	check(t.buy_blocker(p, &"ember1") != "", "ember1 is not next to anything you own")
	eq(t.buy_blocker(p, &"ember0"), "", "ember0 touches the start")
	eq(t.cost(p, &"ember0"), int(Tuning.TREE_COST.small), "base small price")
	check(t.buy(p, &"ember0"), "t.buy(p, &hp1)")
	check(t.cost(p, &"ember1") > int(Tuning.TREE_COST.small), "the price climbs with the nodes you own")
	eq(t.buy_blocker(p, &"ember0"), "already yours")
	eq(p.shards_banked, 100000 - int(Tuning.TREE_COST.small))
	eq(t.owned(p)[&"ember0"], int(Tuning.TREE_COST.small), "the price paid is remembered")
	var poor := _p(50)
	check(not t.buy(poor, &"ember0"), "not enough shards")
	eq(poor.shards_banked, 50, "nothing spent")


func test_shards_are_spent_carried_first() -> void:
	var t := _tree()
	var p := _p(0)
	var price := int(Tuning.TREE_COST.small)
	p.shards_carried = price - 20
	p.shards_banked = 100
	check(t.buy(p, &"ember0"), "t.buy(p, &hp1)")
	eq(p.shards_carried, 0)
	eq(p.shards_banked, 80)


func _buy_ember_road(t: PassiveTree, p: PlayerProgress) -> void:
	for id in [&"ember0", &"ember1", &"ember2"]:
		check(t.buy(p, id), "buy %s" % id)


func test_keystone_needs_the_ring_and_only_one() -> void:
	var t := _tree()
	var p := _p()
	for i in 6:
		check(t.buy(p, StringName("ember%d" % i)), "buy ember%d" % i)
	for id in t.owned(p):
		t.owned(p)[id] = 1   # pretend the spend was low: the ring is about shards spent
	check(t.buy_blocker(p, &"ember6").contains("spend"), "the ring needs shards spent in this tree")
	t.owned(p)[&"ember5"] = Tuning.TREE_RING_SPEND
	eq(t.buy_blocker(p, &"ember6"), "", "the keystone opens once the ring is spent")
	check(t.buy(p, &"ember6"), "buy the keystone")
	for i in 6:
		check(t.buy(p, StringName("claw%d" % i)), "buy claw%d" % i)
	check(t.buy_blocker(p, &"claw6").contains("one keystone"), "one keystone per tree")
	check(t.refund(p, &"ember6") > 0, "the keystone can be given up")
	check(t.buy(p, &"claw6"), "after giving the first up, the other can be bought")


func test_refund_is_70_percent_and_never_strands() -> void:
	var t := _tree()
	var p := _p()
	_buy_ember_road(t, p)
	var paid: int = t.owned(p)[&"ember0"]
	check(t.refund_blocker(p, &"ember0") != "", "ember1 hangs off hp1: can't give hp1 up first")
	eq(t.refund(p, &"ember0"), -1)
	var before := p.shards_banked
	var fh: int = t.owned(p)[&"ember2"]
	eq(t.refund(p, &"ember2"), floori(fh * 0.7), "70% of what you paid")
	eq(p.shards_banked, before + floori(fh * 0.7))
	check(not t.owned(p).has(&"ember2"), "not t.owned(p).has(&fire_heal)")
	eq(t.refund_blocker(p, &"ember1"), "")
	check(paid > 0, "paid > 0")
	eq(t.refund_blocker(p, &"hide0"), "you don't own it")


func test_a_refund_can_not_drop_a_keystone_below_its_spend() -> void:
	var t := _tree()
	var p := _p()
	# ring + 25 shards in the tree: taking the 95-shard leaf would leave the keystone under its ring spend.
	var set := {&"ember0": 5, &"ember1": 5, &"ember2": 5, &"ember3": 5, &"ember4": 5, &"ember5": 5,
		&"ember6": t.ring_spend - 100, &"claw0": 95}
	p.tree_nodes[&"cindrel"] = set
	check(t.refund_blocker(p, &"claw0") != "", "giving it up would leave the keystone under its spend")
	set[&"ember5"] = 100   # with enough spent elsewhere the same leaf may go
	eq(t.refund_blocker(p, &"claw0"), "", "enough left over")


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
	check(t.buy(p, &"ember0"), "t.buy(p, &hp1)")
	near(T.stat_pct(p).hp, 0.04)
	check(T.rules(p).is_empty(), "small nodes carry no rule")
	var base := StatBlock.make(100, 50, 10, 10, 10, 10, 10)
	near(p.equipment.total_stats(base, T.stat_pct(p)).hp, 104.0)
	near(p.equipment.total_stats(base).hp, 100.0, 0.001, "no extra % without trees")
	check(t.buy(p, &"ember1"), "t.buy(p, &hp2)")
	check(t.buy(p, &"ember2"), "t.buy(p, &fire_heal)")
	var rules := T.rules(p)
	eq(rules.size(), 1)
	eq(rules[0].source, T.SOURCE)
	eq(rules[0].trigger, BuildEvents.KILL)
	check(t.nodes[&"ember2"].rule.get("source") == null, "the tree's own data is not edited")


func test_a_tree_rule_fires_through_the_bus() -> void:
	var t := _tree()
	var p := _p()
	for id in [&"ember0", &"ember1", &"ember2"]:
		t.buy(p, id)
	var bus := BuildEvents.new()
	for r in T.rules(p):
		bus.add_rule(r)
	eq(bus.rules.size(), 1)
	bus.clear_source(T.SOURCE)
	eq(bus.rules.size(), 0, "tree rules sit under one source, so a refund can drop them")


func test_earlier_forms_trees_stay_active() -> void:
	eq(PassiveTrees.lineage(&"cindrel"), [&"cindrel"] as Array[StringName])
	eq(PassiveTrees.lineage(&"pyrefang"), [&"cindrel", &"pyrefang"] as Array[StringName])
	eq(PassiveTrees.lineage(&"magmaul"), [&"cindrel", &"magmaul"] as Array[StringName])
	var p := _p()
	check(_tree().buy(p, &"ember0"), "_tree().buy(p, &hp1)")
	p.form_id = &"pyrefang"
	near(T.stat_pct(p).hp, 0.04, 0.0001, "the Cindrel tree still counts after evolving")
	eq(PassiveTrees.trees_for(p).size(), 2, "Cindrel's tree and Pyrefang's")
	check(not _tree().buy(p, &"ember1"), "but is locked: nothing more is bought there (step 241)")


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
	d["passive_trees"] = {"cindrel": {"ember0": 120, "gone_node": 1000}, "lost_form": {"x": 200}}
	var p := SaveService.from_dict(d)
	eq(p.tree_nodes[&"cindrel"].keys(), [&"ember0"])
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
	var kinds := ["apply_status", "buff_self", "heal", "mp", "damage_buff", "barrier", "extra_strike"]
	for form in [&"cindrel", &"pyrefang", &"magmaul"]:
		var t := PassiveTrees.for_form(form)
		for id in t.nodes:
			var r: Dictionary = t.nodes[id].rule
			if not r.is_empty():
				check(r.effect.kind in kinds, "%s/%s effect %s" % [form, id, r.effect.kind])
				for c in r.get("conds", []):
					check(c.k in ["enemy_has", "boss", "elite", "unblocked", "hp_below", "hp_above", "enemy_hp_below", "stacks_on_you"], "%s/%s condition" % [form, id])


func test_later_trees_do_not_repeat_earlier_ones() -> void:
	# GDD 22 research: old trees stay active, so a later tree's notables must not copy an earlier one's.
	var seen := {}
	for form in [&"cindrel", &"pyrefang", &"magmaul"]:
		var t := PassiveTrees.for_form(form)
		for id in t.nodes:
			if t.nodes[id].kind in [T.NOTABLE, T.KEY]:
				var n: String = t.nodes[id].name
				check(not seen.has(n), "%s is unique" % n)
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
		if not held.has(n):
			extra = n
			break
	held[extra] = 100
	p.tree_nodes[t.form_id] = held
	check(t._legal(held, held) == false, "setup: under today's ring spend")
	eq(t.refund_blocker(p, extra), "", "a side node can still be refunded")
	if path.size() > 1:
		check(t.refund_blocker(p, path[0]) != "", "the keystone's path still can't be cut")
