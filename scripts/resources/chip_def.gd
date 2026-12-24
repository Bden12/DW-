class_name ChipDef
extends Resource
## A chip (GDD 06): socketed into gear for a stat, resistance or weapon effect.
## Grades Alpha → Beta → Gamma → Delta (0..3; Delta is upgrade only, step 433). Chips can be removed for free.

## Step 152: stat chips are shares (Power % weapon damage, Ward % DEF, Focus % spell power, Haste % attack and
## run speed); TRIGGER chips (index 8, saves store the number: only ever append) carry a rule from
## Tuning.TRIGGER_CHIPS in `trig`, written in BuildEvents' rule format.
enum Family { POWER, WARD, FOCUS, HASTE, RESIST, KEEN, LEECH, ELEMENT, TRIGGER }
const FAMILY_KEYS := ["power", "ward", "focus", "haste", "resist", "keen", "leech", "element", "trigger"]
const FAMILY_NAMES := ["Power", "Ward", "Focus", "Haste", "Resist", "Keen", "Leech", "Element", "Trigger"]

@export var family: Family = Family.POWER
@export var grade: int = 0
## RESIST / ELEMENT: which element.
@export var element: Enums.Element = Enums.Element.NEUTRAL
## A graft from a sapstone (step 10, Sapstones): one small passive per chip, by sapstone grade.
@export var graft: StringName = &""
@export var graft_grade: int = 0
## TRIGGER chips: the key into Tuning.TRIGGER_CHIPS (an unknown key is a chip that does nothing).
@export var trig: StringName = &""
## Step 169 (B11): a GLASS chip: a bigger upside (Tuning.GLASS_CHIP_VALUES) and extra damage taken. Only
## Power, Focus, Haste and Keen come in glass; it stacks apart from the plain chip.
@export var glass := false
## Step 436 (ChipLevels): a Delta chip's level, 0 to Tuning.CHIP_LEVEL_TOP. A levelled chip is its own stack.
@export var level := 0
## Step 515 (SocketMods.worn): what a special socket multiplies this chip's numbers and its glass downside by. Only ever
## set on the copy a socket works with: not in the id, never saved.
var boost := 1.0
var glass_cost := 1.0


static func make(f: Family, g: int = 0, e: Enums.Element = Enums.Element.NEUTRAL, t: StringName = &"") -> ChipDef:
	var c := ChipDef.new()
	c.family = f
	c.trig = t
	c.grade = clampi(g, 0, Tuning.CHIP_GRADES - 1)
	c.element = e
	return c


## The same chip at another grade: its trigger, glass and graft come along.
func at_grade(g: int) -> ChipDef:
	var c := ChipDef.make(family, g, element, trig)
	c.glass = glass
	c.graft = graft
	c.graft_grade = graft_grade
	c.level = level if c.grade == grade else 0
	c.boost = boost
	c.glass_cost = glass_cost
	return c


## Stable id, e.g. "power_0", "resist_fire_1". Equal chips share an id (they stack).
func id() -> StringName:
	var base: String
	if family == Family.TRIGGER:
		base = "trigger_%s_%d" % [trig, grade]
	elif family == Family.RESIST or family == Family.ELEMENT:
		base = "%s_%s_%d" % [FAMILY_KEYS[family], ELEMENT_KEYS[element], grade]
	else:
		base = "%s_%d" % [FAMILY_KEYS[family], grade]
	# A grafted chip is its own stack (it is no longer like the others).
	if graft != &"":
		base += "+%s%d" % [graft, graft_grade]
	if glass:
		base += "+glass"
	if level > 0:
		base += "+l%d" % level
	return StringName(base)


const ELEMENT_KEYS := ["neutral", "fire", "water", "thunder", "dark", "ground"]
const ELEMENT_NAMES := ["Neutral", "Fire", "Water", "Thunder", "Dark", "Ground"]


func value() -> float:
	var table: Dictionary = Tuning.GLASS_CHIP_VALUES if glass and Tuning.GLASS_CHIP_VALUES.has(FAMILY_KEYS[family]) else Tuning.CHIP_VALUES
	return float(table[FAMILY_KEYS[family]][grade]) * level_mult()


