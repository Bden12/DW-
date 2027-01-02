class_name Hud
extends CanvasLayer
## The in-game HUD (GDD 16). Built on what HUD research agrees on: rank by importance, keep it
## at the edges for peripheral reading, bars over numbers, colour never alone, and show
## situational things (boss bar, prompts, timer) only when they matter.
##   top left      vitals: a medallion in your element with your level, HP (green → amber →
##                 danger red, with a trailing "damage" chip), MP, XP; under it, what you're
##                 holding: weapon (rarity colour) and its tech toward the next grade, spell, relic
##   top right     the minimap, gold and shards, the dungeon timer, the goal line (not in boss fights or sieges)
##   top centre    the boss bar (only in a boss fight); the siege panel (wave, Wardheart bar in
##                 blue with its percent, sap, what comes next) while the Gate Siege is on; under it a band
##                 when a lane breaks through (BreachAlert); edge markers for the heart and offers
##   bottom centre the four quick slots (the selected one lit), the use/talk prompt above them
##   bottom left   the message log, lines fading as they age
##   bottom right  "H Controls": every control in an overlay (kept off the screen otherwise)
## Public API (unchanged): player, prompt_source, timer_source, boss, minimap, message(), banner().

var player: PlayerController
## Returns the interact prompt to show ("" = none).
var prompt_source: Callable
## The boss whose bar is shown at the top (mini-boss or boss), if any.
var boss: Enemy
## The Gate Siege in the field (GDD 19), shown while it is on.
var siege: GateSiege
var _alarm_label: Label   # step 227 (R3-09): the lab alarm's bell and pips
## Returns the run timer line ("" = hide).
var timer_source: Callable
var minimap: Minimap
var _messages: Array = []   # [text, time_left, total, times said, important]
const LOG_MAX := 6
var _controls_text: RichTextLabel
var _controls_close: Label
var _t := 0.0

var _medal: Medallion
var _name: Label
var _hp: Bar
var _hp_text: Label
var _mp: Bar
var _mp_text: Label
var _xp: Bar
var _status_row: HBoxContainer
## Enums.Status -> its UiIcon in the row.
var _status_icons := {}
var _meters := {}
var _weapon_icon: UiIcon
var _weapon: Label
var _tech: Bar
var _tech_text: Label
## Step 516: one line for each spell slot: {icon, row, name (Label), key (what its keycap says)}.
var _spells: Array = []
var _relic_icon: UiIcon
var _relic: Label
var _relic2_icon: UiIcon
var _relic2: Label
var _favs: FavStrip
## Step 378: weapon, spell and relic names fade after a quiet spell (no fight, no change).
const FADE_AFTER := 6.0
const FADE_TO := 0.5
const FADE_TIME := 0.6
const LOADOUT_Y := 142.0      # below the status row
const TOOL_COL := Color(0.75, 0.92, 1.0)   # the star anchors' blue-white
var _tool_icon: UiIcon
var _tool_row: HBoxContainer
var _tool_last := ""
var _quiet := 0.0
var _last_loadout: Array = []
var _last_mp := 0.0
var _watched: PlayerController
var _gold: Label
var _shards: Label
var _timer_box: PanelContainer
var _timer: Label
var run_panel: Control   # step 545: a Challenge Run's panel, over the dungeon timer; null in the story
const GOAL_TICK := 0.5   # step 383: how often the goal line is worked out again
const GOAL_Y := 304.0
var _goal: Label
var _goal_id: StringName = &""
var _goal_wait := 0.0
var _goal_of: PlayerProgress
var _jobs_ready := -1   # step 467: jobs done and not collected, as last seen (-1 = not looked yet)
var _log: VBoxContainer
var _prompt_box: PanelContainer
var _prompt_row: HBoxContainer
var _prompt_last := ""
var _slots: Array = []      # [panel, icon, key label, name label, count label]
var _slot_boxed := -1       # the chosen disk slot its boxes show
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: Bar
var _break_bar: Bar
var _boss_state: Label
var _center: Label
var _grade_row: HBoxContainer      # step 295: the laser run grade banner's marks (filled = the grade, 1-3)
var _grade_t := 0.0
var _siege_box: VBoxContainer
var _siege_title: Label
var _order_row: HBoxContainer      # step 500: "Attack the Rotbloom: ..." for the whole last stage
var _order: Label
var _heart_marker: HeartMarker
var _offer_marker: HeartMarker
var breach_alert: BreachAlert
var _siege_bar: Bar
var _siege_next: Label
var _siege_offer: Label
var _heart_bar: Bar
var _heart_break: Bar
var _controls: PanelContainer
var _help: HBoxContainer


## A rounded bar with a trailing chip: when it drops, the lost part lingers in white and drains.
class Bar:
	extends Control
	var value := 1.0
	var max_value := 1.0
	var lag := 1.0
	var fill := SignalPalette.get_color("hp_ok"):
		set(v):
			if v != fill:
				fill = v
				queue_redraw()
	var back := Color(0, 0, 0, 0.45)
	var edge := Color(1, 1, 1, 0.18)
	## Shares of the bar (step 427): `line` a mark to be above (a Knell's toll), `tail` the last part of the fill about to go (a bell-wound). 0: none.
	var line := 0.0:
		set(v):
			if v != line:
				line = v
				queue_redraw()
	var tail := 0.0:
		set(v):
			if v != tail:
				tail = v
				queue_redraw()

	func set_value(v: float, m: float) -> void:
		var top := maxf(m, 0.001)
		var now := clampf(v, 0.0, top)
		if top == max_value and now == value:
			return   # step 522: called every frame, drawn only when it moves
		max_value = top
		value = now
		if value > lag:
			lag = value
		queue_redraw()

	func _process(delta: float) -> void:
		if lag > value:
			lag = maxf(value, lag - max_value * delta * 0.6)
			queue_redraw()

	func _draw() -> void:
		var r := size.y * 0.5
		var box := StyleBoxFlat.new()
		box.bg_color = back
		box.border_color = edge
		box.set_border_width_all(1)
		box.set_corner_radius_all(int(r))
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var lw := inner.size.x * clampf(lag / max_value, 0.0, 1.0)
		var vw := inner.size.x * clampf(value / max_value, 0.0, 1.0)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(r))
		if lw > vw + 0.5:
			sb.bg_color = Color(1, 1, 1, 0.75)
			draw_style_box(sb, Rect2(inner.position, Vector2(lw, inner.size.y)))
		if vw > 0.5:
			sb.bg_color = fill
			draw_style_box(sb, Rect2(inner.position, Vector2(vw, inner.size.y)))
			# A highlight along the top: reads as a lit glass tube rather than a flat stripe.
			draw_rect(Rect2(inner.position + Vector2(r * 0.5, 1), Vector2(maxf(vw - r, 0.0), maxf(inner.size.y * 0.25, 1.0))),
				Color(1, 1, 1, 0.22))
		var tw := minf(inner.size.x * tail, vw)
		if tw > 0.5:   # hatched, so it reads without its colour
			var at := inner.position + Vector2(vw - tw, 0)
			draw_rect(Rect2(at, Vector2(tw, inner.size.y)), Color(1.0, 0.86, 0.66, 0.5))
			var x := 0.0
			while x < tw - 2.0:
				draw_line(at + Vector2(x, inner.size.y), at + Vector2(minf(x + 6.0, tw), 0), Color(0.25, 0.1, 0.05, 0.7), 1.5)
				x += 7.0
		if line > 0.0:
			var lx := inner.position.x + inner.size.x * line
			draw_rect(Rect2(lx - 2.5, -4, 5, size.y + 8), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(lx - 1.0, -3, 2, size.y + 6), UiStyle.danger().lightened(0.35) if value / max_value <= line else Color.WHITE)


