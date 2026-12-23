class_name Knell
extends RefCounted
## The Knell (step 427, PLAN-knellborn): what every Knellborn does as its phase turns. It plants itself, a bell of sound closes round it, and
## it tolls three times. Each toll sends low rings over the floor (jump them). All damage goes into the shell, which takes more for each
## different status on the boss. Broken before the last toll: `cracked` (the boss topples). Not broken: `rang`, and every player loses a fixed
## share of max HP that no guard stops, known from the first toll on, so you can heal above it. The boss owns one and ticks it.

signal cracked
signal rang
## Toll `k` (1..3) sounds; the last one is the blow.
signal tolled(k: int)

const CODE := "
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform vec4 tone : source_color = vec4(1.0, 0.78, 0.4, 1.0);
uniform float worn = 0.0;
uniform float beat = 0.0;
uniform float shown = 1.0;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float cracks(vec2 p) {
	vec2 c = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = h2(vec2(mod(c.x + g.x, 14.0), c.y + g.y));
		float d = length(g + o - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float bands = smoothstep(0.93, 1.0, sin((UV.y * 9.0 - TIME * 0.6) * 6.28318) * 0.5 + 0.5);
	float line = 1.0 - smoothstep(0.02, 0.09, cracks(vec2(UV.x * 14.0, UV.y * 7.0)));
	float open = line * smoothstep(1.0 - worn, 1.0 - worn + 0.25, h2(floor(vec2(UV.x * 5.0, UV.y * 4.0))).x + 0.15 * worn);
	ALBEDO = mix(tone.rgb, vec3(1.0, 0.97, 0.88), clamp(open + beat * 0.6, 0.0, 1.0));
	ALPHA = shown * clamp(0.06 + rim * 0.55 + bands * 0.12 + open * 0.95 + beat * 0.35, 0.0, 0.95);
}
"
static var _shader: Shader

var boss: Enemy
var share := 0.45
var shell := 1.0
var shell_max := 1.0
var tolls := 0
var over := false
var broken := false
var _t := 0.0
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _ping := 0.0


func _init(p_boss: Enemy, phase: int, thin: bool) -> void:
	boss = p_boss
	share = Tuning.KB_KNELL_SHARE[clampi(phase, 0, Tuning.KB_KNELL_SHARE.size() - 1)]
	shell_max = boss.max_hp * Tuning.KB_KNELL_SHELL * (Tuning.KB_KNELL_THIN if thin else 1.0)
	shell = shell_max


static func toll_at(k: int) -> float:
	return Tuning.KB_KNELL_RAISE + Tuning.KB_KNELL_GAP * (k - 1)


static func length() -> float:
	return toll_at(Tuning.KB_KNELL_TOLLS)


## Seconds to the last toll.
func left() -> float:
	return maxf(length() - _t, 0.0)


## Different statuses on `who` that count (never its own buffs).
static func status_count(who: Combatant) -> int:
	var n := 0
	for k in who.statuses.active:
		if not StatusEffects.is_buff(k) and who.statuses.stacks(k) > 0:
			n += 1
	return n


static func status_mult(n: int) -> float:
	return 1.0 + Tuning.KB_KNELL_STATUS * mini(n, Tuning.KB_KNELL_STATUS_MAX)


func begin() -> void:
	if not boss.is_inside_tree():
		return
	_mesh = MeshInstance3D.new()
	_mesh.name = "KnellShell"
	_mesh.mesh = bell_mesh()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mesh.material_override = _mat
	boss.drawn().add_child(_mesh)
	var size := maxf(boss.hit_radius() * 1.55, 2.0)
	_mesh.scale = Vector3(size, 0.05, size)
	_mesh.create_tween().tween_property(_mesh, "scale", Vector3(size, size * 1.05, size), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("bell_raise", boss.global_position + Vector3(0, 2, 0), 3.0)


func tick(delta: float) -> void:
	if over:
		return
	_t += delta
	_ping = maxf(_ping - delta * 2.2, 0.0)
	if _mat != null:
		_mat.set_shader_parameter(&"beat", _ping)
		_mat.set_shader_parameter(&"worn", worn())
	while tolls < Tuning.KB_KNELL_TOLLS and _t >= toll_at(tolls + 1):
		tolls += 1
		_ping = 1.0
		tolled.emit(tolls)
		if over:
			return
		_toll_look()
	if tolls >= Tuning.KB_KNELL_TOLLS:
		_ring_out()


## How much of the shell is gone, 0..1.
func worn() -> float:
	return clampf(1.0 - shell / maxf(shell_max, 0.001), 0.0, 1.0)


## A blow (after everything that changes a blow on the boss) goes into the shell. Returns what it took off.
func strike(damage: float) -> float:
	if over:
		return 0.0
	var d := damage * status_mult(status_count(boss))
	shell -= d
	if shell <= 0.0:
		broken = true
		end()
		if boss.is_inside_tree():
			var at := boss.global_position
			for i in 7:
				ImpactFx.burst(boss.get_parent(), at + Vector3(0, 0.8 + 0.5 * i, 0), Vector3(sin(i * 2.4), 0.4, cos(i * 2.4)), Color(1.0, 0.85, 0.5), 10)
			WaveRing.pulse(boss.get_parent(), at, 1.0, 12.0, 0.6, Color(1.0, 0.85, 0.5), 0.8)
			Sfx.play("bell_crack", at + Vector3(0, 2, 0), 5.0)
			boss.get_tree().call_group("camera_rig", "add_trauma", 0.5)
			boss.popup_text("The bell cracks!", Color(1.0, 0.9, 0.55))
		cracked.emit()
	return d


func _toll_look() -> void:
	if not boss.is_inside_tree():
		return
	var last := tolls >= Tuning.KB_KNELL_TOLLS
	Sfx.play("bell_toll", boss.global_position + Vector3(0, 2, 0), 6.0 if last else 3.0, 0.72 if last else 0.86 + 0.07 * tolls)
	boss.get_tree().call_group("camera_rig", "add_trauma", 0.6 if last else 0.25)
	if last:
		return
	for p in boss.call("move_players"):
		if p.hp <= p.max_hp * share:
			p.popup_text("Heal above %d%%!" % roundi(share * 100.0), Color(1.0, 0.5, 0.4))


## The last toll: a fixed share, whatever the guard, armour or mode.
func _ring_out() -> void:
	end()
	if boss.is_inside_tree():
		WaveRing.pulse(boss.get_parent(), boss.global_position, 1.0, 20.0, 0.7, GroundFx.DANGER, 1.4)
	for p in boss.call("move_players"):
		p.receive({"damage": blow_on(p), "crit": false, "blocked": false, "dot": true, "hazard": true, "knell": true}, boss)
	rang.emit()


func blow_on(p: Combatant) -> int:
	return maxi(1, roundi(p.max_hp * share))


## Over, or called off: the shell goes.
func end() -> void:
	over = true
	if _mesh != null and is_instance_valid(_mesh):
		_mesh.queue_free()
	_mesh = null
	_mat = null


## What the boss bar says while it tolls.
func text() -> String:
	var n := mini(status_count(boss), Tuning.KB_KNELL_STATUS_MAX)
	return "BREAK THE BELL  %d%%%s   ·   OR STAY ABOVE %d%% HP  (%d)" % [ceili((1.0 - worn()) * 100.0),
		"  (+%d%%)" % roundi((status_mult(n) - 1.0) * 100.0) if n > 0 else "", roundi(share * 100.0), ceili(left())]


## A bell's outline spun round: crown, shoulder, waist, flared lip. Unit size (lip radius 1, 1.5 tall), standing on the floor.
static func bell_mesh() -> ArrayMesh:
	var prof := [Vector2(1.0, 0.0), Vector2(0.97, 0.1), Vector2(0.86, 0.3), Vector2(0.76, 0.6), Vector2(0.7, 0.9), Vector2(0.62, 1.15),
		Vector2(0.46, 1.34), Vector2(0.24, 1.45), Vector2(0.02, 1.5)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 36
	for i in prof.size():
		for j in SEGS + 1:
			var a := TAU * j / SEGS
			st.set_uv(Vector2(float(j) / SEGS, float(i) / (prof.size() - 1)))
			st.add_vertex(Vector3(cos(a) * prof[i].x, prof[i].y, sin(a) * prof[i].x))
	for i in prof.size() - 1:
		for j in SEGS:
			var p := i * (SEGS + 1) + j
			for k in [p, p + SEGS + 1, p + 1, p + 1, p + SEGS + 1, p + SEGS + 2]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()
