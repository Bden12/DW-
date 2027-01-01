class_name GroundsEvents
extends RefCounted
## The Grounds' own field events (step 227, plan row R3-09; PLAN-region3 "Field events"). FieldEventKit hands these kinds
## here. Each has a `guards` list (guarded events finish when it is down: GroundsPuzzles watches) or a puzzle:
##   supply    a drop pod, a robot squad guards it; clear them and the pod opens (a chest)
##   specimen  an Elite experiment is loose; beating it leaves a researcher's note (a study)
##   malfunction  a Bulwark stuck in a loop against a wall: a free kill, or free plates
##   cache     a terminal under a laser fence, and a prism puzzle in the open that switches the fence off (a schematic)

const KINDS: Array[StringName] = [&"supply", &"specimen", &"malfunction", &"cache"]
const SUPPLY_RECIPE := "aw_skirmish"
const MALFUNCTION_SHARDS := 25
const MALFUNCTION_GOLD := 15
const CACHE_FENCE_R := 2.6
## The cache's prism puzzle, relative to its terminal (metres).
const CACHE_EMITTER := Vector3(-5.0, 0, -4.0)
const CACHE_PRISM := Vector3(3.0, 0, -4.0)
const CACHE_RECEIVER := Vector3(3.0, 0, 4.0)
const CACHE_SCHEMATIC := "tidewall_mail"
const SPECIMEN_STUDY := "Splicerling"


static func set_up(f: FieldArea, ev: Dictionary) -> void:
	match ev.kind:
		&"supply": _supply(f, ev)
		&"specimen": _specimen(f, ev)
		&"malfunction": _malfunction(f, ev)
		&"cache": _cache(f, ev)


static func guards_down(ev: Dictionary) -> bool:
	for e in ev.get("guards", []):
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


static func _own(f: FieldArea, made: Array) -> void:
	for e in made:
		f.pack_enemies.erase(e)
		e.make_sentry(2.5, 1.15)
		f.event_enemies.append(e)


static func _supply(f: FieldArea, ev: Dictionary) -> void:
	var pod := EventProp.new()
	pod.style = "pod"
	pod.text = "open the supply pod"
	pod.position = ev.at
	f.add_child(pod)
	var made := f._pack_recipe(f.settle(ev.at + Vector3(3.5, 0, 0), ev.at), SUPPLY_RECIPE, &"field_event")
	_own(f, made)
	ev["node"] = pod
	ev["guards"] = made
	pod.used.connect(func(p):
		if guards_down(ev):
			f.finish_event(ev, p))
	ev.text = "A supply pod has landed and a robot squad guards it. Clear them to open it."


static func _specimen(f: FieldArea, ev: Dictionary) -> void:
	var made := f._pack(ev.at, ["Voltoad"], "never", -1, [Enums.Variant.ELITE])
	_own(f, made)
	ev["guards"] = made
	ev.text = "An experiment has broken out of its tank: an Elite Voltoad. A researcher's note lies where it came from."


static func _malfunction(f: FieldArea, ev: Dictionary) -> void:
	var made := f._pack(ev.at, ["Bulwark"], "never")
	_own(f, made)
	ev["guards"] = made
	ev.text = "A Bulwark is stuck in a loop, grinding against a wall. Free plates, or leave it."


static func _cache(f: FieldArea, ev: Dictionary) -> void:
	var t := LabTerminal.new()
	t.entry = {"kind": "schematic", "target": CACHE_SCHEMATIC, "text": "Data cache: the lab sealed its best pattern behind a laser fence."}
	t.position = ev.at
	t.enabled = false
	f.add_child(t)
	var fence: Array = []
	var r := CACHE_FENCE_R
	var sides := [[Vector3(-r, 0, -r), 0.0], [Vector3(r, 0, -r), PI * 0.5], [Vector3(r, 0, r), PI], [Vector3(-r, 0, r), -PI * 0.5]]
	for i in 4:
		var h := LaserHazard.gate(ev.at + sides[i][0], sides[i][1], r * 2.0, i * 0.4, f.mode)
		h.tag = StringName("cache_%d_%d" % [ev.cell.x, ev.cell.y])
		f.add_child(h)
		fence.append(h)
	var pr := PrismRelay.new()
	pr.emitter = ev.at + CACHE_EMITTER
	pr.emit_dir = 1
	pr.receiver = ev.at + CACHE_RECEIVER
	pr.prism_at = [ev.at + CACHE_PRISM]
	pr.facings = [0]
	pr.tag = StringName("cache_beam_%d_%d" % [ev.cell.x, ev.cell.y])
	pr.mode = f.mode
	pr.position = pr.emitter
	f.add_child(pr)
	pr.solved.connect(func(_r):
		for h in fence:
			h.set_active(false)
		t.enabled = true)
	t.read_log.connect(func(term, p):
		if f.get("puzzles") != null:
			f.puzzles.lab_log.emit(term.entry)
		f.finish_event(ev, p))
	ev["node"] = t
	ev["terminal"] = t
	ev["prism"] = pr
	ev["fence"] = fence
	ev.text = "A data cache sits under a laser fence. Turn the prism (strike it) so the beam reaches the receiver."


## The reward.
static func pay(f: FieldArea, ev: Dictionary, _p: PlayerController) -> void:
	match ev.kind:
		&"supply":
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 1.6), ev.at), "event")
			if ev.has("node"):
				ev.node.visible = false
				ev.node.enabled = false
		&"specimen":
			var puz = f.get("puzzles")
			if puz != null:
				puz.lab_log.emit({"kind": "study", "target": SPECIMEN_STUDY, "text": "Researcher's note: the tank held a spliced brood."})
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 1.6), ev.at), "event_rich")
		&"malfunction":
			f.event_reward.emit(MALFUNCTION_SHARDS, MALFUNCTION_GOLD, ev.at + Vector3(0, 0.5, 0))
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 1.6), ev.at), "event")
		&"cache":   # the schematic is a once-ever find; the piece is there every time
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 1.8), ev.at), "event")
