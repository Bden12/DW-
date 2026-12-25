class_name PassiveTree
extends RefCounted
## Step 158 (Builds B6, GDD 22 Passive trees; content in step 164): one tree per form, bought with shards. The data format and
## every rule live here; the content (which nodes a form has) is `PassiveTrees` (B7 fills it).
##
## A node is plain data: {"id", "name", "kind": start|small|notable|key, "pos": Vector2 (-1..1, the start in
## the middle, keystones on the outer ring), "links": [ids], "pct": {Enums.Stat: share}, "rule": a BuildEvents
## rule or {}, "text": one line}. Links are written one way and read both ways.
## Rules (all numbers in Tuning "Passive trees"):
##  - you buy a node next to one you own (the free start counts); a keystone also needs `ring_spend` shards
##    spent in this tree, and only one keystone at a time;
##  - the price climbs with the nodes you already own in the tree;
##  - refunding a node returns Tuning.TREE_REFUND of what it cost, only if every node left still joins the
##    start and every keystone still has its spend (a refund never strands a deeper node);
##  - a respec stone refunds a whole tree in full.
## What the player owns is `PlayerProgress.tree_nodes`: form id -> {node id: shards paid}.
## Step 241 (tree rework T2, docs/PLAN-tree-rework.md):
##  - a node may carry "hub": a group id. Nodes of one hub are an either/or pair: owning one blocks the others, and
##    `swap_hub` trades the owned one for its partner at camp for gold (Tuning.TREE_HUB_SWAP_FEE), keeping its price;
##  - "rule" may be one BuildEvents rule or an Array of them (a keystone with its drawback: a mod and a lock);
##  - a form's tree LOCKS when you evolve past it: owned nodes keep working, nothing more is bought or swapped there
##    (refunds and respec stones still work). Element trees never lock.

const START := &"start"
const SMALL := &"small"
const NOTABLE := &"notable"
const KEY := &"key"
const SOURCE := &"tree"
const RESPEC_ITEM := &"respec_stone"

var form_id: StringName = &""
var display_name := ""
var start_id: StringName = &""
var ring_spend := 0
var nodes: Dictionary = {}     ## id -> node dict
var _adj: Dictionary = {}      ## id -> [ids], both ways


static func make(p_form: StringName, p_name: String, p_ring_spend: int, list: Array) -> PassiveTree:
	var t := PassiveTree.new()
	t.form_id = p_form
	t.display_name = p_name
	t.ring_spend = p_ring_spend
	for n in list:
		n["id"] = StringName(n.id)
		n["links"] = (n.get("links", []) as Array).map(func(l): return StringName(l))
		n["pct"] = n.get("pct", {})
		n["rule"] = n.get("rule", {})
		t.nodes[n.id] = n
		if n.kind == START:
			t.start_id = n.id
	for id in t.nodes:
		t._adj[id] = []
	for id in t.nodes:
		for l in t.nodes[id].links:
			if t.nodes.has(l):
				t._adj[id].append(l)
				t._adj[l].append(id)
	return t


static func node(id: StringName, label: String, kind: StringName, pos: Vector2, links: Array, text: String,
		pct: Dictionary = {}, rule = {}) -> Dictionary:   # step 241: rule may be an Array of rules
	return {"id": id, "name": label, "kind": kind, "pos": pos, "links": links, "text": text, "pct": pct, "rule": rule}


func neighbours(id: StringName) -> Array:
	return _adj.get(id, [])


# --- What is owned --------------------------------------------------------------------------

static func held(p: PlayerProgress, form: StringName) -> Dictionary:
	return p.tree_nodes.get(form, {})


func owned(p: PlayerProgress) -> Dictionary:
	return held(p, form_id)


func is_owned(p: PlayerProgress, id: StringName) -> bool:
	return id == start_id or owned(p).has(id)


## Shards paid for the nodes you own here, net of refunds.
func spent(p: PlayerProgress) -> int:
	var s := 0
	for id in owned(p):
		s += int(owned(p)[id])
	return s


func keystone_owned(p: PlayerProgress) -> StringName:
	for id in owned(p):
		if nodes.has(id) and nodes[id].kind == KEY:
			return id
	return &""


