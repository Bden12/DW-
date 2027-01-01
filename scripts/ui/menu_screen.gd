class_name MenuScreen
extends CanvasLayer
## The game's list menu: the bag, the shops, the Shardkeeper, the Forge, the shrines (GDD 16).
## Keyboard, mouse and gamepad all work through Godot's ui_* actions (arrows/D-pad, Enter/A,
## Esc/B). The game pauses while it's open. Each page is built by a Callable returning entries:
##   {"text": String, "desc": String, "action": Callable (optional), "disabled": bool,
##    "icon": UiIcon kind, "color": Color (rarity / meaning), "pips": rarity pips,
##    "tag": short right-hand text (a price, a count, READY), "equipped": bool (an EQUIPPED
##    badge; "badge": other badge text, e.g. CURRENT; "locked": a padlock beside the name, "on_lock": Callable run by the X key / pad X, shown as a hint; "on_reacts": the R key / D-pad right opens the Compendium page of the status it applies (Callable(menu)); "on_perks": the P key / pad Select opens the weapon's mastery perk picker (step 154); "on_fav": the F key / pad L3 (favourite weapon slot, C2), shown as a hint; "on_tree": the T key / pad Y opens the row's skill tree (step 575); "chips_off" + "chips_warn": the C key / pad R3 asks, then takes every chip out of the item; "on_sort" + "sort_name": the O key / pad Y cycles the list order, the hint shows the name),
##    "title"/"subtitle": the detail card's header (default: the text),
##    "rich": desc is BBCode, "compare": {stat: change} shown green/coral beside your stats, "compare_label": the card's header over it (default: compared with what you wear),
##    "sections": GearItem.sections(), the card's blocks under small headings; those marked "last" go below the comparison (step 368),
##    "danger": bool (red: it destroys or erases something),
##    "header": true: a heading over a group of rows (GameMenus.header_row); the cursor steps over it}
## Layout: a header (where you are, your gold/shards/bag), the list, and a detail card for the
## focused entry. With `hero` set (the bag) a character column shows your creature turning
## slowly in its gear, its vitals and a stat grid that previews the focused gear's changes.

signal closed

## -> Array of [icon, text] (or a String), shown top right: gold, shards, bag space.
var footer: Callable
## The player whose character column to show (the bag); null for shops and shrines.
var hero: PlayerController
## Someone who is talking to you (step 458, GameMenus.talk): a person's model id. The character column shows them instead.
var speaker: StringName = &""
var _stack: Array = []        # [{"title", "subtitle", "build", "focus"}]
var _entries: Array = []
var _dim: ColorRect
var _panel: PanelContainer
var _crumb: Label
var _title: Label
var _subtitle: Label
var _money: HBoxContainer
var _hero_col: VBoxContainer
var _viewport: SubViewport
var _model_pivot: Node3D
var _model_key := ""
var _hero_name: Label
var _plate: MeshInstance3D   # the disc your creature stands on
var _hero_line: Label
var _hp_bar: ProgressBar
var _mp_bar: ProgressBar
var _stat_grid: GridContainer
var _stat_cells := {}         # stat name -> [value Label, change Label]
var _list: MenuList
## Step 688 (the owner's pick C): a page with "paper" rows of columns shows your creature large with its
## worn gear round it; its card is one press away (RT or V) and stands where the creature was.
var _paper := 0
var _full_card := false
var _slots: Control
var _slot_of := {}              ## "weapon" / "core" / "board" / "relic1" / "relic2" -> GearSlot
var _info_box: ScrollContainer
var _info: RichTextLabel
var _preview: GearItem          ## the focused weapon or armor your creature is trying
var _preview_wait := 0.0
var _held_preview: GearItem     ## what the model holds in its place, if anything
var _thumbs: GearThumbs
var _stage_on := false      ## step 694: the Evolution Shrine's layout: the form huge, its rows along the bottom
var _now_box: VBoxContainer   ## your form as it is, small in the corner of the stage
var _now_view: FormView
var _scroll: ScrollContainer
var _card: PanelContainer
var _card_icon: UiIcon
var _card_title: Label
var _card_sub: Label
var _detail: RichTextLabel
var _detail_scroll: ScrollContainer
var _gear_card: GearCard   ## step 686: stands in for the icon, title and text on a piece of gear
## False on the title screen, where the world behind keeps running (the Compendium opens there).
var pauses_tree := true
var _status: Label
var _hints: HBoxContainer
var _status_time := 0.0
var _scroller := MenuScroll.new()
var _trigger_down := {}   ## trigger axis -> true while past the threshold
## Off while a page is being (re)built, so its first focus doesn't tick.
var _ready_for_sound := false
var _new_held: GearItem   ## step 377: the NEW piece under the cursor; its badge stays until the cursor leaves
var _capture := Callable()   ## step 376: a row waiting for a new binding takes every input
var _capture_age := 0.0
var _hold_nav := false       ## the input just bound may still be held: no list movement until it is let go
var _stick_x := 0            ## the left stick's last left / right, so one push is one step
const CAPTURE_SECONDS := 8.0
## Step 473: a lesson pointing the way. (entries) -> {"row": the row that leads on, or -1, "line": words for the foot}, or {}.
## The row gets a gold arrow and frame; every other row still works.
var pointer := Callable()
var covered := false          ## a TipBox lies over the menu: it hears nothing
var _point_line := ""

const PANEL_RECT := Rect2(110, 48, 1380, 804)
const STATS := ["ATK", "HP", "MP", "STR", "DEF", "SPI", "WIS", "SPD"]
## The yes / no question (ask) is a small centred box with no card or character column.
var _compact := false
var _book: CompendiumBook   ## step 692: the Compendium's own layout, on pages that carry one
var _view: Control   ## step 255: a page's own view (the tree map) in place of the list, or null
## Step 674: a `full` page's view fills the screen behind a cleared panel (the ascendancy). It outlives a rebuild of its page
## (`set_entries`) and stays as the picture behind a question asked from it.
var _full_view: Control
var _opening: Tween
var _full_page = null
var _full := false
var _plain_panel: StyleBox
var _plain_card: StyleBox
const FULL_RECT := Rect2(36, 18, 1528, 866)
const FULL_CARD := Vector2(328, 520)
var _sequence: EvolutionSequence
var _rule: Control
var _portrait: Control
var _card_rule: Control


func _ready() -> void:
	PlayerInput.ensure_ui_pad()
	PlayerInput.watch_device(_on_device_changed)
	get_viewport().size_changed.connect(_on_viewport_resized)
	add_to_group(GameSettings.TEXT_GROUP)
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_panel = PanelContainer.new()
	_panel.position = _panel_rect().position
	_panel.custom_minimum_size = PANEL_RECT.size
	_panel.size = PANEL_RECT.size
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.03, 0.045, 0.075, 0.96), Color(UiStyle.AQUA, 0.35), Color(0, 0, 0, 0), 10, 22))
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	# Header: where you are (breadcrumb, title, a line of flavour) and your purse.
	var head := HBoxContainer.new()
	v.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	_crumb = UiStyle.label(titles, "", 14, UiStyle.AQUA, UiStyle.font(0.3, 4))
	_title = UiStyle.label(titles, "", 32, UiStyle.TEXT, UiStyle.font(0.45, 2))
	_subtitle = UiStyle.label(titles, "", 16, UiStyle.DIM)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.custom_minimum_size = Vector2(820, 0)
	_money = HBoxContainer.new()
	_money.add_theme_constant_override("separation", 18)
	_money.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(_money)
	_rule = UiStyle.fade_line(1330, Color(UiStyle.AQUA, 0.5))
	v.add_child(_rule)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	v.add_child(body)
	_build_hero(body)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(500, 0)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Pad/keyboard focus moves must scroll the focused row into view (the last visible row
	# used to stay put when you pressed Down).
	_scroll.follow_focus = true
	body.add_child(_scroll)
	_list = MenuList.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	_build_card(body)
	_thumbs = GearThumbs.new()
	add_child(_thumbs)
	var foot := HBoxContainer.new()
	v.add_child(foot)
	_status = UiStyle.label(foot, "", 18, UiStyle.GOLD, UiStyle.font(0.3, 1))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long message wraps, it never widens the panel
	_hints = HBoxContainer.new()
	_hints.add_theme_constant_override("separation", 6)
	_hints.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # key boxes keep their size beside a wrapped message
	foot.add_child(_hints)
	_size_columns()
	hide()


## Step 387: the Text size option changed: restyle what is on screen and give the columns their room.
func apply_text_size() -> void:
	UiStyle.rescale(self)
	_size_columns()
	if visible:
		refresh.call_deferred()   # often called from a row of the page being rebuilt


## The line under the card's title is what keeps the card from getting narrower: on a page whose view needs the room ("slim", step 701) it is short.
func _size_rule() -> void:
	var slim: bool = not _stack.is_empty() and _stack[-1].get("slim", false)
	_card_rule.custom_minimum_size.x = FULL_CARD.x - 40.0 if _full else (300.0 if slim else 420.0 - UiStyle.grown(267.0))


func _size_columns() -> void:
	_portrait.custom_minimum_size.y = (360.0 - UiStyle.grown(40.0)) if _paper > 0 else (300.0 - UiStyle.grown(133.0))
	_stat_grid.add_theme_constant_override("h_separation", 8 if UiStyle.text_scale() <= 1.0 else 4)
	_size_rule()
	var wraps := UiStyle.text_scale() > 1.0
	_hero_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	_hero_line.custom_minimum_size.x = 290.0 if wraps else 0.0
	if not _compact:
		_subtitle.custom_minimum_size.x = _subtitle_width()
	_list_width()


## Narrower with bigger text, so the purse beside it still fits.
func _subtitle_width() -> float:
	return 820.0 - UiStyle.grown(400.0)


## How much a wide page's list widens at twice the text size (CompendiumBB sizes its tables to what is left).
const WIDE_GROWS := 400.0


## The row list widens with the text, so names are not cut off beside their badges.
func _list_width() -> void:
	if _compact:
		return
	if _paper > 0:
		_scroll.custom_minimum_size.x = 500.0
		return
	var wide: bool = not _stack.is_empty() and _stack[-1].get("wide", false)
	_scroll.custom_minimum_size.x = 400.0 + UiStyle.grown(WIDE_GROWS) if wide else 500.0 + UiStyle.grown(270.0)


## The air and the two lamps a creature is shown in (the hero column, the bestiary's viewer). `lamps` is what the lamps hang from.
static func light_stage(vp: SubViewport, lamps: Node) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.78)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.4
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -40, 0)
	key.light_color = Color(1.0, 0.9, 0.76)
	key.light_energy = 1.6
	lamps.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_color = Color(0.5, 0.85, 1.0)
	rim.light_energy = 1.1
	lamps.add_child(rim)


