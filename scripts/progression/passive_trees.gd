class_name PassiveTrees
extends RefCounted
## The trees themselves (step 158 framework, step 164 content, Builds B7). Each form has 35 nodes: the free
## start, four arms of 4 small + 1 side small stat nodes, 2 notables and 1 keystone, and 2 bridge notables
## that join neighbouring arms. Small nodes are % (GDD 22: "+6% HP", never a flat stat); notables and keystones
## are rules in the shared trigger language. Later trees must not repeat earlier ones, so Pyrefang and Magmaul
## lean on different stats and triggers than Cindrel. Prices are Tuning.TREE_COST, provisional until B15.

const P := preload("res://scripts/progression/passive_tree.gd")
const S := Enums.Stat


static func for_form(id: StringName) -> PassiveTree:
	if ElementTree.is_element_form(id):   # step 167 (B14): the five element trees
		return ElementTrees.for_form(id)
	match id:
		&"cindrel": return _cindrel()
		&"pyrefang": return _pyrefang()
		&"magmaul": return _magmaul()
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


const _R := [0.16, 0.30, 0.45, 0.58, 0.70, 0.84, 0.98]   ## trunk radii: small small NOTABLE small small NOTABLE KEY


static func _s(label: String, stat: int, share: float, stat2: int = -1, share2: float = 0.0) -> Dictionary:
	var pct := {stat: share}
	if stat2 >= 0:
		pct[stat2] = share2
	return {"name": label, "kind": P.SMALL, "pct": pct, "text": "", "rule": {}}


static func _n(label: String, text: String, rule: Dictionary, kind: StringName = P.NOTABLE) -> Dictionary:
	return {"name": label, "kind": kind, "pct": {}, "text": text, "rule": rule}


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


## Lays four arms round the start. Each arm is {id, deg, trunk: 7 specs, side: 1 small spec}; bridges are
## {id, a, b, spec} joining the 4th trunk node of two arms. The tree is plain data from here on.
static func _build(form: StringName, label: String, arms: Array, bridges: Array) -> PassiveTree:
	var list: Array = [P.node(&"start", "Banked coals", P.START, Vector2.ZERO, [], "Where the tree begins.")]
	var pos := {}
	for arm in arms:
		var dir := Vector2.from_angle(deg_to_rad(float(arm.deg)))
		var side := dir.rotated(PI / 2.0)
		for i in 7:
			var id := StringName("%s%d" % [arm.id, i])
			var spec: Dictionary = arm.trunk[i]
			var links: Array = [StringName("%s%d" % [arm.id, i + 1])] if i < 6 else []
			if i == 0:
				list[0].links.append(id)
			var at: Vector2 = dir * float(_R[i])
			pos[id] = at
			if i == 1:
				links.append(StringName("%ss" % arm.id))
			list.append(P.node(id, spec.name, spec.kind, at, links, spec.text, spec.pct, spec.rule))
		var sp: Dictionary = arm.side
		var sat: Vector2 = dir * float(_R[1] + 0.12) + side * 0.17
		list.append(P.node(StringName("%ss" % arm.id), sp.name, sp.kind, sat, [], sp.text, sp.pct, sp.rule))
	for b in bridges:
		var mid: Vector2 = ((pos[StringName(b.a)] + pos[StringName(b.b)]) * 0.5)
		var sp: Dictionary = b.spec
		list.append(P.node(StringName(b.id), sp.name, sp.kind, mid * 0.9, [StringName(b.a), StringName(b.b)], sp.text, sp.pct, sp.rule))
	return P.make(form, label, Tuning.TREE_RING_SPEND, list)


# --- Cindrel: the first embers. Plain stats and the simplest triggers; the other trees build on top. -------------

