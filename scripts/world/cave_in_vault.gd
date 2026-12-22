class_name CaveInVault
extends RefCounted
## Step 266 (GDD 09 Hidden-room events, HR-1): the Cave-in vault. A sealed room holding 3-5 chests;
## the first one opened starts the collapse: rocks fall on red closing circles (each warns
## Tuning.VAULT_ROCK_WARN s before it lands), rubble piles narrow the entrance over
## Tuning.VAULT_COLLAPSE s with a deepening rumble, and at the end a wide red fall over the room's
## centre (held VAULT_FINAL_WARN s) lands as the room seals. Anyone it hits or still inside is dug out
## at the entrance with a lasting Injury (StatusEffects.add_lasting); unopened chests are lost.
## Every clock runs on DungeonEvents.advance; the state lives on the room dict (`room.vault`).

const ROCK_COLOR := Color(0.42, 0.37, 0.32)
const DUST_COLOR := Color(0.55, 0.5, 0.44)


## The wall fell: chests over the room's cells (never the neck), waiting for the first lid.
static func set_up(h: DungeonEvents, room: Dictionary) -> void:
	var v := {"chests": [], "started": false, "t": 0.0, "rock_t": 0.0, "rocks": [], "hits": 0,
		"stage": 0, "final": null, "sealed": false, "trapped": [], "piles": [], "debris": [], "plug": null}
	room["vault"] = v
	var cells: Array = room.cells.filter(func(c): return c != room.mouth)
	if cells.is_empty():
		cells = [room.mouth]
	cells.sort_custom(func(a, b): return h.layout.center_v(a).distance_to(room.at) < h.layout.center_v(b).distance_to(room.at))
	var n := h.rng.randi_range(int(Tuning.VAULT_CHESTS[0]), int(Tuning.VAULT_CHESTS[1]))
	for i in n:
		# Round the cells nearest the middle first; a second lap sits beside the first chest.
		var c: Vector2i = cells[i % cells.size()]
		var lap := floori(float(i) / cells.size())
		var at: Vector3 = h.layout.center_v(c) + Vector3(lap * 1.6 - (0.8 if lap > 0 else 0.0), 0, lap * 1.2)
		if cells.size() == 1:
			at = h.layout.center_v(c) + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * 1.6
		var chest := h.spawn_chest(at)
		v.chests.append(chest)
		chest.used.connect(func(p): _opened(h, room, chest, p))
	_build_piles(h, room)


## A lid came up: this chest's share of the reward, and the first one starts the collapse.
static func _opened(h: DungeonEvents, room: Dictionary, chest: Chest, _p: PlayerController) -> void:
	var v: Dictionary = room.vault
	if v.sealed:
		return
	h.event_reward.emit(h.scaled(Tuning.VAULT_CHEST_SHARDS), h.scaled(Tuning.VAULT_CHEST_GOLD),
		chest.global_position + Vector3(0, 0.5, 0) if chest.is_inside_tree() else chest.position)
	if v.started:
		return
	v.started = true
	Sfx.play("vault_rumble", room.at + Vector3(0, 2.0, 0), 2.0, 1.0)
	h.say("The ceiling groans! Grab what you can and get out!")


static func opened_count(room: Dictionary) -> int:
	return room.vault.chests.filter(func(c): return is_instance_valid(c) and c.opened and not c.get_meta("lost", false)).size()


## The rubble at the mouth: two piles from the sides of the opening, grown by `_tick`.
static func _build_piles(h: DungeonEvents, room: Dictionary) -> void:
	var dir := Vector3(room.dir.x, 0, room.dir.y)
	var side := Vector3(-dir.z, 0, dir.x)
	var mouth: Vector3 = h.layout.center_v(room.mouth) + dir * TileLayout.CELL * 0.35
	var mat := EnvMaterials.flat(ROCK_COLOR)
	for s in [-1.0, 1.0]:
		var pile := Node3D.new()
		pile.position = mouth + side * s * TileLayout.CELL * 0.5
		h.add_child(pile)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(room.mouth) + int(s)
		for i in 7:
			var m := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var r := rng.randf_range(0.45, 0.85)
			sm.radius = r
			sm.height = r * 1.3
			m.mesh = sm
			m.material_override = mat
			m.position = Vector3(rng.randf_range(-0.5, 0.5), r * 0.35, rng.randf_range(-0.6, 0.6)) - side * s * (i * 0.32)
			m.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
			pile.add_child(m)
		pile.scale = Vector3.ONE * 0.05
		pile.visible = false
		room.vault.piles.append(pile)


