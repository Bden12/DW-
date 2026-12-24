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
## Step 532: a hidden anchor's faint ghost (a ring and a core that catch the light now and then), so there is something to aim the
## Sunlens at. It is no anchor yet: the hook's mark never takes it.
var _glint: MeshInstance3D
var _glint_mat: StandardMaterial3D
const GLINT_LOW := 0.14
const GLINT_HIGH := 0.5
const THREAD_STEP := 1.4      # m between the beads of a thread
var _thread: Array[MeshInstance3D] = []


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
	if hidden_until_lens:
		_build_glint(tm)


func _build_glint(ring: TorusMesh) -> void:
	_glint_mat = StandardMaterial3D.new()
	_glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glint_mat.albedo_color = Color(0.75, 0.92, 1.0, GLINT_LOW)
	_glint = MeshInstance3D.new()
	_glint.name = "Glint"
	_glint.mesh = ring
	_glint.material_override = _glint_mat
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.24
	core.mesh = s
	core.material_override = _glint_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.add_child(core)
	add_child(_glint)


## A thread of star-dust from `from` (in this anchor's parent's space) to a hidden anchor, light running along it toward the star.
## For a crossing the way on depends on: the star hangs past the top of the screen when you stand at the brink, so its ghost alone
## is never seen. The field's hidden anchors are secrets and have none.
func thread(from: Vector3) -> void:
	var way := from - position
	var n := int(way.length() / THREAD_STEP)
	var bead := SphereMesh.new()
	bead.radius = 0.09
	bead.height = 0.18
	bead.radial_segments = 8
	bead.rings = 4
	for i in range(1, n):
		var m := MeshInstance3D.new()
		m.mesh = bead
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.75, 0.92, 1.0, GLINT_LOW)
		m.material_override = mat
		m.position = way * (1.0 - float(i) / n)   # the first bead is nearest `from`
		add_child(m)
		_thread.append(m)


## How plainly the ghost shows: a low glow that catches the light every few seconds, and steadies as the beam rests on it.
func glint_alpha() -> float:
	var twinkle := pow(maxf(sin(_t * 1.8), 0.0), 3.0)
	return lerpf(lerpf(GLINT_LOW, GLINT_HIGH, twinkle), 0.9, sun_progress())


func _process(delta: float) -> void:
	_t += delta
	if _glint != null:
		if active or not hidden_until_lens:
			_glint.queue_free()
			_glint = null
			for m in _thread:
				m.queue_free()
			_thread.clear()
		else:
			_glint_mat.albedo_color.a = glint_alpha()
			_glint.rotation = Vector3(_t * 0.5, _t * 0.8, 0.0)
			for i in _thread.size():
				var run := pow(maxf(sin(_t * 2.6 - i * 0.7), 0.0), 3.0)
				(_thread[i].material_override as StandardMaterial3D).albedo_color.a = lerpf(0.25, 0.85, run)
				_thread[i].scale = Vector3.ONE * (1.0 + 0.6 * run)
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
