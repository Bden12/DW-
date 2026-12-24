class_name RiftPocket
extends RefCounted
## Step 271 (GDD 09 Hidden-room events, HR-4): the Rift pocket. A sealed room whose wall tears open on
## a rift: two blue glowing edges either side of the mouth. Inside, a short jump course (skill
## `jump-course`; `validate()` and `shape_issues()` clean) over a drop, ending on a high ledge with a
## rare chest. The clock starts when someone steps in: the rift's edges close in over Tuning.RIFT_TIME s
## (turning from blue to red for the last Tuning.RIFT_RED s, a tick each second), and each pad shakes
## Tuning.RIFT_PAD_WARN s, then drops, once you have landed on the next one. A fall sets you back on the
## start pad (and the pads come back up); the rift closing pushes you out empty-handed; opening the
## chest pulls you home after Tuning.RIFT_EXIT s. State lives on the room dict (`room.rift`) and runs on
## DungeonEvents.advance (`DungeonEventKit.tick_sealed`).

const D := 0.9
const BLUE := Color(0.35, 0.78, 1.0)
## Pads in route order (u: metres into the room from the mouth cell's middle, v: sideways, y: top
## height, size). The body is 15 x 15 m (u 2.5..17.5); index 0 is the start pad (never sinks), the
## last the goal ledge. One idea in four beats: a short hop out, a climb, the long gap, back over the top.
const PADS := [
	[4.6, 0.0, D, 3.4],      # start
	[8.4, -4.4, D, 2.4],     # introduce: a plain hop
	[12.4, -5.0, D + 0.6, 2.4],   # develop: a hop and a step up
	[12.6, 0.9, D + 0.6, 3.0],    # twist: the long gap (3.2 m), then a rest
	[9.2, 4.6, D + 1.2, 2.4],     # turn back over the top, up again
	[4.6, 5.0, D + 2.1, 3.2],     # conclude: the high ledge with the chest
]


## Whole-course geometry for `room`, built in world-aligned local space around the mouth cell's middle.
static func build_course(room: Dictionary) -> JumpCourse:
	var c := JumpCourse.new()
	var ids := []
	for p in PADS:
		var w := to_world(room, p[0], p[1])
		var kind := JumpPlatform.Kind.STATIC
		ids.append(c.add(JumpPlatform.make(kind, Vector3(w.x, p[2], w.y), Vector2(p[3], p[3]), p[2])))
	for i in ids.size() - 1:
		c.link(ids[i], ids[i + 1])
	var a := to_world(room, 2.5, -7.5)
	var b := to_world(room, 17.5, 7.5)
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	c.set_pool(Rect2(lo, hi - lo), 0.0)
	var r0 := to_world(room, -1.0, 0.0)
	var r1 := to_world(room, 2.9, 0.0)
	c.add_ramp(Vector3(r0.x, 0, r0.y), Vector3(r1.x, D, r1.y))
	return c


## (u, v) in the room's frame (u into the room from the mouth cell's middle, v to the left of that
## heading) as a world-aligned XZ offset. `room.dir` points out of the room, so "in" is its opposite.
static func to_world(room: Dictionary, u: float, v: float) -> Vector2:
	var inward := -Vector2(room.dir.x, room.dir.y)
	return inward * u + Vector2(-inward.y, inward.x) * v


static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var origin: Vector3 = h.layout.center_v(room.mouth)
	var course := build_course(room)
	course.position = origin
	course.safe_fixed = 0
	course.set_skin("fen" if h.set_key in ["", "gloamfen"] else "isle")   # step 534: the dungeon's own pads
	var v := {"course": course, "started": false, "t": 0.0, "closed": false, "chest": null, "claimed": false,
		"exit_t": -1.0, "reset": false, "bars": [], "light": null, "tick": 0, "hum_t": 0.0, "plug": null,
		"origin": origin, "falls": 0}
	room["rift"] = v
	h.add_child(course)
	course.fell.connect(func(_p): v.reset = true; v.falls += 1)
	var top := course.platforms[course.platforms.size() - 1]
	var chest := h.spawn_chest(origin + top.position + Vector3(0, 0.08, 0), "hidden_chest")
	v.chest = chest
	chest.used.connect(func(p): _opened(h, room, chest, p))
	_build_edges(h, room)
	Sfx.play("rift_hum", origin + Vector3(0, 1.5, 0), 0.0, 1.0)


## How wide the opening is left (half-width in metres) at clock `t`.
static func half_gap(t: float) -> float:
	var k := clampf(t / Tuning.RIFT_TIME, 0.0, 1.0)
	return lerpf(Tuning.RIFT_GAP_OPEN, Tuning.RIFT_GAP_END, k)


## 0 while blue, 1 at the close: the last RIFT_RED seconds ramp the edge to red.
static func redness(t: float) -> float:
	return clampf((t - (Tuning.RIFT_TIME - Tuning.RIFT_RED)) / Tuning.RIFT_RED, 0.0, 1.0)


static func _edge_pos(room: Dictionary, origin: Vector3, side: float, t: float) -> Vector3:
	var w := to_world(room, -1.6, side * half_gap(t))
	return origin + Vector3(w.x, 1.7, w.y)


static func _build_edges(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.rift
	for s in [-1.0, 1.0]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 3.4, 0.3)
		bar.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = BLUE
		mat.emission_enabled = true
		mat.emission = BLUE
		mat.emission_energy_multiplier = 1.2
		bar.material_override = mat
		bar.position = _edge_pos(room, v.origin, s, 0.0)
		bar.set_meta("side", s)
		h.add_child(bar)
		v.bars.append(bar)
	var light := OmniLight3D.new()
	light.light_color = BLUE
	light.light_energy = 1.4
	light.omni_range = 7.0
	var w := to_world(room, -1.6, 0.0)
	light.position = v.origin + Vector3(w.x, 1.7, w.y)
	h.add_child(light)
	v.light = light


