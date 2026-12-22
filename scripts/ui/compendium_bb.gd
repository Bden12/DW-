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
const PAD := "padding=0,2,0,2"


## A table. `head` is the header row (or empty), `rows` an Array of Arrays of strings. The first
## column is bold; the header is dim capitals. Cells can carry BBCode.
static func table(head: Array, rows: Array, first_col_bold: bool = true) -> String:
	var cols: int = head.size() if not head.is_empty() else (rows[0].size() if not rows.is_empty() else 1)
	var out := "[table=%d]" % cols
	if head.any(func(p_h): return String(p_h) != ""):
		for i in cols:
			out += "[cell %s][color=#%s]%s[/color]%s[/cell]" % [PAD, hx(UiStyle.FAINT), String(head[i]).to_upper(), GAP if i < cols - 1 else ""]
	for r in rows:
		for i in cols:
			var t: String = String(r[i]) if i < r.size() else ""
			if i == 0 and first_col_bold:
				t = "[b]%s[/b]" % t
			out += "[cell %s]%s%s[/cell]" % [PAD, t, GAP if i < cols - 1 else ""]
	return out + "[/table]\n\n"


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
