class_name TitleUI
extends CanvasLayer
## The title screen's 2D layer (TitleScreen builds the world behind it; GDD 15):
## - Attract: the logo (a falling aether shard over EVOSHARD, a slow shine across the letters)
##   and a breathing "Press any button". Any key, button or click goes on.
## - Menu: the logo glides to the top left, a shade rises behind the left column and the entries
##   slide in one after another. The focused entry lights up aqua (safe), slides right and gets a
##   turning shard marker and an underline; a card at the bottom right says what it does (for
##   Continue: your creature, level, mode, gold, shards, best time and when you last saved).
## - Pages: Options (volumes, display, V-sync, screen shake; ←/→ to change), Credits, and the
##   New game warning over a save, in red because it erases it.
## Keyboard, gamepad and mouse all work; the key hints follow whichever you touched last.

signal continue_chosen
signal new_game_chosen
signal quit_chosen
## Step 545: a Challenge Run to begin, or null to go on with the one that is saved.
signal run_chosen(run: ChallengeRun)

const INK := Color(0.03, 0.05, 0.085)
const AQUA := Color(0.45, 0.9, 1.0)
const DEEP := Color(0.12, 0.42, 0.62)
const DIM := Color(0.74, 0.8, 0.88)
const MENU_X := 118.0
const MENU_Y := 412.0
const ROW_H := 56.0
## Height of the rows window: pages with more rows than fit scroll to keep the focused row in view.
const ROWS_VIEW_H := 420.0
const ROW_W := 660.0
## Where a row's value (volume bar, choice) starts.
const VALUE_X := 380.0
const CARD_RECT := Rect2(1104, 560, 400, 236)
## The logo's place and size on the attract screen and over the menu.
const LOGO_SIZE := Vector2(900, 380)
const LOGO_ATTRACT := Vector2(395, 46)
const LOGO_ATTRACT_SCALE := 0.9
const LOGO_MENU := Vector2(84, 52)
const LOGO_MENU_SCALE := 0.56
const CREDITS := "An original creature action RPG.\n\nWorld, creatures, combat, models, animation, every sound effect and the title theme are made in code: Godot 4.4, Blender scripts, and synthesis (no samples).\n\nThanks for playing."

## Step 551, title films: seconds without a touch before one plays over the logo, before the open menu gives way to the logo, and
## how much of the first wait is left after that.
const FILM_AFTER := 20.0
const MENU_IDLE := 45.0
const AFTER_MENU := 6.0

enum State { ATTRACT, MENU, LEAVING }

var state := State.ATTRACT
var _capture := ""          # "action|kind" while a Controls row waits for its new input
var _capture_age := 0.0
## SaveService.summary() of the save (empty = no save).
var summary: Dictionary = {}
## Step 486: a damaged save offers its backup (`backup`, as `summary`; `restore` puts it back), one from a newer game is left alone.
var save_state := SaveService.State.NONE
var backup: Dictionary = {}
var restore := Callable()
## Step 545: SaveService.summary() of the Challenge Run in progress (empty = none), and its pages.
var run_summary: Dictionary = {}
var challenges: ChallengePages
## True when the last input came from a gamepad (the hints show pad buttons).
var pad: bool:
	get: return PlayerInput.using_pad()
var _root: Control
var _vig: ShaderMaterial
var _menu_mix := 0.0
var _logo: Control
var _emblem: Node2D
var _glow: TextureRect
var _title: Label
var _tagline: Label
var _rule: Control
var _prompt: Label
var _heading: Label
var _rows_box: Control
var _rows: Array = []        # of Row
var _view: OptionsView        ## step 691: the Options and binding pages, in place of the rows
var _stack: Array = []       # pages: {"id", "heading", "build": Callable, "focus"}
var _focus := 0
var _scroll_off := 0.0
## "5 MORE" cue above a list that scrolls (the rows window clips what does not fit).
var _more: Label
## The current page's row height and text size (some pages are set tighter: they have more rows).
var _row_h := ROW_H
var _row_font := 30
var _card: PanelContainer
var _compendium: MenuScreen
var _card_box: VBoxContainer
var _hints: HBoxContainer
var _version: Label
var _fade: ColorRect
var _fade_label: Label
var _t := 0.0
var _intro: Tween
## Title films play when nobody touches anything (TitleScreen turns it on once the loading screen is gone; tests and tools leave it off).
var films := false
var _film: TitleFilmPlayer
var _film_fade: Tween        # the fade to black before one
var _idle := 0.0
static var _next_film := 0   # they take turns, also across visits to the title screen
var _font_title: FontVariation
var _font_menu: FontVariation
var _font_small: FontVariation


## One menu entry on screen. TitleUI animates it each frame from `hl` (focus) and `appear`.
class Row:
	extends Control
	var entry: Dictionary
	var hl := 0.0
	var appear := 0.0
	var label: Label
	var value: Label
	var marker: Polygon2D
	var line: TextureRect
	var blocks: Array = []


func _ready() -> void:
	PlayerInput.ensure_ui_pad()
	PlayerInput.watch_device(_refresh_hints)
	layer = 5
	add_to_group(GameSettings.TEXT_GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font_title = _font(1.1, 14)
	_font_menu = _font(0.35, 5)
	_font_small = _font(0.2, 2)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_vignette()
	_build_logo()
	_prompt = _label(_root, "PRESS ANY BUTTON", 24, Color(1, 1, 1), _font_menu)
	_prompt.position = Vector2(0, 660)
	_prompt.size = Vector2(1600, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.add_theme_color_override("font_outline_color", Color(INK, 0.6))
	_heading = _label(_root, "", 20, AQUA, _font_menu)
	_heading.position = Vector2(MENU_X + 40, MENU_Y - 52)
	_more = _label(_root, "", 14, Color(AQUA, 0.8), _font_small)
	_more.position = Vector2(MENU_X + ROW_W - 260, MENU_Y - 40)
	_more.size = Vector2(260, 24)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_constant_override("outline_size", 8)
	_more.add_theme_color_override("font_outline_color", Color(INK, 0.9))
	_rows_box = Control.new()
	_rows_box.position = Vector2(MENU_X, MENU_Y)
	_rows_box.size = Vector2(ROW_W, ROWS_VIEW_H)
	_rows_box.clip_contents = true   # long pages (Options) scroll inside this window
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_rows_box)
	_build_card()
	_hints = HBoxContainer.new()
	_hints.add_theme_constant_override("separation", 10)
	_hints.alignment = BoxContainer.ALIGNMENT_END
	_hints.position = Vector2(800, 838)
	_hints.size = Vector2(704, 36)
	_hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # more hints, or bigger ones, grow leftward
	_root.add_child(_hints)
	_version = _label(_root, "VERSION %s" % ProjectSettings.get_setting("application/config/version", "?"), 14, Color(DIM, 0.55), _font_small)
	_version.position = Vector2(MENU_X, 846)
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.015, 0.025)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade_label = _label(_fade, "", 18, Color(DIM, 0.8), _font_menu)
	_fade_label.position = Vector2(1300, 836)
	_fade_label.size = Vector2(204, 30)
	_fade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Starts the screen: the attract screen, or (back from the game) straight to the menu.