static func tick(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	var v: Dictionary = room.vault
	if not v.started or v.sealed:
		return
	v.t += delta
	var total: float = Tuning.VAULT_COLLAPSE
	var k := clampf(v.t / total, 0.0, 1.0)
	# The entrance narrows: the piles creep in from both sides; each stage a lower, louder rumble.
	for pile in v.piles:
		pile.visible = true
		var sc := lerpf(0.15, 1.0, k)
		pile.scale = Vector3(sc, lerpf(0.3, 1.6, k), sc)
		var dir := Vector3(room.dir.x, 0, room.dir.y)
		var side := Vector3(-dir.z, 0, dir.x)
		var mouth: Vector3 = h.layout.center_v(room.mouth) + dir * TileLayout.CELL * 0.35
		var s := signf(side.dot(pile.position - mouth))
		pile.position = mouth + side * s * lerpf(0.5, Tuning.VAULT_GAP_LEFT, k) * TileLayout.CELL
	var stage := int(v.t / Tuning.VAULT_RUMBLE_STAGE)
	if stage > v.stage:
		v.stage = stage
		Sfx.play("vault_rumble", h.layout.center_v(room.mouth) + Vector3(0, 2.0, 0), 1.0 + stage * 1.2,
			maxf(0.55, 1.0 - stage * 0.08))
		for pile in v.piles:
			var d := GroundFx.dust(1.4)
			pile.add_child(d)
			d.emitting = true
			v.debris.append(d)
	# Rocks: a red closing circle, then the fall (the circles already down close first, so a new
	# one always gets its full warning); none start that would land after the seal.
	for rock in v.rocks.duplicate():
		rock.t += delta
		GroundFx.set_param(rock.ring, &"progress", clampf(rock.t / Tuning.VAULT_ROCK_WARN, 0.0, 1.0))
		if rock.t >= Tuning.VAULT_ROCK_WARN:
			v.rocks.erase(rock)
			rock.ring.queue_free()
			_land(h, room, rock.at, Tuning.VAULT_ROCK_RADIUS, Tuning.VAULT_ROCK_SHARE)
	v.rock_t += delta
	if v.rock_t >= Tuning.VAULT_ROCK_EVERY and v.t + Tuning.VAULT_ROCK_WARN < total:
		v.rock_t = 0.0
		_rock(h, room)
	# The final fall: a wide red circle over the middle, held, landing as the room seals.
	if v.final == null and v.t >= total - Tuning.VAULT_FINAL_WARN:
		var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING,
			Vector2(Tuning.VAULT_FINAL_RADIUS, Tuning.VAULT_FINAL_RADIUS), GroundFx.DANGER,
			Color(GroundFx.DANGER, 0.3), 0.2, 0.05)
		ring.position = room.at + Vector3(0, 0.05, 0)
		h.add_child(ring)
		v.final = ring
		Sfx.play("vault_rock_warn", room.at + Vector3(0, 3.0, 0), 4.0, 0.7)
		h.say("The whole ceiling is coming down!")
	if v.final != null:
		GroundFx.set_param(v.final, &"progress",
			clampf((v.t - (total - Tuning.VAULT_FINAL_WARN)) / Tuning.VAULT_FINAL_WARN, 0.0, 1.0))
	if v.t >= total:
		_seal(h, room)