# --- Buying ---------------------------------------------------------------------------------

## What the next node costs: the kind's base price, climbing with the nodes you own in this tree.
func cost(p: PlayerProgress, id: StringName) -> int:
	var base: float = Tuning.TREE_COST[nodes[id].kind]
	return maxi(5, roundi(base * (1.0 + Tuning.TREE_CLIMB * owned(p).size()) / 5.0) * 5)


## Why a node can't be bought now ("" = it can).
func buy_blocker(p: PlayerProgress, id: StringName) -> String:
	if not nodes.has(id):
		return "no such node"
	if is_owned(p, id):
		return "already yours"
	if p.challenge != null and p.challenge.tree_blocker() != "":   # step 545
		return p.challenge.tree_blocker()
	if is_locked(p):
		return "locked: you evolved past this form"
	var rival := hub_owned(p, nodes[id].get("hub", &""))
	if rival != &"":
		return "either/or: swap %s at camp instead" % nodes[rival].name
	var near := false
	for n in neighbours(id):
		near = near or is_owned(p, n)
	if not near:
		return "buy next to a node you own"
	var n: Dictionary = nodes[id]
	if n.kind == KEY:
		var other := keystone_owned(p)
		if other != &"":
			return "one keystone per tree: refund %s first" % nodes[other].name
		if spent(p) < ring_spend:
			return "spend %d more shards in this tree first" % (ring_spend - spent(p))
	if Shardkeeper.total(p) < cost(p, id):
		return "not enough shards"
	return ""


func buy(p: PlayerProgress, id: StringName) -> bool:
	if buy_blocker(p, id) != "":
		return false
	var c := cost(p, id)
	Shardkeeper.spend(p, c)
	if not p.tree_nodes.has(form_id):
		p.tree_nodes[form_id] = {}
	p.tree_nodes[form_id][id] = c
	return true


# --- Locks and hubs (step 241) --------------------------------------------------------------

## An earlier form's tree once you have evolved: it keeps working, but nothing more is bought there.
func is_locked(p: PlayerProgress) -> bool:
	return not ElementTree.is_element_form(form_id) and form_id != p.form_id


## The node you own in hub group `hub` (&"" if none, or no hub).
func hub_owned(p: PlayerProgress, hub) -> StringName:
	if hub == null or StringName(hub) == &"":
		return &""
	for id in owned(p):
		if nodes.has(id) and StringName(nodes[id].get("hub", &"")) == StringName(hub):
			return id
	return &""


## The other nodes of `id`'s hub (its either/or partners).
func hub_partners(id: StringName) -> Array:
	var out: Array = []
	var hub := StringName(nodes.get(id, {}).get("hub", &""))
	if hub == &"":
		return out
	for o in nodes:
		if o != id and StringName(nodes[o].get("hub", &"")) == hub:
			out.append(o)
	return out


## Why the owned hub node `from` can't be swapped for `to` now ("" = it can).
func swap_blocker(p: PlayerProgress, from: StringName, to: StringName) -> String:
	if not owned(p).has(from):
		return "you don't own it"
	if not hub_partners(from).has(to):
		return "not its either/or partner"
	if is_locked(p):
		return "locked: you evolved past this form"
	if p.gold < Tuning.TREE_HUB_SWAP_FEE:
		return "needs %d gold" % Tuning.TREE_HUB_SWAP_FEE
	var picked := owned(p).duplicate()
	picked[to] = picked[from]
	picked.erase(from)
	if not _legal(picked, picked, false):
		return "other nodes depend on it"
	return ""


## Trades the owned hub node for its partner for gold; the shards paid move with it. False if blocked.
func swap_hub(p: PlayerProgress, from: StringName, to: StringName) -> bool:
	if swap_blocker(p, from, to) != "":
		return false
	p.gold -= Tuning.TREE_HUB_SWAP_FEE
	var paid := int(owned(p)[from])
	owned(p).erase(from)
	owned(p)[to] = paid
	return true


# --- Refunding ------------------------------------------------------------------------------

func refund_value(p: PlayerProgress, id: StringName) -> int:
	return floori(int(owned(p).get(id, 0)) * Tuning.TREE_REFUND)


