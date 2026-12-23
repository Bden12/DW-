class_name BellWound
extends Node3D
## A bell-wound (step 427, PLAN-knellborn): a Knellborn's heavy blow rings on in you. After Tuning.KB_WOUND_TIME s it takes `left` again, but
## every point healed first (from any source, at full HP too) comes off it. A new wound adds to the old and starts the clock again. It never
## kills. Shown over the player in words and seconds, and as the pale end of the HP bar (`share`), so it reads without colour.

var left := 0.0
var time := 0.0
var _who: Combatant
var _label: Label3D


## The wound `who` carries now, or null.
static func on(who: Node) -> BellWound:
	return who.get_node_or_null(^"BellWound") as BellWound if who != null else null


static func add(who: Combatant, amount: float) -> BellWound:
	if amount < 1.0 or who.is_dead():
		return on(who)
	var w := on(who)
	if w == null:
		w = BellWound.new()
		w.name = "BellWound"
		w._who = who
		who.add_child(w)
		who.healed.connect(w.mend)
	w.left += amount
	w.time = Tuning.KB_WOUND_TIME
	return w


## The wound as a share of max HP (the HUD's pale end of the bar).
func share() -> float:
	return clampf(left / maxf(_who.max_hp, 1.0), 0.0, 1.0)


func mend(amount: float) -> void:
	if left <= 0.0:
		return
	left -= amount
	if left < 1.0:
		_who.popup_text("Wound mended", Color(0.5, 1.0, 0.8))
		if is_inside_tree():
			Sfx.play("status_off", global_position, -2.0, 1.2, true)
		_end()


func _ready() -> void:
	_label = Interactable.label(self, "", Color(1.0, 0.72, 0.45), 2.9, 40)
	_show()


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if _who.is_dead():
		_end()
		return
	time -= delta
	_show()
	if time > 0.0 or left < 1.0:
		return
	var cost := minf(left, _who.hp - 1.0)
	if cost >= 1.0:
		_who.receive({"damage": roundi(cost), "crit": false, "blocked": false, "dot": true, "hazard": true, "wound": true})
		if is_inside_tree():
			Sfx.play("bell_toll", global_position, -6.0, 1.7, true)
	_end()


func _show() -> void:
	if _label != null:
		_label.text = "Heal %d  ·  %d s" % [ceili(left), ceili(maxf(time, 0.0))]


func _end() -> void:
	left = 0.0
	if _who.healed.is_connected(mend):
		_who.healed.disconnect(mend)
	name = "BellWoundGone"
	queue_free()
