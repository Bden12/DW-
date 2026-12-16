class_name BloomIdol
extends Interactable
## A Bloom Idol (Gloamfen, plan row 129): the stone at the end of each spoke. Clear its guard pack,
## then touch it to light it. Lit idols are kept for the trip (the field counts them: all three
## raise the causeway) and each one withers its own root wall, the way home from the ledge.
## `guards` are the pack standing round it; while any lives the idol will not wake.

signal lit_up(idol: BloomIdol)

const COLD := Color(0.35, 0.4, 0.38)
const GLOW := Color(0.62, 1.0, 0.45)

var idol_name := "Bloom Idol"
var guards: Array = []
var lit := false
var _bloom: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	talk_range = 3.0
	LevelGeometry.box(self, Vector3(0, 0.3, 0), Vector3(1.8, 0.6, 1.8), COLD.darkened(0.15))
	LevelGeometry.box(self, Vector3(0, 1.5, 0), Vector3(0.9, 2.4, 0.9), COLD)
	_bloom = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 0.9
	_bloom.mesh = sm
	_bloom.position = Vector3(0, 3.2, 0)
	add_child(_bloom)
	_light = OmniLight3D.new()
	_light.omni_range = 9.0
	_light.position = Vector3(0, 3.2, 0)
	add_child(_light)
	_paint()
	Interactable.label(self, idol_name, Color(0.8, 1.0, 0.75), 4.3, 40)


func guarded() -> bool:
	return guards.any(func(e): return is_instance_valid(e) and not e.is_dead())


func prompt() -> String:
	if lit:
		return ""
	return "touch the idol" if not guarded() else "the idol's guards still stand"


func interact(p: PlayerController) -> void:
	if lit:
		return
	if guarded():
		p.notify.emit("The idol will not wake while its guards stand.")
		return
	light()
	used.emit(p)


func light() -> void:
	if lit:
		return
	lit = true
	_paint()
	lit_up.emit(self)


func map_icon() -> String:
	return "shrine"


func _paint() -> void:
	if _bloom == null:
		return
	_bloom.material_override = EnvMaterials.flat(GLOW if lit else COLD, GLOW if lit else Color.BLACK, 3.0 if lit else 0.0)
	_light.light_color = GLOW
	_light.light_energy = 2.4 if lit else 0.0
