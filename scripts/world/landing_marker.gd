class_name LandingMarker
extends MeshInstance3D
## The airborne landing marker (step 124; GDD 09 Jump courses, GDD 16): while you are in the air,
## a soft ring on the ground straight below you, because the low sun throws the real shadow off to
## one side. Its shape says whether that ground is safe, colour only backs it up: a closed ring
## (SignalPalette "safe") over solid ground, a broken ring with a cross ("danger") over a jump
## course's pool or over nothing at all. Straight down, not a predicted arc: air control changes
## where you land, and a drop shadow is the honest cue. Fades in as the ground gets near.

const MIN_HEIGHT := 0.4
const RANGE := 30.0
const RADIUS := 0.6

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.45, 0.9, 1.0, 1.0);
uniform float unsafe = 0.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.80, 0.86, r) * (1.0 - smoothstep(0.94, 1.0, r));
	float soft = (1.0 - smoothstep(0.0, 0.86, r)) * 0.22;
	float a = ring + soft * (1.0 - unsafe);
	if (unsafe > 0.5) {
		// Broken ring: eight dashes, and a cross in the middle.
		float ang = atan(p.y, p.x);
		ring *= step(0.0, sin(ang * 8.0));
		float d1 = abs(p.x - p.y) * 0.7071;
		float d2 = abs(p.x + p.y) * 0.7071;
		float cross = (1.0 - smoothstep(0.06, 0.1, min(d1, d2))) * (1.0 - smoothstep(0.5, 0.56, r));
		a = max(ring, cross);
	}
	ALBEDO = color.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * alpha;
}
"""

static var _shader: Shader

var player: PlayerController
var safe := true
var height := 0.0
var force_air := false    # the gallery poses the player in the air without physics


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	mesh = q
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	material_override = mat
	visible = false


## Called by the player every physics step: finds the ground below and shows or hides the ring.
func track() -> void:
	if player == null or not is_inside_tree():
		return
	if (player.is_on_floor() and not force_air) or player.is_dead():
		visible = false
		return
	var from := player.global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * RANGE, player.collision_mask, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider.has_meta(UnseenBridge.HIDDEN):   # step 445: glass nobody can see looks like the drop beside it
		hit = {}
	var ground := from + Vector3.DOWN * 3.0
	if not hit.is_empty():
		ground = hit.position
	height = from.y - 0.2 - ground.y
	var pool := JumpCourse.fall_course_at(get_tree(), ground)
	safe = not hit.is_empty() and pool == null
	if pool:
		ground.y = maxf(ground.y, pool.surface_y())   # on the water, not the bed under it
	visible = height > MIN_HEIGHT
	global_position = ground + Vector3.UP * 0.04
	var mat := material_override as ShaderMaterial
	mat.set_shader_parameter("color", SignalPalette.get_color("safe" if safe else "danger"))
	mat.set_shader_parameter("unsafe", 0.0 if safe else 1.0)
	mat.set_shader_parameter("alpha", clampf(1.0 - height / 8.0, 0.4, 0.9))