## Your medallion: a ring in your element's glow, a shard at its heart, your level on a badge.
class Medallion:
	extends Control
	var ring := UiStyle.AQUA:
		set(v):
			if v != ring:
				ring = v
				queue_redraw()
	var level := 1:
		set(v):
			if v != level:
				level = v
				queue_redraw()
	var pulse := 0.0:
		set(v):
			if v != pulse:
				pulse = v
				queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		draw_circle(c, r + 3.0, Color(ring, 0.18 + 0.12 * pulse))
		draw_circle(c, r, Color(0.04, 0.07, 0.11, 0.95))
		draw_arc(c, r, 0, TAU, 48, ring, 3.0, true)
		draw_arc(c, r - 6.0, 0, TAU, 48, Color(ring, 0.25), 1.0, true)
		var k := r * 0.55
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.62, 0), c + Vector2(0, k), c + Vector2(-k * 0.62, 0)]),
			ring.lightened(0.2))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.62, 0), c]), Color(1, 1, 1, 0.35))
		var grow := UiStyle.grown(20.0)
		var badge := Rect2(c + Vector2(-17 - grow * 0.5, r - 12), Vector2(34 + grow, 20 + grow))
		var st := StyleBoxFlat.new()
		st.bg_color = UiStyle.INK
		st.border_color = ring
		st.set_border_width_all(1)
		st.set_corner_radius_all(9)
		draw_style_box(st, badge)
		var f := UiStyle.font(0.45, 0)
		var txt := str(level)
		var fs := UiStyle.px(15)
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - w * 0.5, badge.position.y + 15.5 + grow * 0.8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)


func _ready() -> void:
	# Keep updating behind menus (gold, gear) while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.ensure_loaded()
	_build_vitals()
	_build_loadout()
	_build_right()
	_build_log()
	_build_prompt()
	_build_slots()
	_build_boss()
	_build_siege()
	_build_alarm()
	_center = UiStyle.label(self, "", 44, UiStyle.TEXT, UiStyle.font(0.5, 6), 10)
	_center.position = Vector2(0, 250)
	_center.size = Vector2(1600, 70)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.pivot_offset = Vector2(800, 35)
	_grade_row = HBoxContainer.new()
	_grade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_grade_row.position = Vector2(0, 322)
	_grade_row.size = Vector2(1600, 40)
	_grade_row.add_theme_constant_override("separation", 12)
	_grade_row.visible = false
	add_child(_grade_row)
	_build_controls()
	add_to_group(GameSettings.TEXT_GROUP)
	_layout_text()


## Step 387: the Text size option changed.
func apply_text_size() -> void:
	UiStyle.rescale(self)
	_rebuild_log()
	_layout_text()
	_prompt_last = ""   # the prompt is rebuilt, and re-centred, on the next frame
	for c in [_medal, _favs] + _slots.map(func(s): return s[5]):
		(c as Control).queue_redraw()
	if _controls.visible:
		_place_controls.call_deferred()


## Places whatever holds text: at Normal these are the built positions, bigger text pushes its neighbours.
func _layout_text() -> void:
	var s := UiStyle.text_scale()
	_name.position.y = 14.0 - UiStyle.grown(30.0)
	_hp_text.position.y = 44.0 - UiStyle.grown(10.0)
	_mp_text.position.y = 65.0 - UiStyle.grown(10.0)
	var y := LOADOUT_Y
	_weapon.position.y = y - 2.0
	_tech.position.y = y + roundf(26.0 * s)
	_tech_text.position.y = y + roundf(20.0 * s)
	for i in _spells.size():
		_spells[i].icon.position.y = y + roundf((44.0 + 28.0 * i) * s)
		_spells[i].row.position.y = y + roundf((44.0 + 28.0 * i) * s)
	_favs.position.y = y + roundf(158.0 * s)   # _layout_relics closes it up under the relics worn
	_timer_box.position.y = 304.0 + UiStyle.grown(28.0)
	_timer_box.size = Vector2(248, 0)
	for i in _slots.size():
		var p: Control = _slots[i][0]
		var w := 172.0 + UiStyle.grown(140.0)
		p.custom_minimum_size.x = w
		p.size = Vector2(w, 54.0)
		p.position.x = 800.0 - 2.0 * (w + 8.0) + i * (w + 8.0) + 4.0
		p.position.y = _slot_y()
	_log.grow_vertical = Control.GROW_DIRECTION_BEGIN   # a full log of long lines climbs, never off the bottom
	_log.size.x = 450.0 * s
	_log.position.y = 540.0
	_log.size.y = 260.0
	for l in [_boss_name, _boss_state, _center]:
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if s > 1.0 else TextServer.AUTOWRAP_OFF
	_boss_state.custom_minimum_size.x = 560.0 if s > 1.0 else 0.0
	_boss_name.custom_minimum_size.x = 560.0 if s > 1.0 else 0.0
	_grade_row.position.y = 322.0 + UiStyle.grown(44.0)


## Step 545: a Challenge Run's panel takes the top of the right column; the dungeon timer and the goal line move down under it.
func set_run_panel(p: Control) -> void:
	run_panel = p
	add_child(p)
	_stack_right()


func _right_y() -> float:
	return 304.0 + UiStyle.grown(28.0)


func _stack_right() -> void:
	if not is_instance_valid(run_panel):
		return
	run_panel.position = Vector2(1336, _right_y())
	if run_panel.size != run_panel.get_combined_minimum_size():
		run_panel.reset_size()
	_timer_box.position.y = run_panel.position.y + run_panel.size.y + 6.0


func _slot_y() -> float:
	return 828.0 - UiStyle.grown(48.0)


## Step 387: with bigger text the top centre stacks: siege, then boss, then the lab alarm, each under the last.
func _stack_top() -> void:
	var grow := UiStyle.text_scale() > 1.0
	var floor_y := 0.0
	if _siege_box.visible:
		floor_y = _siege_box.position.y + _siege_box.get_combined_minimum_size().y
	_boss_box.position.y = floor_y + 6.0 if grow and floor_y > 0.0 else 18.0
	if _boss_box.visible:
		floor_y = maxf(floor_y, _boss_box.position.y + _boss_box.get_combined_minimum_size().y)
	if breach_alert != null and _siege_box.visible:   # under the siege panel, and under the boss bar if both show
		breach_alert.position.y = maxf(150.0, floor_y + 8.0)
		if breach_alert.visible:   # an edge marker clamped to the top gives way to the band (its arrow reaches up 40)
			for marker in [_heart_marker, _offer_marker]:
				marker.position.y = maxf(marker.position.y, breach_alert.position.y + breach_alert.size.y + 46.0)
	if _alarm_label != null:
		_alarm_label.position.y = maxf(120.0, floor_y + 4.0) if grow else 120.0


func _build_vitals() -> void:
	var plate := TextureRect.new()
	plate.name = "VitalsShade"
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(1, 0)   # clear by the right and bottom edges, not only at the corner: no box to see (step 518)
	var gr := Gradient.new()
	gr.set_color(0, Color(UiStyle.INK, 0.66))
	gr.set_color(1, Color(UiStyle.INK, 0.0))
	gr.add_point(0.6, Color(UiStyle.INK, 0.45))
	g.gradient = gr
	plate.texture = g
	plate.position = Vector2(0, 0)
	plate.size = Vector2(860, 420)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	_medal = Medallion.new()
	_medal.position = Vector2(18, 16)
	_medal.size = Vector2(84, 84)
	add_child(_medal)
	_name = UiStyle.label(self, "", 22, UiStyle.TEXT, UiStyle.font(0.45, 1), 6)
	_name.position = Vector2(114, 14)
	_hp = Bar.new()
	_hp.position = Vector2(114, 46)
	_hp.size = Vector2(320, 18)
	add_child(_hp)
	_hp_text = UiStyle.label(self, "", 14, UiStyle.TEXT, UiStyle.font(0.4, 1), 5)
	_hp_text.position = Vector2(442, 44)
	_mp = Bar.new()
	_mp.fill = UiStyle.MP
	_mp.position = Vector2(114, 70)
	_mp.size = Vector2(250, 11)
	add_child(_mp)
	_mp_text = UiStyle.label(self, "", 13, UiStyle.DIM, UiStyle.font(0.3, 1), 5)
	_mp_text.position = Vector2(372, 65)
	_xp = Bar.new()
	_xp.fill = UiStyle.XP
	_xp.position = Vector2(114, 88)
	_xp.size = Vector2(250, 5)
	add_child(_xp)
	# Statuses (GDD 17 A): a row of icons under the bars, each with a timer sweep and stack pips;
	# debuffs rimmed red (danger), buffs blue.
	_status_row = HBoxContainer.new()
	_status_row.position = Vector2(114, 100)
	_status_row.add_theme_constant_override("separation", 5)
	_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_row)


