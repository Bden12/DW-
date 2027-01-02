class_name ArmorPerks
## Rolled armor perks (step 129, GDD 06 Armor perks): every dropped armor piece rolls one perk from
## its family's pool. The perk is saved on the item by its string id (GearItem.perk); the numbers
## live in Tuning.PERK; the effects fire in PlayerController where the moment happens.
## Shop armor has no perk, so drops are worth chasing.
## Step 507 (docs/PLAN-armor-builds.md): new perks are BuildEvents rules (`rules`), registered with the worn pieces by
## PlayerController._sync_chip_rules; the older ones keep their code there.

const SOURCE := &"armor"
## A built-in bonus (Tuning.ARMOR_BONUS) that is a standing modifier. "crit" is read by Equipment.crit_bonus instead.
const BONUS_MODS := {&"status_secs": BuildEvents.MOD_STATUS_SECS, &"charge": BuildEvents.MOD_CHARGE,
	&"aim_speed": BuildEvents.MOD_AIM_SPEED}

## id -> [display name, what it does (for the item page and the Compendium)]. Step 718: every text says how much, and no number is typed:
## {key} and {key%} read Tuning.PERK, {-key%} is what is left of 1, capitals are WORDS below. describe() fills them in.
const INFO := {
	# Bark Plate: the wall
	&"rooted": ["Rooted", "Your guard lets only {v%} of a blow through (30% without it); shoves and the Shock jolt are halved."],
	&"thornbark": ["Thornbark", "A blow you guard hurts the attacker back for {v%} of it, within {range} m."],
	&"last_stand": ["Iron Bark", "Falling under {v%} HP makes you Fortified ({FORTIFIED} damage taken) for {secs} s. Once every {cd} s."],
	&"bulwark_stance": ["Bulwark Stance", "Guard held {held} s: the next blow can't break it, and the attacker is Exposed ({EXPOSED} damage taken). Once every {cd} s."],
	&"deep_roots": ["Deep Roots", "Every {every} s you stand still grows a root, up to {stacks}: {v%} less damage taken each. Moving drops them."],
	&"groundbreaker": ["Groundbreaker", "Your charged blow sends out a {radius} m shockwave that knocks enemies down for {stun} s."],
	# Tide Mail: the ward
	&"ebb": ["Ebb", "A parry heals {v%} of your HP."],
	&"undertow": ["Undertow", "Your signature reaches {radius} m further, drags enemies {pull} m more and holds them {secs} s longer."],
	&"tidewall": ["Tidewall", "Living through a telegraphed special puts up a ward worth {v%} of your HP. Once every {cd} s."],
	&"still_water": ["Still Water", "MP comes back {v}x as fast once you've gone {MPDELAY} s unhit."],
	&"riptide": ["Riptide", "After a parry, your next blow within {secs} s can't be blocked and hits {v%} harder."],
	&"cleansing_flow": ["Cleansing Flow", "Debuffs on you last {v%} as long; a disk also cures one."],
	# Cinder Coat: the striker
	&"kindle": ["Kindle", "Your signature sears {v%} harder."],
	&"flashpoint": ["Flashpoint", "Finishers and charged blows hit burning enemies {v%} harder."],
	&"overheat": ["Overheat", "You hit bosses and mini-bosses {v%} harder (their break gauges fill faster)."],
	&"firebrand": ["Firebrand", "A critical hit Weakens the enemy ({WEAKEN} damage from it)."],
	&"stoke": ["Stoke", "Each blow you land makes you hit {v%} harder, up to {stacks} times. Your finisher or charged blow uses it up (a gun: every fifth shot); getting hit puts it out."],
	&"ember_trail": ["Ember Trail", "For {secs} s after a kill your steps leave embers that burn enemies."],
	# Step 223: the lab's answer to lasers, rolled on every core (and fixed on the schematic pieces)
	&"insulated": ["Insulated", "The first laser hit every {cd} s is cut by {v%}."],
	# Boards
	&"slipstream": ["Slipstream", "A kill makes you Hastened ({HASTENED} run speed) for {v} s."],
	&"afterimage": ["Afterimage", "+{v%} dodge with any weapon; a dodge makes your next blow within {secs} s a sure critical hit."],
	&"tailwind": ["Tailwind", "While Hastened you have +{v%} dodge, with any weapon."],
	&"hit_and_run": ["Hit and Run", "Your combo finisher makes you Hastened ({HASTENED} run speed) for {secs} s."],
	&"momentum": ["Momentum", "Running for {RUN} s makes your next blow within {secs} s hit {v%} harder."],
	&"skirmisher": ["Skirmisher", "You take {v%} less damage while you are moving."],
	&"arcane_echo": ["Arcane Echo", "One spell in every {v} costs no MP."],
	&"leyline": ["Leyline", "Spells cast with your MP over {above%} hit {v%} harder."],
	&"quickcast": ["Quickcast", "Your spells' cooldowns are {-v%} shorter."],
	&"mana_shield": ["Mana Shield", "While your MP is over {above%}, {v%} of each hit drains MP instead of HP (1 MP for {hp_per_mp} HP)."],
	&"spellweave": ["Spellweave", "A spell that hits makes your next weapon blow within {secs} s {v%} stronger."],
	&"wellspring": ["Wellspring", "A kill restores {v%} of your MP."],
	&"second_wind": ["Second Wind", "A hit that would knock you out leaves you on {v} HP instead. Once every {cd} s."],
	&"bloodwell": ["Bloodwell", "Healing from disks and spells is {v%} stronger."],
	&"lifebloom": ["Lifebloom", "After {after} s unhit, {v%} of your HP comes back every second."],
	&"overflow": ["Overflow", "Healing past full HP becomes a ward, up to {v%} of your HP."],
	&"heartguard": ["Heartguard", "An HP disk also makes you Fortified ({FORTIFIED} damage taken) for {v} s."],
	&"endurance": ["Endurance", "You take {v%} less damage while your HP is over {above%}."],
	&"live_wire": ["Live Wire", "A critical hit on a Shocked enemy arcs on to {jumps} more for {v%} of its damage."],
	&"overcharge": ["Overcharge", "Every {every}th critical hit strikes again for {v%} of its damage."],
	&"static_skin": ["Static Skin", "An enemy that hurts you is Shocked, every time."],
	&"festering": ["Festering", "Your Poison and Bleed last {v%} longer."],
	&"contagion": ["Contagion", "A Poisoned enemy that dies passes its Poison to the nearest one within {radius} m, also when the Poison killed it."],
	&"harvest": ["Harvest", "Your combo finisher deals all the Poison an enemy has left at once."],
	&"red_line": ["Red Line", "Under {below%} HP, your weapons and spells hit {v%} harder."],
	&"blood_price": ["Blood Price", "Each charged blow costs {cost%} more of your HP (never your last) and hits {v%} harder, on top of the signature."],
	&"cornered": ["Cornered", "A kill while you are under {below%} HP puts up a ward worth {v%} of your HP."],
	&"volatile": ["Volatile", "Your reactions burst over {v} m more."],
	&"chain_lab": ["Chain Lab", "An enemy you set a reaction off on can react again after {v} s ({REACT} s without it)."],
	&"residue": ["Residue", "A reaction makes your next blow within {secs} s hit {v%} harder."],
	&"braced": ["Braced", "You take {v%} less damage while holding a charge."],
	&"breaker": ["Breaker", "Your charged blows hit bosses and mini-bosses {v%} harder (their break gauges fill faster)."],
	&"aftershock": ["Aftershock", "A kill with a charged blow makes your next charge within {secs} s ready at once."],
	&"steady_hand": ["Steady Hand", "Your shots hit an enemy at full health {v%} harder."],
	&"point_blank": ["Point Blank", "Your shots push enemies within {within} m back {v} m (Elites half as far, bosses never)."],
	&"spotter": ["Spotter", "A shot from over {beyond} m away has a {v%} chance to leave the first enemy it hits Exposed ({EXPOSED} damage taken)."],
}