static func plate_material() -> StandardMaterial3D:
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.08, 0.16, 0.22)
	pm.emission_enabled = true
	pm.emission = UiStyle.AQUA
	pm.emission_energy_multiplier = 0.25
	return pm


func _build_hero(body: HBoxContainer) -> void:
	_hero_col = VBoxContainer.new()
	_hero_col.custom_minimum_size = Vector2(290, 0)
	_hero_col.add_theme_constant_override("separation", 6)
	body.add_child(_hero_col)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.06, 0.1, 0.15, 0.9), Color(UiStyle.AQUA, 0.2), Color(0, 0, 0, 0), 8, 0))
	_hero_col.add_child(frame)
	var vc := SubViewportContainer.new()
	_portrait = vc
	vc.stretch = true
	vc.custom_minimum_size = Vector2(290, 300)
	frame.add_child(vc)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	vc.add_child(_viewport)
	light_stage(_viewport, _viewport)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.05, 4.6)
	cam.rotation_degrees = Vector3(-6, 0, 0)
	_viewport.add_child(cam)
	_model_pivot = Node3D.new()
	_viewport.add_child(_model_pivot)
	_plate = MeshInstance3D.new()
	var plate := _plate
	var disc := CylinderMesh.new()
	disc.top_radius = 0.75
	disc.bottom_radius = 0.8
	disc.height = 0.06
	plate.mesh = disc
	plate.material_override = plate_material()
	plate.position.y = -0.03
	_viewport.add_child(plate)
	_hero_name = UiStyle.label(_hero_col, "", 24, UiStyle.TEXT, UiStyle.font(0.45, 1))
	_hero_line = UiStyle.label(_hero_col, "", 15, UiStyle.DIM)
	_hp_bar = _bar(_hero_col, SignalPalette.get_color("hp_ok"), 10)
	_mp_bar = _bar(_hero_col, UiStyle.MP, 6)
	_build_paper(frame)
	_stat_grid = GridContainer.new()
	_stat_grid.columns = 6
	_stat_grid.add_theme_constant_override("h_separation", 8)
	_stat_grid.add_theme_constant_override("v_separation", 2)
	_hero_col.add_child(_stat_grid)
	for st in STATS:
		UiStyle.label(_stat_grid, st, 14, UiStyle.FAINT, UiStyle.font(0.3, 2))
		var val := UiStyle.label(_stat_grid, "", 16, UiStyle.TEXT, UiStyle.font(0.3, 0))
		val.custom_minimum_size = Vector2(38, 0)
		var ch := UiStyle.label(_stat_grid, "", 14, UiStyle.gain(), UiStyle.font(0.3, 0))
		ch.custom_minimum_size = Vector2(34, 0)
		_stat_cells[st] = [val, ch]
	_info_box = ScrollContainer.new()
	_info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info_box.visible = false
	_hero_col.add_child(_info_box)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.rich_size(_info, 16)
	_info.add_theme_font_override("normal_font", UiStyle.font(0.1, 1))
	_info.add_theme_font_override("bold_font", UiStyle.font(0.45, 1))
	_info_box.add_child(_info)


## The five worn slots, down both sides of the portrait.
func _build_paper(frame: PanelContainer) -> void:
	_slots = Control.new()
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.visible = false
	frame.add_child(_slots)
	for side in 2:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_preset(Control.PRESET_LEFT_WIDE if side == 0 else Control.PRESET_RIGHT_WIDE)
		col.offset_left = 8.0 if side == 0 else -108.0
		col.offset_right = 108.0 if side == 0 else -8.0
		_slots.add_child(col)
		for id in [["weapon", "core", "board"], ["relic1", "relic2"]][side]:
			var slot := GearSlot.make({"weapon": "WEAPON", "core": "CORE", "board": "BOARD", "relic1": "RELIC 1", "relic2": "RELIC 2"}[id])
			col.add_child(slot)
			_slot_of[id] = slot


func _refresh_slots() -> void:
	var p := hero.progress
	var eq := p.equipment
	(_slot_of.weapon as GearSlot).show_slot(eq.weapon, "bag", UiStyle.FAINT)
	(_slot_of.core as GearSlot).show_slot(eq.core, "core", UiStyle.FAINT)
	(_slot_of.board as GearSlot).show_slot(eq.board, "board", UiStyle.FAINT)
	(_slot_of.relic1 as GearSlot).show_slot(null, "relic", UiStyle.GOLD if hero.relic else UiStyle.FAINT)
	(_slot_of.relic2 as GearSlot).show_slot(null, "relic" if RelicDef.slot2_open(p) else "lock", UiStyle.GOLD if hero.relic2 else UiStyle.FAINT)



