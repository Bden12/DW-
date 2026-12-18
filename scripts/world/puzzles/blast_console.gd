class_name BlastConsole
extends Interactable
## The blast-door console (step 227, plan row R3-09; PLAN-region3 "Relays"): north of the dome. The three lit relays power
## it; use it once to power the blast doors. The Lockdown Siege (R3-10) opens them after that. Stored per trip.
signal powered(console: BlastConsole)

const NEEDED := 3

var relays_lit := 0
var is_powered := false
var _mat: StandardMaterial3D


func _ready() -> void:
	talk_range = 3.0
	LevelGeometry.box(self, Vector3(0, 0.6, 0), Vector3(2.0, 1.2, 0.9), Color(0.3, 0.36, 0.34))
	var sc := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.7, 0.08)
	sc.mesh = bm
	sc.position = Vector3(0, 1.5, 0.3)
	sc.rotation.x = -0.3
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	sc.material_override = _mat
	add_child(sc)
	Interactable.label(self, "Blast-door console", Color(0.7, 0.95, 0.9), 2.8, 38)
	paint()


func paint() -> void:
	if _mat == null:
		return
	var c := Color(0.35, 0.65, 1.0) if is_powered else (Color(0.62, 0.95, 0.8) if relays_lit >= NEEDED else Color(0.55, 0.5, 0.35))
	_mat.albedo_color = c.darkened(0.5)
	_mat.emission = c
	_mat.emission_energy_multiplier = 1.8 if relays_lit >= NEEDED else 0.4


func set_relays(n: int) -> void:
	relays_lit = n
	paint()


func prompt() -> String:
	if is_powered:
		return ""
	if relays_lit < NEEDED:
		return "the console needs power: %d / %d relays lit" % [relays_lit, NEEDED]
	return "power the blast doors"


func interact(p: PlayerController) -> void:
	if is_powered or relays_lit < NEEDED:
		return
	is_powered = true
	paint()
	Sfx.play("shock_zap", global_position, -2.0)
	powered.emit(self)
	used.emit(p)
