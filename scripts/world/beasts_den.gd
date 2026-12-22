class_name BeastsDen
extends RefCounted
## Step 272 (GDD 09 Hidden-room events, HR-5): the Beast's den. A sealed room holding one named Elite of a
## regular kind (the set's own: Gloamfen's Gloomtoad) with a breakable sac (BeastPart) and its one telegraphed
## special (the kind's own, GDD 18 in miniature, no adds). The arena fights too, from the dungeon's own hazard
## set: spore vents (a red circle closes Tuning.DEN_VENT_WARN s, then a burst) and a rot pool rising from the
## back wall in warned steps. Both hurt the Elite as well; the cycle speeds up at half health and the Elite's
## special sets every vent off at once (until the sac is broken). Leaving resets its health (the kind's own
## leash). Kill: one tier up on the gear (the super-elite table), a trophy if the sac burst. Every clock runs on
## DungeonEvents.advance; the state lives on the room dict (`room.den`).

const ELITES := {"gloamfen": "Gloomtoad", "aetherworks": "Rustcarapace"}
const TITLES := {"gloamfen": "Den-mother", "aetherworks": "Den-boss"}
const VENT_COLOR := Color(0.5, 0.78, 0.25)
const POOL_COLOR := Color(0.32, 0.4, 0.14)


## The wall fell: the Elite, its sac, the vents and the pool's first ring.
static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var d := {"elite": null, "part": null, "vents": [], "t": 0.0, "pool_r": 0.0, "pool_t": 0.0, "pool_warn": null,
		"pool_at": room.at, "tick": 0.0, "was_special": false, "fast": false, "bursts": 0, "done": false,
		"pool_mesh": null}
	room["den"] = d
	var cells: Array = room.cells.filter(func(c): return c != room.mouth)
	if cells.is_empty():
		cells = [room.mouth]
	# The pool rises from the cell farthest from the mouth; the vents sit over the others.
	cells.sort_custom(func(a, b): return h.layout.center_v(a).distance_to(h.layout.center_v(room.mouth)) \
		> h.layout.center_v(b).distance_to(h.layout.center_v(room.mouth)))
	d.pool_at = h.layout.center_v(cells[0])
	d.pool_at.y = room.at.y
	d.pool_r = Tuning.DEN_POOL_START
	for i in Tuning.DEN_VENTS:
		var c: Vector2i = cells[(i + 1) % cells.size()]
		var at: Vector3 = h.layout.center_v(c) + Vector3(h.rng.randf_range(-1.2, 1.2), 0, h.rng.randf_range(-1.2, 1.2))
		at.y = room.at.y
		d.vents.append({"at": at, "t": float(i) * Tuning.DEN_VENT_REST / Tuning.DEN_VENTS, "warn": null, "mesh": _vent_mesh(h, at)})
	var kind: String = ELITES.get(h.set_key, "Gloomtoad")
	var e := h.spawn_enemy(kind, Enums.Variant.ELITE, room.at)
	if e != null:
		e.title = TITLES.get(h.set_key, "Den-mother")
		d.elite = e
		d.part = BeastPart.attach(e)
		e.set_meta(&"den", true)
	_pool_visual(h, room)
	h.say("Something huge stirs in the den!")
	Sfx.play("vault_rumble", room.at + Vector3(0, 1.5, 0), 0.0, 1.3)


static func _vent_mesh(h: DungeonEvents, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.6
	cm.height = 0.25
	m.mesh = cm
	m.material_override = EnvMaterials.flat(VENT_COLOR.darkened(0.3))
	m.position = at + Vector3(0, 0.12, 0)
	h.add_child(m)
	return m


static func _pool_visual(h: DungeonEvents, room: Dictionary) -> void:
	var d: Dictionary = room.den
	if d.pool_mesh != null:
		d.pool_mesh.queue_free()
	var r: float = d.pool_r
	var m := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(r, r), POOL_COLOR,
		Color(POOL_COLOR, 0.7), 0.1, 0.03)
	m.position = d.pool_at + Vector3(0, 0.03, 0)
	h.add_child(m)
	d.pool_mesh = m


static func elite_of(room: Dictionary) -> Enemy:
	var e: Variant = room.den.elite if room.has("den") else null
	return e if e is Enemy and is_instance_valid(e) else null


## Whether the den's Elite is down (the room's event is over).
static func is_over(room: Dictionary) -> bool:
	return room.has("den") and room.den.done