func begin(skip_attract: bool) -> void:
	_heading.modulate.a = 0.0
	_card.modulate.a = 0.0
	_hints.modulate.a = 0.0
	_prompt.modulate.a = 0.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.6).from(1.0).set_trans(Tween.TRANS_SINE)
	if skip_attract:
		_enter_menu(true)
		return
	state = State.ATTRACT
	_logo_in()


## The logo comes in: the screen's first moment, and again as a film ends.
func _logo_in() -> void:
	if _intro and _intro.is_valid():
		_intro.kill()
	_prompt.modulate.a = 0.0
	_logo.position = LOGO_ATTRACT
	_logo.scale = Vector2.ONE * LOGO_ATTRACT_SCALE
	_title.modulate.a = 0.0
	_tagline.modulate.a = 0.0
	_rule.modulate.a = 0.0
	_emblem.modulate.a = 0.0
	_intro = create_tween().set_parallel(true)
	var tw := _intro
	tw.tween_property(_emblem, "modulate:a", 1.0, 1.4).set_delay(0.4)
	tw.tween_property(_title, "modulate:a", 1.0, 1.4).set_delay(0.8)
	tw.tween_property(_title, "position:y", 150.0, 1.6).from(170.0).set_delay(0.8)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_tagline, "modulate:a", 1.0, 1.0).set_delay(1.6)
	tw.tween_property(_rule, "modulate:a", 1.0, 1.0).set_delay(1.9)
	tw.tween_property(_prompt, "modulate:a", 1.0, 0.8).set_delay(2.4)
	_set_hints([])


# --- Building -------------------------------------------------------------------------------

