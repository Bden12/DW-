class_name RelicDef
extends Resource
## An attack modifier (GDD 06). Only works while wielding its weapon type.

enum Effect { ECHO_FINISHER, WIND_WAVE, QUAKE_RING, SPLIT_SHOT }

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


func active_for(w: WeaponDef) -> bool:
	return w != null and w.type == weapon_type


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
		if best == null or r.power > best.power:
			best = r
	return best


static func none_text(t: Enums.WeaponType) -> String:
	return "No relic for %s weapons yet" % Enums.WEAPON_TYPE_NAMES[t]
