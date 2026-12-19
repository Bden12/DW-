class_name MimicHoard
extends RefCounted
## Step 267 (GDD 09 Hidden-room events, HR-2): the Mimic hoard. A sealed room holding
## Tuning.HOARD_CHESTS chests, Tuning.HOARD_MIMICS of them mimics of the dungeon's mimic_kind
## (DungeonEvents.mimic_kind). A mimic is a SpawnStyle.lurk "unfold" with its "chest" disguise, the
## same unfold as the urn mimic; its own clock is stopped (set_process(false)) and stepped here, so
## it neither breathes nor wakes by walking past: it wakes when you open it, or when a blow reaches
## it first. Each mimic shows exactly ONE subtle tell (TELLS, rolled per mimic):
##   breath  its lid slowly rises and falls, with a faint mimic_breath now and then;
##   drool   a strand of drool hangs from the seam and drips;
##   dull    its lock never glints (every real chest's lock, and every other mimic's, glints).
## Opened, it unfolds over a red closing circle (held until it can act: the unfold tell plus its
## punish window), then fights. Struck before it's opened it wakes at once, reeling longer
## (SpawnStyle.STRUCK_PUNISH); killed before it is awake (still emerging) it pays HOARD_ASLEEP_MULT
## times a mimic's reward. Real chests come from DungeonEvents.spawn_chest. Done when every chest is
## opened or killed. Every clock runs on DungeonEvents.advance; the state lives on `room.hoard`.

const TELLS: Array[StringName] = [&"breath", &"drool", &"dull"]
const DROOL_COLOR := Color(0.78, 0.8, 0.62, 0.85)
## The glint sits over the crystal lock, at the lid's front top edge (Chest.build_look: front is -Z,
## lid hinge at +Z), so the high game camera sees it from any side; the drool hangs from the seam at
## the chest's side and pools on the floor beside it (the pool reads from most sides).
const LOCK_AT := Vector3(0, 0.95, -0.34)
const SEAM_AT := Vector3(0.64, 0.66, -0.12)


## The wall fell: chests on a grid over the room's cells (never the neck), some of them mimics.
static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var v := {"spots": [], "chests": [], "mimics": [], "glints": [], "t": 0.0, "done": false}
	room["hoard"] = v
	var spots := _spots(h, room)
	var n := mini(h.rng.randi_range(int(Tuning.HOARD_CHESTS[0]), int(Tuning.HOARD_CHESTS[1])), spots.size())
	var m := mini(h.rng.randi_range(int(Tuning.HOARD_MIMICS[0]), int(Tuning.HOARD_MIMICS[1])), n)
	var order: Array = range(n)
	for i in range(n - 1, 0, -1):   # Fisher-Yates on the events' own rng (seeded runs repeat)
		var j := h.rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var mimic_idx: Array = order.slice(0, m)
	for i in n:
		var at: Vector3 = spots[i]
		v.spots.append(at)
		if mimic_idx.has(i):
			_mimic(h, room, at)
		else:
			var c := h.spawn_chest(at)
			v.chests.append(c)
			v.glints.append(_glint(c, h.rng.randf() * Tuning.HOARD_GLINT_EVERY))
			c.used.connect(func(_p): _chest_opened(h, room, c))


## Candidate spots: a 2x2 grid in each cell but the neck, nearest the room's middle first.
static func _spots(h: DungeonEvents, room: Dictionary) -> Array:
	var out := []
	var q := TileLayout.CELL * 0.25
	for c in room.cells:
		if c == room.mouth and room.cells.size() > 1:
			continue
		var mid: Vector3 = h.layout.center_v(c)
		for o in [Vector3(-q, 0, -q), Vector3(q, 0, -q), Vector3(-q, 0, q), Vector3(q, 0, q)]:
			out.append(mid + o)
	out.sort_custom(func(a, b): return a.distance_to(room.at) < b.distance_to(room.at))
	return out


## A mimic: the lurking unfold (its clock stopped), the lid you open it by, and its one tell.
static func _mimic(h: DungeonEvents, room: Dictionary, at: Vector3) -> void:
	var v: Dictionary = room.hoard
	var maker := func(p: Vector3) -> Enemy: return h.spawn_enemy(h.mimic_kind, Enums.Variant.NORMAL, p)
	var s := SpawnStyle.lurk(h, "unfold", at, maker, 1, &"", "chest")
	s.position = at   # (the dungeon may not be in the tree yet)
	s.set_process(false)   # stepped by tick(): no breathing, no waking as you walk past
	s.add_to_group("breakables")   # a melee blow wakes it (SpawnStyle.strike: reeling longer)
	var rec := {"s": s, "at": at, "tell": TELLS[h.rng.randi() % TELLS.size()], "state": &"asleep",
		"struck": false, "enemy": null, "ring": null, "ring_t": 0.0, "ring_len": 0.0, "awake": false,
		"asleep_kill": false, "breath_t": h.rng.randf() * TAU, "sound_t": h.rng.randf() * SpawnStyle.BREATH_EVERY, "drip": null}
	var lid := MimicLid.new()
	lid.position = at
	lid.on_open = func(_p): open_mimic(h, room, rec)
	lid.on_strike = func(): s.strike()   # tick() turns "no longer waiting" into a struck wake
	h.add_child(lid)
	rec["lid"] = lid
	if rec.tell == &"drool":
		rec.drip = _drool(s)
	if rec.tell != &"dull":
		v.glints.append(_glint(s, h.rng.randf() * Tuning.HOARD_GLINT_EVERY))
	v.mimics.append(rec)


