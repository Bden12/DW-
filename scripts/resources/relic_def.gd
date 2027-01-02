class_name RelicDef
extends Resource
## A relic (GDD 06, 22). Slot 1 reshapes one weapon type and only works while wielding it; slot 2 is a
## universal trigger relic written as a BuildEvents rule (any weapon). No tiers: a type's relics are trade-offs.

enum Effect { ECHO_FINISHER, WIND_WAVE, QUAKE_RING, SPLIT_SHOT,
	EXECUTE,     ## hits on an enemy under EXECUTE_BELOW of its HP deal +power extra
	CHAIN_ARC,   ## a charged blow arcs on through up to every_n more enemies within radius, power each
	VORTEX,      ## a charged blow drags enemies within radius in to the spot, and strikes for power
	RICOCHET,    ## a shot or burst jumps on to the nearest other enemy (every_n times) for power
	SPELL_NEXT,  ## step 536 (Cast): every every_n-th weapon hit readies your next damaging spell for +power
	SPELL_ANSWER }   ## step 536 (Cast): a damaging spell readies your next weapon hit for +power

const EXECUTE_BELOW := 0.25

@export var id: StringName = &""
@export var display_name: String = ""
@export var weapon_type: Enums.WeaponType = Enums.WeaponType.SLASH
## Other weapon types the relic also works with (Drumroll: Blunt axes and Crush hammers). Empty by default.
@export var also_types: Array[int] = []
@export var effect: Effect = Effect.ECHO_FINISHER
@export var description: String = ""
## Effect strength (damage share of the triggering attack).
@export var power: float = 0.5
## SPLIT_SHOT: every Nth shot.
@export var every_n: int = 3
## QUAKE_RING radius, WIND_WAVE range.
@export var radius: float = 4.0
## 1 = type-locked weapon-shaping relic; 2 = universal trigger relic (opens after the first Leviathan clear).
@export var slot: int = 1
## Slot 2: the BuildEvents rule ({trigger, chance, every, conds, effect}); `source` is added on equip.
@export var rule: Dictionary = {}
## For a reward: the Goals id whose completion unlocks it (the unlock hint in the menu comes from it).
@export var goal: StringName = &""
## Step 206 (grind pass): a boss unique. The boss's kill key (Goals) and its name; owned once it has dropped
## (`PlayerProgress.relics_found`). Rolled on that boss's kill (BossUniques).
@export var boss: StringName = &""
@export var boss_name: String = ""
## Step 736: a Long Wager relic: the burden (WagerMods id) it is won under. Owned once found, as a boss's (WagerSpoils).
@export var wager: StringName = &""


## Slot 1: the held weapon is of this relic's type. Slot 2: any weapon.
func active_for(w: WeaponDef) -> bool:
	return slot == 2 or (w != null and works_with(w.type))


## Slot 1: whether the relic works with weapon type `t` (its own type, or one of `also_types`).
func works_with(t: Enums.WeaponType) -> bool:
	return t == weapon_type or also_types.has(int(t))


## "Blunt + Crush" for tooltips and the compendium.
func types_text() -> String:
	var names: Array[String] = [Enums.WEAPON_TYPE_NAMES[weapon_type]]
	for t in also_types:
		names.append(Enums.WEAPON_TYPE_NAMES[t])
	return " + ".join(names)


## Slot 1: the weapon families this relic works with, for tooltips ("Double-Head Axe, Honed Axe, Thin Axe").
func families_text() -> String:
	var names: Array[String] = []
	for f in SliceContent.FAMILIES:
		if works_with(SliceContent.weapon(f).type):
			names.append(f)
	return ", ".join(names)


## The owned slot-1 relics that work with weapon type `t`.
static func usable(list: Array, t: Enums.WeaponType) -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	for r in list:
		if r != null and r.slot == 1 and r.works_with(t):
			out.append(r)
	return out


## The owned universal (slot 2) relics.
static func universal(list: Array) -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	for r in list:
		if r != null and r.slot == 2:
			out.append(r)
	return out


## Slot 2: the BuildEvents rules this relic adds (a rule may name several triggers in an Array).
func rules() -> Array:
	var out: Array = []
	if slot != 2 or rule.is_empty():
		return out
	var trig = rule.get("trigger", "")
	for t in (trig if trig is Array else [trig]):
		var r := rule.duplicate(true)
		r["trigger"] = StringName(t)
		r["source"] = &"relic2"
		out.append(r)
	return out


## A reward comes from a goal; a starter has none.
## Earned, not a starter: a goal's reward or a boss unique (step 206).
func is_reward() -> bool:
	return goal != &"" or boss != &"" or wager != &""


## Owned: a starter, or the goal that awards it is done (so old saves get what they already earned).
func owned_by(p: PlayerProgress) -> bool:
	if boss != &"" or wager != &"":
		return p.relics_found.has(id)
	if goal == &"":
		return true
	var g := Goals.find(goal)
	return not g.is_empty() and Goals.is_done(p, g)


## How to get it, for the menu: the awarding goal's own description ("Clear the Drowned Spire on Hard.").
func unlock_text() -> String:
	if boss != &"":
		return "a rare drop from the %s." % boss_name
	if wager != &"":
		return "name it at the Long Wager's table and carry %s for %d waves." % [WagerMods.title(wager), Tuning.WAGER_RELIC_CARRY]
	var g := Goals.find(goal)
	return "" if g.is_empty() else String(g.desc)


## The owned relics of `all` for progress `p`.
static func owned_list(all: Array, p: PlayerProgress) -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	for r in all:
		if r.owned_by(p):
			out.append(r)
	return out


static func none_text(t: Enums.WeaponType) -> String:
	return "No relic chosen for %s weapons" % Enums.WEAPON_TYPE_NAMES[t]


const SLOT2_HINT := "Opens after your first Spire Leviathan clear."


static var _slot2_goal := {}

## Slot 2 opens with the first Spire Leviathan kill (the "leviathan" goal's counter, so old saves have it too).
static func slot2_open(p: PlayerProgress) -> bool:
	if _slot2_goal.is_empty():   # looked up once: Goals.find builds the whole list, and the HUD asks every frame (step 522)
		_slot2_goal = Goals.find(&"leviathan")
	return not _slot2_goal.is_empty() and Goals.is_done(p, _slot2_goal)
