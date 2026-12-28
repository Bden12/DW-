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

## Step 534: every dungeon's den fights with its own hazards. `vent`: what bursts up from (or comes down on) the
## red circles; `rise`: the second hazard, a rising pool or the Crucible's sweeping arc beam.
const STYLES := {
	"gloamfen": {"elite": "Gloomtoad", "title": "Den-mother", "vent": &"spore", "vent_color": Color(0.5, 0.78, 0.25),
		"rise": &"pool", "pool_color": Color(0.32, 0.4, 0.14), "element": Enums.Element.GROUND,
		"fast": "The den-mother howls: the vents run faster!"},
	"saltmere": {"elite": "Rustcarapace", "title": "Tide-mother", "vent": &"geyser", "vent_color": Color(0.55, 0.8, 0.86),
		"rise": &"pool", "pool_color": Color(0.1, 0.34, 0.4), "element": Enums.Element.WATER,
		"fast": "The tide-mother bellows: the geysers run faster!"},
	"aetherworks": {"elite": "Voltoad", "title": "Coil-mother", "vent": &"coil", "vent_color": Color(0.95, 0.8, 0.3),
		"rise": &"beam", "pool_color": Color(0.2, 0.2, 0.22), "element": Enums.Element.THUNDER,
		"fast": "The coil-mother crackles: the coils run faster!"},
	"skyreach": {"elite": "Comet Toad", "title": "Star-mother", "vent": &"star", "vent_color": Color(1.0, 0.86, 0.5),
		"rise": &"pool", "pool_color": Color(0.42, 0.26, 0.5), "element": Enums.Element.THUNDER,
		"fast": "The star-mother calls: the stars fall faster!"},
}


const BURST_SOUND := {&"geyser": "geyser_burst", &"coil": "shock_zap", &"star": "star_crash"}


static func style(h: DungeonEvents) -> Dictionary:
	return STYLES.get(h.set_key, STYLES.gloamfen)


## The wall fell: the Elite, its sac, the vents and the pool's first ring.
static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var d := {"elite": null, "part": null, "vents": [], "t": 0.0, "pool_r": 0.0, "pool_t": 0.0, "pool_warn": null,
		"pool_at": room.at, "tick": 0.0, "was_special": false, "fast": false, "bursts": 0, "done": false,
		"pool_mesh": null, "beam": null}
	room["den"] = d
	var cells: Array = room.cells.filter(func(c): return c != room.mouth)
	if cells.is_empty():
		cells = [room.mouth]
	# The pool rises from the cell farthest from the mouth; the vents sit over the others.
	cells.sort_custom(func(a, b): return h.layout.center_v(a).distance_to(h.layout.center_v(room.mouth)) \
		> h.layout.center_v(b).distance_to(h.layout.center_v(room.mouth)))
	d.pool_at = h.layout.center_v(cells[0])
	d.pool_at.y = room.at.y
	var st := style(h)
	d.pool_r = Tuning.DEN_POOL_START if st.rise == &"pool" else 0.0
	for i in Tuning.DEN_VENTS:
		var c: Vector2i = cells[(i + 1) % cells.size()]
		var at: Vector3 = h.layout.center_v(c) + Vector3(h.rng.randf_range(-1.2, 1.2), 0, h.rng.randf_range(-1.2, 1.2))
		at.y = room.at.y
		d.vents.append({"at": at, "t": float(i) * Tuning.DEN_VENT_REST / Tuning.DEN_VENTS, "warn": null, "mesh": _vent_mesh(h, at)})
	var e := h.spawn_enemy(st.elite, Enums.Variant.ELITE, room.at)
	if e != null:
		e.title = st.title
		d.elite = e
		d.part = BeastPart.attach(e)
		e.set_meta(&"den", true)
	if st.rise == &"beam":
		_pylon(h, room)
	else:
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
	m.material_override = EnvMaterials.flat((style(h).vent_color as Color).darkened(0.3))
	m.visible = style(h).vent != &"star"   # the stars come from above
	m.position = at + Vector3(0, 0.12, 0)
	h.add_child(m)
	return m


static func _pool_visual(h: DungeonEvents, room: Dictionary) -> void:
	var d: Dictionary = room.den
	if d.pool_mesh != null:
		d.pool_mesh.queue_free()
	var r: float = d.pool_r
	var m := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(r, r), style(h).pool_color,
		Color(style(h).pool_color, 0.7), 0.1, 0.03)
	m.position = d.pool_at + Vector3(0, 0.03, 0)
	h.add_child(m)
	d.pool_mesh = m