func _bar(parent: Node, fill: Color, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(290, h)
	var f := StyleBoxFlat.new()
	f.bg_color = fill
	f.set_corner_radius_all(int(h * 0.5))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(int(h * 0.5))
	b.add_theme_stylebox_override("fill", f)
	b.add_theme_stylebox_override("background", bg)
	parent.add_child(b)
	return b


func _build_card(body: HBoxContainer) -> void:
	_card = PanelContainer.new()
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.05, 0.08, 0.12, 0.85), Color(UiStyle.AQUA, 0.15), Color(0, 0, 0, 0), 8, 20))
	body.add_child(_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	_card.add_child(cv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	cv.add_child(top)
	_card_icon = UiIcon.make("none", UiStyle.AQUA, 56)
	top.add_child(_card_icon)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	_card_title = UiStyle.label(tv, "", 22, UiStyle.TEXT, UiStyle.font(0.4, 1))
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_sub = UiStyle.label(tv, "", 14, UiStyle.DIM, UiStyle.font(0.25, 2))
	_card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long subtitle wraps, it never widens the panel
	_card_rule = UiStyle.fade_line(420, Color(UiStyle.AQUA, 0.35))
	cv.add_child(_card_rule)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = true
	_detail.scroll_active = false
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.rich_size(_detail, 18)
	_detail.add_theme_font_override("normal_font", UiStyle.font(0.1, 1))
	_detail.add_theme_font_override("bold_font", UiStyle.font(0.45, 1))
	_detail.add_theme_color_override("default_color", Color(0.88, 0.91, 0.95))
	_detail.add_theme_constant_override("line_separation", 4)
	# Godot 4.4 leaves the gap between table columns out when it fits a table to the page, so every column pushed
	# the table a little past the edge. The columns bring their own gap (CompendiumBB.GAP).
	_detail.add_theme_constant_override("table_h_separation", 0)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A long page (the Compendium's tables) scrolls: Q / E, the right stick, or the wheel over the card.
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.add_child(_detail)
	_gear_card = GearCard.new()
	_gear_card.visible = false
	pages.add_child(_gear_card)
	_detail_scroll.add_child(pages)
	cv.add_child(_detail_scroll)


func is_open() -> bool:
	return visible


## Opens the menu on a first page.
func open(title: String, build: Callable, subtitle: String = "", wide: bool = false, view: Callable = Callable()) -> void:
	_stack.clear()
	show()
	get_tree().paused = pauses_tree
	_hero_col.visible = hero != null or speaker != &""
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	_opening = tw
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16)
	tw.tween_property(_panel, "position:y", _panel_rect().position.y, 0.2).from(_panel_rect().position.y + 14.0)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_dim, "color:a", 0.62, 0.2).from(0.0)
	Sfx.ui("ui_confirm", -10.0)
	push(title, build, subtitle, wide, view)


## `wide` pages (the Compendium) hide the character column and give the detail card the room. `extra` (step 554):
## "full" (step 674) is the accent colour of a page whose view fills the screen, with only the title, the card and the hints over it.
## "typing" is handed every key press first and says whether it used it (a search box); "find" runs on F or the pad's Y.
func push(title: String, build: Callable, subtitle: String = "", wide: bool = false, view: Callable = Callable(), extra: Dictionary = {}) -> void:
	if not _stack.is_empty():
		_stack[-1].focus = _view.focus if _view != null else _focused_index()
	_full_card = false
	_stack.append({"title": title, "subtitle": subtitle, "build": build, "focus": 0, "wide": wide})
	if view.is_valid():
		_stack[-1]["view"] = view
	if _stack.size() > 1 and _stack[-2].has("inherit") and not extra.has("paper"):
		_stack[-1].merge(_stack[-2].inherit)
		_stack[-1]["inherit"] = _stack[-2].inherit
	_stack[-1].merge(extra)
	refresh()
	if _stack.size() > 1:
		create_tween().tween_property(_list, "position:x", 0.0, 0.18).from(18.0)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Step 689: draws the open page as a "paper" page; with `inherit` (the Forge) every page opened from it too.
## `look`: "paper" columns, "slots" the worn gear round your creature, "stats" its numbers, "who" a person's
## model to stand there in its place (step 690), with "who_name" under them.
func dress(look: Dictionary, inherit := true) -> void:
	_stack[-1].merge(look)
	if inherit:
		_stack[-1]["inherit"] = look
	refresh()


## Rebuilds the page with the cursor on row `i`.
func go_to_row(i: int) -> void:
	if _stack.is_empty():
		return
	_stack[-1].focus = i
	refresh(true)
	# The new list has its height a frame later; only then can it scroll all the way.
	if is_inside_tree() and not get_tree().process_frame.is_connected(_reveal_focus):
		get_tree().process_frame.connect(_reveal_focus, CONNECT_ONE_SHOT)


func _reveal_focus() -> void:
	var i := _focused_index()
	if visible and i >= 0 and i < _list.get_child_count():
		_scroll_to_row(_list.get_child(i))


func back() -> void:
	_stack.pop_back()
	_full_card = false
	_pending_focus = -1
	if _stack.is_empty():
		close()
	else:
		# Backing out of a yes / no box returns to the full page it was asked from.
		if _compact:
			_set_compact(false)
			if is_inside_tree():
				get_viewport().gui_release_focus()
		refresh(true)


## The evolution film (GDD 21 V1, step 502): the card falls away and the new form's film plays, about 15 s (two presses skip
## it); then the menu closes and the world's column and ring take over.
func play_evolution(from_form: CreatureFormDef, to_form: CreatureFormDef, coat := Color.WHITE) -> void:
	if _sequence != null:
		return
	_sequence = EvolutionSequence.new(from_form, to_form, coat)
	add_child(_sequence)
	_panel.visible = false
	_sequence.finished.connect(func():
		_sequence.queue_free()
		_sequence = null
		_panel.visible = true
		close())


## Step 253 (V9): the corruption / reroll burst ("reroll", "twist", "none") over the page.
func play_forge(kind: String) -> void:
	add_child(ForgeFlourish.new(kind))


## Step 376: every input goes to `handler(event) -> bool` until it returns true (rebinding a control), so
## nothing moves the menu, closes it or acts in the game meanwhile. It gives up by itself after a few seconds.
func capture(handler: Callable) -> void:
	_capture = handler
	_capture_age = 0.0


func is_capturing() -> bool:
	return _capture.is_valid()


func _end_capture() -> void:
	_capture = Callable()
	_hold_nav = true
	refresh()


func close() -> void:
	_capture = Callable()
	_hold_nav = false
	_new_held = null
	if _compact:
		_set_compact(false)
	_stack.clear()
	_pending_focus = -1
	_shown_page = null
	_preview = null
	_set_stage(false)
	_set_paper(0)
	if _view == _full_view:
		_view = null
	_drop_full()
	_set_full({})
	_set_book({})
	hide()
	hero = null
	speaker = &""
	_model_key = ""
	for c in _model_pivot.get_children():
		c.queue_free()
	if pauses_tree:
		get_tree().paused = false
	closed.emit()


## A small yes / no question (e.g. "Enter the Drowned Spire?"). The cursor starts on "yes".
## Asked from an open page, either answer (or Esc / B) returns to that page; asked with no menu
## open, "no", Esc / B or the menu button just close it.
func ask(title: String, subtitle: String, yes_text: String, no_text: String, on_yes: Callable) -> void:
	# Asked from an open page (bag, shop, sockets...): the question sits on top of that page and
	# either answer returns to it, rebuilt, with the cursor where it was. Only a question asked with
	# no menu open (a dungeon door, the trader) closes the menu afterwards.
	if visible and not _stack.is_empty() and not _compact:
		var depth := _stack.size()
		_set_compact(true)
		push(title, func(): return [
			{"text": yes_text, "desc": "", "action": func():
				_end_ask(depth)
				on_yes.call()
				if visible and not _compact and not _stack.is_empty():
					refresh()},
			{"text": no_text, "desc": "", "action": func(): _end_ask(depth)},
		], subtitle)
		return
	_set_compact(true)
	open(title, func(): return [
		{"text": yes_text, "desc": "", "action": func():
			close()
			on_yes.call()},
		{"text": no_text, "desc": "", "action": func(): close()},
	], subtitle)


## Leaves a yes / no box asked from a page: back to that page at `depth`, cursor restored.
func _end_ask(depth: int) -> void:
	_set_compact(false)
	while _stack.size() > depth:
		_stack.pop_back()
	if is_inside_tree():
		get_viewport().gui_release_focus()   # so refresh() uses the page's saved cursor
	_pending_focus = -1   # nor a row the box itself was about to focus
	refresh()


## The yes / no question is a small box; every other page uses the full panel.
func _set_compact(on: bool) -> void:
	_compact = on
	var r := _panel_rect()
	_panel.custom_minimum_size = r.size
	_panel.size = r.size
	_panel.position = r.position
	_card.visible = not on
	_rule.visible = not on
	_subtitle.custom_minimum_size = Vector2(560, 0) if on else Vector2(_subtitle_width(), 0)
	_scroll.custom_minimum_size = Vector2(560, 104) if on else Vector2(500, 0)
	# A container never shrinks on its own: once the hidden children have settled, take the new size
	# (without this the small box stays as big as the full page on Godot 4.4).
	_fit_panel.call_deferred()


func _fit_panel() -> void:
	var r := _panel_rect()
	_panel.custom_minimum_size = r.size
	_panel.size = r.size


## Where the panel sits (in the 1600 × 900 canvas): the full page, or the small question box.
func _panel_rect() -> Rect2:
	var r := Rect2(490, 330, 620, 0) if _compact else (FULL_RECT if _full or _book != null else PANEL_RECT)
	r.position += UiStyle.canvas_offset(get_viewport().get_visible_rect().size)
	return r


## The window changed shape: keep the open page centred (UiStyle.canvas_offset).
func _on_viewport_resized() -> void:
	if _panel != null and visible:
		_panel.position = _panel_rect().position


func is_asking() -> bool:
	return visible and _compact


## Shows a short feedback line (e.g. "Not enough gold").
func flash(text: String) -> void:
	_status.text = text
	_status_time = maxf(3.0, text.length() * 0.05)   # a long one (skipped loadout pieces) stays to be read
	_status.modulate.a = 1.0


## Rebuilds the top page, keeping the cursor where it was. `restore` (back from a page): the cursor goes
## to the row this page was left on, not the row the closed page had focused (step 354).
func refresh(restore := false) -> void:
	if _stack.is_empty():
		return
	var page: Dictionary = _stack[-1]
	# Step 371 (playtest 4 M3): a rebuild of the same page (a mark, a lock) leaves the list scrolled where it was.
	var same_page := not restore and is_same(page, _shown_page)
	var keep: int = -1 if restore else (_view.focus if _view != null else _focused_index())
	if keep < 0 or (not same_page and not _compact):   # step 473: a new page opens on its own first row, not the last page's
		keep = page.focus
	var keep_scroll: int = _scroll.scroll_vertical if same_page else 0
	_shown_page = page
	_crumb.text = "  ›  ".join(_stack.slice(0, _stack.size() - 1).map(func(p): return String(p.title).to_upper()))
	_crumb.visible = _stack.size() > 1
	var wide: bool = page.get("wide", false)
	if _view != null and _view == _full_view:
		_view = null   # not thrown away: it is the same page again, or the picture behind a question
	if _full_view != null and not _compact and not is_same(page, _full_page):
		_drop_full()
	if _book != null and (_compact or page.get("book") != _book):
		_set_book({})   # before the next page sizes its own columns
	_set_full(page)
	_size_rule()
	_hero_col.visible = (hero != null or speaker != &"") and not wide
	_set_paper(int(page.get("paper", 0)) if hero != null and is_instance_valid(hero) and speaker == &"" and not _compact else 0)
	if page.get("bare", false):   # step 691: a view with its own help panel
		_card.visible = false
	_set_stage(page.get("stage", false) and hero != null and is_instance_valid(hero) and not _compact)
	_slots.visible = _paper > 0 and page.get("slots", true)
	_list_width()
	_set_book(page)
	_title.text = page.title
	_subtitle.text = page.subtitle
	_subtitle.visible = page.subtitle != ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_preview = null
	_list.columns = STAGE_TILES if _stage_on else (1 if UiStyle.text_scale() > 1.2 else maxi(_paper, 1))
	_entries = page.build.call()
	# Step 701: a view that can take new entries stays through a rebuild of its own page, so it can show what changed.
	if _view != null and same_page and page.has("view") and _view.has_method("set_entries"):
		_refresh_money()
		_refresh_hero()
		_view.set_entries(_entries, keep)
		_show_detail(_view.focus)
		return
	if _view != null:
		_view.queue_free()
		_view.get_parent().remove_child(_view)
		_view = null
	_scroll.visible = not page.has("view")
	if page.has("view"):   # step 255: the page draws itself (the tree map); entries keep driving the card
		_pending_focus = -1   # no list row is headed for focus on a view page
		_refresh_money()
		_refresh_hero()
		_show_view(page, keep)
		return
	for i in _entries.size():
		_list.add_child(_make_row(_entries[i], i))
		if _entries[i].get("header", false):
			_list.get_child(i).set_meta("header", true)
		elif (_paper > 0 and _entries[i].get("span", false)) or (_stage_on and not _entries[i].has("model")):
			_list.get_child(i).set_meta("span", true)
	if _paper > 0 or _stage_on:
		_list.wire()
	if _book != null:
		_book.rows(self)
	_refresh_money()
	_refresh_hero()
	if _list.get_child_count() > 0:
		var i := _selectable(keep, 1)
		_ready_for_sound = false
		_pending_focus = i
		if same_page:
			_scroll.scroll_vertical = keep_scroll
			_keep_scroll.call_deferred(keep_scroll)
		_focus_later.call_deferred(_list.get_child(i))
		_show_detail(i)
	else:
		_show_detail(-1)
	_refresh_hints()
	_point()


func _point() -> void:
	var to: Dictionary = pointer.call(_entries) if pointer.is_valid() and not _compact else {}
	_point_line = to.get("line", "")
	if _status_time <= 0.0:
		_status.text = _point_line
		_status.modulate.a = 1.0
	var i: int = to.get("row", -1)
	if i < 0 or i >= _list.get_child_count():
		return
	var b := _list.get_child(i) as Control
	var arrow := UiStyle.label(b.get_child(0), "▶", 20, UiStyle.GOLD)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.get_child(0).move_child(arrow, 0)
	var frame := Panel.new()
	frame.name = "Pointed"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.GOLD, 0.1), UiStyle.GOLD, Color(0, 0, 0, 0), 5, 0))
	b.add_child(frame)
	var tw := b.create_tween().set_loops()
	tw.tween_property(frame, "modulate:a", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(frame, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## A view is any Control with `focus`, `handle_input(event) -> bool` and the signals `focused(i)` and
## `chosen(i)`, made by the page's `view` Callable from (entries, focus). It sits where the list was.
func _show_view(page: Dictionary, keep: int) -> void:
	if is_inside_tree():
		get_viewport().gui_release_focus()
	var at := clampi(keep, 0, maxi(_entries.size() - 1, 0))
	if _full and _full_view != null:
		_view = _full_view
		_view.set_entries(_entries, at)
		_show_detail(_view.focus)
		return
	_view = page.view.call(_entries, at)
	if _full:
		_full_view = _view
		_full_page = page
		add_child(_view)
		move_child(_view, _panel.get_index())
	else:
		var body := _scroll.get_parent()
		body.add_child(_view)
		body.move_child(_view, _scroll.get_index() + 1)
	_view.focused.connect(func(i: int):
		_show_detail(i)
		if _scroller.tick_ok(Time.get_ticks_msec()):
			Sfx.ui("ui_move", -10.0))
	_view.chosen.connect(func(i: int):
		if i < 0 or i >= _entries.size():
			return
		var e: Dictionary = _entries[i]
		var act: Callable = e.get("action", Callable())
		if e.get("disabled", false) or not act.is_valid():
			Sfx.ui("ui_back", -10.0)
			return
		_run(act))
	_show_detail(_view.focus)


## Clears the panel for a full page, or gives it its look back.
func _set_full(page: Dictionary) -> void:
	var on: bool = page.has("full")
	if on == _full:
		return
	_full = on
	if _opening != null and _opening.is_valid():   # still sliding to the plain page's place
		_opening.kill()
		_panel.modulate.a = 1.0
		_dim.color.a = 0.62
	if _plain_panel == null:
		_plain_panel = _panel.get_theme_stylebox("panel")
		_plain_card = _card.get_theme_stylebox("panel")
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if on else _plain_panel)
	_card.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.025, 0.022, 0.035, 0.82), Color(page.full, 0.45), Color(0, 0, 0, 0), 4, 18) if on else _plain_card)
	_card.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END if on else Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if on else Control.SIZE_EXPAND_FILL
	_card.custom_minimum_size = FULL_CARD if on else Vector2.ZERO
	_size_rule()
	_crumb.add_theme_color_override("font_color", page.full if on else UiStyle.AQUA)
	_rule.modulate.a = 0.0 if on else 1.0
	_money.visible = not on
	if not _compact:
		_panel.position = _panel_rect().position
		_fit_panel()
		_fit_panel.call_deferred()


