class_name Waystone
extends Interactable
## Fast travel (step 15). A waystone stands at each dungeon's gate in a field area; touch it once
## to attune it (saved with your progress). The camp's waystone then carries you straight to any
## gate you've attuned, and a gate's waystone carries you back to camp. The scene does the moving:
## it listens for `travel`.

signal attuned(stone: Waystone, player: PlayerController)
signal travel(stone: Waystone, player: PlayerController)

## The attunement this stone grants (or, in camp, the one it needs): a key in progress.quests_done.
var stone_id: StringName = &""
var display_name := "Waystone"
## True for the camp's stone (travels out); false for a gate stone (attunes, travels home).
var in_camp := false
var is_attuned: Callable = func() -> bool: return false
var _glow: StandardMaterial3D


func _ready() -> void:
	talk_range = 3.0
	var base := EnvMaterials.flat(Color(0.36, 0.37, 0.4))
	LevelGeometry.box(self, Vector3(0, 0.2, 0), Vector3(2.6, 0.4, 2.6), Color(0.36, 0.37, 0.4), base)
	LevelGeometry.box(self, Vector3(0, 1.6, 0), Vector3(0.9, 2.8, 0.6), Color(0.4, 0.41, 0.45), base)
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color(0.4, 0.75, 1.0)
	_glow.emission_enabled = true
	_glow.emission = Color(0.3, 0.65, 1.0)
	add_child(_rune(Vector3(0, 1.9, 0.31)))
	add_child(_rune(Vector3(0, 1.9, -0.31)))
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.75, 1.0)
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position.y = 2.6
	add_child(light)
	Interactable.label(self, display_name, Color(0.6, 0.85, 1.0), 3.7)
	refresh()


func _rune(at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.35, 1.2, 0.04)
	m.mesh = b
	m.material_override = _glow
	m.position = at
	return m


## Glows bright once attuned, dim before.
func refresh() -> void:
	if _glow:
		_glow.emission_energy_multiplier = 1.6 if is_attuned.call() else 0.25


func prompt() -> String:
	if in_camp:
		return "travel to the %s" % display_name.trim_prefix("Waystone: ") if is_attuned.call() else "the waystone is dark (attune its twin out in the field)"
	return "attune the waystone" if not is_attuned.call() else "travel back to camp"


func interact(p: PlayerController) -> void:
	if in_camp:
		if is_attuned.call():
			travel.emit(self, p)
	elif not is_attuned.call():
		p.progress.quests_done[stone_id] = true
		refresh()
		p.popup_text("Attuned", Color(0.5, 0.85, 1.0))
		attuned.emit(self, p)
	else:
		travel.emit(self, p)
	used.emit(p)


func map_icon() -> String:
	return "waystone"