static func elite_of(room: Dictionary) -> Enemy:
	var e: Variant = room.den.elite if room.has("den") else null
	return e if is_instance_valid(e) and e is Enemy else null   # in this order: `is` on a freed one is an error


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
		h.say(style(h).fast)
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
	if style(h).rise == &"beam":
		_beam(h, room, delta * speed)
	else:
		_pool(h, room, delta * speed)


static func _vent(h: DungeonEvents, room: Dictionary, v: Dictionary, delta: float) -> void:
	v.t += delta
	if v.warn == null:
		if v.t >= Tuning.DEN_VENT_REST:
			var r: float = Tuning.DEN_VENT_RADIUS
			if style(h).vent == &"star":
				_star(h, room, v)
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


## Skyreach: the next star comes down where someone in the room stands (else anywhere in it), its light falling
## as the circle closes.
static func _star(h: DungeonEvents, room: Dictionary, v: Dictionary) -> void:
	var inside: Array = h.players().filter(func(p):
		var c := h.layout.cell_of((p as Node3D).global_position)
		return room.cells.has(c) and c != room.mouth)
	var body: Array = room.cells.filter(func(c): return c != room.mouth)
	var at: Vector3 = h.layout.center_v(body[h.rng.randi() % body.size()])
	if not inside.is_empty() and h.rng.randf() < 0.6:
		at = (inside[h.rng.randi() % inside.size()] as Node3D).global_position
	v.at = Vector3(at.x, room.at.y, at.z)
	if h.is_inside_tree():
		var rock := Node3D.new()
		EventStage.deep(rock, &"quartz_chips", Vector3.ZERO, 0.7)
		EventStage.fall(h, rock, v.at, Tuning.DEN_VENT_WARN, style(h).vent_color)


## A burst: hurts the players in it and the Elite alike.
static func _burst(h: DungeonEvents, room: Dictionary, at: Vector3, radius: float, share: float) -> void:
	var d: Dictionary = room.den
	var st := style(h)
	d.bursts += 1
	Sfx.play(BURST_SOUND.get(st.vent, "vault_rock_fall"), at + Vector3(0, 0.5, 0), -2.0, 1.5 if st.vent == &"spore" else 1.0)
	for p in h.players_near(at, radius):
		var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), st.element)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		if st.vent == &"geyser":   # like the Spire's own: it throws you
			var away: Vector3 = (p.global_position - at) * Vector3(1, 0, 1)
			p.shove((away.normalized() if away.length() > 0.1 else Vector3.BACK) * FloorHazard.GEYSER_THROW)
	var e := elite_of(room)
	if e != null and Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() <= radius:
		_hurt_elite(e, Tuning.DEN_ELITE_SHARE)
	if h.is_inside_tree():
		var fx := GroundFx.dust(radius)
		fx.position = at
		h.add_child(fx)
		fx.finished.connect(fx.queue_free)
		fx.emitting = true
		var tall: float = {&"geyser": 4.2, &"coil": 3.4, &"star": 2.6}.get(st.vent, 0.0)
		if tall > 0.0:
			RewardFx.column(h, at, st.vent_color, tall, radius * 0.45, 0.6)
			RewardFx.burst(h, at + Vector3(0, 0.4, 0), st.vent_color, 18, 5.0, 0.6)
			WaveRing.pulse(h, at + Vector3(0, 0.05, 0), radius * 0.3, radius, 0.35, st.vent_color, 0.2)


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
	if style(h).vent == &"geyser":   # wading in the tide
		for p in h.players_near(d.pool_at, d.pool_r):
			p.apply_terrain(Tuning.DEN_TIDE_SLOW)
	d.tick += delta
	if d.tick >= 1.0:
		d.tick = 0.0
		for p in h.players_near(d.pool_at, d.pool_r):
			var dmg := FloorHazard.damage_for(p, Tuning.DEN_POOL_DPS * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), style(h).element)
			p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": true, "telegraphed": true, "hazard": true})
		var e := elite_of(room)
		if e != null and Vector2(e.global_position.x - d.pool_at.x, e.global_position.z - d.pool_at.z).length() <= d.pool_r:
			_hurt_elite(e, Tuning.DEN_POOL_DPS)


## The Crucible's den: a coil pylon in the far corner whose arc beam turns across the room.
static func _pylon(h: DungeonEvents, room: Dictionary) -> void:
	var d: Dictionary = room.den
	var post := Node3D.new()
	post.position = d.pool_at
	h.add_child(post)
	EventStage.lab(post, &"post", Vector3.ZERO, 1.0)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	lamp.mesh = sm
	lamp.material_override = EnvMaterials.flat(Color(0.5, 0.42, 0.2))
	lamp.position = Vector3(0, 1.5, 0)
	post.add_child(lamp)
	var to: Vector3 = room.at - d.pool_at
	d.beam = {"post": post, "lamp": lamp, "state": &"rest", "t": 0.0, "mid": atan2(to.x, to.z), "way": 1.0, "line": null,
		"arc": null, "hit": [], "sweeps": 0}


