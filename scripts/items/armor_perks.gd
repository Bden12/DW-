class_name ArmorPerks
## Rolled armor perks (step 129, GDD 06 Armor perks): every dropped armor piece rolls one perk from
## its family's pool. The perk is saved on the item by its string id (GearItem.perk); the numbers
## live in Tuning.PERK; the effects fire in PlayerController where the moment happens.
## Shop armor has no perk, so drops are worth chasing.
## Step 507 (docs/PLAN-armor-builds.md): new perks are BuildEvents rules (`rules`), registered with the worn pieces by
## PlayerController._sync_chip_rules; the older ones keep their code there. A "# slot:" line marks where a planned
## family's entries go, right under it.

const SOURCE := &"armor"
## A built-in bonus (Tuning.ARMOR_BONUS) that is a standing modifier. "crit" is read by Equipment.crit_bonus instead.
const BONUS_MODS := {&"status_secs": BuildEvents.MOD_STATUS_SECS, &"charge": BuildEvents.MOD_CHARGE,
	&"aim_speed": BuildEvents.MOD_AIM_SPEED}

## id -> [display name, what it does (for the item page and the Compendium)]
const INFO := {
	# Bark Plate: the wall
	&"rooted": ["Rooted", "Your guard blocks more of a hit; shoves and the Shock jolt are halved."],
	&"thornbark": ["Thornbark", "A blow you guard hurts the attacker back (if it's close)."],
	&"last_stand": ["Last Stand", "Falling under a third of your HP makes you Fortified (takes less damage)."],
	&"bulwark_stance": ["Bulwark Stance", "Guard held a second: the next blow can't break it, and the attacker is Exposed."],
	&"deep_roots": ["Deep Roots", "Standing still builds up to 3 roots, each cutting damage you take; moving drops them."],
	&"groundbreaker": ["Groundbreaker", "Your charged blow sends out a shockwave that knocks enemies down."],
	# Tide Mail: the ward
	&"ebb": ["Ebb", "A parry heals you."],
	&"undertow": ["Undertow", "A parry drags nearby enemies in and Chills them."],
	&"tidewall": ["Tidewall", "Living through a telegraphed special puts up a short ward."],
	&"still_water": ["Still Water", "MP comes back twice as fast once you've gone unhit a moment."],
	&"riptide": ["Riptide", "After a parry, your next blow can't be blocked and hits harder."],
	&"cleansing_flow": ["Cleansing Flow", "Debuffs on you last half as long; a disk also cures one."],
	# Cinder Coat: the striker
	&"kindle": ["Kindle", "Your combo finisher sets what it hits burning."],
	&"flashpoint": ["Flashpoint", "Finishers and charged blows hit burning enemies harder."],
	&"overheat": ["Overheat", "You hit bosses and mini-bosses harder (their break gauges fill faster)."],
	&"firebrand": ["Firebrand", "A critical hit Weakens the enemy (it hits softer)."],
	&"stoke": ["Stoke", "Each blow you land stokes you (up to 5) to hit harder; getting hit puts it out."],
	&"ember_trail": ["Ember Trail", "After a kill your steps leave embers that burn enemies for a few seconds."],
	# Step 223: the lab's answer to lasers, rolled on every core (and fixed on the schematic pieces)
	&"insulated": ["Insulated", "The first laser hit every 8 s is halved."],
	# Boards
	&"slipstream": ["Slipstream", "A kill makes you Hastened for a moment (faster on your feet)."],
	&"afterimage": ["Afterimage", "You dodge a little more often, with any weapon; a dodge makes your next blow a sure critical hit."],
	&"tailwind": ["Tailwind", "While Hastened you dodge more often, with any weapon."],
	&"hit_and_run": ["Hit and Run", "Your combo finisher makes you Hastened for a moment."],
	&"momentum": ["Momentum", "Running for two seconds makes your next blow hit harder."],
	&"skirmisher": ["Skirmisher", "You take less damage while you are moving."],
	&"arcane_echo": ["Arcane Echo", "Every third spell costs no MP."],
	&"leyline": ["Leyline", "Spells cast with your MP over 80% hit harder."],
	&"quickcast": ["Quickcast", "Your spells come back faster (shorter cooldowns)."],
	&"mana_shield": ["Mana Shield", "While your MP is over half, part of each hit drains MP instead of HP."],
	&"spellweave": ["Spellweave", "A spell that hits makes your next weapon blow stronger."],
	&"wellspring": ["Wellspring", "A kill restores some MP."],
	&"second_wind": ["Second Wind", "A hit that would knock you out leaves you on 1 HP instead (then a long wait)."],
	&"bloodwell": ["Bloodwell", "Healing from disks and spells is stronger."],
	&"lifebloom": ["Lifebloom", "After a few seconds unhit, your HP slowly comes back."],
	&"overflow": ["Overflow", "Healing past full HP becomes a ward."],
	&"heartguard": ["Heartguard", "An HP disk also makes you Fortified (takes less damage)."],
	&"endurance": ["Endurance", "You take less damage while your HP is high."],
	# slot: Storm Harness
	&"live_wire": ["Live Wire", "A critical hit on a Shocked enemy arcs on to two more."],
	&"overcharge": ["Overcharge", "Every fifth critical hit strikes again at full strength."],
	&"static_skin": ["Static Skin", "An enemy that hurts you is Shocked."],
	# slot: Gloam Shroud
	&"festering": ["Festering", "Your Poison and Bleed last longer."],
	&"contagion": ["Contagion", "A Poisoned enemy that dies passes its Poison to the nearest one, also when the Poison killed it."],
	&"harvest": ["Harvest", "Your combo finisher deals all the Poison an enemy has left at once."],
	# slot: Bloodrust Cage
	&"red_line": ["Red Line", "While your HP is low, your weapons and spells hit harder."],
	&"blood_price": ["Blood Price", "Each charged blow costs some of your HP (never your last) and hits harder."],
	&"cornered": ["Cornered", "A kill while your HP is low puts up a ward."],
	# slot: Catalyst Board
	&"volatile": ["Volatile", "Your reactions burst over a wider area."],
	&"chain_lab": ["Chain Lab", "An enemy you set a reaction off on can react again sooner."],
	&"residue": ["Residue", "A reaction makes your next blow hit much harder."],
	# slot: Siege Board
	&"braced": ["Braced", "You take less damage while holding a charge."],
	&"breaker": ["Breaker", "Your charged blows hit bosses and mini-bosses harder (their break gauges fill faster)."],
	&"aftershock": ["Aftershock", "A kill with a charged blow readies your next charge at once."],
	# slot: Longsight Board
	&"steady_hand": ["Steady Hand", "Your shots hit an enemy at full health much harder."],
	&"point_blank": ["Point Blank", "Your shots push enemies near you back (Elites half as far, bosses never)."],
	&"spotter": ["Spotter", "A shot from far away may leave the first enemy it hits Exposed."],
}

