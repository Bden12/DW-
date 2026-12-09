class_name Hud
extends CanvasLayer
## Gray-box HUD: vitals, level/XP, tech, shards, and a message log for drops and events.

var player: PlayerController
## Returns the interact prompt to show ("" = none).
var prompt_source: Callable
var _prompt: Label
var _quick: Label
## The boss whose bar is shown at the top (mini-boss or boss), if any.
var boss: Enemy
## Returns the run timer line ("" = hide).
var timer_source: Callable
var minimap: Minimap
var _boss_name: Label
var _boss_bar: ProgressBar
var _timer: Label
var _stats: Label
var _log: Label
var _center: Label
var _messages: Array = []   # [text, time_left]


func _ready() -> void:
	# Keep updating behind menus (gold, gear) while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stats = _label(Vector2(16, 12), 20)
	_log = _label(Vector2(16, 560), 18)
	_center = _label(Vector2(560, 380), 40)
	var help := _label(Vector2(1160, 12), 16)
	help.text = "WASD move · J/Space/Click attack (hold to charge) · Shift/RClick block (tap as it hits: parry)\nK cast · U swap spell · Tab weapon · G relic\n1-4 disks · I bag · M map · F talk · Q/E camera · R restart"
	_prompt = _label(Vector2(640, 700), 24)
	_quick = _label(Vector2(16, 840), 18)
	minimap = Minimap.new()
	minimap.position = Vector2(1336, 104)
	minimap.size = Vector2(248, 248)
	add_child(minimap)
	_timer = _label(Vector2(1336, 358), 18)
	_boss_name = _label(Vector2(500, 14), 22)
	_boss_bar = ProgressBar.new()
	_boss_bar.position = Vector2(500, 46)
	_boss_bar.size = Vector2(600, 18)
	_boss_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.2, 0.2)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	_boss_bar.add_theme_stylebox_override("fill", fill)
	_boss_bar.add_theme_stylebox_override("background", back)
	add_child(_boss_bar)


func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func message(text: String, seconds: float = 5.0) -> void:
	_messages.append([text, seconds])
	if _messages.size() > 10:
		_messages.pop_front()


func banner(text: String) -> void:
	_center.text = text


func _process(delta: float) -> void:
	if InputMap.has_action(PlayerInput.action(0, "map")) and Input.is_action_just_pressed(PlayerInput.action(0, "map")):
		minimap.set_expanded(not minimap.expanded, get_viewport().get_visible_rect().size)
	for m in _messages:
		m[1] -= delta
	_messages = _messages.filter(func(m): return m[1] > 0.0)
	_log.text = "\n".join(_messages.map(func(m): return m[0]))
	if not is_instance_valid(player):
		return
	var p := player.progress
	var t := p.tech
	var wt := player.weapon.type
	var next_grade := ""
	for g in Tuning.GRADE_TECH_REQ.size():
		if t.get_tech(wt) < Tuning.GRADE_TECH_REQ[g]:
			next_grade = "   next: %s at %d" % [Enums.GRADE_NAMES[g], Tuning.GRADE_TECH_REQ[g]]
			break
	var relic := "none"
	if player.relic:
		relic = player.relic.display_name + ("" if player.relic.active_for(player.weapon) else " (inactive)")
	var spell := player.caster.active()
	_stats.text = "%s  Lv %d   XP %d / %d\nHP %d / %d   MP %d / %d\nWeapon: %s  (needs %s %d)%s\nRelic: %s\nSpell: %s (%d MP)\nTech  %s\nShards %d (banked %d)   Gold %d" % [
		player.form.display_name, p.level, p.xp, Leveling.xp_to_next(p.level),
		player.hp, player.max_hp, player.caster.mp, player.caster.max_mp,
		player.weapon_item.full_name(), Enums.WEAPON_TYPE_NAMES[wt], player.weapon.tech_required(), next_grade,
		relic, spell.display_name if spell else "-", spell.mp_cost if spell else 0,
		tech_line(t, wt), p.shards_carried, p.shards_banked, p.gold]
	_prompt.text = prompt_source.call() if prompt_source.is_valid() else ""
	_timer.text = timer_source.call() if timer_source.is_valid() else ""
	var show_boss := is_instance_valid(boss) and not boss.is_dead()
	_boss_bar.visible = show_boss
	_boss_name.visible = show_boss
	if show_boss:
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp
		var ph := ""
		if boss is SpireLeviathan:
			ph = "   ·   Phase %d" % boss.phase
		_boss_name.text = "%s   Lv %d%s" % [boss.kind, boss.level, ph]
	var slots: Array[String] = []
	var inv := p.inventory
	for i in inv.quick_slots.size():
		var id: StringName = inv.quick_slots[i]
		var txt := "-" if id == &"" else "%s x%d" % [inv.disk_defs[id].display_name, inv.disk_count(id)]
		slots.append(("[%d] " if i != player.disk_slot else ">%d< ") % (i + 1) + txt)
	_quick.text = "   ".join(slots)


## The tech readout: Cast and every weapon type you've trained or are holding (all eight would
## not fit), in type order.
static func tech_line(t: TechProgress, holding: Enums.WeaponType) -> String:
	var parts: Array = []
	for i in Enums.WEAPON_TYPE_NAMES.size():
		if i == Enums.WeaponType.CAST or t.display(i) > 0 or i == holding:
			parts.append("%s %d" % [Enums.WEAPON_TYPE_NAMES[i], t.display(i)])
	return " · ".join(parts)