static func _beam_dir(b: Dictionary, k: float) -> Vector3:
	var a: float = b.mid + deg_to_rad(Tuning.DEN_BEAM_TURN) * (k - 0.5) * b.way
	return Vector3(sin(a), 0, cos(a))


static func _beam_off(b: Dictionary) -> void:
	for key in ["line", "arc"]:
		if b[key] != null:
			b[key].queue_free()
			b[key] = null


## Rest, a red line where it starts, then the turn: whoever it reaches is hurt once, unless they jump it.
static func _beam(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var b: Dictionary = room.den.beam
	var post: Node3D = b.post
	b.t += delta
	match b.state:
		&"rest":
			if b.t < Tuning.DEN_BEAM_REST:
				return
			b.state = &"warn"
			b.t = 0.0
			b.line = GroundFx.decal(GroundFx.Shape.LINE, GroundFx.Mode.FILL, Vector2(Tuning.DEN_BEAM_WIDTH, Tuning.DEN_BEAM_LENGTH),
				GroundFx.DANGER, Color(GroundFx.DANGER, 0.35), 0.1, 0.05)
			b.line.rotation.y = atan2(-_beam_dir(b, 0.0).x, -_beam_dir(b, 0.0).z)
			post.add_child(b.line)
			(b.lamp as MeshInstance3D).material_override = EnvMaterials.flat(GroundFx.DANGER, GroundFx.DANGER, 2.0)
			Sfx.play("laser_charge", post.position + Vector3(0, 1.5, 0), -4.0)
		&"warn":
			GroundFx.set_param(b.line, &"progress", clampf(b.t / Tuning.DEN_VENT_WARN, 0.0, 1.0))
			if b.t < Tuning.DEN_VENT_WARN:
				return
			b.state = &"sweep"
			b.t = 0.0
			b.hit = []
			var arc := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.16, 0.16, Tuning.DEN_BEAM_LENGTH)
			arc.mesh = bm
			arc.material_override = EnvMaterials.flat(Color(1.0, 0.35, 0.25), GroundFx.DANGER, 3.0)
			arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			post.add_child(arc)
			b.arc = arc
			_aim(b, 0.0)
			Sfx.play("shock_zap", post.position + Vector3(0, 1.0, 0), -2.0, 0.8)
		&"sweep":
			var k := clampf(b.t / Tuning.DEN_BEAM_SWEEP, 0.0, 1.0)
			_aim(b, k)
			_beam_hits(h, room, _beam_dir(b, k))
			if k >= 1.0:
				_beam_off(b)
				b.state = &"rest"
				b.t = 0.0
				b.way = -b.way
				b.sweeps += 1
				(b.lamp as MeshInstance3D).material_override = EnvMaterials.flat(Color(0.5, 0.42, 0.2))


static func _aim(b: Dictionary, k: float) -> void:
	var dir := _beam_dir(b, k)
	b.line.rotation.y = atan2(-dir.x, -dir.z)
	b.arc.rotation.y = b.line.rotation.y
	b.arc.position = dir * Tuning.DEN_BEAM_LENGTH * 0.5 + Vector3(0, 0.4, 0)


static func _beam_touches(room: Dictionary, at: Vector3, dir: Vector3, pad: float) -> bool:
	var to: Vector3 = (at - room.den.pool_at) * Vector3(1, 0, 1)
	var along := to.dot(dir)
	return along > 0.0 and along < Tuning.DEN_BEAM_LENGTH and (to - dir * along).length() < Tuning.DEN_BEAM_WIDTH + pad


static func _beam_hits(h: DungeonEvents, room: Dictionary, dir: Vector3) -> void:
	var b: Dictionary = room.den.beam
	for p in h.players():
		var at: Vector3 = (p as Node3D).global_position
		if b.hit.has(p.get_instance_id()) or at.y > room.den.pool_at.y + Tuning.DEN_BEAM_HIGH or not _beam_touches(room, at, dir, 0.3):
			continue
		b.hit.append(p.get_instance_id())
		var dmg := FloorHazard.damage_for(p, Tuning.DEN_BEAM_SHARE * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), Enums.Element.THUNDER)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	var e := elite_of(room)
	if e != null and not b.hit.has(e.get_instance_id()) and _beam_touches(room, e.global_position, dir, 0.5):
		b.hit.append(e.get_instance_id())
		_hurt_elite(e, Tuning.DEN_ELITE_SHARE)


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
	if d.beam != null:
		_beam_off(d.beam)
		(d.beam.lamp as MeshInstance3D).material_override = EnvMaterials.flat(Color(0.2, 0.2, 0.22))
	h.say("The den falls quiet.")