## Whether a set of owned node ids is a legal tree: all joined to the start, a keystone only with its spend.
## `gate`: also check the keystone's ring spend. Off for a refund from a set that is already under it (a keystone
## bought before step 203 raised `ring_spend`): that keystone is grandfathered, and only connection is checked.
func _legal(p_set: Dictionary, paid: Dictionary, gate: bool = true) -> bool:
	var seen := {start_id: true}
	var todo: Array = [start_id]
	while not todo.is_empty():
		var cur: StringName = todo.pop_back()
		for n in neighbours(cur):
			if p_set.has(n) and not seen.has(n):
				seen[n] = true
				todo.append(n)
	if seen.size() != p_set.size() + 1:
		return false
	var total := 0
	for id in p_set:
		total += int(paid.get(id, 0))
	for id in p_set:
		if gate and nodes[id].kind == KEY and total < ring_spend:
			return false
	return true


func refund_blocker(p: PlayerProgress, id: StringName) -> String:
	if not owned(p).has(id):
		return "you don't own it"
	var picked := owned(p).duplicate()
	var gate := _legal(picked, picked)   # false only for a pre-step-203 keystone under today's ring spend
	picked.erase(id)
	if not _legal(picked, picked, gate):
		return "other nodes depend on it"
	return ""


## Gives the node up for Tuning.TREE_REFUND of what it cost (to the bank).
func refund(p: PlayerProgress, id: StringName) -> int:
	if refund_blocker(p, id) != "":
		return -1
	var back := refund_value(p, id)
	p.shards_banked += back
	owned(p).erase(id)
	return back


static func respec_stones(p: PlayerProgress) -> int:
	return int(p.items_held.get(RESPEC_ITEM, 0))


func respec_blocker(p: PlayerProgress) -> String:
	if owned(p).is_empty():
		return "nothing to refund here"
	if respec_stones(p) <= 0:
		return "needs a respec stone"
	return ""


## Spends one respec stone to take back every node in this tree at full price. Returns the shards, or -1.
func respec(p: PlayerProgress) -> int:
	if respec_blocker(p) != "":
		return -1
	var back := spent(p)
	p.shards_banked += back
	p.tree_nodes.erase(form_id)
	p.items_held[RESPEC_ITEM] = respec_stones(p) - 1
	return back


# --- What the nodes do ----------------------------------------------------------------------

## The % the trees add to each stat (fractions), over every tree you own nodes in. Earlier forms' trees stay active.
static func stat_pct(p: PlayerProgress) -> StatBlock:
	var out := StatBlock.new()
	for form in p.tree_nodes:
		var t := PassiveTrees.for_form(form)
		if t == null:
			continue
		for id in held(p, form):
			if t.nodes.has(id):
				for st in t.nodes[id].pct:
					out.set_stat(st, out.get_stat(st) + float(t.nodes[id].pct[st]))
	Ascendancy.add_pct(p, out)   # step 170 (B7)
	return out


## BuildEvents rules of every owned node that has one (source `tree`).
static func rules(p: PlayerProgress) -> Array:
	var out: Array = []
	for form in p.tree_nodes:
		var t := PassiveTrees.for_form(form)
		if t == null:
			continue
		for id in held(p, form):
			if t.nodes.has(id):
				out.append_array(node_rules(t.nodes[id]))
	return out


## Step 241: a node's BuildEvents rules, tagged `tree` ("rule" is one rule, an Array of them, or {}).
static func node_rules(n: Dictionary) -> Array:
	var out: Array = []
	var spec = n.get("rule", {})
	for one in (spec if spec is Array else [spec]):
		if one is Dictionary and not (one as Dictionary).is_empty():
			var r: Dictionary = (one as Dictionary).duplicate(true)
			r["source"] = SOURCE
			out.append(r)
	return out


## One line for a node's effect: its text, or the % it gives.
static func effect_text(n: Dictionary) -> String:
	if n.text != "":
		return n.text
	var parts: Array = []
	for st in n.pct:
		parts.append("+%s%% %s" % [snappedf(float(n.pct[st]) * 100.0, 0.1), GearItem.STAT_SHORT[st]])
	return ", ".join(parts)
