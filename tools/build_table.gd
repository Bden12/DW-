extends SceneTree
## Plan row B15 part 2 (GDD 22 "Economy targets"): what each build piece is worth ALONE, worked out from the real data
## (Tuning, BuildEvents rules), no bot run, like dps_table.gd. One row per piece:
##   off  = extra single-target damage as a % of the weapon's own damage per second (damage buffs, extra strikes,
##          bleed / burn / poison ticks, Exposed and Weaken as damage multipliers; reactions per cooldown),
##   sus  = HP kept per second as a % of max HP (heals, barriers; Fortified as damage cut x the damage you take),
##   util = what is neither (haste, MP, other statuses), listed so a row is never silently 0.
## A piece is flagged USELESS if off, sus and util are all 0 under the model, and TOP / LOW when it sits beyond
## 2x the median of the group's non-zero pieces (and at least 25% off or 1.5%/s sus) (keystones, notables, relic slot 1, relic slot 2, weapon perks, trigger chips).
##   $GODOT --headless --path . --script res://tools/build_table.gd [-- crit=0.2 rate=1.4 kills=0.3 taken=0.5 form=cindrel]
## Event rates per second (the model; change with the flags): attack = rate, hit = rate x 0.9, crit = rate x crit,
## finisher = rate / 3, charged = 0.12, kill = kills, taken = taken, parry / guard / dodge = 0.15 (a skilled player;
## the bot has none), spell cast = 0.25, spell hit = 0.2, disk = 0.01, stun = 0.05, run = 0.15, reaction = 0.2, dot_kill = 0.3 x kills, shot_hit = 0.9 x rate.

var rate := -1.0   ## -1 = the Longblade's own swing rate (the bot's weapon)
var crit := 0.15
var kills := 0.3
var taken := 0.5
var _rows: Array = []


func _initialize() -> void:
	var forms: Array = [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]
	rate = 1.0 / SliceContent.weapon("Longblade").swing_time
	for a in OS.get_cmdline_user_args():
		for k in ["rate", "crit", "kills", "taken"]:
			if a.begins_with(k + "="):
				set(k, float(a.substr(k.length() + 1)))
		if a.begins_with("form="):
			forms = [StringName(a.substr(5))]
	print("MODEL rate %.2f crit %.2f kills/s %.2f taken/s %.2f" % [rate, crit, kills, taken])
	print("Longblade swing %.2f s = %.2f/s (the bot's weapon)" % [SliceContent.weapon("Longblade").swing_time, 1.0 / SliceContent.weapon("Longblade").swing_time])
	for f in forms:
		var t := PassiveTrees.for_form(f)
		for id in t.nodes:
			var n: Dictionary = t.nodes[id]
			if n.kind in [&"notable", &"key"] and not (n.rule is Dictionary and n.rule.is_empty()):
				_add("key:%s" % f if n.kind == &"key" else "notable:%s" % f, "%s (%s)" % [n.name, id], n.rule)
		var a := Ascendancy.tree_for(f)
		if a != null:
			for id in a.nodes:
				if not a.nodes[id].rule.is_empty():
					_add("asc:%s" % f, "%s (%s)" % [a.nodes[id].name, id], a.nodes[id].rule)
	for el in ElementTrees.ORDER:
		var et := ElementTrees.tree(el)
		for id in et.nodes:
			var n2: Dictionary = et.nodes[id]
			if not n2.rule.is_empty():
				_add("element:%s" % ElementTrees.NAMES[el], "%s (%s)" % [n2.name, id], n2.rule)
	for r in SliceContent.relics():
		var rule := _relic_rule(r)
		var grp := "relic2" if r.slot == 2 else "relic1:%s" % Enums.WeaponType.keys()[r.weapon_type]
		_add(grp, "%s (%s)" % [r.display_name, r.id], rule, r)
	for fam in WeaponPerks.families():
		var keep := rate
		rate = 1.0 / SliceContent.weapon(fam).swing_time   # each family's own swing rate (dps_table.gd does the same)
		for id in WeaponPerks.pool(fam) + WeaponPerks.mastery(fam):
			_add("perk:%s" % fam, "%s: %s" % [fam, WeaponPerks.display_name(id)], WeaponPerks.rule(id))
		rate = keep
	for afam in SliceContent.ARMOR_FAMILIES:   # step 507: the armor perks written as rules (the older ones are code)
		for id in ArmorPerks.pool(afam):
			var ar := ArmorPerks.rules(id)
			if not ar.is_empty():
				_add("armor", "%s: %s" % [afam, ArmorPerks.display_name(id)], ar)
	for tid in Tuning.TRIGGER_CHIPS:
		for g in 3:
			var chip := ChipDef.make(ChipDef.Family.TRIGGER, g, Enums.Element.NEUTRAL, tid)
			if g == 2:
				_add("chip", "%s G%d" % [Tuning.TRIGGER_CHIPS[tid].name, g], ChipTriggers.rule(chip))
	for rid in Tuning.REACTIONS:
		var cfg: Dictionary = Tuning.REACTIONS[rid]
		var off: float = float(cfg.mult) / (maxf(Tuning.REACTION_CD, 1.0) * rate) * 100.0 + (float(cfg.get("splash", 0.0)) * 100.0 / (Tuning.REACTION_CD * rate))
		_rows.append({"group": "reaction", "name": str(rid), "off": off, "sus": 0.0, "util": "stagger/numb" if cfg.has("stagger") or cfg.has("numb") else ""})
	_print()
	quit()


