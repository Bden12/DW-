class_name LabTerminal
extends Interactable
## A lab terminal (step 227, plan row R3-09; PLAN-region3 "Knowledge pays", owner decisions D9). A short lab log:
##   {"kind": "study", "target": "<enemy kind>", ...}   studies a robot or experiment (LabStudy: Compendium line, +10% damage)
##   {"kind": "mural", "target": "<region 4 kind>", ...}   a star mural: the same rule (LabStudy.SKY_KINDS)
##   {"kind": "schematic", "target": "<Schematics id>", ...}   unlocks a Forge piece for good (Schematics.unlock)
##   {"kind": "star_hint", ...}   a star mural that teaches a crossing and studies nothing (step 532)
##   {"kind": "hint", ...}   a puzzle hint (a breaker combination, an alarm lesson)
## Reading is free and repeatable; the effect lands once (the log says so). Knowledge is optional power, never a gate.
## `apply(progress, entry)` is the rule (tests call it); the scene calls it from `read_log` with the run's progress.
signal read_log(term: LabTerminal, player: PlayerController)

var entry: Dictionary = {}
var title := "Lab terminal"   # step 346: a star mural reads "Star mural"
var read := false
var _screen: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	talk_range = 2.4
	LevelGeometry.box(self, Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.5), Color(0.3, 0.36, 0.34))
	_screen = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.45, 0.06)
	_screen.mesh = bm
	_screen.position = Vector3(0, 1.0, 0.27)
	_screen.rotation.x = -0.35
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_screen.material_override = _mat
	add_child(_screen)
	Interactable.label(self, title, Color(0.7, 0.95, 0.9), 2.2, 36)
	_paint()


func _paint() -> void:
	if _mat == null:
		return
	# Read = steady blue (friendly); unread = a pale flicker-green that says "something here".
	var c := Color(0.35, 0.65, 1.0) if read else Color(0.62, 0.95, 0.8)
	_mat.albedo_color = c.darkened(0.5)
	_mat.emission = c
	_mat.emission_energy_multiplier = 0.9 if read else 1.6


func prompt() -> String:
	if String(entry.get("kind", "")) in ["mural", "star_hint"]:
		return "study the star mural"
	return "re-read the lab log" if read else "read the lab log"


func interact(p: PlayerController) -> void:
	read = true
	_paint()
	read_log.emit(self, p)
	used.emit(p)


## Applies a log to the player's progress and returns the line to show. Safe to repeat.
static func apply(p: PlayerProgress, e: Dictionary) -> String:
	var text := String(e.get("text", ""))
	match String(e.get("kind", "hint")):
		"study", "mural":   # step 336 (R4-25): a star mural studies a region 4 kind the same way
			var kind := String(e.get("target", ""))
			if LabStudy.study(p, kind):
				return "%s Studied: %s (+%d%% damage). %s" % [text, kind, roundi(LabStudy.BONUS * 100.0), LabStudy.line(kind)]
			return "%s (You have already studied the %s.)" % [text, kind]
		"schematic":
			var id := StringName(String(e.get("target", "")))
			if Schematics.unlock(p, id):
				return "%s Schematic found: %s. The Forge can make it now." % [text, Schematics.display_name(id)]
			return "%s (You already hold the %s schematic.)" % [text, Schematics.display_name(id)]
	return text
