class_name CompendiumSearch
extends RefCounted
## The Compendium's search and glossary (step 554). One page: before you type it lists the book's words A to Z, each opening
## the page that explains it; as you type, the pages that hold what you typed, best match first, each with the lines it
## was found in on top. On a pad, left and right on the top row go through the letters. The pages searched are the ones
## you can read, so nothing here names a boss or a hazard you haven't met.

const B := preload("res://scripts/ui/compendium_bb.gd")
const T := preload("res://scripts/ui/compendium_text.gd")

const MAX_QUERY := 28
## Rows shown, and lines quoted from a page.
const MAX_ROWS := 40
const MAX_LINES := 6
## Between the cells of a table row when it is quoted.
const CELL := "  ·  "


## The first row of the Compendium's front page.
static func root_row(c: Dictionary) -> Dictionary:
	return {"id": "search", "text": "Search, and words A to Z", "icon": "search", "tag": PlayerInput.prompt_text("F", "Y"), "subtitle": "FIND A PAGE", "rich": true, "names_buttons": true,
		"desc": B.p("Type a word to find every page that has it: a perk, a relic, a status, a place.") + B.p("Before you type, it lists the words this book uses from A to Z. Each opens the page that explains it.")
			+ B.note("%s opens it from any page of the Compendium." % PlayerInput.prompt_text("F", "Y")),
		"action": func(): open(c)}


static func open(c: Dictionary) -> void:
	var menu: MenuScreen = c.menu
	if menu._stack[-1].has("typing"):
		return
	c["query"] = ""
	c["letter"] = -1
	menu.push("Search", func(): return rows(c), "Type to search every page you can read.", true, Callable(), {"typing": func(ev): return _type(c, ev)})


## A key press on the search page. True when it changed what you typed; other keys keep their menu meaning.
static func _type(c: Dictionary, ev: InputEventKey) -> bool:
	var q: String = c.query
	if ev.keycode == KEY_BACKSPACE:
		q = "" if ev.ctrl_pressed else q.left(-1)
	elif ev.keycode == KEY_DELETE:
		q = ""
	elif ev.unicode >= 32 and ev.unicode != 127 and (not (ev.ctrl_pressed or ev.alt_pressed or ev.meta_pressed) or ev.alt_pressed and ev.ctrl_pressed):   # AltGr types
		q = (q + char(ev.unicode)).left(MAX_QUERY).lstrip(" ")
	else:
		return false
	c["letter"] = -1
	c["query"] = q
	(c.menu as MenuScreen).go_to_row(1 if q.strip_edges() != "" else 0)   # the best match, so Enter opens it
	return true


# --- The rows -------------------------------------------------------------------------------------------

static func rows(c: Dictionary) -> Array:
	var q: String = c.get("query", "").strip_edges()
	var letter: int = c.get("letter", -1)
	var found: Array = []
	if q != "":
		found = results(c, q)
	elif letter >= 0:
		found = by_letter(c, char(65 + letter))
	else:
		found = CompendiumGuide.WORDS.map(func(w): return _word_row(c, w))
	var box := {"text": ("%s_" % c.query) if c.get("query", "") != "" else ("Type to search" if letter < 0 else "Letter %s" % char(65 + letter)), "icon": "search", "subtitle": "SEARCH", "rich": true, "names_buttons": true,
		"on_step": func(d: int): _step(c, d), "tag": "%d found" % found.size() if q != "" or letter >= 0 else "A to Z", "desc": _help(q, found.size())}
	return [box] + found


static func _step(c: Dictionary, d: int) -> void:
	c["query"] = ""
	c["letter"] = wrapi(int(c.get("letter", -1)) + 1 + d, 0, 27) - 1   # -1 is the whole glossary


static func _help(q: String, n: int) -> String:
	if q != "" and n == 0:
		return B.p("No page you can read has \"%s\"." % q.replace("[", "[lb]")) + B.p("Try one word, or the start of one. Enemies and hazards are added when you meet them.")
	return (B.p("Type a word, or the start of one, to find every page that has it. With several words, a page must have them all.")
		+ B.table(["Key", "What it does"], [
			["Backspace", "takes a letter back; Delete clears the line"],
			[PlayerInput.prompt_text("← →", "D-PAD ◀ ▶"), "on this row: goes through the letters, for a list of the pages and words under each"],
			[PlayerInput.prompt_text("ENTER", "A"), "on a result: opens its page"]]))


static func _word_row(c: Dictionary, w: Array) -> Dictionary:
	return {"text": w[0], "icon": "book", "tag": "", "subtitle": "WORD", "rich": true,
		"desc": B.p(w[1]) + B.h("Read more") + B.p("%s, under %s." % [w[3], T.section(w[2]).title]) + B.note("%s opens it." % PlayerInput.prompt_text("Enter", "A")),
		"action": func(): Compendium.open_section(c, w[2], w[3])}


## Several sections open on an "At a glance": in a list of results they need their section's name.
static func _row_name(pg: Dictionary) -> String:
	return pg.title if pg.title != "At a glance" else String(T.section(pg.section).title)


