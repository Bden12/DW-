extends SceneTree
## Step 353 (C1, menu-fit): opens every Compendium page in a real MenuScreen at 1600x900 and reports
## any page whose detail card is wider than its box or that grows the panel past FULL_RECT.
## Also flags a row whose name is cut off in the list (step 554), and FIT_LONG=<screens> lists pages longer than that.
## Run: godot --headless --path . --script res://tools/compendium_fit.gd
## Prints one line per page that overflows, then "compendium_fit: N pages, M flagged".

const CARD_H := 500.0   ## what the card shows of a page at once

var m: MenuScreen
var pages: Array = []   # [section id, entry index, title]
var idx := -1
var wait := 0
var flagged := 0
var prog: PlayerProgress


func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	m = MenuScreen.new()
	root.add_child(m)
	m.pauses_tree = false
	GameSettings.ensure_loaded()   # step 387: TEXT_SIZE=0|1|2 measures at that Text size (never saved)
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	# Every enemy and hazard met, so their pages (the widest tables) are measured too.
	var p := Compendium.sample_progress()
	for k in CompendiumPages.all_kinds():
		Records.mark_met(p, k)
		p.add_kill(Goals.kill_key(k), 20)   # beaten: every model shows, the bosses' too
	for k in FloorHazard.Kind.values():
		Records.mark_hazard(p, int(k))
	prog = p
	var c := Compendium.context(p)
	for s in CompendiumText.SECTIONS:
		var entries := Compendium.section_entries(s.id, c)
		for i in entries.size():
			pages.append([s, i, String(entries[i].text).strip_edges(), c])


func _process(_delta: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	if idx == -1 and not m.is_open():
		Compendium.open_alone(m, prog)
		wait = 3
		return false
	if idx >= 0:
		_measure()
	idx += 1
	if idx >= pages.size():
		_measure_names()
		print("compendium_fit: %d pages, %d flagged" % [pages.size(), flagged])
		return true
	var pg: Array = pages[idx]
	var s: Dictionary = pg[0]
	var c: Dictionary = pg[3]
	if m._stack.size() < 2 or m._stack[-1].title != s.title:
		while m._stack.size() > 1:
			m._stack.pop_back()
		m.push(s.title, func(): return Compendium.section_entries(s.id, c), s.blurb, true)
	m._show_detail(pg[1])
	wait = 3
	return false


func _measure() -> void:
	var pg: Array = pages[idx]
	# What you can see: the scroll box less its vertical bar when it shows (text under it is cut).
	var vbar: VScrollBar = m._detail_scroll.get_v_scroll_bar()
	var box: float = m._detail_scroll.size.x - (vbar.size.x if vbar.visible else 0.0)
	var label: float = m._detail.size.x
	var content: float = m._detail.get_content_width()
	var panel: float = m._panel.size.x
	var limit: float = MenuScreen.FULL_RECT.size.x
	if OS.get_environment("FIT_ALL") != "":
		print("%s / %s: content %d, label %d, seen %d, bar %s, panel %d, h %d" % [pg[0].id, pg[2], content, label, box, vbar.visible, panel, m._detail.get_content_height()])
	var limit_h := OS.get_environment("FIT_LONG")
	if limit_h != "" and m._detail.get_content_height() > float(limit_h) * CARD_H:
		print("LONG %s / %s: %.1f screens" % [pg[0].id, pg[2], m._detail.get_content_height() / CARD_H])
	if content > box + 1.0 or panel > limit + 1.0:
		flagged += 1
		print("FLAG %s / %s: content %d, label %d, seen %d, panel %d (limit %d)" % [pg[0].id, pg[2], content, label, box, panel, limit])


## Row names the list cuts short, on the front page and in every section.
func _measure_names() -> void:
	while m._stack.size() > 1:
		m._stack.pop_back()
	m.refresh()
	_cut_names("front page")
	for s in CompendiumText.SECTIONS:
		m.push(s.title, func(): return Compendium.section_rows(s.id, pages[0][3]), s.blurb, true)
		_cut_names(s.id)
		m.back()


func _cut_names(where: String) -> void:
	for i in m._entries.size():
		if m._entries[i].get("header", false):
			continue
		var h: HBoxContainer = m._list.get_child(i).get_child(0)
		var room: float = m._scroll.custom_minimum_size.x - 20.0 - 14.0   # the row's margins and the list's scroll bar
		for l in h.get_children():
			if l is Label and l.clip_text:
				room -= l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			else:
				room -= l.get_combined_minimum_size().x
		room -= h.get_theme_constant("separation") * (h.get_child_count() - 1)
		if room < 0.0:
			flagged += 1
			print("FLAG %s / %s: the name is cut off by %d" % [where, m._entries[i].text, -room])
