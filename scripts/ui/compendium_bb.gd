class_name CompendiumBB
extends RefCounted
## BBCode building blocks for the Compendium (step 107): headings, tables, the highlighted
## worked example, small number formatters. Pure text, so it is unit tested without a menu.
## Colour is never the only signal: headings are capitals, the example starts with a word and an
## arrow, weak / resist / immune are spelled out.


static func hx(c: Color) -> String:
	return UiStyle.hex(c)


## A heading line: capitals, aqua.
static func h(text: String) -> String:
	return "[color=#%s][b]%s[/b][/color]\n" % [hx(UiStyle.AQUA), text.to_upper()]


## A paragraph followed by a blank line.
static func p(text: String) -> String:
	return text + "\n\n"


## Dim small print (a note under a table).
static func note(text: String) -> String:
	return "[color=#%s]%s[/color]\n\n" % [hx(UiStyle.DIM), text]


## A formula line in a monospace-ish gold: the rule in symbols, then it is explained in words.
static func formula(text: String) -> String:
	return "[indent][color=#%s][b]%s[/b][/color][/indent]\n" % [hx(UiStyle.GOLD), text]


## The highlighted worked example. Starts with a word and an arrow, so the highlight is never the
## only signal. `lines` is one string per line.
static func example(lines: Array, title: String = "YOUR NUMBERS") -> String:
	var out := "[bgcolor=#%s][color=#%s][b] ► %s [/b][/color][/bgcolor]\n" % [hx(Color(0.07, 0.2, 0.28)), hx(UiStyle.GOLD), title]
	for l in lines:
		out += "[bgcolor=#%s] [color=#%s]%s[/color] [/bgcolor]\n" % [hx(Color(0.07, 0.2, 0.28)), hx(UiStyle.TEXT), l]
	return out + "\n"


## The gap after every column but the last. Step 353 (C1, playtest 4 "cut off from left to right"):
## RichTextLabel (Godot 4.4) leaves a cell's left / right padding out when it sizes the columns, so
## padding pushed every column right and the last one ran under the scroll bar, cut off. Non-breaking
## figure spaces are measured like text, so the table still fits the card and wraps.
const GAP := "\u2007\u2007\u2007"
## Rows keep a little air above and below; horizontal padding stays 0 (see GAP).
const PAD := "padding=0,3,0,3"
## Every second row is shaded, the header row a little more, and a long table says its headers again: a row can
## be followed across the page, and a column's meaning is never far off (step 554).
const BAND := Color(0.55, 0.8, 1.0, 0.07)
const HEAD_BG := Color(0.55, 0.8, 1.0, 0.13)
const HEAD_CELL := PAD + " bg=#8cccff21"
const REPEAT_HEAD := 12
const REPEAT_MIN := 4


## A table. `head` is the header row (or empty), `rows` an Array of Arrays of strings. The first
## column is bold; the header is dim capitals. Cells can carry BBCode.
static func table(head: Array, rows: Array, first_col_bold: bool = true) -> String:
	var cols: int = head.size() if not head.is_empty() else (rows[0].size() if not rows.is_empty() else 1)
	var headed: bool = head.any(func(p_h): return String(p_h) != "")
	var top := ""
	if headed:
		for i in cols:
			top += "[cell %s expand=1][color=#%s]%s[/color]%s[/cell]" % [HEAD_CELL, hx(UiStyle.FAINT), String(head[i]).to_upper(), GAP if i < cols - 1 else ""]
	var out := "[table=%d]%s" % [cols, top]
	for n in rows.size():
		var r: Array = rows[n]
		if headed and n > 0 and n % REPEAT_HEAD == 0 and rows.size() - n >= REPEAT_MIN:
			out += top
		var band := " bg=#%s" % BAND.to_html() if n % 2 == 1 else ""
		for i in cols:
			var t: String = String(r[i]) if i < r.size() else ""
			if i == 0 and first_col_bold:
				t = "[b]%s[/b]" % t
			out += "[cell %s expand=1%s]%s%s[/cell]" % [PAD, band, t, GAP if i < cols - 1 else ""]
	return out + "[/table]\n\n"


## The card's text width in pixels, a little under the real one (the panel never grows with the screen), at Normal text size.
const PAGE_PX := 850.0

## A page's tables with their columns sized to what they hold. MenuScreen calls it for the page on the card only: measuring
## every page of the book took longer than building it.
## `page` is the text width it has; 0: the plain menu's card.
static func fit(bb: String, page: float = 0.0) -> String:
	if not bb.contains("[table="):
		return bb
	var parts := bb.split("[table=")
	var out := parts[0]
	for i in range(1, parts.size()):
		var cols := int(parts[i].get_slice("]", 0))
		var end := parts[i].find("[/table]")
		var cells := parts[i].substr(0, end).split("[/cell]")
		var shares := _columns(cols, cells, page)
		for k in cells.size() - 1:
			var at := cells[k].find("expand=1")
			if at >= 0:
				cells[k] = cells[k].substr(0, at) + shares[k % cols] + cells[k].substr(at + "expand=1".length())
		out += "[table=" + "[/cell]".join(cells) + parts[i].substr(end)
	return out