func _relic_rule(r: RelicDef) -> Dictionary:
	if r.slot == 2:
		return r.rule if "rule" in r else {}
	return {}


func _rate_of(trigger: String) -> float:
	match trigger:
		"attack": return rate
		"hit", "spell_hit_x": return rate * 0.9
		"crit": return rate * crit
		"finisher": return rate / 3.0
		"charged": return 0.12
		"kill": return kills
		"taken": return taken
		"parry", "guard", "dodge": return 0.15
		"spell_cast": return 0.25
		"spell_hit": return 0.2
		"disk": return 0.01
		"stun": return 0.05
		"shot_hit": return rate * 0.9   # step 511: one a shot
		"aim_end": return 0.2   # step 527: letting go of Aim
		"run": return 0.15   # step 507: between fights and packs
		"dot_kill": return kills * 0.3
		"reaction": return 0.2
	return 0.0


var _off := 0.0
var _sus := 0.0
var _util := ""
var _always := false


## Step 257 (T5): a node's "rule" may be one rule or an Array of them (GDD 22 tree rework); mods add to the same columns.
func _add(group: String, label: String, rules, relic: RelicDef = null) -> void:
	_off = 0.0
	_sus = 0.0
	_util = ""
	_always = false
	if relic != null:
		_score(relic, {})
	for r in (rules if rules is Array else [rules]):
		_score(null, r)
	_rows.append({"group": group, "name": label, "off": _off, "sus": _sus, "util": _util, "always": _always})


## Standing modifiers (BuildEvents.mod): value x how often their conditions hold (rough, like the triggers).
func _score_mod(rule: Dictionary) -> void:
	var v := float(rule.get("v", 0.0))
	var f := 1.0
	for c in rule.get("conds", []):
		match c.get("k", ""):
			"hp_below": f *= 0.3
			"enemy_hp_below": f *= 0.5
			"enemy_full_hp", "shot_full_hp": f *= 0.1
			"enemy_has", "near", "enemy_stunned": f *= 0.4
			"charging", "charged": f *= 0.15
			_: f *= 0.5
	if rule.has("per"):
		f *= 0.5
	match str(rule.get("mod", "")):
		"hit_dmg": _off += v * f * 100.0
		"crit_chance": _off += v * f * (1.0) * 100.0 * 0.5   # a crit is ~+50% on a hit
		"crit_dmg": _off += v * f * crit * 100.0
		"dmg_taken": _sus += -v * f * taken * 12.0   # ~12% of max HP per hit taken (as the statuses above)
		"dodge": _sus += v * f * taken * 12.0
		"spell_dmg", "status_dmg", "react_dmg": _off += v * f * 20.0
		"charge_cost": _sus -= v * _rate_of("charged") * 100.0   # step 511: % of max HP a second
		_: _util = str(rule.get("mod", "?"))


