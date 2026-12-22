class_name UiStyle
## The game's UI look in one place (GDD 16), shared by the HUD, the menus and the title screen:
## deep ink panels, aether aqua for focus and friendly things, red only for danger, rarity
## colours on loot (always with a second cue: pips on the icon), spaced capitals for headings.

const INK := Color(0.03, 0.05, 0.085)
const PANEL := Color(0.035, 0.055, 0.09, 0.9)
const AQUA := Color(0.45, 0.9, 1.0)
const DEEP := Color(0.12, 0.42, 0.62)
const TEXT := Color(0.93, 0.95, 0.98)
const DIM := Color(0.68, 0.74, 0.82)
const FAINT := Color(0.5, 0.56, 0.64)
const GOLD := Color(1.0, 0.82, 0.4)
const DANGER := Color(1.0, 0.38, 0.32)
const GAIN := Color(0.45, 0.95, 0.55)
const LOSS := Color(1.0, 0.55, 0.45)
const HP_OK := Color(0.4, 0.88, 0.5)
const HP_LOW := Color(1.0, 0.72, 0.25)
const MP := Color(0.35, 0.68, 1.0)
const XP := Color(1.0, 0.82, 0.4)
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Mythic"]

## The UI is laid out on a 1600 x 900 canvas pinned to the top-left; the window may be wider or taller
## (stretch aspect "expand"). Menus add this offset so they sit in the middle of any window shape.
const DESIGN_SIZE := Vector2(1600, 900)

static var _fonts := {}


static func canvas_offset(visible_size: Vector2) -> Vector2:
	return ((visible_size - DESIGN_SIZE) * 0.5).max(Vector2.ZERO)


## The default font, bolder and letter-spaced (cached).
static func font(embolden: float = 0.0, spacing: int = 0) -> FontVariation:
	var key := "%.2f/%d" % [embolden, spacing]
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = embolden
		f.spacing_glyph = spacing
		_fonts[key] = f
	return _fonts[key]


static func heading_font() -> FontVariation:
	return font(0.35, 4)


## Step 387: the Text size option. Every 2D text size goes through px(); at Normal it returns the size unchanged.
static func text_scale() -> float:
	return GameSettings.TEXT_SCALES[int(GameSettings.get_value("text_size"))]


static func px(size: int) -> int:
	return roundi(size * text_scale())


## How far a distance that holds text of `size` pixels has grown (0 at Normal).
static func grown(size: float) -> float:
	return roundf(size * (text_scale() - 1.0))


## Sets a text size that follows the option: the Normal size is kept on the node, so rescale() can redo it.
static func font_size(c: Control, size: int, item: String = "font_size") -> void:
	var sizes: Dictionary = c.get_meta("text_sizes", {})
	sizes[item] = size
	c.set_meta("text_sizes", sizes)
	c.add_theme_font_size_override(item, px(size))


static func rich_size(rt: RichTextLabel, size: int) -> void:
	font_size(rt, size, "normal_font_size")
	font_size(rt, size, "bold_font_size")


## Text already on screen under `root` takes the size now chosen.
static func rescale(root: Node) -> void:
	if root is Control and root.has_meta("text_sizes"):
		var sizes: Dictionary = root.get_meta("text_sizes")
		for item in sizes:
			(root as Control).add_theme_font_size_override(item, px(sizes[item]))
	for c in root.get_children(true):
		rescale(c)


static func label(parent: Node, text: String, size: int, color: Color = TEXT, f: Font = null, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	font_size(l, size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", f if f else font(0.12, 1))
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(INK, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l


## An ink panel: rounded, a thin edge, an optional accent stripe on the left.
static func panel(bg: Color = PANEL, edge: Color = Color(AQUA, 0.25), accent: Color = Color(0, 0, 0, 0),
		radius: int = 6, margin: int = 14) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = edge
	st.set_border_width_all(1)
	if accent.a > 0.0:
		st.border_color = accent
		st.border_width_left = 3
		st.border_width_top = 0
		st.border_width_right = 0
		st.border_width_bottom = 0
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(margin)
	st.shadow_color = Color(0, 0, 0, 0.3)
	st.shadow_size = 8
	return st


## A keycap (keyboard) or a round pad button with its label: the same look everywhere.
static func keycap(text: String, round_cap: bool = false, size: int = 14) -> PanelContainer:
	var cap := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 1, 1, 0.1)
	st.border_color = Color(1, 1, 1, 0.55)
	st.set_border_width_all(1)
	st.border_width_bottom = 2
	st.set_corner_radius_all(12 if round_cap else 4)
	st.content_margin_left = 7
	st.content_margin_right = 7
	st.content_margin_top = 0
	st.content_margin_bottom = 1
	cap.add_theme_stylebox_override("panel", st)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label(cap, text, size, Color(1, 1, 1, 0.92), font(0.3, 1))
	return cap


## A row of hints: [[key, what], ...] as keycaps and dim words.
static func hints(box: HBoxContainer, list: Array, pad: bool) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for pair in list:
		box.add_child(keycap(pair[0], pad and String(pair[0]).length() == 1))
		var l := label(box, String(pair[1]) + "  ", 15, Color(DIM, 0.85))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## A horizontal line fading out to the right (or to the left with flip).
static func fade_line(width: float, c: Color, flip: bool = false, height: float = 2.0) -> TextureRect:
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
	r.custom_minimum_size = Vector2(width, height)
	r.size = Vector2(width, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The signal colours, by the player's Colorblind setting (SignalPalette). The constants above are
## the Off values; read these wherever the colour means something.
static func danger() -> Color:
	return SignalPalette.get_color("danger")


static func safe() -> Color:
	return SignalPalette.get_color("safe")


static func gain() -> Color:
	return SignalPalette.get_color("gain")


static func loss() -> Color:
	return SignalPalette.get_color("loss")


## The compass's N: a bold gold, never the danger colour, in every mode.
static func north() -> Color:
	return SignalPalette.get_color("north")


static func rarity_color(r: int) -> Color:
	return SignalPalette.rarity(r)


## HP colour by how full the bar is: green, amber under half, danger red under a quarter.
static func hp_color(frac: float) -> Color:
	if frac <= 0.25:
		return danger()
	if frac <= 0.5:
		return SignalPalette.get_color("hp_low")
	return SignalPalette.get_color("hp_ok")


## BBCode for a signed change: green gains, coral losses (with the sign, so it never relies on
## colour alone). `lower_better` flips which way is good.
static func delta_bb(v: float, lower_better: bool = false, suffix: String = "") -> String:
	var r := roundi(v)
	if r == 0:
		return "[color=#%s]±0%s[/color]" % [FAINT.to_html(false), suffix]
	var good := (r > 0) != lower_better
	return "[color=#%s]%+d%s[/color]" % [(gain() if good else loss()).to_html(false), r, suffix]


static func hex(c: Color) -> String:
	return c.to_html(false)