func _font(embolden: float, spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = embolden
	f.spacing_glyph = spacing
	return f


## `scales` false for the logo: it is a picture of the name and keeps its size.
func _label(parent: Node, text: String, size: int, color: Color, font: Font = null, scales: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	if scales:
		UiStyle.font_size(l, size)
	else:
		l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## A shade over the world: a soft vignette, a little at the top and bottom, and (in the menu)
## a deep fall-off behind the left column so the text reads over any backdrop.
func _build_vignette() -> void:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 ink : source_color;
uniform float menu_mix = 0.0;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.52)) * vec2(1.3, 1.0);
	float vig = smoothstep(0.38, 1.0, length(d)) * 0.62;
	float left = (1.0 - smoothstep(0.0, 0.52, UV.x)) * 0.8 * menu_mix;
	left *= 0.75 + 0.25 * smoothstep(0.0, 0.5, UV.y);
	float top = (1.0 - smoothstep(0.0, 0.3, UV.y)) * 0.28;
	float bottom = smoothstep(0.72, 1.0, UV.y) * 0.5;
	float centre = (1.0 - smoothstep(0.0, 0.42, length((UV - vec2(0.5, 0.42)) * vec2(1.0, 1.6)))) * 0.22 * (1.0 - menu_mix);
	float a = 1.0 - (1.0 - vig) * (1.0 - left) * (1.0 - top) * (1.0 - bottom) * (1.0 - centre);
	COLOR = vec4(ink.rgb, a);
}
"""
	_vig = ShaderMaterial.new()
	_vig.shader = sh
	_vig.set_shader_parameter("ink", INK)
	r.material = _vig
	_root.add_child(r)


func _build_logo() -> void:
	_logo = Control.new()
	_logo.size = LOGO_SIZE
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_logo)
	# The halo behind the shard.
	_glow = TextureRect.new()
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(AQUA, 0.55))
	g.set_color(1, Color(AQUA, 0.0))
	g.add_point(0.35, Color(AQUA, 0.18))
	tex.gradient = g
	_glow.texture = tex
	_glow.size = Vector2(360, 360)
	_glow.position = Vector2(LOGO_SIZE.x / 2 - 180, 92 - 180)
	_glow.pivot_offset = Vector2(180, 180)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(_glow)
	_emblem = _build_emblem()
	_emblem.position = Vector2(LOGO_SIZE.x / 2, 92)
	_logo.add_child(_emblem)
	# EVOSHARD: pale gold-white at the top to aether aqua at the foot, a shine sweeping across.
	_title = _label(_logo, "EVOSHARD", 128, Color(1, 1, 1), _font_title, false)
	_title.position = Vector2(0, 150)
	_title.size = Vector2(LOGO_SIZE.x, 150)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 10)
	_title.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.2, 0.85))
	_title.add_theme_color_override("font_shadow_color", Color(0.25, 0.75, 1.0, 0.22))
	_title.add_theme_constant_override("shadow_outline_size", 30)
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 0)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 top_color : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform vec4 foot_color : source_color = vec4(0.5, 0.88, 1.0, 1.0);
uniform vec2 box = vec2(900.0, 150.0);
varying vec2 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float body = step(0.9, COLOR.r) * step(0.9, COLOR.b);   // the white letters, not outline or glow
	float v = clamp((local.y - box.y * 0.22) / (box.y * 0.58), 0.0, 1.0);
	vec3 grad = mix(top_color.rgb, foot_color.rgb, smoothstep(0.15, 1.0, v));
	float x = local.x / box.x + (v - 0.5) * 0.12;
	float sweep = fract(TIME * 0.09) * 2.6 - 0.8;
	float shine = smoothstep(0.07, 0.0, abs(x - sweep)) * 0.55;
	c.rgb = mix(c.rgb, grad + vec3(shine), body);
	COLOR = c;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("box", Vector2(LOGO_SIZE.x, 150))
	_title.material = m
	_tagline = _label(_logo, "A CREATURE ACTION RPG", 22, Color(0.86, 0.93, 1.0), _font_menu, false)
	_tagline.position = Vector2(0, 298)
	_tagline.size = Vector2(LOGO_SIZE.x, 34)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tagline.add_theme_font_override("font", _font(0.25, 9))
	_tagline.add_theme_constant_override("outline_size", 6)
	_tagline.add_theme_color_override("font_outline_color", Color(INK, 0.5))
	# A thin rule under the tagline: two lines fading out from a small diamond.
	_rule = Control.new()
	_rule.position = Vector2(LOGO_SIZE.x / 2, 352)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(_rule)
	for side in [-1.0, 1.0]:
		var line := _fade_line(170.0, Color(AQUA, 0.85), side < 0.0)
		line.position = Vector2(14.0 if side > 0.0 else -184.0, -1)
		_rule.add_child(line)
	var d := Polygon2D.new()
	d.polygon = PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
	d.color = AQUA
	_rule.add_child(d)


## A horizontal line that fades out to one side (flip: fades out to the left).
func _fade_line(width: float, c: Color, flip: bool) -> TextureRect:
	var t := GradientTexture2D.new()
	t.width = 128
	t.height = 2
	var g := Gradient.new()
	g.set_color(0, c if not flip else Color(c, 0.0))
	g.set_color(1, Color(c, 0.0) if not flip else c)
	t.gradient = g
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = Vector2(width, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The emblem: an aether shard falling at a slant, lit facet and shadow facet, a bright edge,
## and three splinters trailing behind it.
func _build_emblem() -> Node2D:
	var e := Node2D.new()
	e.rotation = deg_to_rad(-18.0)
	var top := Vector2(0, -70)
	var right := Vector2(24, -16)
	var tip := Vector2(3, 72)
	var left := Vector2(-22, -8)
	var mid := Vector2(2, -4)
	_facet(e, [top, right, mid], [Color(0.92, 1.0, 1.0), Color(0.6, 0.93, 1.0), Color(0.55, 0.85, 1.0)])
	_facet(e, [right, tip, mid], [Color(0.45, 0.85, 1.0), Color(0.12, 0.45, 0.75), Color(0.35, 0.72, 0.95)])
	_facet(e, [top, mid, left], [Color(0.7, 0.92, 1.0), Color(0.3, 0.66, 0.92), Color(0.22, 0.5, 0.8)])
	_facet(e, [left, mid, tip], [Color(0.16, 0.4, 0.7), Color(0.1, 0.3, 0.58), Color(0.05, 0.2, 0.42)])
	var edge := Line2D.new()
	edge.points = PackedVector2Array([top, mid, tip])
	edge.width = 1.6
	edge.default_color = Color(1, 1, 1, 0.75)
	e.add_child(edge)
	var outline := Line2D.new()
	outline.points = PackedVector2Array([top, right, tip, left, top])
	outline.width = 2.0
	outline.default_color = Color(0.85, 0.98, 1.0, 0.9)
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	e.add_child(outline)
	var splinters := [[Vector2(-14, -100), 9.0, 0.8], [Vector2(18, -122), 6.0, 0.55], [Vector2(-4, -142), 4.0, 0.35]]
	for s in splinters:
		var p := Polygon2D.new()
		var r: float = s[1]
		p.polygon = PackedVector2Array([Vector2(0, -r * 1.6), Vector2(r * 0.7, 0), Vector2(0, r * 1.6), Vector2(-r * 0.7, 0)])
		p.color = Color(0.7, 0.95, 1.0, s[2])
		p.position = s[0]
		p.rotation = deg_to_rad(20.0 * r)
		e.add_child(p)
	return e


func _facet(parent: Node2D, pts: Array, colors: Array) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array(pts)
	p.vertex_colors = PackedColorArray(colors)
	parent.add_child(p)


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.position = CARD_RECT.position
	_card.custom_minimum_size = Vector2(CARD_RECT.size.x, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(INK, 0.8)
	st.border_color = Color(AQUA, 0.9)
	st.border_width_left = 3
	st.set_corner_radius_all(6)
	st.content_margin_left = 26
	st.content_margin_right = 22
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 14
	_card.add_theme_stylebox_override("panel", st)
	_root.add_child(_card)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 6)
	_card.add_child(_card_box)


# --- Text size --------------------------------------------------------------------------------

## Step 387: the Text size option changed (often from a row of this very page, so the rows are redone after it).
func apply_text_size() -> void:
	UiStyle.rescale(_root)
	if state == State.MENU and not _stack.is_empty():
		_redo_page.call_deferred()


func _redo_page() -> void:
	if _stack.is_empty():
		return
	_stack[-1].focus = _view.focus if _view != null else _focus
	_show_page()
	for r in _rows:
		r.appear = 1.0   # no second fly-in
	_refresh_hints()


## How much wider the rows and their values sit with bigger text (0 at Normal).
static func _extra_width() -> float:
	return UiStyle.grown(366.0)


# --- Attract → menu ---------------------------------------------------------------------------

func _enter_menu(instant: bool = false) -> void:
	state = State.MENU
	if _intro and _intro.is_valid():
		_intro.kill()   # pressed before the logo finished coming in
	if not instant:
		Sfx.ui("ui_start", -3.0)
	var d := 0.0 if instant else 0.9
	var tw := create_tween().set_parallel(true)
	# The prompt flares and is gone.
	tw.tween_property(_prompt, "modulate", Color(1.6, 1.8, 2.0, 0.0), 0.0 if instant else 0.45)
	tw.tween_property(_logo, "position", LOGO_MENU, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_logo, "scale", Vector2.ONE * LOGO_MENU_SCALE, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_menu_mix", 1.0, d * 1.2).set_trans(Tween.TRANS_SINE)
	for n in [_title, _tagline, _rule, _emblem]:
		tw.tween_property(n, "modulate:a", 1.0, d * 0.5)
	tw.tween_property(_title, "position:y", 150.0, d * 0.5)
	tw.tween_property(_hints, "modulate:a", 1.0, 0.6).set_delay(d * 0.6)
	_stack.clear()
	_open_page({"id": "main", "heading": "", "build": _main_page}, d * 0.55)


## Back to the attract screen (Esc / B on the main page, or by itself after a while: then without a sound).
func _back_to_attract(quiet := false) -> void:
	state = State.ATTRACT
	if not quiet:
		Sfx.ui("ui_back")
	_stack.clear()
	_clear_rows()
	_show_behind(true)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_logo, "position", LOGO_ATTRACT, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_logo, "scale", Vector2.ONE * LOGO_ATTRACT_SCALE, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_menu_mix", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_card, "modulate:a", 0.0, 0.25)
	tw.tween_property(_heading, "modulate:a", 0.0, 0.25)
	tw.tween_property(_hints, "modulate:a", 0.0, 0.25)
	tw.tween_property(_prompt, "modulate", Color(1, 1, 1, 1), 0.6).set_delay(0.7)
	_set_hints([])


# --- Pages ------------------------------------------------------------------------------------

## The main menu's entries, in order (Continue only with a save, and then it comes first; a damaged save's backup or a newer
## game's save stands in its place).
static func main_ids(has_save: bool, instead := "") -> Array:
	return (["continue"] if has_save else ([instead] if instead != "" else [])) + ["new", "challenge", "options", "compendium", "credits", "quit"]


func _main_page() -> Array:
	var has_save := not summary.is_empty()
	var out := []
	var broken := save_state == SaveService.State.BROKEN
	var newer := save_state == SaveService.State.NEWER
	var asks := has_save or newer or not backup.is_empty()   # a new game would erase something
	for id in main_ids(has_save, "newer" if newer else ("restore" if not backup.is_empty() else "")):
		match id:
			"restore":
				var row := {"id": id, "text": "Restore Backup", "desc": ""}
				row.action = func(): _restore_backup(row)
				out.append(row)
			"newer":
				out.append({"id": id, "text": "Update Needed", "card_head": "SAVE FROM A NEWER VERSION",
					"desc": "This save was made by a newer version of the game. Update the game to go on with it. Your save has not been changed.",
					"action": func(): Sfx.ui("ui_back")})
			"continue":
				out.append({"id": id, "text": "Continue", "action": func(): _choose(continue_chosen)})
			"new":
				out.append({"id": id, "text": "New Game",
					"desc": "Your save from before the game's new name couldn't be copied. It is safe: close the game and start it again to try once more." if OldSave.failed and not asks
						else "Begin again as a young Cindrel at the Frontier Camp." if asks
						else "Your save is damaged and has no backup. Starting over keeps the damaged file beside the new save." if broken else "Wake as a young Cindrel at the Frontier Camp, cross Saltmere Flats and find what waits in the Drowned Spire.",
					"action": func():
						if asks:
							_open_page({"id": "confirm", "heading": "START A NEW GAME?", "build": _confirm_page, "danger": true})
						else:
							_choose(new_game_chosen)})
			"challenge":   # step 545 (GDD 24)
				out.append({"id": id, "text": "Challenge Runs", "desc": "Race the clock, play with one life, or give up something you lean on. Runs have their own save, so your story is safe.",
					"action": func():
						challenges = ChallengePages.new(self)
						challenges.open()})
			"options":
				out.append({"id": id, "text": "Options", "desc": "Sound, display and screen shake.",
					"action": func(): _open_page({"id": "options", "heading": "OPTIONS", "build": _options_tab, "view": true, "tab": 0})})
			"compendium":
				out.append({"id": id, "text": "Compendium", "desc": "Every stat, rule, status, modifier, weapon and enemy you have met, with worked examples from your save.",
					"action": func(): _open_compendium()})
			"credits":
				out.append({"id": id, "text": "Credits", "desc": "Who made this, and how.",
					"action": func(): _open_page({"id": "credits", "heading": "CREDITS", "build": _credits_page})})
			"quit":
				out.append({"id": id, "text": "Quit", "desc": "Close EvoShard. Your progress is saved.",
					"action": func(): _choose(quit_chosen)})
	return out


## The Compendium over the title menu: the same book as the in-game one, from your save (or a fresh start).
func _open_compendium() -> void:
	if _compendium == null:
		_compendium = MenuScreen.new()
		_compendium.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_compendium)
		_compendium.closed.connect(func():
			Sfx.ui("ui_back", -6.0)
			_refresh_hints())
	Sfx.ui("ui_confirm", -6.0)
	Compendium.open_alone(_compendium, Compendium.progress_for_title())


func _restore_backup(row: Dictionary) -> void:
	if restore.is_valid() and restore.call():
		_choose(continue_chosen)
		return
	Sfx.ui("ui_back")
	row.failed = true
	_update_card()


func _confirm_page() -> Array:
	var s := summary if not summary.is_empty() else backup
	var who := " (%s, Lv %d)" % [_form_name(s.form), s.level] if not s.is_empty() else ""
	var warn := "Your %s%s will be erased. This can't be undone." % ["save" if backup.is_empty() else "backup", who]
	return [
		{"text": "Keep my save" if backup.is_empty() else "Keep my backup", "desc": warn, "card_head": "WARNING", "action": func(): _back()},
		{"text": "Erase and start over", "desc": warn, "card_head": "WARNING", "danger": true, "action": func(): _choose(new_game_chosen)},
	]


## The rows of one tab of Options (-1: every option).
func _options_page(tab: int = -1) -> Array:
	if tab == OptionsView.TAB_CONTROLS:
		return _controls_page()
	return OptionsView.tab_options(tab).map(func(e): return OptionsView.option_row(e))


## The open Options page's rows.
func _options_tab() -> Array:
	return _options_page(_stack[-1].tab)


func _controls_page() -> Array:
	return OptionsView.control_rows(func(id: String, heading: String, kind: String, extra: bool):
		_open_page({"id": id, "heading": heading, "build": func(): return _bind_page(kind, extra), "view": true, "tab": OptionsView.TAB_CONTROLS}))


## `extra` picks the second page (camera, disk slots, movement keys). Enter or a click rebinds a row.
func _bind_page(kind: String, extra: bool = false) -> Array:
	return OptionsView.bind_rows(kind, extra, func(): return _capture, _begin_capture)


func _begin_capture(act: String, kind: String) -> void:
	_capture = act + "|" + kind
	_capture_age = 0.0
	Sfx.ui("ui_confirm", -6.0)
	_refresh_view()


func _end_capture() -> void:
	if _capture == "":
		return
	_capture = ""
	_refresh_view()


## Builds the open view's rows again (a value changed, a binding is waiting or done).
func _refresh_view() -> void:
	if _view != null:
		_view.set_entries(_stack[-1].build.call(), _view.focus)
		_refresh_hints()


## A tab was picked: on a binding page that goes back to Options first.
func _to_tab(tab: int) -> void:
	_end_capture()
	while _stack.size() > 1 and _stack[-1].id != "options":
		_stack.pop_back()
	_stack[-1].tab = tab
	_stack[-1].focus = 0
	_show_page()


## While a row waits for its new input (OptionRows.capture_input). Returns true when the event was used.
func _capture_input(event: InputEvent) -> bool:
	var done := OptionRows.capture_input(_capture, event)
	if done == OptionRows.Capture.CANCELLED or done == OptionRows.Capture.BOUND:
		_end_capture()
	return done != OptionRows.Capture.IGNORED


func _credits_page() -> Array:
	return [{"text": "Back", "desc": CREDITS, "action": func(): _back()}]


func _open_page(page: Dictionary, delay: float = 0.0) -> void:
	if not _stack.is_empty():
		_stack[-1].focus = _view.focus if _view != null else _focus
	page.focus = 0
	_stack.append(page)
	if _stack.size() > 1:
		Sfx.ui("ui_confirm", -4.0)
	_show_page(delay)


func _back() -> void:
	if _stack.size() <= 1:
		_back_to_attract()
		return
	var leaving: Dictionary = _stack.pop_back()
	_end_capture()
	if leaving.id == "options":
		GameSettings.save_to()
	Sfx.ui("ui_back")
	_show_page()


func _show_page(delay: float = 0.0) -> void:
	var page: Dictionary = _stack[-1]
	var viewed: bool = page.get("view", false)
	_heading.text = page.heading
	_show_behind(not viewed)
	_heading.add_theme_color_override("font_color", UiStyle.danger() if page.get("danger", false) else AQUA)
	var tw := create_tween()
	tw.tween_property(_heading, "modulate:a", 1.0 if page.heading != "" else 0.0, 0.3).set_delay(delay)
	_clear_rows()
	if viewed:
		_show_view(page)
		return
	var compact: bool = page.get("compact", false)
	var tight: bool = page.get("tight", false)
	_row_h = 32.0 if tight else (46.0 if compact else ROW_H)
	_row_h += UiStyle.grown(32.0 if tight else 46.0)
	_rows_box.size.x = ROW_W + _extra_width()
	_more.position.x = MENU_X + ROW_W + _extra_width() - 260.0
	_row_font = 19 if tight else (24 if compact else 30)
	var entries: Array = page.build.call()
	for i in entries.size():
		_rows.append(_make_row(entries[i], i))
	_focus = clampi(page.focus, 0, _rows.size() - 1)
	for i in _rows.size():
		var r: Row = _rows[i]
		r.hl = 1.0 if i == _focus else 0.0
		create_tween().tween_property(r, "appear", 1.0, 0.45).set_delay(delay + 0.055 * i)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_scroll_off = 0.0
	_scroll_to_focus()
	_update_card(delay)
	_refresh_hints()


func _clear_rows() -> void:
	for r in _rows:
		r.queue_free()
	_rows.clear()
	if _view != null:
		_view.get_parent().remove_child(_view)
		_view.queue_free()
		_view = null


## The logo, the card and the version make way for a page that fills the screen (step 691).
func _show_behind(on: bool) -> void:
	for n in [_logo, _card, _heading, _more, _version, _rows_box]:
		n.visible = on


func _show_view(page: Dictionary) -> void:
	_view = OptionsView.new(OptionsView.TITLE, page.build.call(), page.focus, page.tab)
	_root.add_child(_view)
	_root.move_child(_view, _hints.get_index())
	_view.set_note(page.heading if page.id.begins_with("bind") else "")
	_view.focused.connect(func(_i): _refresh_hints())
	_view.changed.connect(_refresh_view)
	_view.tabbed.connect(_to_tab)
	_view.back_pressed.connect(_back)
	_view.chosen.connect(func(i: int):
		var action: Callable = _view._entries[i].get("action", Callable())
		var was := _view
		if action.is_valid():
			action.call()
		if was == _view:   # the row stayed on this page
			_refresh_view())
	_refresh_hints()


func _make_row(e: Dictionary, i: int) -> Row:
	var r := Row.new()
	r.entry = e
	r.position = Vector2(0, i * _row_h)
	r.size = Vector2(ROW_W + _extra_width(), _row_h - 4)
	var value_x := VALUE_X + _extra_width()
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	_rows_box.add_child(r)
	r.line = _fade_line(330.0, Color(UiStyle.danger() if e.get("danger", false) else AQUA, 0.9), false)
	r.line.position = Vector2(34, _row_h - (3.0 if _stack[-1].get("tight", false) else 12.0))   # step 545: under tight rows' text, not through it
	r.add_child(r.line)
	r.marker = Polygon2D.new()
	r.marker.polygon = PackedVector2Array([Vector2(0, -11), Vector2(6, 0), Vector2(0, 11), Vector2(-6, 0)])
	r.marker.color = UiStyle.danger() if e.get("danger", false) else AQUA
	r.marker.position = Vector2(14, _row_h * 0.5 - 4)
	if _stack[-1].get("compact", false):
		r.marker.scale = Vector2.ONE * 0.8
	r.add_child(r.marker)
	r.label = _label(r, String(e.text).to_upper(), _row_font, DIM, _font_menu)
	r.label.position = Vector2(34, 4)
	r.label.add_theme_constant_override("outline_size", 6)
	r.label.add_theme_color_override("font_outline_color", Color(INK, 0.55))
	match e.get("kind", "action"):
		"volume":
			for b in 10:
				var c := ColorRect.new()
				c.size = Vector2(13, 16)
				c.position = Vector2(value_x + 12 + b * 17, _row_h * 0.5 - 10)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r.add_child(c)
				r.blocks.append(c)
			r.value = _label(r, "", 18, DIM, _font_menu)
			r.value.position = Vector2(value_x + 190, _row_h * 0.5 - 15 - UiStyle.grown(12.0))
		"choice":
			r.value = _label(r, "", 20, DIM, _font_menu)
			r.value.position = Vector2(value_x, _row_h * 0.5 - 16 - UiStyle.grown(14.0))
			r.value.size = Vector2(240, 30)
			r.value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if e.get("bind", false):
				UiStyle.font_size(r.value, 17)
				r.value.size = Vector2(420, 30)
				r.value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				r.value.position.x = value_x - 20.0
				r.value.position.y = _row_h * 0.5 - 11.0 - UiStyle.grown(12.0)
	r.mouse_entered.connect(func():
		if state == State.MENU and r.get_index() != _focus and is_instance_valid(r) and not r.is_queued_for_deletion():
			_set_focus(_rows.find(r)))
	r.gui_input.connect(func(ev): _row_clicked(r, ev))
	return r


func _row_clicked(r: Row, ev: InputEvent) -> void:
	if state != State.MENU or not (ev is InputEventMouseButton) or not ev.pressed:
		return
	if ev.button_index != MOUSE_BUTTON_LEFT and ev.button_index != MOUSE_BUTTON_RIGHT:
		return
	_set_focus(_rows.find(r), false)
	var kind: String = r.entry.get("kind", "action")
	if kind == "action" or r.entry.get("bind", false):
		if ev.button_index == MOUSE_BUTTON_LEFT and _capture == "":
			_activate()
	else:
		var dir := 1 if ev.button_index == MOUSE_BUTTON_LEFT else -1
		if kind == "volume" and ev.button_index == MOUSE_BUTTON_LEFT:
			# Click on the bar to set it; left of the bar turns it down a step.
			var x: float = ev.position.x - (VALUE_X + _extra_width() + 12.0)
			if x >= 0.0 and x <= 170.0:
				GameSettings.set_value(r.entry.key, clampf(ceilf(x / 17.0) / 10.0, 0.0, 1.0))
				Sfx.ui("ui_move", -6.0)
				return
			dir = -1 if x < 0.0 else 1
		_adjust(dir)


func _set_focus(i: int, sound: bool = true) -> void:
	if i < 0 or i >= _rows.size() or i == _focus:
		return
	_focus = i
	_scroll_to_focus()
	if sound:
		Sfx.ui("ui_move", -8.0)
	_update_card()


## Scrolls the rows window just enough that the focused row is fully visible.
func _scroll_to_focus() -> void:
	if _rows.is_empty():
		_more.text = ""
		return
	var top := _focus * _row_h
	var bottom := top + _row_h
	if top < _scroll_off:
		_scroll_off = top
	elif bottom > _scroll_off + ROWS_VIEW_H:
		_scroll_off = bottom - ROWS_VIEW_H
	_scroll_off = maxf(_scroll_off, 0.0)
	for i in _rows.size():
		(_rows[i] as Control).position.y = i * _row_h - _scroll_off
	_update_more()


func _update_more() -> void:
	var below := _rows.size() - int(floor((_scroll_off + ROWS_VIEW_H + 1.0) / _row_h))
	var above := int(floor(_scroll_off / _row_h + 0.5))
	var parts: Array = []
	if above > 0:
		parts.append("▲ %d" % above)
	if below > 0:
		parts.append("▼ %d MORE" % below)
	_more.text = "   ".join(parts)


func _move(dir: int) -> void:
	if _rows.is_empty():
		return
	_set_focus(posmod(_focus + dir, _rows.size()))


func _activate() -> void:
	if _rows.is_empty():
		return
	var e: Dictionary = _rows[_focus].entry
	var kind: String = e.get("kind", "action")
	if kind != "action" and not e.get("bind", false):
		_adjust(1)
		return
	var action: Callable = e.get("action", Callable())
	if action.is_valid():
		action.call()


func _adjust(dir: int) -> void:
	if _rows.is_empty():
		return
	var e: Dictionary = _rows[_focus].entry
	if e.get("bind", false):
		return
	match e.get("kind", "action"):
		"volume":
			GameSettings.step_volume(e.key, dir)
			Sfx.ui("ui_move", -6.0)
		"choice":
			e.step.call(dir)
			Sfx.ui("ui_move", -6.0)
			if e.has("card"):   # step 545: the card says what the choice does
				_update_card()


## Step 545: into a Challenge Run (null: the saved one).
func _choose_run(run: ChallengeRun) -> void:
	state = State.LEAVING
	Sfx.ui("ui_start", -3.0)
	run_chosen.emit(run)


## Leaves the menu with one of the final choices (Continue, New game, Quit).
func _choose(sig: Signal) -> void:
	state = State.LEAVING
	Sfx.ui("ui_start" if sig != quit_chosen else "ui_back", -3.0)
	if not _rows.is_empty():
		var r: Row = _rows[_focus]
		create_tween().tween_property(r.label, "modulate", Color(1.8, 2.0, 2.2), 0.12)
	sig.emit()


# --- The card ---------------------------------------------------------------------------------

func _update_card(delay: float = 0.0) -> void:
	for c in _card_box.get_children():
		_card_box.remove_child(c)
		c.queue_free()
	if _rows.is_empty():
		return
	var e: Dictionary = _rows[_focus].entry
	var danger: bool = e.get("danger", false) or _stack[-1].get("danger", false)
	(_card.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(UiStyle.danger() if danger else AQUA, 0.9)
	if e.has("card"):   # step 545: the row draws its own
		e.card.call()
	elif e.get("id", "") in ["continue", "restore"]:
		var from_backup: bool = e.id == "restore"
		var lines := card_lines(backup if from_backup else summary, Time.get_unix_time_from_system())
		_label(_card_box, "YOUR SAVE IS DAMAGED" if from_backup else "CONTINUE YOUR JOURNEY", 15, AQUA, _font(0.3, 4))
		if from_backup:
			var why := _label(_card_box, "The backup couldn't be put back. Is the disk full?" if e.get("failed", false)
				else "Go on from this backup, the save before it:", 18, Color(0.9, 0.93, 0.97), _font_small)
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			why.custom_minimum_size = Vector2(CARD_RECT.size.x - 48, 0)
		var name_l := _label(_card_box, lines[0], 38, Color(1, 0.97, 0.9), _font(0.5, 2))
		name_l.add_theme_constant_override("line_spacing", -6)
		_label(_card_box, lines[1], 19, DIM, _font_small)
		var sep := _fade_line(340.0, Color(AQUA, 0.5), false)
		sep.custom_minimum_size = Vector2(340, 2)
		_card_box.add_child(sep)
		for l in lines.slice(2, lines.size() - 1):
			var line_l := _label(_card_box, l, 18, Color(0.9, 0.93, 0.97), _font_small)
			if UiStyle.text_scale() > 1.0:
				line_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				line_l.custom_minimum_size = Vector2(CARD_RECT.size.x - 48, 0)
		_label(_card_box, lines[-1], 15, Color(DIM, 0.7), _font_small)
	else:
		var stack_id: String = _stack[-1].id
		var head: String = "CREDITS" if stack_id == "credits" else e.get("card_head", String(e.text).to_upper())
		_label(_card_box, head, 15, UiStyle.danger() if danger else AQUA, _font(0.3, 4))
		var body := _label(_card_box, e.get("desc", ""), 19, Color(0.92, 0.95, 0.98), _font_small)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(CARD_RECT.size.x - 48, 0)
	# Grow upward from the card's bottom edge so long text doesn't run off screen.
	_card.size = Vector2.ZERO
	_card.reset_size()
	_place_card.call_deferred()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.25).from(0.0).set_delay(delay)
	tw.tween_property(_card, "position:x", CARD_RECT.position.x, 0.3).from(CARD_RECT.position.x + 18.0)\
		.set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Step 545: pieces for a row that fills the card itself (ChallengePages).
func card_text(text: String, px: int, col: Color, embolden := 0.2, spacing := 1) -> void:
	var l := _label(_card_box, text, px, col, _font(embolden, spacing))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(CARD_RECT.size.x - 48, 0)


func card_line() -> void:
	var sep := _fade_line(340.0, Color(AQUA, 0.5), false)
	sep.custom_minimum_size = Vector2(340, 2)
	_card_box.add_child(sep)


func card_row(icon: String, text: String, col := Color(0.92, 0.95, 0.98)) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(h)
	h.add_child(UiIcon.make(icon, AQUA if col.b > col.g * 0.98 else col, 22, 0, false))
	var l := _label(h, text, 18, col, _font_small)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func card_pair(left: String, right: String, col := Color(0.92, 0.95, 0.98)) -> void:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(h)
	_label(h, left, 17, col, _font_small).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(h, right, 17, col, _font_small)


func _place_card() -> void:
	_card.reset_size()
	_card.position.y = CARD_RECT.end.y - _card.size.y


## The Continue card's text: [creature, "Level · mode", detail lines..., "Saved ... ago"].
static func card_lines(s: Dictionary, now: float) -> Array:
	var best: float = s.get("best_time", INF)
	return [
		_form_name(s.get("form", &"cindrel")),
		"Level %d  ·  %s mode" % [s.get("level", 1), Enums.MODE_NAMES[clampi(s.get("mode", 0), 0, Enums.MODE_NAMES.size() - 1)]],
		"Gold %d     Shards %d" % [s.get("gold", 0), s.get("shards", 0)],
		"Drowned Spire best  %s" % DungeonRun.format_time(best) if is_finite(best) else "Drowned Spire  not yet cleared",
		"Saved %s" % ago(s.get("saved_at", now), now),
	]


static func _form_name(id: StringName) -> String:
	var f := SliceContent.form(id)
	return f.display_name if f else String(id).capitalize()


## "just now", "5 minutes ago", "3 hours ago", "yesterday", "4 days ago".
static func ago(then: float, now: float) -> String:
	var s := maxf(now - then, 0.0)
	if s < 60.0:
		return "just now"
	if s < 3600.0:
		var m := int(s / 60.0)
		return "1 minute ago" if m == 1 else "%d minutes ago" % m
	if s < 86400.0:
		var h := int(s / 3600.0)
		return "1 hour ago" if h == 1 else "%d hours ago" % h
	var d := int(s / 86400.0)
	return "yesterday" if d == 1 else "%d days ago" % d


# --- Hints ------------------------------------------------------------------------------------

func _refresh_hints() -> void:
	if state == State.MENU and _view != null:
		_set_hints(_view.move_hints(pad) + [[PlayerInput.pad_text("A") if pad else "ENTER", "Select"], [PlayerInput.pad_text("B") if pad else "ESC", "Back"]])
		return
	if state != State.MENU or _rows.is_empty():
		_set_hints([])
		return
	var adjust: bool = _rows[_focus].entry.get("kind", "action") != "action" and not _rows[_focus].entry.get("bind", false)
	var h := []
	if pad:
		h = [["D-PAD", "Select"]]
		if adjust:
			h.append(["◀ ▶", "Change"])
		h += [[PlayerInput.pad_text("A"), "Confirm"], [PlayerInput.pad_text("B"), "Back"]]
	else:
		h = [["↑ ↓", "Select"]]
		if adjust:
			h.append(["← →", "Change"])
		h += [["ENTER", "Confirm"], ["ESC", "Back"]]
	_set_hints(h)


func _set_hints(list: Array) -> void:
	for c in _hints.get_children():
		c.queue_free()
	for pair in list:
		var cap := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.1)
		st.border_color = Color(1, 1, 1, 0.5)
		st.set_border_width_all(1)
		st.set_corner_radius_all(4 if not pad or String(pair[0]).length() > 1 else 12)
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 1
		st.content_margin_bottom = 1
		cap.add_theme_stylebox_override("panel", st)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hints.add_child(cap)
		_label(cap, pair[0], 14, Color(1, 1, 1, 0.9), _font(0.3, 1))
		var l := _label(_hints, pair[1] + "   ", 16, Color(DIM, 0.8), _font_small)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


# --- Each frame -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if films and get_window().has_focus():
		wait(delta)
	if _capture != "":
		_capture_age += delta
		if _capture_age > 8.0:
			_end_capture()
	_vig.set_shader_parameter("menu_mix", _menu_mix)
	# The shard drifts and its halo breathes.
	_emblem.position.y = 92.0 + sin(_t * 1.1) * 5.0
	_emblem.rotation = deg_to_rad(-18.0 + sin(_t * 0.7) * 2.0)
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	_glow.modulate.a = 0.75 + 0.25 * pulse
	_glow.scale = Vector2.ONE * (0.95 + 0.08 * pulse)
	if state == State.ATTRACT and _prompt.modulate.a > 0.0:
		var a := 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 2.4))
		_prompt.modulate = Color(1, 1, 1, minf(_prompt.modulate.a + delta, a)) if _prompt.modulate.a < 0.4 else Color(1, 1, 1, a)
	var k := 1.0 - exp(-14.0 * delta)
	for i in _rows.size():
		var r: Row = _rows[i]
		if not is_instance_valid(r):
			continue
		r.hl = lerpf(r.hl, 1.0 if i == _focus and state != State.ATTRACT else 0.0, k)
		_draw_row(r)


func _draw_row(r: Row) -> void:
	var e := r.hl
	var danger: bool = r.entry.get("danger", false)
	var lit := UiStyle.danger() if danger else Color(1, 1, 1)
	r.modulate.a = r.appear
	r.label.position.x = 34.0 + 16.0 * e - 40.0 * (1.0 - r.appear)
	r.label.add_theme_color_override("font_color", (Color(UiStyle.danger(), 0.75) if danger else DIM).lerp(lit, e))
	r.marker.scale = Vector2.ONE * e * (0.8 if _row_h < ROW_H else 1.0)
	r.marker.rotation = sin(_t * 2.0) * 0.25
	r.line.size.x = 330.0 * ease(e, 0.5)
	r.line.modulate.a = e
	match r.entry.get("kind", "action"):
		"volume":
			var v: float = GameSettings.get_value(r.entry.key)
			var on := int(round(v * 10.0))
			for b in r.blocks.size():
				var c: ColorRect = r.blocks[b]
				c.color = (AQUA.lerp(Color(1, 1, 1), 0.15) if b < on else Color(1, 1, 1, 0.12)).lerp(
					Color(DIM, 0.6) if b < on else Color(1, 1, 1, 0.08), 1.0 - e)
			r.value.text = "%d%%" % int(round(v * 100.0))
			r.value.add_theme_color_override("font_color", DIM.lerp(Color(1, 1, 1), e))
		"choice":
			var text: String = r.entry.get.call()
			r.value.text = ("‹   %s   ›" % text) if e > 0.5 and not r.entry.get("bind", false) else text
			var lit_c := AQUA.lerp(Color(1, 1, 1), 0.4)
			r.value.add_theme_color_override("font_color", (Color(1, 1, 1, 0.92) if r.entry.get("bind", false) else DIM).lerp(lit_c, e))
			if r.entry.get("bind", false):
				r.value.add_theme_constant_override("outline_size", 6)
				r.value.add_theme_color_override("font_outline_color", Color(INK, 0.6))


# --- Input ------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _touch(event):
		get_viewport().set_input_as_handled()
		return
	if _compendium != null and _compendium.is_open():
		return   # the Compendium has the keys
	PlayerInput.note_event(event)
	match state:
		State.ATTRACT:
			if _pressed_anything(event) and _logo.position.distance_to(LOGO_ATTRACT) < 1.0:
				get_viewport().set_input_as_handled()
				_enter_menu()
		State.MENU:
			if _capture != "":
				if _capture_input(event):
					get_viewport().set_input_as_handled()
				return
			if _view != null and _view.handle_input(event):
				get_viewport().set_input_as_handled()
				_refresh_hints()
				return
			_menu_input(event)


func _menu_input(event: InputEvent) -> void:
	var handled := true
	if event.is_action_pressed("ui_up", true):
		_move(-1)
	elif event.is_action_pressed("ui_down", true):
		_move(1)
	elif event.is_action_pressed("ui_left", true):
		_adjust(-1)
	elif event.is_action_pressed("ui_right", true):
		_adjust(1)
	elif event.is_action_pressed("ui_accept"):
		_activate()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
		_refresh_hints()


static func _pressed_anything(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventJoypadButton or event is InputEventMouseButton:
		return event.pressed
	return false


# --- Left alone (step 551, GDD 15 "Title films") --------------------------------------------------------

## Time passes with nobody there: the open menu gives way to the logo, the logo to a film.
func wait(delta: float) -> void:
	if _film != null or state == State.LEAVING or (_film_fade and _film_fade.is_valid()):
		return
	if _capture != "" or (_compendium != null and _compendium.is_open()) or (state == State.MENU and _stack.size() != 1):
		_idle = 0.0     # reading or setting something: never taken away
		return
	_idle += delta
	if state == State.MENU and _idle >= MENU_IDLE:
		_back_to_attract(true)
		_idle = FILM_AFTER - AFTER_MENU
	elif state == State.ATTRACT and _idle >= FILM_AFTER:
		_film_fade = create_tween()
		_film_fade.tween_property(_fade, "color:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		_film_fade.tween_callback(play_film)


func play_film() -> void:
	_idle = 0.0
	_film_fade = null
	_film = TitleFilmPlayer.new(TitleFilmPlayer.FILMS[_next_film % TitleFilmPlayer.FILMS.size()])
	_next_film += 1
	_film.leaving.connect(func():
		_fade.color.a = 0.0
		_logo_in())
	_film.finished.connect(func():
		_film.queue_free()
		_film = null
		_idle = 0.0)
	add_child(_film)


## Someone is there. True when the event ended a film and must do nothing else.
func _touch(event: InputEvent) -> bool:
	var pressed := _pressed_anything(event)
	if _film != null and not _film.closing():
		if pressed:      # a nudge of the mouse is no reason to stop a film
			_film.press(event)
		return true
	var moved: bool = (event is InputEventMouseMotion and event.relative.length() > 1.0) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4)
	if pressed or moved:
		_idle = 0.0
		if _film_fade and _film_fade.is_valid():
			_film_fade.kill()
			_film_fade = null
			create_tween().tween_property(_fade, "color:a", 0.0, 0.3)
	return false


# --- Leaving ----------------------------------------------------------------------------------

## Fades to black (with a line such as "Loading..." in the corner).
func fade_out(seconds: float, text: String) -> void:
	state = State.LEAVING
	_fade_label.text = text
	_fade_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_fade_label, "modulate:a", 1.0, 0.2)
