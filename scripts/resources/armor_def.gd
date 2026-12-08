class_name ArmorDef
extends Resource
## Armor (GDD 06): an Armor Core (main armor) or an Armor Board (sub-armor).
## Stats are given at Alpha and scale with grade (Tuning.ARMOR_GRADE_MULT).

enum Slot { CORE, BOARD }

@export var family: String = "Bark Plate"
@export var slot: Slot = Slot.CORE
@export var grade: Enums.Grade = Enums.Grade.ALPHA
## Alpha stats (resistances are not scaled by grade: they come in fixed steps).
@export var base: StatBlock = StatBlock.new()


func stats() -> StatBlock:
	var s := base.scaled(Tuning.ARMOR_GRADE_MULT[grade])
	return s


func level_required() -> int:
	return Tuning.ARMOR_LEVEL_REQ[grade]


func display_name() -> String:
	return "%s %s" % [family, Enums.GRADE_NAMES[grade]]


func slot_name() -> String:
	return "Armor Core" if slot == Slot.CORE else "Armor Board"
