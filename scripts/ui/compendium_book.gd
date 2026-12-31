class_name CompendiumBook
extends RefCounted
## Step 692 (owner: "use all your picks"): the Compendium's own layout on MenuScreen, in the full screen. A text page is the
## list beside a wide reading page (two columns when it holds no table); a creature you can view is the list, its model,
## and its page. MenuScreen calls `apply` for each page it shows, `rows` once the list is built and `detail` for the
## focused row; every other menu gets `leave`. A page is a book page when it carries {"book": CompendiumBook}. The tabs
## (TabStrip, LB / RB or Tab) jump between the book's headings.

const LIST_W := 360.0
## The list widens by this much at twice the text size, so names stay whole.
const LIST_GROWS := 420.0
const STAGE_CARD_W := 560.0
const GAP := 20.0
## The panel's inner width: FULL_RECT less its margins.
const INNER_W := 1484.0
## The card's margins and its scroll bar.
const CARD_PAD := 52.0
## A page shorter than this stays one column.
const TWO_FROM := 300
## The space between the two columns, in figure spaces (RichTextLabel leaves padding out of a table, CompendiumBB.GAP).
const COLUMN_GAP := "\u2007\u2007\u2007\u2007\u2007"

## [tab, the SECTIONS group it lands on]; "Enemies" opens that section itself.
const TABS := [["Start", ""], ["Character", "Your character"], ["Fighting", "Fighting"], ["Gear", "Gear"],
	["World", "The world"], ["Enemies", "enemies"], ["More", "And more"]]

var tabs: TabStrip
var _menu: MenuScreen
var _stage: CompendiumStage
var _on := false
var _old := {}   ## what the plain menu looked like, to give back
var _width := 0.0   ## the card's text width on this page


## The extras a page is pushed or dressed with. "paper" 0 keeps the look of the page under it (the Forge's, a shop's
## keeper) off the book, and off the pages opened from it.
static func look() -> Dictionary:
	var out := {"book": CompendiumBook.new(), "paper": 0}
	out["inherit"] = out.duplicate()
	return out


## Bigger text than Large leaves no room for a model beside a list and a page.
static func has_room() -> bool:
	return UiStyle.text_scale() <= 1.2


static func list_width() -> float:
	return LIST_W + UiStyle.grown(LIST_GROWS)


func apply(m: MenuScreen) -> void:
	if not _on:
		_enter(m)
	m._scroll.custom_minimum_size.x = list_width()
	m._subtitle.custom_minimum_size.x = 900.0 - UiStyle.grown(400.0)
	tabs.visible = _root_at(m) >= 0
	if _stage != null:
		_stage.hide()
	_card_size(m, m._stack[-1].has("view"))


func _enter(m: MenuScreen) -> void:
	_on = true
	_menu = m
	tabs = TabStrip.new()
	var body := m._scroll.get_parent()
	body.get_parent().add_child(tabs)
	body.get_parent().move_child(tabs, body.get_index())
	tabs.set_tabs(TABS.map(func(t): return t[0]))
	tabs.picked.connect(go)
	_old = {"panel": m._panel.get_theme_stylebox("panel"), "card": m._card.get_theme_stylebox("panel"),
		"title": m._title.get_theme_font("font"), "card_title": m._card_title.get_theme_font("font")}
	m._panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.02, 0.035, 0.065, 0.97), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10, 22))
	m._card.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.045, 0.08, 0.14, 0.92), Color(UiStyle.AQUA, 0.25), Color(0, 0, 0, 0), 8, 20))
	m._title.add_theme_font_override("font", GearCard.display_font(true, 1))
	UiStyle.font_size(m._title, 40)
	m._card_title.add_theme_font_override("font", GearCard.display_font(true, 0))
	UiStyle.font_size(m._card_title, 30)
	_refit(m)


func leave(m: MenuScreen) -> void:
	if not _on:
		return
	_on = false
	tabs.queue_free()
	tabs.get_parent().remove_child(tabs)
	tabs = null
	if _stage != null:
		_stage.queue_free()
		_stage.get_parent().remove_child(_stage)
		_stage = null
	m._panel.add_theme_stylebox_override("panel", _old.panel)
	m._card.add_theme_stylebox_override("panel", _old.card)
	m._title.add_theme_font_override("font", _old.title)
	UiStyle.font_size(m._title, 32)
	m._card_title.add_theme_font_override("font", _old.card_title)
	UiStyle.font_size(m._card_title, 22)
	m._card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m._card.custom_minimum_size.x = 0.0
	m._size_columns()
	_refit(m)


## The panel moves between its plain place and the full screen.
func _refit(m: MenuScreen) -> void:
	if m._opening != null and m._opening.is_valid():   # still sliding to the plain page's place
		m._opening.kill()
		m._panel.modulate.a = 1.0
		m._dim.color.a = 0.62
	if not m._compact:
		m._panel.position = m._panel_rect().position
		m._fit_panel()
		m._fit_panel.call_deferred()


