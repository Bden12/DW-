class_name Sapstones
extends RefCounted
## Sapstones (GDD 19, step 10): what leftover siege sap turns into. Three grades; three of one grade
## combine into one of the next at the Forge; a sapstone grafts a small passive onto a loose chip
## (one graft per chip). Counts live in `PlayerProgress.items_held` (ids `sapstone_0..2`), so saves
## already keep them.

const GRADE_NAMES := ["Rough", "Clear", "Radiant"]
## Sap a stone is worth when a siege ends: 3 Rough = 1 Clear = 45 sap, 3 Clear = 1 Radiant = 135.
const SAP_VALUE := [15, 45, 135]
const COMBINE := 3
## A graft's passive by sapstone grade: {name, what it gives, stat, [values]}.
const GRAFTS := {
	&"vital": {"name": "Vital", "desc": "+%d max HP", "stat": "hp", "values": [12.0, 30.0, 70.0]},
	&"warding": {"name": "Warding", "desc": "+%d SPI", "stat": "spirit", "values": [4.0, 10.0, 22.0]},
	&"fleet": {"name": "Fleet", "desc": "+%d SPD", "stat": "speed", "values": [3.0, 7.0, 14.0]},
}
const ORDER: Array[StringName] = [&"vital", &"warding", &"fleet"]


static func item_id(grade: int) -> StringName:
	return StringName("sapstone_%d" % clampi(grade, 0, 2))


static func name_of(grade: int) -> String:
	return "%s Sapstone" % GRADE_NAMES[clampi(grade, 0, 2)]


static func count(p: PlayerProgress, grade: int) -> int:
	return int(p.items_held.get(item_id(grade), 0))


static func add(p: PlayerProgress, grade: int, n: int = 1) -> void:
	p.items_held[item_id(grade)] = count(p, grade) + n


static func total(p: PlayerProgress) -> int:
	var t := 0
	for g in 3:
		t += count(p, g)
	return t


## Leftover sap as stones, biggest grades first: [rough, clear, radiant].
static func from_sap(sap: int) -> Array:
	var left := maxi(sap, 0)
	var out := [0, 0, 0]
	for g in [2, 1, 0]:
		@warning_ignore("integer_division")
		out[g] = left / int(SAP_VALUE[g])
		left -= out[g] * int(SAP_VALUE[g])
	return out


static func can_combine(p: PlayerProgress, grade: int) -> bool:
	return grade >= 0 and grade < 2 and count(p, grade) >= COMBINE


## Three of a grade become one of the next. Returns false if you lack the stones.
static func combine(p: PlayerProgress, grade: int) -> bool:
	if not can_combine(p, grade):
		return false
	p.items_held[item_id(grade)] = count(p, grade) - COMBINE
	add(p, grade + 1)
	return true


static func graft_name(graft: StringName) -> String:
	return String(GRAFTS[graft].name) if GRAFTS.has(graft) else ""


static func graft_value(graft: StringName, grade: int) -> float:
	return float(GRAFTS[graft].values[clampi(grade, 0, 2)]) if GRAFTS.has(graft) else 0.0


static func graft_text(graft: StringName, grade: int) -> String:
	if not GRAFTS.has(graft):
		return ""
	return String(GRAFTS[graft].desc) % roundi(graft_value(graft, grade))


## Adds a chip's graft to a stat block (ChipDef.add_to calls this).
static func apply_graft(c: ChipDef, s: StatBlock) -> void:
	if not GRAFTS.has(c.graft):
		return
	var v := graft_value(c.graft, c.graft_grade)
	match String(GRAFTS[c.graft].stat):
		"hp": s.hp += v
		"spirit": s.spirit += v
		"speed": s.speed += v


## Why a graft can't be made, or "" when it can: a loose chip of id `chip_id` in the bag, no graft on
## it yet, and a sapstone of `grade`.
static func graft_blocker(p: PlayerProgress, chip_id: StringName, graft: StringName, grade: int) -> String:
	if not GRAFTS.has(graft):
		return "Unknown graft."
	var inv := p.inventory
	if inv.chip_count(chip_id) <= 0:
		return "No such chip in the bag."
	if inv.chip_defs[chip_id].graft != &"":
		return "That chip already carries a graft."
	if count(p, grade) <= 0:
		return "You have no %s." % name_of(grade)
	return ""


## Grafts one chip: takes the loose chip and a sapstone, puts back the grafted chip (its own stack).
## Returns the grafted chip, or null.
static func graft_chip(p: PlayerProgress, chip_id: StringName, graft: StringName, grade: int) -> ChipDef:
	if graft_blocker(p, chip_id, graft, grade) != "":
		return null
	var old: ChipDef = p.inventory.take_chip(chip_id)
	if old == null:
		return null
	p.items_held[item_id(grade)] = count(p, grade) - 1
	var c := old.at_grade(old.grade)   # step 433: a trigger or glass chip stays one
	c.graft = graft
	c.graft_grade = grade
	p.inventory.add_chip(c)
	return c
