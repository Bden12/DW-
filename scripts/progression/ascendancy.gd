class_name Ascendancy
extends RefCounted
## Step 170 (Builds B7, GDD 22 "Passive trees (per form) and ascendancy"): each evolved form has a small elite
## sub-tree of 10 strong nodes in B2's rule format. Points come from boss and dungeon FEATS, never shards: you can
## earn at most `MAX_POINTS` (6) from the nine feats below, so four nodes always stay untaken.
## Earned points are worked out from counters that already exist (goals done, Distorted clears), so an old save has
## its points the moment it loads. Spent points are `PlayerProgress.ascendancy[form]` (the node ids you own).
## A respec stone empties one form's sub-tree and gives the points back; no shards change hands.

const MAX_POINTS := 6
const SOURCE := &"ascendancy"
const S := Enums.Stat

## The feats: {id, title, desc, goal} (a Goals id that is done) or {..., kill} (a `kills` counter above zero).
const FEATS := [
	{"id": &"leviathan", "title": "Spire Leviathan", "desc": "Defeat the Spire Leviathan.", "goal": &"leviathan"},
	{"id": &"crown", "title": "Crowned No More", "desc": "Shatter the Leviathan's crown.", "goal": &"crown"},
	{"id": &"spire_hard", "title": "The Spire, Harder", "desc": "Clear the Drowned Spire on Hard.", "goal": &"spire_hard"},
	{"id": &"spire_fast", "title": "Quick Tide", "desc": "Clear the Drowned Spire in 12 minutes.", "goal": &"spire_fast"},
	{"id": &"matriarch", "title": "Queen of the Mere", "desc": "Defeat the Gloam Matriarch.", "goal": &"matriarch"},
	{"id": &"hollow_hard", "title": "The Hollow, Harder", "desc": "Clear Blightroot Hollow on Hard.", "goal": &"hollow_hard"},
	{"id": &"zero", "title": "Specimen Zero", "desc": "Defeat Specimen Zero.", "goal": &"zero"},
	{"id": &"crucible_hard", "title": "The Crucible, Harder", "desc": "Clear the Crucible on Hard.", "goal": &"crucible_hard"},
	{"id": &"distorted_spire", "title": "Warped Spire", "desc": "Clear the Drowned Spire Distorted.", "kill": &"distorted_drowned_spire"},
	{"id": &"distorted_hollow", "title": "Warped Hollow", "desc": "Clear Blightroot Hollow Distorted.", "kill": &"distorted_blightroot_hollow"},
	{"id": &"no_disk", "title": "Bare Hands", "desc": "Beat the Leviathan without using a disk.", "goal": &"no_disk"},
]


static func feat_done(p: PlayerProgress, f: Dictionary) -> bool:
	if f.has("goal"):
		var g := Goals.find(f.goal)
		return not g.is_empty() and Goals.is_done(p, g)
	return int(p.kills.get(f.kill, 0)) > 0


static func feats_done(p: PlayerProgress) -> int:
	var n := 0
	for f in FEATS:
		if feat_done(p, f):
			n += 1
	return n


static func earned(p: PlayerProgress) -> int:
	return mini(feats_done(p), MAX_POINTS)


## The forms whose sub-tree you can spend in: the current form and earlier ones that have one.
static func forms(p: PlayerProgress) -> Array:
	return PassiveTrees.lineage(p.form_id).filter(func(f): return tree_for(f) != null)


static func owned(p: PlayerProgress, form: StringName) -> Array:
	return p.ascendancy.get(form, [])


static func spent(p: PlayerProgress, form: StringName) -> int:
	return owned(p, form).size()


static func points_left(p: PlayerProgress, form: StringName) -> int:
	return maxi(earned(p) - spent(p, form), 0)


static func is_owned(p: PlayerProgress, form: StringName, id: StringName) -> bool:
	return id == &"start" or owned(p, form).has(id)


static func buy_blocker(p: PlayerProgress, form: StringName, id: StringName) -> String:
	var t := tree_for(form)
	if t == null or not t.nodes.has(id):
		return "no such node"
	if is_owned(p, form, id):
		return "already yours"
	if p.challenge != null and p.challenge.tree_blocker() != "":   # step 545
		return p.challenge.tree_blocker()
	if points_left(p, form) <= 0:
		return "no ascendancy points left"
	for n in t.neighbours(id):
		if is_owned(p, form, n):
			return ""
	return "take a node next to one you own"