## What each family can roll (only perks whose effect is built).
const POOLS := {
	"Bark Plate": [&"rooted", &"bulwark_stance", &"thornbark", &"last_stand", &"deep_roots", &"groundbreaker", &"insulated"],
	"Tide Mail": [&"ebb", &"undertow", &"tidewall", &"still_water", &"riptide", &"cleansing_flow", &"insulated"],
	"Cinder Coat": [&"kindle", &"stoke", &"flashpoint", &"ember_trail", &"overheat", &"firebrand", &"insulated"],
	"Scout Board": [&"slipstream", &"afterimage", &"tailwind", &"hit_and_run", &"momentum", &"skirmisher"],
	"Sage Board": [&"arcane_echo", &"leyline", &"quickcast", &"mana_shield", &"spellweave", &"wellspring"],
	"Bulwark Board": [&"second_wind", &"bloodwell", &"lifebloom", &"overflow", &"heartguard", &"endurance"],
	# slot: Storm Harness
	"Storm Harness": [&"live_wire", &"overcharge", &"static_skin", &"insulated"],
	# slot: Gloam Shroud
	"Gloam Shroud": [&"festering", &"contagion", &"harvest", &"insulated"],
	# slot: Bloodrust Cage
	"Bloodrust Cage": [&"red_line", &"blood_price", &"cornered", &"insulated"],
	# slot: Catalyst Board
	"Catalyst Board": [&"volatile", &"chain_lab", &"residue"],
	# slot: Siege Board
	"Siege Board": [&"braced", &"breaker", &"aftershock"],
	# slot: Longsight Board
	"Longsight Board": [&"steady_hand", &"point_blank", &"spotter"],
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
		# slot: Storm Harness
		&"live_wire":
			out = [{"trigger": B.CRIT, "conds": [{"k": "unblocked"}, {"k": "enemy_has", "status": S.SHOCK}],
				"effect": {"kind": "arc", "v": value(id), "jumps": int(value(id, "jumps")), "radius": value(id, "radius")}}]
		&"overcharge":
			out = [{"trigger": B.CRIT, "every": int(value(id, "every")), "effect": {"kind": "extra_strike", "v": value(id)}}]
		&"static_skin":
			out = [{"trigger": B.TAKEN, "effect": {"kind": "apply_status", "status": S.SHOCK}}]
		# slot: Gloam Shroud
		&"festering":
			for st in [S.POISON, S.BLEED]:
				out.append({"mod": B.MOD_STATUS_SECS, "status": st, "v": value(id)})
		&"contagion":
			for t in [B.KILL, B.DOT_KILL]:   # a no-op when it carried no Poison
				out.append({"trigger": t, "effect": {"kind": "spread_status", "status": S.POISON, "radius": value(id, "radius")}})
		&"harvest":
			out = [{"trigger": B.FINISHER, "conds": [{"k": "enemy_has", "status": S.POISON}],
				"effect": {"kind": "detonate", "status": S.POISON, "name": display_name(id)}}]
		# slot: Bloodrust Cage
		&"red_line":
			for m in [B.MOD_HIT_DMG, B.MOD_SPELL_DMG]:
				out.append({"mod": m, "v": value(id), "conds": [{"k": "hp_below", "v": value(id, "below")}]})
		&"blood_price":
			out = [{"mod": B.MOD_CHARGE_COST, "v": value(id, "cost")}, {"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "charged"}]}]
		&"cornered":
			out = [{"trigger": B.KILL, "conds": [{"k": "hp_below", "v": value(id, "below")}], "effect": {"kind": "barrier", "v": value(id)}}]
		# slot: Catalyst Board
		&"volatile":
			out = [{"mod": B.MOD_BURST_RADIUS, "v": value(id)}]
		&"chain_lab":
			out = [{"mod": B.MOD_REACT_CD, "v": value(id) / Tuning.REACTION_CD - 1.0}]
		&"residue":
			out = [{"trigger": B.REACTION, "effect": {"kind": "next_hit", "name": display_name(id), "v": value(id), "secs": value(id, "secs")}}]
		# slot: Siege Board
		&"braced":
			out = [{"mod": B.MOD_DMG_TAKEN, "v": -value(id), "conds": [{"k": "charging"}]}]
		&"breaker":
			out = [{"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "charged"}, {"k": "boss"}]}]
		&"aftershock":
			out = [{"trigger": B.KILL, "conds": [{"k": "charged"}], "effect": {"kind": "timed_mod", "mod": B.MOD_CHARGE_READY, "v": 1.0, "secs": value(id, "secs")}}]
		# slot: Longsight Board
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
		out.append_array(rules(g.perk))
		if BONUS_MODS.has(g.armor.bonus):
			out.append({"mod": BONUS_MODS[g.armor.bonus], "v": g.armor.bonus_value(g.armor.bonus), "source": SOURCE})
	return out


static func pool(family: String) -> Array:
	return POOLS.get(family, [])


static func roll(rng: RandomNumberGenerator, family: String) -> StringName:
	var p := pool(family)
	return &"" if p.is_empty() else p[rng.randi() % p.size()]


## A saved id that this family can roll (an unknown or removed one loads as no perk).
static func valid(family: String, id: StringName) -> bool:
	return id != &"" and pool(family).has(id)


static func display_name(id: StringName) -> String:
	return INFO[id][0] if INFO.has(id) else ""


static func describe(id: StringName) -> String:
	return INFO[id][1] if INFO.has(id) else ""


## A perk's number (Tuning.PERK).
static func value(id: StringName, key: String = "v") -> float:
	return float(Tuning.PERK.get(id, {}).get(key, 0.0))