## `narrow`: the card stands beside a model; otherwise it takes all the list leaves.
func _card_size(m: MenuScreen, narrow: bool) -> void:
	var beside := STAGE_CARD_W + UiStyle.grown(200.0)
	m._card.size_flags_horizontal = Control.SIZE_FILL if narrow else Control.SIZE_EXPAND_FILL
	m._card.custom_minimum_size.x = beside if narrow else 0.0
	_width = (beside if narrow else INNER_W - list_width() - GAP) - CARD_PAD
	m._card_rule.custom_minimum_size.x = minf(_width, 420.0)


## Where the book's front page sits in the stack; -1 for a page opened straight from a gear card.
static func _root_at(m: MenuScreen) -> int:
	for n in m._stack.size():
		if m._stack[n].title == "Compendium":
			return n
	return -1


## The tab the open page (and on the front page, the focused row) belongs to.
static func tab_of(m: MenuScreen, e: Dictionary) -> int:
	var id: String = e.get("id", "") if m._stack[-1].title == "Compendium" else ""
	if id == "":
		for n in range(m._stack.size() - 1, -1, -1):
			for s in CompendiumText.SECTIONS:
				if s.title == m._stack[n].title:
					id = s.id
			if id != "":
				break
	var group := ""
	for s in CompendiumText.SECTIONS:
		if s.id == id:
			group = "enemies" if id == "enemies" else String(s.get("group", ""))
	for i in TABS.size():
		if TABS[i][1] == group:
			return i
	return 0


## Tab `i` was chosen: back to the front page on that heading's first row, or into the Enemies.
func go(i: int) -> void:
	var at := _root_at(_menu)
	if at < 0:
		return
	Sfx.ui("ui_move", -8.0)
	_menu._stack.resize(at + 1)
	var want: String = TABS[i][1]
	var rows_now: Array = _menu._stack[at].build.call()
	for n in rows_now.size():
		var e: Dictionary = rows_now[n]
		if e.get("header", false):
			continue
		if e.get("id", "") == want or (want != "enemies" and e.get("id", "") != "search" and e.get("group", "") == want):
			_menu.go_to_row(n)
			if want == "enemies":
				(e.action as Callable).call()
			return


## True when the input turned a tab.
func input(event: InputEvent) -> bool:
	var dir := TabStrip.step_of(event)
	if dir == 0 or tabs == null or not tabs.visible:
		return false
	tabs.step(dir)
	return true


## The list rows as plates, in the display face.
func rows(m: MenuScreen) -> void:
	for i in m._list.get_child_count():
		var b := m._list.get_child(i) as Button
		if b == null:
			continue
		var plate := UiStyle.panel(Color(0.07, 0.12, 0.21, 0.9), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 5, 0)
		b.add_theme_stylebox_override("normal", plate)
		b.add_theme_stylebox_override("disabled", plate)
		var lit := plate.duplicate() as StyleBoxFlat
		lit.bg_color = Color(0.09, 0.2, 0.3, 0.95)
		lit.border_color = UiStyle.AQUA
		lit.set_border_width_all(2)
		b.add_theme_stylebox_override("focus", lit)
		b.add_theme_stylebox_override("pressed", lit)
		b.custom_minimum_size.y = 46
		for l in b.get_child(0).get_children():
			if l is Label:
				(l as Label).add_theme_font_override("font", GearCard.display_font(true, 0))


## The focused row: its model when it has one, and its page laid out for the width it has.
func detail(m: MenuScreen, i: int) -> void:
	if i < 0 or i >= m._entries.size() or m._compact:
		return
	var e: Dictionary = m._entries[i]
	tabs.select(tab_of(m, e))
	if m._stack[-1].has("view"):
		_card_size(m, true)
		_write(m, e, false)
		return
	var kind: String = e.get("stage", "") if has_room() else ""
	if kind != "":
		if _stage == null:
			_stage = CompendiumStage.new()
			var body := m._scroll.get_parent()
			body.add_child(_stage)
		_stage.get_parent().move_child(_stage, m._card.get_index() - (1 if _stage.get_index() < m._card.get_index() else 0))
		_stage.show()
		_stage.want(kind)
	elif _stage != null:
		_stage.hide()
	_card_size(m, kind != "")
	_write(m, e, kind == "")


func _write(m: MenuScreen, e: Dictionary, two: bool) -> void:
	if not e.get("rich", false):
		return
	var bb := CompendiumBB.fit(String(e.get("desc", "")), _width)
	m._detail.text = columns(bb) if two else bb


## A page of words only, set in two columns: its blocks (a heading stays with what follows) split where the halves are
## closest. A page with a table or an example, or a short one, is left as it is.
static func columns(bb: String) -> String:
	if bb.length() < TWO_FROM or bb.contains("[table=") or bb.contains("[bgcolor"):
		return bb
	var blocks := bb.strip_edges().split("\n\n", false)
	if blocks.size() < 2:
		return bb
	var total := 0
	for b in blocks:
		total += b.length()
	var at := 0
	var left := 0
	while at < blocks.size() - 1 and absi(total - 2 * (left + blocks[at].length())) < absi(total - 2 * left):
		left += blocks[at].length()
		at += 1
	at = maxi(at, 1)
	return "[table=3][cell expand=10 shrink=true]%s[/cell][cell]%s[/cell][cell expand=10 shrink=true]%s[/cell][/table]" % [
		"\n\n".join(blocks.slice(0, at)), COLUMN_GAP, "\n\n".join(blocks.slice(at))]
