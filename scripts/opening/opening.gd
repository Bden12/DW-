class_name Opening
extends CanvasLayer
## The first minutes of a new game (step 455, docs/PLAN-first-ten.md row T2), run over Firstlight Dell:
##   LINES  three lines of story on black
##   FALL   the star streaks across the night and lands
##   RISE   its light fades, you come up out of the crater and the camera settles behind you
##   WALK   you have control; the night turns to dawn as you go, and the road's end leads to the camp
## Any key or button moves the first three on. Once this computer has seen the opening, the lines offer to skip it all
## (the menu button); the pause menu offers that to everyone (GameMenus, `ask_skip`). Nothing is saved until the camp.
## Only a new game from the title or the pause menu starts it (`IntroSequence.pending`): bots and tools never see it.

enum Beat { LINES, FALL, RISE, WALK, DONE }

const LINES: Array[String] = [
	"The sky is falling. It has been for years.",
	"Where its light lands, things wake up.",
	"This time, it's you.",
]
const LINE_GAP := 2.3        # s between one line and the next
const LINES_HOLD := 1.7      # s they all stay after the last has come up
const FALL_TIME := 2.8
const RISE_TIME := 3.0
const RISE_WAIT := 0.55      # s after the landing before you stir
const RISE_DEPTH := 1.3
const EXIT_NEAR := 3.2       # m from the road's end that count as reaching it
const FALL_FROM := Vector3(-46, 62, -84)
## Where the landing is watched from, and what is looked at, from the star's spot.
const WATCH_AT := Vector3(5, 12, 27)
const WATCH_LOOK := Vector3(-1, 1.5, -2)
const CORE := "Bark Plate"
const BOARD := "Scout Board"

signal road_reached

var beat := Beat.LINES
var dell: FirstlightDell
## How far the night has turned (0..1). It only ever goes forward, however you wander.
var light := 0.0
var _rig: CameraRig
var _player: PlayerController
var _hud: Hud
var _t := 0.0
var _black: ColorRect
var _flash: ColorRect
var _labels: Array[Label] = []
var _skip_hint: Label
var _star: Node3D
var _sky: Node3D
var _from := Transform3D()
var card: LessonCard
var lessons: Lessons
var menu: MenuScreen          ## set before `start`: the first armor points the way in it


func start(rig: CameraRig, player: PlayerController, hud: Hud, place: FirstlightDell) -> void:
	layer = 80
	_rig = rig
	_player = player
	_hud = hud
	dell = place
	dell.set_landed(false)
	_player.set_physics_process(false)
	_player.visible = false
	_hud.visible = false
	_rig.set_process(false)
	_black = _cover(Color.BLACK)
	_flash = _cover(Color(0.86, 0.95, 1.0, 0.0))
	for i in LINES.size():
		var l := _label(LINES[i], 30, UiStyle.TEXT)
		l.position.y += (i - 1) * UiStyle.px(58)
		_labels.append(l)
	card = LessonCard.new()
	card.visible = false
	add_child(card)
	lessons = Lessons.new()
	add_child(lessons)
	_hud.visibility_changed.connect(func(): card.visible = _hud.visible and beat == Beat.WALK)   # a menu stops this node: hide it here
	if GameSettings.get_value("opening_seen"):
		_skip_hint = _label("%s: skip to the camp" % button("menu"), 18, UiStyle.DIM)
		_skip_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_skip_hint.position.y -= UiStyle.px(70)
		_skip_hint.modulate.a = 1.0


## The name of a button on whatever the player is holding.
static func button(act: String) -> String:
	return PlayerInput.short_name(act, "pad" if PlayerInput.using_pad() else "key")


func _cover(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiStyle.px(size))
	l.add_theme_color_override("font_color", color)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	add_child(l)
	return l


