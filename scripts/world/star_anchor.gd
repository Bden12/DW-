class_name StarAnchor
extends Node3D
## A fixed point the Starhook can grab (step 299, plan row R4-02; GDD 03 "Tools"): a blue-white glyph, blue
## because it is safe and friendly (art README). Anchors exist only where a region places them; normal fight
## rooms have none. `active` false hides it and makes it ungrabbable (the Sunlens, R4-03, reveals hidden ones).
## The node's position is the glyph's centre; the hook leaves you Tuning.HOOK_HANG_DROP m below it.

const GROUP := &"star_anchor"

var active := true:
	set(v):
		if v and not active and is_inside_tree():
			_pop = 1.0   # it kindles instead of blinking on
		active = v
		if _mesh:
			_mesh.visible = v
## A hidden anchor (step 303): inactive and invisible until the Sunlens' beam rests on it for Tuning.LENS_REVEAL_TIME s.
var hidden_until_lens := false
var sun_radius := 0.5
var _lit := 0.0
var _mesh: MeshInstance3D
var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D
var _t := 0.0
var _pop := 0.0       # step 386: 1 as it kindles, eased away
var _grab := 0.0      # 1 as the hook takes it, eased away


func _ready() -> void:
	add_to_group(GROUP)
	if hidden_until_lens:
		active = false
		add_to_group(SunLens.TARGETS)
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.56
	_mesh.mesh = s
	var m := StandardMaterial3D.new()
	var c := Color(0.75, 0.92, 1.0)
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	_mesh.material_override = m
	_mesh.visible = active
	add_child(_mesh)
	# Two slim rings crossed round the core: a thing to hook, not a bead of light (a crater's star is a plain ball).
	_halo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.48
	tm.rings = 28
	tm.ring_segments = 6
	_halo.mesh = tm
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.albedo_color = Color(0.6, 0.86, 1.0)
	_halo.material_override = _halo_mat
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.add_child(_halo)
	var second := _halo.duplicate() as MeshInstance3D
	second.rotation.x = PI * 0.5
	second.scale = Vector3.ONE * 0.86
	_halo.add_child(second)


func _process(delta: float) -> void:
	_t += delta
	if _mesh == null or not active:
		return
	_pop = maxf(_pop - delta * 3.0, 0.0)
	_grab = maxf(_grab - delta * 4.0, 0.0)
	var glow_k := 1.0 - _pop * _pop
	_mesh.scale = Vector3.ONE * maxf((1.0 + 0.08 * sin(_t * 3.0) + 0.55 * _grab) * glow_k, 0.01)   # a slow pulse; the glyph never blinks red
	if _halo:
		_halo.rotation = Vector3(_t * 0.7, _t * 1.1, 0.0)


## Rises into being (the Sovereign's isles) instead of appearing.
func kindle() -> void:
	_pop = 1.0


## The hook has taken this anchor (a flash of its rings).
func grabbed() -> void:
	_grab = 1.0


## Where the player's feet go while hanging from this anchor.
func hang_point() -> Vector3:
	return global_position - Vector3(0, Tuning.HOOK_HANG_DROP, 0)


func sun_progress() -> float:
	return clampf(_lit / Tuning.LENS_REVEAL_TIME, 0.0, 1.0) if hidden_until_lens else -1.0


## The Sunlens' beam rests on this anchor for `delta` s: a hidden one shows itself for good.
func sun_hit(delta: float) -> void:
	if not hidden_until_lens or active:
		return
	_lit += delta
	if _lit >= Tuning.LENS_REVEAL_TIME:
		hidden_until_lens = false
		remove_from_group(SunLens.TARGETS)
		active = true
