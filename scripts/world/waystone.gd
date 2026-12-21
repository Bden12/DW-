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
## Step 199: while the siege runs, the stone (its Wardheart) calls the next wave early. `early_prompt`
## names it ("" when not possible) and `early_call` does it (true when it did), attuned or not.
var early_prompt := Callable()
var early_call := Callable()
## Once attuned: if valid, called with the player instead of travelling at once; the scene's page
## offers the trip back to camp and, after the siege is won, the siege again (a replay).
var attuned_menu := Callable()
## What the prompt says once attuned, when it is not the trip back to camp (a dungeon's stone, step 333); "" keeps the usual words.
var attuned_prompt := ""
var _glow: StandardMaterial3D
## Text for the record plate on the stone (the dungeon's best time and rank); empty hides it.
var plaque: Callable = Callable()
var _plate: Label3D
var _light: OmniLight3D
var _ring: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	talk_range = 3.0
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color(0.4, 0.75, 1.0)
	_glow.emission_enabled = true
	_glow.emission = Color(0.3, 0.65, 1.0)
	if FieldKit.has(&"waystone"):
		_build_stone()
	else:
		_build_plain()
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.75, 1.0)
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position.y = 3.2
	add_child(light)
	_light = light
	_ring = _attune_ring()
	add_child(_ring)
	Interactable.label(self, display_name, Color(0.6, 0.85, 1.0), 5.4)
	_plate = Label3D.new()
	_plate.font_size = 28
	_plate.pixel_size = 0.006
	_plate.modulate = Color(0.75, 0.92, 1.0)
	_plate.outline_size = 6
	_plate.position = Vector3(0, 0.5, 1.2 if FieldKit.has(&"waystone") else 0.32)
	add_child(_plate)
	refresh()


## The step-77 monolith (tools/blender/build_field_props.py waystone): the glow surface is this
## stone's own material, so it can wake (brighter, pulsing) when attuned and during the siege.
func _build_stone() -> void:
	var mi := MeshInstance3D.new()
	var m := FieldKit.mesh(&"waystone", SaltmereFlats.THEME)
	mi.mesh = m
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "glow" or (m.surface_get_material(i) != null and m.surface_get_material(i).resource_name == "glow"):
			mi.set_surface_override_material(i, _glow)
	add_child(mi)
	# Colliders match what you see: the stepped base and the standing stone (no invisible walls).
	_solid(Vector3(0, 0.28, 0), CylinderShape3D.new(), 1.25, 0.56)
	_solid(Vector3(0, 2.4, 0.2), CylinderShape3D.new(), 0.62, 4.0)


func _solid(at: Vector3, shape: CylinderShape3D, r: float, h: float) -> void:
	shape.radius = r
	shape.height = h
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.position = at
	body.add_child(cs)
	add_child(body)


func _build_plain() -> void:
	var base := EnvMaterials.flat(Color(0.36, 0.37, 0.4))
	LevelGeometry.box(self, Vector3(0, 0.2, 0), Vector3(2.6, 0.4, 2.6), Color(0.36, 0.37, 0.4), base)
	LevelGeometry.box(self, Vector3(0, 1.6, 0), Vector3(0.9, 2.8, 0.6), Color(0.4, 0.41, 0.45), base)


## A thin blue ring on the ground at the interaction range: blue = safe and friendly.
func _attune_ring() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = talk_range - 0.04
	t.outer_radius = talk_range
	t.rings = 48
	t.ring_segments = 3
	m.mesh = t
	m.scale = Vector3(1, 0.05, 1)
	m.position.y = 0.04
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.25, 0.55, 1.0, 0.7)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = rm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _process(delta: float) -> void:
	_t += delta
	var on: bool = is_attuned.call()
	var siege := not on and prompt_override.is_valid() and String(prompt_override.call()) != ""
	var base := 1.6 if on else (1.0 if siege else 0.25)
	var speed := 5.0 if siege else 1.6
	var pulse := 1.0 + (0.3 if on or siege else 0.1) * sin(_t * speed)
	_glow.emission_energy_multiplier = base * pulse
	if _light:
		_light.light_energy = (1.4 if on else 0.5 if not siege else 1.1) * pulse
	if _ring:
		_ring.visible = on or siege


## Glows bright once attuned, dim before.
func refresh() -> void:
	if _glow:
		_glow.emission_energy_multiplier = 1.6 if is_attuned.call() else 0.25
	if _plate:
		_plate.text = String(plaque.call()) if plaque.is_valid() else ""
		_plate.visible = _plate.text != ""


func prompt() -> String:
	if early_prompt.is_valid():
		var early := String(early_prompt.call())
		if early != "":
			return early
	if not is_attuned.call() and prompt_override.is_valid():
		var words := String(prompt_override.call())
		if words != "":
			return words
	return "attune the waystone" if not is_attuned.call() else (attuned_prompt if attuned_prompt != "" else "travel back to camp")


func interact(p: PlayerController) -> void:
	if early_call.is_valid() and early_call.call():
		used.emit(p)
		return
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
