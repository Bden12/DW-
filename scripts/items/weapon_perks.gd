class_name WeaponPerks
extends RefCounted
## Step 154 (Builds B4, GDD 22 / 06): weapon perks, written as BuildEvents rules (GDD 22 shared language).
## Every family has 4 MASTERY perks (fixed; the n-th unlocks at Tuning.MASTERY_TECH[n] tech of the weapon's
## type; you pick which is active, one per slot) and 3 ROLLED perks (a dropped weapon rolls one, like armor;
## the id is saved on GearItem.perk). Ids look like "rapier_counterpoint". Rules carry source `SOURCE`.

const SOURCE := &"wperk"

static var _data := {}
static var _info := {}   # id -> {family, name, text, rule, mastery_index (-1 = rolled)}


## Family -> {"mastery": [4 ids], "pool": [3 ids]}, built once.
static func _build() -> void:
	if not _data.is_empty():
		return
	var S := Enums.Status
	var T := {
		"Longblade": [
			[_p("Riposte Edge", "On a parry, +25% damage for 4 s.", "parry", _dmg(0.25, 4.0))],
			[_p("Open Vein", "Combo finishers apply Bleed.", "finisher", _st(S.BLEED), 0.7)],
			[_p("Flowing Steel", "Every 5th swing makes you Hastened for 3 s.", "attack", _buff(S.HASTENED, 3.0), 1.0, [], 5)],
			[_p("Duellist", "Crits give +15% damage for 3 s.", "crit", _dmg(0.15, 3.0))],
			[_p("Keen Edge", "Crits may leave the enemy Exposed.", "crit", _st(S.EXPOSED), 0.3)],
			[_p("Gash", "Hits on a bleeding enemy may Weaken it.", "hit", _st(S.WEAKEN), 0.2, [_ehas(S.BLEED)])],
			[_p("Drinker", "Kills heal 3% of your HP.", "kill", _heal(0.03))]],
		"Twinblades": [
			[_p("Venom Dance", "Every 3rd hit poisons.", "hit", _st(S.POISON), 1.0, [], 3)],
			[_p("Flurry", "Every 6th swing makes you Hastened for 3 s.", "attack", _buff(S.HASTENED, 3.0), 1.0, [], 6)],
			[_p("Shear", "Crits make the enemy bleed.", "crit", _st(S.BLEED), 0.6)],
			[_p("Toxic Bloom", "Hits on a poisoned enemy may Weaken it.", "hit", _st(S.WEAKEN), 0.15, [_ehas(S.POISON)])],
			[_p("Quick Cut", "Kills may make you Hastened for 3 s.", "kill", _buff(S.HASTENED, 3.0), 0.5)],
			[_p("Sting", "Hits may add a stack of Poison.", "hit", _st(S.POISON, true), 0.1)],
			[_p("Dancer", "A dodge gives +20% damage for 3 s.", "dodge", _dmg(0.2, 3.0))]],
		"Greatblade": [
			[_p("Cleave", "Charged blows Weaken what they hit.", "charged", _st(S.WEAKEN), 1.0)],
			[_p("Crushing Arc", "Charged blows leave Elites and bosses Exposed.", "charged", _st(S.EXPOSED), 1.0, [{"k": "elite_or_boss"}])],
			[_p("Wall Breaker", "Finishers on bosses give +20% damage for 5 s.", "finisher", _dmg(0.2, 5.0), 1.0, [{"k": "boss"}])],
			[_p("Unstoppable", "A charged blow makes you Fortified for 4 s.", "charged", _buff(S.FORTIFIED, 4.0))],
			[_p("Heft", "A charged blow gives +15% damage for 4 s.", "charged", _dmg(0.15, 4.0))],
			[_p("Sunder Guard", "Finishers may leave the enemy Exposed.", "finisher", _st(S.EXPOSED), 0.4)],
			[_p("Bulwark Swing", "A blocked blow heals 2% of your HP.", "guard", _heal(0.02))]],
		"Spear": [
			[_p("Skewer", "Charged blows add a stack of Bleed.", "charged", _st(S.BLEED, true))],
			[_p("Long Reach", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.12)],
			[_p("Impale", "Finishers on a bleeding enemy give +25% damage for 3 s.", "finisher", _dmg(0.25, 3.0), 1.0, [_ehas(S.BLEED)])],
			[_p("Hunter's Point", "Kills make you Hastened for 4 s.", "kill", _buff(S.HASTENED, 4.0))],
			[_p("Barb", "Hits may add a stack of Bleed.", "hit", _st(S.BLEED, true), 0.1)],
			[_p("Thrust Home", "Crits give +15% damage for 3 s.", "crit", _dmg(0.15, 3.0))],
			[_p("Wide Guard", "A parry makes you Fortified for 3 s.", "parry", _buff(S.FORTIFIED, 3.0))]],
		"Rapier": [
			[_p("Counterpoint", "A dodge leaves the attacker Exposed.", "dodge", _st(S.EXPOSED))],
			[_p("Fencer's Rhythm", "Every 4th thrust gives +20% damage for 3 s.", "attack", _dmg(0.2, 3.0), 1.0, [], 4)],
			[_p("Pinpoint", "Crits make the enemy bleed.", "crit", _st(S.BLEED), 0.5)],
			[_p("Perfect Parry", "A parry gives +30% damage for 4 s.", "parry", _dmg(0.3, 4.0))],
			[_p("Feint", "A dodge may make you Hastened for 3 s.", "dodge", _buff(S.HASTENED, 3.0), 0.5)],
			[_p("Needle", "Crits may Weaken the enemy.", "crit", _st(S.WEAKEN), 0.3)],
			[_p("Flourish", "Kills heal 2% of your HP.", "kill", _heal(0.02))]],
		"Lance": [
			[_p("Skewer Deep", "Charged blows Shock what they pierce.", "charged", _st(S.SHOCK))],
			[_p("Couched Charge", "Charged blows on Elites and bosses give +30% damage for 4 s.", "charged", _dmg(0.3, 4.0), 1.0, [{"k": "elite_or_boss"}])],
			[_p("Thunderhead", "Every 5th hit Shocks.", "hit", _st(S.SHOCK), 1.0, [], 5)],
			[_p("Pin", "Finishers may Bind the enemy for a moment.", "finisher", _st(S.BIND), 0.3)],
			[_p("Static Tip", "Hits may Shock.", "hit", _st(S.SHOCK), 0.08)],
			[_p("Impaler", "Crits may leave the enemy Exposed.", "crit", _st(S.EXPOSED), 0.4)],
			[_p("Braced", "A blocked blow raises a small ward.", "guard", _bar(0.05))]],
		"Double-Head Axe": [
			[_p("Twin Bite", "Every 3rd hit Weakens.", "hit", _st(S.WEAKEN), 1.0, [], 3)],
			[_p("Whirlwind", "Finishers may make the enemy bleed.", "finisher", _st(S.BLEED), 0.5)],
			[_p("Berserk", "Below 40% HP you hit 25% harder for 4 s after each kill.", "kill", _dmg(0.25, 4.0), 1.0, [{"k": "hp_below", "v": 0.4}])],
			[_p("Overhand", "Charged blows leave the enemy Exposed.", "charged", _st(S.EXPOSED), 0.7)],
			[_p("Chop", "Hits may Weaken.", "hit", _st(S.WEAKEN), 0.1)],
			[_p("Blood Price", "Kills heal 3% of your HP.", "kill", _heal(0.03))],
			[_p("Steady Grip", "A parry makes you Fortified for 3 s.", "parry", _buff(S.FORTIFIED, 3.0))]],
		"Honed Axe": [
			[_p("Keen Bite", "Bleeding enemies take Exposed from your hits sometimes.", "hit", _st(S.EXPOSED), 0.2, [_ehas(S.BLEED)])],
			[_p("Rend", "Finishers add a stack of Bleed.", "finisher", _st(S.BLEED, true))],
			[_p("Butcher", "Kills give +20% damage for 4 s.", "kill", _dmg(0.2, 4.0))],
			[_p("Scent of Blood", "Hits on a bleeding enemy may Hasten you for 3 s.", "hit", _buff(S.HASTENED, 3.0), 0.1, [_ehas(S.BLEED)])],
			[_p("Deep Cut", "Crits add a stack of Bleed.", "crit", _st(S.BLEED, true), 0.6)],
			[_p("Hack", "Hits may add a stack of Bleed.", "hit", _st(S.BLEED, true), 0.08)],
			[_p("Gore", "Kills heal 3% of your HP.", "kill", _heal(0.03))]],
		"Thin Axe": [
			[_p("Splitter", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.12)],
			[_p("Fine Edge", "Crits give +15% damage for 3 s.", "crit", _dmg(0.15, 3.0))],
			[_p("Opening", "Hits on an Exposed enemy may make it bleed.", "hit", _st(S.BLEED), 0.2, [_ehas(S.EXPOSED)])],
			[_p("Light Step", "Every 6th swing makes you Hastened for 3 s.", "attack", _buff(S.HASTENED, 3.0), 1.0, [], 6)],
			[_p("Nick", "Hits may make the enemy bleed.", "hit", _st(S.BLEED), 0.08)],
			[_p("Throw Weight", "Finishers give +20% damage for 3 s.", "finisher", _dmg(0.2, 3.0))],
			[_p("Skirmisher", "A dodge may make you Hastened for 3 s.", "dodge", _buff(S.HASTENED, 3.0), 0.5)]],
		"Warhammer": [
			[_p("Shatterblow", "Charged blows leave the enemy Exposed.", "charged", _st(S.EXPOSED))],
			[_p("Dread Weight", "Finishers Weaken.", "finisher", _st(S.WEAKEN), 0.8)],
			[_p("Colossus", "Charged blows make you Fortified for 4 s.", "charged", _buff(S.FORTIFIED, 4.0))],
			[_p("Tremor", "Charged blows may Bind the enemy for a moment.", "charged", _st(S.BIND), 0.3)],
			[_p("Pound", "Hits may Weaken.", "hit", _st(S.WEAKEN), 0.1)],
			[_p("Anvil", "A blocked blow raises a ward.", "guard", _bar(0.06))],
			[_p("Break Armor", "Hits on bosses may leave them Exposed.", "hit", _st(S.EXPOSED), 0.15, [{"k": "boss"}])]],
		"Mace": [
			[_p("Staggering Blow", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.12)],
			[_p("Bell Toll", "Finishers Weaken.", "finisher", _st(S.WEAKEN), 0.8)],
			[_p("Steady Hand", "Parries give +20% damage for 4 s.", "parry", _dmg(0.2, 4.0))],
			[_p("Sanctuary", "Blocked blows may raise a ward.", "guard", _bar(0.05), 0.6)],
			[_p("Knock", "Hits on Weakened enemies may leave them Exposed.", "hit", _st(S.EXPOSED), 0.2, [_ehas(S.WEAKEN)])],
			[_p("Ring", "Crits give +15% damage for 3 s.", "crit", _dmg(0.15, 3.0))],
			[_p("Rally Strike", "Kills may Rally you for a while.", "kill", _buff(S.RALLIED, 5.0), 0.4)]],
		"Flail": [
			[_p("Spin Up", "Every 4th swing gives +25% damage for 3 s.", "attack", _dmg(0.25, 3.0), 1.0, [], 4)],
			[_p("Lacerate", "Finishers add a stack of Bleed.", "finisher", _st(S.BLEED, true))],
			[_p("Chain Whirl", "Charged blows leave the enemy Exposed.", "charged", _st(S.EXPOSED))],
			[_p("Momentum", "Kills make you Hastened for 4 s.", "kill", _buff(S.HASTENED, 4.0))],
			[_p("Spike", "Hits may add a stack of Bleed.", "hit", _st(S.BLEED, true), 0.08)],
			[_p("Whip Crack", "Crits may Weaken.", "crit", _st(S.WEAKEN), 0.4)],
			[_p("Wrap", "Charged blows may Bind the enemy for a moment.", "charged", _st(S.BIND), 0.25)]],
		"Handcannon": [
			[_p("Called Shot", "Crits leave the enemy Exposed.", "crit", _st(S.EXPOSED), 0.7)],
			[_p("Quick Draw", "Every 6th shot makes you Hastened for 3 s.", "attack", _buff(S.HASTENED, 3.0), 1.0, [], 6)],
			[_p("Hollow Point", "Hits on an Exposed enemy may make it bleed.", "hit", _st(S.BLEED), 0.2, [_ehas(S.EXPOSED)])],
			[_p("Sidearm Rhythm", "Kills give +20% damage for 4 s.", "kill", _dmg(0.2, 4.0))],
			[_p("Ricochet", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.08)],
			[_p("Steady Aim", "Crits give +15% damage for 3 s.", "crit", _dmg(0.15, 3.0))],
			[_p("Scrounge", "Kills heal 2% of your HP.", "kill", _heal(0.02))]],
		"Rifle": [
			[_p("Marksman", "Crits give +25% damage for 4 s.", "crit", _dmg(0.25, 4.0))],
			[_p("Spotter", "Hits on bosses may leave them Exposed.", "hit", _st(S.EXPOSED), 0.2, [{"k": "boss"}])],
			[_p("Bleed Out", "Crits make the enemy bleed.", "crit", _st(S.BLEED), 0.5)],
			[_p("Overwatch", "Every 5th shot gives +25% damage for 3 s.", "attack", _dmg(0.25, 3.0), 1.0, [], 5)],
			[_p("Scope Glint", "Crits may Weaken.", "crit", _st(S.WEAKEN), 0.3)],
			[_p("Steady Breath", "Kills heal 2% of your HP.", "kill", _heal(0.02))],
			[_p("Pinning Shot", "Hits may Bind for a moment.", "hit", _st(S.BIND), 0.04)]],
		"Scattergun": [
			[_p("Shred", "Every 3rd hit makes the enemy bleed.", "hit", _st(S.BLEED), 1.0, [], 3)],
			[_p("Close Quarters", "Finishers leave the enemy Exposed.", "finisher", _st(S.EXPOSED))],
			[_p("Buck and Ball", "Crits give +20% damage for 3 s.", "crit", _dmg(0.2, 3.0))],
			[_p("Room Sweeper", "Kills make you Hastened for 4 s.", "kill", _buff(S.HASTENED, 4.0))],
			[_p("Pellet Storm", "Hits may add a stack of Bleed.", "hit", _st(S.BLEED, true), 0.03)],
			[_p("Buckshot", "Finishers give +15% damage for 3 s.", "finisher", _dmg(0.15, 3.0))],
			[_p("Cover Fire", "A blocked blow raises a ward.", "guard", _bar(0.05))]],
		"Launcher": [
			[_p("Fragmentation", "Blasts Weaken what they hit.", "hit", _st(S.WEAKEN), 0.2)],
			[_p("Breach", "Charged blasts leave the enemy Exposed.", "charged", _st(S.EXPOSED))],
			[_p("Payload", "Finishers give +25% damage for 3 s.", "finisher", _dmg(0.25, 3.0))],
			[_p("Aftershock", "Every 5th hit Shocks.", "hit", _st(S.SHOCK), 1.0, [], 5)],
			[_p("Shrapnel", "Hits may make the enemy bleed.", "hit", _st(S.BLEED), 0.06)],
			[_p("Demolisher", "Hits on bosses give +10% damage for 3 s.", "hit", _dmg(0.1, 3.0), 0.25, [{"k": "boss"}])],
			[_p("Blast Shield", "A blocked blow raises a ward.", "guard", _bar(0.05))]],
		"Lobber": [
			[_p("Plague Shell", "Every 3rd hit poisons.", "hit", _st(S.POISON), 1.0, [], 3)],
			[_p("Sour Lob", "Hits on a poisoned enemy may Weaken it.", "hit", _st(S.WEAKEN), 0.2, [_ehas(S.POISON)])],
			[_p("Slow Burn", "Finishers add a stack of Poison.", "finisher", _st(S.POISON, true))],
			[_p("Fumigate", "Kills heal 3% of your HP.", "kill", _heal(0.03))],
			[_p("Spore", "Hits may add a stack of Poison.", "hit", _st(S.POISON, true), 0.08)],
			[_p("Corrode", "Crits leave the enemy Exposed.", "crit", _st(S.EXPOSED), 0.4)],
			[_p("Arc Throw", "Charged blows give +15% damage for 4 s.", "charged", _dmg(0.15, 4.0))]],
		"Burner": [
			[_p("Stoke the Flame", "Hits on a burning enemy give +10% damage for 3 s.", "hit", _dmg(0.1, 3.0), 0.2, [_ehas(S.BURN)])],
			[_p("Cinder Kiss", "Finishers leave the enemy Exposed.", "finisher", _st(S.EXPOSED), 0.7)],
			[_p("Backdraft", "Kills make you Hastened for 4 s.", "kill", _buff(S.HASTENED, 4.0))],
			[_p("Pyre", "Charged blows add a stack of Burn.", "charged", _st(S.BURN, true))],
			[_p("Flare", "Hits may add a stack of Burn.", "hit", _st(S.BURN, true), 0.08)],
			[_p("Scorch", "Crits Weaken.", "crit", _st(S.WEAKEN), 0.4)],
			[_p("Warm Hands", "Kills heal 2% of your HP.", "kill", _heal(0.02))]],
		"Gauntlets": [
			[_p("Iron Knuckle", "Every 3rd hit Weakens.", "hit", _st(S.WEAKEN), 1.0, [], 3)],
			[_p("Counter Hook", "A parry gives +25% damage for 4 s.", "parry", _dmg(0.25, 4.0))],
			[_p("Rising Fury", "Every 4th punch gives +20% damage for 3 s.", "attack", _dmg(0.2, 3.0), 1.0, [], 4)],
			[_p("Stone Fist", "Finishers leave the enemy Exposed.", "finisher", _st(S.EXPOSED), 0.8)],
			[_p("Jab", "Hits may Weaken.", "hit", _st(S.WEAKEN), 0.1)],
			[_p("Slip", "A dodge may make you Hastened for 3 s.", "dodge", _buff(S.HASTENED, 3.0), 0.5)],
			[_p("Guard Break", "A blocked blow makes you Fortified for 3 s.", "guard", _buff(S.FORTIFIED, 3.0), 0.5)]],
		"Talons": [
			[_p("Rake", "Every 3rd hit makes the enemy bleed.", "hit", _st(S.BLEED), 1.0, [], 3)],
			[_p("Pounce", "Kills make you Hastened for 4 s.", "kill", _buff(S.HASTENED, 4.0))],
			[_p("Shred Flesh", "Finishers add a stack of Bleed.", "finisher", _st(S.BLEED, true))],
			[_p("Predator", "Hits on a bleeding enemy give +10% damage for 3 s.", "hit", _dmg(0.1, 3.0), 0.2, [_ehas(S.BLEED)])],
			[_p("Claw", "Hits may add a stack of Bleed.", "hit", _st(S.BLEED, true), 0.08)],
			[_p("Sinew", "Kills heal 3% of your HP.", "kill", _heal(0.03))],
			[_p("Ambush", "Crits leave the enemy Exposed.", "crit", _st(S.EXPOSED), 0.4)]],
		"Breakers": [
			[_p("Ring Out", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.12)],
			[_p("Fracture", "Finishers Weaken.", "finisher", _st(S.WEAKEN))],
			[_p("Shockwave", "Charged blows Shock.", "charged", _st(S.SHOCK), 0.7)],
			[_p("Resonance", "Every 5th hit gives +25% damage for 3 s.", "hit", _dmg(0.25, 3.0), 1.0, [], 5)],
			[_p("Crack", "Crits may Weaken.", "crit", _st(S.WEAKEN), 0.3)],
			[_p("Brace", "A blocked blow raises a ward.", "guard", _bar(0.05))],
			[_p("Rebound", "Kills give +15% damage for 3 s.", "kill", _dmg(0.15, 3.0))]],
		"Staff": [   # step 536: the staff's perks look after a few big spells, the wand's after many small ones
			[_p("Resonance Ring", "Every 4th swing gives your spells +20% damage for 5 s.", "attack", _spell(0.2, 5.0), 1.0, [], 4)],
			[_p("Drawn Tide", "Every 5th swing restores 3% of your MP.", "attack", _mp(0.03), 1.0, [], 5)],
			[_p("Weight of the Moon", "Your spells may Weaken what they hit.", "spell_hit", _st(S.WEAKEN), 0.25)],
			[_p("Eclipse", "Every 4th spell hit leaves the enemy Exposed.", "spell_hit", _st(S.EXPOSED), 1.0, [], 4)],
			[_p("Long Shadow", "Hits may leave the enemy Exposed.", "hit", _st(S.EXPOSED), 0.08)],
			[_p("Quiet Ring", "A blocked blow raises a ward.", "guard", _bar(0.05))],
			[_p("Moonwell", "Kills restore 3% of your MP.", "kill", _mp(0.03))]],
		"Wand": [
			[_p("Shooting Star", "Every 6th flick makes you Hastened for 3 s.", "attack", _buff(S.HASTENED, 3.0), 1.0, [], 6)],
			[_p("Guiding Light", "Crits give your spells +15% damage for 4 s.", "crit", _spell(0.15, 4.0))],
			[_p("Stardrinker", "Every 8th bolt that hits restores 2% of your MP.", "hit", _mp(0.02), 1.0, [], 8)],
			[_p("Constellation", "The volley's bolts may leave the enemy Exposed.", "charged", _st(S.EXPOSED), 0.35)],
			[_p("Afterglow", "Casting a spell gives your bolts +15% damage for 3 s.", "spell_cast", _dmg(0.15, 3.0))],
			[_p("Twinkle", "Hits may Weaken.", "hit", _st(S.WEAKEN), 0.06)],
			[_p("Stardust", "Kills restore 3% of your MP.", "kill", _mp(0.03))]],
	}
	for fam in T:
		var rows: Array = T[fam]
		assert(rows.size() == 7, fam + " needs 4 mastery and 3 rolled perks")
		var slug: String = str(fam).to_lower().replace(" ", "_").replace("-", "_")
		var m: Array = []
		var choices: Array = []
		for i in rows.size():
			var e: Dictionary = rows[i][0]
			var id := StringName(slug + "_" + str(e.name).to_lower().replace("'", "").replace(" ", "_"))
			_info[id] = {"family": fam, "name": e.name, "text": e.text, "rule": e.rule, "mastery_index": i if i < 4 else -1}
			(m if i < 4 else choices).append(id)
		_data[fam] = {"mastery": m, "pool": choices}