## Opened (the lid's prompt): it wakes, and the red circle under it holds until it can act.
static func open_mimic(h: DungeonEvents, room: Dictionary, rec: Dictionary) -> void:
	if rec.state != &"asleep":
		return
	rec.s._wake()
	_woke(h, room, rec, false)


## It stopped pretending (opened, or a blow reached it): its clock runs here from now on.
static func _woke(h: DungeonEvents, _room: Dictionary, rec: Dictionary, struck: bool) -> void:
	rec.state = &"waking"
	rec.struck = struck
	var lid: MimicLid = rec.lid
	lid.drop_body()
	if rec.drip:
		rec.drip.visible = false
	var s: SpawnStyle = rec.s
	rec.ring_len = s.tell_time() + (SpawnStyle.STRUCK_PUNISH if struck else float(SpawnStyle.PUNISH.unfold))
	var r: float = Tuning.HOARD_WAKE_RADIUS
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(r, r),
		GroundFx.DANGER, Color(GroundFx.DANGER, 0.25), 0.14, 0.04)
	ring.position = rec.at + Vector3(0, 0.05, 0)
	h.add_child(ring)
	rec.ring = ring
	rec.ring_t = 0.0
	s.emerged.connect(func(e): _emerged(h, _room, rec, e), CONNECT_ONE_SHOT)
	h.say("It moves!" if struck else "The chest snaps open... it's a mimic!")


static func _emerged(h: DungeonEvents, room: Dictionary, rec: Dictionary, e: Enemy) -> void:
	rec.enemy = e
	rec.state = &"out"
	if e != null and is_instance_valid(e):
		e.died.connect(func(_who): _mimic_died(h, room, rec), CONNECT_ONE_SHOT)


## A mimic fell: a mimic's reward, HOARD_ASLEEP_MULT times over if it never woke (struck awake and
## killed while still emerging, before it could act).
static func _mimic_died(h: DungeonEvents, room: Dictionary, rec: Dictionary) -> void:
	if rec.state == &"dead":
		return
	var asleep: bool = not rec.awake
	rec.state = &"dead"
	rec.asleep_kill = asleep
	_clear_ring(rec)
	var mult: float = Tuning.HOARD_ASLEEP_MULT if asleep else 1.0
	h.event_reward.emit(h.scaled(roundi(Tuning.HOARD_MIMIC_SHARDS * mult)),
		h.scaled(roundi(Tuning.HOARD_MIMIC_GOLD * mult)), rec.at + Vector3(0, 0.5, 0))
	if asleep:
		h.say("Caught it napping: a double haul!")
	_check_done(h, room)


static func _chest_opened(h: DungeonEvents, room: Dictionary, c: Chest) -> void:
	h.event_reward.emit(h.scaled(Tuning.HOARD_CHEST_SHARDS), h.scaled(Tuning.HOARD_CHEST_GOLD),
		c.global_position + Vector3(0, 0.5, 0) if c.is_inside_tree() else c.position)
	_check_done(h, room)


