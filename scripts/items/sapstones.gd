class_name Sapstones
extends RefCounted
## Sapstones (GDD 19, step 10): what leftover siege sap turns into, and the one price of changing a piece of gear: a Forge
## reroll, a stir at the Blightwell. Step 706 made the three grades one stone and ended new chip grafts; a chip grafted
## before keeps its graft. Counted in `Inventory.materials`.

const ID := &"sapstone"
const NAME := "Sapstone"
## Sap a stone is worth when a siege ends.
const SAP_VALUE := 15
## A graft's passive by the grade it was made with: {name, what it gives, stat, [values]}.
const GRAFTS := {
	&"vital": {"name": "Vital", "desc": "+%d max HP", "stat": "hp", "values": [12.0, 30.0, 70.0]},
	&"warding": {"name": "Warding", "desc": "+%d SPI", "stat": "spirit", "values": [4.0, 10.0, 22.0]},
	&"fleet": {"name": "Fleet", "desc": "+%d SPD", "stat": "speed", "values": [3.0, 7.0, 14.0]},
}
const ORDER: Array[StringName] = [&"vital", &"warding", &"fleet"]


static func count(p: PlayerProgress) -> int:
	return int(p.inventory.materials.get(ID, 0))


static func add(p: PlayerProgress, n: int = 1) -> void:
	p.inventory.add_material(ID, n)


## Stones one change to `g` takes: 1 on Alpha, 3 on Beta, 9 on Gamma and up.
static func cost(g: GearItem) -> int:
	return int(Tuning.SAPSTONE_COST[clampi(g.grade(), 0, Tuning.SAPSTONE_COST.size() - 1)])


## "a Sapstone", "3 Sapstones".
static func words(n: int) -> String:
	return "a Sapstone" if n == 1 else "%d Sapstones" % n


static func can_pay(p: PlayerProgress, g: GearItem) -> bool:
	return count(p) >= cost(g)


static func pay(p: PlayerProgress, g: GearItem) -> void:
	p.inventory.materials[ID] = count(p) - cost(g)


## Leftover sap as stones.
static func from_sap(sap: int) -> int:
	@warning_ignore("integer_division")
	return maxi(sap, 0) / SAP_VALUE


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
