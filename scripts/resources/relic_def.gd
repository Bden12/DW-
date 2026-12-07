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
