class_name Waystone
extends Interactable
## Fast travel (step 15). A waystone stands at each dungeon's gate in a field area; touch it once
## to attune it (saved with your progress). The camp's Realm Portal then offers that gate as a
## place to arrive in the field (outside the dungeon: you still walk in), and the waystone carries
## you back to camp. The scene does the moving: it listens for `travel`.

signal attuned(stone: Waystone, player: PlayerController)
signal travel(stone: Waystone, player: PlayerController)

## The attunement this stone grants: a key in progress.quests_done.
var stone_id: StringName = &""
var display_name := "Waystone"
var is_attuned: Callable = func() -> bool: return false
## The Gate Siege (GDD 19) stands between you and the stone: while this is valid it is asked
## first, and the stone attunes only when it returns true. `prompt_override` may name the siege's
## state ("" keeps the usual words).
var before_attune := Callable()
var prompt_override := Callable()
## Once attuned: if valid, called with the player instead of travelling at once; the scene's page
## offers the trip back to camp and, after the siege is won, the siege again (a replay).
var attuned_menu := Callable()
var _glow: StandardMaterial3D
## Text for the record plate on the stone (the dungeon's best time and rank); empty hides it.
var plaque: Callable = Callable()
var _plate: Label3D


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
	_plate = Label3D.new()
	_plate.font_size = 28
	_plate.pixel_size = 0.006
	_plate.modulate = Color(0.75, 0.92, 1.0)
	_plate.outline_size = 6
	_plate.position = Vector3(0, 0.95, 0.32)
	add_child(_plate)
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
	if _plate:
		_plate.text = String(plaque.call()) if plaque.is_valid() else ""
		_plate.visible = _plate.text != ""


func prompt() -> String:
	if not is_attuned.call() and prompt_override.is_valid():
		var words := String(prompt_override.call())
		if words != "":
			return words
	return "attune the waystone" if not is_attuned.call() else "travel back to camp"


func interact(p: PlayerController) -> void:
	if not is_attuned.call():
		if before_attune.is_valid() and not before_attune.call(p):
			return
		p.progress.quests_done[stone_id] = true
		refresh()
		p.popup_text("Attuned", Color(0.5, 0.85, 1.0))
		attuned.emit(self, p)
	elif attuned_menu.is_valid():
		attuned_menu.call(p)
	else:
		travel.emit(self, p)
	used.emit(p)


func map_icon() -> String:
	return "waystone"
