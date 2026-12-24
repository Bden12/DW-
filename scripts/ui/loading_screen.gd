extends CanvasLayer
## Step 497: the loading screen over the launch (scripts/ui/boot.gd, then TitleScreen) and over the way into the game.
## It draws in the first frames, so it names NO game class, not even as a type hint: naming one here compiles most of
## the game's scripts before anything can be drawn (measured: 3.9 s for ui_style.gd alone). That is why the UiStyle
## colours are copied below (test_title checks they still match) and why it has no class_name: preload it.
## It hangs under the tree's root, so it stays up across a scene change.

const INK := Color(0.03, 0.05, 0.085)
const AQUA := Color(0.45, 0.9, 1.0)
const DEEP := Color(0.12, 0.42, 0.62)
const TEXT := Color(0.93, 0.95, 0.98)
const DIM := Color(0.68, 0.74, 0.82)
const BAR := Vector2(560, 14)
## Frames of a new scene to draw under the cover before it goes (a scene's first frame is the slow one).
const SETTLE := 3

static var current: CanvasLayer

var fraction := 0.0
var text := "Loading"
var _canvas: Control
var _font: FontVariation
var _title_font: FontVariation
var _t := 0.0
var _from := 0      # the scene it covers the way out of (hold_until_next_scene)
var _settle := 0


## The screen that is up, or a new one. `tree.root` may be busy adding the caller, so it joins at the end of the frame.
static func show_on(tree: SceneTree) -> CanvasLayer:
	if current == null or not is_instance_valid(current) or current.is_queued_for_deletion():
		current = (load("res://scripts/ui/loading_screen.gd") as GDScript).new()
		tree.root.add_child.call_deferred(current)
	return current


func _init() -> void:
	name = "LoadingScreen"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_title_font = FontVariation.new()
	_title_font.base_font = ThemeDB.fallback_font
	_title_font.variation_embolden = 0.6
	_title_font.spacing_glyph = 14
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)


func set_progress(to: float, label: String) -> void:
	fraction = maxf(fraction, clampf(to, 0.0, 1.0))   # never backwards
	text = label
	_canvas.queue_redraw()


## Stays up until another scene than the one now showing has been drawn, then frees itself.
func hold_until_next_scene(tree: SceneTree) -> void:
	_from = tree.current_scene.get_instance_id() if tree.current_scene != null else 0
	_settle = SETTLE


func close() -> void:
	if current == self:
		current = null
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	if _from != 0:
		var now := get_tree().current_scene
		if now != null and now.get_instance_id() != _from:
			_settle -= 1
			if _settle <= 0:
				close()


func _draw_screen() -> void:
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), INK)
	var mid := (size * 0.5).floor()
	_centred("SHARDFALL", _title_font, 72, mid.y - 40.0, TEXT)
	var bar := Rect2(mid + Vector2(-BAR.x * 0.5, 24.0), BAR)
	_canvas.draw_rect(bar, Color(DEEP, 0.3))
	var fill := Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y))
	_canvas.draw_rect(fill, DEEP)
	# A glint running along the fill: it moves whenever a frame is drawn, even while the number stands still.
	var glint := fposmod(_t * 0.7, 1.4) - 0.2
	var a := clampf(glint, 0.0, 1.0) * fill.size.x
	var b := clampf(glint + 0.2, 0.0, 1.0) * fill.size.x
	_canvas.draw_rect(Rect2(bar.position + Vector2(a, 0), Vector2(b - a, bar.size.y)), AQUA)
	_canvas.draw_rect(bar, AQUA, false, 2.0)
	_centred("%s... %d%%" % [text, roundi(fraction * 100.0)], _font, 22, mid.y + 82.0, DIM)


func _centred(s: String, font: Font, px: int, y: float, color: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_canvas.draw_string(font, Vector2(floorf((_canvas.size.x - w) * 0.5), y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
