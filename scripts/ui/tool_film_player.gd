class_name ToolFilmPlayer
extends EvolutionSequence
## Plays the film of a tool you have just won (step 558, ToolFilm) over the world, which stands still behind it. On the glass it adds what
## the player needs to read: the tool's name as you take it, then for each use the button (your own binding, for the device in your
## hands; the key goes down as it is pressed in the picture), what it does, and the game's own mark on the target.
## Two presses skip it, as with an evolution. TestArena decides when (`_tool_film`).

const DARKEN := 0.35       # the game sinks to black first

var tool_id: StringName
var who := {}


## Over the arena: goes dark, stops the world, plays, and gives everything back. Frees itself.
class Screen:
	extends CanvasLayer
	signal finished
	var film: EvolutionSequence   # any film that belongs to the world (BossFinishPlayer's too, step 586)
	var shade := Color.BLACK      # what the game sinks into, and how fast
	var darken := DARKEN
	var _dark: ColorRect
	var _k := 0.0
	var _stopped := false       # the pause is ours to lift

	func _init(p_film: EvolutionSequence) -> void:
		film = p_film
		layer = 95
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_stopped = not get_tree().paused
		get_tree().paused = true
		_dark = ColorRect.new()
		_dark.color = Color(shade, 0.0)
		_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dark.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(_dark)

	func _process(delta: float) -> void:
		_k += delta / darken
		_dark.color.a = minf(_k, 1.0)
		if _k < 1.0:
			return
		set_process(false)
		film.finished.connect(_end)
		add_child(film)
		_dark.queue_free()

	func _end() -> void:
		_lift()
		finished.emit()
		queue_free()

	func _exit_tree() -> void:
		_lift()
		if is_instance_valid(film) and film.get_parent() == null:
			film.free()

	func _lift() -> void:
		if _stopped:
			_stopped = false
			get_tree().paused = false

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			return
		get_viewport().set_input_as_handled()
		if film.is_inside_tree():
			film.press(event)


func _init(p_tool: StringName = ToolItem.STARHOOK, p_who := {}) -> void:
	super()
	tool_id = p_tool
	who = p_who


static func play(arena: Node, tool: StringName, player: PlayerController) -> Screen:
	var s := Screen.new(ToolFilmPlayer.new(tool, ToolFilm.who_is(player)))
	arena.add_child(s)
	return s


static func film_for(tool: StringName) -> ToolFilm:
	return ToolFilmLens.new() if tool == ToolItem.SUNLENS else ToolFilmHook.new()


func _make_stage() -> EvolutionStage:
	var f := film_for(tool_id)
	f.who = who
	return f


# --- On the glass -------------------------------------------------------------------------------------

func _draw_glass() -> void:
	var f := stage as ToolFilm
	var s := _glass.size
	var bar := maxf((s.y - s.x / WIDE) * 0.5, 0.0)
	f.draw_marks(_glass)
	for c: Dictionary in f.captions:
		if f.t > c.from and f.t < c.to:
			_draw_caption(s, bar, c, f)
	if not f.card.is_empty() and f.t > f.card.from and f.t < f.card.to:
		_draw_card(s, bar, f.card, f)
	if not f.last_card.is_empty() and f.t > f.last_card.from:
		_draw_last(s, bar, f.last_card, f)
	super()


## Darker toward the bottom, under the words.
func _veil(s: Vector2, bar: float, high: float, k: float) -> void:
	var low := s.y - bar
	_glass.draw_polygon(PackedVector2Array([Vector2(0, low - high), Vector2(s.x, low - high), Vector2(s.x, low), Vector2(0, low)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, k), Color(0, 0, 0, k)]))


## The name lands as you take it: large, settling, a line of the tool's light drawn out under it.
func _draw_card(s: Vector2, bar: float, c: Dictionary, f: ToolFilm) -> void:
	var age: float = f.t - c.from
	var out := clampf((c.to - f.t) / 0.3, 0.0, 1.0)
	var settle := 1.0 - pow(1.0 - clampf(age / 0.3, 0.0, 1.0), 3.0)
	var at := Vector2(s.x * 0.5, s.y - bar - s.y * 0.13)
	_veil(s, bar, s.y * 0.4, 0.82 * smoothstep(0.0, 0.4, age) * out)
	var font := UiStyle.font(0.9, 12)
	var fs := UiStyle.px(88)
	var w := font.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - 12.0
	_glass.draw_set_transform(at, 0.0, Vector2.ONE * (lerpf(1.6, 1.0, settle) + 0.01 * age))
	_glass.draw_string_outline(font, Vector2(-w * 0.5, 0), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color(f.tint, 0.2 * settle * out))
	_glass.draw_string(font, Vector2(-w * 0.5, 0), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(f.tint.lerp(Color.WHITE, 0.8), settle * out))
	_glass.draw_set_transform(Vector2.ZERO)
	_line_under(at + Vector2(0, UiStyle.px(26)), w * 0.62 * smoothstep(0.1, 0.7, age), f.tint, out)
	var small := UiStyle.font(0.5, 8)
	_centred(small, c.over, at + Vector2(0, -UiStyle.px(88)), 24, Color(f.tint, smoothstep(0.2, 0.5, age) * out))
	_centred(UiStyle.font(0.2, 1), c.under, at + Vector2(0, UiStyle.px(66)), 24, Color(UiStyle.TEXT, smoothstep(0.5, 0.9, age) * out))