func _build_loadout() -> void:
	var y := LOADOUT_Y
	_weapon_icon = UiIcon.make("slash", UiStyle.TEXT, 30)
	_weapon_icon.position = Vector2(18, y)
	add_child(_weapon_icon)
	_weapon = UiStyle.label(self, "", 17, UiStyle.TEXT, UiStyle.font(0.3, 0), 5)
	_weapon.position = Vector2(56, y - 2)
	_tech = Bar.new()
	_tech.fill = Color(UiStyle.AQUA, 0.9)
	_tech.position = Vector2(56, y + 26)
	_tech.size = Vector2(150, 5)
	add_child(_tech)
	_tech_text = UiStyle.label(self, "", 13, UiStyle.DIM, UiStyle.font(0.2, 1), 4)
	_tech_text.position = Vector2(214, y + 20)
	for i in PlayerInput.SPELL_ACTIONS.size():
		var icon := UiIcon.make("spell", UiStyle.MP, 24)
		icon.position = Vector2(21, y + 44 + 28 * i)
		add_child(icon)
		var row := HBoxContainer.new()
		row.position = Vector2(56, y + 44 + 28 * i)
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_spells.append({"icon": icon, "row": row, "name": UiStyle.label(row, "", 15, UiStyle.TEXT, UiStyle.font(0.2, 0), 5), "key": ""})
	_relic_icon = UiIcon.make("relic", UiStyle.GOLD, 24)
	_relic_icon.position = Vector2(21, y + 100)
	add_child(_relic_icon)
	_relic = UiStyle.label(self, "", 15, UiStyle.TEXT, UiStyle.font(0.2, 0), 5)
	_relic.position = Vector2(56, y + 101)
	_relic2_icon = UiIcon.make("relic", UiStyle.GOLD, 24)
	_relic2_icon.position = Vector2(21, y + 128)
	add_child(_relic2_icon)
	_relic2 = UiStyle.label(self, "", 15, UiStyle.TEXT, UiStyle.font(0.2, 0), 5)
	_relic2.position = Vector2(56, y + 129)
	# Step 532: the tool in hand (the Starhook, the Sunlens), its button, and the button that swaps it. No tool, no line.
	_tool_icon = UiIcon.make("hook", TOOL_COL, 24)
	_tool_icon.position = Vector2(21, y + 128)
	_tool_icon.visible = false
	add_child(_tool_icon)
	_tool_row = HBoxContainer.new()
	_tool_row.position = Vector2(56, y + 128)
	_tool_row.add_theme_constant_override("separation", 8)
	_tool_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_row.visible = false
	add_child(_tool_row)
	# The four favourite weapons (C2): a numbered cell each, the one in hand lit and outlined.
	_favs = FavStrip.new()
	_favs.position = Vector2(20, y + 158)
	_favs.size = Vector2(FavStrip.CELL * 4 + FavStrip.GAP * 3, FavStrip.CELL)
	_favs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_favs)


func _build_right() -> void:
	minimap = Minimap.new()
	minimap.position = Vector2(1336, 16)
	minimap.size = Vector2(248, 248)
	add_child(minimap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.position = Vector2(1236, 270)
	row.size = Vector2(348, 28)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	row.add_child(UiIcon.make("gold", UiStyle.GOLD, 20, 0, false))
	_gold = UiStyle.label(row, "", 17, UiStyle.TEXT, UiStyle.font(0.35, 1), 5)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(10, 0)
	row.add_child(gap)
	row.add_child(UiIcon.make("shard", UiStyle.AQUA, 20, 0, false))
	_shards = UiStyle.label(row, "", 17, UiStyle.TEXT, UiStyle.font(0.35, 1), 5)
	_timer_box = PanelContainer.new()
	_timer_box.add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.INK, 0.72), Color(UiStyle.AQUA, 0.3), Color(0, 0, 0, 0), 6, 8))
	_timer_box.position = Vector2(1336, 304)
	_timer_box.custom_minimum_size = Vector2(248, 0)
	_timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_timer_box)
	_timer = UiStyle.label(_timer_box, "", 15, UiStyle.TEXT, UiStyle.font(0.25, 1))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # at every text size (step 465): a Distorted run's list ran off the screen
	_timer.custom_minimum_size.x = 232.0
	_goal = UiStyle.label(self, "", 15, Color(UiStyle.TEXT, 0.85), UiStyle.font(0.25, 1), 5)
	_goal.position = Vector2(1284, GOAL_Y)
	_goal.custom_minimum_size = Vector2(300, 0)
	_goal.size = Vector2(300, 0)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.visible = false
	_help = HBoxContainer.new()
	_help.position = Vector2(1384, 862)
	_help.size = Vector2(200, 26)
	_help.alignment = BoxContainer.ALIGNMENT_END
	_help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_help)
	_refresh_help()


func _build_log() -> void:
	_log = VBoxContainer.new()
	_log.position = Vector2(18, 540)
	_log.size = Vector2(450, 260)
	_log.alignment = BoxContainer.ALIGNMENT_END
	_log.add_theme_constant_override("separation", 3)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)


func _build_prompt() -> void:
	_prompt_box = PanelContainer.new()
	_prompt_box.add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.INK, 0.8), Color(UiStyle.AQUA, 0.45), Color(0, 0, 0, 0), 18, 10))
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_box)
	_prompt_row = HBoxContainer.new()
	_prompt_row.add_theme_constant_override("separation", 10)
	_prompt_box.add_child(_prompt_row)
	_prompt_box.visible = false


func _build_slots() -> void:
	for i in 4:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(172, 54)
		p.position = Vector2(800 - 2 * 180 + i * 180 + 4, 828)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		p.add_child(h)
		var key := UiStyle.keycap(str(i + 1), false, 12)
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(key)
		var icon := UiIcon.make("disk", UiStyle.AQUA, 34)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var name_l := UiStyle.label(v, "", 13, UiStyle.TEXT, UiStyle.font(0.25, 0))
		name_l.clip_text = true
		name_l.custom_minimum_size = Vector2(80, 0)
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var cnt := UiStyle.label(v, "", 16, UiStyle.TEXT, UiStyle.font(0.45, 1))
		var sweep := DiskSweep.new()
		sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(sweep)
		_slots.append([p, icon, key, name_l, cnt, sweep])


func _build_boss() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(580, 18)
	_boss_box.size = Vector2(560, 50)
	_boss_box.add_theme_constant_override("separation", 4)
	add_child(_boss_box)
	_boss_name = UiStyle.label(_boss_box, "", 18, UiStyle.TEXT, UiStyle.font(0.45, 5), 6)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = Bar.new()
	_boss_bar.fill = UiStyle.danger()
	_boss_bar.custom_minimum_size = Vector2(560, 14)
	_boss_box.add_child(_boss_bar)
	# The break gauge (GDD 18): a thin gold bar under the HP; full, the boss is toppled.
	_break_bar = Bar.new()
	_break_bar.fill = UiStyle.GOLD
	_break_bar.custom_minimum_size = Vector2(560, 6)
	_boss_box.add_child(_break_bar)
	_boss_state = UiStyle.label(_boss_box, "", 13, UiStyle.AQUA, UiStyle.font(0.35, 4), 4)
	_boss_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.visible = false


## Step 227 (R3-09): the lab alarm, top centre under the siege box. Shape and number (bell, filled and empty pips), not colour alone.
func _build_alarm() -> void:
	_alarm_label = UiStyle.label(self, "", 22, Color(1.0, 0.8, 0.4), UiStyle.font(0.5, 5), 6)
	_alarm_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_alarm_label.offset_left = -300.0
	_alarm_label.offset_right = 300.0
	_alarm_label.offset_top = 120.0
	_alarm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alarm_label.visible = false


## `text` is LabAlarm.hud_text(): empty hides it.
func set_alarm(text: String) -> void:
	if _alarm_label == null:
		return
	_alarm_label.text = "🔔 " + text if text != "" else ""
	_alarm_label.visible = text != ""


## An Ordeal's goal (step 571): the scene hands it the field's Ordeal.
var ordeal_panel: OrdealPanel


