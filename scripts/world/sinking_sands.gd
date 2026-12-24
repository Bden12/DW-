class_name SinkingSands
extends RefCounted
## Step 270 (GDD 09 Hidden-room events, HR-3): Sinking sands. A sandfall pours from the split wall
## into a room of quicksand (one FloorHazard.Kind.SAND per cell, the neck stays stone) with a raised
## treasure plinth in the middle and stone stepping slabs; some slabs are cracked and drop after you
## stand on them (a shake and dust first). The sink meter lives in FloorHazard (GDD 14 Quicksand):
## a full one drags you under and spits you out at the entrance Sand-choked (`StatusEffects.add_lasting`).
## Burrowing Siltmaws surface out of the sand (a ripple, a growing mound and a red circle first), and
## Tuning.SAND_VORTEX_AFTER s after the first step in, the sand swirls toward the plinth (a pull, a red
## ring at the lip). State lives on the room dict (`room.sands`); every clock runs on DungeonEvents.advance.

const SAND_COLOR := Color(0.8, 0.7, 0.5)
## Step 534: each dungeon's own quicksand and what burrows in it: the Spire's wet sea sand, the Crucible's
## rust filings, Skyreach's stardust. Gloamfen's is the plain sand above.
const LOOKS := {
	"saltmere": {"sand": Color(0.68, 0.62, 0.48), "foe": "Siltmaw"},
	"gloamfen": {"sand": SAND_COLOR, "foe": "Siltmaw"},
	"aetherworks": {"sand": Color(0.58, 0.38, 0.27), "foe": "Splicerling"},
	"skyreach": {"sand": Color(0.8, 0.76, 0.86), "foe": "Cloudmaw"},
}
const STONE := Color(0.5, 0.48, 0.44)
const CRACKED := Color(0.4, 0.33, 0.29)
const SLAB_SIZE := 1.8
const PLINTH_SIZE := 2.2
const SANDFALL_TIME := 3.0
const LIP_RADIUS := 3.4


static func look(h: DungeonEvents) -> Dictionary:
	return LOOKS.get(h.set_key, LOOKS.gloamfen)


static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var v := {"hazards": [], "slabs": [], "plinth": null, "chest": null, "started": false, "t": 0.0,
		"burrow_t": 0.0, "burrowed": 0, "mounds": [], "sunk": [], "vortex": false, "lip": null,
		"fall": null, "fall_t": 0.0, "paid": false, "floor_y": h.layout.center_v(room.mouth).y}
	room["sands"] = v
	var cells: Array = room.cells.filter(func(c): return c != room.mouth)
	if cells.is_empty():
		cells = [room.mouth]
	# The plinth sits in the cell farthest from the mouth.
	var mouth_at: Vector3 = h.layout.center_v(room.mouth)
	var plinth_cell: Vector2i = cells[0]
	for c in cells:
		if h.layout.center_v(c).distance_to(mouth_at) > h.layout.center_v(plinth_cell).distance_to(mouth_at):
			plinth_cell = c
	for c in cells:
		var hz := FloorHazard.make(FloorHazard.Kind.SAND, h.layout.center_v(c), Vector2(TileLayout.CELL, TileLayout.CELL))
		hz.mode = h.mode
		hz.sand_tint = look(h).sand
		hz.position.y = v.floor_y
		hz.safe_above = v.floor_y + Tuning.SAND_SLAB_H * 0.6
		hz._who = h.who
		hz.set_physics_process(false)   # the event's own clock (advance) ticks it
		hz.sunk.connect(func(p): _sunk(h, room, p))
		h.add_child(hz)
		hz.pull_to = h.layout.center_v(plinth_cell)   # the ridges already lean toward it
		v.hazards.append(hz)
	# The plinth and its chest.
	var pat: Vector3 = h.layout.center_v(plinth_cell)
	v.plinth = _slab(h, pat, PLINTH_SIZE, Tuning.SAND_SLAB_H + 0.15, false, v.floor_y)
	var chest := h.spawn_chest(pat + Vector3(0, Tuning.SAND_SLAB_H + 0.15, 0), "hidden_chest")
	v.chest = chest
	room["plinth_at"] = pat
	chest.used.connect(func(_p): _claimed(h, room, chest))
	# Stepping slabs: one on every other cell, the cracked ones never the first by the neck.
	var slab_cells: Array = cells.filter(func(c): return c != plinth_cell)
	slab_cells.sort_custom(func(a, b): return h.layout.center_v(a).distance_to(mouth_at) < h.layout.center_v(b).distance_to(mouth_at))
	for i in slab_cells.size():
		var at: Vector3 = h.layout.center_v(slab_cells[i]) + Vector3(h.rng.randf_range(-0.8, 0.8), 0, h.rng.randf_range(-0.8, 0.8))
		var cracked := i > 0 and h.rng.randf() < Tuning.SAND_SLAB_CRUMBLE
		var body := _slab(h, at, SLAB_SIZE, Tuning.SAND_SLAB_H, cracked, v.floor_y)
		v.slabs.append({"body": body, "at": at, "cracked": cracked, "t": 0.0, "state": &"up", "gone": 0.0})
	_sandfall(h, room)


