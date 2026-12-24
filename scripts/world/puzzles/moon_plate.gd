class_name MoonPlate
extends Interactable
## A moon-phase plate (step 323, plan row R4-17; docs/PLAN-region4.md "Puzzles"): turning it flips the moon's phase for the
## whole floor. Every linked moonlight bridge's cycle moves half a period on, so the spans that were about to fade are
## solid and the ones that were solid begin to flicker. It can be turned again at any time (it is no one-shot lever),
## and it never hurts: a span you could stand on always gives its whole red second first (MoonHazard.shift_phase, step 386).

signal flipped(phase: int)

## The bridges it turns (MoonHazard BRIDGE nodes).
var bridges: Array = []
## 0 = first phase, 1 = flipped.
var phase := 0
var turns := 0
var _disc: MeshInstance3D
var _mat: StandardMaterial3D
var _tw: Tween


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
	return "turn the moon's phase: solid bridges fade, faded ones return"


func interact(p: PlayerController) -> void:
	flip()
	used.emit(p)


## Turns the phase: every bridge moves half a cycle on.
func flip() -> void:
	phase = 1 - phase
	turns += 1
	for b in bridges:
		if is_instance_valid(b):
			b.shift_phase(b.bridge_period() * 0.5)
	if _disc:
		var full := Vector3.ONE if phase == 0 else Vector3(0.62, 1.0, 1.0)   # full moon, then a half
		var glow := 0.7 if phase == 0 else 0.35
		if is_inside_tree():   # the moon turns over on its plate, flares, and settles into its new phase
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_mat.emission_energy_multiplier = 3.0
			_tw = create_tween().set_parallel()
			_tw.tween_property(_disc, "rotation:y", PI * turns, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.tween_property(_disc, "scale", full, 0.45).set_trans(Tween.TRANS_SINE)
			_tw.tween_property(_mat, "emission_energy_multiplier", glow, 0.8)
		else:
			_disc.scale = full
			_mat.emission_energy_multiplier = glow
	Sfx.play("moon_chime", global_position if is_inside_tree() else Vector3.ZERO, 0.0, 1.0, true)
	flipped.emit(phase)


func map_icon() -> String:
	return "lever"