static func buy(p: PlayerProgress, form: StringName, id: StringName) -> bool:
	if buy_blocker(p, form, id) != "":
		return false
	if not p.ascendancy.has(form):
		p.ascendancy[form] = []
	p.ascendancy[form].append(id)
	return true


static func respec_blocker(p: PlayerProgress, form: StringName) -> String:
	if owned(p, form).is_empty():
		return "nothing to take back here"
	if PassiveTree.respec_stones(p) <= 0:
		return "needs a respec stone"
	return ""


## Spends one respec stone and gives back every point spent in this form's sub-tree. Returns the points, or -1.
static func respec(p: PlayerProgress, form: StringName) -> int:
	if respec_blocker(p, form) != "":
		return -1
	var back := spent(p, form)
	p.ascendancy.erase(form)
	p.items_held[PassiveTree.RESPEC_ITEM] = PassiveTree.respec_stones(p) - 1
	return back


## The % the owned nodes add, folded into `out` (called by PassiveTree.stat_pct).
static func add_pct(p: PlayerProgress, out: StatBlock) -> void:
	for form in p.ascendancy:
		var t := tree_for(form)
		if t == null:
			continue
		for id in owned(p, form):
			if t.nodes.has(id):
				for st in t.nodes[id].pct:
					out.set_stat(st, out.get_stat(st) + float(t.nodes[id].pct[st]))


static func rules(p: PlayerProgress) -> Array:
	var out: Array = []
	for form in p.ascendancy:
		var t := tree_for(form)
		if t == null:
			continue
		for id in owned(p, form):
			if t.nodes.has(id) and not t.nodes[id].rule.is_empty():
				var r: Dictionary = t.nodes[id].rule.duplicate(true)
				r["source"] = SOURCE
				out.append(r)
	return out


# --- The sub-trees --------------------------------------------------------------------------

static func tree_for(form: StringName) -> PassiveTree:
	match form:
		&"pyrefang": return _build(&"pyrefang", "Ember Stalker", _pyrefang())
		&"magmaul": return _build(&"magmaul", "Slag Colossus", _magmaul())
		&"flarelock": return _build(&"flarelock", "Pyre Marshal", _flarelock())
		&"ashveil": return _build(&"ashveil", "Ash Oracle", _ashveil())
	return null


static func _n(id: String, label: String, text: String, rule: Dictionary, pct: Dictionary = {}) -> Dictionary:
	return {"id": id, "name": label, "text": text, "rule": rule, "pct": pct}


static func _build(form: StringName, label: String, d: Array) -> PassiveTree:
	# d = 9 arm nodes (three arms of three, out from the start) then the capstone.
	var list: Array = [PassiveTree.node(&"start", label, PassiveTree.START, Vector2.ZERO, [], "Where the ascendancy begins.")]
	for a in 3:
		var dir := Vector2.from_angle(deg_to_rad(-90.0 + 120.0 * a))
		for i in 3:
			var n: Dictionary = d[a * 3 + i]
			var prev: Array = [&"start"] if i == 0 else [d[a * 3 + i - 1].id]
			list.append(PassiveTree.node(StringName(n.id), n.name, PassiveTree.NOTABLE, dir * (0.3 + 0.25 * i), prev, n.text, n.pct, n.rule))
	var cap: Dictionary = d[9]
	list.append(PassiveTree.node(StringName(cap.id), cap.name, PassiveTree.NOTABLE, Vector2(0, 0.98),
		[StringName(d[2].id), StringName(d[5].id), StringName(d[8].id)], cap.text, cap.pct, cap.rule))
	var t := PassiveTree.make(StringName(form), label, 0, list)
	t.nodes[StringName(cap.id)]["kind"] = PassiveTree.KEY
	return t


static func _r(trigger: StringName, effect: Dictionary, chance := 1.0, conds: Array = [], every := 0) -> Dictionary:
	var r := {"trigger": trigger, "effect": effect}
	if chance < 1.0:
		r["chance"] = chance
	if not conds.is_empty():
		r["conds"] = conds
	if every > 0:
		r["every"] = every
	return r