static func _page_row(c: Dictionary, pg: Dictionary, lines: Array) -> Dictionary:
	var quoted := ""
	if not lines.is_empty():
		quoted = B.h("Found here") + "\n".join(lines.slice(0, MAX_LINES).map(func(l): return "• " + l))
		if lines.size() > MAX_LINES:
			quoted += "\n" + B.dim("and %d more" % (lines.size() - MAX_LINES))
		quoted += "\n\n" + B.h("The page")
	return {"text": _row_name(pg), "title": pg.title, "icon": pg.entry.icon, "tag": "", "subtitle": T.section(pg.section).title, "rich": true, "desc": quoted + String(pg.entry.desc),
		"action": func(): Compendium.open_section(c, pg.section, pg.title)}


# --- Finding -------------------------------------------------------------------------------------------

## What the search keeps of a page: its words, never its action. An action holds the context, and the context holds these:
## keeping one would keep the whole book in memory after it closes.
static func words_of(e: Dictionary) -> Dictionary:
	return {"text": e.text, "icon": e.icon, "desc": e.desc}


## Every page you can read, with its text cut into plain lines (a table row is one line). Built once for each time the book is opened.
static func index(c: Dictionary) -> Array:
	if not c.has("index"):
		var out: Array = []
		for s in T.SECTIONS:
			for e in (c.pages[s.id] if c.has("pages") and c.pages.has(s.id) else Compendium.section_entries(s.id, c).map(words_of)):
				if e.text != "? ? ?":
					var lines := plain_lines(e.desc)
					out.append({"section": s.id, "title": String(e.text), "entry": e, "lines": lines, "low": lines.map(func(l): return String(l).to_lower())})
		c["index"] = out
	return c.index


static var _rx := {}

static func _sub(pattern: String, text: String, by: String) -> String:
	if not _rx.has(pattern):
		_rx[pattern] = RegEx.create_from_string(pattern)
	return (_rx[pattern] as RegEx).sub(text, by, true)


static func plain_lines(bb: String) -> Array:
	var out: Array = []
	# A cell's own line breaks stay inside its row; each table row ends where its last cell does.
	var parts := bb.split("[table=")
	_add_lines(out, parts[0])
	for i in range(1, parts.size()):
		var cols := int(parts[i].get_slice("]", 0))
		var body := parts[i].get_slice("[/table]", 0)
		var cells := body.split("[/cell]")
		var row: Array = []
		for k in cells.size() - 1:
			var t := _plain(cells[k].replace("\n", ", "))
			if t != "":
				row.append(t)
			if (k + 1) % cols == 0:
				if not cells[k].contains(B.HEAD_CELL):
					out.append(CELL.join(row))
				row = []
		_add_lines(out, parts[i].substr(body.length() + "[/table]".length()))
	return out


static func _add_lines(out: Array, bb: String) -> void:
	for l in _plain(bb).split("\n"):
		if l.strip_edges() != "":
			out.append(l.strip_edges())


static func _plain(bb: String) -> String:
	return _sub("\\[[^\\]]*\\]", bb.replace(B.GAP, ""), "").strip_edges()


## The pages that hold every word of `q`: a title that starts with it first, then a title that has it, a table row it names,
## a line that has it all, and last a page with the words apart. The glossary's own words come in by their names.
static func results(c: Dictionary, q: String) -> Array:
	var low := q.to_lower()
	var need := low.split(" ", false)
	var ranked: Array = []
	for w in CompendiumGuide.WORDS:
		var name := String(w[0]).to_lower()
		if name.begins_with(low):
			ranked.append([0 if name == low else 1, ranked.size(), _word_row.bind(c, w)])
	for pg in index(c):
		var title := String(pg.title).to_lower()
		var hits: Array = []
		var named := false
		for i in pg.low.size():
			var l: String = pg.low[i]
			if Array(need).all(func(n): return l.contains(n)):
				if l.begins_with(low):
					named = true
					hits.push_front(pg.lines[i])
				else:
					hits.append(pg.lines[i])
		var rank := -1
		if title.begins_with(low):
			rank = 0
		elif Array(need).all(func(n): return title.contains(n)):
			rank = 1
		elif named:
			rank = 2
		elif not hits.is_empty():
			rank = 3
		elif need.size() > 1 and Array(need).all(func(n): return title.contains(n) or pg.low.any(func(l): return l.contains(n))):
			rank = 4
		if rank >= 0:
			ranked.append([rank, ranked.size(), _page_row.bind(c, pg, hits.map(func(l): return mark(l, need)))])
	ranked.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return ranked.slice(0, MAX_ROWS).map(func(r): return r[2].call())


## The found words of a quoted line, bold and gold.
static func mark(line: String, need: Array) -> String:
	var out := ""
	var low := line.to_lower()
	var i := 0
	while i < line.length():
		var len := 0
		for n in need:
			if low.substr(i, n.length()) == n:
				len = maxi(len, n.length())
		if len > 0:
			out += B.gold("[b]%s[/b]" % line.substr(i, len).replace("[", "[lb]"))
			i += len
		else:
			out += "[lb]" if line[i] == "[" else line[i]
			i += 1
	return out


## Words and pages under one letter, in order (a pad's way in).
static func by_letter(c: Dictionary, letter: String) -> Array:
	var out: Array = CompendiumGuide.WORDS.filter(func(w): return String(w[0]).to_upper().begins_with(letter)).map(func(w): return _word_row(c, w))
	for pg in index(c):
		if _row_name(pg).to_upper().begins_with(letter):
			out.append(_page_row(c, pg, []))
	out.sort_custom(func(a, b): return String(a.text).naturalnocasecmp_to(b.text) < 0)
	return out
