class_name GloamfenGlimpse
extends CanvasLayer
## Step 550 (GDD 21): the way home from your first Spire clear shows where the road goes next. The screen goes dark, you see the
## dead tree over the mere and hear what sleeps under it, the name GLOAMFEN lands, and the picture fades to camp, where the Realm Portal
## glows the same green. The world stands still behind it, so the clear's banner and messages wait for you.
## The set is a small world of its own (not GloamfenField: that takes seconds to build). Two presses skip it.
## Real play only, and never in a Challenge Run: TestArena._shows_glimpse decides.

signal finished

const DARKEN := 0.45      # the game sinks to black
const FADE_IN := 0.9
const NAME_AT := 3.5
const LENGTH := 7.4       # closing fade included
const FADE_OUT := 0.9
const WARM_FRAMES := 3    # drawn behind the black first, so nothing hitches when it appears
const SKIP_WINDOW := 3.0
const WIDE := 2.39
const TREE_AT := Vector3(2.5, 0.0, -74.0)
const EYES_AT := Vector3(-8.2, 0.0, -29.0)
## [time, loudness in dB, pitch]: one far off, then the one that shakes the houses (the Matriarch's own voice, deeper).
const CROAKS := [[1.1, -11.0, 0.5], [2.7, 3.0, 0.38]]
const GREEN := Color(0.5, 0.86, 0.34)
## The region's own haze (GloamfenField.LOOK) at dusk, thick enough that the tree is a shape and nothing more.
const HAZE := Color(0.2, 0.255, 0.225)
const LAMP := Color(1.0, 0.66, 0.3)
## The sky behind the tree: haze that pales toward a low moon you never see, so the tree stands dark against it.
const SKY := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec3 haze : source_color;
uniform vec3 pale : source_color;
void fragment() {
	vec2 q = (UV - vec2(0.5, 0.56)) * vec2(2.6, 3.4);
	float glow = exp(-dot(q, q) * 2.2);
	float low = smoothstep(0.35, 0.72, UV.y);
	ALBEDO = mix(haze * (0.55 + 0.45 * low), pale, clamp(glow * 0.9, 0.0, 1.0));
}
"""

var t := 0.0

var _at_black: Callable
var _view: SubViewport
var _picture: TextureRect
var _back: ColorRect
var _glass: Control
var _voice: AudioStreamPlayer
var _camera: Camera3D
var _lamp: OmniLight3D
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []
var _dark := 0.0
var _warm := -1
var _next := 0
var _asked := -1.0
var _left := -1.0
var _stopped := false     # the pause is ours to lift


## Goes dark, calls `at_black` (the trip home) once nothing shows, plays, and frees itself.
static func play(arena: Node, at_black: Callable) -> GloamfenGlimpse:
	var g := GloamfenGlimpse.new()
	g._at_black = at_black
	arena.add_child(g)
	return g


func _init() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_stopped = not get_tree().paused
	get_tree().paused = true
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0, 0)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_back)
	_picture = TextureRect.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.visible = false
	add_child(_picture)
	_glass = Control.new()
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.draw.connect(_draw_glass)
	add_child(_glass)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SFX"
	_voice.max_polyphony = 2
	add_child(_voice)


## Thrown away in any way, the game gets its picture and its clock back.
func _exit_tree() -> void:
	get_viewport().disable_3d = false
	if _stopped:
		get_tree().paused = false


func _process(delta: float) -> void:
	if _dark < 1.0:
		_dark = minf(_dark + delta / DARKEN, 1.0)
		_back.color.a = _dark
		return
	if _warm < 0:
		_warm = 0
		if _at_black.is_valid():
			_at_black.call()
		_build()
		return
	if _warm < WARM_FRAMES:
		_warm += 1
		if _warm == WARM_FRAMES:
			get_viewport().disable_3d = true
			_picture.visible = true
		return
	_advance(minf(delta, 0.1))


func _advance(delta: float) -> void:
	t += delta
	_asked = maxf(_asked - delta, -1.0)
	while _next < CROAKS.size() and t >= CROAKS[_next][0]:
		_croak(CROAKS[_next])
		_next += 1
	if _left < 0.0 and t >= LENGTH - FADE_OUT:
		_close()
	if _left >= 0.0:
		_left -= delta
		var a := clampf(_left / FADE_OUT, 0.0, 1.0)
		for c: CanvasItem in [_back, _picture, _glass]:
			c.modulate.a = a
		if _left <= 0.0:
			set_process(false)
			finished.emit()
			queue_free()
			return
	_pose()
	_glass.queue_redraw()


func _close() -> void:
	_left = FADE_OUT
	get_viewport().disable_3d = false   # camp shows through


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if not ((event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.pressed) \
			or event.is_echo() or _left >= 0.0 or t < 0.4:
		return
	if _asked > 0.0:
		_close()
	else:
		_asked = SKIP_WINDOW


# --- The picture --------------------------------------------------------------------------------------

func _build() -> void:
	var root := get_tree().root
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.handle_input_locally = false
	_view.msaa_3d = root.msaa_3d
	_view.screen_space_aa = root.screen_space_aa
	_view.scaling_3d_mode = root.scaling_3d_mode
	_view.scaling_3d_scale = root.scaling_3d_scale
	add_child(_view)
	_fit()
	root.size_changed.connect(_fit)
	_picture.texture = _view.get_texture()
	var set_root := Node3D.new()
	set_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(set_root)
	_light(set_root)
	_mere(set_root)
	_trees(set_root)
	_creature(set_root)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	set_root.add_child(_camera)
	_camera.current = true
	_pose()


func _fit() -> void:
	_view.size = Vector2i(get_tree().root.size).max(Vector2i(2, 2))


func _light(on: Node3D) -> void:
	var made := WorldLook.build(on)
	var env: Environment = made.env
	var sun: DirectionalLight3D = made.sun
	WorldLook.apply(env, sun, 1.0, GloamfenField.LOOK)
	env.background_color = HAZE
	env.fog_light_color = HAZE
	env.fog_density = 0.011
	env.fog_height = 1.2
	env.fog_height_density = 0.22
	env.ambient_light_energy *= 0.45
	sun.light_energy *= 0.2
	sun.light_color = Color(0.7, 0.8, 0.85)


func _mere(on: Node3D) -> void:
	var sky := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(280, 130)
	sky.mesh = sheet
	var sky_sh := Shader.new()
	sky_sh.code = SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = sky_sh
	sky_mat.set_shader_parameter("haze", HAZE)
	sky_mat.set_shader_parameter("pale", Color(0.52, 0.62, 0.53))
	sky.material_override = sky_mat
	sky.position = Vector3(4, 26, -150)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(sky)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 200)
	water.mesh = plane
	water.position = Vector3(0, 0, -60)
	water.material_override = EnvMaterials.water(GloamfenField.THEME.water_deep, GloamfenField.THEME.water_shallow)
	on.add_child(water)
	var sh := Shader.new()
	sh.code = GloamfenField.MIST_SHADER
	var mist := ShaderMaterial.new()
	mist.shader = sh
	mist.set_shader_parameter("tint", Vector3(HAZE.r, HAZE.g, HAZE.b) * 1.7)
	mist.set_shader_parameter("strength", 0.4)
	mist.render_priority = -1
	var card := PlaneMesh.new()
	card.size = Vector2.ONE
	var dice := RandomNumberGenerator.new()
	dice.seed = 550
	for i in 34:
		var m := MeshInstance3D.new()
		m.mesh = card
		m.material_override = mist
		m.position = Vector3(dice.randf_range(-34, 38), dice.randf_range(0.3, 1.3), dice.randf_range(-70, -12))
		m.scale = Vector3(dice.randf_range(12, 22), 1.0, dice.randf_range(6, 11))
		on.add_child(m)
	for i in 3:   # what a croak sends over the water
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.99
		torus.outer_radius = 1.0
		torus.rings = 72
		torus.ring_segments = 4
		ring.mesh = torus
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_color = Color(GREEN.lightened(0.3), 0.0)
		ring.material_override = rm
		ring.position = EYES_AT + Vector3(0, 0.04, 0)
		ring.visible = false
		on.add_child(ring)
		_rings.append(ring)


func _trees(on: Node3D) -> void:
	var tree := MeshInstance3D.new()
	tree.mesh = dead_tree(550)
	tree.material_override = EnvMaterials.bark(GloamfenField.THEME.bark)
	tree.position = TREE_AT
	on.add_child(tree)
	var bank := MeshInstance3D.new()
	var mound := SphereMesh.new()
	mound.radius = 17.0
	mound.height = 5.0
	bank.mesh = mound
	bank.material_override = EnvMaterials.flat(GloamfenField.THEME.earth, Color.BLACK, 0.0, 0.9)
	bank.position = TREE_AT + Vector3(0, -0.9, 0)
	on.add_child(bank)
	var foot := OmniLight3D.new()   # the light under it: the Hollow's door
	foot.light_color = GREEN
	foot.light_energy = 9.0
	foot.omni_range = 20.0
	foot.position = TREE_AT + Vector3(-0.6, 3.4, 7.0)
	on.add_child(foot)
	# Near things, dark against the haze: moss-hung trees and Stilthome's lamp hut frame the way over.
	for row in [[&"swamp_tree_a", Vector3(-11.5, -0.2, -19.0), 2.0, 0.4], [&"swamp_tree_b", Vector3(14.0, -0.2, -21.0), 2.1, 2.3],
			[&"swamp_tree_b", Vector3(-21.0, -0.2, -42.0), 2.6, 1.1], [&"swamp_tree_a", Vector3(29.0, -0.2, -46.0), 2.5, 3.0],
			[&"stilt_hut_lamp", Vector3(9.4, -0.3, -27.0), 1.25, -0.7]]:
		if not FieldKit.has(row[0]):
			continue
		var m := MeshInstance3D.new()
		m.mesh = FieldKit.mesh(row[0], GloamfenField.THEME)
		m.position = row[1]
		m.scale = Vector3.ONE * float(row[2])
		m.rotation.y = row[3]
		on.add_child(m)
	_lamp = OmniLight3D.new()
	_lamp.light_color = LAMP
	_lamp.omni_range = 9.0
	_lamp.position = Vector3(8.0, 2.6, -24.4)
	on.add_child(_lamp)


## Two eyes, low on the water. Nothing else of her: she is the Hollow's to show.
func _creature(on: Node3D) -> void:
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_eye_mat.albedo_color = Color(1.5, 1.05, 0.32)
	_eye_mat.disable_fog = true
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		eye.mesh = ball
		eye.material_override = _eye_mat
		eye.position = EYES_AT + Vector3(0.95 * sx, 0.5, 0)
		on.add_child(eye)
		var slit := MeshInstance3D.new()   # a frog's pupil lies flat
		var bar := BoxMesh.new()
		bar.size = Vector3(0.3, 0.09, 0.05)
		slit.mesh = bar
		slit.material_override = EnvMaterials.flat(Color(0.03, 0.03, 0.02))
		slit.position = Vector3(0, 0, 0.23)
		eye.add_child(slit)
		_eyes.append(eye)


## A dead giant tree, about 35 m: a trunk that leans and splits, bare limbs, roots into the bank. One mesh, foot at the origin.
static func dead_tree(seed_n: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, dice, Vector3(0, -1, 0), Vector3(-0.06, 1, 0), 3.7, 13.5, 0)
	for i in 9:
		var a := TAU * i / 9.0 + dice.randf_range(-0.2, 0.2)
		_limb(st, dice, Vector3(cos(a) * 1.7, 3.6, sin(a) * 1.7), Vector3(cos(a), -0.5, sin(a)), 1.5, dice.randf_range(8.0, 12.0), 4)
	st.generate_normals()
	return st.commit()


## One tapering, wandering limb and the ones that leave it. `depth` 3 is a twig and 4 a root: nothing leaves those.
static func _limb(st: SurfaceTool, dice: RandomNumberGenerator, from: Vector3, dir: Vector3, r: float, length: float, depth: int) -> void:
	var sides: int = [11, 8, 6, 4, 6][depth]
	var steps: int = [8, 6, 5, 4, 6][depth]
	var at := from
	var d := dir.normalized()
	var r_end := r * (0.62 if depth < 3 else 0.12)
	var last := PackedVector3Array()
	for s in steps + 1:
		var k := float(s) / steps
		var rr := lerpf(r, r_end, pow(k, 0.7))
		var u := d.cross(Vector3(0.31, 0.17, 0.93)).normalized()
		var v := d.cross(u)
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides
			var bump := 1.0 + 0.16 * sin(a * 3.0 + depth) + dice.randf_range(-0.07, 0.07)
			ring.append(at + (u * cos(a) + v * sin(a)) * rr * bump)
		if s > 0:
			for i in sides:
				var j := (i + 1) % sides
				for p in [last[i], last[j], ring[i], ring[i], last[j], ring[j]]:
					st.add_vertex(p)
		last = ring
		if depth > 0 and depth < 3 and s >= 2 and s < steps and dice.randf() < 0.45:
			_limb(st, dice, at, d + _any(dice) * 0.95 + Vector3.UP * 0.1, rr * 0.5, length * dice.randf_range(0.4, 0.6), depth + 1)
		d = (d + _any(dice) * (0.13 if depth == 0 else 0.3) + Vector3.UP * (0.04 if depth < 4 else 0.0)).normalized()
		if s < steps:
			at += d * length / steps
	if depth < 3:
		var forks := 3 if depth == 0 else 2
		var turn := dice.randf() * TAU
		for i in forks:
			var a := turn + TAU * i / forks + dice.randf_range(-0.35, 0.35)
			var out := Vector3(cos(a), 0, sin(a)) * dice.randf_range(0.7, 1.15)
			_limb(st, dice, at - d * r_end * (1.5 if depth == 0 else 0.7), d * 0.75 + out + Vector3.UP * 0.15, r_end * 0.8, length * dice.randf_range(0.6, 0.78), depth + 1)


static func _any(dice: RandomNumberGenerator) -> Vector3:
	return Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1))


## Everything that moves, from the clock alone.
func _pose() -> void:
	var big := t - float(CROAKS[1][0])
	var shake := maxf(1.0 - big / 0.9, 0.0) if big >= 0.0 else 0.0
	var k := t / LENGTH
	_camera.position = Vector3(-1.2 + 1.4 * k, 2.3 + 0.35 * k, 3.0 - 7.0 * k)
	_camera.look_at(Vector3(1.6 + 0.6 * k, 9.2 - 0.8 * k, -50.0))
	_camera.h_offset = sin(t * 61.0) * 0.05 * shake
	_camera.v_offset = sin(t * 47.0 + 1.0) * 0.06 * shake
	_lamp.light_energy = 2.4 * (0.9 + 0.1 * sin(t * 5.3)) * (1.0 - 0.75 * shake * absf(sin(t * 23.0)))
	# The eyes open on the croak, blink once and stay on you.
	var open := smoothstep(0.35, 0.75, big) * (1.0 - _bump(big, 2.1, 0.13))
	_eye_mat.albedo_color.a = clampf(open * 2.0, 0.0, 1.0)
	for e in _eyes:
		e.visible = open > 0.01
		e.scale = Vector3(1.0, maxf(open * 0.62, 0.02), 1.0)
	for i in _rings.size():
		var age := big - 0.28 * i
		var ring := _rings[i]
		ring.visible = age > 0.0 and age < 3.0
		if ring.visible:
			ring.scale = Vector3.ONE * (1.5 + age * 9.0)
			(ring.material_override as StandardMaterial3D).albedo_color.a = 0.16 * pow(1.0 - age / 3.0, 1.5)


static func _bump(x: float, at: float, half: float) -> float:
	return clampf(1.0 - absf(x - at) / half, 0.0, 1.0)


func _croak(c: Array) -> void:
	_voice.stream = SfxSynth.stream("toad_croak", _next)
	_voice.volume_db = c[1]
	_voice.pitch_scale = c[2]
	_voice.play()


# --- On the glass -------------------------------------------------------------------------------------

func _draw_glass() -> void:
	if t <= 0.0:
		return
	var s := _glass.size
	var bar := maxf((s.y - s.x / WIDE) * 0.5, 0.0)
	_glass.draw_rect(Rect2(0, 0, s.x, bar), Color.BLACK)
	_glass.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color.BLACK)
	if t >= NAME_AT:
		_draw_name(s, bar, t - NAME_AT)
	if _asked > 0.0 and _left < 0.0:
		var font := UiStyle.font(0.2, 1)
		var fs := UiStyle.px(18)
		var words := "Press again to skip"
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_glass.draw_string(font, Vector2(s.x - w - 36.0, s.y - maxf(bar * 0.4, 22.0)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(UiStyle.TEXT, 0.8 * clampf(_asked / 0.4, 0.0, 1.0)))
	var black := 1.0 - smoothstep(0.0, FADE_IN, t)
	if black > 0.0:
		_glass.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, black))


func _draw_name(s: Vector2, bar: float, age: float) -> void:
	var come := smoothstep(0.0, 0.7, age)
	var low := s.y - bar
	var high := low - s.y * 0.34
	var veil := Color(0, 0, 0, 0.62 * come)
	_glass.draw_polygon(PackedVector2Array([Vector2(0, high), Vector2(s.x, high), Vector2(s.x, low), Vector2(0, low)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), veil, veil]))
	var mid := Vector2(s.x * 0.5, low - s.y * 0.06)
	_line(GloamfenField.NAME.to_upper(), mid, UiStyle.font(0.9, 10), UiStyle.px(76), 10.0, Color(0.94, 1.0, 0.9, come))
	_line("THE REALM PORTAL OPENS ON", mid - Vector2(0, UiStyle.px(76) * 1.0), UiStyle.font(0.35, 6), UiStyle.px(20), 6.0,
		Color(GREEN.lightened(0.35), smoothstep(0.3, 0.9, age)))


## `track` is the font's letter spacing: the last letter's is not part of the width.
func _line(words: String, at: Vector2, font: Font, fs: int, track: float, col: Color) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - track
	_glass.draw_string(font, at - Vector2(w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