static func _slab(h: DungeonEvents, at: Vector3, size: float, height: float, cracked: bool, y0: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, height, size)
	cs.shape = box
	body.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	m.mesh = bm
	m.material_override = EnvMaterials.sand_slab(CRACKED if cracked else STONE, look(h).sand, box.size * 0.5, cracked)
	m.name = "Mesh"
	body.add_child(m)
	body.position = Vector3(at.x, y0 + height * 0.5, at.z)
	h.add_child(body)
	return body


## The sandfall at the opened wall: a pale curtain that thins over SANDFALL_TIME s, with dust.
static func _sandfall(h: DungeonEvents, room: Dictionary) -> void:
	var dir := Vector3(room.dir.x, 0, room.dir.y)
	var fall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(TileLayout.CELL * 0.9, LevelGeometry.WALL_HEIGHT, 0.5)
	fall.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(look(h).sand, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fall.material_override = mat
	fall.position = h.layout.center_v(room.mouth) + dir * TileLayout.CELL * 0.4 + Vector3(0, LevelGeometry.WALL_HEIGHT * 0.5, 0)
	if absf(dir.x) > 0.5:
		fall.rotation.y = PI * 0.5
	h.add_child(fall)
	room.sands.fall = fall
	if h.is_inside_tree():
		var d := GroundFx.dust(2.5)
		fall.add_child(d)
		d.emitting = true
		Sfx.play("sand_pour", fall.position, 2.0)
	h.say("Sand pours from the wall... the whole floor is quicksand. Keep moving, and use the slabs.")


static func _claimed(h: DungeonEvents, room: Dictionary, chest: Chest) -> void:
	var v: Dictionary = room.sands
	if v.paid:
		return
	v.paid = true
	h.event_reward.emit(h.scaled(Tuning.SAND_PLINTH_SHARDS), h.scaled(Tuning.SAND_PLINTH_GOLD),
		chest.global_position + Vector3(0, 0.5, 0) if chest.is_inside_tree() else chest.position)


static func sink_meter(room: Dictionary, p: Node) -> float:
	var top := 0.0
	for hz in room.sands.hazards:
		top = maxf(top, hz.sink_of(p))
	return top


## The meter filled: dragged under and spat out at the entrance, Sand-choked.
static func _sunk(h: DungeonEvents, room: Dictionary, p: PlayerController) -> void:
	var v: Dictionary = room.sands
	for hz in v.hazards:
		hz._sink.erase(p.get_instance_id())
	(p as Node3D).global_position = h.layout.center_v(room.front) + Vector3(0, 0.1, 0)
	p.snap_visual()
	p.statuses.add_lasting(&"sand_choked")
	v.sunk.append(p)
	Sfx.play("sand_drag", h.layout.center_v(room.mouth) + Vector3(0, 0.5, 0), 3.0)
	h.say("Dragged under! You are spat out Sand-choked: -10% attack speed until you leave the dungeon.")


static func players_inside(h: DungeonEvents, room: Dictionary) -> Array:
	return h.players().filter(func(p): return room.cells.has(h.layout.cell_of((p as Node3D).global_position)) \
		and h.layout.cell_of((p as Node3D).global_position) != room.mouth)


static func tick(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.sands
	for hz in v.hazards:
		hz.advance(delta)
	_tick_fall(v, delta)
	_tick_slabs(h, room, delta)
	_tick_mounds(h, room, delta)
	if not v.started:
		if not players_inside(h, room).is_empty():
			v.started = true
		else:
			return
	v.t += delta
	if not v.vortex and v.t >= Tuning.SAND_VORTEX_AFTER:
		_vortex(h, room)
	if v.burrowed < Tuning.SAND_BURROWERS:
		v.burrow_t += delta
		if v.burrow_t >= Tuning.SAND_BURROW_EVERY:
			v.burrow_t = 0.0
			_burrow(h, room)


static func _tick_fall(v: Dictionary, delta: float) -> void:
	if v.fall == null:
		return
	v.fall_t += delta
	var k := clampf(v.fall_t / SANDFALL_TIME, 0.0, 1.0)
	if k >= 1.0:
		(v.fall as Node).queue_free()
		v.fall = null
		return
	var mat := (v.fall as MeshInstance3D).material_override as StandardMaterial3D
	mat.albedo_color.a = 0.7 * (1.0 - k)


## Cracked slabs: stood on, they shake Tuning.SAND_SLAB_SHAKE s, drop into the sand (no collision),
## and rise again after SAND_SLAB_BACK s.
static func _tick_slabs(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.sands
	for s in v.slabs:
		if not s.cracked:
			continue
		var body: StaticBody3D = s.body
		var mesh: Node3D = body.get_node("Mesh")
		match s.state:
			&"up":
				var on := false
				for p in h.players():
					var pp: Vector3 = (p as Node3D).global_position
					if absf(pp.x - s.at.x) < SLAB_SIZE * 0.5 + 0.1 and absf(pp.z - s.at.z) < SLAB_SIZE * 0.5 + 0.1 \
							and pp.y > v.floor_y + Tuning.SAND_SLAB_H * 0.6:
						on = true
				if on:
					s.state = &"shaking"
					s.t = 0.0
					Sfx.play("slab_crack", s.at + Vector3(0, 0.5, 0), 0.0)
					if h.is_inside_tree():
						var d := GroundFx.dust(1.2)
						body.add_child(d)
						d.emitting = true
			&"shaking":
				s.t += delta
				mesh.position = Vector3(sin(s.t * 60.0), 0, cos(s.t * 53.0)) * 0.05
				if s.t >= Tuning.SAND_SLAB_SHAKE:
					s.state = &"down"
					s.gone = 0.0
					mesh.position = Vector3.ZERO
					body.position.y = v.floor_y - Tuning.SAND_SLAB_H * 0.6
					(body.get_child(0) as CollisionShape3D).disabled = true
			&"down":
				s.gone += delta
				if s.gone >= Tuning.SAND_SLAB_BACK:
					s.state = &"up"
					body.position.y = v.floor_y + Tuning.SAND_SLAB_H * 0.5
					(body.get_child(0) as CollisionShape3D).disabled = false


## A Siltmaw's burrow: a ripple and a growing mound under a red circle for SAND_BURROW_WARN s, then
## it surfaces there.
static func _burrow(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.sands
	var inside := players_inside(h, room)
	if inside.is_empty():
		return
	var tgt: Vector3 = (inside[h.rng.randi() % inside.size()] as Node3D).global_position
	var c := h.layout.cell_of(tgt)
	if tgt.y > v.floor_y + Tuning.SAND_SLAB_H * 0.6:   # on a slab: surface in the sand beside it
		tgt += Vector3(h.rng.randf_range(-1, 1), 0, h.rng.randf_range(-1, 1)).normalized() * 2.2
		c = h.layout.cell_of(tgt)
	if not room.cells.has(c) or c == room.mouth:
		tgt = h.layout.center_v(room.cells[h.rng.randi() % room.cells.size()])
	tgt.y = v.floor_y
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(1.3, 1.3),
		GroundFx.DANGER, Color(GroundFx.DANGER, 0.25), 0.14, 0.04)
	ring.position = tgt + Vector3(0, 0.05, 0)
	h.add_child(ring)
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.9
	sm.height = 1.0
	mound.mesh = sm
	mound.material_override = EnvMaterials.flat(look(h).sand)
	mound.position = tgt
	mound.scale = Vector3(0.1, 0.1, 0.1)
	h.add_child(mound)
	v.mounds.append({"at": tgt, "t": 0.0, "ring": ring, "mound": mound})
	v.burrowed += 1
	Sfx.play("sand_ripple", tgt + Vector3(0, 0.3, 0), 0.0)


static func _tick_mounds(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.sands
	for m in v.mounds.duplicate():
		m.t += delta
		var k := clampf(m.t / Tuning.SAND_BURROW_WARN, 0.0, 1.0)
		GroundFx.set_param(m.ring, &"progress", k)
		m.mound.scale = Vector3(1.0, 1.0, 1.0) * lerpf(0.1, 1.0, k)
		if k >= 1.0:
			v.mounds.erase(m)
			m.ring.queue_free()
			m.mound.queue_free()
			h.spawn_enemy(look(h).foe, Enums.Variant.NORMAL, m.at)


## The sand swirls toward the plinth: every cell's pull on, a red ring at the lip.
static func _vortex(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.sands
	v.vortex = true
	for hz in v.hazards:
		hz.pull = Tuning.SAND_PULL
		hz.pull_to = room.plinth_at
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL, Vector2(LIP_RADIUS, LIP_RADIUS),
		GroundFx.DANGER, Color(GroundFx.DANGER, 0.12), 0.1, 0.03)
	ring.position = room.plinth_at + Vector3(0, 0.06, 0)
	h.add_child(ring)
	v.lip = ring
	Sfx.play("sand_pour", room.plinth_at, 4.0, 0.7)
	h.say("The sand starts to swirl toward the plinth!")