static func _pyrefang() -> Array:
	var B := BuildEvents
	var St := Enums.Status
	return [
		_n("pa1", "Prowl", "+8% speed.", {}, {S.SPD: 0.08}),
		_n("pa2", "Run-down", "Crits on a Burning enemy make your blows hit 25% harder for 2.5 s.",
			_r(B.CRIT, {"kind": "damage_buff", "v": 0.25, "secs": 2.5}, 1.0, [{"k": "enemy_has", "status": St.BURN}])),
		_n("pa3", "Apex hunter", "Every 5th attack makes your blows hit 40% harder for 2 s.",
			_r(B.ATTACK, {"kind": "damage_buff", "v": 0.4, "secs": 2.0}, 1.0, [], 5)),
		_n("pb1", "Fang-keen", "+8% strength.", {}, {S.STR: 0.08}),
		_n("pb2", "Rending claws", "Three in five crits apply Bleed.", _r(B.CRIT, {"kind": "apply_status", "status": St.BLEED}, 0.6)),
		_n("pb3", "Gore feast", "Kills of a Bleeding enemy raise a barrier worth 6% of max HP.",
			_r(B.KILL, {"kind": "barrier", "v": 0.06}, 1.0, [{"k": "enemy_has", "status": St.BLEED}])),
		_n("pc1", "Light of paw", "+6% speed, +5% HP.", {}, {S.SPD: 0.06, S.HP: 0.05}),
		_n("pc2", "Phantom step", "Dodging makes you Hastened for 4 s.", _r(B.DODGE, {"kind": "buff_self", "status": St.HASTENED, "secs": 4.0})),
		_n("pc3", "Smoke mantle", "30% of the hits you take raise a barrier worth 6% of max HP.", _r(B.TAKEN, {"kind": "barrier", "v": 0.06}, 0.3)),
		_n("pcap", "Alpha of the Ash", "30% of your crits strike again for half damage.", _r(B.CRIT, {"kind": "extra_strike", "v": 0.5, "delay": 0.12}, 0.3)),
	]


static func _magmaul() -> Array:
	var B := BuildEvents
	var St := Enums.Status
	return [
		_n("ma1", "Dense bone", "+8% defence.", {}, {S.DEF: 0.08}),
		_n("ma2", "Slag shell", "30% of the hits you take make you Fortified for 4 s.", _r(B.TAKEN, {"kind": "buff_self", "status": St.FORTIFIED, "secs": 4.0}, 0.3)),
		_n("ma3", "Mountain stance", "Blocked blows raise a barrier worth 8% of max HP.", _r(B.GUARD, {"kind": "barrier", "v": 0.08})),
		_n("mb1", "Heavy hands", "+8% strength.", {}, {S.STR: 0.08}),
		_n("mb2", "Quake", "Charged blows make the enemy Numb.", _r(B.CHARGED, {"kind": "apply_status", "status": St.NUMB})),
		_n("mb3", "Collapse", "Charged blows make your next blows hit 35% harder for 5 s.", _r(B.CHARGED, {"kind": "damage_buff", "v": 0.35, "secs": 5.0})),
		_n("mc1", "Core heat", "+10% HP.", {}, {S.HP: 0.10}),
		_n("mc2", "Magma blood", "Kills raise a barrier worth 4% of max HP.", _r(B.KILL, {"kind": "barrier", "v": 0.04})),
		_n("mc3", "Unyielding", "Below 35% HP, 40% of the hits you take raise a barrier worth 10% of max HP.",
			_r(B.TAKEN, {"kind": "barrier", "v": 0.10}, 0.4, [{"k": "hp_below", "v": 0.35}])),
		_n("mcap", "Living volcano", "Enemies you stun are set Burning.",
			_r(B.STUN, {"kind": "apply_status", "status": St.BURN})),
	]


