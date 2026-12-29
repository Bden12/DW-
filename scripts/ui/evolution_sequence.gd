class_name EvolutionSequence
extends Control
## The evolution moment (GDD 21 V1; filmed since step 502): plays the new form's film over the menu, full screen, and says
## what you became. The picture is an EvolutionStage in a viewport and world of its own, so it looks the same at the camp shrine and in
## a dungeon, and the game behind it stands still (and isn't drawn). This class adds what lies on the glass: black bars, flashes, the
## name, and skipping (one press asks, a second within SKIP_WINDOW skips: the press that chose "Evolve" must not end it).
## The sound track is baked to the film's beats in two files, so the Music and Effects volumes both still count.

signal finished

const SOUND_DIR := "res://assets/audio/cinematics/"
const FILM_BUSES := {"score": [&"FilmMusic", "music"], "fx": [&"FilmFx", "effects"]}
const HUSHED: Array[StringName] = [&"Music", &"Ambience", &"SFX"]   # the game's own sound sinks away under a film
const HUSH_DB := -60.0
const FADE_IN := 0.6
const FADE_OUT := 0.7
const WARM_FRAMES := 3       # everything is drawn once behind the black, so nothing hitches when it first appears
const WIDE := 2.39
const SKIP_WINDOW := 3.0

var stage: EvolutionStage
var _from: CreatureFormDef
var _to: CreatureFormDef
var _coat: Color
var _view: SubViewport
var _glass: Control
var _flash: ColorRect
var _sounds: Array[AudioStreamPlayer] = []
var _warm := 0
var _asked := -1.0           # seconds left in which a second press skips
var _left := -1.0            # seconds left of the closing fade (below 0: not closing yet)
var _done := false
var _opens := Color.BLACK    # what the picture comes up out of


func _init(p_from: CreatureFormDef = null, p_to: CreatureFormDef = null, p_coat := Color.WHITE) -> void:
	_from = p_from if p_from != null else SliceContent.cindrel()
	_to = p_to if p_to != null else SliceContent.pyrefang()
	_coat = p_coat
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


## How long a form's film runs, closing fade included.
static func seconds(form_id: StringName) -> float:
	match form_id:
		&"magmaul": return EvolutionMountain.END
		&"flarelock": return EvolutionBattery.END
		&"ashveil": return EvolutionWick.END
	return EvolutionHunt.END


## The film this one plays (TitleFilmPlayer plays others).
func _make_stage() -> EvolutionStage:
	return film_of(_to.id)


## The film of becoming `form_id`.
static func film_of(form_id: StringName) -> EvolutionStage:
	match form_id:
		&"magmaul": return EvolutionMountain.new()
		&"flarelock": return EvolutionBattery.new()
		&"ashveil": return EvolutionWick.new()
	return EvolutionHunt.new()


func _ready() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.handle_input_locally = false
	_view.msaa_3d = get_tree().root.msaa_3d
	_view.screen_space_aa = get_tree().root.screen_space_aa
	_view.scaling_3d_mode = get_tree().root.scaling_3d_mode
	_view.scaling_3d_scale = get_tree().root.scaling_3d_scale
	add_child(_view)
	_fit()
	get_viewport().size_changed.connect(_fit)
	stage = _make_stage()
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # it moves in _process, between physics steps
	_view.add_child(stage)
	stage.setup(_from, _to, _coat)
	stage.warm(true)
	var back := ColorRect.new()   # fire and dust leave holes in the picture's alpha: nothing but black behind it
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	_flash = ColorRect.new()     # adds light: a pale sheet laid over a dark picture only turns it grey
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flash.material = add
	add_child(_flash)
	_glass = Control.new()
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.draw.connect(_draw_glass)
	add_child(_glass)
	_load_sound()


## Leaving in any way (finished, skipped, the scene thrown away) gives the game its picture and its sound back.
func _exit_tree() -> void:
	get_viewport().disable_3d = false
	_hush(0.0)


## The film is drawn at the window's own pixels, not at the 1600 x 900 the menus are laid out on.
func _fit() -> void:
	_view.size = Vector2i(get_tree().root.size).max(Vector2i(2, 2))


func _process(delta: float) -> void:
	if _done:
		return
	if _warm < WARM_FRAMES:
		_warm += 1
		if _warm == WARM_FRAMES:
			stage.warm(false)
			get_viewport().disable_3d = true
			for p in _sounds:
				p.play()
		return
	stage.advance(minf(delta, 0.1) * _keep_time())
	_asked = maxf(_asked - delta, -1.0)
	if _left < 0.0 and stage.t >= stage.length - FADE_OUT:
		_close()
	if _left >= 0.0:
		_left -= delta
		modulate.a = clampf(_left / (FADE_OUT * 0.6), 0.0, 1.0)   # the world shows through
		if _left <= 0.0:
			_done = true
			finished.emit()
			return
	_hush(smoothstep(0.0, FADE_IN, stage.t) if _left < 0.0 else clampf(_left / FADE_OUT, 0.0, 1.0))
	_flash.color = Color(stage.flash_color, 0.95 * stage.white * stage.white)
	_glass.queue_redraw()


func _close() -> void:
	_left = FADE_OUT
	get_viewport().disable_3d = false


