class_name WeaponDef
extends Resource
## A weapon: type → family → grade (GDD 04). Rarity and rolls live on the item instance.

@export var family: String = "Longblade"
@export var mythic_name: String = "Oathblade"
@export var type: Enums.WeaponType = Enums.WeaponType.SLASH
@export var grade: Enums.Grade = Enums.Grade.ALPHA
@export var element: Enums.Element = Enums.Element.NEUTRAL
## Family modifier on the grade's base attack.
@export var atk_mod: float = 1.0
@export var reach: float = 2.4
@export var arc_degrees: float = 140.0
## Damage multiplier per combo hit; its length is the combo length.
@export var combo: Array[float] = [1.0, 1.0, 1.1, 1.6]
## Seconds between combo hits; combo resets after `combo_reset` idle seconds.
@export var swing_time: float = 0.30
@export var combo_reset: float = 0.8
## Hit-stop seconds on hit (heavier = longer).
@export var hitstop: float = 0.05
@export var color: Color = Color(0.85, 0.9, 1.0)


func atk() -> float:
	return Tuning.GRADE_BASE_ATK[grade] * atk_mod


func tech_required() -> int:
	return Tuning.GRADE_TECH_REQ[grade]


func display_name() -> String:
	return "%s %s" % [family, Enums.GRADE_NAMES[grade]]
