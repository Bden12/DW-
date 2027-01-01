class_name PassiveTrees
extends RefCounted
## The trees themselves (step 158 framework, step 164 content, Builds B7; rebuilt as webs in step 251, tree rework T3,
## docs/PLAN-tree-rework.md). Each form has 34 nodes: the free start, three hubs (each an either/or PAIR of notables,
## `hub` group, swapped at camp for gold), six paths (one from each hub toward each neighbour: 3 themed smalls and a
## notable) and three keystones where two paths meet (a rule plus a drawback). Smalls keep a small % stat share
## (GDD 22: "+6% HP", never flat) and add one themed modifier; hubs, notables and keystones speak the shared
## trigger/modifier language of BuildEvents. Names are unique across form trees and clear of traits, ascendancy,
## element trees and chips (test_passive_trees). Prices are Tuning.TREE_COST, tuned in plan row T5.

const P := preload("res://scripts/progression/passive_tree.gd")
const S := Enums.Stat


static func for_form(id: StringName) -> PassiveTree:
	if ElementTree.is_element_form(id):   # step 167 (B14): the five element trees
		return ElementTrees.for_form(id)
	match id:
		&"cindrel": return _cindrel()
		&"pyrefang": return _pyrefang()
		&"magmaul": return _magmaul()
		&"flarelock": return _flarelock()
		&"ashveil": return _ashveil()
	return null


