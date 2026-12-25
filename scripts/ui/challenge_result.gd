class_name ChallengeResult
extends CanvasLayer
## The end of a Challenge Run (step 545, GDD 24): won or lost, the time, every split against your best, and two ways on.
## It stops the world and works with keyboard, pad and mouse, as every menu does.

signal again
signal leave

const HOLD := 0.7   # s before a button counts: you were just fighting

var _run: ChallengeRun
var _end := {}
var _p: PlayerProgress
var _buttons: Array[Button] = []
var _t := 0.0
var _gone := false


func setup(run: ChallengeRun, ending: Dictionary, p: PlayerProgress) -> void:
	_run = run
	_end = ending
	_p = p
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_tree().paused = true
	var won := _run.state == ChallengeRun.State.DONE
	var edge := UiStyle.GOLD if won else UiStyle.danger()
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.INK, 0.74)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.03, 0.045, 0.075, 0.97), Color(edge, 0.7), Color(0, 0, 0, 0), 12, 30))
	mid.add_child(box)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 640.0 + UiStyle.grown(420.0)
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	_centred(v, "RUN COMPLETE" if won else "RUN OVER", 20, edge, UiStyle.heading_font())
	_centred(v, _run.title(), 40, UiStyle.TEXT, UiStyle.font(0.5, 1))
	_centred(v, "%s  ·  Burden %d%s" % [ChallengeRules.FINISH[_run.finish].name, _run.burden(), "  ·  Strict clock" if _run.strict else ""], 17, UiStyle.DIM)
	_centred(v, ChallengeRun.clock(_run.time), 64, UiStyle.TEXT, UiStyle.font(0.6, 1))
	_centred(v, verdict(_run, _end), 20, UiStyle.GOLD if _end.get("new_best", false) else UiStyle.DIM, UiStyle.font(0.3, 1))
	for id in _end.get("coats", []):
		_centred(v, "New coat: %s. Wear it in any save (Equipment, Coat)." % Coats.ALL[id][0], 18, UiStyle.GOLD)
	v.add_child(UiStyle.fade_line(v.custom_minimum_size.x, Color(edge, 0.5)))
	v.add_child(_table())
	_centred(v, footnote(_run, _p), 16, UiStyle.DIM)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	_button(row, "Run again" if won else "Try again", func(): _go(again))
	_button(row, "Back to title", func(): _go(leave))
	_buttons[0].grab_focus.call_deferred()
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta


func _go(sig: Signal) -> void:
	if _gone or _t < HOLD:
		return
	_gone = true
	Sfx.ui("ui_start" if sig == again else "ui_back", -4.0)
	get_tree().paused = false
	sig.emit()


func _centred(parent: Node, text: String, px: int, col: Color, f: Font = null) -> void:
	var l := UiStyle.label(parent, text, px, col, f)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	UiStyle.font_size(b, 20)
	b.custom_minimum_size = Vector2(220, 48)
	b.add_theme_font_override("font", UiStyle.font(0.3, 1))
	b.add_theme_stylebox_override("normal", UiStyle.panel(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.25), Color(0, 0, 0, 0), 6, 10))
	var lit := UiStyle.panel(Color(UiStyle.DEEP, 0.75), UiStyle.AQUA, Color(0, 0, 0, 0), 6, 10)
	for st in ["focus", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, lit)
	b.pressed.connect(action)
	b.focus_entered.connect(func(): Sfx.ui("ui_move", -10.0))
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	_buttons.append(b)


## Every split: its name, your time, and the difference from the best before this run.
func _table() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 3)
	for r in rows(_run, _end.get("previous", {})):
		var l := UiStyle.label(g, r[0], 18, UiStyle.TEXT if r[1] != "" else UiStyle.FAINT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := UiStyle.label(g, r[1] if r[1] != "" else "not reached", 18, UiStyle.TEXT if r[1] != "" else UiStyle.FAINT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var d := UiStyle.label(g, r[2], 18, UiStyle.gain() if String(r[2]).begins_with("−") else UiStyle.loss())
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.custom_minimum_size.x = 110.0 + UiStyle.grown(90.0)
	return g


## [[name, time or "", delta or ""], ...]
static func rows(run: ChallengeRun, best: Dictionary) -> Array:
	var had: Dictionary = best.get("splits", {})
	var out: Array = []
	var all := ChallengeRules.splits(run.finish)
	for i in all.size():
		var reached := i < run.splits.size()
		var id := String(all[i].id)
		out.append([all[i].name, ChallengeRun.clock(run.splits[i].time) if reached else "",
			ChallengeRun.delta(run.splits[i].time - float(had[id])) if reached and had.has(id) else ""])
	return out


static func verdict(run: ChallengeRun, ending: Dictionary) -> String:
	var old: Dictionary = ending.get("previous", {})
	if run.state != ChallengeRun.State.DONE:
		var n := run.next_split()
		return "You fell on the way to %s." % n.name if not n.is_empty() else "You fell."
	if old.is_empty():
		return "First finish. This is the time to beat."
	var by := run.time - float(old.time)
	return "NEW BEST  %s" % ChallengeRun.delta(by) if ending.get("new_best", false) else "Your best is %s (%s)" % [ChallengeRun.clock(old.time), ChallengeRun.delta(by)]


static func footnote(run: ChallengeRun, p: PlayerProgress) -> String:
	var f := SliceContent.form(p.form_id)
	var bits: Array = ["%s, level %d" % [f.display_name if f else "Cindrel", p.level],
		"1 knock-out" if run.knockouts == 1 else "%d knock-outs" % run.knockouts,
		"one sitting" if run.sittings == 1 else "%d sittings" % run.sittings,
		"%s real time" % ChallengeRun.clock(run.real)]
	return "  ·  ".join(bits)