static func _cindrel() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	return _build(&"cindrel", "Cindrel's embers", [
		{"id": "ember", "deg": -90, "trunk": [
			_s("Warm blood", S.HP, 0.04), _s("Deep coals", S.HP, 0.05),
			_n("Cinder feast", "Kills raise a barrier worth 3% of max HP.", _r(B.KILL, {"kind": "barrier", "v": 0.03})),
			_s("Banked heat", S.HP, 0.05), _s("Hearth", S.HP, 0.06, S.DEF, 0.02),
			_n("Kindling", "12% of hits Burn the enemy.", _r(B.HIT, _st(St.BURN), 0.12)),
			_n("Cinder Heart", "A quarter of the hits you take raise a barrier worth 5% of max HP.",
				_r(B.TAKEN, {"kind": "barrier", "v": 0.05}, 0.25), P.KEY)],
			"side": _s("Glow", S.MP, 0.05)},
		{"id": "claw", "deg": 0, "trunk": [
			_s("Hot grip", S.STR, 0.04), _s("Forged hand", S.STR, 0.05),
			_n("Searing mark", "Half of your crits apply Exposed.", _r(B.CRIT, _st(St.EXPOSED), 0.5)),
			_s("Tempered claw", S.STR, 0.05), _s("Heavy hand", S.STR, 0.06),
			_n("Hot blood", "Half of your kills make you Hastened for 3 s.", _r(B.KILL, _buff(St.HASTENED, 3.0), 0.5)),
			_n("Kindled Fang", "Crits make your blows hit 20% harder for 2.5 s.",
				_r(B.CRIT, {"kind": "damage_buff", "v": 0.2, "secs": 2.5}), P.KEY)],
			"side": _s("Spark of will", S.SPD, 0.04)},
		{"id": "hide", "deg": 90, "trunk": [
			_s("Cooled plates", S.DEF, 0.05), _s("Slag hide", S.DEF, 0.06),
			_n("Slag skin", "A fifth of the hits you take make you Fortified for 3 s.", _r(B.TAKEN, _buff(St.FORTIFIED, 3.0), 0.2)),
			_s("Ash layer", S.DEF, 0.06), _s("Ember mail", S.DEF, 0.05, S.HP, 0.02),
			_n("Ashen veil", "Blocked blows raise a barrier worth 4% of max HP.", _r(B.GUARD, {"kind": "barrier", "v": 0.04})),
			_n("Last Ember", "Below 30% HP, a third of the hits you take raise a barrier worth 12% of max HP.",
				_r(B.TAKEN, {"kind": "barrier", "v": 0.12}, 0.33, [{"k": "hp_below", "v": 0.3}]), P.KEY)],
			"side": _s("Cinder skin", S.SPI, 0.05)},
		{"id": "spark", "deg": 180, "trunk": [
			_s("Kindled mind", S.WIS, 0.05), _s("Bright thought", S.WIS, 0.05),
			_n("Spark well", "Half of your spells refill 3% of max MP.", _r(B.SPELL_CAST, {"kind": "mp", "v": 0.03}, 0.5)),
			_s("Clear flame", S.MP, 0.06), _s("Quick wit", S.SPI, 0.05, S.WIS, 0.02),
			_n("Quick kindle", "40% of spell hits Burn the enemy.", _r(B.SPELL_HIT, _st(St.BURN), 0.4)),
			_n("Wildfire", "Spell hits make your next blows hit 25% harder for 4 s.",
				_r(B.SPELL_HIT, {"kind": "damage_buff", "v": 0.25, "secs": 4.0}), P.KEY)],
			"side": _s("Steady hand", S.SPD, 0.04)},
	], [
		{"id": "warm_hands", "a": "ember3", "b": "claw3", "spec": _n("Warm hands", "Hits on a Burning enemy sometimes hit 10% harder for 3 s.",
			_r(B.HIT, {"kind": "damage_buff", "v": 0.1, "secs": 3.0}, 0.15, [{"k": "enemy_has", "status": St.BURN}]))},
		{"id": "tempered", "a": "hide3", "b": "spark3", "spec": _n("Tempered will", "Parries raise a barrier worth 4% of max HP.", _r(B.PARRY, {"kind": "barrier", "v": 0.04}))},
	])


# --- Pyrefang: speed, crits and bleeding. Leans on SPD, crits and every-Nth-attack rules. ---------------------