func _build_siege() -> void:
	ordeal_panel = OrdealPanel.new()
	add_child(ordeal_panel)
	_siege_box = VBoxContainer.new()
	# Centred at the top and clear of the minimap (design space is 1600 wide): the box is a fixed
	# 700 wide (between the vitals on the left and the minimap on the right), so the long
	# "NEXT · LANE 1: ..." line wraps inside it instead of widening the box past the screen edge.
	_siege_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_siege_box.offset_left = -350.0
	_siege_box.offset_right = 350.0
	_siege_box.offset_top = 18.0
	_siege_box.offset_bottom = 114.0
	_siege_box.grow_vertical = Control.GROW_DIRECTION_END
	_siege_box.add_theme_constant_override("separation", 4)
	_siege_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_siege_box)
	_siege_title = UiStyle.label(_siege_box, "", 18, UiStyle.TEXT, UiStyle.font(0.45, 5), 6)
	_siege_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_order_row = HBoxContainer.new()
	_order_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_order_row.add_theme_constant_override("separation", 8)
	_order_row.visible = false
	_siege_box.add_child(_order_row)
	_order_row.add_child(UiIcon.make("enemy", UiStyle.danger(), 30.0))
	_order = UiStyle.label(_order_row, "", 17, UiStyle.danger(), UiStyle.font(0.5, 1), 7)
	_order.custom_minimum_size.x = 600.0   # the panel's own width: it wraps, never widens over the vitals
	_order.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_order.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heart_marker = HeartMarker.new()
	add_child(_heart_marker)
	_offer_marker = HeartMarker.new("offer", UiStyle.safe())
	add_child(_offer_marker)
	breach_alert = BreachAlert.new()
	breach_alert.position = Vector2(450, 150)
	add_child(breach_alert)
	# The Wardheart's bar is blue (friendly, art README §2); its percent is written too.
	_siege_bar = Bar.new()
	_siege_bar.fill = Color(0.3, 0.65, 1.0)
	_siege_bar.custom_minimum_size = Vector2(0, 14)
	_siege_box.add_child(_siege_bar)
	# The Rotbloom heart's HP (red: an enemy) with its break gauge (gold) under it, while it stands.
	_heart_bar = Bar.new()
	_heart_bar.fill = UiStyle.danger()
	_heart_bar.custom_minimum_size = Vector2(0, 14)
	_heart_bar.visible = false
	_siege_box.add_child(_heart_bar)
	_heart_break = Bar.new()
	_heart_break.fill = Color(0.95, 0.75, 0.25)
	_heart_break.custom_minimum_size = Vector2(0, 6)
	_heart_break.visible = false
	_siege_box.add_child(_heart_break)
	_siege_next = UiStyle.label(_siege_box, "", 13, UiStyle.AQUA, UiStyle.font(0.35, 4), 4)
	_siege_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_siege_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The Wardheart's open offer and the deals you hold (`SiegeOffers`), in white so it doesn't read as the next wave.
	_siege_offer = UiStyle.label(_siege_box, "", 14, UiStyle.TEXT, UiStyle.font(0.45, 4), 5)
	_siege_offer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_siege_offer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_siege_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_siege_box.visible = false


func _update_siege() -> void:
	var on := is_instance_valid(siege) and siege.active()
	_siege_box.visible = on
	var target: RotHeart = siege.target_heart() if on else null
	_heart_marker.point_at(null if minimap.expanded else target, player)
	var offered := on and siege.offers.is_open() and not minimap.expanded
	_offer_marker.point_at_spot(siege.to_global(siege.heart) if offered else null, player,
		"Offer: until wave %d" % siege.offers.closes_at if offered else "")
	_order_row.visible = target != null
	if not on:
		breach_alert.clear()
		return
	if target != null:
		_order.text = siege.order_text()
	_siege_bar.set_value(siege.heart_hp, GateSiege.HEART_MAX)
	_siege_title.text = "%s   ·   WARDHEART %d%%   ·   SAP %d" % [
		siege.status_text(), roundi(siege.heart_fraction() * 100.0), siege.sap]
	_siege_next.text = siege.next_wave_text()
	_siege_offer.text = siege.offers.status_text()
	_siege_offer.visible = _siege_offer.text != ""
	var h := siege.rot_heart if is_instance_valid(siege.rot_heart) else null
	_heart_bar.visible = h != null
	_heart_break.visible = h != null
	if h:
		_heart_bar.set_value(h.hp, h.max_hp)
		_heart_break.set_value(h.break_gauge, h.break_max)


## Step 649: a lane has broken through to the Wardheart.
func breach(from: GateSiege) -> void:
	siege = from
	if breach_alert.leak(from.last_leak_lane, from.heart_fraction(), from.maws):
		Sfx.ui("siege_breach", 0.0 if breach_alert.low else -3.0)


