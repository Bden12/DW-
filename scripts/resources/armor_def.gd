class_name ArmorDef
extends Resource
## Armor (GDD 06): an Armor Core (main armor) or an Armor Board (sub-armor).
## Stats are given at Alpha and scale with grade (Tuning.ARMOR_GRADE_MULT); the family's own
## resistance scales more gently (Tuning.ARMOR_RES_MULT, step 128).

enum Slot { CORE, BOARD }

@export var family: String = "Bark Plate"
@export var slot: Slot = Slot.CORE
@export var grade: Enums.Grade = Enums.Grade.ALPHA
## Alpha stats and resistances.
@export var base: StatBlock = StatBlock.new()
## Step 128: a haste board (the Scout Board) adds Tuning.ARMOR_HASTE[grade] to swing and run speed.
@export var haste: bool = false
## Step 507: the family's built-in bonus, a key of Tuning.ARMOR_BONUS (&"" = none): a share per grade.
@export var bonus: StringName = &""


func stats() -> StatBlock:
	var s := base.scaled(Tuning.ARMOR_GRADE_MULT[grade])
	for i in s.resistances.size():
		s.resistances[i] = base.resistances[i] * Tuning.ARMOR_RES_MULT[grade]
	return s


## Share added to swing / shot / wind-up speed and run speed (0 unless a haste board).
func haste_bonus() -> float:
	return Tuning.ARMOR_HASTE[grade] if haste else 0.0


## Step 507: the built-in bonus's share for `key` (0 unless this family has it).
func bonus_value(key: StringName) -> float:
	return float(Tuning.ARMOR_BONUS[key].v[grade]) if bonus == key and key != &"" else 0.0


## "Crit chance +4%" ("" without one), for the item page and the Compendium.
func bonus_text() -> String:
	return String(Tuning.ARMOR_BONUS[bonus].text) % roundi(bonus_value(bonus) * 100) if bonus != &"" else ""


func level_required() -> int:
	return Tuning.ARMOR_LEVEL_REQ[grade]


func display_name() -> String:
	return "%s %s" % [family, Enums.GRADE_NAMES[grade]]


func slot_name() -> String:
	return "Armor Core" if slot == Slot.CORE else "Armor Board"
