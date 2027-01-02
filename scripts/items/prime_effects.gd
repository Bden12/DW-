class_name PrimeEffects
extends RefCounted
## Step 160 (Builds B9, GDD 22 Prime, GDD 06): two family-specific Prime effects at +3 / +6 / +10.
## Option 0 is the effect every Prime had before (kept as is: the every-4th attack effect, +20% crit
## damage, the bigger version); option 1 is a BuildEvents rule (plan row B2's format), registered
## under the source &"prime". The choice lives on `GearItem.prime_choice` (-1 = not chosen yet, acts as 0).
## "Family" here is the weapon type, as in GDD 04 (the unit the old effects already used).

const SOURCE := &"prime"
const T := Enums.WeaponType
const S := Enums.Status

## The second option per weapon type and tier (+3, +6, +10): {text, rule}. Rule keys follow BuildEvents.
static func _alt() -> Dictionary:
	return {
		T.SLASH: [
			_o("Finishers: +20% damage for 4 s", BuildEvents.FINISHER, {"kind": "damage_buff", "v": 0.2, "secs": 4.0}),
			_o("Crits: Hastened for 3 s", BuildEvents.CRIT, {"kind": "buff_self", "status": S.HASTENED, "secs": 3.0}),
			_o("Every 6th hit rings again for 60%", BuildEvents.HIT, {"kind": "extra_strike", "v": 0.6, "delay": 0.12}, [], 6)],
		T.BLUNT: [
			_o("Charged blows leave the enemy Exposed", BuildEvents.CHARGED, {"kind": "apply_status", "status": S.EXPOSED}),
			_o("Hits on Elites and bosses ring again for 25%", BuildEvents.HIT, {"kind": "extra_strike", "v": 0.25, "delay": 0.1}, [{"k": "elite_or_boss"}]),
			_o("Finishers: +30% damage for 5 s", BuildEvents.FINISHER, {"kind": "damage_buff", "v": 0.3, "secs": 5.0})],
		T.SHOT: [
			_o("Crits restore 3% MP", BuildEvents.CRIT, {"kind": "mp", "v": 0.03}),
			_o("Hits on Exposed enemies ring again for 20%", BuildEvents.HIT, {"kind": "extra_strike", "v": 0.2, "delay": 0.1}, [{"k": "enemy_has", "status": S.EXPOSED}]),
			_o("Crits: +15% damage for 3 s", BuildEvents.CRIT, {"kind": "damage_buff", "v": 0.15, "secs": 3.0})],
		T.PIERCE: [
			_o("Crits cause Bleed", BuildEvents.CRIT, {"kind": "apply_status", "status": S.BLEED}),
			_o("Kills: Hastened for 4 s", BuildEvents.KILL, {"kind": "buff_self", "status": S.HASTENED, "secs": 4.0}),
			_o("Hits on bleeding enemies ring again for 35%", BuildEvents.HIT, {"kind": "extra_strike", "v": 0.35, "delay": 0.1}, [{"k": "enemy_has", "status": S.BLEED}])],
		T.CRUSH: [
			# Step 727: kills alone paid nothing on a lone boss. Finishers pay there, and never with a heal.
			_o("Kills heal 4% of your HP. Finishers: Fortified for 2 s", BuildEvents.KILL, {"kind": "heal", "v": 0.04})
				.merged({"also": _rule(BuildEvents.FINISHER, {"kind": "buff_self", "status": S.FORTIFIED, "secs": 2.0})}),
			_o("Charged blows ring again for 50%", BuildEvents.CHARGED, {"kind": "extra_strike", "v": 0.5, "delay": 0.15}),
			_o("Kills raise a ward of 10% of your HP, finishers one of 6%", BuildEvents.KILL, {"kind": "barrier", "v": 0.1})
				.merged({"also": _rule(BuildEvents.FINISHER, {"kind": "barrier", "v": 0.06})})],
		T.BLAST: [
			_o("15% of hits Burn the enemy", BuildEvents.HIT, {"kind": "apply_status", "status": S.BURN}, [], 0, 0.15),
			_o("Kills restore 5% MP", BuildEvents.KILL, {"kind": "mp", "v": 0.05}),
			_o("Every 3rd hit adds a Burn stack", BuildEvents.HIT, {"kind": "apply_status", "status": S.BURN, "add_stack": true}, [], 3)],
		T.FORCE: [
			_o("Every 5th hit raises a ward of 4% of your HP", BuildEvents.HIT, {"kind": "barrier", "v": 0.04}, [], 5),
			_o("Crits raise a ward of 5% of your HP", BuildEvents.CRIT, {"kind": "barrier", "v": 0.05}),
			_o("Crits ring again for 50%", BuildEvents.CRIT, {"kind": "extra_strike", "v": 0.5, "delay": 0.1})],
		T.CAST: [   # step 536
			_o("Spells: +20% weapon damage for 4 s", BuildEvents.SPELL_CAST, {"kind": "damage_buff", "v": 0.2, "secs": 4.0}),
			_o("Every 4th blow: +15% spell damage for 5 s", BuildEvents.ATTACK, {"kind": "timed_mod", "mod": BuildEvents.MOD_SPELL_DMG, "v": 0.15, "secs": 5.0}, [], 4),
			_o("Every 4th spell hit rings again for 50%", BuildEvents.SPELL_HIT, {"kind": "extra_strike", "v": 0.5, "delay": 0.15}, [], 4)],
	}