func _line_under(at: Vector2, half: float, col: Color, k: float) -> void:
	if half < 1.0:   # not begun: no width, no polygon
		return
	for side in [-1.0, 1.0]:
		_glass.draw_polygon(PackedVector2Array([at + Vector2(0, -1.5), at + Vector2(side * half, -0.5), at + Vector2(side * half, 0.5), at + Vector2(0, 1.5)]),
			PackedColorArray([Color(col, k), Color(col, 0), Color(col, 0), Color(col, k)]))


func _centred(font: Font, words: String, at: Vector2, size_: int, col: Color) -> float:
	var fs := UiStyle.px(size_)
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_glass.draw_string_outline(font, at + Vector2(-w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.55 * col.a))
	_glass.draw_string(font, at + Vector2(-w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return w


## One use: the button, its name, and what it does.
func _draw_caption(s: Vector2, bar: float, c: Dictionary, f: ToolFilm) -> void:
	var age: float = f.t - c.from
	var k := smoothstep(0.0, 0.25, age) * clampf((c.to - f.t) / 0.25, 0.0, 1.0)
	_veil(s, bar, s.y * 0.26, 0.78 * k)
	var at := Vector2(s.x * 0.5, s.y - bar - s.y * 0.105 + 14.0 * (1.0 - smoothstep(0.0, 0.3, age)))
	var down := 0.0
	for p: float in c.get("presses", []):
		if f.t >= p - 0.05 and f.t < p + 0.3:
			down = 1.0 - smoothstep(p + 0.12, p + 0.3, f.t)
	for h: Array in c.get("held", []):
		if f.t >= h[0] and f.t <= h[1]:
			down = 1.0
	_key_and_word(at, c.act, c.word, "Hold" if c.has("held") else "", down, f.tint, k, 50)
	_centred(UiStyle.font(0.25, 0), c.line, at + Vector2(0, UiStyle.px(46)), 30, Color(UiStyle.TEXT, k * smoothstep(0.1, 0.4, age)))


func _draw_last(s: Vector2, bar: float, c: Dictionary, f: ToolFilm) -> void:
	var age: float = f.t - c.from
	_veil(s, bar, s.y * 0.34, 0.8 * smoothstep(0.0, 0.5, age))
	var lines: Array = c.lines
	var y := s.y - bar - s.y * 0.105 - 62.0 * (lines.size() - 1)
	for i in lines.size():
		var k := smoothstep(0.25 * i, 0.25 * i + 0.4, age)
		_key_and_word(Vector2(s.x * 0.5, y + 62.0 * i), lines[i][0], lines[i][1], lines[i][2] if lines[i].size() > 2 else "", 0.0, f.tint, k, 50 if i == 0 else 30)
	_centred(UiStyle.font(0.2, 1), c.under, Vector2(s.x * 0.5, s.y - bar - s.y * 0.105 + UiStyle.px(46)), 24, Color(UiStyle.TEXT, smoothstep(0.5, 0.9, age)))


## [Hold] [the key] WORD, centred on `at` (the words' baseline). `down` 0..1: how far the key is pressed; it lights as it goes.
func _key_and_word(at: Vector2, action: String, word: String, before: String, down: float, col: Color, k: float, size_: int) -> void:
	var pad := PlayerInput.using_pad()
	var name_ := PlayerInput.short_name(action, "pad" if pad else "key")
	var big := UiStyle.font(0.8, 5)
	var fs := UiStyle.px(size_)
	var kf := UiStyle.font(0.8, 0)
	var ks := int(fs * 0.72)
	var word_w := big.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - 5.0
	var key_h := fs * 1.18
	var key_w := maxf(kf.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x + fs * 0.6, key_h)
	var hf := UiStyle.font(0.3, 1)
	var hs := int(fs * 0.6)
	var hold_w := hf.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x + fs * 0.35 if before != "" else 0.0
	var x := at.x - (hold_w + key_w + fs * 0.45 + word_w) * 0.5
	if before != "":
		_glass.draw_string(hf, Vector2(x, at.y - fs * 0.06), before, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(UiStyle.TEXT, 0.9 * k))
		x += hold_w
	# The cap stands on its base and sinks onto it.
	var deep := fs * 0.13
	var top := Rect2(x, at.y - fs * 0.95 + deep * down, key_w, key_h)
	var round_ := int(key_h * (0.5 if pad else 0.2))
	_box(Rect2(x, at.y - fs * 0.95 + deep, key_w, key_h), round_, Color(0.02, 0.04, 0.07, 0.95 * k), Color(col, 0.45 * k), 2)
	if down > 0.0:
		_box(top.grow(7.0 * down), round_ + 7, Color(col, 0.28 * down * k), Color(col, 0.0), 0)
	_box(top, round_, Color(Color(0.1, 0.14, 0.2).lerp(col, 0.9 * down), k), Color(col.lerp(Color.WHITE, 0.4), k), 2)
	var nw := kf.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x
	_glass.draw_string(kf, Vector2(x + (key_w - nw) * 0.5, top.position.y + key_h * 0.5 + ks * 0.36), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, ks,
		Color(UiStyle.INK if down > 0.4 else Color.WHITE, k))
	x += key_w + fs * 0.45
	_glass.draw_string_outline(big, Vector2(x, at.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.5 * k))
	_glass.draw_string(big, Vector2(x, at.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.lerp(Color.WHITE, 0.55), k))


func _box(r: Rect2, round_: int, fill: Color, edge: Color, w: int) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(w)
	b.set_corner_radius_all(round_)
	b.anti_aliasing = true
	_glass.draw_style_box(b, r)
