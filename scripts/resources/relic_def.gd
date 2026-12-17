class_name RelicDef
extends Resource
## An attack modifier (GDD 06). Only works while wielding its weapon type.

enum Effect { ECHO_FINISHER, WIND_WAVE, QUAKE_RING, SPLIT_SHOT,
	EXECUTE,     ## hits on an enemy under EXECUTE_BELOW of its HP deal +power extra
	CHAIN_ARC,   ## a charged blow arcs on through up to every_n more enemies within radius, power each
	VORTEX,      ## a charged blow drags enemies within radius in to the spot, and strikes for power
	RICOCHET }   ## a shot or burst jumps on to the nearest other enemy (every_n times) for power

const EXECUTE_BELOW := 0.25

@export var id: StringName = &""
@export var display_name: String = ""
@export var weapon_type: Enums.WeaponType = Enums.WeaponType.SLASH
@export var effect: Effect = Effect.ECHO_FINISHER
@export var description: String = ""
## Effect strength (damage share of the triggering attack).
@export var power: float = 0.5
## SPLIT_SHOT: every Nth shot.
@export var every_n: int = 3
## QUAKE_RING radius, WIND_WAVE range.
@export var radius: float = 4.0
## 0 = a starter (everyone owns it); 1 = a reward. A higher tier outranks any power (auto_relic).
@export var tier: int = 0
## For a reward: the Goals id whose completion unlocks it (the unlock hint in the menu comes from it).
@export var goal: StringName = &""


func active_for(w: WeaponDef) -> bool:
	return w != null and w.type == weapon_type


## A Cast relic works on spells whenever it is owned (no weapon is CAST), so it never reads as inactive.
func works_on_spells() -> bool:
	return weapon_type == Enums.WeaponType.CAST


## The owned relics that work with weapon type `t`.
static func usable(list: Array, t: Enums.WeaponType) -> Array[RelicDef]:
	var out: Array[RelicDef] = []
	for r in list:
		if r != null and r.weapon_type == t:
			out.append(r)
	return out


## The strongest owned relic for weapon type `t` (ties: the first listed), or null.
static func best_for(list: Array, t: Enums.WeaponType) -> RelicDef:
	var best: RelicDef = null
	for r in usable(list, t):
		if best == null or r.tier > best.tier or (r.tier == best.tier and r.power > best.power):
			best = r
	return best


## Owned: a starter, or the goal that awards it is done (so old saves get what they already earned).
func owned_by(p: PlayerProgress) -> bool:
	if tier == 0 or goal == &"":
		return true
	var g := Goals.find(goal)
	return not g.is_empty() and Goals.is_done(p, g)


## How to get it, for the menu: the awarding goal's own description ("Clear the Drowned Spire on Hard.").
func unlock_text() -> String:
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
	return "No relic for %s weapons yet" % Enums.WEAPON_TYPE_NAMES[t]