## Step 649: the band across the top of the screen when the Wardheart is hit. Leaks close together share one alert (it
## updates, without a new flash or sound); falling under `LOW` flashes once more, in a taller form. One soft pulse,
## no strobe. It sits under the siege panel, well above the ground telegraphs.
class BreachAlert:
	extends Control
	const HOLD := 3.5       # s it stays after the last hit
	const FLASH := 0.6      # s the one pulse takes
	const LOW := 0.3        # the Wardheart's share under which it takes the stronger form
	const WIDTH := 700.0
	var left := 0.0
	var share := 1.0
	var low := false
	var lanes: Array[int] = []      # lane indices in this alert
	var mouths := {}                # lane -> its maw's place, for the arrows
	var flashes := 0
	var _flash := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		size = Vector2(WIDTH, 44)

	## A hit on the Wardheart, `lane` < 0 when no lane did it. True when it flashed (a new alert, or the drop under LOW).
	func leak(lane: int, heart_share: float, maws: Array = []) -> bool:
		var fresh := left <= 0.0
		if fresh:
			lanes.clear()
			mouths.clear()
			low = false
		var worse := not low and heart_share < LOW
		share = heart_share
		low = heart_share < LOW
		if lane >= 0:
			if not lanes.has(lane):
				lanes.append(lane)
				lanes.sort()
			if lane < maws.size():
				mouths[lane] = maws[lane]
		left = HOLD
		size.y = 62.0 if low else 44.0
		visible = true
		if fresh or worse:
			_flash = FLASH
			flashes += 1
		queue_redraw()
		return fresh or worse

	func tick(delta: float) -> void:
		if left <= 0.0:
			return
		left -= delta
		_flash = maxf(_flash - delta, 0.0)
		visible = left > 0.0
		queue_redraw()

	func clear() -> void:
		left = 0.0
		visible = false

	func title() -> String:
		var what := "THE WARDHEART IS STRUCK"
		if not lanes.is_empty():
			var numbers := lanes.map(func(i): return str(i + 1))
			what = "BREAKING THROUGH: LANE%s %s" % ["S" if lanes.size() > 1 else "", " + ".join(numbers)]
		return what

	func detail() -> String:
		return ("WARDHEART FAILING: %d%% LEFT" if low else "Wardheart %d%% left") % ceili(share * 100.0)

	func _draw() -> void:
		var glow := _flash / FLASH
		var red := UiStyle.danger()
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(box, Color(0.05, 0.02, 0.03, 0.78).lerp(Color(red, 0.9), glow * 0.7))
		for y in [0.0, size.y - (4.0 if low else 2.0)]:
			draw_rect(Rect2(0, y, size.x, 4.0 if low else 2.0), red)
		var font := UiStyle.font(0.5, 2)
		var fs := UiStyle.px(21)
		var line := title() if low else "%s   ·   %s" % [title(), detail()]
		while fs > 12 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 150.0:
			fs -= 1
		_text(font, line, fs, 28.0, UiStyle.TEXT)
		if low:
			_text(font, detail(), UiStyle.px(17), 52.0, UiStyle.GOLD)
		var x := 26.0
		for i in lanes:
			if mouths.has(i):
				_arrow(Vector2(x, size.y * 0.5), mouths[i])
				x += 30.0

	func _text(font: Font, line: String, fs: int, y: float, col: Color) -> void:
		var at := Vector2((size.x - font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5, y)
		draw_string_outline(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, UiStyle.INK)
		draw_string(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	## Toward a lane's mouth from the middle of the view (the ground turned as the camera sees it, as on the map).
	func _arrow(at: Vector2, mouth: Vector3) -> void:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam == null:
			return
		var ahead := cam.global_position
		var f := -cam.global_transform.basis.z
		if absf(f.y) > 0.05:   # where the view meets the ground
			ahead += f * absf((cam.global_position.y - mouth.y) / f.y)
		var dir := Minimap.compass_screen_dir(Vector2(mouth.x - ahead.x, mouth.z - ahead.z), cam.global_rotation.y)
		var side := Vector2(-dir.y, dir.x)
		var tri := PackedVector2Array([at + dir * 13.0, at - dir * 9.0 + side * 10.0, at - dir * 4.0, at - dir * 9.0 - side * 10.0])
		draw_colored_polygon(tri, UiStyle.TEXT)
		draw_polyline(tri + PackedVector2Array([tri[0]]), UiStyle.INK, 2.0)


## Step 500: where the thing to attack is, while it is off the screen or far off: its skull and the distance, held at
## the screen's edge with an arrow toward it. Step 649: the Wardheart's offer uses the same marker, blue, with words.
class HeartMarker:
	extends Control
	const FAR := 16.0                       # m: nearer than this and on screen, it speaks for itself
	const INSET := Vector4(90, 270, 90, 170)   # left, top, right, bottom: clear of the bars and the siege panel
	var _dir := Vector2.RIGHT
	var _icon: UiIcon
	var _dist: Label
	var _col: Color


	func _init(icon: String = "enemy", col: Color = UiStyle.danger()) -> void:
		_col = col
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		_icon = UiIcon.make(icon, col, 40.0)
		_icon.position = Vector2(-20, -20)
		add_child(_icon)
		_dist = UiStyle.label(self, "", 15, UiStyle.TEXT, UiStyle.font(0.5, 4), 6)
		_dist.position = Vector2(-90, 22)
		_dist.size = Vector2(180, 20)
		_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


	func point_at(heart: Node3D, player: Node3D) -> void:
		point_at_spot(null if heart == null else heart.global_position, player)


	## `spot_at`: the place (Vector3) or null to hide; `words` stand under the icon, over the distance.
	func point_at_spot(spot_at: Variant, player: Node3D, words: String = "") -> void:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if spot_at == null or cam == null or not is_instance_valid(player):
			visible = false
			return
		var at: Vector3 = spot_at + Vector3(0, 2.0, 0)
		var view := get_viewport().get_visible_rect().size
		var far := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()
		var spot := HeartMarker.place(view, cam.unproject_position(at), cam.to_local(at), far)
		visible = not spot.is_empty()
		if not visible:
			return
		position = spot.at
		_dir = spot.dir
		_dist.text = ("%s\n%d m" % [words, roundi(far)]) if words != "" else "%d m" % roundi(far)
		queue_redraw()


	## {} when it needs no marker; else where it goes and which way its arrow points. `screen` is the target's
	## projection, `local` its place in the camera's own space (-z ahead), `far` the distance in metres.
	static func place(view: Vector2, screen: Vector2, local: Vector3, far: float) -> Dictionary:
		var ahead := local.z < 0.0
		var box := Rect2(Vector2(INSET.x, INSET.y), view - Vector2(INSET.x + INSET.z, INSET.y + INSET.w))
		if ahead and Rect2(Vector2.ZERO, view).has_point(screen):
			if far <= FAR:
				return {}
			return {"at": screen.clamp(box.position, box.end) + Vector2(0, -30), "dir": Vector2.DOWN}
		var mid := box.get_center()
		var dir := (screen - mid if ahead else Vector2(local.x, -local.y)).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		var reach := minf(box.size.x * 0.5 / maxf(absf(dir.x), 0.001), box.size.y * 0.5 / maxf(absf(dir.y), 0.001))
		return {"at": mid + dir * reach, "dir": dir}


	func _draw() -> void:
		var side := Vector2(-_dir.y, _dir.x)
		var tip := _dir * 40.0
		var tri := PackedVector2Array([tip, _dir * 25.0 + side * 11.0, _dir * 25.0 - side * 11.0])
		draw_colored_polygon(tri, _col)
		draw_polyline(tri + PackedVector2Array([tri[0]]), Color(0.02, 0.02, 0.04), 2.0)


func _build_controls() -> void:
	_controls = PanelContainer.new()
	_controls.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.03, 0.045, 0.075, 0.94), Color(UiStyle.AQUA, 0.35), Color(0, 0, 0, 0), 10, 22))
	_controls.position = Vector2(470, 150)
	_controls.custom_minimum_size = Vector2(660, 0)
	add_child(_controls)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_controls.add_child(v)
	UiStyle.label(v, "CONTROLS", 16, UiStyle.AQUA, UiStyle.font(0.35, 4))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.custom_minimum_size = Vector2(616, 0)
	rt.add_theme_font_override("normal_font", UiStyle.font(0.1, 1))
	rt.add_theme_font_override("bold_font", UiStyle.font(0.45, 1))
	UiStyle.rich_size(rt, 16)
	v.add_child(rt)
	_controls_text = rt
	_controls_close = UiStyle.label(v, "", 13, UiStyle.FAINT)
	_controls.visible = false


## A line in the log. Saying what is already on screen counts it ("x3") and restarts its time instead of adding a
## line. An `important` line (marked "!" and a gold bar) outlasts ordinary ones when the log is full.
## Seconds a line needs to be read in the middle of a fight (step 546: the puzzles' longer lines went before you had).
static func read_time(text: String, at_least: float) -> float:
	return maxf(at_least, minf(text.length() / 16.0, 11.0))


func message(text: String, seconds: float = 5.0, important: bool = false) -> void:
	var same := _messages.filter(func(m): return m[0] == text)
	if not same.is_empty():
		var m: Array = same[0]
		m[1] = seconds
		m[2] = seconds
		m[3] += 1
		m[4] = m[4] or important
	else:
		_messages.append([text, seconds, seconds, 1, important])
		if _messages.size() > LOG_MAX:
			var drop := 0   # all important: the oldest goes
			for i in _messages.size():
				if not _messages[i][4]:
					drop = i
					break
			_messages.remove_at(drop)
	_rebuild_log()


static func log_line(m: Array) -> String:
	return ("!  " if m[4] else "") + String(m[0]) + ("  x%d" % m[3] if m[3] > 1 else "")


func banner(text: String) -> void:
	if text == _center.text:
		return
	_center.text = text
	if text != "":
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_center, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_center, "modulate:a", 1.0, 0.25).from(0.0)


## Step 295 (R3-22): a timed result banner (a laser run's grade): `text` in the centre and, under it, three marks
## with `filled` of them lit, so the grade reads without its colour (GDD 16). Clears itself after `seconds`.
func grade_banner(text: String, filled: int, seconds: float = 4.0) -> void:
	banner(text)
	for c in _grade_row.get_children():
		_grade_row.remove_child(c)
		c.queue_free()
	for i in 3:
		var lit := i < filled
		var icon := UiIcon.make("relic", UiStyle.GOLD if lit else UiStyle.FAINT, 34.0, 0, lit)
		icon.modulate.a = 1.0 if lit else 0.35
		_grade_row.add_child(icon)
	_grade_row.visible = true
	_grade_t = seconds


func grade_marks() -> int:
	var n := 0
	for c in _grade_row.get_children():
		if c.modulate.a > 0.5:
			n += 1
	return n if _grade_row.visible else 0


func toggle_controls() -> void:
	_controls.visible = not _controls.visible
	if _controls.visible:   # read on each opening, so a rebind shows at once
		_controls_text.text = GameMenus.controls_text(2 if UiStyle.text_scale() > 1.0 else 1)
		_refresh_help()
		_place_controls.call_deferred()


## With bigger text the list takes two columns and stays centred on the screen.
func _place_controls() -> void:
	var s := UiStyle.text_scale()
	var wide := 616.0 if s <= 1.0 else 1480.0
	_controls_text.custom_minimum_size.x = wide
	_controls.custom_minimum_size.x = wide + 44.0
	_controls.reset_size()
	_controls.position = Vector2(470, 150) if s <= 1.0 else ((Vector2(1600, 900) - _controls.size) * 0.5).max(Vector2.ZERO)