static func _p(name: String, text: String, trigger: String, effect: Dictionary, chance: float = 1.0,
		conds: Array = [], every: int = 0) -> Dictionary:
	var row := {"trigger": StringName(trigger), "chance": chance, "conds": conds.duplicate(true), "effect": effect, "source": SOURCE}
	if every > 0:
		row["every"] = every
	if effect.get("kind", "") == "apply_status" and trigger in ["hit", "crit", "finisher", "charged"] \
			and not row.conds.has({"k": "unblocked"}):
		row.conds.append({"k": "unblocked"})
	return {"name": name, "text": text, "rule": row}


static func _st(status: int, add_stack: bool = false) -> Dictionary:
	return {"kind": "apply_status", "status": status, "add_stack": add_stack}


static func _buff(status: int, secs: float) -> Dictionary:
	return {"kind": "buff_self", "status": status, "secs": secs}


static func _dmg(v: float, secs: float) -> Dictionary:
	return {"kind": "damage_buff", "v": v, "secs": secs}


static func _heal(v: float) -> Dictionary:
	return {"kind": "heal", "v": v}


static func _bar(v: float) -> Dictionary:
	return {"kind": "barrier", "v": v}


static func _mp(v: float) -> Dictionary:
	return {"kind": "mp", "v": v}


