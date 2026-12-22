extends SceneTree
## Step 353 (C1, menu-fit): opens every Compendium page in a real MenuScreen at 1600x900 and reports
## any page whose detail card is wider than its box or that grows the panel past PANEL_RECT.
## Run: godot --headless --path . --script res://tools/compendium_fit.gd
## Prints one line per page that overflows, then "compendium_fit: N pages, M flagged".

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
	var limit: float = MenuScreen.PANEL_RECT.size.x
	if OS.get_environment("FIT_ALL") != "":
		print("%s / %s: content %d, label %d, seen %d, bar %s, panel %d, h %d" % [pg[0].id, pg[2], content, label, box, vbar.visible, panel, m._detail.get_content_height()])
	if content > box + 1.0 or panel > limit + 1.0:
		flagged += 1
		print("FLAG %s / %s: content %d, label %d, seen %d, panel %d (limit %d)" % [pg[0].id, pg[2], content, label, box, panel, limit])