# --- The beats ------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += minf(delta, 0.1)   # a slow frame (the scene loading) never eats a line
	match beat:
		Beat.LINES:
			for i in _labels.size():
				_labels[i].modulate.a = smoothstep(0.0, 0.8, _t - 0.5 - i * LINE_GAP)
			if _t >= 0.5 + (LINES.size() - 1) * LINE_GAP + 0.8 + LINES_HOLD:
				_fall()
		Beat.FALL:
			_fly(clampf(_t / FALL_TIME, 0.0, 1.0))
			if _t >= FALL_TIME:
				_land()
		Beat.RISE:
			_rise(clampf(_t / RISE_TIME, 0.0, 1.0))
			if _t >= RISE_TIME:
				_walk()
		Beat.WALK:
			_guide()


func _fall() -> void:
	beat = Beat.FALL
	_t = 0.0
	if _skip_hint:
		_skip_hint.visible = false
	_star = _make_star()
	dell.add_child(_star)
	_sky = _night_sky()
	dell.add_child(_sky)
	Sfx.play("whoosh_heavy", dell.star_at + Vector3(0, 6, 0), 2.0, 0.55)
	_fly(0.0)


## The star's way down, faster and faster.
func _fly(k: float) -> void:
	_black.color.a = 1.0 - smoothstep(0.0, 0.22, k)
	for l in _labels:
		l.modulate.a = minf(l.modulate.a, 1.0 - smoothstep(0.0, 0.16, k))
	var at := dell.star_at + FALL_FROM * (1.0 - pow(k, 2.0))
	_star.global_position = at
	# The view starts up in the sky with the star low in it, and follows it down to the meadow.
	var eye := dell.star_at + WATCH_AT
	_rig.camera.look_at_from_position(eye, at.lerp(dell.star_at + WATCH_LOOK, 0.3 + 0.7 * smoothstep(0.55, 1.0, k)))


func _make_star() -> Node3D:
	var root := Node3D.new()
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.8
	ball.height = 1.6
	head.mesh = ball
	head.material_override = EnvMaterials.flat(Color(0.85, 0.95, 1.0), Color(0.7, 0.9, 1.0), 6.0, 0.5)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	# The trail: a long cone of light behind it, widest at the star, gone at the far end.
	var back := FALL_FROM.normalized()
	var fade := GradientTexture2D.new()   # a cone's side runs from v = 0 (its point) to 0.5 (its foot)
	fade.fill_to = Vector2(0, 1)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.5])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.3), Color.WHITE])
	for part in [[34.0, 0.7, 0.55], [58.0, 0.36, 0.4]]:
		var tail := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = part[1]
		cone.height = part[0]
		cone.radial_segments = 12
		cone.cap_bottom = false
		tail.mesh = cone
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(FirstlightDell.STAR.lerp(Color.WHITE, 0.35), part[2])
		m.albedo_texture = fade
		m.disable_fog = true
		tail.material_override = m
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tail.basis = Basis(Quaternion(Vector3.UP, back))
		tail.position = back * float(part[0]) * 0.5
		root.add_child(tail)
	var glow := OmniLight3D.new()
	glow.light_color = FirstlightDell.STAR
	glow.light_energy = 14.0
	glow.omni_range = 40.0
	root.add_child(glow)
	return root


## Stars over the hills for the fall alone (the play view never sees the sky).
func _night_sky() -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 455
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 260
	for i in mm.instance_count:
		var a := rng.randf_range(-1.3, 1.3)
		var up := rng.randf_range(0.03, 0.95)
		var s := 0.35 if rng.randf() < 0.8 else 0.75
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s),
			Vector3(sin(a) * cos(up), sin(up), -cos(a) * cos(up)) * 190.0))
		mm.set_instance_color(i, Color(0.75, 0.85, 1.0) * rng.randf_range(0.25, 0.95))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = dell.star_at
	return node


func _land() -> void:
	beat = Beat.RISE
	_t = 0.0
	_black.color.a = 0.0
	for l in _labels:
		l.visible = false
	if _star:
		_star.queue_free()
		_star = null
	dell.set_landed(true)
	_from = _rig.camera.global_transform
	_flash.color.a = 1.0
	var at := dell.star_at
	Sfx.play("lev_crash", at, 3.0, 0.75)
	Sfx.play("burrow_rumble", at, 2.0, 0.7)
	RewardFx.ring(dell, at + Vector3(0, 0.6, 0), FirstlightDell.STAR.darkened(0.45), 17.0, 1.1)
	RewardFx.burst(dell, at + Vector3(0, 0.6, 0), FirstlightDell.STAR, 70, 13.0, 1.8)
	_player.rotation.y = 0.0