## The corner hint and the overlay's close line, naming the input of the device last used. A pad has no free button
## for the list, so it is pointed to the bag's Controls entry; the bag button also closes the overlay.
func help_hint() -> Array:
	if PlayerInput.using_pad():
		return [PlayerInput.short_name("menu", "pad"), "Bag: Controls"]
	return ["H", "Controls"] if help_key_free() else [PlayerInput.short_name("menu", "key"), "Bag: Controls"]


## H opens the list only while nothing you do is bound to it (step 386).
static func help_key_free() -> bool:
	return not PlayerInput.in_use("key", PlayerInput.key_spec(KEY_H))


func _refresh_help() -> void:
	var hint := help_hint()
	var close := "%s to close" % (PlayerInput.short_name("menu", "pad") if PlayerInput.using_pad() else ("H" if help_key_free() else PlayerInput.short_name("menu", "key")))
	if _help.get_meta("hint", []) != hint:
		_help.set_meta("hint", hint)
		UiStyle.hints(_help, [hint], false)
	if _controls_close and _controls_close.text != close:
		_controls_close.text = close


func _rebuild_log() -> void:
	for c in _log.get_children():
		_log.remove_child(c)
		c.queue_free()
	for m in _messages:
		var p := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(UiStyle.INK, 0.55)
		st.border_color = Color(UiStyle.AQUA, 0.6)
		st.border_width_left = 2
		st.content_margin_left = 10
		st.content_margin_right = 10
		st.content_margin_top = 3
		st.content_margin_bottom = 3
		st.set_corner_radius_all(3)
		p.add_theme_stylebox_override("panel", st)
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if m[4]:
			st.border_color = UiStyle.GOLD
			st.border_width_left = 6
		var line := log_line(m)
		var l := UiStyle.label(p, line, 16, UiStyle.TEXT, UiStyle.font(0.15, 0))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(minf(430.0 * UiStyle.text_scale(), UiStyle.font(0.15, 0).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(16)).x + 4.0), 0)
		_log.add_child(p)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H and help_key_free():
		toggle_controls()


func _process(delta: float) -> void:
	_t += delta
	if InputMap.has_action(PlayerInput.action(0, "map")) and Input.is_action_just_pressed(PlayerInput.action(0, "map")):
		minimap.set_expanded(not minimap.expanded, Vector2(1600, 900))
	_age_messages(delta)
	_refresh_help()
	var menu_action := PlayerInput.action(0, "menu")
	if _controls.visible and InputMap.has_action(menu_action) and Input.is_action_just_pressed(menu_action):
		toggle_controls()
	if _grade_t > 0.0:
		_grade_t -= delta
		if _grade_t <= 0.0:
			_grade_row.visible = false
			banner("")
	_prompt(prompt_source.call() if prompt_source.is_valid() else "")
	var tt: String = timer_source.call() if timer_source.is_valid() else ""
	_timer.text = tt
	_timer_box.visible = tt != ""
	if _timer_box.size != _timer_box.get_combined_minimum_size():
		_timer_box.reset_size()   # a box grows with its text but never shrinks by itself
	_update_boss()
	_update_siege()
	if not get_tree().paused:   # the HUD runs behind menus; the alert waits for you
		breach_alert.tick(delta)
	ordeal_panel.update()
	_stack_top()
	_stack_right()
	_update_goal(delta)
	if not is_instance_valid(player):
		return
	_update_vitals()
	_update_statuses()
	_quiet += delta
	_update_loadout()
	_update_slots()


func _age_messages(delta: float) -> void:
	var before := _messages.size()
	for m in _messages:
		m[1] -= delta
	_messages = _messages.filter(func(m): return m[1] > 0.0)
	if _messages.size() != before:
		_rebuild_log()
	for i in mini(_messages.size(), _log.get_child_count()):
		var m: Array = _messages[i]
		(_log.get_child(i) as Control).modulate.a = clampf(m[1] / 0.8, 0.0, 1.0) * (0.75 + 0.25 * float(i + 1) / _messages.size())


const STATUS_ICON := 28.0


func _update_statuses() -> void:
	var list: Array = player.statuses.entries()
	var seen := {}
	for i in list.size():
		var e: Dictionary = list[i]
		seen[e.kind] = true
		var glyph: String = e.get("icon", "")
		if glyph == "":
			glyph = UiIcon.status_kind(e.kind)
		var icon: UiIcon = _status_icons.get(e.kind)
		if icon == null:
			icon = UiIcon.make(glyph, UiStyle.AQUA, STATUS_ICON)
			_status_row.add_child(icon)
			_status_icons[e.kind] = icon
		_status_row.move_child(icon, i)
		if e.kind is StringName:   # step 264: a lasting injury (its own glyph, no stacks, never runs out)
			icon.set_look(glyph, UiStyle.danger(), 0)
			icon.set_sweep(1.0)
			icon.modulate.a = 1.0
			continue
		var max_stacks: int = int(StatusEffects.cfg(e.kind).get("stacks", 1))
		icon.set_look(glyph, status_color(e.kind), e.stacks if max_stacks > 1 else 0)
		icon.set_sweep(e.frac)
		# The last second blinks, so you see it about to end.
		icon.modulate.a = 0.55 + 0.45 * absf(sin(_t * 9.0)) if e.frac * float(StatusEffects.cfg(e.kind).get("duration", 1.0)) < 1.0 else 1.0
	_update_meters()
	for k in _status_icons.keys():
		if not seen.has(k):
			_status_icons[k].queue_free()
			_status_icons.erase(k)


## Step 735: what your boss Mythics count, after the statuses: a glyph that fills, and the number beside it ("5/9", "READY").
func _update_meters() -> void:
	var seen := {}
	for m: Dictionary in player.myth.meters():
		seen[m.key] = true
		var box: HBoxContainer = _meters.get(m.key)
		if box == null:
			box = HBoxContainer.new()
			box.add_theme_constant_override("separation", 4)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(UiIcon.make(m.icon, MythicPlay.PALE, STATUS_ICON))
			UiStyle.label(box, "", 14, UiStyle.TEXT, null, 4).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_status_row.add_child(box)
			_meters[m.key] = box
		_status_row.move_child(box, -1)
		var full: bool = m.n >= m.of
		var icon: UiIcon = box.get_child(0)
		icon.set_sweep(float(m.n) / maxi(m.of, 1))
		if icon.glow != float(full):
			icon.glow = float(full)
			icon.queue_redraw()
		var text: String = m.get("text", "")
		(box.get_child(1) as Label).text = text if text != "" else ("READY" if full else "%d/%d" % [m.n, m.of])
	for k in _meters.keys():
		if not seen.has(k):
			_meters[k].queue_free()
			_meters.erase(k)


## Red rims a debuff on you (danger), blue a buff.
static func status_color(kind: int) -> Color:
	return UiStyle.AQUA if StatusEffects.is_buff(kind) else UiStyle.danger()


## A text colour, set only when it changes (step 522): an override, even to the same colour, makes Godot shape the text
## and lay out the boxes round it again, and these are asked for every frame.
static func _tint(l: Label, c: Color) -> void:
	if l.get_theme_color("font_color") != c:
		l.add_theme_color_override("font_color", c)


func _update_vitals() -> void:
	var p := player.progress
	_medal.ring = ModelLibrary.glow_color(player.form.element)
	_medal.level = p.level
	var frac := float(player.hp) / maxf(player.max_hp, 1.0)
	_medal.pulse = (0.5 + 0.5 * sin(_t * 6.0)) if frac <= 0.25 else 0.0
	_name.text = player.form.display_name
	_hp.fill = UiStyle.hp_color(frac)
	_hp.line = float(player.get_meta(&"knell_share", 0.0))
	var wound := BellWound.on(player)
	_hp.tail = wound.share() if wound != null else 0.0
	_hp.set_value(player.hp, player.max_hp)
	_hp_text.text = "%d / %d" % [player.hp, player.max_hp]
	_tint(_hp_text, UiStyle.danger().lightened(0.2) if frac <= 0.25 else UiStyle.TEXT)
	_mp.set_value(player.caster.mp, player.caster.max_mp)
	_mp_text.text = "%d / %d" % [player.caster.mp, player.caster.max_mp]
	_xp.set_value(p.xp, Leveling.xp_to_next(p.level))


