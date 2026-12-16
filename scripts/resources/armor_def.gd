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


func stats() -> StatBlock:
	var s := base.scaled(Tuning.ARMOR_GRADE_MULT[grade])
	for i in s.resistances.size():
		s.resistances[i] = base.resistances[i] * Tuning.ARMOR_RES_MULT[grade]
	return s


## Share added to swing / shot / wind-up speed and run speed (0 unless a haste board).
func haste_bonus() -> float:
	return Tuning.ARMOR_HASTE[grade] if haste else 0.0


func level_required() -> int:
	return Tuning.ARMOR_LEVEL_REQ[grade]


func display_name() -> String:
	return "%s %s" % [family, Enums.GRADE_NAMES[grade]]


func slot_name() -> String:
	return "Armor Core" if slot == Slot.CORE else "Armor Board"