func _set_book(page: Dictionary) -> void:
	var next: CompendiumBook = null if _compact else page.get("book")
	if _book != null and _book != next:
		var old := _book
		_book = null
		old.leave(self)
	_book = next
	if _book != null:
		_book.apply(self)


func _drop_full() -> void:
	if _full_view != null:
		_full_view.queue_free()
		remove_child(_full_view)
	_full_view = null
	_full_page = null


## The row the cursor may stand on nearest to `i` (clamped): `i` itself, or past a header in direction `dir`,
## or the other way when only headers are left there.
func _selectable(i: int, dir: int) -> int:
	var at := clampi(i, 0, _entries.size() - 1)
	for d in [dir, -dir]:
		var j := at
		while d != 0 and j >= 0 and j < _entries.size():
			if not _entries[j].get("header", false):
				return j
			j += d
	return at


## A group heading (step 361): icon, spaced capitals, the count and a rule. Never focused or clicked.
func _make_header(e: Dictionary) -> Control:
	if e.has("meter"):
		return _make_meter(e)
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 34)
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = e.get("color", UiStyle.AQUA)
	var icon := UiIcon.make(e.get("icon", "bag"), col, 24, e.get("pips", 0))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	for l in [UiStyle.label(h, String(e.text).to_upper(), 15, col, UiStyle.heading_font()),
			UiStyle.label(h, e.get("tag", ""), 15, UiStyle.DIM, UiStyle.font(0.25, 1))]:
		l.size_flags_vertical = Control.SIZE_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var line := UiStyle.fade_line(40.0, Color(col, 0.5))
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(line)
	return h


## A heading with a bar under it (the Forge's fodder): `meter` is [have, need]; the words say the numbers.
func _make_meter(e: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(0, 44)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.label(v, e.text, 14, UiStyle.AQUA, UiStyle.heading_font())
	var bar := _bar(v, UiStyle.GOLD, 10)
	bar.custom_minimum_size.x = 0.0
	bar.max_value = maxf(e.meter[1], 1.0)
	bar.value = e.meter[0]
	return v


func _make_row(e: Dictionary, i: int) -> Control:
	if e.get("header", false):
		return _make_header(e)
	if _stage_on and e.has("model"):
		return _make_tile(e, i)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	var tile: GearItem = e.get("gear") if _paper > 0 else null
	b.custom_minimum_size = Vector2(0, 58 if tile else 46)
	var empty: StyleBox = StyleBoxEmpty.new()
	if _paper > 0:   # each cell is its own plate, so two columns read as two
		empty = UiStyle.panel(Color(0.07, 0.12, 0.21, 0.9), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 5, 0)
	var lit := StyleBoxFlat.new()
	var accent: Color = UiStyle.danger() if e.get("danger", false) else UiStyle.AQUA
	lit.bg_color = Color(accent, 0.13)
	lit.border_color = accent
	lit.border_width_left = 3
	lit.set_corner_radius_all(4)
	var hov := lit.duplicate()
	hov.bg_color = Color(accent, 0.07)
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("disabled", empty)
	if e.get("picked", false):   # step 689: chosen as fodder: an amber edge here, a tick in the tag
		var amber := UiStyle.panel(Color(UiStyle.GOLD, 0.16), UiStyle.GOLD, Color(0, 0, 0, 0), 5, 0)
		amber.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", amber)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var disabled: bool = e.get("disabled", false)
	var col: Color = e.get("color", UiStyle.TEXT)
	if e.get("danger", false):
		col = UiStyle.danger()
	if disabled:
		col = col.lerp(UiStyle.FAINT, 0.65)
	var kind: String = e.get("icon", "")
	if tile:
		_thumb(h, tile, kind, col, e.get("pips", 0))
	elif kind != "":
		var icon := UiIcon.make(kind, e.icon_color if e.has("icon_color") else col if e.has("color") or e.get("danger", false) else UiStyle.AQUA.lerp(UiStyle.FAINT, 0.6 if disabled else 0.0), 32, e.get("pips", 0))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
	var into: BoxContainer = h
	if tile:   # two lines: the name, then its diamonds and rarity in words
		into = VBoxContainer.new()
		into.add_theme_constant_override("separation", 0)
		into.alignment = BoxContainer.ALIGNMENT_CENTER
		into.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		into.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(into)
	var shown: String = e.text
	if tile and shown.begins_with(Enums.RARITY_NAMES[tile.rarity] + " "):
		shown = shown.trim_prefix(Enums.RARITY_NAMES[tile.rarity] + " ")
	var name_l := UiStyle.label(into, shown, 17 if tile else 19, col, UiStyle.font(0.22, 1))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var badges: HBoxContainer = h   # on a two-line tile the badges sit under the name, which keeps its width
	if tile:
		var marks := HBoxContainer.new()
		marks.add_theme_constant_override("separation", 6)
		badges = marks
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.add_child(GearMarks.make(GearMarks.Kind.PIPS, tile.rarity + 1, col))
		UiStyle.label(marks, UiStyle.RARITY_NAMES[tile.rarity], 12, UiStyle.DIM, UiStyle.font(0.25, 1))
		into.add_child(marks)
	if e.get("locked", false):   # a padlock beside the name (shape, not colour, says it)
		var pad := UiIcon.make("lock", UiStyle.GOLD, 22)
		pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pad)
	var badge_text: String = e.get("badge", "EQUIPPED" if e.get("equipped", false) else "")
	if badge_text != "":
		_badge(badges, badge_text, UiStyle.AQUA)
	var piece: GearItem = e.get("new_of")
	if piece != null and (piece.is_new or piece == _new_held):
		b.set_meta("new_badge", _badge(badges, "NEW", UiStyle.GOLD))
	var tag: String = e.get("tag", "")
	if tag != "":
		var t := UiStyle.label(h, tag, 16, e.get("tag_color", UiStyle.DIM if not disabled else UiStyle.FAINT), UiStyle.font(0.25, 1))
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.focus_entered.connect(func():
		_pending_focus = -1   # focus has really landed: it, not a pending row, is the cursor now
		_show_detail(i)
		_scroll_to_row.call_deferred(b)
		if _ready_for_sound and _scroller.tick_ok(Time.get_ticks_msec()):
			Sfx.ui("ui_move", -10.0))
	b.mouse_entered.connect(func(): b.grab_focus())
	var action: Callable = e.get("action", Callable())
	if action.is_valid():
		b.pressed.connect(func(): _run(action))
	return b


## A gear row's picture: the icon, and over it the weapon's own render once it is drawn.
func _thumb(h: HBoxContainer, g: GearItem, kind: String, col: Color, pips: int) -> void:
	var bar := ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(4, 40)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var box := Control.new()
	box.custom_minimum_size = Vector2(52, 52)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(box)
	var icon := UiIcon.make(kind, col, 36, pips)
	icon.position = Vector2(8, 8)
	icon.size = Vector2(36, 36)
	box.add_child(icon)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	_thumbs.ask(g, pic)


