extends TestCase
## Step 14: secret walls (hidden rooms and trials) and a map that uncovers as you explore.


func _spire(m: Enums.Mode = Enums.Mode.NORMAL) -> DrownedSpire:
	var d := DrownedSpire.new()
	d.mode = m
	d._build()
	return d


func test_secret_rooms_on_the_map() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var l := DrownedSpire.make_layout(m)
		check(l.rooms_are_rectangles(), "secret rooms are rectangles")
		for mark in DrownedSpire.SECRETS:
			if l.find(mark).is_empty():
				continue
			var cell: Vector2i = l.find(mark)[0]
			var room: String = DrownedSpire.SECRETS[mark]
			# The passage is the only way in: every floor cell around the room is the room or it.
			var rect := l.room_rect(room)
			var ways := 0
			for r in range(rect.position.y - 1, rect.end.y + 1):
				for c in range(rect.position.x - 1, rect.end.x + 1):
					if rect.has_point(Vector2i(c, r)):
						continue
					if l.is_floor(c, r) and (c == rect.position.x - 1 or c == rect.end.x or r == rect.position.y - 1 or r == rect.end.y) \
							and (c >= rect.position.x and c < rect.end.x or r >= rect.position.y and r < rect.end.y):
						ways += 1
						eq(Vector2i(c, r), cell, "%s is reached only through %s" % [room, mark])
			eq(ways, 1, "%s has one way in" % room)
	eq(DrownedSpire.make_layout(Enums.Mode.NORMAL).find("W").size(), 0, "the Elite room is Hard only")


func test_secrets_are_hidden_until_found() -> void:
	var d := _spire()
	eq(d.secrets_total(), 3, "3 secrets on Normal")
	eq(_spire_free(_spire(Enums.Mode.HARD)), 4, "4 on Hard")
	var nook := d.layout.room_center("n")
	var hall := d.layout.center_v(d.layout.find("E")[0])
	eq(d.nav_path(hall, nook).size(), 0, "the wall bars the way")
	check(d.map_rects.any(func(r): return r.get("hidden", false) and r.rect.has_point(Vector2(nook.x, nook.z))),
		"the nook is off the map")
	check(d._roofs.has("Y"), "and roofed over, so the camera can't give it away")
	var w: BreakableWall = d.secret_walls["Y"]
	check(w.prompt().contains("hollow"), "a hint when you're right next to it")
	var found := []
	d.secret_found.connect(func(mark, n, total): found.append([mark, n, total]))
	for i in BreakableWall.HITS_TO_BREAK:
		w.strike()
	check(w.is_broken, "three hits break it")
	eq(found, [["Y", 1, 3]], "reports the secret and the count")
	check(not d.map_rects.any(func(r): return r.get("hidden", false) and r.rect.has_point(Vector2(nook.x, nook.z))),
		"the nook shows on the map")
	check(not d._roofs.has("Y"), "the roof comes off")
	check(not d.nav_path(hall, nook).is_empty(), "the way is open")
	check(d.secret_front("Y").distance_to(w.position) < 2.6, "the strike point faces the wall")
	d.free()


func _spire_free(d: DrownedSpire) -> int:
	var n := d.secrets_total()
	d.free()
	return n


func test_trial_of_sparks() -> void:
	var d := _spire()
	var g := d.layout.room_rect("g")
	var inside := d.hazards.filter(func(h): return g.has_point(d.layout.cell_of(h.position)))
	eq(inside.size(), (g.size.y - 2) * g.size.x, "every row but the first and last is charged")
	check(inside.any(func(h): return h.phase_offset != inside[0].phase_offset), "rows pulse out of step")
	check(g.has_point(d.layout.cell_of(d.gauntlet_chest.position)), "the prize is in the room")
	eq(d.gauntlet_chest.loot_table, "hidden_chest")
	d.free()


func test_trial_timer() -> void:
	var room := AmbushRoom.new()
	room.waves = [[{"kind": "Gristlehop", "count": 1}]]
	room.logic = AmbushRoomState.new(1)   # made in _ready; these rooms aren't in a tree
	var t := Trial.new()
	t.room = room
	t.time_limit = 10.0
	var results := []
	t.finished.connect(func(won): results.append(won))
	t.advance(1.0)
	eq(t.state, Trial.State.WAITING, "waits for the room to seal")
	room.logic.state = AmbushRoomState.State.SEALED
	t.advance(0.1)
	eq(t.state, Trial.State.RUNNING)
	t.advance(4.0)
	near(t.time_left, 6.0, 0.01, "counting down")
	room.logic.state = AmbushRoomState.State.IDLE   # a knock-out reset the room
	t.advance(0.1)
	eq(t.state, Trial.State.WAITING, "resets with the room")
	room.logic.state = AmbushRoomState.State.SEALED
	t.advance(0.1)
	near(t.time_left, 10.0, 0.01, "a fresh clock")
	room.logic.state = AmbushRoomState.State.CLEARED
	t.advance(0.1)
	eq(results, [true], "cleared in time: won")
	var late := Trial.new()
	late.room = AmbushRoom.new()
	late.room.waves = room.waves
	late.room.logic = AmbushRoomState.new(1)
	late.time_limit = 1.0
	late.finished.connect(func(won): results.append(won))
	late.room.logic.state = AmbushRoomState.State.SEALED
	late.advance(0.1)
	late.advance(2.0)
	eq(late.state, Trial.State.OVERTIME, "time's up, but the fight goes on")
	late.room.logic.state = AmbushRoomState.State.CLEARED
	late.advance(0.1)
	eq(results, [true, false], "finished late: lost")
	for n in [t, late, room, late.room]:
		n.free()


func test_map_uncovers_cell_by_cell() -> void:
	var m := Minimap.new()
	var corridor := {"rect": Rect2(-2.5, -52.5, 5, 50), "kind": "path", "seen": false}
	var room := {"rect": Rect2(-12.5, -77.5, 25, 25), "kind": "room", "seen": false}
	var secret := {"rect": Rect2(12.5, -77.5, 10, 10), "kind": "room", "seen": false, "hidden": true}
	m.rects = [{"rect": Rect2(-5, 10, 10, 10), "kind": "camp", "seen": true}, corridor, room, secret]
	m.reveal_around(Vector2(0, 15))
	check(m.explored_share() < 0.3, "only the camp at first (%.2f)" % m.explored_share())
	check(not corridor.seen, "the corridor is still dark")
	m.reveal_around(Vector2(0, -5))
	check(corridor.seen, "its first cells uncover as you step in")
	check(not m.revealed.has(Minimap.cell_of(Vector2(0, -45))), "but not the far end")
	m.reveal_around(Vector2(0, -45))
	check(m.revealed.has(Minimap.cell_of(Vector2(0, -45))), "walking on uncovers more")
	check(not m.revealed.has(Minimap.cell_of(Vector2(0, -25))), "cells you never came near stay dark")
	m.reveal_around(Vector2(0, -56))
	check(m.revealed.has(Minimap.cell_of(Vector2(-10, -75))), "stepping into a room reveals all of it")
	check(not secret.seen, "a hidden room never shows")
	secret.hidden = false
	m.reveal_around(Vector2(15, -72))
	check(secret.seen, "until it's un-hidden and you go there")
	m.reveal_all()
	near(m.explored_share(), 1.0, 0.001)
	m.free()