func _score(relic: RelicDef, rule: Dictionary) -> void:
	var off := 0.0
	var sus := 0.0
	var util := ""
	var always := false
	if rule.has("mod"):
		_score_mod(rule)
		return
	if relic != null and relic.slot == 1:
		match relic.effect:
			RelicDef.Effect.ECHO_FINISHER:
				off = relic.power * rate / 3.0 / rate * 100.0 * 1.0   # one extra finisher hit per 3 swings
			RelicDef.Effect.EXECUTE:
				off = relic.power * 0.25 * 100.0   # +power on the quarter of the damage that lands under 25% HP
			RelicDef.Effect.WIND_WAVE, RelicDef.Effect.QUAKE_RING, RelicDef.Effect.VORTEX, RelicDef.Effect.CHAIN_ARC:
				off = relic.power * 0.12 / rate * 100.0   # per charged blow, times targets: single-target share
			RelicDef.Effect.SPLIT_SHOT, RelicDef.Effect.RICOCHET:
				off = relic.power * 100.0 / 3.0
			_:
				util = "other"
	if not rule.is_empty():
		var trig = rule.get("trigger", "")
		var rates := 0.0
		for tg in (trig if trig is Array else [trig]):
			rates += _rate_of(str(tg))
		var every := int(rule.get("every", 0))
		if every > 0:
			rates /= float(every)
		var chance := float(rule.get("chance", 1.0))
		var cond_f := 1.0
		for c in rule.get("conds", []):
			match c.get("k", ""):
				"hp_below": cond_f *= 0.3
				"enemy_hp_below": cond_f *= 0.25
				"enemy_has": cond_f *= 0.5
				"elite_or_boss", "boss": cond_f *= 0.15
				"enemy_within", "enemy_beyond": cond_f *= 0.5
		var ev := rates * chance * cond_f   # effects per second
		var eff: Dictionary = rule.get("effect", {})
		var v := float(eff.get("v", 0.0))
		var secs := float(eff.get("secs", 0.0))
		match eff.get("kind", ""):
			"damage_buff":
				off += v * minf(1.0, ev * secs) * 100.0
				always = ev * secs >= 0.95
			"extra_strike":
				off += v * ev / rate * 100.0
			"heal", "barrier":
				sus += v * ev * 100.0
			"next_hit":   # step 507: at most one stronger blow per event; a sure crit is worth ~50% of the ones that wouldn't crit
				off += (v + (0.5 * (1.0 - crit) if eff.get("crit", false) else 0.0)) * minf(ev, rate) / rate * 100.0
			"crit_window":   # step 540: sure crits for `secs`, at most once a cooldown
				off += 0.5 * (1.0 - crit) * secs * minf(ev, 1.0 / maxf(float(eff.get("cd", 0.0)), 0.1)) * 100.0
			"focus":   # step 527: built up half the time
				off += v * int(eff.get("max", 5)) * 0.5 * 100.0
			"next_spell":   # step 538: spells are about a fifth of the damage (as spell_dmg above)
				off += v * minf(1.0, ev / _rate_of("spell_cast")) * 20.0
			"mp":
				util = "mp %.2f%%/s" % (v * ev * 100.0)
			"element_burst":
				off += 1.5 * ev * 0.25 / rate * 100.0   # a burst every 4 charges of heat, ~1.5 hits wide (rough)
			"apply_status", "buff_self", "extend_status":
				var st := int(eff.get("status", 0))
				var cfg: Dictionary = Tuning.STATUSES.get(st, {})
				var up := minf(1.0, ev * float(cfg.get("duration", secs if secs > 0.0 else 3.0)))
				if eff.get("kind", "") == "apply_status" and cfg.has("share"):
					off += float(cfg.share) * up * 100.0 * (3.0 if cfg.has("stacks") else 1.0) / 1.0 * 1.0
				elif eff.get("kind", "") == "apply_status" and cfg.has("taken"):
					off += (float(cfg.taken) - 1.0) * up * 100.0
				elif eff.get("kind", "") == "apply_status" and cfg.has("dealt"):
					sus += (1.0 - float(cfg.dealt)) * up * taken * 12.0   # fewer hit points lost: ~12% of max HP per hit taken
				elif eff.get("kind", "") == "buff_self" and cfg.has("taken"):
					sus += (1.0 - float(cfg.taken)) * minf(1.0, ev * float(cfg.duration)) * taken * 12.0
				else:
					util = "%s %.0f%% up" % [Enums.STATUS_NAMES[st], up * 100.0]
			_:
				util = str(eff.get("kind", "?"))
	_off += off
	_sus += sus
	if util != "":
		_util = util
	_always = _always or always


func _print() -> void:
	var groups := {}
	for r in _rows:
		if not groups.has(r.group):
			groups[r.group] = []
		groups[r.group].append(r)
	for g in groups:
		var offs: Array = groups[g].map(func(r): return float(r.off)).filter(func(x): return x > 0.0)
		var suss: Array = groups[g].map(func(r): return float(r.sus)).filter(func(x): return x > 0.0)
		var m_off := _median(offs)
		var m_sus := _median(suss)
		print("== %s  (median off %.1f%%, sus %.2f%%/s)" % [g, m_off, m_sus])
		var rows: Array = groups[g]
		rows.sort_custom(func(a, b): return a.off + a.sus * 10.0 > b.off + b.sus * 10.0)
		for r in rows:
			var flag := ""
			if r.off <= 0.0 and r.sus <= 0.0 and r.util == "":
				flag = "USELESS"
			elif r.off >= 25.0 and r.off > 2.0 * m_off:
				flag = "TOP"
			elif r.sus >= 1.5 and r.sus > 2.0 * m_sus:
				flag = "TOP"
			if r.get("always", false):
				flag += " ALWAYS-ON"
			print("  %-52s off %6.1f%%  sus %5.2f%%/s  %-22s %s" % [r.name, r.off, r.sus, r.util, flag])


func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	a.sort()
	return a[a.size() / 2]