## The flash clears, you come up out of the light, and the view glides down behind you.
func _rise(k: float) -> void:
	_flash.color.a = 1.0 - smoothstep(0.0, 0.3, k)
	var up := smoothstep(RISE_WAIT / RISE_TIME, 0.62, k)
	if up > 0.0 and not _player.visible:
		_player.visible = true
		Sfx.play("burrow_burst", dell.star_at, 0.0, 1.0)
		RewardFx.burst(dell, dell.star_at + Vector3(0, -1.2, 0), FirstlightDell.STAR, 26, 5.0, 1.0)
	_player.global_position = dell.arrival_point() + Vector3(0, -RISE_DEPTH * (1.0 - up), 0)
	_player.snap_visual()
	_rig.global_position = dell.arrival_point()
	var pitch := deg_to_rad(_rig.pitch_degrees)
	var to := Transform3D(Basis(Vector3.UP, _rig.yaw) * Basis(Vector3.RIGHT, -pitch), _rig.global_position
		+ Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, _rig.yaw) * _rig.distance)
	_rig.camera.global_transform = _from.interpolate_with(to, smoothstep(0.12, 1.0, k))


## Hands you the controls.
func _walk() -> void:
	beat = Beat.WALK
	_t = 0.0
	if _sky:
		_sky.queue_free()
		_sky = null
	_black.visible = false
	_flash.visible = false
	for l in _labels:
		l.visible = false
	if _skip_hint:
		_skip_hint.visible = false
	_player.visible = true
	_player.global_position = dell.arrival_point()
	_player.velocity = Vector3.ZERO
	_player.snap_visual()
	_player.set_physics_process(true)
	_rig.global_position = _player.global_position
	_rig.rotation.y = _rig.yaw
	_rig._current_distance = _rig.distance
	_rig.set_process(true)
	_hud.visible = true
	lessons.start(dell, _player, card, menu)
	lessons.begin()


func _guide() -> void:
	if not is_instance_valid(_player):
		return
	var at := _player.global_position
	light = maxf(light, dell.dawn_at(at))
	card.visible = _hud.visible
	if not _player.is_dead() and Vector2(at.x - dell.exit_at.x, at.z - dell.exit_at.z).length() < EXIT_NEAR:
		if lessons.road_open:
			_leave()
		else:
			lessons.not_yet()


func _leave() -> void:
	beat = Beat.DONE
	lessons.finish()
	card.visible = false
	road_reached.emit()


# --- Moving on -------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if beat >= Beat.WALK or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) \
			or not event.is_pressed() or event.is_echo():
		return
	PlayerInput.note_event(event)
	get_viewport().set_input_as_handled()
	if beat == Beat.LINES and _skip_hint and event.is_action_pressed(PlayerInput.action(0, "menu")):
		_leave()
		return
	next_beat()


## Cuts the beat that is playing short (any button; the bot).
func next_beat() -> void:
	match beat:
		Beat.LINES: _fall()
		Beat.FALL: _land()
		Beat.RISE: _walk()


## Leaves for the camp now (the pause menu's Skip the opening).
func skip() -> void:
	if beat != Beat.DONE:
		_leave()


## Gives the core and the board every new creature reaches camp with, worn, where a slot is still empty: whoever skips
## or misses them is never worse off.
static func grant_armor(p: PlayerProgress) -> void:
	for family in [CORE, BOARD]:
		var g := GearItem.of_armor(SliceContent.armor(family), Enums.Rarity.COMMON, 1)
		var worn: GearItem = p.equipment.core if g.armor.slot == ArmorDef.Slot.CORE else p.equipment.board
		if worn != null:
			continue
		var mine := p.inventory.armor(g.armor.slot)   # picked up in the dell and never put on
		if not mine.is_empty():
			p.equipment.equip(mine[0], p)
		elif p.inventory.add_gear(g):
			p.equipment.equip(g, p)