static func _pyrefang() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	return _build(&"pyrefang", "Pyrefang's hunt", [
		{"id": "fang", "deg": -45, "trunk": [
			_s("Sharp bite", S.STR, 0.03, S.SPD, 0.02), _s("Long jaw", S.STR, 0.04),
			_n("Bleeding fang", "Finishers apply Bleed.", _r(B.FINISHER, _st(St.BLEED))),
			_s("Flame teeth", S.STR, 0.04, S.SPD, 0.02), _s("Keen edge", S.SPD, 0.04),
			_n("Carrion rush", "Kills make you Hastened for 4 s.", _r(B.KILL, _buff(St.HASTENED, 4.0))),
			_n("Predator", "A third of your crits strike again for 40% damage.",
				_r(B.CRIT, {"kind": "extra_strike", "v": 0.4, "delay": 0.1}, 0.33), P.KEY)],
			"side": _s("Scent of blood", S.WIS, 0.04)},
		{"id": "haste", "deg": 45, "trunk": [
			_s("Light paws", S.SPD, 0.04), _s("Quick turn", S.SPD, 0.05),
			_n("Winding up", "Every 4th attack hits 20% harder for 1.2 s.", _r(B.ATTACK, {"kind": "damage_buff", "v": 0.2, "secs": 1.2}, 1.0, [], 4)),
			_s("Wind in the fur", S.SPD, 0.05), _s("Drive", S.SPD, 0.04, S.STR, 0.02),
			_n("Slipstream", "Dodging makes you Hastened for 3 s.", _r(B.DODGE, _buff(St.HASTENED, 3.0))),
			_n("Fox fire", "Every 5th attack strikes again for 60% damage.",
				_r(B.ATTACK, {"kind": "extra_strike", "v": 0.6, "delay": 0.12}, 1.0, [], 5), P.KEY)],
			"side": _s("Stride", S.HP, 0.04)},
		{"id": "flame", "deg": 135, "trunk": [
			_s("Hot breath", S.SPI, 0.04), _s("Fire in the throat", S.WIS, 0.05),
			_n("Flare feed", "A third of spell hits Burn the enemy.", _r(B.SPELL_HIT, _st(St.BURN), 0.33)),
			_s("Roaring", S.SPI, 0.05), _s("Wide flame", S.WIS, 0.05, S.MP, 0.03),
			_n("Flame font", "Kills refill 6% of max MP.", _r(B.KILL, {"kind": "mp", "v": 0.06})),
			_n("Pyre", "Spell hits on a Burning enemy make your blows hit 25% harder for 3 s.",
				_r(B.SPELL_HIT, {"kind": "damage_buff", "v": 0.25, "secs": 3.0}, 1.0, [{"k": "enemy_has", "status": St.BURN}]), P.KEY)],
			"side": _s("Ember lungs", S.MP, 0.05)},
		{"id": "pelt", "deg": 225, "trunk": [
			_s("Singed pelt", S.DEF, 0.04), _s("Lean muscle", S.HP, 0.04),
			_n("Hot pelt", "A fifth of the hits you take make you Hastened for 3 s.", _r(B.TAKEN, _buff(St.HASTENED, 3.0), 0.2)),
			_s("Thick fur", S.DEF, 0.04, S.SPD, 0.02), _s("Wiry", S.HP, 0.05),
			_n("Counter flare", "Parries make your blows hit 30% harder for 5 s.", _r(B.PARRY, {"kind": "damage_buff", "v": 0.3, "secs": 5.0})),
			_n("Cornered", "Below 35% HP, a third of the hits you take raise a barrier worth 10% of max HP.",
				_r(B.TAKEN, {"kind": "barrier", "v": 0.1}, 0.33, [{"k": "hp_below", "v": 0.35}]), P.KEY)],
			"side": _s("Tough hide", S.SPI, 0.04)},
	], [
		{"id": "red_trail", "a": "fang3", "b": "haste3", "spec": _n("Red trail", "Crits on a Bleeding enemy make you Hastened for 2 s.",
			_r(B.CRIT, _buff(St.HASTENED, 2.0), 1.0, [{"k": "enemy_has", "status": St.BLEED}]))},
		{"id": "ash_run", "a": "flame3", "b": "pelt3", "spec": _n("Ash run", "Casting a spell makes you Hastened for 2 s.", _r(B.SPELL_CAST, _buff(St.HASTENED, 2.0), 0.5))},
	])


# --- Magmaul: bulk, Fortify, charged blows and guards. Leans on HP, DEF, STR and guard/parry/charged rules. -------