## A boxed word on a row (EQUIPPED, MARKED, NEW).
func _badge(h: HBoxContainer, text: String, color: Color) -> PanelContainer:
	var badge := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(color, 0.18)
	bs.border_color = Color(color, 0.7)
	bs.set_border_width_all(1)
	bs.set_corner_radius_all(3)
	bs.content_margin_left = 6
	bs.content_margin_right = 6
	badge.add_theme_stylebox_override("panel", bs)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.label(badge, text, 11, color, UiStyle.font(0.4, 2))
	h.add_child(badge)
	return badge


## Step 377: highlighting a gear row clears its NEW for good. The badge on the row under the cursor stays
## until the cursor moves off it, so it can be read; nothing is rebuilt.
func _see_new(i: int) -> void:
	var piece: GearItem = _entries[i].get("new_of") if i >= 0 and i < _entries.size() else null
	if piece != null and piece.is_new:
		piece.is_new = false
		_new_held = piece
	elif piece != _new_held:
		_new_held = null
	for j in mini(_list.get_child_count(), _entries.size()):
		var row := _list.get_child(j)
		if row.has_meta("new_badge"):
			var other: GearItem = _entries[j].new_of
			(row.get_meta("new_badge") as Control).visible = other.is_new or other == _new_held


var _hint_focus := -1
var _pending_focus := -1   ## step 371: the row a rebuild is about to focus (focus is deferred)
var _shown_page = null     ## the page dictionary the list shows, to tell a rebuild from a new page


func _show_detail(i: int) -> void:
	_refresh_hints(i)
	_see_new(i)
	if i < 0 or i >= _entries.size():
		_card_icon.set_look("none", UiStyle.AQUA)
		_card_title.text = ""
		_card_sub.text = ""
		_detail.text = ""
		_show_gear_card({}, "")
		_show_compare({})
		return
	var e: Dictionary = _entries[i]
	var col: Color = UiStyle.danger() if e.get("danger", false) else e.get("color", UiStyle.TEXT)
	_card_icon.visible = e.get("icon", "") != ""
	_card_icon.set_look(e.get("icon", "none"), e.icon_color if e.has("icon_color") else col if e.has("color") or e.get("danger", false) else UiStyle.AQUA, e.get("pips", 0))
	_card_title.text = e.get("title", String(e.text).strip_edges())
	_card_title.add_theme_color_override("font_color", col)
	_card_sub.text = String(e.get("subtitle", "")).to_upper()
	_card_sub.visible = _card_sub.text != ""
	var desc: String = e.get("desc", "")
	var bb := CompendiumBB.fit(desc) if e.get("rich", false) else desc.replace("[", "[lb]")
	if not e.get("buy", {}).is_empty():
		bb = buy_block_bb(e.buy) + "\n\n" + bb
	if e.get("lead", "") != "":   # step 701: a tree node says what it does first, large, then its price
		bb = ("[font_size=%d]%s[/font_size]\n\n" % [UiStyle.px(21), String(e.lead).replace("[", "[lb]")] + bb).strip_edges()
	var above := bb   # what the page itself says (a price, a LOCKED reason), over a gear card's blocks
	bb = _join_blocks(bb, sections_bb(e.get("sections", []), false))
	var cmp: Dictionary = e.get("compare", {})
	var lines: Array = e.get("compare_lines", [])
	if not lines.is_empty():
		var parts: Array[String] = []
		for r in lines:
			parts.append("[color=#%s]%s[/color]" % [UiStyle.hex(UiStyle.gain() if r.good else UiStyle.loss()), r.text])
		bb += "\n\n[color=#%s]COMPARED WITH WHAT YOU WEAR[/color]\n%s" % [UiStyle.hex(UiStyle.AQUA), "\n".join(parts)]
	elif not cmp.is_empty():
		var parts: Array[String] = []
		for st in STATS:
			if cmp.has(st) and roundi(cmp[st]) != 0:
				parts.append("%s %s" % [st, UiStyle.delta_bb(cmp[st])])
		bb += "\n\n[color=#%s]%s[/color]\n%s" % [UiStyle.hex(UiStyle.AQUA), e.get("compare_label", "COMPARED WITH WHAT YOU WEAR"),
			"  ".join(parts) if not parts.is_empty() else "[color=#%s]no change to your stats[/color]" % UiStyle.hex(UiStyle.FAINT)]
	_detail.text = _join_blocks(bb, sections_bb(e.get("sections", []), true))
	_show_gear_card(e, above)
	_detail_scroll.scroll_vertical = 0
	_show_compare(cmp)
	_show_info(e)
	_show_stage(e)
	if _book != null:
		_book.detail(self, i)


## Step 688: the Bag pages' short answer under your creature (what changes, why it is locked, what the row
## does), and the focused weapon in its hands a moment later.
func _show_info(e: Dictionary) -> void:
	if _paper == 0:
		return
	var g: GearItem = e.get("gear")
	var parts: Array[String] = []
	var desc: String = e.get("desc", "")
	var held: GearItem = _stack[-1].get("hold")
	if g != null:
		if e.get("equipped", false):
			parts.append("[color=#%s]You are wearing this.[/color]" % UiStyle.hex(UiStyle.AQUA))
		if desc != "":
			parts.append(desc.replace("[", "[lb]"))
		for r in e.get("compare_lines", []):
			parts.append("[color=#%s]%s[/color]" % [UiStyle.hex(UiStyle.gain() if r.good else UiStyle.loss()), r.text])
	else:
		parts.append(_detail.text)   # the price, the words, the blocks: whatever the card says
	var key := PlayerInput.pad_text("RT") if PlayerInput.using_pad() else "V"
	if g != null or e.get("rich", false) or _full_card:   # elsewhere the words below are all the card would say
		parts.push_front("[color=#%s]%s: %s[/color]" % [UiStyle.hex(UiStyle.DIM), key, "back" if _full_card else "full card"])
	_info.text = "\n".join(parts)
	_info_box.scroll_vertical = 0
	if held != null:   # the Forge's upgrade page: the piece on the anvil stays in hand
		g = held
	var want: GearItem = g if g != null and GearArt.has_model(g) and not hero.progress.equipment.is_equipped(g) else null
	_preview = want
	_preview_wait = 0.15 if want != _held_preview else 0.0


## The model in the hero column wears what you wear, or the piece being tried on (nothing to do while it already does).
func _wear_armor() -> void:
	var at := _model_pivot.get_child_count() - 1
	if at < 0:
		return
	var m := _model_pivot.get_child(at) as CreatureModel
	if m:
		var eq := hero.progress.equipment
		var tried: ArmorDef = _held_preview.armor if _held_preview != null and not _held_preview.is_weapon() else null
		ArmorShapes.dress(m, _held_preview if tried != null and tried.slot == ArmorDef.Slot.CORE else eq.core,
			_held_preview if tried != null and tried.slot == ArmorDef.Slot.BOARD else eq.board)


## The model in the hero column holds `_preview`, or what you really hold.
func _hold_preview() -> void:
	if hero == null or _model_pivot.get_child_count() == 0 or _model_key.begins_with("who/") or _model_key.begins_with("form/"):
		return
	var m := _model_pivot.get_child(_model_pivot.get_child_count() - 1) as CreatureModel
	if m == null:
		return
	_held_preview = _preview
	_wear_armor()
	var tried: GearItem = _preview if _preview != null and _preview.is_weapon() else null
	var w: WeaponDef = tried.weapon if tried else hero.weapon
	if w == null:
		return
	var shape := func() -> Node3D: return ModelLibrary.item_shape(tried) if tried else hero._held_shape()
	m.hold(shape.call())
	m.hold_off(shape.call() if MoveSets.of(w.family).get("dual", false) else null)


func _set_paper(columns: int) -> void:
	var on := columns > 0
	_paper = columns
	_slots.visible = on
	_info_box.visible = on
	_hp_bar.visible = not on
	_mp_bar.visible = not on
	_card.visible = not _compact and (not on or _full_card)
	if on and _full_card:
		_hero_col.visible = false
	_card.size_flags_horizontal = Control.SIZE_FILL if on else (_card.size_flags_horizontal if _full else Control.SIZE_EXPAND_FILL)
	_card.custom_minimum_size.x = 500.0 if on else (FULL_CARD.x if _full else 0.0)
	var body := _card.get_parent()
	body.move_child(_card, 0 if on else body.get_child_count() - 1)
	_hero_col.custom_minimum_size.x = 500.0 if on else 290.0
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL if on else Control.SIZE_FILL
	_size_hero()


func _size_hero() -> void:
	var w := 500.0 if _paper > 0 else 290.0
	_portrait.custom_minimum_size = Vector2(w, (360.0 - UiStyle.grown(40.0)) if _paper > 0 else (300.0 - UiStyle.grown(133.0)))


const STAGE_TILES := 4


## Step 694: the list moves under the creature, which takes the width; the card keeps the right side.
func _set_stage(on: bool) -> void:
	if on == _stage_on:
		return
	_stage_on = on
	var body := _card.get_parent()
	if on:
		body.remove_child(_scroll)
		_hero_col.add_child(_scroll)
		_hero_col.move_child(_scroll, 1)
	else:
		_hero_col.remove_child(_scroll)
		body.add_child(_scroll)
		body.move_child(_scroll, _hero_col.get_index() + 1)
		if _now_box:
			_now_box.visible = false
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_col.custom_minimum_size.x = 760.0 if on else 290.0
	for n in [_hero_name, _hero_line]:
		n.visible = not on
	if on:
		_scroll.custom_minimum_size.x = 0.0
		_portrait.custom_minimum_size = Vector2(760, 370.0 - UiStyle.grown(100.0))
	else:
		_size_hero()