## What its level, and the special socket it sits in, multiply its numbers by.
func level_mult() -> float:
	return (1.0 + level * Tuning.CHIP_LEVEL_SHARE) * boost


## A share as a percentage, with a decimal only when it has one: "16", "16.8".
static func pct(v: float) -> String:
	return String.num(v * 100.0, 1).trim_suffix(".0")


## The Tuning.TRIGGER_CHIPS entry of a trigger chip ({} for other chips and unknown keys).
func trig_data() -> Dictionary:
	return Tuning.TRIGGER_CHIPS.get(trig, {}) if family == Family.TRIGGER else {}


## Step 169: whether this family comes in glass.
static func glass_family(f: Family) -> bool:
	return Tuning.GLASS_CHIP_VALUES.has(FAMILY_KEYS[f])


## Step 169: the extra damage taken a glass chip costs (0 for a plain one).
func glass_taken() -> float:
	if not glass:
		return 0.0
	return value() * float(Tuning.GLASS_DOWN_RATIO.get(FAMILY_KEYS[family], 0.6)) * glass_cost


## Which gear takes it: "weapon", "armor", or "any" (stat chips).
func slot_kind() -> String:
	if family == Family.ELEMENT:
		return "weapon"
	return str(trig_data().get("slot", "any"))


## The BuildEvents rule this chip adds while socketed ({} for stat chips).
func rule() -> Dictionary:
	return ChipTriggers.rule(self)


## Element chips only work in weapons.
func weapon_only() -> bool:
	return family == Family.ELEMENT


func display_name() -> String:
	var g: String = Enums.GRADE_NAMES[grade] + (" +%d" % level if level > 0 else "")
	if glass:
		return "Glass %s Chip %s%s" % [FAMILY_NAMES[family], g, "" if graft == &"" else " (%s)" % Sapstones.graft_name(graft)]
	var tail := "" if graft == &"" else " (%s)" % Sapstones.graft_name(graft)
	if family == Family.TRIGGER:
		return "%s Chip %s%s" % [trig_data().get("name", "Trigger"), g, tail]
	if family == Family.RESIST:
		return "%s Resist Chip %s%s" % [ELEMENT_NAMES[element], g, tail]
	if family == Family.ELEMENT:
		return "%s Chip %s%s" % [ELEMENT_NAMES[element], g, tail]
	return "%s Chip %s%s" % [FAMILY_NAMES[family], g, tail]


func describe() -> String:
	var base := _describe_base()
	if graft == &"":
		return base
	return "%s; graft: %s" % [base, Sapstones.graft_text(graft, graft_grade)]


func _describe_base() -> String:
	var v := value()
	if glass:
		return "%s; GLASS: you take +%s%% damage" % [_plain_text(v), pct(glass_taken())]
	return _plain_text(v)


func _plain_text(v: float) -> String:
	match family:
		Family.POWER: return "+%s%% weapon damage" % pct(v)
		Family.WARD: return "+%s%% DEF" % pct(v)
		Family.FOCUS: return "+%s%% spell power and healing" % pct(v)
		Family.HASTE: return "+%s%% attack and run speed" % pct(v)
		Family.TRIGGER: return ChipTriggers.text(self)
		Family.RESIST: return "+%d %s resistance" % [v, ELEMENT_NAMES[element]]
		Family.KEEN: return "+%s%% crit chance" % pct(v)
		Family.LEECH: return "heal %s%% of weapon damage dealt" % pct(v)
		Family.ELEMENT:
			var extra := "" if v <= 0.0 else ", +%s%% damage" % pct(v)
			return "weapon only: hits deal %s damage%s" % [ELEMENT_NAMES[element], extra]
	return ""


## Adds this chip's FLAT bonus to a block (in place): only Resist is flat now; the % chips
## go through Equipment (power, focus, haste, stat_pct).
func add_to(s: StatBlock) -> void:
	var v := value()
	match family:
		Family.RESIST: s.resistances[element] += v
	if graft != &"":
		Sapstones.apply_graft(self, s)


func price() -> int:
	return Tuning.PRICE_CHIP[grade] * (2 if family == Family.TRIGGER or glass else 1)
