class_name Chest
extends Interactable
## A treasure chest (GDD 09). Opening it drops loot (the scene rolls it); it stays open.

var opened := false
## Which Tuning.DROP_TABLE entry the scene rolls when it opens.
var loot_table := "chest"
var _lid: Node3D


func _ready() -> void:
	LevelGeometry.box(self, Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), Color(0.5, 0.33, 0.15))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.7, 0.4)
	add_child(_lid)
	var lid := LevelGeometry.box(_lid, Vector3(0, 0.1, -0.4), Vector3(1.25, 0.2, 0.85), Color(0.75, 0.55, 0.2))
	lid.get_child(1).disabled = true
	talk_range = 2.2


func prompt() -> String:
	return "open the chest"


func interact(p: PlayerController) -> void:
	if opened:
		return
	opened = true
	enabled = false
	# The lid kick: a snap past open, then it settles back (the anticipation is the small dip).
	var t := _lid.create_tween()
	t.tween_property(_lid, "rotation:x", 0.12, 0.06)
	t.tween_property(_lid, "rotation:x", -2.15, 0.14).set_ease(Tween.EASE_OUT)
	t.tween_property(_lid, "rotation:x", -1.9, 0.2).set_ease(Tween.EASE_IN_OUT)
	used.emit(p)


## The burst in the best drop's rarity colour (the scene rolls the loot after it opens, then
## calls this): taller and more particles the rarer, with a beam and the pips for colour-blind
## play (GDD 16: colour is never the only signal).
func burst(rarity: int, color: Color) -> void:
	var st := RewardFx.style(rarity)
	var at := global_position + Vector3(0, 0.8, 0)
	RewardFx.burst(get_parent(), at, color, st.burst, 3.5 + rarity * 0.8, 0.9)
	RewardFx.column(get_parent(), global_position, color, 1.5 + st.beam_h, 0.35 + rarity * 0.06, 0.9)
	if rarity >= 2:
		RewardFx.ring(get_parent(), global_position, color, 2.0 + rarity * 0.5, 0.8)
	var pips := RewardFx.pip_row(rarity, color)
	add_child(pips)
	pips.position = Vector3(0, 1.9, 0)
	pips.create_tween().tween_property(pips, "position:y", 2.5, 1.6)
	pips.create_tween().tween_callback(pips.queue_free).set_delay(2.4)


func map_icon() -> String:
	return "" if opened else "chest"
