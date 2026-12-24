class_name FirstTenLog
extends Node
## Step 488 (PLAN-first-ten T8): notes for the watch test. From New Game it writes a time per beat, the lessons done or let go,
## falls and the way to the first portal into PATH, a plain text file on this computer. Nothing is sent anywhere, and nothing that
## names the player is written. It only looks at the game: the opening doesn't know it is there.
## Started by `TestArena.enter_dell` for a game that saves (never for tools and tests that don't).

const PATH := "user://first_ten.log"
const FULL := 200000          # bytes: a file past this starts over, the old one kept beside it as .old
const MOVE_BY := 40.0         # s: PLAN-first-ten section 12
const TEN := 600.0
const STOP := 90.0 * 60.0     # late enough for "find the New players pages again an hour later"
const PARTS := {
	Lessons.Part.MEET: "Met Pell", Lessons.Part.ONE: "First fight", Lessons.Part.BREATH: "First fight won", Lessons.Part.TWO: "Second fight",
	Lessons.Part.AFTER: "Second fight won", Lessons.Part.ARMOR: "The armor drops", Lessons.Part.ROAD: "The road is open",
}
const LESSONS := {
	"move": "moving", "jump": "jumping", "strike": "the combo", "guard": "guarding", "red": "leaving a red circle", "charge": "the charged blow",
	"parry": "parrying", "heal": "healing",
}

static var path := PATH       ## tools and tests write elsewhere

var arena: Node
var clock := func() -> float: return Time.get_ticks_msec() / 1000.0   ## real seconds, menus and pauses included: what a watcher's watch says
var lines: Array[String] = []
## What the checks at the end are read from.
var moved_at := -1.0
var camp_at := -1.0
var portal_at := -1.0
var falls := 0
var skipped := false
var results := {}
var fights := 0
var wore := false             ## both pieces put on by the player
var book := 0                 ## times the New players pages were opened after the opening
var _from := 0.0
var _beat := -1
var _part := -1
var _step := -1
var _dead := false
var _reading := false
var _road := false
var _summed := false


func start(a: Node) -> void:
	arena = a
	process_mode = Node.PROCESS_MODE_ALWAYS
	_from = clock.call()
	_trim()
	_write("")
	_write("=== New game, %s, on a %s ===" % [Time.get_datetime_string_from_system(false, true), "pad" if PlayerInput.using_pad() else "keyboard"])


func now() -> float:
	return clock.call() - _from


static func stamp(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


func note(what: String) -> void:
	_write("%6s  %s" % [stamp(now()), what])


func _process(_delta: float) -> void:
	if not is_instance_valid(arena):
		return
	look()


## One look round: whatever has changed since the last one is written down.
func look() -> void:
	var p: PlayerController = arena.player
	if p.is_dead() and not _dead:
		falls += 1
		note("Knocked out (%d)" % falls)
	_dead = p.is_dead()
	if arena.in_dell():
		_look_opening(arena.opening, p)
	elif camp_at < 0.0:
		camp_at = now()
		skipped = not _road
		note("In camp%s" % (", the opening skipped" if skipped else ", by the road"))
	else:
		_look_after()
	if not _summed and now() >= TEN:
		note("Ten minutes: %s, level %d" % [_place(), arena.progress.level])
		_sum_up()
	if now() >= STOP:
		note("End of the notes")
		set_process(false)


func _look_opening(o: Opening, p: PlayerController) -> void:
	if o.beat != _beat:
		_beat = o.beat
		if _beat == Opening.Beat.WALK:
			note("You have control")
	if _beat != Opening.Beat.WALK and _beat != Opening.Beat.DONE:
		return
	if moved_at < 0.0 and p.is_on_floor() and p.global_position.distance_to(o.dell.arrival_point()) > 1.5:
		moved_at = now()
		note("Moving")
	var l := o.lessons
	_road = l.road_open
	for id in l.results:
		if not results.has(id):
			note("  learnt %s" % LESSONS.get(id, id) if l.results[id] else "  let go: %s" % LESSONS.get(id, id))
		results[id] = l.results[id]
	if l.part != _part:
		_part = l.part
		if _part in [Lessons.Part.BREATH, Lessons.Part.AFTER]:
			fights += 1
		if PARTS.has(_part):
			note(PARTS[_part])
	if l.armor != null and l.armor.step != _step:
		_look_armor(l.armor, p)


func _look_armor(a: FirstArmor, p: PlayerController) -> void:
	var before := _step
	_step = a.step
	var on := not a.pieces.is_empty() and a.pieces.all(func(g): return p.progress.equipment.is_equipped(g))
	if _step == FirstArmor.Step.READ:
		wore = on
		note("  put on the core and the board")
	elif _step == FirstArmor.Step.DONE:
		if before != FirstArmor.Step.READ:
			note("  let go: putting on the armor")
		elif arena.menu.is_open():
			note("  opened the New players pages, led there")
		else:
			note("  let go: the New players pages")


## In camp and past it: the pages found alone, and the first way out.
func _look_after() -> void:
	var m: MenuScreen = arena.menu
	var there: bool = m.is_open() and m._entries.any(func(e): return e.get("id", "") == "start_page")
	if there and not _reading:
		book += 1
		note("Opened the New players pages alone (%d)" % book)
	_reading = there
	if portal_at < 0.0 and arena.region != &"":
		portal_at = now()
		note("Through the portal, %s after reaching camp" % stamp(portal_at - camp_at))
		if not _summed:
			_sum_up()


func _place() -> String:
	if arena.in_dell():
		return "still in the opening"
	return "in camp" if arena.region == &"" else "out in %s" % String(arena.region).replace("_", " ")


## The checks of section 12 that a file can answer: [what, passed].
func checks() -> Array:
	return [
		["moving within %d s%s" % [int(MOVE_BY), "" if moved_at < 0.0 else " (%s)" % stamp(moved_at)], moved_at >= 0.0 and moved_at <= MOVE_BY],
		["both fights won, with a guard and a red circle left", fights >= 2 and results.get("guard", false) and results.get("red", false)],
		["core and board put on by hand", wore],
		["New players pages found alone", book > 0],
		["portal reached inside ten minutes%s" % ("" if portal_at < 0.0 else " (%s)" % stamp(portal_at)), portal_at >= 0.0 and portal_at <= TEN],
	]


func _sum_up() -> void:
	_summed = true
	_write("   --- the watch test so far%s ---" % (", OPENING SKIPPED" if skipped else ""))
	for c in checks():
		_write("   %s  %s" % ["yes" if c[1] else "NO ", c[0]])
	_write("   Only you can tell: did they ask for help, can they say where they're heading, do they want to keep going?")


# --- The file ----------------------------------------------------------------------------------------------

static func _trim() -> void:
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if f == null or f.get_length() < FULL:
		return
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".old"))


## Written at once, line by line: a player who quits half-way is the one worth reading about. A file that can't be written is no
## reason to bother the player.
func _write(line: String) -> void:
	lines.append(line)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()