## Each column's share of the page, in pixels measured with the card's own fonts, so they add up to the whole width:
## the label (Godot 4.4) gives no room back to a column it has once squeezed. A short column (a name, a number) gets all it
## wants, so "0.5 s" never breaks; the long ones share what is left by how much text they hold, and never get less than
## their longest word. The last column also takes what nobody needs, so a shaded row reaches the edge of the card.
static func _columns(cols: int, cells: PackedStringArray, width: float = 0.0) -> Array:
	var size := UiStyle.px(18)
	var normal := UiStyle.font(0.1, 1)
	var bold := UiStyle.font(0.45, 1)
	var page := width if width > 0.0 else PAGE_PX - UiStyle.grown(MenuScreen.WIDE_GROWS)   # bigger text widens the list beside the card
	var want: Array = []   # the longest line
	var word: Array = []   # the longest word
	var text: Array = []   # the length of it all
	for i in cols:
		var most := 1.0
		var longest := ""
		var all := 1.0
		for k in range(i, cells.size() - 1, cols):
			var f := bold if cells[k].contains("[b]") else normal
			var first := k == 0   # its first piece still has "N]" of the table tag
			for line in _tags().sub("[" + cells[k] if first else cells[k], "", true).split("\n"):
				var px := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				most = maxf(most, px)
				all += px
				for w in line.split(" "):
					if w.length() > longest.length():
						longest = w
		want.append(most + 4.0)
		word.append(minf(bold.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 4.0, page * 0.4))
		text.append(all)
	# Columns that fit in an even share get all they want; the rest share what those leave.
	var left := page
	var wide: Array = range(cols)
	var again := true
	while again and not wide.is_empty():
		again = false
		for i in wide.duplicate():
			if want[i] <= left / wide.size():
				left -= want[i]
				wide.erase(i)
				again = true
	var share := want.duplicate()
	var pool := wide.duplicate()
	again = true
	while again and not pool.is_empty():   # a share under the longest word is raised to it, and the others share again
		again = false
		var weight := 0.0
		for i in pool:
			weight += sqrt(want[i] * text[i])
		for i in pool.duplicate():
			share[i] = left * sqrt(want[i] * text[i]) / weight
		for i in pool.duplicate():
			if share[i] < word[i]:
				share[i] = word[i]
				left -= word[i]
				pool.erase(i)
				again = true
				break
	if wide.is_empty():
		share[-1] += left
	return range(cols).map(func(i): return "expand=%d%s" % [maxi(1, roundi(share[i])), " shrink=false" if i == cols - 1 else ""])


static func _tags() -> RegEx:
	if _tag_rx == null:
		_tag_rx = RegEx.create_from_string("\\[[^\\]]*\\]")
	return _tag_rx

static var _tag_rx: RegEx


static func pct(v: float) -> String:
	var r := v * 100.0
	return ("%d%%" % roundi(r)) if absf(r - roundf(r)) < 0.05 else ("%.1f%%" % r)


static func mult(v: float) -> String:
	return "×%.2f" % v if absf(v * 10.0 - roundf(v * 10.0)) > 0.01 else "×%.1f" % v


static func secs(v: float) -> String:
	return ("%d s" % roundi(v)) if absf(v - roundf(v)) < 0.05 else ("%.1f s" % v)


static func num(v: float) -> String:
	return "%d" % roundi(v)


## Good / bad words, coloured and spelled out.
static func good(t: String) -> String:
	return "[color=#%s]%s[/color]" % [hx(UiStyle.GAIN), t]


static func bad(t: String) -> String:
	return "[color=#%s]%s[/color]" % [hx(UiStyle.LOSS), t]


static func gold(t: String) -> String:
	return "[color=#%s]%s[/color]" % [hx(UiStyle.GOLD), t]


static func dim(t: String) -> String:
	return "[color=#%s]%s[/color]" % [hx(UiStyle.DIM), t]


## What a resistance value does to damage, spelled out: "RES +100: ×0.80 (resists)".
static func res_word(res: float) -> String:
	var m := DamageCalc.elem_mult(res)
	var w := "normal"
	if res >= 300.0:
		w = "heavy resist"
	elif res > 0.0:
		w = "resists"
	elif res < 0.0:
		w = "weak"
	return "%s (%s)" % [mult(m), w]