func _update_loadout() -> void:
	var p := player.progress
	var g := player.weapon_item
	var col := UiStyle.rarity_color(g.rarity) if g else UiStyle.TEXT
	if g:
		_weapon_icon.set_look(GameMenus.gear_icon(g), col, g.rarity + 1)
		_weapon.text = g.row_name()
	_tint(_weapon, col)
	_favs.set_slots(WeaponFavourites.slots(p), g)
	var wt := player.weapon.type
	var tech := p.tech.get_tech(wt)
	var lo := 0.0
	var hi := -1.0
	var next_name := ""
	for i in Tuning.GRADE_TECH_REQ.size():
		if tech < Tuning.GRADE_TECH_REQ[i]:
			hi = Tuning.GRADE_TECH_REQ[i]
			next_name = Enums.GRADE_NAMES[i]
			break
		lo = Tuning.GRADE_TECH_REQ[i]
	if hi > 0.0:
		_tech.set_value(tech - lo, hi - lo)
		_tech_text.text = "%s %s  ·  %s at %d" % [Enums.WEAPON_TYPE_NAMES[wt].to_upper(), p.tech.display(wt), next_name, int(hi)]
	else:
		_tech.set_value(1.0, 1.0)
		_tech_text.text = "%s %s  ·  mastered" % [Enums.WEAPON_TYPE_NAMES[wt].to_upper(), p.tech.display(wt)]
	for i in _spells.size():
		_update_spell(i)
	_layout_relics()
	_fade_names()
	_gold.text = str(p.gold)
	_shards.text = str(p.shards_carried) if p.shards_banked == 0 else "%d  (+%d banked)" % [p.shards_carried, p.shards_banked]


## Step 516: a slot's button, spell and MP cost. The keycap is rebuilt when the device or the binding changes.
func _update_spell(i: int) -> void:
	var line: Dictionary = _spells[i]
	var spell := player.caster.spell_in(i)
	line.icon.visible = spell != null or i == 0
	line.row.visible = line.icon.visible
	var key := PlayerInput.prompt(PlayerInput.SPELL_ACTIONS[i]) if spell else ""
	if key != line.key:
		if line.row.get_child_count() > 1:
			line.row.get_child(0).free()
		if key != "":
			var cap := UiStyle.keycap(key, PlayerInput.using_pad() and key.length() == 1, 13)
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.row.add_child(cap)
			line.row.move_child(cap, 0)
		line.key = key
	if spell == null:
		line.name.text = "No spell"
		return
	var can := _can_afford(spell)
	line.name.text = "%s  ·  %s" % [spell.display_name, player.spell_price(spell)]
	_tint(line.name, UiStyle.TEXT if can else UiStyle.FAINT)
	line.icon.set_look("spell", UiStyle.MP if can else UiStyle.FAINT)


func _can_afford(spell: SpellDef) -> bool:
	return spell == null or player.caster.affords(spell)


## Only relics you wear get a line (step 378): empty and locked slots are the menus' business, and the
## favourites strip closes up under whatever is left.
func _layout_relics() -> void:
	var s := UiStyle.text_scale()
	var y := LOADOUT_Y + roundf(100.0 * s)
	var first := player.relic
	var second := player.relic2 if RelicDef.slot2_open(player.progress) else null
	_relic.visible = first != null
	_relic_icon.visible = first != null
	if first:
		var off := not first.active_for(player.weapon)   # said in a word, not only by colour
		_relic.text = first.display_name + ("  ·  inactive" if off else "")
		_tint(_relic, UiStyle.DIM if off else UiStyle.TEXT)
		_relic_icon.set_look("relic", UiStyle.FAINT if off else UiStyle.GOLD)
		_relic_icon.position.y = y
		_relic.position.y = y + 1.0
		y += roundf(28.0 * s)
	_relic2.visible = second != null
	_relic2_icon.visible = second != null
	if second:
		_relic2.text = second.display_name
		_tint(_relic2, UiStyle.TEXT)
		_relic2_icon.set_look("relic", UiStyle.GOLD)
		_relic2_icon.position.y = y
		_relic2.position.y = y + 1.0
		y += roundf(28.0 * s)
	if _update_tool_line():
		_tool_icon.position.y = y
		_tool_row.position.y = y
		y += roundf(28.0 * s)
	_favs.position.y = y + 2.0


## Step 532: the tool in hand. The row is rebuilt when the tool, the device or a binding changes. False = you own none.
func _update_tool_line() -> bool:
	var p := player.progress
	var t := ToolItem.find(p.tool_selected)
	_tool_icon.visible = t != null
	_tool_row.visible = t != null
	if t == null:
		return false
	var use := PlayerInput.prompt("tool")
	var swap := PlayerInput.prompt("tool_next") if p.tools_owned.size() > 1 else ""
	var sig := "%s|%s|%s|%s" % [t.id, use, swap, PlayerInput.using_pad()]
	if sig == _tool_last:
		return true
	_tool_last = sig
	for c in _tool_row.get_children():
		_tool_row.remove_child(c)
		c.queue_free()
	var lens := t.id == ToolItem.SUNLENS
	_tool_icon.set_look("lens" if lens else "hook", UiStyle.GOLD if lens else TOOL_COL)
	_tool_cap(use)
	UiStyle.label(_tool_row, t.display_name + ("  ·  hold" if lens else ""), 15, UiStyle.TEXT, UiStyle.font(0.2, 0), 5)
	if swap != "":
		_tool_cap(swap)
		UiStyle.label(_tool_row, "swap", 13, UiStyle.DIM, UiStyle.font(0.2, 0), 5)
	return true


func _tool_cap(key: String) -> void:
	var cap := UiStyle.keycap(key, PlayerInput.using_pad() and key.length() == 1, 13)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tool_row.add_child(cap)