static func tick(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	if not room.has("den"):
		return
	var d: Dictionary = room.den
	var e := elite_of(room)
	if e == null or e.is_dead():
		_finish(h, room)
		return
	d.t += delta
	var half := e.hp <= e.max_hp * 0.5
	if half and not d.fast:
		d.fast = true
		h.say("The den-mother howls: the vents run faster!")
	var speed: float = Tuning.DEN_FAST if d.fast else 1.0
	# The special sets every vent off (a rising edge on the Elite's state), unless the sac is gone.
	var special: bool = e._state == Enemy.State.SPECIAL
	if special and not d.was_special and not d.part.broken:
		for v in d.vents:
			if v.warn == null:
				v.t = Tuning.DEN_VENT_REST
	d.was_special = special
	for v in d.vents:
		_vent(h, room, v, delta * speed)
	_pool(h, room, delta * speed)


static func _vent(h: DungeonEvents, room: Dictionary, v: Dictionary, delta: float) -> void:
	v.t += delta
	if v.warn == null:
		if v.t >= Tuning.DEN_VENT_REST:
			var r: float = Tuning.DEN_VENT_RADIUS
			var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(r, r),
				GroundFx.DANGER, Color(GroundFx.DANGER, 0.25), 0.14, 0.04)
			ring.position = v.at + Vector3(0, 0.04, 0)
			h.add_child(ring)
			v.warn = ring
			v.t = 0.0
			Sfx.play("vault_rock_warn", v.at + Vector3(0, 0.5, 0), -6.0, 1.4)
		return
	GroundFx.set_param(v.warn, &"progress", clampf(v.t / Tuning.DEN_VENT_WARN, 0.0, 1.0))
	if v.t >= Tuning.DEN_VENT_WARN:
		v.warn.queue_free()
		v.warn = null
		v.t = 0.0
		_burst(h, room, v.at, Tuning.DEN_VENT_RADIUS, Tuning.DEN_VENT_SHARE)


## A burst: hurts the players in it and the Elite alike.
static func _burst(h: DungeonEvents, room: Dictionary, at: Vector3, radius: float, share: float) -> void:
	var d: Dictionary = room.den
	d.bursts += 1
	Sfx.play("vault_rock_fall", at + Vector3(0, 0.5, 0), -2.0, 1.5)
	for p in h.players_near(at, radius):
		var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), Enums.Element.GROUND)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	var e := elite_of(room)
	if e != null and Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() <= radius:
		_hurt_elite(e, Tuning.DEN_ELITE_SHARE)
	if h.is_inside_tree():
		var fx := GroundFx.dust(radius)
		fx.position = at
		h.add_child(fx)
		fx.emitting = true


static func _hurt_elite(e: Enemy, share: float) -> void:
	e.receive({"damage": maxf(1.0, e.max_hp * share), "crit": false, "blocked": false, "dot": false, "hazard": true})


## The rot pool: a ring warns the next step, the pool grows into it; standing in it hurts each second.
static func _pool(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var d: Dictionary = room.den
	d.pool_t += delta
	var next_r: float = minf(d.pool_r + Tuning.DEN_POOL_GROW, Tuning.DEN_POOL_MAX)
	if d.pool_warn == null:
		if d.pool_t >= Tuning.DEN_POOL_STEP and next_r > d.pool_r:
			var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(next_r, next_r),
				GroundFx.DANGER, Color(GroundFx.DANGER, 0.12), 0.1, 0.05)
			ring.position = d.pool_at + Vector3(0, 0.05, 0)
			h.add_child(ring)
			d.pool_warn = ring
			d.pool_t = 0.0
	else:
		GroundFx.set_param(d.pool_warn, &"progress", clampf(d.pool_t / Tuning.DEN_VENT_WARN, 0.0, 1.0))
		if d.pool_t >= Tuning.DEN_VENT_WARN:
			d.pool_warn.queue_free()
			d.pool_warn = null
			d.pool_r = next_r
			d.pool_t = 0.0
			_pool_visual(h, room)
	d.tick += delta
	if d.tick >= 1.0:
		d.tick = 0.0
		for p in h.players_near(d.pool_at, d.pool_r):
			var dmg := FloorHazard.damage_for(p, Tuning.DEN_POOL_DPS * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), Enums.Element.GROUND)
			p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": true, "telegraphed": true, "hazard": true})
		var e := elite_of(room)
		if e != null and Vector2(e.global_position.x - d.pool_at.x, e.global_position.z - d.pool_at.z).length() <= d.pool_r:
			_hurt_elite(e, Tuning.DEN_POOL_DPS)


## The Elite is down: the hazards stop and their marks go.
static func _finish(h: DungeonEvents, room: Dictionary) -> void:
	var d: Dictionary = room.den
	if d.done:
		return
	d.done = true
	for v in d.vents:
		if v.warn != null:
			v.warn.queue_free()
			v.warn = null
		v.mesh.visible = false
	if d.pool_warn != null:
		d.pool_warn.queue_free()
		d.pool_warn = null
	h.say("The den falls quiet.")
