class_name Ordeal
extends Node3D
## An Ordeal (step 571, revision 1 O1; GDD 09 "Ordeals"): the kit every region's challenge stands on. The node is the landmark, in open
## field where the track passes it: a door that asks first and says what is tested and what it pays. The challenge itself is a sealed
## ring of its own, far off the field (`arena_at`), so nothing out there ever wanders in. The rules live here, the challenge in a subclass:
##   - it lasts `limit` seconds at most; its goal is always on the HUD (`hud_state`, OrdealPanel);
##   - it can't knock you out: HP stops at 1 and the try ends (PlayerController.floor_hp), so no shards, no run and no life is lost;
##   - whatever way it ends you have the HP, MP and disks you came with (`_taken`), and stand at the door again;
##   - on Hard and up the Hard version is played. What a win is worth is `Ordeals`, the saving is the scene's (TestArena "Ordeals").
## A new one: a subclass with `_build_landmark`, `_build_ring`, `_begin`, `_run`, `_clear` and `hud_state`; its row in Ordeals.LIST; its
## landmark placed in the field's `_populate` with `field.place_ordeal(o, at, keep)`.

signal asked(player: PlayerController)                      ## someone stands at the door
signal leave_asked(player: PlayerController)                ## ... or at the way out of the ring
signal started
signal won
signal over(did_win: bool, why: String)                     ## the try has ended and been shown: put the player back at the door
signal said(text: String, seconds: float)
signal looked(view: Dictionary)                              ## the camera should turn to `view()` afresh (a ring of several places)

enum State { IDLE, RUN, SHOWN }

var id: StringName = &""
var mode: Enums.Mode = Enums.Mode.NORMAL
var level := 1
var limit := 180.0
var left := 0.0
var state := State.IDLE
var player: PlayerController
var door: DungeonDoor
var way_out: Interactable
var ring: Node3D            ## the arena's root, built the first time someone goes in
var arena_at := Vector3.ZERO     ## the ring's centre, in the world
var rng := RandomNumberGenerator.new()
var tries := 0
var _taken := {}
var _show := 0.0
var _did_win := false
var _why := ""


func _enter_tree() -> void:
	add_to_group("ordeals")


func _ready() -> void:
	rng.randomize()
	_build_landmark()
	if door != null:
		door.used.connect(func(p): if not running(): asked.emit(p))


func _exit_tree() -> void:
	release()


func row() -> Dictionary:
	return Ordeals.find(id)


## The Hard version is the one Hard mode and up plays.
func is_hard() -> bool:
	return mode >= Enums.Mode.HARD


func running() -> bool:
	return state != State.IDLE


## Decided, and won: it is being shown.
func is_won() -> bool:
	return state == State.SHOWN and _did_win


## What the door says: the test, then what it pays you now.
func ask_text(p: PlayerProgress) -> String:
	var o := row()
	var out := "It tests %s. %s%s" % [o.tests, o.how, " " + o.hard_how if is_hard() else ""]
	var pays: Array[String] = []
	if not Ordeals.keystones_open(p):
		pays.append("your passive trees' keystones open")
	var points := 0 if Ordeals.won(p, id) else Tuning.ORDEAL_POINTS
	if is_hard() and not Ordeals.won(p, id, true):
		points += Tuning.ORDEAL_HARD_POINTS
	if points > 0:
		pays.append("%d ascendancy point%s" % [points, "" if points == 1 else "s"])
	out += "\n" + ("Win: %s." % " and ".join(pays) if not pays.is_empty() else "You have won all it has to give here. Win it again for the love of it.")
	if not is_hard() and Ordeals.won(p, id):
		out += " Its harder version waits on Hard."
	return out + "\nLosing costs nothing. Try as often as you like."


# --- A try -------------------------------------------------------------------------------------------

## Takes `p` in. The scene moves the player to `arrival()` and the camera with them.
func enter(p: PlayerController) -> void:
	if running():
		return
	player = p
	if ring == null:
		ring = Node3D.new()
		ring.name = "Ring"
		ring.top_level = true
		add_child(ring)
		ring.global_position = arena_at
		_build_ring()
	ring.visible = true
	_taken = {"hp": p.hp, "mp": p.caster.mp, "disks": p.disks_left, "floor": p.floor_hp}
	p.hp = p.max_hp            # inside you fight whole: what you came with waits at the door
	p.caster.mp = p.caster.max_mp
	p.statuses.clear_debuffs()
	p.floor_hp = 1.0
	p.disks_left = 0
	p.end_parry_chain()
	tries += 1
	left = limit
	_did_win = false
	state = State.RUN
	_begin()
	started.emit()


