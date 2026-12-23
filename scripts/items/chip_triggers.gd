class_name ChipTriggers
extends RefCounted
## Step 152 (Builds B3, GDD 22): turns a trigger chip into a BuildEvents rule and its text.
## The data is `Tuning.TRIGGER_CHIPS`; per-grade arrays `a` (chance), `v` (effect size), `every` and `long` are
## indexed by the chip's grade.

const SOURCE := &"chips"


static func _at(d: Dictionary, key: String, grade: int, fallback: float) -> float:
	var arr: Array = d.get(key, [])
	return float(arr[clampi(grade, 0, arr.size() - 1)]) if not arr.is_empty() else fallback


## The rule ({} when the key is unknown, so a stale save's chip is just inert).
static func rule(c: ChipDef) -> Dictionary:
	var d := c.trig_data()
	if d.is_empty():
		return {}
	var eff: Dictionary = (d.effect as Dictionary).duplicate()
	if d.has("v"):
		eff["v"] = _at(d, "v", c.grade, 0.0)
	var long := _at(d, "long", c.grade, 1.0)
	if long != 1.0:   # step 433: a chip that already always fires lasts longer at Delta
		if eff.has("secs"):
			eff["secs"] = float(eff.secs) * long
		else:
			eff["secs_mult"] = long
	var r := {"trigger": StringName(d.trigger), "chance": _at(d, "a", c.grade, 1.0),
		"conds": (d.get("conds", []) as Array).duplicate(true), "effect": eff, "source": SOURCE}
	if d.has("every"):
		r["every"] = int(_at(d, "every", c.grade, 0.0))
	if d.trigger == "hit" or d.trigger == "crit" or d.trigger == "finisher" or d.trigger == "charged":
		if eff.get("kind", "") == "apply_status" and r.conds.is_empty():
			r.conds.append({"k": "unblocked"})
	return r


static func text(c: ChipDef) -> String:
	var d := c.trig_data()
	if d.is_empty():
		return "does nothing (unknown trigger)"
	var t: String = d.text
	t = t.replace("%a", "%d%% of the time" % roundi(_at(d, "a", c.grade, 1.0) * 100) if _at(d, "a", c.grade, 1.0) < 1.0 else "always")
	t = t.replace("%v", "%d%%" % roundi(_at(d, "v", c.grade, 0.0) * 100))
	var every := roundi(_at(d, "every", c.grade, 0.0))
	t = t.replace("%e", "%d%s" % [every, "th" if every >= 4 else "rd"])
	var long := _at(d, "long", c.grade, 1.0)
	if t.contains("%s"):
		t = t.replace("%s", "%s s" % String.num(float(d.effect.get("secs", 0.0)) * long, 1).trim_suffix(".0"))
	elif long != 1.0:
		t += ", which lasts %d%% longer" % roundi((long - 1.0) * 100)
	return t


## Step 223: the summed `v` of the passive (lab) chips of this key socketed in these pieces.
static func passive_value(pieces: Array, key: StringName) -> float:
	var v := 0.0
	for g in pieces:
		for c in (g as GearItem).chips:
			if c != null and (c as ChipDef).family == ChipDef.Family.TRIGGER and (c as ChipDef).trig == key:
				v += _at((c as ChipDef).trig_data(), "v", (c as ChipDef).grade, 0.0)
	return v


## The rules of every trigger chip socketed in these pieces (weapon, core, board).
static func rules_for(pieces: Array) -> Array:
	var out: Array = []
	for g in pieces:
		for c in (g as GearItem).chips:
			if c != null and (c as ChipDef).family == ChipDef.Family.TRIGGER:
				var r := rule(c)
				if not r.is_empty():
					out.append(r)
	return out
