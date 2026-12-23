class_name UnderFloor
extends DungeonBase
## What the four second floors share (step 427, docs/PLAN-knellborn.md): three chimes in any order open the boss door, a shrine you arrive at
## and one before the boss, enemies KB_FLOOR_LEVELS over the floor above with an Elite leading each room's last wave, a boss hall with
## nothing in it but the Knellborn, and a way out to camp. A floor (SunkenBelfry) lays its map and its three puzzles.

## Something the scene should tell the player.
@warning_ignore("unused_signal")
signal said(text: String)

var chimes: Array[HandChime] = []
var boss_gate: ChimeGate
var boss_room: AmbushRoom


func _way_out(door_name: String) -> void:
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave %s" % door_name
	exit_door.title = "Way out"
	exit_door.frame_color = theme.trim
	exit_door.glow_color = Color(1.0, 0.85, 0.6)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))


## A sealing room at this floor's levels; the last wave is led by an Elite of `lead`.
func _hall(ch: String, id: StringName, waves: Array, lead: String, more: Array = []) -> AmbushRoom:
	waves[-1].push_front({"kind": lead, "count": 1, "variant": Enums.Variant.ELITE})
	var r := _ambush(ch, id, waves, "room", more)
	r.level_bonus = Tuning.KB_FLOOR_LEVELS
	return r


func _path(id: StringName, mark: String, waves: Array) -> AmbushRoom:
	var r := _trigger(id, layout.find(mark)[0], waves)
	r.level_bonus = Tuning.KB_FLOOR_LEVELS
	triggers.append(r)
	return r


func _chime(at: Vector3, chime_name: String, then: Callable = Callable()) -> HandChime:
	var c := HandChime.new()
	c.chime_name = chime_name
	c.position = at
	add_child(c)
	c.rung.connect(func(_c):
		run.add_key(StringName("chime_%s" % chime_name))
		var last := boss_gate.unlock()
		said.emit("The last lock lets go. The great door is open." if last
			else "A lock on the great door lets go. Chimes rung: %d of %d." % [boss_gate.have, boss_gate.need])
		if then.is_valid():
			then.call())
	chimes.append(c)
	return c


func _boss_gate(ch: String) -> void:
	boss_gate = ChimeGate.new()
	boss_gate.width = 5.2
	_place_across(boss_gate, layout.find(ch)[0])
	add_child(boss_gate)


## The Knellborn alone in its hall (no padding adds). It builds what it needs from the hall's middle and half-size (TestArena hands it those).
func _boss_hall(ch: String, kind: String) -> void:
	var rng_state := rng.state
	boss_room = _ambush(ch, &"boss", [[{"kind": kind, "count": 1, "at": Vector3(0, 0, -6), "variant": Enums.Variant.NORMAL}]], "boss")
	rng.state = rng_state
	boss_room.level_bonus = Tuning.KB_FLOOR_LEVELS + 3
	boss_ch = ch


var boss_ch := "M"


func boss_centre() -> Vector3:
	return layout.room_center(boss_ch)


func boss_half() -> Vector2:
	return layout.room_size(boss_ch) * 0.5


func in_boss_arena(p: Vector3) -> bool:
	return layout.room_rect(boss_ch).has_point(layout.cell_of(p))


func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = boss_centre() + Vector3(0, 0, boss_half().y - 5.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


## A line for the run's panel (a puzzle's clock); "" for none.
func status_text() -> String:
	return ""


func checkpoint_position() -> Vector3:
	var s := shrine2 if run and run.checkpoint == &"shrine2" else shrine
	return s.position + Vector3(-2.5, 0.1, 0)


## Borrowed floor (step 452): the passages down here are short and full, so the hub takes the rest: a cell in from its walls, clear of its doors
## and of everything `avoid` names. No puzzle stands in a hub.
func _mix_ground(avoid: Array[Vector3]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var inner := layout.room_rect("H").grow(-1)
	for cell in layout.find("H"):
		var p := layout.center_v(cell)
		if inner.has_point(cell) and avoid.all(func(a): return Vector2(a.x - p.x, a.z - p.z).length() >= 6.0):
			out.append(cell)
	return out


func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h in hazards:
		out.append(h.position)
	for n in chests + chimes + secret_walls.values() + urns + triggers + [shrine, shrine2, boss_gate, exit_door]:
		if is_instance_valid(n):
			out.append(n.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	out.append(boss_centre())
	return out
