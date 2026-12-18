class_name ArmorPerks
## Rolled armor perks (step 129, GDD 06 Armor perks): every dropped armor piece rolls one perk from
## its family's pool. The perk is saved on the item by its string id (GearItem.perk); the numbers
## live in Tuning.PERK; the effects fire in PlayerController where the moment happens.
## Shop armor has no perk, so drops are worth chasing.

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
}

## What each family can roll (only perks whose effect is built).
const POOLS := {
	"Bark Plate": [&"rooted", &"bulwark_stance", &"thornbark", &"last_stand", &"deep_roots", &"groundbreaker", &"insulated"],
	"Tide Mail": [&"ebb", &"undertow", &"tidewall", &"still_water", &"riptide", &"cleansing_flow", &"insulated"],
	"Cinder Coat": [&"kindle", &"stoke", &"flashpoint", &"ember_trail", &"overheat", &"firebrand", &"insulated"],
	"Scout Board": [&"slipstream"],
	"Sage Board": [&"arcane_echo", &"leyline", &"quickcast", &"mana_shield", &"spellweave", &"wellspring"],
	"Bulwark Board": [&"second_wind", &"bloodwell", &"lifebloom", &"overflow", &"heartguard", &"endurance"],
}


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