static func _magmaul() -> PassiveTree:
	var B := BuildEvents
	var St := Enums.Status
	return _build(&"magmaul", "Magmaul's mountain", [
		{"id": "slag", "deg": -135, "trunk": [
			_s("Thick slag", S.HP, 0.05), _s("Dense core", S.HP, 0.06),
			_n("Molten plating", "A third of the hits you take make you Fortified for 4 s.", _r(B.TAKEN, _buff(St.FORTIFIED, 4.0), 0.33)),
			_s("Rock marrow", S.HP, 0.06, S.DEF, 0.02), _s("Mass", S.HP, 0.06),
			_n("Stone heart", "Kills raise a barrier worth 4% of max HP.", _r(B.KILL, {"kind": "barrier", "v": 0.04})),
			_n("Unmoved", "A third of the hits you take raise a barrier worth 8% of max HP.",
				_r(B.TAKEN, {"kind": "barrier", "v": 0.08}, 0.33), P.KEY)],
			"side": _s("Magma veins", S.SPI, 0.04)},
		{"id": "fist", "deg": -45, "trunk": [
			_s("Cooled knuckles", S.STR, 0.05), _s("Pounding", S.STR, 0.06),
			_n("Crushing blow", "Charged blows apply Weaken.", _r(B.CHARGED, _st(St.WEAKEN))),
			_s("Hammer arm", S.STR, 0.06), _s("Boulder grip", S.STR, 0.05, S.HP, 0.02),
			_n("Rend plate", "Charged blows apply Exposed.", _r(B.CHARGED, _st(St.EXPOSED))),
			_n("Landslide", "Charged blows strike again for 70% damage.",
				_r(B.CHARGED, {"kind": "extra_strike", "v": 0.7, "delay": 0.15}), P.KEY)],
			"side": _s("Tight fist", S.DEF, 0.04)},
		{"id": "quake", "deg": 45, "trunk": [
			_s("Heavy tread", S.STR, 0.04, S.DEF, 0.03), _s("Deep step", S.DEF, 0.05),
			_n("Shock wave", "Every 3rd attack strikes again for 40% damage.", _r(B.ATTACK, {"kind": "extra_strike", "v": 0.4, "delay": 0.12}, 1.0, [], 3)),
			_s("Tremor", S.STR, 0.05), _s("Bedrock", S.DEF, 0.05, S.HP, 0.02),
			_n("Dazing hits", "8% of hits Numb the enemy.", _r(B.HIT, _st(St.NUMB), 0.08)),
			_n("Breaker", "Finishers on a Weakened enemy make your blows hit 30% harder for 2.5 s.",
				_r(B.FINISHER, {"kind": "damage_buff", "v": 0.3, "secs": 2.5}, 1.0, [{"k": "enemy_has", "status": St.WEAKEN}]), P.KEY)],
			"side": _s("Anvil", S.SPD, 0.03)},
		{"id": "wall", "deg": 135, "trunk": [
			_s("Iron shell", S.DEF, 0.05), _s("Shield arm", S.DEF, 0.06),
			_n("Bulwark", "Blocked blows raise a barrier worth 3% of max HP.", _r(B.GUARD, {"kind": "barrier", "v": 0.03})),
			_s("Slab", S.DEF, 0.06), _s("Plated", S.DEF, 0.05, S.SPI, 0.03),
			_n("Rebuke", "Parries make your blows hit 35% harder for 5 s.", _r(B.PARRY, {"kind": "damage_buff", "v": 0.35, "secs": 5.0})),
			_n("Fortress", "Blocked blows make you Fortified for 4 s.",
				_r(B.GUARD, _buff(St.FORTIFIED, 4.0)), P.KEY)],
			"side": _s("Cold stone", S.HP, 0.05)},
	], [
		{"id": "pressure", "a": "slag3", "b": "fist3", "spec": _n("Pressure", "Charged blows raise a barrier worth 2% of max HP.", _r(B.CHARGED, {"kind": "barrier", "v": 0.02}))},
		{"id": "settle", "a": "quake3", "b": "wall3", "spec": _n("Settling", "Hits on a Numb enemy raise a barrier worth 2% of max HP.",
			_r(B.HIT, {"kind": "barrier", "v": 0.02}, 1.0, [{"k": "enemy_has", "status": St.NUMB}]))},
	])