## What each family can roll (only perks whose effect is built).
const POOLS := {
	"Bark Plate": [&"rooted", &"bulwark_stance", &"thornbark", &"last_stand", &"groundbreaker", &"insulated"],
	"Tide Mail": [&"ebb", &"undertow", &"tidewall", &"still_water", &"riptide", &"cleansing_flow", &"insulated"],
	"Cinder Coat": [&"kindle", &"stoke", &"flashpoint", &"overheat", &"firebrand", &"insulated"],
	"Scout Board": [&"slipstream", &"afterimage", &"tailwind", &"hit_and_run", &"momentum", &"skirmisher"],
	"Sage Board": [&"arcane_echo", &"leyline", &"quickcast", &"mana_shield", &"spellweave", &"wellspring"],
	"Bulwark Board": [&"second_wind", &"bloodwell", &"lifebloom", &"overflow", &"heartguard", &"endurance"],
	"Storm Harness": [&"live_wire", &"overcharge", &"static_skin"],
	"Gloam Shroud": [&"festering", &"contagion", &"harvest"],
	"Bloodrust Cage": [&"red_line", &"blood_price", &"cornered"],
	"Catalyst Board": [&"volatile", &"chain_lab", &"residue"],
	"Siege Board": [&"braced", &"breaker", &"aftershock"],
	"Longsight Board": [&"steady_hand", &"point_blank", &"spotter"],
}


