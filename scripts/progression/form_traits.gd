class_name FormTraits
extends RefCounted
## Step 170 (Builds B7, GDD 22 "Form traits"): every form has one SIGNATURE trait (always on) and each evolved form
## has a pool of three MINOR traits, one of which you pick at the Evolution Shrine (permanent, like the branch).
## All are BuildEvents rules (source `trait`). Earlier forms' traits stay active, as their trees do.
## `PlayerProgress.minor_traits`: form id -> trait id.

const SOURCE := &"trait"


static func _r(trigger: StringName, effect: Dictionary, chance := 1.0, conds: Array = [], every := 0) -> Dictionary:
	return Ascendancy._r(trigger, effect, chance, conds, every)


static func _t(id: String, label: String, text: String, rule: Dictionary) -> Dictionary:
	return {"id": StringName(id), "name": label, "text": text, "rule": rule}


static func signature(form: StringName) -> Dictionary:
	var B := BuildEvents
	var St := Enums.Status
	match form:
		&"cindrel": return _t("smoulder", "Smouldering hide", "Every 4th hit sets the enemy Burning.",
			_r(B.HIT, {"kind": "apply_status", "status": St.BURN}, 1.0, [], 4))
		&"pyrefang": return _t("fang_fire", "Fang-fire", "Your crits add 2 s to a Burn already on the enemy.",
			_r(B.CRIT, {"kind": "extend_status", "status": St.BURN, "secs": 2.0}))
		&"magmaul": return _t("slag_will", "Slagbound will", "Each stun you land builds a stack of Fortified (5 s).",
			_r(B.STUN, {"kind": "buff_self", "status": St.FORTIFIED, "secs": 5.0, "add_stack": true}))
		&"flarelock": return _t("ember_load", "Ember Load", "Every 5th shot that lands bursts in fire, for half its damage, and sets what it reaches Burning.",
			_r(B.SHOT_HIT, {"kind": "nova", "at": "enemy", "radius": 3.0, "mult": 0.5, "status": St.BURN, "blast": true, "whole_shot": true}, 1.0, [], 5))
		&"ashveil": return _t("warm_ink", "Warm Ink", "Every 4th weapon hit restores 3% of max MP (less with a fast weapon).", _r(B.HIT, {"kind": "mp", "v": 0.03, "by_pace": true}, 1.0, [], 4))
	return {}


static func minors(form: StringName) -> Array:
	var B := BuildEvents
	var St := Enums.Status
	match form:
		&"pyrefang": return [
			_t("keen_nose", "Keen nose", "Dodging makes your blows hit 15% harder for 4 s.",
				_r(B.DODGE, {"kind": "damage_buff", "v": 0.15, "secs": 4.0})),
			_t("cinder_pelt", "Cinder pelt", "A fifth of the hits you take set the attacker Burning.",
				_r(B.TAKEN, {"kind": "apply_status", "status": St.BURN}, 0.2)),
			_t("hunters_rest", "Hunter's rest", "Finishers heal 3% of max HP.", _r(B.FINISHER, {"kind": "heal", "v": 0.03})),
		]
		&"magmaul": return [
			_t("slag_plate", "Slag plate", "Blocked blows raise a barrier worth 3% of max HP.", _r(B.GUARD, {"kind": "barrier", "v": 0.03})),
			_t("tremor", "Tremor", "Charged blows Weaken the enemy.", _r(B.CHARGED, {"kind": "apply_status", "status": St.WEAKEN})),
			_t("molten_calm", "Molten calm", "Below 40% HP, kills heal 8% of max HP.",
				_r(B.KILL, {"kind": "heal", "v": 0.08}, 1.0, [{"k": "hp_below", "v": 0.4}])),
		]
		&"flarelock": return [
			_t("last_cartridge", "Last Cartridge", "A kill fully charges your next shot (within 6 s).",
				_r(B.KILL, {"kind": "timed_mod", "mod": B.MOD_CHARGE_READY, "v": 1.0, "secs": 6.0})),
			_t("soot_cloak", "Soot Cloak", "A fifth of the hits you take raise a barrier worth 4% of max HP.", _r(B.TAKEN, {"kind": "barrier", "v": 0.04}, 0.2)),
			_t("marker_round", "Marker Round", "A quarter of your crits apply Exposed.", _r(B.CRIT, {"kind": "apply_status", "status": St.EXPOSED}, 0.25)),
		]
		&"ashveil": return [
			_t("rising_smoke", "Rising Smoke", "Every 5th spell you cast makes you Hastened for 4 s.", _r(B.SPELL_CAST, {"kind": "buff_self", "status": St.HASTENED, "secs": 4.0}, 1.0, [], 5)),
			_t("bitter_ash", "Bitter Ash", "A quarter of the hits you take Weaken the attacker.", _r(B.TAKEN, {"kind": "apply_status", "status": St.WEAKEN}, 0.25)),
			_t("full_inkwell", "Full Inkwell", "Above 70% MP, you take 8% less damage.", {"mod": B.MOD_DMG_TAKEN, "v": -0.08, "conds": [{"k": "mp_above", "v": 0.7}]}),
		]
	return []


static func minor(form: StringName, id: StringName) -> Dictionary:
	for m in minors(form):
		if m.id == id:
			return m
	return {}


static func picked(p: PlayerProgress, form: StringName) -> StringName:
	var id := StringName(p.minor_traits.get(form, &""))
	return id if not minor(form, id).is_empty() else &""


## Forms in your line that have a pool and no pick yet (a new evolution, or an older save).
static func pending(p: PlayerProgress) -> Array:
	return PassiveTrees.lineage(p.form_id).filter(func(f): return not minors(f).is_empty() and picked(p, f) == &"")


## Permanent: a form's pick can't be changed.
static func pick(p: PlayerProgress, form: StringName, id: StringName) -> bool:
	if picked(p, form) != &"" or minor(form, id).is_empty() or not PassiveTrees.lineage(p.form_id).has(form):
		return false
	p.minor_traits[form] = id
	return true


static func rules(p: PlayerProgress) -> Array:
	var out: Array = []
	for f in PassiveTrees.lineage(p.form_id):
		var sig := signature(f)
		if not sig.is_empty():
			out.append(_tag(sig.rule))
		var m := minor(f, picked(p, f))
		if not m.is_empty():
			out.append(_tag(m.rule))
	return out


static func _tag(rule: Dictionary) -> Dictionary:
	var r := rule.duplicate(true)
	r["source"] = SOURCE
	return r