func arrival() -> Vector3:
	return arena_at + Vector3(0, 0.1, 4.0)


## Where you stand when it is over: a step out from the door.
func door_step() -> Vector3:
	return door.global_position + Vector3(0, 0.1, 3.0)


func _physics_process(delta: float) -> void:
	match state:
		State.RUN:
			if not is_instance_valid(player):
				state = State.IDLE
				return
			left = maxf(left - delta, 0.0)
			if player.hp <= 1.0 or player.is_dead():
				finish(false, "You are spent")
			elif left <= 0.0:
				finish(false, "Out of time")
			elif not _inside():
				finish(false, "You left the ring")
			else:
				_run(delta)
		State.SHOWN:
			_show -= delta
			if _show <= 0.0:
				var why := _why
				var did := _did_win
				release()
				over.emit(did, why)


## The try is decided. What happens next is shown for a moment, then `over`.
func finish(did_win: bool, why: String = "") -> void:
	if state != State.RUN:
		return
	state = State.SHOWN
	_did_win = did_win
	_why = why
	_show = Tuning.ORDEAL_WIN_SHOW if did_win else Tuning.ORDEAL_FAIL_SHOW
	_clear(did_win)
	if did_win:
		won.emit()


## Hands back everything the ring borrowed. Safe to call at any time (the field may be left or freed mid-try).
func release() -> void:
	if state == State.IDLE:
		return
	if state == State.RUN:
		_clear(false)
	state = State.IDLE
	if ring != null:
		ring.visible = false
	if is_instance_valid(player) and not _taken.is_empty():
		player.floor_hp = _taken.floor
		player.disks_left = _taken.disks
		player.statuses.clear_debuffs()
		player.hp = player.max_hp if _did_win else clampf(_taken.hp, 1.0, player.max_hp)
		player.caster.mp = player.caster.max_mp if _did_win else minf(_taken.mp, player.caster.max_mp)
		player.end_parry_chain()
	_taken = {}


func _inside() -> bool:
	var d := player.global_position - arena_at
	return absf(d.y) < 12.0 and Vector2(d.x, d.z).length() < ring_radius() + 3.0


# --- What a subclass gives ---------------------------------------------------------------------------

func ring_radius() -> float:
	return 11.0


## How the camera holds the ring: {at: the centre, wide: metres to show, pitch}. Emit `looked` when it changes mid-try.
func view() -> Dictionary:
	return {"at": arena_at + Vector3(0, 0, -1.6), "wide": ring_radius() * 2.0, "pitch": Tuning.ORDEAL_PITCH}


## Where the camera turns as it is won: [centre, pitch in degrees]. [] leaves it be.
func win_view() -> Array:
	return []


## What else of the landmark is solid: [foot, radius, height] (its two pillars are).
func solids() -> Array:
	return []


## The landmark and its `door`.
func _build_landmark() -> void:
	pass


## The arena, under `ring` (its own space, centre 0).
func _build_ring() -> void:
	pass


func _begin() -> void:
	pass


## Every physics tick of a try.
func _run(_delta: float) -> void:
	pass


## The try is over: nothing may hurt the player any more.
func _clear(_did_win_it: bool) -> void:
	pass


## What the HUD shows (OrdealPanel): {title, goals: [done, of], chain: [now, need], line, left}, and if it likes `pip` (the goals'
## shape: bell, shell, core or star), `count` (the word before the chain) and `hold` (0..1, how much of the chain's time is left).
func hud_state() -> Dictionary:
	return {"title": String(row().name).to_upper(), "goals": [0, 0], "chain": [0, 0], "line": "", "left": left}


func map_rects() -> Array:
	var r := ring_radius()
	return [{"rect": Rect2(arena_at.x - r, arena_at.z - r, r * 2.0, r * 2.0), "kind": "room", "seen": true}]