## A form as a tile: its picture, name and state.
func _make_tile(e: Dictionary, i: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 176.0 + UiStyle.grown(40.0))
	var plate := UiStyle.panel(Color(0.07, 0.12, 0.21, 0.9), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0)
	var lit := UiStyle.panel(Color(UiStyle.AQUA, 0.14), UiStyle.AQUA, Color(0, 0, 0, 0), 8, 0)
	lit.set_border_width_all(3)
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, plate)
	for st in ["focus", "pressed", "hover"]:
		b.add_theme_stylebox_override(st, lit)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 4
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := FormView.make(Vector2(0, 112), 1.3)
	pic.turns = false
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(pic)
	pic.show_form(SliceContent.form(e.model), Color.WHITE)
	for line in [[e.text, 18, e.get("color", UiStyle.TEXT)], [e.get("tag", ""), 15, e.get("tag_color", UiStyle.DIM)]]:
		var l := UiStyle.label(v, line[0], line[1], line[2], UiStyle.font(0.3, 1))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
	b.focus_entered.connect(func():
		_pending_focus = -1
		_show_detail(i)
		if _ready_for_sound and _scroller.tick_ok(Time.get_ticks_msec()):
			Sfx.ui("ui_move", -10.0))
	b.mouse_entered.connect(func(): b.grab_focus())
	var action: Callable = e.get("action", Callable())
	if action.is_valid():
		b.pressed.connect(func(): _run(action))
	return b


## The stage shows the form of the focused tile (the last one, on a row that has none), yours small beside it.
func _show_stage(e: Dictionary) -> void:
	if not _stage_on:
		return
	var id: StringName = e.get("model", &"")
	if id == &"":
		if _model_key.begins_with("form/"):
			return
		for r in _entries:
			if r.has("model"):
				id = r.model
				break
	if id != &"":
		_show_who({"who": id, "who_name": "", "title": ""})
	if _now_box == null:
		_now_box = VBoxContainer.new()
		_now_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_now_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_now_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_portrait.get_parent().add_child(_now_box)
		_now_view = FormView.make(Vector2(170, 170))
		_now_view.turns = false
		_now_box.add_child(_now_view)
		var l := UiStyle.label(_now_box, "", 15, UiStyle.DIM, UiStyle.font(0.3, 1))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_now_box.visible = true
	_now_view.show_form(hero.form, Coats.color(hero.progress))
	(_now_box.get_child(1) as Label).text = "NOW: %s" % hero.form.display_name


## RT / V on a Bag page: the whole card where your creature stands, and back. The list stays live.
func toggle_full_card() -> void:
	if _paper == 0:
		return
	_full_card = not _full_card
	Sfx.ui("ui_confirm", -8.0)
	refresh()


## Step 686: a piece of gear is shown as its showcase card (GearCard); everything else as icon, title and text.
## The plain fields are still filled, for the tests and tools that read them.
func _show_gear_card(e: Dictionary, above: String) -> void:
	var on := e.has("gear") and not _full and not _compact
	_gear_card.visible = on
	_detail.visible = not on
	for n in [_card_icon.get_parent(), _card_rule]:
		(n as Control).visible = not on
	if on:
		_gear_card.show_entry(e, above, 460.0 if _paper > 0 else _card.size.x - 40.0)


static func _join_blocks(a: String, b: String) -> String:
	return a + ("\n\n" if a != "" and b != "" else "") + b


## Step 368: a gear card's blocks (GearItem.sections) as BBCode: an aqua heading over each, a gap between. `last`
## picks the blocks that go under the comparison. A mastery says its state in words, and dims until it is active.
static func sections_bb(list: Array, last: bool) -> String:
	var blocks: Array[String] = []
	for sec in list:
		if sec.get("last", false) != last:
			continue
		var rows: Array[String] = []
		if sec.title != "":
			rows.append("[color=#%s]%s[/color]" % [UiStyle.hex(UiStyle.AQUA), String(sec.title).to_upper()])
		for l in sec.lines:
			if l is Dictionary:
				rows.append("[color=#%s][b]%s[/b]  ·  %s[/color]" % [UiStyle.hex(UiStyle.AQUA if l.on else UiStyle.TEXT), l.name, l.state])
				rows.append("[color=#%s]%s[/color]" % [UiStyle.hex(UiStyle.TEXT if l.on else UiStyle.DIM), String(l.text).replace("[", "[lb]")])
			else:
				rows.append(String(l).replace("[", "[lb]"))
		blocks.append("\n".join(rows))
	return "\n\n".join(blocks)


## M1 (playtest 3): the price of a purchasable row, large at the top of the card. `buy` is
## {"cost": "12 shards", "have": "40 shards", "ok": bool, "what": "Buy"}. Short of funds says so in words and
## shows a padlock mark (never colour alone). The key name follows the last device.
static func buy_block_bb(b: Dictionary) -> String:
	var ok: bool = b.get("ok", true)
	var key := PlayerInput.pad_text("A") if PlayerInput.using_pad() else "ENTER"
	var col := UiStyle.hex(UiStyle.AQUA if ok else UiStyle.loss())
	var out := "[font_size=%d][color=#%s]%s: %s (%s)[/color][/font_size]" % [UiStyle.px(26), col, b.get("what", "Buy"), key, b.cost]
	out += "\n[font_size=%d][color=#%s]%sYou have: %s[/color][/font_size]" % [UiStyle.px(22), col, "" if ok else "LOCKED, not enough.  ", b.have]
	return out


# --- Header and character column -------------------------------------------------------------

func _refresh_money() -> void:
	for c in _money.get_children():
		_money.remove_child(c)
		c.queue_free()
	if not footer.is_valid():
		return
	var f = footer.call()
	var items: Array = f if f is Array else [["", str(f)]]
	for it in items:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		if it[0] != "":
			var col := UiStyle.GOLD if it[0] == "gold" else (UiStyle.AQUA if it[0] in ["shard", "material"] else UiStyle.DIM)
			h.add_child(UiIcon.make(it[0], col, 22, 0, false))
		var l := UiStyle.label(h, it[1], 18, UiStyle.TEXT, UiStyle.font(0.3, 1))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_money.add_child(h)


## Head and shoulders: a person about 1.8 m tall, hat and all, brought close.
const SPEAKER_SCALE := 1.6
const SPEAKER_DROP := -1.4


## The person talking, in the character column: no bars, no stats.
func _show_speaker() -> void:
	_hero_col.visible = true
	_hero_name.text = _stack[-1].title if not _stack.is_empty() else ""
	if _model_key == String(speaker):
		return
	_model_key = String(speaker)
	for c in _model_pivot.get_children():
		c.queue_free()
	var m := ModelLibrary.build(speaker, Color(0.75, 0.65, 0.45), Enums.Element.WATER)
	_model_pivot.add_child(m)
	_model_pivot.scale = Vector3.ONE * SPEAKER_SCALE
	_model_pivot.position.y = SPEAKER_DROP