static func _spell(v: float, secs: float) -> Dictionary:
	return {"kind": "timed_mod", "mod": BuildEvents.MOD_SPELL_DMG, "v": v, "secs": secs}


static func _ehas(status: int) -> Dictionary:
	return {"k": "enemy_has", "status": status}


# --- Lookups --------------------------------------------------------------------------

## The families with perks (themed chests and caches roll from these).
static func families() -> Array:
	_build()
	return _data.keys()


## The 4 mastery ids of a family, in unlock order.
static func mastery(family: String) -> Array:
	_build()
	return _data.get(family, {}).get("mastery", [])


## What a family's drops can roll.
static func pool(family: String) -> Array:
	_build()
	return _data.get(family, {}).get("pool", [])


static func roll(rng: RandomNumberGenerator, family: String) -> StringName:
	var p := pool(family)
	return &"" if p.is_empty() else p[rng.randi() % p.size()]


## A saved rolled-perk id this family can roll (an unknown or removed one loads as none).
static func valid_rolled(family: String, id: StringName) -> bool:
	return id != &"" and pool(family).has(id)


static func valid_mastery(family: String, id: StringName) -> bool:
	return id != &"" and mastery(family).has(id)


static func display_name(id: StringName) -> String:
	_build()
	return _info[id].name if _info.has(id) else ""