## A hit given or taken, or a cast, brings the names back at once; so does any change of what you hold or wear.
func wake_loadout(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_quiet = 0.0


func _fade_names() -> void:
	if player != _watched:
		_watched = player
		player.damaged.connect(wake_loadout)
		player.weapon_hit.connect(wake_loadout)
		_last_mp = player.caster.mp
	var eq := player.progress.equipment
	var now: Array = [player.weapon_item, player.caster.spell_in(0), player.caster.spell_in(1), player.relic, player.relic2, eq.core, eq.board, player.progress.tool_selected]
	if now != _last_loadout or player.caster.mp < _last_mp - 0.5:
		wake_loadout()
	_last_loadout = now
	_last_mp = player.caster.mp
	var a := lerpf(1.0, FADE_TO, clampf((_quiet - FADE_AFTER) / FADE_TIME, 0.0, 1.0))
	_weapon.modulate.a = a
	_relic.modulate.a = a
	_relic2.modulate.a = a
	_tool_row.modulate.a = a
	for i in _spells.size():
		_spells[i].row.modulate.a = a if _can_afford(player.caster.spell_in(i)) else 1.0   # "can't afford it" never fades


func _slot_box(sel: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(UiStyle.INK, 0.8 if sel else 0.6)
	st.border_color = Color(UiStyle.AQUA, 0.95) if sel else Color(1, 1, 1, 0.16)
	st.set_border_width_all(2 if sel else 1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	if sel:
		st.shadow_color = Color(UiStyle.AQUA, 0.25)
		st.shadow_size = 8
	return st


func _update_slots() -> void:
	var inv := player.progress.inventory
	var moved := player.disk_slot != _slot_boxed   # the boxes are restyled only then (step 522)
	_slot_boxed = player.disk_slot
	for i in _slots.size():
		var s: Array = _slots[i]
		var id: StringName = inv.quick_slots[i] if i < inv.quick_slots.size() else &""
		var sel := i == player.disk_slot
		var has := id != &"" and inv.disk_count(id) > 0
		if moved:
			(s[0] as PanelContainer).add_theme_stylebox_override("panel", _slot_box(sel))
		(s[0] as Control).position.y = _slot_y() - (6.0 if sel else 0.0)
		(s[1] as UiIcon).set_look("disk" if id == &"" else UiIcon.disk_kind(inv.disk_defs[id]), UiStyle.AQUA if has else UiStyle.FAINT)
		(s[3] as Label).text = "Empty" if id == &"" else inv.disk_defs[id].display_name
		_tint(s[3], UiStyle.TEXT if has else UiStyle.FAINT)
		(s[4] as Label).text = "" if id == &"" else "x%d" % inv.disk_count(id)
		_tint(s[4], UiStyle.TEXT if has else UiStyle.loss())
		# One cooldown is shared by every disk: a sweep and the seconds left, so it never rests on colour.
		var left := 0.0 if id == &"" or player.is_thrown(id) else player.disk_cooldown_left()
		(s[5] as DiskSweep).set_left(left, player.disk_cooldown_total())


func _update_boss() -> void:
	var show_boss := is_instance_valid(boss) and not boss.is_dead()
	_boss_box.visible = show_boss
	if not show_boss:
		return
	_boss_bar.set_value(boss.hp, boss.max_hp)
	# What the bar says is the boss's own (Enemy's "Boss bar" hooks): the gauge, its phase and the opening in words.
	var gauge := boss.has_break_gauge()
	_break_bar.visible = gauge
	if gauge:
		_break_bar.set_value(boss.break_fill(), 1.0)
	var lines: Array[String] = []
	for line in [boss.gate_text(), boss.bar_state_text()]:
		if line != "":
			lines.append(line)
	_boss_state.visible = gauge or not lines.is_empty()
	_boss_state.text = "   ·   ".join(lines)
	var ph := boss.bar_phase_text()
	if ph != "":
		ph = "   ·   %s" % ph.to_upper()
	_boss_name.text = "%s   LV %d%s" % [String(boss.kind).to_upper(), boss.level, ph]


## Step 383: the goal line, under the money row (under the run timer while that shows). Hidden in boss
## fights, sieges and behind the expanded map.
func _update_goal(delta: float) -> void:
	var progress: PlayerProgress = player.progress if is_instance_valid(player) else null
	if progress != _goal_of:
		_goal_of = progress
		_jobs_ready = -1
		_goal_id = &""
		_goal_wait = 0.0
		_goal.text = ""
	_goal_wait -= delta
	if progress != null and _goal_wait <= 0.0:
		_goal_wait = GOAL_TICK
		var ready_now := Jobs.ready(progress)
		if _jobs_ready >= 0 and ready_now > _jobs_ready:
			message("Job done. Your pay is waiting at the job board in camp.", 6.0)
		_jobs_ready = ready_now
		var g := Goals.tracked(progress, _goal_id)
		_goal_id = g.get("id", &"")
		var quest := QuestLog.line(progress, g)   # step 458: the story's next step, ahead of the default goals
		_goal.text = quest if quest != "" else Goals.line_text(progress, g)
	_goal.visible = _goal.text != "" and bool(GameSettings.get_value("goal_line")) \
		and not _boss_box.visible and not _siege_box.visible and not minimap.expanded
	_goal.position.y = _timer_box.position.y + _timer_box.get_combined_minimum_size().y + 6.0 \
		if _timer_box.visible else (_timer_box.position.y if is_instance_valid(run_panel) else GOAL_Y + UiStyle.grown(28.0))


## The use/talk prompt: "F / A: talk to Chip Shop" becomes a keycap and the words.
func _prompt(text: String) -> void:
	var key := PlayerInput.short_name("interact", "pad" if PlayerInput.using_pad() else "key") if text.begins_with("F / A: ") else ""
	var shown := text.trim_prefix("F / A: ")
	var sig := key + "|" + shown
	if sig == _prompt_last:
		return
	_prompt_last = sig
	_prompt_box.visible = shown != ""
	for c in _prompt_row.get_children():
		_prompt_row.remove_child(c)
		c.queue_free()
	if shown == "":
		return
	if key != "":
		_prompt_row.add_child(UiStyle.keycap(key, PlayerInput.using_pad(), 16))
	var l := UiStyle.label(_prompt_row, shown.substr(0, 1).to_upper() + shown.substr(1), 18, UiStyle.TEXT, UiStyle.font(0.3, 1))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_box.reset_size()
	_prompt_box.position = Vector2(800 - _prompt_box.size.x * 0.5, 752.0 - UiStyle.grown(48.0))
	_place_prompt.call_deferred()


func _place_prompt() -> void:
	_prompt_box.reset_size()
	_prompt_box.position = Vector2(800 - _prompt_box.size.x * 0.5, 752.0 - UiStyle.grown(48.0))


## The tech readout: Cast and every weapon type you've trained or are holding (all eight would
## not fit), in type order.
static func tech_line(t: TechProgress, holding: Enums.WeaponType) -> String:
	var parts: Array = []
	for i in Enums.WEAPON_TYPE_NAMES.size():
		if i == Enums.WeaponType.CAST or t.display(i) > 0 or i == holding:
			parts.append("%s %d" % [Enums.WEAPON_TYPE_NAMES[i], t.display(i)])
	return " · ".join(parts)


## Four favourite-weapon cells (C2). Each shows its slot number, so the active slot reads by an
## outline and a filled cell as well as by colour; an empty slot shows a dash.
class FavStrip extends Control:
	const CELL := 28.0
	const GAP := 6.0
	var _slots: Array = [null, null, null, null]
	var _active := -1

	func set_slots(slots: Array, current: GearItem) -> void:
		var a := slots.find(current)
		if a != _active or slots != _slots:
			_slots = slots.duplicate()
			_active = a
			queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for i in 4:
			var r := Rect2(Vector2(i * (CELL + GAP), 0), Vector2(CELL, CELL))
			var g: GearItem = _slots[i]
			var on := i == _active
			var base := UiStyle.rarity_color(g.rarity) if g != null else UiStyle.FAINT
			draw_rect(r, Color(UiStyle.INK, 0.55))
			if g != null:
				draw_rect(r.grow(-3.0), Color(base, 0.9 if on else 0.35))
			draw_rect(r, UiStyle.TEXT if on else Color(base, 0.7), false, 3.0 if on else 1.5)
			var txt := str(i + 1) if g != null else "-"
			var fs := UiStyle.px(16)
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(r.position.x + (CELL - w) * 0.5, r.position.y + 19.0 + UiStyle.grown(6.0)), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				UiStyle.INK if on else (UiStyle.TEXT if g != null else UiStyle.FAINT))


## The shared disk cooldown over a quick slot: a dark wedge that unwinds clockwise from the top,
## with the seconds left written in the middle.
class DiskSweep extends Control:
	var frac := 0.0
	var seconds := 0
	var ready_t := 0.0   # step 651: a bright edge as the wait ends
	const READY_SHOWS := 0.6

	func _process(delta: float) -> void:
		if ready_t > 0.0:
			ready_t = maxf(ready_t - delta, 0.0)
			queue_redraw()

	func set_left(left: float, total: float) -> void:
		var f := clampf(left / maxf(total, 0.01), 0.0, 1.0) if left > 0.0 else 0.0
		var s := ceili(left) if left > 0.0 else 0
		if f != frac or s != seconds:
			if s == 0 and seconds > 0:
				ready_t = READY_SHOWS
			frac = f
			seconds = s
			queue_redraw()

	func _draw() -> void:
		if ready_t > 0.0 and frac <= 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.AQUA, ready_t / READY_SHOWS), false, 3.0)
		if frac <= 0.0:
			return
		var c := size * 0.5
		var r := size.length()
		var pts := PackedVector2Array([c])
		var steps := 40
		var a0 := -PI / 2.0 + TAU * (1.0 - frac)
		for i in steps + 1:
			var a := a0 + (TAU - (a0 + PI / 2.0)) * float(i) / steps
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var clip := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
		for poly in Geometry2D.intersect_polygons(pts, clip):
			draw_colored_polygon(poly, Color(UiStyle.INK, 0.62))
		var font := ThemeDB.fallback_font
		var txt := "%d s" % seconds
		var fs := UiStyle.px(24)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := Vector2(c.x - w * 0.5, c.y + 8.0 + UiStyle.grown(6.0))
		draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UiStyle.INK)
		draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)
