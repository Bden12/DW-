class_name Lessons
extends Node
## What Pell and two small fights teach on the way down from the crater (step 469, PLAN-first-ten sections 5 and 6):
##   CLIMB move, jump  ->  MEET talk  ->  LEAD to the clearing  ->  ONE strike, guard  ->  BREATH  ->  TWO red circles,
##   the charged blow, a parry as a bonus  ->  AFTER  ->  ARMOR (FirstArmor)  ->  ROAD (Opening lets you leave once `road_open`)
## A lesson ends when you have done it, with a tick; after WAIT s of trying it lets go, so nobody is stuck. The enemies
## can't be beaten before their lessons end (TaughtHop.held), and in the first fight neither can you.

enum Part { CLIMB, MEET, LEAD, ONE, BREATH, TWO, AFTER, ARMOR, ROAD }

const WAIT := 20.0
const NEXT := 1.2         # s between a lesson's tick and the next card
const STRIKES := 3
const TEXT := {
	"move": "[move] to move",
	"jump": "[jump] to jump up over the edge",
	"strike": "[attack] to strike. Keep going for a combo.",
	"guard": "Hold [block] to guard. It takes most of a blow.",
	"red": "Red goes through your guard. Get out of it.",
	"charge": "Hold [attack] and let go when it's full.",
	"parry": "Press [block] just as it lands.",
	"finish": "Finish it!",
	"heal": "[disk] uses an HP Disk.",
	"menu": "[menu] opens your menu",
}
const SAY := {
	"up": "It landed. It landed, and it... stood up. You stood up!",
	"near": "I've seen a hundred of those come down. They never look back at me.",
	"come": "There's a camp down the road. Come on, stay close.",
	"one": "Behind you! They always come for the light. You've got a blade, use it!",
	"two": "Two more! When the ground goes red, don't be standing on it!",
	"after": "You're really on our side, aren't you?",
	"drop": "Look, they dropped something. Put it on.",
	"bag": "It's still in your bag. Put it on before we go.",
	"book": "One more look in there. The book has everything.",
	"road": "That's the camp. They'll want to meet you. The Spire's been humming since the moment you landed.",
	"wait": "Not without me! It isn't safe yet.",
}

var part := Part.CLIMB
var pell: Pell
var card: LessonCard
var road_open := false
var armor: FirstArmor
## Lesson -> true if the player did it, false if it was let go.
var results := {}
var hops: Array[TaughtHop] = []
var _dell: FirstlightDell
var _player: PlayerController
var _queue: Array = []
var _now := ""
var _t := 0.0             # s in this part
var _lesson_t := 0.0
var _gap := 0.0
var _hits := 0
var _parries := 0
var _said := {}
var _nag := 0.0
var _last_at := Vector3.ZERO   # where the last enemy standing was


func start(dell: FirstlightDell, player: PlayerController, words: LessonCard, menu: MenuScreen) -> void:
	_dell = dell
	_player = player
	card = words
	pell = Pell.new()
	pell.dell = dell
	pell.follower = player
	pell.position = Vector3(dell.pell_at.x, dell.ground_y(dell.pell_at.x, dell.pell_at.z), dell.pell_at.z)
	pell.used.connect(func(_p): _talked())
	dell.add_child(pell)
	armor = FirstArmor.new()
	armor.setup(menu, player, self)
	add_child(armor)
	player.weapon_hit.connect(_on_hit)
	player.damaged.connect(_on_hurt)


## Where the fights happen, and where Pell watches from.
func clearing() -> Vector3:
	return _dell.clearing_at


func fighting() -> bool:
	return part in [Part.ONE, Part.TWO]


## You have the controls.
func begin() -> void:
	_teach("move")


func _process(delta: float) -> void:
	if card == null or not is_instance_valid(_player) or _player.is_dead() or not _player.is_physics_processing():
		return
	_t += delta
	_nag -= delta
	var at := _player.global_position
	var out := Vector2(at.x - _dell.star_at.x, at.z - _dell.star_at.z).length()
	match part:
		Part.CLIMB:
			if _t > 1.2:
				_say("up")
			if _now == "move" and out > 1.5:
				_done("move", true)
			if _now == "" and not results.has("jump") and (out > FirstlightDell.LIP_R - 1.6 or _t > 9.0):
				_teach("jump")
			if out > FirstlightDell.RIM_R + 0.6:
				_done("move", true)
				results["jump"] = true
				if _now == "jump":
					_done("jump", true)
				_to(Part.MEET)
		Part.MEET:
			if at.distance_to(pell.global_position) < 6.0:
				_say("near")
			if at.z < pell.global_position.z - 3.0:
				_talked()   # walked on past: Pell comes along
		Part.LEAD:
			if _t > 1.0 and Vector2(at.x - clearing().x, at.z - clearing().z).length() < 5.0:
				if results.has("guard"):
					_fight_two()   # knocked out in the second: it starts there again
				else:
					_fight_one()
		Part.ONE, Part.TWO:
			_fight(delta)
		Part.BREATH:
			if _t > 2.2:
				_fight_two()
		Part.AFTER:
			if _t > 1.0:
				_say("after")
			if _t > 4.0:
				_say("drop")
				_to(Part.ARMOR)
		Part.ARMOR:
			armor.ready_to_talk = _t > 1.8
			if not armor.busy():
				pell.send(_dell.exit_at)
				road_open = true
				_to(Part.ROAD)
		Part.ROAD:
			if at.distance_to(_dell.exit_at) < 13.0:
				_say("road")


func _to(p: Part) -> void:
	part = p
	_t = 0.0