## A key, button or click while the film plays (MenuScreen hands them over).
func press(event: InputEvent) -> void:
	if not ((event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.pressed) \
			or event.is_echo() or _left >= 0.0 or stage.t < 0.4:
		return
	if _asked > 0.0:
		for p in _sounds:
			create_tween().tween_property(p, "volume_db", HUSH_DB, FADE_OUT)
		_close()
	else:
		_asked = SKIP_WINDOW


# --- Sound --------------------------------------------------------------------------------------------

func _load_sound() -> void:
	for part: String in FILM_BUSES:
		var path := "%s%s_%s.ogg" % [SOUND_DIR, stage.film_name(), part]
		if not ResourceLoader.exists(path):
			continue
		var bus: StringName = FILM_BUSES[part][0]
		var i := GameSettings.bus(bus)
		var loud := float(GameSettings.get_value(FILM_BUSES[part][1]))
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(loud, 0.0001)))
		AudioServer.set_bus_mute(i, loud <= 0.001)
		var p := AudioStreamPlayer.new()
		p.stream = load(path)
		p.bus = bus
		add_child(p)
		_sounds.append(p)


## The film follows its sound track: a touch faster or slower until they agree again (a hitch would leave them apart).
func _keep_time() -> float:
	if _sounds.is_empty() or not _sounds[0].playing or not is_equal_approx(Engine.time_scale, 1.0):   # sound has no time scale
		return 1.0
	var off := _sounds[0].get_playback_position() + AudioServer.get_time_since_last_mix() - stage.t
	return 1.0 + clampf(off * 2.0, -0.15, 0.15) if absf(off) > 0.04 else 1.0


## Sinks the game's own sound by `k` (0 as the player set it, 1 silent).
func _hush(k: float) -> void:
	for b in HUSHED:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			continue
		GameSettings.apply_bus(b)
		if k > 0.0:
			AudioServer.set_bus_volume_db(i, AudioServer.get_bus_volume_db(i) + HUSH_DB * k)


# --- On the glass -------------------------------------------------------------------------------------

func _draw_glass() -> void:
	var s := _glass.size
	var t := stage.t
	var bar := maxf((s.y - s.x / WIDE) * 0.5, 0.0)
	_glass.draw_rect(Rect2(0, 0, s.x, bar), Color.BLACK)
	_glass.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color.BLACK)
	if t >= stage.name_at:
		_draw_name(s, bar, t - stage.name_at)
	if _asked > 0.0 and _left < 0.0:
		var font := UiStyle.font(0.2, 1)
		var fs := UiStyle.px(18)
		var words := "Press again to skip"
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_glass.draw_string(font, Vector2(s.x - w - 36.0, s.y - maxf(bar * 0.4, 22.0)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(UiStyle.TEXT, 0.8 * clampf(_asked / 0.4, 0.0, 1.0)))
	var black := 1.0 - smoothstep(0.0, FADE_IN, t)
	if black > 0.0:
		_glass.draw_rect(Rect2(Vector2.ZERO, s), Color(_opens, black))


## [over the name, the name, under it].
func _words() -> Array:
	return ["%s HAS BECOME" % _from.display_name.to_upper(), _to.display_name.to_upper(), _to.archetype.to_upper()]


## The new name lands in the lower third: it comes in large and settles, three claw marks (or one heavy bar) under it.
func _draw_name(s: Vector2, bar: float, age: float) -> void:
	var k := clampf(age / 0.28, 0.0, 1.0)
	var settle := 1.0 - pow(1.0 - k, 3.0)
	var at := Vector2(s.x * 0.5, s.y - bar - s.y * 0.085)
	var veil := 0.8 * smoothstep(0.0, 0.5, age)
	var low := s.y - bar   # the picture darkens toward the bottom, under the words
	var high := low - s.y * 0.36
	_glass.draw_polygon(PackedVector2Array([Vector2(0, high), Vector2(s.x, high), Vector2(s.x, low), Vector2(0, low)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, veil), Color(0, 0, 0, veil)]))
	var font := UiStyle.font(0.9, 10)
	var fs := UiStyle.px(84)
	var words := _words()
	var word: String = words[1]
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - 10.0
	var zoom := lerpf(1.7, 1.0, settle) + 0.012 * age
	_glass.draw_set_transform(at, 0.0, Vector2.ONE * zoom)
	_glass.draw_string_outline(font, Vector2(-w * 0.5, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0.9, 0.35, 0.03, 0.22 * settle))
	_glass.draw_string(font, Vector2(-w * 0.5, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		Color(1.0, 0.97, 0.9).lerp(Color.WHITE, 1.0 - settle) * Color(1, 1, 1, settle))
	_glass.draw_set_transform(Vector2.ZERO)
	stage.draw_mark(_glass, at, w, age)
	var small := UiStyle.font(0.35, 6)
	var ss := UiStyle.px(20)
	var fade := smoothstep(0.35, 0.8, age)
	for line in [[words[0], -UiStyle.px(84) * 0.98, UiStyle.TEXT],
			[words[2], UiStyle.px(20) * 1.0 + 24.0, UiStyle.GOLD]]:
		var lw := small.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x - 6.0
		_glass.draw_string(small, at + Vector2(-lw * 0.5, line[1]), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(line[2], fade))