func _refresh_hero() -> void:
	var talking := speaker != &""
	for n in [_hero_line, _hp_bar, _mp_bar, _stat_grid]:
		n.visible = not talking
	_plate.visible = not talking
	if talking:
		_show_speaker()
		return
	var wide: bool = not _stack.is_empty() and _stack[-1].get("wide", false)
	_hero_col.visible = hero != null and is_instance_valid(hero) and not wide and not (_paper > 0 and _full_card)
	var page: Dictionary = _stack[-1] if not _stack.is_empty() else {}
	if _stage_on:
		for n in [_hp_bar, _mp_bar, _stat_grid, _hero_name, _hero_line]:
			n.visible = false
		return   # _show_stage picks the model from the focused tile
	if page.has("who"):
		for n in [_hp_bar, _mp_bar, _stat_grid]:
			n.visible = false
		_show_who(page)
		return
	if _paper > 0:
		_hp_bar.visible = false
		_mp_bar.visible = false
		_stat_grid.visible = page.get("stats", _slots.visible)   # the Forge shows neither: the page says what changes
		_refresh_slots()
	if not _hero_col.visible:
		return
	var p := hero.progress
	_hero_name.text = hero.form.display_name
	if _hero_line.autowrap_mode != TextServer.AUTOWRAP_OFF and UiStyle.text_scale() <= 1.0:
		_hero_line.autowrap_mode = TextServer.AUTOWRAP_OFF
		_hero_line.custom_minimum_size.x = 0.0
	_hero_line.text = "Level %d  ·  %s  ·  %s" % [p.level, Enums.Stage.keys()[hero.form.stage].capitalize(),
		hero.form.arms_name]
	(_hp_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = SignalPalette.get_color("hp_ok")   # Colorblind can change under an open menu
	_hp_bar.max_value = hero.max_hp
	_hp_bar.value = hero.hp
	_hp_bar.tooltip_text = "HP %d / %d" % [hero.hp, hero.max_hp]
	_mp_bar.max_value = hero.caster.max_mp
	_mp_bar.value = hero.caster.mp
	# The model: rebuilt only when the form, coat or weapon changes; armor is dressed onto it.
	var key := "%s/%s/%d/%s" % [hero.form.id, Coats.worn(p), hero.weapon_item.uid if hero.weapon_item else -1, hero.weapon_item.aetherforged if hero.weapon_item else false]
	if key != _model_key:
		_model_key = key
		_held_preview = null
		for c in _model_pivot.get_children():
			c.queue_free()
		var m := ModelLibrary.build(hero.form.id, hero.form.color, hero.form.element, Coats.color(p))
		_model_pivot.add_child(m)
		var scale_k := 1.25 / maxf(hero.form.body_height, 0.6)
		_model_pivot.scale = Vector3.ONE * clampf(scale_k, 0.55, 1.3)
		_model_pivot.position.y = 0.0
		if hero.weapon:
			m.hold(hero._held_shape())
			if hero.moves().get("dual", false):
				m.hold_off(hero._held_shape())
	elif _paper == 0 and _held_preview != null:
		_preview = null
		_hold_preview()   # leaving a Bag page: your own weapon back in hand
	_wear_armor()
	_show_compare({})


## Step 690: a person standing where your creature would, head to toe.
func _show_who(page: Dictionary) -> void:
	_hero_col.visible = not (_paper > 0 and _full_card)
	_hero_name.text = page.get("who_name", page.title)
	_hero_line.text = page.get("who_line", "")
	_hero_line.visible = _hero_line.text != ""
	_hero_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_line.custom_minimum_size.x = _portrait.custom_minimum_size.x
	if _paper == 0 and not _stage_on:   # behind a counter: the column is theirs, so they stand taller
		_portrait.custom_minimum_size.y = 460.0 - UiStyle.grown(180.0)
	var form: CreatureFormDef = null if ModelLibrary.NPC_IDS.has(page.who) else SliceContent.form(page.who)
	var key := "%s/%s" % ["form" if form else "who", page.who]
	if key == _model_key:
		return
	_model_key = key
	_held_preview = null
	for c in _model_pivot.get_children():
		c.queue_free()
	if form:
		_model_pivot.add_child(ModelLibrary.build(form.id, form.color, form.element, Coats.color(hero.progress)))
		_model_pivot.scale = Vector3.ONE * clampf(1.25 / maxf(form.body_height, 0.6), 0.55, 1.3)
	else:
		_model_pivot.add_child(ModelLibrary.build(page.who, Color(0.75, 0.65, 0.45), Enums.Element.WATER))
		_model_pivot.scale = Vector3.ONE * 0.85
	_model_pivot.position.y = 0.0


## Your stats, with the focused gear's changes beside them (green up, coral down).
func _show_compare(cmp: Dictionary) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var s := hero.stats
	for st in STATS:
		var v := hero.weapon_item.shown_atk() if st == "ATK" and hero.weapon_item else 0.0
		if st != "ATK":
			v = s.get_stat(GearItem.STAT_SHORT.find(st))
		var cells: Array = _stat_cells[st]
		(cells[0] as Label).text = str(roundi(v))
		var d: float = cmp.get(st, 0.0)
		var ch: Label = cells[1]
		ch.text = "" if roundi(d) == 0 else "%s%d" % ["▲" if d > 0 else "▼", absi(roundi(d))]
		ch.add_theme_color_override("font_color", UiStyle.gain() if d > 0 else UiStyle.loss())


# --- Input and the rest ----------------------------------------------------------------------

func _on_device_changed() -> void:
	if is_inside_tree() and visible:
		_refresh_hints()
		# Step 450: rows whose text names buttons (the Compendium's New players) are rebuilt for the new device.
		if names_buttons():
			refresh.call_deferred()


func names_buttons() -> bool:
	return _entries.any(func(e): return e.get("names_buttons", false))


func _refresh_hints(focus: int = -2) -> void:
	if focus != -2:
		_hint_focus = focus
	var chippy: bool = _hint_focus >= 0 and _hint_focus < _entries.size() and _entries[_hint_focus].has("chips_off")
	var treed: bool = _hint_focus >= 0 and _hint_focus < _entries.size() and _entries[_hint_focus].has("on_tree")
	var lockable := _entries.any(func(e): return e.has("on_lock"))
	var favable := _entries.any(func(e): return e.has("on_fav"))
	var perkable := _entries.any(func(e): return e.has("on_perks"))
	var reactive: bool = _hint_focus >= 0 and _hint_focus < _entries.size() and _entries[_hint_focus].get("on_reacts") != null
	if _entries.any(func(e): return e.has("on_adjust")):
		UiStyle.hints(_hints, [["◀ ▶", "±1"], [PlayerInput.prompt_text("PGUP PGDN", "LB RB"), "±10"], [PlayerInput.prompt_text("ENTER", "A"), "Buy"], [PlayerInput.prompt_text("ESC", "B"), "Back"]], PlayerInput.using_pad())
		return
	var stepping: bool = _hint_focus >= 0 and _hint_focus < _entries.size() and _entries[_hint_focus].has("on_step")
	var sort_label := ""
	for e in _entries:
		if e.has("on_sort"):
			sort_label = "Sort: %s" % e.get("sort_name", "")
			break
	var reads: bool = not _stack.is_empty() and _stack[-1].get("wide", false)
	var finds: bool = not _stack.is_empty() and _stack[-1].has("find")
	var types: bool = not _stack.is_empty() and _stack[-1].has("typing")
	if _view != null:   # step 255: the tree map moves in four directions and has no pages
		var acts: bool = not ("preview" in _view and _view.preview) and not ("reads_only" in _view and _view.reads_only)   # step 350: a preview buys nothing
		var verb: String = _view.accept_text if "accept_text" in _view else "Buy / give up"   # step 413: the Deep Chart sets off
		var moves: Array = _view.move_hints(PlayerInput.using_pad()) if _view.has_method("move_hints") else []   # the bestiary's viewer turns and zooms
		if PlayerInput.using_pad():
			UiStyle.hints(_hints, (moves if not moves.is_empty() else [["D-PAD", "Move"]]) + [["R STICK", "Read"]] + ([[PlayerInput.pad_text("A"), verb]] if acts else []) +
				[[PlayerInput.pad_text("B"), "Back"], [PlayerInput.short_name("menu", "pad"), "Close"]], true)
		else:
			UiStyle.hints(_hints, (moves if not moves.is_empty() else [["← → ↑ ↓", "Move"]]) + [["Q E", "Read"]] + ([["ENTER", verb]] if acts else []) +
				[["ESC", "Back"], [PlayerInput.short_name("menu", "key"), "Close"]], false)
		return
	if PlayerInput.using_pad():
		var l: Array = [["D-PAD", "Move"], [PlayerInput.pad_text("LB RB"), "Page"], [PlayerInput.pad_text("A"), "Select"],
			[PlayerInput.pad_text("B"), "Back"], [PlayerInput.short_name("menu", "pad"), "Close"]]
		if reads:
			l.insert(2, ["R STICK", "Read"])
		if finds:
			l.insert(3, [PlayerInput.pad_text("Y"), "Search"])
		if stepping:
			l.insert(1, ["D-PAD ◀ ▶", "Change"])
		if lockable:
			l.insert(2, [PlayerInput.pad_text("X"), "Lock"])
		if favable:
			l.insert(2, [PlayerInput.pad_text("L3"), "Favourite"])
		if perkable:
			l.insert(2, [PlayerInput.pad_text("Select"), "Perks"])
		if reactive and not stepping:
			l.insert(2, [PlayerInput.pad_text("LT") if _paper > 0 and _list.columns > 1 else "D-PAD ▶", "Reactions"])
		if chippy:
			l.insert(2, [PlayerInput.pad_text("R3"), "Remove chips"])
		if treed:
			l.insert(3, [PlayerInput.pad_text("Y"), "Skill tree"])
		if sort_label != "":
			l.insert(2, [PlayerInput.pad_text("Y"), sort_label])
		if _book != null and _book.tabs.visible:   # the shoulders turn the tabs there
			for h in l:
				if h[1] == "Page":
					h[1] = "Tabs"
		UiStyle.hints(_hints, l, true)
	else:
		var l: Array = [["↑ ↓", "Move"], ["PGUP PGDN", "Page"], ["ENTER", "Select"], ["ESC", "Back"], [PlayerInput.short_name("menu", "key"), "Close"]]
		if reads:
			l.insert(2, ["Q E", "Read"])
		if finds:
			l.insert(3, ["F", "Search"])
		if types:   # the letters are typed here: Q, E and the menu key too
			l = [["A–Z", "Type"], ["↑ ↓", "Move"], ["PGUP PGDN", "Page"], ["ENTER", "Open"], ["ESC", "Back"]]
		if stepping:
			l.insert(1, ["← →", "Change"])
		if lockable:
			l.insert(2, ["X", "Lock"])
		if favable:
			l.insert(2, ["F", "Favourite"])
		if perkable:
			l.insert(2, ["P", "Perks"])
		if reactive:
			l.insert(2, ["R", "Reactions"])
		if chippy:
			l.insert(2, ["C", "Remove chips"])
		if treed:
			l.insert(3, ["T", "Skill tree"])
		if sort_label != "":
			l.insert(2, ["O", sort_label])
		if _book != null and _book.tabs.visible and not types:
			l.insert(2, ["TAB", "Tabs"])
		UiStyle.hints(_hints, l, false)


## Keeps the focused row fully inside the scroll view, with a row of margin so the next
## one is visible too (follow_focus alone leaves the last row flush with the edge).
func _scroll_to_row(b: Control) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree() or _scroll == null:
		return
	var top := b.position.y - 46.0
	var bottom := b.position.y + b.size.y + 46.0
	var view := float(_scroll.size.y)
	if top < _scroll.scroll_vertical:
		_scroll.scroll_vertical = maxi(0, int(top))
	elif bottom > _scroll.scroll_vertical + view:
		_scroll.scroll_vertical = int(bottom - view)


func _focus_later(b: Button) -> void:
	_pending_focus = -1
	if is_instance_valid(b) and b.is_inside_tree() and visible:
		b.grab_focus()
	_ready_for_sound = true


## Puts the scroll back once the rebuilt list has its size (setting it before layout clamps it to 0).
func _keep_scroll(px: int) -> void:
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = px


## Step 371: moves the cursor to the next row below the focused one that can be acted on (not a header,
## not disabled), or leaves it where it is when there is none. Called from an action; the refresh that
## follows the action keeps it there. Returns the row it lands on.
func focus_next_actionable() -> int:
	var cur := _focused_index()
	if cur < 0:
		return cur
	for j in range(cur + 1, _entries.size()):
		if not _entries[j].get("header", false) and not _entries[j].get("disabled", false):
			_pending_focus = j
			if j < _list.get_child_count():
				_focus_later.call_deferred(_list.get_child(j))
			return j
	return cur


func _run(action: Callable) -> void:
	Sfx.ui("ui_confirm", -8.0)
	var depth := _stack.size()
	action.call()
	# Actions that didn't open or close a page just refresh this one.
	if visible and _stack.size() == depth:
		refresh()


func _focused_index() -> int:
	# A rebuild's focus lands a frame later; until then the row it is headed for counts (step 371: the second
	# refresh after an action used to find the old, freed row and drop the cursor back to the top).
	if _pending_focus >= 0:
		return _pending_focus
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f and f.get_parent() == _list:
		return f.get_index()
	return -1


func _process(delta: float) -> void:
	if not visible:
		return
	if _model_pivot:
		var faces := speaker != &"" or _model_key.begins_with("who/")
		_model_pivot.rotation.y = PI - 0.25 if faces else _model_pivot.rotation.y + delta * 0.45   # a person faces you
	if _status_time > 0.0:
		_status_time -= delta
		_status.modulate.a = clampf(_status_time / 0.5, 0.0, 1.0)
		if _status_time <= 0.0:
			_status.text = _point_line
			_status.modulate.a = 1.0
	if _capture.is_valid():
		_capture_age += delta
		if _capture_age > CAPTURE_SECONDS:
			_end_capture()
		return
	if _hold_nav:
		_hold_nav = Input.is_action_pressed("ui_down") or Input.is_action_pressed("ui_up")
	var dir := 0
	if not covered and not _compact and not _hold_nav and _list != null and _sequence == null and _view == null:
		if Input.is_action_pressed("ui_down"):
			dir += 1
		if Input.is_action_pressed("ui_up"):
			dir -= 1
	var n := _scroller.update(delta, dir)
	if n != 0:
		_move_focus(n)
	if _preview_wait > 0.0:
		_preview_wait -= delta
		if _preview_wait <= 0.0:
			_hold_preview()
	if not _compact and _detail_scroll != null:
		var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(ry) > 0.35:
			(_info_box if _paper > 0 and not _full_card else _detail_scroll).scroll_vertical += int(ry * 900.0 * delta)


## Moves focus n rows (clamped) and keeps it in view.
func _move_focus(n: int) -> void:
	var count := _list.get_child_count()
	if count == 0:
		return
	var cur := _focused_index()
	var at := cur if cur >= 0 else 0
	var to := _list.step(at, n) if _list.columns > 1 else _selectable(at + n, signi(n))
	if to != cur:
		_list.get_child(to).grab_focus()


func _page_rows() -> int:
	var h := 64.0
	if _list.get_child_count() > 0:
		h = maxf(_list.get_child(_selectable(0, 1)).size.y + float(_list.get_theme_constant("separation")), 1.0)
	return MenuScroll.page_rows(float(_scroll.size.y), h) * _list.columns


## +-1 (left / right) or +-10 (LB RB, PgUp PgDn) when the focused row is a quantity picker, else 0.
func _adjust_step(event: InputEvent) -> int:
	var fe := maxi(_focused_index(), 0)
	if _entries.is_empty() or fe >= _entries.size() or not _entries[fe].has("on_adjust"):
		return 0
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: return -1
			KEY_RIGHT: return 1
			KEY_PAGEUP: return -10
			KEY_PAGEDOWN: return 10
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: return -1
			JOY_BUTTON_DPAD_RIGHT: return 1
			JOY_BUTTON_LEFT_SHOULDER: return -10
			JOY_BUTTON_RIGHT_SHOULDER: return 10
	return 0


## Step 376: left / right on a row with "on_step" (an option) changes its value. Paging keys still page.
func _step_event(event: InputEvent) -> bool:
	var dir := 0
	if event is InputEventJoypadMotion:
		if event.axis != JOY_AXIS_LEFT_X:
			return false
		var x := 0 if absf(event.axis_value) < 0.5 else (1 if event.axis_value > 0.0 else -1)
		if x != _stick_x:
			_stick_x = x
			dir = x
	elif event.is_action_pressed("ui_left", true):
		dir = -1
	elif event.is_action_pressed("ui_right", true):
		dir = 1
	var i := _focused_index()
	if dir == 0 or _compact or i < 0 or i >= _entries.size() or not _entries[i].has("on_step"):
		return false
	_entries[i].on_step.call(dir)
	Sfx.ui("ui_move", -6.0)
	refresh()
	return true


## Page / top / bottom keys. Returns true when the event was one of them.
func _nav_event(event: InputEvent) -> bool:
	var adj := _adjust_step(event)
	if adj != 0:
		var fe := _focused_index()
		_entries[maxi(fe, 0)].on_adjust.call(adj)
		Sfx.ui("ui_move", -8.0)
		refresh()
		return true
	var count := _list.get_child_count()
	if count == 0 or _compact:
		return false
	var cur := _focused_index()
	if cur < 0:
		cur = 0
	var to := -1
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_PAGEUP: to = MenuScroll.page_target(cur, count, _page_rows(), -1)
			KEY_PAGEDOWN: to = MenuScroll.page_target(cur, count, _page_rows(), 1)
			KEY_HOME: to = 0
			KEY_END: to = count - 1
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			to = MenuScroll.page_target(cur, count, _page_rows(), -1)
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			to = MenuScroll.page_target(cur, count, _page_rows(), 1)
	elif event is InputEventJoypadMotion and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		var down: bool = event.axis_value > 0.6
		var was: bool = _trigger_down.get(event.axis, false)
		_trigger_down[event.axis] = down
		if down and not was and _paper > 0 and event.axis == JOY_AXIS_TRIGGER_RIGHT:
			toggle_full_card()
			return true
		if down and not was and _paper > 0 and cur < _entries.size() and _entries[cur].get("on_reacts") != null:
			_entries[cur].on_reacts.call(self)
			return true
		if down and not was:
			to = 0 if event.axis == JOY_AXIS_TRIGGER_LEFT else count - 1
	if to < 0:
		return false
	to = _selectable(to, 1 if to >= cur else -1)
	if to != cur:
		_list.get_child(to).grab_focus()
	return true


func _input(event: InputEvent) -> void:
	if not visible or covered:
		return
	if _sequence != null:   # the evolution film is on; it alone listens, for a skip
		_sequence.press(event)
		get_viewport().set_input_as_handled()
		return
	PlayerInput.note_event(event)
	if _capture.is_valid():
		get_viewport().set_input_as_handled()
		if _capture.call(event):
			_end_capture()
		return
	var page: Dictionary = _stack[-1] if not _stack.is_empty() and not _compact else {}
	if page.has("typing") and event is InputEventKey and event.pressed and page.typing.call(event):
		get_viewport().set_input_as_handled()
		return
	if page.has("find") and ((event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y)):
		Sfx.ui("ui_confirm", -8.0)
		page.find.call()
		get_viewport().set_input_as_handled()
		return
	if _book != null and not _compact and _book.input(event):
		get_viewport().set_input_as_handled()
		return
	if _step_event(event):
		get_viewport().set_input_as_handled()
		return
	if _view != null and not _compact and _view.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if _nav_event(event):
		get_viewport().set_input_as_handled()
		return
	# Our own repeat (MenuScroll) replaces the engine's key repeat on the list arrows.
	if event is InputEventKey and event.echo and (event.is_action("ui_up") or event.is_action("ui_down")) and not _compact:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and not _compact and _scroll != null \
			and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var sgn := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
		if _paper > 0 and not _full_card and _info_box.get_global_rect().has_point(event.position):
			_info_box.scroll_vertical = maxi(0, _info_box.scroll_vertical + sgn * MenuScroll.WHEEL_PX)
		elif _card != null and _card.visible and _card.get_global_rect().has_point(event.position):
			_detail_scroll.scroll_vertical = maxi(0, _detail_scroll.scroll_vertical + sgn * MenuScroll.WHEEL_PX)
		else:
			_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + sgn * MenuScroll.WHEEL_PX)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not _compact and (event.keycode == KEY_Q or event.keycode == KEY_E):
		_detail_scroll.scroll_vertical += (-1 if event.keycode == KEY_Q else 1) * 240
		get_viewport().set_input_as_handled()
		return
	if _paper > 0 and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		toggle_full_card()
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_X) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		var fi := _focused_index()
		if fi >= 0 and fi < _entries.size() and _entries[fi].has("on_lock"):
			Sfx.ui("ui_confirm", -8.0)
			_entries[fi].on_lock.call()
			refresh()
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_STICK):
		var vi := _focused_index()
		if vi >= 0 and vi < _entries.size() and _entries[vi].has("on_fav"):
			Sfx.ui("ui_confirm", -8.0)
			_entries[vi].on_fav.call()
			refresh()
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK):
		var pi := _focused_index()
		if pi >= 0 and pi < _entries.size() and _entries[pi].has("on_perks"):
			Sfx.ui("ui_confirm", -8.0)
			_entries[pi].on_perks.call()
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_RIGHT and _list.columns == 1):
		var ri := _focused_index()   # step 597: the Compendium page of the status this applies (a row that steps keeps its D-pad)
		if ri >= 0 and ri < _entries.size() and _entries[ri].get("on_reacts") != null and not _compact:
			Sfx.ui("ui_confirm", -8.0)
			_entries[ri].on_reacts.call(self)
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y):
		var ti := _focused_index()
		if ti >= 0 and ti < _entries.size() and _entries[ti].has("on_tree"):   # step 575
			Sfx.ui("ui_confirm", -8.0)
			_entries[ti].on_tree.call()
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK):
		var ci := _focused_index()
		if ci >= 0 and ci < _entries.size() and _entries[ci].has("chips_off"):
			var en: Dictionary = _entries[ci]
			Sfx.ui("ui_confirm", -8.0)
			ask("Remove all chips?", en.get("chips_warn", ""), "Yes, remove them", "No, keep them", func():
				en.chips_off.call()
				flash("Chips back in your bag."))
			get_viewport().set_input_as_handled()
			return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_O) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y):
		for e in _entries:
			if e.has("on_sort"):
				Sfx.ui("ui_move", -8.0)
				e.on_sort.call()
				refresh()
				for r in _entries:   # the rebuilt page names its new order (chips have their own names)
					if r.has("sort_name"):
						flash("Sorted by %s." % r.sort_name)
						break
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		Sfx.ui("ui_back", -6.0)
		back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PlayerInput.action(0, "menu")):
		close()
		get_viewport().set_input_as_handled()