static func describe(id: StringName) -> String:
	_build()
	return _info[id].text if _info.has(id) else ""


static func rule(id: StringName) -> Dictionary:
	_build()
	return (_info[id].rule as Dictionary).duplicate(true) if _info.has(id) else {}


## Tech of the weapon's type needed for the n-th (0..3) mastery perk.
static func unlock_tech(index: int) -> int:
	return int(Tuning.MASTERY_TECH[clampi(index, 0, Tuning.MASTERY_TECH.size() - 1)])


static func is_unlocked(family: String, id: StringName, tech: float) -> bool:
	var i := mastery(family).find(id)
	return i >= 0 and tech >= unlock_tech(i)


## The mastery perks of a family that `tech` has unlocked.
static func unlocked(family: String, tech: float) -> Array:
	return mastery(family).filter(func(id): return is_unlocked(family, id, tech))


## The perks that are active for a weapon: one per slot. `chosen` is what the player picked per slot
## ("" = no pick). A pick that is locked, unknown or already used by another slot falls back to the
## first unlocked perk not yet in use (so a fresh slot is never dead); with nothing unlocked, none.
static func active(family: String, chosen: Array, tech: float) -> Array:
	var open := unlocked(family, tech)
	var out: Array = []
	for c in chosen:
		var id := StringName(str(c))
		if id != &"" and open.has(id) and not out.has(id):
			out.append(id)
		else:
			out.append(&"")
	for i in out.size():
		if out[i] == &"":
			for o in open:
				if not out.has(o) and not chosen.has(o):
					out[i] = o
					break
	return out.filter(func(id): return id != &"")


## Every BuildEvents rule a weapon's perks add right now (mastery actives + the rolled perk).
static func rules_for(g: GearItem, tech: float) -> Array:
	var out: Array = []
	if g == null or not g.is_weapon():
		return out
	for id in active(g.weapon.family, g.mastery, tech):
		out.append(rule(id))
	if FixedPower.has(g.perk):   # step 676
		out.append_array(FixedPower.rules(g.perk, SOURCE))
	elif g.perk != &"":
		var r := rule(g.perk)
		if not r.is_empty():
			out.append(r)
	return out
