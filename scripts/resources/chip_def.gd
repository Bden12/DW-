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
	return StringName(base)


const ELEMENT_KEYS := ["neutral", "fire", "water", "thunder", "dark", "ground"]
const ELEMENT_NAMES := ["Neutral", "Fire", "Water", "Thunder", "Dark", "Ground"]


func value() -> float:
	if glass and Tuning.GLASS_CHIP_VALUES.has(FAMILY_KEYS[family]):
		return Tuning.GLASS_CHIP_VALUES[FAMILY_KEYS[family]][grade]
	return Tuning.CHIP_VALUES[FAMILY_KEYS[family]][grade]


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
	return value() * float(Tuning.GLASS_DOWN_RATIO.get(FAMILY_KEYS[family], 0.6))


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
	var g: String = Enums.GRADE_NAMES[grade]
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
		return "%s; GLASS: you take +%d%% damage" % [_plain_text(v), roundi(glass_taken() * 100)]
	return _plain_text(v)


func _plain_text(v: float) -> String:
	match family:
		Family.POWER: return "+%d%% weapon damage" % roundi(v * 100)
		Family.WARD: return "+%d%% DEF" % roundi(v * 100)
		Family.FOCUS: return "+%d%% spell power and healing" % roundi(v * 100)
		Family.HASTE: return "+%d%% attack and run speed" % roundi(v * 100)
		Family.TRIGGER: return ChipTriggers.text(self)
		Family.RESIST: return "+%d %s resistance" % [v, ELEMENT_NAMES[element]]
		Family.KEEN: return "+%d%% crit chance" % roundi(v * 100)
		Family.LEECH: return "heal %d%% of weapon damage dealt" % roundi(v * 100)
		Family.ELEMENT:
			var extra := "" if v <= 0.0 else ", +%d%% damage" % roundi(v * 100)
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