## Step 529: three arms, aim, powder and nerve. Nothing here makes standing far away safer.
static func _flarelock() -> Array:
	var B := BuildEvents
	var St := Enums.Status
	return [
		_n("fa1", "Cold sights", "+8% strength.", {}, {S.STR: 0.08}),
		_n("fa2", "Bore sight", "+10% crit chance with aimed shots.", {"mod": B.MOD_CRIT_CHANCE, "v": 0.10, "conds": [{"k": "aimed"}]}),
		_n("fa3", "Measured fire", "Every 6th shot that lands makes your hits 40% harder for 2 s.",
			_r(B.SHOT_HIT, {"kind": "damage_buff", "v": 0.4, "secs": 2.0}, 1.0, [], 6)),
		_n("fb1", "Dense powder", "+5% strength, +5% HP.", {}, {S.STR: 0.05, S.HP: 0.05}),
		_n("fb2", "Tracer", "Half of your crits set the enemy Burning.", _r(B.CRIT, {"kind": "apply_status", "status": St.BURN}, 0.5)),
		_n("fb3", "Fire for effect", "Kills of a Burning enemy make your hits 30% harder for 4 s.",
			_r(B.KILL, {"kind": "damage_buff", "v": 0.3, "secs": 4.0}, 1.0, [{"k": "enemy_has", "status": St.BURN}])),
		_n("fc1", "Marching order", "+8% speed.", {}, {S.SPD: 0.08}),
		_n("fc2", "New position", "Kills make you Hastened for 3 s.", _r(B.KILL, {"kind": "buff_self", "status": St.HASTENED, "secs": 3.0})),
		_n("fc3", "Point defence", "Crits on enemies within 5 m raise a barrier worth 3% of max HP.",
			_r(B.CRIT, {"kind": "barrier", "v": 0.03}, 1.0, [{"k": "enemy_within", "v": 5.0}])),
		_n("fcap", "Rolling barrage", "Every 4th shot that lands bursts for 60% of its damage.",
			_r(B.SHOT_HIT, {"kind": "nova", "at": "enemy", "radius": 3.5, "mult": 0.6, "blast": true, "whole_shot": true}, 1.0, [], 4)),
	]


## Step 539: three arms, the hand (spells feed each other), the reading (reactions and Burning kills) and the vigil (staying up).
static func _ashveil() -> Array:
	var B := BuildEvents
	var St := Enums.Status
	return [
		_n("oa1", "Fine hand", "+8% wisdom.", {}, {S.WIS: 0.08}),
		_n("oa2", "Two inks", "Every 3rd spell you cast makes your weapon hits 20% harder for 4 s.",
			_r(B.SPELL_CAST, {"kind": "damage_buff", "v": 0.2, "secs": 4.0}, 1.0, [], 3)),
		_n("oa3", "Long verse", "Every 4th spell you cast makes your spells hit 10% harder for 5 s.",
			_r(B.SPELL_CAST, {"kind": "timed_mod", "mod": B.MOD_SPELL_DMG, "v": 0.1, "secs": 5.0}, 1.0, [], 4)),
		_n("ob1", "Clear reading", "+5% wisdom, +5% MP.", {}, {S.WIS: 0.05, S.MP: 0.05}),
		_n("ob2", "Foretold", "Your reactions make your weapon hits 30% harder for 4 s.", _r(B.REACTION, {"kind": "damage_buff", "v": 0.3, "secs": 4.0})),
		_n("ob3", "Written in fire", "Burning enemies you kill burst in fire (3.5 m) for 60% of the blow.",
			_r(B.KILL, {"kind": "nova", "at": "enemy", "radius": 3.5, "mult": 0.6, "status": St.BURN}, 1.0, [{"k": "enemy_has", "status": St.BURN}])),
		_n("oc1", "Deep wick", "+6% HP, +4% MP.", {}, {S.HP: 0.06, S.MP: 0.04}),
		_n("oc2", "Bitter draught", "30% of the hits you take restore 4% of max MP.", _r(B.TAKEN, {"kind": "mp", "v": 0.04}, 0.3)),
		_n("oc3", "Last lamp", "Below 40% HP, casting a spell raises a barrier worth 8% of max HP.",
			_r(B.SPELL_CAST, {"kind": "barrier", "v": 0.08}, 1.0, [{"k": "hp_below", "v": 0.4}])),
		_n("ocap", "Second telling", "Every 4th spell hit strikes again for half damage.", _r(B.SPELL_HIT, {"kind": "extra_strike", "v": 0.5, "delay": 0.15}, 1.0, [], 4)),
	]