## Step 732: perks a family no longer rolls (drops, rerolls and shops never give them). Pieces that have one keep it, and it works as before: a perk
## that leaves POOLS must come here, or `valid` takes it off every owned piece as the save loads.
const RETIRED := {
	"Bark Plate": [&"deep_roots"],
	"Cinder Coat": [&"ember_trail"],
	"Storm Harness": [&"insulated"],
	"Gloam Shroud": [&"insulated"],
	"Bloodrust Cage": [&"insulated"],
}


## The BuildEvents rules of a perk ([] for one that lives in PlayerController). Numbers: Tuning.PERK.
static func rules(id: StringName) -> Array:
	var B := BuildEvents
	var S := Enums.Status
	var out: Array = []
	match id:
		&"afterimage":
			out = [{"mod": B.MOD_DODGE, "v": value(id)},
				{"trigger": B.DODGE, "effect": {"kind": "next_hit", "name": display_name(id), "crit": true, "secs": value(id, "secs")}}]
		&"tailwind":
			out = [{"mod": B.MOD_DODGE, "v": value(id), "conds": [{"k": "self_has", "status": S.HASTENED}]}]
		&"hit_and_run":
			out = [{"trigger": B.FINISHER, "effect": {"kind": "buff_self", "status": S.HASTENED, "secs": value(id, "secs")}}]
		&"momentum":
			out = [{"trigger": B.RUN, "effect": {"kind": "next_hit", "name": display_name(id), "v": value(id), "secs": value(id, "secs")}}]
		&"skirmisher":
			out = [{"mod": B.MOD_DMG_TAKEN, "v": -value(id), "conds": [{"k": "moving"}]}]
		&"live_wire":
			out = [{"trigger": B.CRIT, "conds": [{"k": "unblocked"}, {"k": "enemy_has", "status": S.SHOCK}],
				"effect": {"kind": "arc", "v": value(id), "jumps": int(value(id, "jumps")), "radius": value(id, "radius")}}]
		&"overcharge":
			out = [{"trigger": B.CRIT, "every": int(value(id, "every")), "effect": {"kind": "extra_strike", "v": value(id)}}]
		&"static_skin":
			out = [{"trigger": B.TAKEN, "effect": {"kind": "apply_status", "status": S.SHOCK}}]
		&"festering":
			for st in [S.POISON, S.BLEED]:
				out.append({"mod": B.MOD_STATUS_SECS, "status": st, "v": value(id)})
		&"contagion":
			for t in [B.KILL, B.DOT_KILL]:   # a no-op when it carried no Poison
				out.append({"trigger": t, "effect": {"kind": "spread_status", "status": S.POISON, "radius": value(id, "radius")}})
		&"harvest":
			out = [{"trigger": B.FINISHER, "conds": [{"k": "enemy_has", "status": S.POISON}],
				"effect": {"kind": "detonate", "status": S.POISON, "name": display_name(id)}}]
		&"red_line":
			for m in [B.MOD_HIT_DMG, B.MOD_SPELL_DMG]:
				out.append({"mod": m, "v": value(id), "conds": [{"k": "hp_below", "v": value(id, "below")}]})
		&"blood_price":
			out = [{"mod": B.MOD_CHARGE_COST, "v": value(id, "cost")}, {"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "charged"}]}]
		&"cornered":
			out = [{"trigger": B.KILL, "conds": [{"k": "hp_below", "v": value(id, "below")}], "effect": {"kind": "barrier", "v": value(id)}}]
		&"volatile":
			out = [{"mod": B.MOD_BURST_RADIUS, "v": value(id)}]
		&"chain_lab":
			out = [{"mod": B.MOD_REACT_CD, "v": value(id) / Tuning.REACTION_CD - 1.0}]
		&"residue":
			out = [{"trigger": B.REACTION, "effect": {"kind": "next_hit", "name": display_name(id), "v": value(id), "secs": value(id, "secs")}}]
		&"braced":
			out = [{"mod": B.MOD_DMG_TAKEN, "v": -value(id), "conds": [{"k": "charging"}]}]
		&"breaker":
			out = [{"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "charged"}, {"k": "boss"}]}]
		&"aftershock":
			out = [{"trigger": B.KILL, "conds": [{"k": "charged"}], "effect": {"kind": "timed_mod", "mod": B.MOD_CHARGE_READY, "v": 1.0, "secs": value(id, "secs")}}]
		&"steady_hand":
			out = [{"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "shot_full_hp"}]}]
		&"point_blank":
			out = [{"trigger": B.HIT, "conds": [{"k": "shot_first"}, {"k": "enemy_within", "v": value(id, "within")}],
				"effect": {"kind": "push", "v": value(id)}}]
		&"spotter":
			out = [{"trigger": B.SHOT_HIT, "chance": value(id), "conds": [{"k": "enemy_beyond", "v": value(id, "beyond")}],
				"effect": {"kind": "apply_status", "status": S.EXPOSED}}]
	for r in out:
		r["source"] = SOURCE
	return out


## Every rule the worn armor gives: its perks and its families' built-in bonuses.
static func rules_for(pieces: Array) -> Array:
	var out: Array = []
	for p in pieces:
		var g := p as GearItem
		if g == null or g.is_weapon():
			continue
		out.append_array(FixedPower.rules(g.perk, SOURCE) if FixedPower.has(g.perk) else rules(g.perk))
		if BONUS_MODS.has(g.armor.bonus):
			out.append({"mod": BONUS_MODS[g.armor.bonus], "v": g.armor.bonus_value(g.armor.bonus), "source": SOURCE})
	return out


static func pool(family: String) -> Array:
	return POOLS.get(family, [])


static func roll(rng: RandomNumberGenerator, family: String) -> StringName:
	var p := pool(family)
	return &"" if p.is_empty() else p[rng.randi() % p.size()]


static func retired(family: String, id: StringName) -> bool:
	return RETIRED.get(family, []).has(id)


## A saved id that this family can roll, or once could (an unknown or removed one loads as no perk).
static func valid(family: String, id: StringName) -> bool:
	return id != &"" and (pool(family).has(id) or retired(family, id))


static func display_name(id: StringName) -> String:
	return INFO[id][0] if INFO.has(id) else ""


static func describe(id: StringName) -> String:
	if not INFO.has(id):
		return ""
	var out: String = INFO[id][1]
	while true:
		var from := out.find("{")
		if from < 0:
			return out
		var to := out.find("}", from)
		out = out.substr(0, from) + _filled(id, out.substr(from + 1, to - from - 1)) + out.substr(to + 1)
	return out


## One {word} of a perk's text.
static func _filled(id: StringName, word: String) -> String:
	var st := Tuning.STATUSES
	match word:
		"FORTIFIED":
			return _signed(st[Enums.Status.FORTIFIED].taken - 1.0)
		"EXPOSED":
			return _signed(st[Enums.Status.EXPOSED].taken - 1.0)
		"WEAKEN":
			return _signed(st[Enums.Status.WEAKEN].dealt - 1.0)
		"HASTENED":
			return _signed(st[Enums.Status.HASTENED].move - 1.0)
		"MPDELAY":
			return _plain(Tuning.MP_REGEN_DELAY)
		"RUN":
			return _plain(Tuning.RUN_TRIGGER_SECS)
		"REACT":
			return _plain(Tuning.REACTION_CD)
	var share := word.ends_with("%")
	var left := word.begins_with("-")
	var v := value(id, word.trim_suffix("%").trim_prefix("-"))
	if left:
		v = 1.0 - v
	return _plain(v * 100.0) + "%" if share else _plain(v)


static func _plain(v: float) -> String:
	return str(snappedf(v, 0.01)).trim_suffix(".0")


static func _signed(share: float) -> String:
	return "%s%s%%" % ["+" if share > 0.0 else "−", _plain(absf(share) * 100.0)]


## Step 718: perks that ride something only some weapons have.
const NEEDS_FINISHER := [&"hit_and_run", &"harvest"]
const NEEDS_GUN := [&"steady_hand", &"point_blank", &"spotter"]


## Why this perk does nothing with `w` in hand ("" = it works). A wand's bolts are blows, not a gun's rounds (PlayerController._throw_bolt).
static func idle_with(id: StringName, w: WeaponDef) -> String:
	if w == null:
		return ""
	var gun := w.ranged and not w.uses_wisdom()
	if gun and NEEDS_FINISHER.has(id):
		return "Does nothing with your %s: guns have no combo finisher." % w.family
	if not gun and NEEDS_GUN.has(id):
		return "Does nothing with your %s: it needs a gun." % w.family
	if w.ranged and id == &"groundbreaker":
		return "Does nothing with your %s: it needs a charged blow up close." % w.family
	return ""


## A perk's number (Tuning.PERK).
static func value(id: StringName, key: String = "v") -> float:
	return float(Tuning.PERK.get(id, {}).get(key, 0.0))
