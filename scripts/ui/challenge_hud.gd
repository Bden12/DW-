class_name ChallengeHud
extends PanelContainer
## A Challenge Run's panel on the HUD (step 545, GDD 24), at the top of the right column over the dungeon timer: the run's name
## and rules, its clock, the split you are on the way to against your best, and the ember or the weapon's countdown.
## Ahead and behind are said by the sign and a word; the colour only helps (GDD 16).

const WIDTH := 248.0

var director: ChallengeDirector
var _time: Label
var _split: Label
var _note: Label
var _bar: EmberBar
var _icons: HBoxContainer


## The ember: a bar that burns from the right, with its seconds. Under LOW_EMBER it flickers and says LOW.
class EmberBar:
	extends Control
	var share := 1.0
	var low := false
	var t := 0.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(UiStyle.INK, 0.85))
		var hot := UiStyle.danger() if low else UiStyle.GOLD
		var w := size.x * share
		draw_rect(Rect2(0, 0, w, size.y), Color(hot, 0.85 + (0.15 * sin(t * 14.0) if low else 0.0)))
		draw_rect(Rect2(maxf(w - 3.0, 0.0), -2, 3, size.y + 4), Color(1, 0.97, 0.88))   # the burning end
		draw_rect(r, Color(hot, 0.5), false, 1.0)


func setup(d: ChallengeDirector) -> void:
	director = d
	var run := d.run
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.INK, 0.78), Color(UiStyle.AQUA, 0.3), Color(UiStyle.AQUA, 0.9), 6, 9))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var name_l := UiStyle.label(head, run.title().to_upper(), 14, UiStyle.AQUA, UiStyle.font(0.35, 2))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_icons = head
	for id in run.rules:
		head.add_child(UiIcon.make(icon_of(id, run.rank(id)), UiStyle.TEXT, 18, 0, false))
	_time = UiStyle.label(v, "0:00.0", 34, UiStyle.TEXT, UiStyle.font(0.55, 0))
	_split = UiStyle.label(v, "", 14, UiStyle.DIM)
	_split.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_split.custom_minimum_size.x = WIDTH - 18.0
	if run.has(&"ember"):
		_bar = EmberBar.new()
		_bar.custom_minimum_size = Vector2(WIDTH - 18.0, 9)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(_bar)
	if run.has(&"ember") or run.has(&"fickle"):
		_note = UiStyle.label(v, "", 14, UiStyle.TEXT)
		_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_note.custom_minimum_size.x = WIDTH - 18.0
	refresh(0.0)


## A rule's icon; the sworn arm shows the type it is sworn to.
static func icon_of(id: StringName, rank: int) -> String:
	if id == &"sworn":
		return GameMenus.WEAPON_ICONS[rank - 1]
	return ChallengeRules.ALL[id].icon


func _process(delta: float) -> void:
	refresh(delta)


func refresh(delta: float) -> void:
	var run := director.run
	_time.text = ChallengeRun.clock(run.time)
	_time.add_theme_color_override("font_color", UiStyle.TEXT if run.started else UiStyle.DIM)
	var line := split_line(director)
	_split.text = line[0]
	_split.add_theme_color_override("font_color", line[1])
	if _bar != null:
		_bar.t += delta
		_bar.share = run.ember / ChallengeRun.EMBER_FULL
		_bar.low = run.ember <= ChallengeDirector.LOW_EMBER
		_bar.queue_redraw()
	if _note != null:
		var parts: Array = []
		if run.has(&"ember"):
			parts.append("Ember %d s%s" % [ceili(run.ember), "  LOW" if _bar.low else ""])
		if run.has(&"fickle"):
			parts.append("Weapon turns in %d s" % maxi(ceili(run.fickle), 0))
		_note.text = "\n".join(parts)
		var alarm: bool = (_bar != null and _bar.low) or (run.has(&"fickle") and run.fickle <= ChallengeDirector.TURN_WARN)
		_note.add_theme_color_override("font_color", UiStyle.GOLD if alarm else UiStyle.TEXT)


## [text, colour]: the split just passed for a few seconds, else the next one, with how far behind you are once your best has gone by.
static func split_line(d: ChallengeDirector) -> Array:
	var run := d.run
	if not run.started:
		return ["Starts when you move", UiStyle.DIM]
	if not d.flash.is_empty():
		var f := d.flash
		var head := "%s  %s" % [f.name, ChallengeRun.clock(f.time)]
		if f.gold:
			head += "  BEST SPLIT"
		if is_nan(f.delta):
			return [head, UiStyle.GOLD if f.gold else UiStyle.TEXT]
		return ["%s\n%s %s" % [head, ChallengeRun.delta(f.delta), "ahead" if f.delta < 0.0 else "behind"],
			UiStyle.GOLD if f.gold else (UiStyle.gain() if f.delta < 0.0 else UiStyle.loss())]
	var n := run.next_split()
	if n.is_empty():
		return ["Finished", UiStyle.GOLD]
	var best := d.best_split(n.id)
	if is_nan(best):
		return ["Next: %s" % n.name, UiStyle.DIM]
	if run.time > best:
		return ["Next: %s\n%s behind" % [n.name, ChallengeRun.delta(run.time - best)], UiStyle.loss()]
	return ["Next: %s\nBest %s" % [n.name, ChallengeRun.clock(best)], UiStyle.DIM]
