class_name FirstArmor
extends Node
## The first core and board (step 473, PLAN-first-ten T5): the last Gristlehop drops them, four boxes explain, and the
## menu points at the next row until both are worn and the Compendium's New players section is open.
##   DROPS pick both up  ->  WEAR the menu, the core, the board  ->  READ the Compendium  ->  DONE
## It points, it never locks: every other row works. LET_GO s of play without getting further ends it, and the camp puts on
## whatever is still missing (Opening.grant_armor).

enum Step { OFF, DROPS, WEAR, READ, DONE }

const LET_GO := 60.0
const NAG := 14.0
const BOXES := {
	"armor": ["Armor", "core", "A core takes the hits. A board adjusts your stats. You wear one of each."],
	"gear": ["Your gear", "bag", "Everything you wear is under Equipment. {Gain} means better than what you have."],
	"reading": ["Reading gear", "upgrade", "Colour and pips show rarity, and the Greek letter is its grade. Higher is better."],
	"book": ["The Compendium", "book", "Every rule in the game is in this book. Start with New players."],
}

var step := Step.OFF
var pieces: Array[GearItem] = []
var drops: Array[Pickup] = []
var box: TipBox
var shown: Array[String] = []
var ready_to_talk := false      ## Pell has said their part
var _menu: MenuScreen
var _player: PlayerController
var _lessons: Lessons
var _got := 0
var _t := 0.0                   # s of play since the last step forward
var _nag := 0.0
var _was_open := false


func setup(menu: MenuScreen, player: PlayerController, lessons: Lessons) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the menu and the boxes stop the game
	_menu = menu
	_player = player
	_lessons = lessons


## The pieces every new game starts with.
static func make_pieces() -> Array[GearItem]:
	var out: Array[GearItem] = []
	for family in [Opening.CORE, Opening.BOARD]:
		out.append(GearItem.of_armor(SliceContent.armor(family), Enums.Rarity.COMMON, 1))
	return out


## They fall where the last enemy did.
func drop(parent: Node, at: Vector3) -> void:
	step = Step.DROPS
	pieces = make_pieces()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in pieces.size():
		var g := pieces[i]
		drops.append(Pickup.spawn(parent, at + Vector3(-0.7 + 1.4 * i, 0, 0), Pickup.Kind.ITEM, 1,
			{"type": "gear", "item": g, "name": g.full_name(), "color": UiStyle.rarity_color(g.rarity)}, _collect.bind(g), rng))


## Straight into the bag: the loot filter never takes these.
func _collect(p: PlayerController, g: GearItem) -> bool:
	if not p.progress.inventory.add_loot(g):
		return false
	_got += 1
	Sfx.ui("ui_confirm", -4.0)
	return true


func busy() -> bool:
	return step in [Step.DROPS, Step.WEAR, Step.READ]


func _process(delta: float) -> void:
	if not busy() or box != null or not is_instance_valid(_player):
		return
	var open := _menu.is_open()
	if not get_tree().paused:
		_t += delta
		_nag -= delta
	match step:
		Step.DROPS:
			if _got == pieces.size() and ready_to_talk:
				_box("armor", func(): _next(Step.WEAR))
		Step.WEAR:
			if open and not "gear" in shown:
				_box("gear", _menu.refresh)
			elif _worn(pieces[0]) and _worn(pieces[1]):
				_box("reading", func():
					_next(Step.READ)
					if _menu.is_open():
						_menu.refresh())
		Step.READ:
			if open and _row("start_page") >= 0:
				_next(Step.DONE)
				_menu.refresh()
				_menu.flash("Have a look round. %s closes the menu." % Opening.button("menu"))
				return
			if open and not "book" in shown and _row("compendium") >= 0:
				_box("book", _menu.refresh)
	if step in [Step.WEAR, Step.READ] and not open and box == null:
		if _was_open or _nag <= 0.0:
			remind()
	_was_open = open
	if _t > LET_GO and not open:
		_next(Step.DONE)


## Pell says what is still to do, with the menu's button on the card.
func remind() -> void:
	_nag = NAG
	match step:
		Step.DROPS:
			_lessons.repeat("drop")
		Step.WEAR:
			if "gear" in shown:   # they have been in the menu and left
				_lessons.repeat("bag")
			_lessons.show_card("menu")
		Step.READ:
			_lessons.repeat("book")
			_lessons.show_card("menu")


func _next(s: Step) -> void:
	step = s
	_t = 0.0
	_nag = 0.0
	if s == Step.DONE:
		_lessons.show_card("")
		_menu.pointer = Callable()
	else:
		_menu.pointer = _point


func _worn(g: GearItem) -> bool:
	return _player.progress.equipment.is_equipped(g)


func _box(id: String, then: Callable) -> void:
	shown.append(id)
	var b: Array = BOXES[id]
	_menu.covered = true
	box = TipBox.open(self, b[0], b[1], (b[2] as String).format({"Gain": CompendiumText.colour_word("gain").capitalize()}))
	box.closed.connect(func():
		box = null
		_menu.covered = false
		_t = 0.0
		then.call())


func _row(id: String) -> int:
	for i in _menu._entries.size():
		if _menu._entries[i].get("id", "") == id:
			return i
	return -1


## Which row of the open page leads on: the nearest thing to the goal that is on it, or none (go back).
func _point(entries: Array) -> Dictionary:
	var ways: Array = []
	match step:
		Step.WEAR:
			var i := 0 if not _worn(pieces[0]) else 1
			if _worn(pieces[i]):
				return {}
			ways = [pieces[i], ["core", "board"][i], "equipment"]
		Step.READ:
			ways = ["start", "compendium"]
		_:
			return {}
	for w in ways:
		for i in entries.size():
			var e: Dictionary = entries[i]
			if (w is GearItem and e.get("new_of") == w) or (w is String and e.get("id", "") == w):
				return {"row": i, "line": ""}
	return {"row": -1, "line": "%s: go back" % PlayerInput.prompt_text("ESC", "B")}


## Skipped, or the camp is reached.
func stop() -> void:
	step = Step.DONE
	if box != null:
		box.get_parent().remove_child(box)
		box.queue_free()
		box = null
	if is_instance_valid(_menu):
		_menu.pointer = Callable()
		_menu.covered = false
