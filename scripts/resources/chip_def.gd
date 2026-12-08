class_name ChipDef
extends Resource
## A chip (GDD 06): socketed into gear for a stat, resistance or weapon effect.
## Grades Alpha → Beta → Gamma (0..2). Chips can be removed for free.

enum Family { POWER, WARD, FOCUS, HASTE, RESIST, KEEN, LEECH, ELEMENT }
const FAMILY_KEYS := ["power", "ward", "focus", "haste", "resist", "keen", "leech", "element"]
const FAMILY_NAMES := ["Power", "Ward", "Focus", "Haste", "Resist", "Keen", "Leech", "Element"]

@export var family: Family = Family.POWER
@export var grade: int = 0
## RESIST / ELEMENT: which element.
@export var element: Enums.Element = Enums.Element.NEUTRAL


static func make(f: Family, g: int = 0, e: Enums.Element = Enums.Element.NEUTRAL) -> ChipDef:
	var c := ChipDef.new()
	c.family = f
	c.grade = clampi(g, 0, 2)
	c.element = e
	return c


## Stable id, e.g. "power_0", "resist_fire_1". Equal chips share an id (they stack).
func id() -> StringName:
	if family == Family.RESIST or family == Family.ELEMENT:
		return StringName("%s_%s_%d" % [FAMILY_KEYS[family], ELEMENT_KEYS[element], grade])
	return StringName("%s_%d" % [FAMILY_KEYS[family], grade])


const ELEMENT_KEYS := ["neutral", "fire", "water", "thunder", "dark", "ground"]
const ELEMENT_NAMES := ["Neutral", "Fire", "Water", "Thunder", "Dark", "Ground"]


func value() -> float:
	return Tuning.CHIP_VALUES[FAMILY_KEYS[family]][grade]


## Element chips only work in weapons.
func weapon_only() -> bool:
	return family == Family.ELEMENT


func display_name() -> String:
	var g: String = Enums.GRADE_NAMES[grade]
	if family == Family.RESIST:
		return "%s Resist Chip %s" % [ELEMENT_NAMES[element], g]
	if family == Family.ELEMENT:
		return "%s Chip %s" % [ELEMENT_NAMES[element], g]
	return "%s Chip %s" % [FAMILY_NAMES[family], g]


func describe() -> String:
	var v := value()
	match family:
		Family.POWER: return "+%d STR" % v
		Family.WARD: return "+%d DEF" % v
		Family.FOCUS: return "+%d WIS" % v
		Family.HASTE: return "+%d SPD" % v
		Family.RESIST: return "+%d %s resistance" % [v, ELEMENT_NAMES[element]]
		Family.KEEN: return "+%d%% crit chance" % roundi(v * 100)
		Family.LEECH: return "heal %d%% of weapon damage dealt" % roundi(v * 100)
		Family.ELEMENT:
			var extra := "" if v <= 0.0 else ", +%d%% damage" % roundi(v * 100)
			return "weapon only: hits deal %s damage%s" % [ELEMENT_NAMES[element], extra]
	return ""


## Adds this chip's stat bonus to a block (in place).
func add_to(s: StatBlock) -> void:
	var v := value()
	match family:
		Family.POWER: s.strength += v
		Family.WARD: s.defense += v
		Family.FOCUS: s.wisdom += v
		Family.HASTE: s.speed += v
		Family.RESIST: s.resistances[element] += v


func price() -> int:
	return Tuning.PRICE_CHIP[grade]