static func _check_done(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.hoard
	if v.done:
		return
	if v.chests.any(func(c): return is_instance_valid(c) and not c.opened):
		return
	if v.mimics.any(func(r): return r.state != &"dead"):
		return
	v.done = true
	room.done = true
	h.say("The hoard is spent.")


## Chests left shut plus mimics still standing.
static func unresolved(room: Dictionary) -> int:
	var v: Dictionary = room.hoard
	return v.chests.filter(func(c): return is_instance_valid(c) and not c.opened).size() \
		+ v.mimics.filter(func(r): return r.state != &"dead").size()


static func tick(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.hoard
	v.t += delta
	for g in v.glints:
		_tick_glint(g, delta)
	for rec in v.mimics:
		match rec.state:
			&"asleep":
				var s: SpawnStyle = rec.s
				if not s.is_waiting():   # a blow reached it (SpawnStyle.strike woke it)
					_woke(h, room, rec, true)
				else:
					_tick_tell(h, rec, delta)
			&"waking", &"out":
				_step(h, room, rec, delta)


## A woken mimic: its SpawnStyle on this clock, the red circle closing until it can act.
static func _step(h: DungeonEvents, room: Dictionary, rec: Dictionary, delta: float) -> void:
	var s: SpawnStyle = rec.s
	if is_instance_valid(s) and s.is_inside_tree() and not s.is_queued_for_deletion():
		s._process(delta)
	if rec.ring != null:
		rec.ring_t += delta
		GroundFx.set_param(rec.ring, &"progress", clampf(rec.ring_t / rec.ring_len, 0.0, 1.0))
		if rec.ring_t >= rec.ring_len:
			_clear_ring(rec)
	if rec.state == &"waking" and (not is_instance_valid(s) or (not s.is_waiting() and s.owed() == 0)):
		# It came out but no body did (a test host's maker returns none): nothing left to fight.
		_mimic_died(h, room, rec)
		return
	if rec.state != &"out":
		return
	var e = rec.enemy
	if e == null or not is_instance_valid(e):
		# No body came out (a test host's maker, or it was freed): nothing left to fight.
		_mimic_died(h, room, rec)
		return
	if not rec.awake and not e.is_dead() and not e.is_emerging():
		rec.awake = true


static func _clear_ring(rec: Dictionary) -> void:
	if rec.ring != null and is_instance_valid(rec.ring):
		rec.ring.queue_free()
	rec.ring = null


## The one tell while it waits.
static func _tick_tell(h: DungeonEvents, rec: Dictionary, delta: float) -> void:
	var s: SpawnStyle = rec.s
	rec.breath_t += delta
	match rec.tell:
		&"breath":
			# The lid lifts a crack and settles, slow as sleep (the plain chest mimic's breath).
			var k := maxf(sin(rec.breath_t * 1.4), 0.0)
			if s._lid:
				s._lid.rotation.x = -0.07 * k
			rec.sound_t -= delta
			if rec.sound_t <= 0.0:
				rec.sound_t = SpawnStyle.BREATH_EVERY
				var p := h.nearest_player(rec.at)
				if p and (p as Node3D).global_position.distance_to(rec.at) < SpawnStyle.BREATH_NEAR:
					Sfx.play("mimic_breath", rec.at, -14.0)
		&"drool":
			# A strand stretches from the seam, a drop falls, the strand starts again.
			var u := fmod(rec.breath_t / Tuning.HOARD_DROOL_EVERY, 1.0)
			var d: Node3D = rec.drip
			var strand: MeshInstance3D = d.get_child(0)
			var drop: MeshInstance3D = d.get_child(1)
			var stretch := clampf(u / 0.7, 0.0, 1.0)
			strand.scale = Vector3(1, maxf(stretch, 0.05), 1)
			strand.position.y = -0.11 * stretch
			var fall := clampf((u - 0.7) / 0.3, 0.0, 1.0)
			drop.position.y = -0.22 * stretch - fall * (SEAM_AT.y - 0.22)
			drop.visible = u > 0.15 and u < 0.98


## A strand of drool hanging from the lid's seam, and its drop.
static func _drool(s: SpawnStyle) -> Node3D:
	var root := Node3D.new()
	root.position = SEAM_AT
	s.add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = DROOL_COLOR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	mat.metallic_specular = 0.9
	var strand := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.012
	cm.height = 0.22
	strand.mesh = cm
	strand.material_override = mat
	strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(strand)
	var drop := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.08
	drop.mesh = sm
	drop.material_override = mat
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(drop)
	var pool := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2
	cyl.bottom_radius = 0.2
	cyl.height = 0.01
	pool.mesh = cyl
	pool.material_override = mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(0.14, 0.015 - SEAM_AT.y, 0)
	pool.scale = Vector3(0.8, 1.0, 1.1)
	root.add_child(pool)
	return root


## The lock's glint: a small star-gold sparkle that flashes now and then. Returns its record.
static func _glint(parent: Node3D, phase: float) -> Dictionary:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.32)
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = GroundFx.soft_texture()
	mat.albedo_color = Color(Chest.STAR_GOLD.lightened(0.45), 0.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = LOCK_AT
	m.name = "LockGlint"
	parent.add_child(m)
	return {"node": m, "mat": mat, "t": phase, "host": parent}


static func _tick_glint(g: Dictionary, delta: float) -> void:
	if not is_instance_valid(g.node):
		return
	var host: Node3D = g.host
	if (host is Chest and (host as Chest).opened) or (host is SpawnStyle and not (host as SpawnStyle).is_waiting()):
		g.node.visible = false
		return
	g.t += delta
	var u := fmod(g.t, Tuning.HOARD_GLINT_EVERY)
	# A quick flash (0.35 s), then a faint steady sheen until the next one.
	var k := 0.0
	if u < 0.35:
		k = sin(u / 0.35 * PI)
	var mat: StandardMaterial3D = g.mat
	mat.albedo_color.a = 0.18 + 0.82 * k
	g.node.scale = Vector3.ONE * (0.6 + 0.8 * k)