## The forms whose trees you can buy into: the current form and every earlier one (GDD 22).
static func lineage(form_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = [form_id]
	var cur := form_id
	var guard := 0
	while guard < 8:
		guard += 1
		var prev := &""
		for e in SliceContent.evolutions():
			if e.to_form == cur:
				prev = e.from_form
		if prev == &"":
			break
		out.append(prev)
		cur = prev
	out.reverse()
	return out


## The trees to show at camp, oldest form first (forms without content yet are left out).
static func trees_for(p: PlayerProgress) -> Array:
	var out: Array = []
	for f in lineage(p.form_id):
		var t := for_form(f)
		if t != null:
			out.append(t)
	return out



const _RING := [0.38, 0.54, 0.70, 0.84]   ## path radii: small small small NOTABLE (then the keystone at 0.98)
const _HUB_R := 0.24
const _HUB_SPREAD := 24.0                 ## step 701: degrees from the hub's middle to each half of its pair, so two medals fit side by side
const _HUB_DEG := [-90.0, 30.0, 150.0]    ## hub i sits here; keystone i is 60 degrees on, between hub i and hub i+1


static func _m(key: StringName, v: float, conds: Array = [], extra: Dictionary = {}) -> Dictionary:
	var r := {"mod": key, "v": v}
	if not conds.is_empty():
		r["conds"] = conds
	r.merge(extra)
	return r


## A themed small: a small % stat share plus (optionally) one small modifier, with the line that says so.
static func _t(label: String, stat: int, share: float, what: String = "", rule: Dictionary = {}) -> Dictionary:
	var text := "+%d%% %s" % [roundi(share * 100.0), GearItem.STAT_SHORT[stat]]
	if what != "":
		text += ", " + what
	return {"name": label, "kind": P.SMALL, "pct": {stat: share}, "text": text, "rule": rule}


static func _n(label: String, text: String, rule, kind: StringName = P.NOTABLE, pct: Dictionary = {}) -> Dictionary:
	return {"name": label, "kind": kind, "pct": pct, "text": text, "rule": rule}


static func _r(trigger: StringName, effect: Dictionary, chance := 1.0, conds: Array = [], every := 0) -> Dictionary:
	var r := {"trigger": trigger, "effect": effect}
	if chance < 1.0:
		r["chance"] = chance
	if not conds.is_empty():
		r["conds"] = conds
	if every > 0:
		r["every"] = every
	return r


static func _st(status: int) -> Dictionary:
	return {"kind": "apply_status", "status": status}


static func _buff(status: int, secs: float) -> Dictionary:
	return {"kind": "buff_self", "status": status, "secs": secs}


## Lays the web. `hubs`: 3 x {id, name, a: spec, b: spec} (the either/or pair); `keys`: 3 keystone specs, keys[i]
## between hub i and hub i+1; `paths`: 6 x {toward: notable spec, smalls: [3 specs]} in the order hub0->hub1,
## hub1->hub0, hub1->hub2, hub2->hub1, hub2->hub0, hub0->hub2. The tree is plain data from here on.
static func _web(form: StringName, label: String, hubs: Array, keys: Array, paths: Array) -> PassiveTree:
	var list: Array = [P.node(&"start", "Banked coals", P.START, Vector2.ZERO, [], "Where the tree begins.")]
	var first_of := {}   ## "i>j" -> id of that path's first node
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for leg in [[i, j, 0], [i, k, 1]]:   ## the path hub i sends toward hub j (toward keystone i, or keystone k)
			var key_i: int = i if leg[2] == 0 else k
			var spec: Dictionary = _path_for(paths, i, leg[2])
			var side := 1.0 if leg[2] == 0 else -1.0
			for s in 4:
				var id := StringName("%s_%s_%d" % [hubs[i].id, hubs[leg[1]].id, s])
				var node: Dictionary = spec.smalls[s] if s < 3 else spec.toward
				var ang: float = _HUB_DEG[i] + side * 60.0 * (0.2 + 0.15 * s)
				var at := Vector2.from_angle(deg_to_rad(ang)) * float(_RING[s])
				var links: Array = []
				if s == 3:
					links.append(StringName("key_%d" % key_i))
				list.append(P.node(id, node.name, node.kind, at, links, node.text, node.pct, node.rule))
				if s == 0:
					first_of["%d>%d" % [i, leg[1]]] = id
				else:
					list[list.size() - 2].links.append(id)   # the node before links on to this one
	for i in 3:
		var side: Array = ["a", "b"]
		for n in 2:
			var spec: Dictionary = hubs[i][side[n]]
			var ang: float = _HUB_DEG[i] + (-_HUB_SPREAD if n == 0 else _HUB_SPREAD)
			var links: Array = [&"start", first_of["%d>%d" % [i, (i + 1) % 3]], first_of["%d>%d" % [i, (i + 2) % 3]]]
			var node := P.node(StringName("%s_%s" % [hubs[i].id, side[n]]), spec.name, P.NOTABLE,
				Vector2.from_angle(deg_to_rad(ang)) * _HUB_R, links, spec.text, spec.pct, spec.rule)
			node["hub"] = StringName(hubs[i].id)
			node["branch"] = hubs[i].name   # step 701: carved on the map
			list.append(node)
	for i in 3:
		var ks: Dictionary = keys[i]
		list.append(P.node(StringName("key_%d" % i), ks.name, P.KEY,
			Vector2.from_angle(deg_to_rad(float(_HUB_DEG[i]) + 60.0)) * 0.98, [], ks.text, ks.pct, ks.rule))
	return P.make(form, label, Tuning.TREE_RING_SPEND, list)


## paths come as [hub0->hub1, hub1->hub0, hub1->hub2, hub2->hub1, hub2->hub0, hub0->hub2]; hub i's own two legs
## are "toward the next hub" (leg 0) and "toward the previous hub" (leg 1).
static func _path_for(paths: Array, i: int, leg: int) -> Dictionary:
	match [i, leg]:
		[0, 0]: return paths[0]
		[1, 1]: return paths[1]
		[1, 0]: return paths[2]
		[2, 1]: return paths[3]
		[2, 0]: return paths[4]
	return paths[5]   # [0, 1]: hub0 -> hub2


# --- Cindrel: the first embers. Burn, crits and barriers: the plain rules the other trees build on. -----------------

static func _cindrel() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	var hubs := [
		{"id": "ember", "name": "Ember",
			"a": _n("Smoulder Back", "Enemies that hit you Burn.", _r(B.TAKEN, _st(St.BURN))),
			"b": _n("Ember Skin", "Below 50% HP, you take 15% less damage.", _m(B.MOD_DMG_TAKEN, -0.15, [{"k": "hp_below", "v": 0.5}]))},
		{"id": "claw", "name": "Claw",
			"a": _n("Searing Mark", "Your crits always apply Exposed.", _r(B.CRIT, _st(St.EXPOSED))),
			"b": _n("Opening Strike", "The first hit on a full-HP enemy always crits.", _m(B.MOD_CRIT_CHANCE, 1.0, [{"k": "enemy_full_hp"}]))},
		{"id": "spark", "name": "Spark",
			"a": _n("Spark Well", "Your spells refill 4% of max MP.", _r(B.SPELL_CAST, {"kind": "mp", "v": 0.04})),
			"b": _n("Lingering Flame", "Spell hits Burn the enemy, and that Burn lasts 50% longer.",
				_r(B.SPELL_HIT, {"kind": "apply_status", "status": St.BURN, "secs_mult": 1.5}))},
	]
	var keys := [
		_n("Kindled Fang", "Crits make your blows hit 25% harder for 3 s. Drawback: you can never gain barriers.",
			[_r(B.CRIT, {"kind": "damage_buff", "v": 0.25, "secs": 3.0}), _m(B.LOCK_NO_BARRIER, 1.0)], P.KEY),
		_n("Flash Point", "Exposing a Burning enemy sets off the rest of its Burn at once. Drawback: Burn lasts half as long.",
			[_r(B.STATUS, {"kind": "detonate", "status": St.BURN}, 1.0, [{"k": "status_is", "status": St.EXPOSED}, {"k": "enemy_has", "status": St.BURN}]),
				_m(B.MOD_STATUS_SECS, -0.5, [], {"status": St.BURN})], P.KEY),
		_n("Last Ember", "Below 30% HP, a third of the hits you take raise a barrier worth 12% of max HP. Drawback: -10% max HP.",
			_r(B.TAKEN, {"kind": "barrier", "v": 0.12}, 0.33, [{"k": "hp_below", "v": 0.3}]), P.KEY, {S.HP: -0.10}),
	]
	var paths := [
		{"toward": _n("Ashen Grit", "Each hit you take: +3% damage for 4 s, stacking up to 5 times.", _r(B.TAKEN, {"kind": "dmg_stack", "v": 0.03, "secs": 4.0, "max": 5})),
			"smalls": [_t("Scorched plates", S.DEF, 0.04, "-2% damage taken", _m(B.MOD_DMG_TAKEN, -0.02)),
				_t("Stoked grit", S.HP, 0.04), _t("Ash fists", S.STR, 0.03, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02))]},   # ember -> claw
		{"toward": _n("Bloodied Edge", "Crits on enemies below 50% HP deal 35% more.", _m(B.MOD_CRIT_DMG, 0.35, [{"k": "enemy_hp_below", "v": 0.5}])),
			"smalls": [_t("Keen claw", S.STR, 0.04, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02)),
				_t("Wound sense", S.SPD, 0.03, "crits +5% damage", _m(B.MOD_CRIT_DMG, 0.05)),
				_t("Red grip", S.STR, 0.04, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02))]},   # claw -> ember
		{"toward": _n("Rend Open", "Finishers apply Exposed.", _r(B.FINISHER, _st(St.EXPOSED))),
			"smalls": [_t("Split hide", S.STR, 0.03, "Exposed lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.EXPOSED})),
				_t("Opening gap", S.SPD, 0.03, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02)),
				_t("Fine edge", S.STR, 0.04, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02))]},   # claw -> spark
		{"toward": _n("Quick Kindle", "40% of your spell hits Burn the enemy.", _r(B.SPELL_HIT, _st(St.BURN), 0.4)),
			"smalls": [_t("Bright spark", S.WIS, 0.04, "Burn lasts 10% longer", _m(B.MOD_STATUS_SECS, 0.1, [], {"status": St.BURN})),
				_t("Kindled mind", S.WIS, 0.04, "+3% spell damage", _m(B.MOD_SPELL_DMG, 0.03)),
				_t("Ready flame", S.SPI, 0.03, "Burn hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BURN}))]},   # spark -> claw
		{"toward": _n("Mana Coal", "While you have a barrier, spells cost 25% less MP.", _m(B.MOD_SPELL_COST, -0.25, [{"k": "has_barrier"}])),
			"smalls": [_t("Deep well", S.MP, 0.05, "spells cost 5% less", _m(B.MOD_SPELL_COST, -0.05)),
				_t("Banked coals", S.MP, 0.04, ""), _t("Bright ward", S.SPI, 0.04, "+3% spell damage", _m(B.MOD_SPELL_DMG, 0.03))]},   # spark -> ember
		{"toward": _n("Slag Skin", "A fifth of the hits you take make you Fortified for 3 s.", _r(B.TAKEN, _buff(St.FORTIFIED, 3.0), 0.2)),
			"smalls": [_t("Cooled slag", S.DEF, 0.04, "-2% damage taken", _m(B.MOD_DMG_TAKEN, -0.02)),
				_t("Warm hide", S.HP, 0.05), _t("Ember mail", S.DEF, 0.03, "")]},   # ember -> spark
	]
	return _web(&"cindrel", "Cindrel's embers", hubs, keys, paths)



# --- Pyrefang: the hunt. Speed, dodging, bleeding and crits; spells lean on fire and Hasten. ----------------------

static func _pyrefang() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	var hubs := [
		{"id": "fang", "name": "Fang",
			"a": _n("Gnash", "Bleed hurts 30% more on enemies below 50% HP.", _m(B.MOD_STATUS_DMG, 0.3, [{"k": "enemy_hp_below", "v": 0.5}], {"status": St.BLEED})),
			"b": _n("Hamstring", "Bleeding enemies move 20% slower.", _m(B.MOD_STATUS_SLOW, 0.2, [], {"status": St.BLEED}))},
		{"id": "haste", "name": "Haste",
			"a": _n("Winding Up", "Every 4th attack makes your blows hit 20% harder for 1.2 s.", _r(B.ATTACK, {"kind": "damage_buff", "v": 0.2, "secs": 1.2}, 1.0, [], 4)),
			"b": _n("Slipstream", "Dodging makes you Hastened for 3 s; +5% dodge chance.",
				[_r(B.DODGE, _buff(St.HASTENED, 3.0)), _m(B.MOD_DODGE, 0.05)])},
		{"id": "flame", "name": "Flame",
			"a": _n("Flare Feed", "A third of your spell hits Burn the enemy.", _r(B.SPELL_HIT, _st(St.BURN), 0.33)),
			"b": _n("Ash Run", "Half of your spell casts make you Hastened for 2 s.", _r(B.SPELL_CAST, _buff(St.HASTENED, 2.0), 0.5))},
	]
	var keys := [
		_n("Feral", "+15% dodge chance. Drawback: holding guard blocks nothing (tapping guard still parries).",
			[_m(B.MOD_DODGE, 0.15), _m(B.LOCK_NO_HOLD_GUARD, 1.0)], P.KEY),
		_n("Comet", "Dodging releases a fire burst round you; +5% dodge chance. Drawback: -10% DEF.",
			[_r(B.DODGE, {"kind": "nova", "at": "self", "radius": 4.0, "mult": 1.0, "status": St.BURN}), _m(B.MOD_DODGE, 0.05)], P.KEY, {S.DEF: -0.10}),
		_n("Hunter's Flame", "Spells apply Bleed instead of Burn, use your weapon's crit chance and set off your on-crit effects. Drawback: -20% spell damage.",
			[_m(B.MOD_SPELL_CRIT, 1.0), _m(B.MOD_SPELL_SWAP, 0.0, [], {"status": St.BURN, "to": St.BLEED}), _m(B.MOD_SPELL_DMG, -0.2)], P.KEY),
	]
	var paths := [
		{"toward": _n("Lean Hunter", "+2% dodge for each Bleeding enemy near you (up to +6%).",
				_m(B.MOD_DODGE, 0.02, [], {"per": {"status": St.BLEED, "radius": 6.0, "max": 3}})),
			"smalls": [_t("Sharp bite", S.STR, 0.03, "Bleed hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BLEED})),
				_t("Long jaw", S.STR, 0.04), _t("Scent of blood", S.SPD, 0.03, "+2% dodge", _m(B.MOD_DODGE, 0.02))]},   # fang -> haste
		{"toward": _n("Carrion Rush", "Your kills make you Hastened for 4 s.", _r(B.KILL, _buff(St.HASTENED, 4.0))),
			"smalls": [_t("Light paws", S.SPD, 0.04, "+2% dodge", _m(B.MOD_DODGE, 0.02)),
				_t("Quick turn", S.SPD, 0.04), _t("Hungry stride", S.STR, 0.03, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02))]},   # haste -> fang
		{"toward": _n("Ember Trail", "While Hastened, you leave a short fire trail that Burns what crosses it.",
				_m(B.MOD_EMBER_TRAIL, 1.0, [{"k": "self_has", "status": St.HASTENED}])),   # step 250 (T1b) lays the trail
			"smalls": [_t("Wind in the fur", S.SPD, 0.04), _t("Drive", S.SPD, 0.03, "+2% dodge", _m(B.MOD_DODGE, 0.02)),
				_t("Singed pelt", S.DEF, 0.03, "Burn lasts 10% longer", _m(B.MOD_STATUS_SECS, 0.1, [], {"status": St.BURN}))]},   # haste -> flame
		{"toward": _n("Heat Shimmer", "+5% dodge while any enemy near you Burns.", _m(B.MOD_DODGE, 0.05, [{"k": "near", "status": St.BURN, "radius": 6.0, "v": 1}])),
			"smalls": [_t("Hot breath", S.SPI, 0.04, "Burn hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BURN})),
				_t("Haze", S.SPD, 0.03, "+2% dodge", _m(B.MOD_DODGE, 0.02)), _t("Roaring", S.SPI, 0.04)]},   # flame -> haste
		{"toward": _n("Hex Fang", "A quarter of your spell hits apply Exposed.", _r(B.SPELL_HIT, _st(St.EXPOSED), 0.25)),
			"smalls": [_t("Fire in the throat", S.WIS, 0.04, "+3% spell damage", _m(B.MOD_SPELL_DMG, 0.03)),
				_t("Wide flame", S.WIS, 0.04, "Exposed lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.EXPOSED})),
				_t("Hexed jaw", S.STR, 0.03, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02))]},   # flame -> fang
		{"toward": _n("Keen Eye", "+6% crit chance.", _m(B.MOD_CRIT_CHANCE, 0.06)),
			"smalls": [_t("Flame teeth", S.STR, 0.04, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02)),
				_t("Keen edge", S.SPD, 0.04, "crits +5% damage", _m(B.MOD_CRIT_DMG, 0.05)),
				_t("Ember lungs", S.MP, 0.05)]},   # fang -> flame
	]
	return _web(&"pyrefang", "Pyrefang's hunt", hubs, keys, paths)


# --- Magmaul: the mountain. Charged blows, guards, parries and Numb. ----------------------------------------------

static func _magmaul() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	var hubs := [
		{"id": "fist", "name": "Fist",
			"a": _n("Full Swing", "Fully charged blows hit 25% harder.", _m(B.MOD_HIT_DMG, 0.25, [{"k": "charged"}])),
			"b": _n("Braced Charge", "You take 20% less damage while charging.", _m(B.MOD_DMG_TAKEN, -0.2, [{"k": "charging"}]))},
		{"id": "wall", "name": "Wall",
			"a": _n("Spiked Shell", "Blocked blows hurt the attacker for 30% of the blocked damage.", _r(B.GUARD, {"kind": "reflect", "v": 0.3})),
			"b": _n("Wide Window", "Your parry window is 30% longer.", _m(B.MOD_PARRY, 0.3))},
		{"id": "quake", "name": "Quake",
			"a": _n("Dazing Hits", "8% of your hits Numb the enemy.", _r(B.HIT, _st(St.NUMB), 0.08, [{"k": "unblocked"}])),
			"b": _n("Faultline", "Your hits on a stunned enemy deal 20% more.", _m(B.MOD_HIT_DMG, 0.2, [{"k": "enemy_stunned"}]))},
	]
	var keys := [
		_n("Landslide", "Charged blows strike again for 70% damage. Drawback: -15% SPD.",
			_r(B.CHARGED, {"kind": "extra_strike", "v": 0.7, "delay": 0.15}), P.KEY, {S.SPD: -0.15}),
		_n("Fault Wall", "Parries send a shockwave that Numbs enemies near you. Drawback: guarding blocks half as much.",
			[_r(B.PARRY, {"kind": "nova", "at": "self", "radius": 5.0, "mult": 0.0, "status": St.NUMB}), _m(B.MOD_GUARD, -0.5)], P.KEY),
		_n("Avalanche", "Charged blows charge 40% faster. Drawback: light combos stop after the 2nd hit and never reach their finisher.",
			[_m(B.MOD_CHARGE, 0.4), _m(B.LOCK_COMBO_CAP, 2.0)], P.KEY),
	]
	var paths := [
		{"toward": _n("Heavy Momentum", "Charged blows charge 15% faster.", _m(B.MOD_CHARGE, 0.15)),
			"smalls": [_t("Cooled knuckles", S.STR, 0.04), _t("Pounding", S.STR, 0.04, "charges 3% faster", _m(B.MOD_CHARGE, 0.03)),
				_t("Hammer arm", S.STR, 0.04, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02))]},   # fist -> wall
		{"toward": _n("Loaded Parry", "Parries fully charge your next charged blow.", _r(B.PARRY, {"kind": "timed_mod", "mod": B.MOD_CHARGE_READY, "v": 1.0, "secs": 6.0})),
			"smalls": [_t("Iron shell", S.DEF, 0.04, "parry window +3%", _m(B.MOD_PARRY, 0.03)),
				_t("Shield arm", S.DEF, 0.04), _t("Cold stone", S.HP, 0.05, "parry window +3%", _m(B.MOD_PARRY, 0.03))]},   # wall -> fist
		{"toward": _n("Iron Calm", "Numb enemies deal 15% less damage to you.", _m(B.MOD_DMG_TAKEN, -0.15, [{"k": "enemy_has", "status": St.NUMB}])),
			"smalls": [_t("Slab", S.DEF, 0.04, "-2% damage taken", _m(B.MOD_DMG_TAKEN, -0.02)),
				_t("Plated", S.DEF, 0.04), _t("Dense core", S.HP, 0.05, "Numb lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.NUMB}))]},   # wall -> quake
		{"toward": _n("Seismic Sense", "Your parry window is 15% longer while an enemy near you is Numb.",
				_m(B.MOD_PARRY, 0.15, [{"k": "near", "status": St.NUMB, "radius": 6.0, "v": 1}])),
			"smalls": [_t("Heavy tread", S.DEF, 0.04, "Numb lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.NUMB})),
				_t("Deep step", S.SPI, 0.04), _t("Stonefoot", S.DEF, 0.04, "parry window +3%", _m(B.MOD_PARRY, 0.03))]},   # quake -> wall
		{"toward": _n("Quake Step", "Charged blows Numb every enemy around you.", _r(B.CHARGED, {"kind": "nova", "at": "self", "radius": 5.0, "mult": 0.0, "status": St.NUMB})),
			"smalls": [_t("Tremble", S.STR, 0.04, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02)),
				_t("Rumble", S.STR, 0.04), _t("Anvil", S.SPD, 0.03, "charges 3% faster", _m(B.MOD_CHARGE, 0.03))]},   # quake -> fist
		{"toward": _n("Quick Release", "Right after a stun, your next charge is 50% faster.", _r(B.STUN, {"kind": "timed_mod", "mod": B.MOD_CHARGE, "v": 0.5, "secs": 3.0})),
			"smalls": [_t("Boulder grip", S.STR, 0.04, "charges 3% faster", _m(B.MOD_CHARGE, 0.03)),
				_t("Tight fist", S.DEF, 0.04), _t("Mass", S.HP, 0.05, "+2% blow damage", _m(B.MOD_HIT_DMG, 0.02))]},   # fist -> quake
	]
	return _web(&"magmaul", "Magmaul's mountain", hubs, keys, paths)


# --- Flarelock: the battery (step 529). Where you stand and how you aim; blasts and Burn. Every hub works for all six guns. ---------

static func _flarelock() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	var gun := {"k": "gun"}
	var hubs := [
		{"id": "sight", "name": "Sight",
			"a": _n("Far Eye", "Your gun hits on enemies more than 8 m away deal 15% more.", _m(B.MOD_HIT_DMG, 0.15, [gun, {"k": "enemy_beyond", "v": 8.0}])),
			"b": _n("Sure Footing", "You move 30% faster while aiming a gun.", _m(B.MOD_AIM_SPEED, 0.3))},
		{"id": "powder", "name": "Powder",
			"a": _n("Wide Bore", "Your blasts are 25% wider, Ember Load's too.", _m(B.MOD_BLAST_WIDTH, 0.25)),
			"b": _n("Hot Barrel", "Your gun hits on Burning enemies deal 15% more.", _m(B.MOD_HIT_DMG, 0.15, [gun, {"k": "enemy_has", "status": St.BURN}]))},
		{"id": "point", "name": "Point-blank",
			"a": _n("Muzzle Flash", "Your gun hits on enemies within 5 m deal 20% more.", _m(B.MOD_HIT_DMG, 0.2, [gun, {"k": "enemy_within", "v": 5.0}])),
			"b": _n("Backblast", "Your shots push enemies within 5 m back 1 m (Elites half as far, bosses never).",
				_r(B.HIT, {"kind": "push", "v": 1.0}, 1.0, [gun, {"k": "shot_first"}, {"k": "unblocked"}, {"k": "enemy_within", "v": 5.0}]))},
	]
	var keys := [
		_n("Long Watch", "Each aimed shot that hits the same enemy makes the next ones hit it 6% harder, up to 30%, until you stop aiming or hit another instead. Drawback: you take 18% more damage while aiming.",
			[_r(B.HIT, {"kind": "focus", "v": 0.06, "max": 5}, 1.0, [{"k": "aimed"}, {"k": "unblocked"}]), _m(B.MOD_DMG_TAKEN, 0.18, [{"k": "aiming"}])], P.KEY),
		_n("Powder Keg", "Enemies you kill with a gun burst in fire (4 m) for the damage of the hit that killed them. Drawback: -10% max HP.",
			_r(B.KILL, {"kind": "nova", "at": "enemy", "radius": 4.0, "mult": 1.0, "status": St.BURN, "blast": true}, 1.0, [gun]), P.KEY, {S.HP: -0.10}),
		_n("Snap Shot", "For 2 s after you let go of Aim, your shots are sure crits, at most every 4 s. Drawback: aimed shots hit 10% weaker.",
			[_r(B.AIM_END, {"kind": "crit_window", "secs": 2.0, "cd": 4.0}), _m(B.MOD_HIT_DMG, -0.10, [{"k": "aimed"}])], P.KEY),
	]
	var paths := [
		{"toward": _n("Marked Target", "A third of your aimed shots Expose the first enemy they hit.", _r(B.SHOT_HIT, _st(St.EXPOSED), 0.33, [{"k": "aimed"}])),
			"smalls": [_t("Level barrel", S.STR, 0.04, "+2% gun damage", _m(B.MOD_HIT_DMG, 0.02, [gun])),
				_t("Slow breath", S.WIS, 0.04, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02)),
				_t("Range finder", S.STR, 0.03, "Exposed lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.EXPOSED}))]},   # sight -> powder
		{"toward": _n("Slow Fuse", "Your charged shots set enemies Burning.", _r(B.CHARGED, _st(St.BURN), 1.0, [gun])),
			"smalls": [_t("Dry powder", S.STR, 0.04, "Burn hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BURN})),
				_t("Steady hammer", S.SPD, 0.03, "charges 3% faster", _m(B.MOD_CHARGE, 0.03)),
				_t("Long match", S.STR, 0.04, "Burn lasts 10% longer", _m(B.MOD_STATUS_SECS, 0.1, [], {"status": St.BURN}))]},   # powder -> sight
		{"toward": _n("Bank the Fire", "After a kill, your charges are 50% faster for 4 s.", _r(B.KILL, {"kind": "timed_mod", "mod": B.MOD_CHARGE, "v": 0.5, "secs": 4.0})),
			"smalls": [_t("Packed wadding", S.STR, 0.04, "charges 3% faster", _m(B.MOD_CHARGE, 0.03)),
				_t("Black smoke", S.HP, 0.04), _t("Hot breech", S.STR, 0.03, "+2% gun damage", _m(B.MOD_HIT_DMG, 0.02, [gun]))]},   # powder -> point
		{"toward": _n("Chain Reaction", "A Burning enemy that dies passes its Burn to the nearest one, also when the Burn killed it.",
				[_r(B.KILL, {"kind": "spread_status", "status": St.BURN, "radius": 6.0}, 1.0, [{"k": "enemy_has", "status": St.BURN}]),
					_r(B.DOT_KILL, {"kind": "spread_status", "status": St.BURN, "radius": 6.0})]),
			"smalls": [_t("Scatter sparks", S.STR, 0.04, "Burn lasts 10% longer", _m(B.MOD_STATUS_SECS, 0.1, [], {"status": St.BURN})),
				_t("Loose shot", S.STR, 0.03, "+2% crit chance", _m(B.MOD_CRIT_CHANCE, 0.02)),
				_t("Cinder wind", S.SPI, 0.04, "Burn hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BURN}))]},   # point -> powder
		{"toward": _n("Fall Back", "30% of the hits you take make you Hastened for 3 s.", _r(B.TAKEN, _buff(St.HASTENED, 3.0), 0.3)),
			"smalls": [_t("Loose holster", S.SPD, 0.04), _t("Close quarters", S.STR, 0.03, "+2% gun damage", _m(B.MOD_HIT_DMG, 0.02, [gun])),
				_t("Side step", S.SPD, 0.03, "move 5% faster while aiming", _m(B.MOD_AIM_SPEED, 0.05))]},   # point -> sight
		{"toward": _n("Holdout", "You take 10% less damage from enemies within 5 m.", _m(B.MOD_DMG_TAKEN, -0.1, [{"k": "enemy_within", "v": 5.0}])),
			"smalls": [_t("Braced stock", S.HP, 0.04, "move 5% faster while aiming", _m(B.MOD_AIM_SPEED, 0.05)),
				_t("Slag collar", S.DEF, 0.04), _t("Firm stance", S.HP, 0.04, "crits +5% damage", _m(B.MOD_CRIT_DMG, 0.05))]},   # sight -> point
	]
	return _web(&"flarelock", "Flarelock's battery", hubs, keys, paths)


# --- Ashveil: the script. Burning enemies, reactions, and the MP that pays for it. Everything works for the staff and the wand alike, so
# --- nothing hangs on a finisher: a staff's held spell restarts the combo (step 536). ------------------------------

static func _ashveil() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	var hubs := [
		{"id": "brand", "name": "Brand",
			"a": _n("Cinder Script", "Burn from your spells lasts 40% longer.", _m(B.MOD_STATUS_SECS, 0.4, [{"k": "by_spell"}], {"status": St.BURN})),
			"b": _n("Fanned Embers", "Your spells hit Burning enemies 10% harder.", _m(B.MOD_SPELL_DMG, 0.1, [{"k": "enemy_has", "status": St.BURN}]))},
		{"id": "omen", "name": "Omen",
			"a": _n("Twin Verse", "15% of your spell hits apply Weaken.", _r(B.SPELL_HIT, _st(St.WEAKEN), 0.15)),
			"b": _n("Loose Thread", "The reactions you set off hit 25% harder.", _m(B.MOD_REACT_DMG, 0.25))},
		{"id": "well", "name": "Well",
			"a": _n("Borrowed Breath", "Your weapon hits give back 60% more MP.", _m(B.MOD_HIT_MP, 0.6)),
			"b": _n("Deep Draught", "Your spells cost 8% less MP.", _m(B.MOD_SPELL_COST, -0.08))},
	]
	var keys := [
		_n("Carried Flame", "When a spell of yours sets off a reaction, the enemy is left Burning. Drawback: your weapon hits deal 15% less.",
			[_r(B.REACTION, {"kind": "apply_status", "status": St.BURN, "of_reaction": true}, 1.0, [{"k": "by_spell"}]), _m(B.MOD_HIT_DMG, -0.15)], P.KEY),
		_n("Blood Ink", "A spell you can't afford takes the missing MP from your HP, but never your last HP. Healing spells still need MP. Drawback: healing is 25% weaker on you.",
			[_m(B.LOCK_BLOOD_CAST, 1.0), _m(B.MOD_HEALING, -0.25)], P.KEY),
		_n("Full Well", "Spells you cast above 70% MP hit 15% harder. Drawback: those you cast below 30% MP hit 15% weaker.",
			[_m(B.MOD_SPELL_DMG, 0.15, [{"k": "mp_above", "v": 0.7}]), _m(B.MOD_SPELL_DMG, -0.15, [{"k": "mp_below", "v": 0.3}])], P.KEY),
	]
	var paths := [
		{"toward": _n("Ember Hex", "A fifth of your spell hits on Burning enemies leave them Exposed.", _r(B.SPELL_HIT, _st(St.EXPOSED), 0.2, [{"k": "enemy_has", "status": St.BURN}])),
			"smalls": [_t("Drawn glyph", S.WIS, 0.03, "+2% spell damage", _m(B.MOD_SPELL_DMG, 0.02)),
				_t("Smoked quill", S.SPI, 0.04, "Burn lasts 10% longer", _m(B.MOD_STATUS_SECS, 0.1, [], {"status": St.BURN})),
				_t("Red margin", S.WIS, 0.03, "Exposed lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.EXPOSED}))]},   # brand -> omen
		{"toward": _n("Last Word", "A reaction makes your next damaging spell hit 20% harder (within 6 s).", _r(B.REACTION, {"kind": "next_spell", "name": "Last Word", "v": 0.2})),
			"smalls": [_t("Slow omen", S.WIS, 0.04, "Weaken lasts 15% longer", _m(B.MOD_STATUS_SECS, 0.15, [], {"status": St.WEAKEN})),
				_t("Struck match", S.SPI, 0.03, "reactions hit 5% harder", _m(B.MOD_REACT_DMG, 0.05)),
				_t("Kindling verse", S.WIS, 0.03, "+2% spell damage", _m(B.MOD_SPELL_DMG, 0.02))]},   # omen -> brand
		{"toward": _n("Unwritten", "A reaction restores 3% of max MP.", _r(B.REACTION, {"kind": "mp", "v": 0.03})),
			"smalls": [_t("Grey reading", S.SPI, 0.04, "reactions hit 5% harder", _m(B.MOD_REACT_DMG, 0.05)),
				_t("Cold inkstone", S.MP, 0.05), _t("Turned page", S.WIS, 0.03, "spells cost 2% less", _m(B.MOD_SPELL_COST, -0.02))]},   # omen -> well
		{"toward": _n("Dry Quill", "Below half MP, your weapon hits deal 15% more.", _m(B.MOD_HIT_DMG, 0.15, [{"k": "mp_below", "v": 0.5}])),
			"smalls": [_t("Worn nib", S.WIS, 0.04, "+2% weapon damage", _m(B.MOD_HIT_DMG, 0.02)),
				_t("Thrifty hand", S.MP, 0.04, "weapon hits give back 10% more MP", _m(B.MOD_HIT_MP, 0.1)),
				_t("Quick wrist", S.SPD, 0.03, "+2% weapon damage", _m(B.MOD_HIT_DMG, 0.02))]},   # well -> omen
		{"toward": _n("Kept Embers", "Burning enemies that die restore 4% of max MP, also when the Burn killed them.",
				[_r(B.KILL, {"kind": "mp", "v": 0.04}, 1.0, [{"k": "enemy_has", "status": St.BURN}]), _r(B.DOT_KILL, {"kind": "mp", "v": 0.04}, 1.0, [{"k": "enemy_has", "status": St.BURN}])]),
			"smalls": [_t("Full lamp", S.MP, 0.05, "spells cost 2% less", _m(B.MOD_SPELL_COST, -0.02)),
				_t("Ember jar", S.MP, 0.04, "Burn hurts 10% more", _m(B.MOD_STATUS_DMG, 0.1, [], {"status": St.BURN})),
				_t("Warm hands", S.WIS, 0.03, "+2% spell damage", _m(B.MOD_SPELL_DMG, 0.02))]},   # well -> brand
		{"toward": _n("Smoke Veil", "Casting a spell hides you in smoke: you take 10% less damage for 3 s.", _r(B.SPELL_CAST, {"kind": "timed_mod", "mod": B.MOD_DMG_TAKEN, "v": -0.1, "secs": 3.0})),
			"smalls": [_t("Thick smoke", S.HP, 0.04), _t("Curled ash", S.DEF, 0.04),
				_t("Drifting step", S.SPD, 0.04)]},   # brand -> well
	]
	return _web(&"ashveil", "Ashveil's script", hubs, keys, paths)