static func _style_edges(room: Dictionary) -> void:
	var v: Dictionary = room.rift
	var col := BLUE.lerp(GroundFx.DANGER, redness(v.t))
	var wob := sin(v.t * (4.0 + 8.0 * redness(v.t))) * 0.04 * (1.0 + 3.0 * redness(v.t))
	for bar in v.bars:
		var s: float = bar.get_meta("side")
		bar.position = _edge_pos(room, v.origin, s, v.t) + Vector3(0, wob, 0)
		var m := bar.material_override as StandardMaterial3D
		m.albedo_color = col
		m.emission = col
		m.emission_energy_multiplier = 1.2 + 0.6 * redness(v.t) * (0.5 + 0.5 * sin(v.t * 14.0))
	if v.light:
		v.light.light_color = col


static func opened(room: Dictionary) -> bool:
	return room.rift.chest != null and is_instance_valid(room.rift.chest) and room.rift.chest.opened \
		and not room.rift.chest.get_meta("lost", false)


static func _opened(h: DungeonEvents, room: Dictionary, chest: Chest, _p: PlayerController) -> void:
	var v: Dictionary = room.rift
	if v.closed or v.claimed:
		return
	v.claimed = true
	v.exit_t = 0.0
	h.event_reward.emit(h.scaled(Tuning.RIFT_SHARDS), h.scaled(Tuning.RIFT_GOLD),
		chest.global_position + Vector3(0, 0.5, 0) if chest.is_inside_tree() else chest.position)
	h.say("The rift is pulling at you. Hold on...")


## Players in the room's cells (the neck counts: the rift is there).
static func players_inside(h: DungeonEvents, room: Dictionary) -> Array:
	return h.players().filter(func(p): return room.cells.has(h.layout.cell_of((p as Node3D).global_position)))


static func _in_pocket(h: DungeonEvents, room: Dictionary) -> Array:
	return h.players().filter(func(p):
		var c := h.layout.cell_of((p as Node3D).global_position)
		return room.cells.has(c) and c != room.mouth)


static func tick(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.rift
	if v.closed:
		return
	if not v.started:
		if _in_pocket(h, room).is_empty():
			return
		v.started = true
		Sfx.play("rift_hum", v.origin + Vector3(0, 1.5, 0), 3.0, 0.8)
		h.say("The rift is closing! Cross, take what waits, and get out!")
	v.t += delta
	v.hum_t += delta
	if v.hum_t >= 3.0:
		v.hum_t = 0.0
		Sfx.play("rift_hum", v.origin + Vector3(0, 1.5, 0), 0.0, 1.0 - 0.15 * redness(v.t))
	var left: float = Tuning.RIFT_TIME - v.t
	if left <= Tuning.RIFT_RED and int(ceil(left)) != v.tick and left > 0.0:
		v.tick = int(ceil(left))
		Sfx.play("rift_tick", v.origin + Vector3(0, 1.5, 0), 2.0, 0.9 + 0.1 * (Tuning.RIFT_RED - left) / Tuning.RIFT_RED)
	_style_edges(room)
	_crumble(h, room)
	if v.exit_t >= 0.0:
		v.exit_t += delta
		if v.exit_t >= Tuning.RIFT_EXIT:
			_close(h, room, true)
			return
	if v.t >= Tuning.RIFT_TIME:
		_close(h, room, false)


## The pad you left shakes and drops once you stand on the next; a fall puts every sunk pad back.
static func _crumble(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.rift
	var course: JumpCourse = v.course
	for i in range(2, course.platforms.size()):
		for p in h.players():
			if course.platforms[i].holds((p as Node3D).global_position):
				course.platforms[i - 1].sink(Tuning.RIFT_PAD_WARN)
	if not v.reset:
		return
	var all_up := true
	for i in range(1, course.platforms.size()):
		var pad := course.platforms[i]
		if not pad.raised and not pad.sinking:
			pad.rise()
		if not pad.raised or pad.sinking:
			all_up = false
	if all_up:
		v.reset = false


## The rift shuts. Whoever is inside is set down in front of the wall (`claimed`: the chest was opened,
## so it is the way home; else empty-handed and the chest is lost).
static func _close(h: DungeonEvents, room: Dictionary, claimed: bool) -> void:
	var v: Dictionary = room.rift
	v.closed = true
	var out: Vector3 = h.layout.center_v(room.front)
	for p in players_inside(h, room):
		(p as Node3D).global_position = out + Vector3(0, 0.1, 0)
		p.velocity = Vector3.ZERO
		p.snap_visual()
	var chest: Chest = v.chest
	if is_instance_valid(chest) and not chest.opened:
		chest.set_meta("lost", true)
		chest.opened = true
		chest.enabled = false
		chest.visible = false
	for bar in v.bars:
		bar.queue_free()
	v.bars.clear()
	if v.light:
		v.light.queue_free()
		v.light = null
	for pad in v.course.platforms:
		pad.sink(0.3)
	var plug := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, 1.2)
	cs.shape = box
	plug.add_child(cs)
	var w := to_world(room, -1.6, 0.0)
	plug.position = v.origin + Vector3(w.x, LevelGeometry.WALL_HEIGHT * 0.5, w.y)
	if absf(room.dir.x) > 0.5:
		plug.rotation.y = PI * 0.5
	h.add_child(plug)
	v.plug = plug
	Sfx.play("rift_close", v.origin + Vector3(0, 1.5, 0), 4.0)
	if claimed:
		h.say("The rift spits you out, treasure in hand.")
	else:
		h.say("The rift snaps shut and throws you out empty-handed.")
