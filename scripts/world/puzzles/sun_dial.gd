class_name SunDial
extends Node3D
## A sun-dial (step 303, plan row R4-03; GDD 14 Puzzles): a switch. The Sunlens' beam on it for Tuning.LENS_DIAL_TIME s
## lights it; lit = on, and it stays lit (a solved dial is saved with `save_id` like the other puzzles).
## Step 355 (playtest 4, S1): it looks like a sundial (a round white-stone plate on a pedestal, twelve hour marks, a tall
## angled gnomon) and shows its progress: while the beam rests on it the gnomon's shadow line turns from its rest mark to
## the target mark (the inlaid diamond). Reaching it locks the dial: a blue-white glow, the target mark lit, a chime.
## Unsolved it stays plain stone (never red: it never hurts).
## Step 646: a mirror puzzle's dial takes only light off its mirrors (`min_bounces`); straight light glances off it.
signal lit_changed(dial: SunDial)

const HOURS := 12
## Where the shadow rests and where it must reach (radians about +Y, 0 = the dial's -Z, clockwise seen from above).
const REST_ANGLE := deg_to_rad(-120.0)
const TARGET_ANGLE := deg_to_rad(120.0)
const STONE := Color(0.86, 0.85, 0.8)
const STONE_DARK := Color(0.66, 0.66, 0.64)
const MARK := Color(0.36, 0.38, 0.44)
const LOCK_GLOW := Color(0.72, 0.86, 1.0)   # blue-white: safe/solved (art README colour language)

var sun_radius := 0.55
## Mirrors the Sunlens' light must come off before it counts (0 = any light).
var min_bounces := 0
var glance_seen: Dictionary = {}
## The plate's radius; the whole dial is built to it (the lens room's bigger dial sets it before entering the tree).
var plate_radius := 0.75
var is_lit := false
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var _t := 0.0
var _plate_mat: StandardMaterial3D
var _target_mat: StandardMaterial3D
var _shadow: Node3D
var _glow: OmniLight3D
var _plate_y := 0.0


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	add_to_group("sun_dials")
	_build()
	apply_solved()
	_paint()


func _build() -> void:
	var r := plate_radius
	var s := r / 0.75
	_cyl(Vector3(0, 0.09 * s, 0), r * 0.95, r * 1.05, 0.18 * s, _mat(STONE_DARK))            # foot
	_cyl(Vector3(0, 0.5 * s, 0), r * 0.32, r * 0.42, 0.64 * s, _mat(STONE))                 # shaft
	_cyl(Vector3(0, 0.86 * s, 0), r * 0.7, r * 0.4, 0.1 * s, _mat(STONE))                   # capital
	_plate_y = 0.95 * s
	_plate_mat = _mat(STONE)
	_cyl(Vector3(0, _plate_y - 0.04 * s, 0), r, r, 0.08 * s, _plate_mat)                     # the dial plate
	var top := _plate_y + 0.002
	for i in HOURS:
		var a := TAU * float(i) / HOURS
		var long := i % 3 == 0
		var m := _box(Vector3(0.035 * s, 0.01, (0.2 if long else 0.12) * r), _mat(MARK))
		m.position = _on_plate(a, r * (0.8 if long else 0.84), top)
		m.rotation.y = -a
	# The target: an inlaid diamond past the rim marks, where the shadow must come to rest.
	_target_mat = _mat(Color(0.55, 0.6, 0.7))
	var d := _box(Vector3(0.13 * r, 0.014, 0.13 * r), _target_mat)
	d.position = _on_plate(TARGET_ANGLE, r * 0.58, top + 0.002)
	d.rotation.y = -TARGET_ANGLE + PI * 0.25
	# The gnomon: a tall right-angled fin, its slope rising from the plate's south edge to over the centre.
	var g := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.left_to_right = 1.0
	pm.size = Vector3(0.62 * r, 0.6 * r, 0.05 * s)
	g.mesh = pm
	g.material_override = _mat(STONE_DARK)
	g.position = Vector3(0, _plate_y + 0.3 * r, 0.31 * r)
	g.rotation.y = PI * 0.5
	add_child(g)
	# The shadow line: a dark strip from the centre out, turned by progress.
	_shadow = Node3D.new()
	_shadow.position = Vector3(0, top + 0.004, 0)
	add_child(_shadow)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.06, 0.07, 0.1)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var line := _box(Vector3(0.05 * r, 0.004, 0.74 * r), sm)
	line.position = Vector3(0, 0, -0.37 * r)
	remove_child(line)
	_shadow.add_child(line)
	_glow = OmniLight3D.new()
	_glow.light_color = LOCK_GLOW
	_glow.omni_range = 3.5 * r / 0.75
	_glow.light_energy = 0.0
	_glow.shadow_enabled = false
	_glow.position = Vector3(0, _plate_y + 0.5, 0)
	add_child(_glow)


func _on_plate(a: float, rad: float, y: float) -> Vector3:
	return Vector3(sin(a) * rad, y, -cos(a) * rad)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _cyl(at: Vector3, top: float, bottom: float, h: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 32
	mi.mesh = c
	mi.material_override = m
	mi.position = at
	add_child(mi)
	return mi


func _box(size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	return mi


## 0..1: how far the shadow has turned toward the target mark.
func progress() -> float:
	return 1.0 if is_lit else clampf(_t / Tuning.LENS_DIAL_TIME, 0.0, 1.0)


func sun_progress() -> float:
	return -1.0 if is_lit else progress()


func sun_glance(at: Vector3, bounces: int) -> void:
	if not is_lit:
		SunLens.glance_fx(self, at, bounces, glance_seen)


func sun_hit(delta: float) -> void:
	if is_lit:
		return
	_t += delta
	_turn_shadow()
	if _t >= Tuning.LENS_DIAL_TIME:
		light()


func light() -> void:
	if is_lit:
		return
	is_lit = true
	PuzzleSave.mark(store, save_key)
	_paint()
	Sfx.play("moon_chime", global_position if is_inside_tree() else Vector3.ZERO, 0.0, 1.5, true)   # the lock's chime
	if is_inside_tree():   # a short flare, settling to the steady lock glow
		_glow.light_energy = 4.0
		create_tween().tween_property(_glow, "light_energy", 1.2, 0.9)
	lit_changed.emit(self)


func apply_solved() -> void:
	if not is_lit and PuzzleSave.is_solved(store, save_key):
		is_lit = true
		_paint()


func _turn_shadow() -> void:
	if _shadow:
		_shadow.rotation.y = -lerpf(REST_ANGLE, TARGET_ANGLE, progress())


func _paint() -> void:
	_turn_shadow()
	if _plate_mat == null:
		return
	_plate_mat.emission_enabled = is_lit
	_plate_mat.emission = LOCK_GLOW
	_plate_mat.emission_energy_multiplier = 0.15
	_target_mat.emission_enabled = is_lit
	_target_mat.emission = LOCK_GLOW
	_target_mat.emission_energy_multiplier = 3.0
	_target_mat.albedo_color = Color(0.9, 0.96, 1.0) if is_lit else Color(0.55, 0.6, 0.7)
	if _glow and not is_lit:
		_glow.light_energy = 0.0
	elif _glow and _glow.light_energy < 1.2:
		_glow.light_energy = 1.2