static func _o(p_text: String, trigger: StringName, effect: Dictionary, conds: Array = [], every: int = 0, chance: float = 1.0) -> Dictionary:
	return {"text": p_text, "rule": _rule(trigger, effect, conds, every, chance)}


static func _rule(trigger: StringName, effect: Dictionary, conds: Array = [], every: int = 0, chance: float = 1.0) -> Dictionary:
	return {"trigger": trigger, "every": every, "chance": chance, "conds": conds, "effect": effect, "source": SOURCE}


## The text of option `opt` (0 or 1) at `tier` (0 = +3, 1 = +6, 2 = +10) for a weapon type; `family` where one differs (Rifle).
static func text(t: Enums.WeaponType, tier: int, opt: int, family := "") -> String:
	if opt == 0:
		var base := PrimeUpgrade.effect_texts(t, family)
		return base[tier] if tier < base.size() else ""
	var alt: Array = _alt().get(t, [])
	return alt[tier].text if tier < alt.size() else ""


static func has_options(t: Enums.WeaponType) -> bool:
	return _alt().has(t)


## The option in force at a tier (an unchosen tier acts as option 0).
static func chosen(g: GearItem, tier: int) -> int:
	if g == null or tier >= g.prime_choice.size():
		return 0
	if tier == 2 and int(g.prime_choice[0]) == 1:   # the "bigger version" has nothing to grow once +3 is swapped out
		return 1
	return 1 if int(g.prime_choice[tier]) == 1 else 0


static func unlocked(g: GearItem, tier: int) -> bool:
	return g != null and g.prime and g.is_weapon() and g.prime_level >= Tuning.PRIME_EFFECT_LEVELS[tier]


## An unlocked tier nobody has picked for yet: both are open and the pick is free (step 730).
static func unpicked(g: GearItem, tier: int) -> bool:
	return unlocked(g, tier) and int(g.prime_choice[tier]) == -1


## Gold to switch a tier's effect: the first pick of a tier is free, later switches cost the fee.
static func switch_fee(g: GearItem, tier: int) -> int:
	return 0 if int(g.prime_choice[tier]) == -1 else Tuning.PRIME_SWITCH_FEE[tier]


## Why `opt` can't be taken at `tier` ("" if it can). The +10 "bigger version" grows the +3 attack
## effect, so it needs that effect (option 0 at +3) to be the one in force.
static func blocker(g: GearItem, tier: int, opt: int, p: PlayerProgress) -> String:
	if not unlocked(g, tier):
		return "not unlocked yet"
	if int(g.prime_choice[tier]) == opt:
		return "already in force"
	if tier == 2 and opt == 0 and chosen(g, 0) == 1:
		return "grows the +%d effect, which you swapped out" % Tuning.PRIME_EFFECT_LEVELS[0]
	var fee := switch_fee(g, tier)
	if p.gold < fee:
		return "needs %d gold" % fee
	return ""


## Takes option `opt` at `tier`, paying the fee. False (nothing changed) if blocker() isn't empty.
static func choose(g: GearItem, tier: int, opt: int, p: PlayerProgress) -> bool:
	if blocker(g, tier, opt, p) != "":
		return false
	p.gold -= switch_fee(g, tier)
	g.prime_choice[tier] = opt
	return true


## The BuildEvents rules a Prime weapon adds: only option 1 of the unlocked tiers (option 0 keeps its code).
static func rules_for(g: GearItem) -> Array:
	var out: Array = []
	if g == null or not g.prime or not g.is_weapon():
		return out
	var alt: Array = _alt().get(g.weapon.type, [])
	for tier in alt.size():
		if unlocked(g, tier) and chosen(g, tier) == 1:
			out.append(alt[tier].rule.duplicate(true))
			if alt[tier].has("also"):   # a second trigger of the same pick
				out.append(alt[tier].also.duplicate(true))
	return out
