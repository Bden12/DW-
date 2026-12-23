class_name RecordsPlaque
extends Interactable
## The camp's records plaque (GDD 21 G4; step 447: Fault and Deep records, and a page): a slab on the north wall, aether-blue
## text (blue: friendly).

var color := Color.WHITE
var plate: Label3D


func _ready() -> void:
	talk_range = 2.4
	plate = Label3D.new()
	plate.name = "RecordsPlaque"   # live text: not a floating name label
	plate.font_size = 36
	plate.pixel_size = 0.0065
	plate.outline_size = 6
	plate.modulate = color
	plate.position = Vector3(0, 1.75, 0.08)
	add_child(plate)


func prompt() -> String:
	return "read your records"


## The Spire's best time and rank, then (once you have any) your best Fault, this week's and your deepest lampstead.
static func text(p: PlayerProgress) -> String:
	var out := "%s\n%s" % [DrownedSpire.NAME, Records.line(p, DrownedSpire.ID)]
	if p == null:
		return out
	var more: Array[String] = []
	if p.fault_best > 0:
		more.append("Best Fault  ·  Tier %d in %s" % [p.fault_best, FaultRun.clock(p.fault_time)])
	var week := FaultWeekly.best(p, FaultWeekly.now())
	if not week.is_empty():
		more.append("This week  ·  Tier %d in %s" % [week.tier, FaultRun.clock(week.time)])
	if p.deep_best > 0:
		more.append("Lantern Deep  ·  Depth %d" % p.deep_best)
	return out if more.is_empty() else out + "\n" + "\n".join(more)
