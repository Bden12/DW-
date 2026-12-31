class_name OrreryShield
extends Node3D
## The Zenith Sovereign's last shield (step 342, plan row R4-23; GDD 18): a gold shell round its crown in phase 3. Blows only
## spark on it; it is a Sunlens target (SunLens.TARGETS) that counts only light which bounced off a mirror first
## (`min_bounces`), so it opens with reflected sunlight: the Sun isle's mirror is there for it (OrreryCitadel.SUN_MIRROR).
## Step 646 (playtest 6): straight light glances off it and says why; while it is up the mirror glows, chevrons run from it
## to the crown, and a ring marks where to stand. All shapes and words, never colour alone.

const HEIGHT := 8.6   # round her crown at ZenithSovereign.MODEL_SCALE (step 638)
const SHELL := 2.4
const GOLD := Color(1.0, 0.9, 0.55)
const EDGE := Color(0.16, 0.1, 0.03)
const STAND := 3.0        # the marked spot stands this far back from the mirror along the beam
const ISLE_REACH := 4.2   # it is shown only while it lies on the Sun isle
const STEP := 1.8         # between chevrons

var boss: ZenithSovereign
var sun_radius := SHELL
var min_bounces := 1
var glance_seen: Dictionary = {}
var _mat: StandardMaterial3D
var _lit := 0.0
var mirror: SunMirror            # the Sun isle's, once it is up
var guide: Node3D
var chevrons: Array[Node3D] = []
var stand_mark: Node3D
var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _call: Label3D
var _clock := 0.0


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = SHELL
	sm.height = SHELL * 2.0
	mi.mesh = sm
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.82, 0.4, 0.28)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.75, 0.3)
	_mat.emission_energy_multiplier = 0.8
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, HEIGHT, 0) / maxf(get_parent().scale.x if get_parent() is Node3D else 1.0, 0.01)
	add_child(mi)


func sun_progress() -> float:
	return clampf(boss.shield_sun / Tuning.ZS_SHIELD_SUN, 0.0, 1.0) if is_instance_valid(boss) else -1.0


func sun_glance(at: Vector3, bounces: int) -> void:
	SunLens.glance_fx(self, at, bounces, glance_seen)


## Reflected sunlight rests on it (SunLens.apply).
func sun_hit(delta: float) -> void:
	_lit = 0.3
	if boss != null and is_instance_valid(boss):
		boss.shield_lit(delta)


func _process(delta: float) -> void:
	_lit = maxf(_lit - delta, 0.0)
	_guide(delta)
	if _mat != null:
		_mat.emission_energy_multiplier = 0.8 + _lit * 10.0


## The Sun isle's mirror: the nearest one to the crown (the puzzle rooms' mirrors are far off).
func _find_mirror() -> SunMirror:
	var best: SunMirror = null
	var near := 30.0
	for m in get_tree().get_nodes_in_group(SunLens.MIRRORS):
		var far: float = (m as Node3D).global_position.distance_to(global_position)
		if m is SunMirror and far < near:
			best = m
			near = far
	return best


## Lays the guide: chevrons from the mirror toward the crown and, on the isle, the ring to stand on to light it.
func _guide(delta: float) -> void:
	if not is_inside_tree():
		return
	if not is_instance_valid(mirror):
		mirror = _find_mirror()
		if mirror == null:
			return
		_build_guide()
	_clock += delta
	var at := Vector3(mirror.global_position.x, 0.0, mirror.global_position.z)
	var to := Vector3(global_position.x - at.x, 0.0, global_position.z - at.z)
	var far := to.length()
	var dir := to / maxf(far, 0.01)
	var n := mirror.normal()
	var reaches := dir.dot(n) > 0.1   # the mirror's face can send light that way
	var slide := fmod(_clock * 1.6, STEP)
	for i in chevrons.size():
		var d := 0.9 + STEP * i + slide
		var c := chevrons[i] as Node3D
		c.visible = reaches and d < far - SHELL
		if c.visible:
			c.global_position = at + dir * d + Vector3(0, 0.08, 0)
			c.look_at(c.global_position + dir, Vector3.UP)
	var back := -SunLens.reflect(dir, n)
	var spot := at + back * STAND
	var home := at + Vector3(0, 0, OrreryCitadel.ISLES[1][0].y - OrreryCitadel.SUN_MIRROR.y)   # the Sun isle's middle
	stand_mark.visible = reaches and spot.distance_to(home) <= ISLE_REACH
	stand_mark.global_position = spot + Vector3(0, 0.08, 0)
	stand_mark.look_at(stand_mark.global_position - back, Vector3.UP)
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	_halo.global_position = at + Vector3(0, 0.1, 0)
	_halo.scale = Vector3.ONE * (1.0 + 0.12 * pulse)
	_lamp.global_position = at + Vector3(0, 1.2, 0) + n * 0.5
	_lamp.light_energy = 1.5 + 2.0 * pulse
	_call.global_position = at + Vector3(0, 2.9, 0)


func _build_guide() -> void:
	if guide != null:
		return
	guide = Node3D.new()
	guide.top_level = true   # world space, though it hangs from the shield (and goes with it)
	add_child(guide)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GOLD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 10:
		chevrons.append(_chevron(guide, mat, 2.0))
	stand_mark = Node3D.new()
	guide.add_child(stand_mark)
	stand_mark.add_child(_ring(1.0, mat))
	_chevron(stand_mark, mat, 1.4)   # it points at the mirror
	_halo = _ring(1.9, mat)
	guide.add_child(_halo)
	_lamp = OmniLight3D.new()
	_lamp.light_color = GOLD
	_lamp.omni_range = 4.0
	_lamp.shadow_enabled = false
	guide.add_child(_lamp)
	_call = Interactable.label(guide, "Bounce your light off this mirror", GOLD, 0.0, 72)
	_call.visibility_range_end = 0.0   # the fight's camera stands far back
	_call.no_depth_test = true
	_call.pixel_size = 0.014


## A flat arrowhead of two bars, its point toward the node's -Z, over a dark edge so it reads on pale stone and on the sky.
func _chevron(parent: Node3D, mat: Material, size: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var edge := StandardMaterial3D.new()
	edge.albedo_color = EDGE
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for s in [-1.0, 1.0]:
		for dark in [true, false]:
			var b := BoxMesh.new()
			b.size = Vector3(0.22 if dark else 0.12, 0.03, 0.65 if dark else 0.55) * size
			var mi := MeshInstance3D.new()
			mi.mesh = b
			mi.material_override = edge if dark else mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(s * 0.18 * size, -0.02 if dark else 0.01, 0)
			mi.rotation.y = s * deg_to_rad(42.0)
			n.add_child(mi)
	return n


func _ring(radius: float, mat: Material) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = radius - 0.1
	t.outer_radius = radius
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = mat
	mi.scale.y = 0.3
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
