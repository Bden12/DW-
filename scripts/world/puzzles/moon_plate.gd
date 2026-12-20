class_name MoonPlate
extends Interactable
## A moon-phase plate (step 323, plan row R4-17; docs/PLAN-region4.md "Puzzles"): turning it flips the moon's phase for the
## whole floor. Every linked moonlight bridge's cycle moves half a period on, so the spans that were about to fade are
## solid and the ones that were solid begin to flicker. It can be turned again at any time (it is no one-shot lever),
## and it never hurts: a flip that catches you mid-span is what the Starhook is for (GDD 14 "Moon").

signal flipped(phase: int)

## The bridges it turns (MoonHazard BRIDGE nodes).
var bridges: Array = []
## 0 = first phase, 1 = flipped.
var phase := 0
var turns := 0
var _disc: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	LevelGeometry.box(self, Vector3(0, 0.15, 0), Vector3(1.8, 0.3, 1.8), Color(0.62, 0.64, 0.7))
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.82, 0.86, 1.0)
	_mat.emission_enabled = true
	_mat.emission = Color(0.7, 0.75, 1.0)
	_mat.emission_energy_multiplier = 0.7
	_disc = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.55
	s.height = 1.1
	_disc.mesh = s
	_disc.material_override = _mat
	_disc.position = Vector3(0, 1.1, 0)
	add_child(_disc)
	Interactable.label(self, "Moon-phase plate", Color(0.82, 0.86, 1.0), 2.6, 40)


func prompt() -> String:
	return "turn the moon-phase plate"


func interact(p: PlayerController) -> void:
	flip()
	used.emit(p)


## Turns the phase: every bridge moves half a cycle on.
func flip() -> void:
	phase = 1 - phase
	turns += 1
	for b in bridges:
		if is_instance_valid(b):
			b.phase_offset += b.bridge_period() * 0.5
	if _disc:
		_disc.scale = Vector3(1.0, 1.0, 1.0) if phase == 0 else Vector3(0.62, 1.0, 1.0)   # full moon, then a half
		_mat.emission_energy_multiplier = 0.7 if phase == 0 else 0.35
	Sfx.play("moon_chime", global_position if is_inside_tree() else Vector3.ZERO, 0.0, 1.0, true)
	flipped.emit(phase)


func map_icon() -> String:
	return "lever"