func _talked() -> void:
	if part != Part.MEET:
		return
	pell.enabled = false
	_said["near"] = true
	_say("come")
	var side := clearing() + Vector3(2.6, 0, -5.0)
	pell.send(_dell.settle(side, clearing()))
	_to(Part.LEAD)


## At the road's end too soon.
func not_yet() -> void:
	if _nag > 0.0:
		return
	_nag = 8.0
	if part == Part.ARMOR:
		armor.remind()
	else:
		repeat("wait")


func repeat(id: String) -> void:
	_said.erase(id)
	_say(id)


## A card that teaches nothing to tick off ("" takes it down).
func show_card(id: String) -> void:
	if card != null:
		card.teach(TEXT.get(id, ""))


func _say(id: String) -> void:
	if _said.has(id):
		return
	_said[id] = true
	card.say("Pell", SAY[id])
	pell.talk(SAY[id])


# --- The lessons --------------------------------------------------------------------------------------------

func _teach(id: String) -> void:
	_now = id
	_parries = _player.parries
	_lesson_t = 0.0
	card.teach(TEXT[id])


func _done(id: String, by_hand: bool) -> void:
	if _now != id:
		return
	results[id] = by_hand
	_now = ""
	_gap = NEXT if by_hand else 0.2
	if by_hand:
		card.tick()
	else:
		card.teach("")


func _alive() -> Array[TaughtHop]:
	var out: Array[TaughtHop] = []
	for h in hops:
		if is_instance_valid(h) and not h.is_dead():
			out.append(h)
	return out


func _fight(delta: float) -> void:
	var left := _alive()
	if not left.is_empty():
		_last_at = left[0].global_position
	else:
		_won()
		return
	if _now == "":
		_gap -= delta
		if _gap <= 0.0:
			_next_lesson()
		return
	_lesson_t += delta
	if _now in ["guard", "parry"] and _player.parries > _parries:   # a parry is a guard and more
		results["parry"] = true
		_done(_now, true)
	elif _now == "heal" and (_player.hp > _player.max_hp * 0.5 or _lesson_t > 8.0):
		_done("heal", _player.hp > _player.max_hp * 0.5)
	elif _lesson_t > WAIT and _now in ["strike", "guard", "red", "charge", "parry"]:
		_done(_now, false)


func _next_lesson() -> void:
	if part == Part.TWO and _player.hp < _player.max_hp * 0.45 and not results.has("heal") \
			and _player.progress.inventory.disk_count(&"hp_disk_a") > 0:
		_teach("heal")
		return
	while not _queue.is_empty() and results.has(_queue[0]):
		_queue.pop_front()
	if _queue.is_empty():
		for h in _alive():
			h.held = false
		if part == Part.TWO and not results.has("parry"):
			_teach("parry")
		else:
			_teach("finish")
		_loosen()
		return
	_teach(_queue[0])
	_hits = 0
	_loosen()


## Who may pounce now: one at a time while red circles are the lesson, nobody while you wind up a charged blow or
## wait for a bite to parry (a guard can't stop a red circle).
func _loosen() -> void:
	var one := false
	for h in _alive():
		h.may_pounce = part == Part.TWO and not one and _now in ["red", "finish"]
		one = one or h.may_pounce


func _on_hit(target: Combatant, _result: Dictionary, _tech: float) -> void:
	if not target is TaughtHop:
		return
	if _now == "strike":
		_hits += 1
		if _hits >= STRIKES:
			_done("strike", true)
	elif _now == "charge" and _player._charged_blow:
		_done("charge", true)


func _on_hurt(_who: Combatant, result: Dictionary) -> void:
	if _now == "guard" and result.get("guarded", false):
		_done("guard", true)


func _on_circle(dodged: bool) -> void:
	if dodged and _now == "red":
		_done("red", true)


# --- The fights ---------------------------------------------------------------------------------------------

func _spawn(at: Vector3) -> void:
	var h := TaughtHop.make()
	var spot := _dell.settle(at, clearing())
	h.position = Vector3(spot.x, _dell.ground_y(spot.x, spot.z) + 0.1, spot.z)
	h.circle_over.connect(_on_circle)
	_dell.add_child(h)
	h.emerge("burrow", 0.9)
	hops.append(h)
	Sfx.play("burrow_burst", h.position, -2.0, 1.1)


func _fight_one() -> void:
	_to(Part.ONE)
	_say("one")
	hops.clear()
	_queue = ["strike", "guard"]
	_now = ""
	_gap = 1.6
	_player.floor_hp = 1.0
	_spawn(clearing() + Vector3(0, 0, 6.0))


func _fight_two() -> void:
	_to(Part.TWO)
	_say("two")
	hops.clear()
	_queue = ["red", "charge"]
	_now = ""
	_gap = 1.6
	_player.floor_hp = 0.0
	_spawn(clearing() + Vector3(-5.0, 0, 2.5))
	_spawn(clearing() + Vector3(4.5, 0, 3.5))


func _won() -> void:
	if _now in ["parry", "finish", "heal"]:
		if _now == "parry":
			results["parry"] = false
		_now = ""
		card.teach("")
	_player.floor_hp = 0.0
	if part == Part.TWO:
		armor.drop(_dell, _dell.settle(_last_at, clearing()))
	_to(Part.BREATH if part == Part.ONE else Part.AFTER)


## A knock-out: the fight waits in the clearing, and starts over when you come back. What you learnt stays learnt.
func fallen() -> void:
	if not fighting():
		return
	for h in _alive():
		h.queue_free()
	hops.clear()
	_now = ""
	card.teach("")
	_said.erase("one")
	_said.erase("two")
	_to(Part.LEAD)


## The opening is over (camp reached or skipped).
func finish() -> void:
	if armor != null:
		armor.stop()
	if is_instance_valid(_player):
		_player.floor_hp = 0.0
	card = null