static func _rock(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.vault
	var inside := players_inside(h, room)
	var at: Vector3
	if not inside.is_empty() and h.rng.randf() < Tuning.VAULT_ROCK_AIMED:
		at = (inside[h.rng.randi() % inside.size()] as Node3D).global_position
	else:
		var c: Vector2i = room.cells[h.rng.randi() % room.cells.size()]
		at = h.layout.center_v(c) + Vector3(h.rng.randf_range(-1.8, 1.8), 0, h.rng.randf_range(-1.8, 1.8))
	at.y = room.at.y
	var r: float = Tuning.VAULT_ROCK_RADIUS
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(r, r),
		GroundFx.DANGER, Color(GroundFx.DANGER, 0.25), 0.14, 0.04)
	ring.position = at + Vector3(0, 0.04, 0)
	h.add_child(ring)
	v.rocks.append({"at": at, "t": 0.0, "ring": ring})
	Sfx.play("vault_rock_warn", at + Vector3(0, 3.5, 0), -4.0)


## A fall lands: hurts the players under it, leaves a rock and dust. Returns who it hit.
static func _land(h: DungeonEvents, room: Dictionary, at: Vector3, radius: float, share: float) -> Array:
	var v: Dictionary = room.vault
	Sfx.play("vault_rock_fall", at + Vector3(0, 0.5, 0), 0.0 if radius < 3.0 else 5.0, 1.0 if radius < 3.0 else 0.7)
	var hit := h.players_near(at, radius)
	for p in hit:
		var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(h.mode, OverloadLadder.of(h)), Enums.Element.GROUND)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		v.hits += 1
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = minf(radius * 0.5, 1.2)
	sm.height = sm.radius * 1.2
	m.mesh = sm
	m.material_override = EnvMaterials.flat(ROCK_COLOR)
	m.position = at + Vector3(0, sm.radius * 0.3, 0)
	m.rotation = Vector3(h.rng.randf(), h.rng.randf() * TAU, 0)
	h.add_child(m)
	v.debris.append(m)
	if h.is_inside_tree():
		var d := GroundFx.dust(radius)
		m.add_child(d)
		d.emitting = true
	return hit


## Players standing in the room's cells (the neck counts: it is under the falling roof).
static func players_inside(h: DungeonEvents, room: Dictionary) -> Array:
	return h.players().filter(func(p): return room.cells.has(h.layout.cell_of((p as Node3D).global_position)))


## The room seals: the final fall lands, whoever it hits or is still inside is dug out at the
## entrance with an Injury, and the chests left shut are lost under the rock.
static func _seal(h: DungeonEvents, room: Dictionary) -> void:
	var v: Dictionary = room.vault
	v.sealed = true
	for rock in v.rocks:
		if is_instance_valid(rock.ring):
			rock.ring.queue_free()
	v.rocks.clear()
	if v.final != null:
		v.final.queue_free()
		v.final = null
	var crushed := _land(h, room, room.at, Tuning.VAULT_FINAL_RADIUS, Tuning.VAULT_FINAL_SHARE)
	for p in players_inside(h, room):
		if not crushed.has(p):
			crushed.append(p)
	Sfx.play("vault_seal", h.layout.center_v(room.mouth) + Vector3(0, 1.5, 0), 4.0)
	var out: Vector3 = h.layout.center_v(room.front)
	for p in crushed:
		(p as Node3D).global_position = out + Vector3(0, 0.1, 0)
		p.snap_visual()
		p.statuses.add_lasting(&"injury")
		v.trapped.append(p)
	for c in v.chests:
		if is_instance_valid(c) and not c.opened:
			c.set_meta("lost", true)
			c.opened = true
			c.enabled = false
			c.visible = false
	for pile in v.piles:
		pile.scale = Vector3(1.2, 1.9, 1.2)
	# The mouth is rock now: one body across it (the piles never collide while they grow).
	var plug := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, 1.6)
	cs.shape = box
	plug.add_child(cs)
	var dir := Vector3(room.dir.x, 0, room.dir.y)
	plug.position = h.layout.center_v(room.mouth) + dir * TileLayout.CELL * 0.35 + Vector3(0, LevelGeometry.WALL_HEIGHT * 0.5, 0)
	if absf(dir.x) > 0.5:
		plug.rotation.y = PI * 0.5
	h.add_child(plug)
	v.plug = plug
	if crushed.is_empty():
		h.say("The vault caves in behind you.")
	else:
		h.say("Crushed! You are dug out with an injury: -15% move speed until you leave the dungeon.")
